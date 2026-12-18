import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:wordmatch/core/subscription/subscription_service.dart';
import 'package:wordmatch/features/ai/data/services/ai_client.dart';

/// 资讯文章整篇翻译服务（英文 → 简体中文）
///
/// - 复用 [AiClient] 与统一 AI 额度池 [SubscriptionService.consumeAiQuota]；
/// - 按段落分块翻译，避免长文一次性请求超 token 限额；
/// - 按「来源 + 文章」落盘缓存，二次打开零请求、零额度消耗；
/// - AI 未配置 / 额度不足 / 请求失败时返回 null，由阅读页静默降级。
///
/// 译文段落之间以空行分隔，可直接作为纯文本展示。
class ArticleTranslationService {
  ArticleTranslationService._();

  static const int _timeoutMs = 30000;
  static const int _maxTokens = 3000;

  /// 单次请求携带的正文字符预算：按此切成多块，保证长文后半段也被翻译。
  static const int _maxChunkChars = 3500;

  /// 缓存版本：提示词/分段口径变化时递增，令旧译文失效。
  static const String _cacheVersion = 'v1';

  static const String _systemPrompt =
      '你是专业的英译中翻译助手。用户会给出一个英文段落数组，请逐条翻译成通顺、'
      '忠实原意的简体中文。规则：'
      '① 完整保留原意，不增译、不漏译、不输出自己的评论；'
      '② 技术术语与专有名词（如 React、API、Docker、GPT）保留英文或采用业界通用译法；'
      '③ 行内代码、URL、数字保持原样；'
      '④ 严格只输出 JSON，格式为 {"result": {"paragraphs": ["译文1", "译文2"]}}，'
      '数组元素数量必须与输入段落数量完全一致，顺序一一对应；'
      '⑤ 不要输出任何解释文字或 markdown 代码块以外的多余内容。';

  /// 翻译整篇文章。
  ///
  /// [sourceId]/[articleId] 用于缓存键；[paragraphs] 为阅读页提取的正文段落
  /// 纯文本（顺序即渲染顺序）。返回译文全文（段落间空行分隔）；无 AI 结果
  /// 时返回 null。缓存命中优先，不消耗额度。
  static Future<String?> translateArticle({
    required String sourceId,
    required String articleId,
    required List<String> paragraphs,
  }) async {
    final usable = paragraphs.where((s) => s.trim().isNotEmpty).toList();
    if (usable.isEmpty) return null;

    // 1. 缓存命中直接返回（不消耗额度）
    final cached = await _loadCache(sourceId, articleId);
    if (cached != null) return cached;

    if (!AiClient.isConfigured) return null;

    // 2. 一次「整篇翻译」只消费一次额度，块内多次请求不再重复扣
    final allowed = await SubscriptionService.consumeAiQuota();
    if (!allowed) return null;

    final chunks = _planChunks(usable);
    final translated = <String>[];
    for (final chunk in chunks) {
      try {
        final result = await AiClient.complete(
          system: _systemPrompt,
          user: json.encode({'paragraphs': chunk}),
          timeoutMs: _timeoutMs,
          maxTokens: _maxTokens,
          temperature: 0.2,
          useThinking: false,
        );
        if (result == null) continue;
        final list = result['paragraphs'];
        if (list is! List) continue;
        // 逐段对齐：数量一致才整块采纳，避免错配；否则丢弃该块
        if (list.length == chunk.length) {
          translated.addAll(
            list.map((e) => (e as String?)?.trim() ?? '').toList(),
          );
        }
      } catch (e) {
        developer.log('ArticleTranslationService: 分块翻译失败: $e');
        // 单块失败跳过，不影响其余块
      }
    }

    if (translated.isEmpty) return null;
    final text = translated.where((s) => s.isNotEmpty).join('\n\n');
    if (text.isEmpty) return null;

    await _saveCache(sourceId, articleId, text);
    return text;
  }

  /// 按字符预算把段落切成多块；单个超长段落单独成块（不切碎语义）。
  static List<List<String>> _planChunks(List<String> paragraphs) {
    final chunks = <List<String>>[];
    var current = <String>[];
    var size = 0;
    for (final para in paragraphs) {
      final len = para.length;
      if (current.isNotEmpty && size + len > _maxChunkChars) {
        chunks.add(current);
        current = <String>[];
        size = 0;
      }
      current.add(para);
      size += len;
    }
    if (current.isNotEmpty) chunks.add(current);
    return chunks;
  }

  // ============ 文件缓存（与语义标注缓存同目录策略，独立子目录） ============

  static Future<Directory?> _cacheDir() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'translation_cache'));
      if (!dir.existsSync()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  static String _cacheKey(String sourceId, String articleId) {
    final safeArticle =
        articleId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final prefix = '${_cacheVersion}_${sourceId}_$safeArticle';
    return prefix.substring(0, prefix.length.clamp(0, 130));
  }

  static Future<String?> _loadCache(
      String sourceId, String articleId) async {
    final dir = await _cacheDir();
    if (dir == null) return null;
    final file =
        File(p.join(dir.path, '${_cacheKey(sourceId, articleId)}.json'));
    if (!file.existsSync()) return null;
    try {
      final decoded = json.decode(await file.readAsString());
      if (decoded is! Map) return null;
      return decoded['text'] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveCache(
      String sourceId, String articleId, String text) async {
    final dir = await _cacheDir();
    if (dir == null) return;
    try {
      final file =
          File(p.join(dir.path, '${_cacheKey(sourceId, articleId)}.json'));
      await file.writeAsString(
        json.encode({'text': text, 'ts': DateTime.now().millisecondsSinceEpoch}),
        flush: true,
      );
    } catch (_) {
      // 缓存写失败不影响主流程
    }
  }
}
