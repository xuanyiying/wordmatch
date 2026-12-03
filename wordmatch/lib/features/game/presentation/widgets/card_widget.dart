import 'dart:math';
import 'package:flutter/material.dart';
import 'package:wordmatch/core/constants/app_sizes.dart';
import 'package:wordmatch/core/theme/card_theme.dart';
import 'package:wordmatch/core/theme/card_theme_registry.dart';
import 'package:wordmatch/features/game/data/models/game_card.dart';
import 'package:wordmatch/features/game/domain/services/root_engine.dart';
import 'package:wordmatch/features/game/presentation/widgets/morphology_annotation.dart';

/// 果冻气泡卡：颜色编码状态，形态编码卡面。
/// - 未选：纯白底 + 墨蓝紫 Fredoka 大字 + 淡青柔影，词形卡附词根药丸。
/// - 选中：整卡铺珊瑚 + 白字 + 放大鼓起（scale 1.05）。
/// - 已配：淡灰底 + 褪色划除 + 缩小（scale 0.94），无印章无粒子。
/// 旧的 emoji / 光斑 / 闪光 / 金属描边 / 呼吸动效已全部移除。
class CardWidget extends StatefulWidget {
  final GameCard card;
  final double width;
  final double height;
  final CardThemeType themeType;
  final VoidCallback? onTap;

  const CardWidget({
    super.key,
    required this.card,
    required this.width,
    required this.height,
    this.themeType = CardThemeType.academic,
    this.onTap,
  });

  @override
  State<CardWidget> createState() => _CardWidgetState();
}

class _CardWidgetState extends State<CardWidget> with TickerProviderStateMixin {
  late AnimationController _shakeController;

  /// 词根拆解只算一次，避免每帧重建。
  late final RootBreakdown _breakdown;

  double get _visualSize =>
      widget.width < widget.height ? widget.width : widget.height;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: AppSizes.shakeDurationMs),
      vsync: this,
    );
    _breakdown = _analyzeIfWordCard();
  }

  RootBreakdown _analyzeIfWordCard() {
    if (widget.card.type != CardType.typeA) return const RootBreakdown();
    return RootEngine.analyze(widget.card.text);
  }

  @override
  void didUpdateWidget(CardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.card.state == CardState.shaking &&
        oldWidget.card.state != CardState.shaking) {
      _shakeController.forward(from: 0);
    }
    if (widget.card.text != oldWidget.card.text ||
        widget.card.type != oldWidget.card.type) {
      _breakdown = _analyzeIfWordCard();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.card.state == CardState.selected;
    final isMatched = widget.card.isMatched;
    return RepaintBoundary(
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _shakeController,
          builder: (context, child) {
            final shake = _shakeController.isAnimating
                ? sin(_shakeController.value * pi * 4) * 4
                : 0.0;
            return Transform.translate(
              offset: Offset(shake, 0),
              child: child,
            );
          },
          child: _buildScale(context, isSelected, isMatched),
        ),
      ),
    );
  }

  /// 选中鼓起 1.05，已配缩小 0.94 ——「果冻」的触感来自这一层。
  Widget _buildScale(BuildContext context, bool isSelected, bool isMatched) {
    final scale = isSelected ? 1.05 : (isMatched ? 0.94 : 1.0);
    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutBack,
      child: _buildCard(context, isSelected, isMatched),
    );
  }

  Widget _buildCard(BuildContext context, bool isSelected, bool isMatched) {
    final isTypeA = widget.card.type == CardType.typeA;
    final variant = CardThemeRegistry.get(widget.themeType).resolve(context);
    final colors = _resolveColors(variant, isTypeA, isSelected, isMatched);
    // 果冻气泡：比纸卡更饱满的圆角
    final radius = _visualSize * 0.22;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: colors.background.withValues(alpha: colors.opacity),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: colors.border, width: colors.borderWidth),
          boxShadow: [
            BoxShadow(
              // 选中用珊瑚同色系柔影，其余用极淡墨影
              color: isSelected
                  ? colors.border.withValues(alpha: 0.28)
                  : variant.material.noiseColor.withValues(alpha: 0.14),
              blurRadius: isSelected ? 18 : variant.material.shadowDepth.toDouble(),
              spreadRadius: isSelected ? 1 : 0,
              offset: Offset(0, isSelected ? 6 : 3),
            ),
          ],
        ),
        child: _buildContent(colors, isTypeA, isMatched),
      ),
    );
  }

  Widget _buildContent(
      CardStateColors colors, bool isTypeA, bool isMatched) {
    final textDecoration = isMatched || colors.useLineThrough
        ? TextDecoration.lineThrough
        : null;
    final textColor =
        isMatched ? colors.text.withValues(alpha: 0.55) : colors.text;

    final displayText =
        isTypeA ? widget.card.text : _stripPartOfSpeech(widget.card.text);
    final meaningLines =
        !isTypeA ? _prepareMeaningLines(widget.card.text) : <String>[];
    final showMultiLine = !isTypeA && meaningLines.length > 1;

    final showMorphology =
        isTypeA && !isMatched && _breakdown.isValid &&
            colors.morphologyColor != null;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showMultiLine)
              ...meaningLines.map(
                (line) => Flexible(
                  child: _AutoSizedText(
                    text: line,
                    baseFontSize: AppSizes.cardMeaningSize,
                    color: textColor,
                    fontWeight: colors.fontWeight,
                    fontFamily: colors.fontFamily,
                    decoration: textDecoration,
                    maxWidth: widget.width - 16,
                    maxLines: 1,
                  ),
                ),
              )
            else
              Flexible(
                child: _AutoSizedText(
                  text: displayText,
                  baseFontSize: isTypeA
                      ? AppSizes.cardWordSize
                      : AppSizes.cardMeaningSize,
                  color: textColor,
                  fontWeight: colors.fontWeight,
                  fontFamily: colors.fontFamily,
                  decoration: textDecoration,
                  maxWidth: widget.width - 16,
                ),
              ),
            if (showMorphology)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: MorphologyAnnotation(
                    breakdown: _breakdown,
                    color: colors.morphologyColor!,
                    maxWidth: widget.width - 14,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 去除释义中的词性前缀，如 "vt. 放弃" → "放弃"
  String _stripPartOfSpeech(String text) {
    return text
        .replaceFirst(
          RegExp(
            r'^\s*(n|v|vt|vi|adj|adv|prep|conj|pron|art|int|num|aux|modal|det)\s*\.\s*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
  }

  /// 释义按分号拆分；超过 2 条时基于 itemId 稳定随机选取 2 条。
  List<String> _prepareMeaningLines(String text) {
    final parts = text
        .split(RegExp(r'[;；]'))
        .map(_stripPartOfSpeech)
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length <= 2) return parts;

    final random = Random(widget.card.itemId.hashCode);
    parts.shuffle(random);
    return parts.take(2).toList();
  }

  /// 颜色按卡面语义与状态解析：不再用 itemId 哈希随机配色。
  CardStateColors _resolveColors(CardThemeVariant variant, bool isTypeA,
      bool isSelected, bool isMatched) {
    if (isMatched) return variant.matched;
    if (isSelected) {
      return isTypeA ? variant.typeASelected : variant.typeBSelected;
    }
    return isTypeA ? variant.typeAIdle : variant.typeBIdle;
  }
}

/// 自适应字号文本组件
class _AutoSizedText extends StatelessWidget {
  final String text;
  final double baseFontSize;
  final Color color;
  final FontWeight fontWeight;
  final String? fontFamily;
  final TextDecoration? decoration;
  final double maxWidth;
  final int? maxLines;

  const _AutoSizedText({
    required this.text,
    required this.baseFontSize,
    required this.color,
    required this.fontWeight,
    this.fontFamily,
    this.decoration,
    required this.maxWidth,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    final charCount = text.length;

    final double scaleFactor;
    final int effectiveMaxLines;
    if (maxLines != null) {
      effectiveMaxLines = maxLines!;
      if (charCount <= 2) {
        scaleFactor = 1.4;
      } else if (charCount <= 4) {
        scaleFactor = 1.15;
      } else if (charCount <= 6) {
        scaleFactor = 1.0;
      } else if (charCount <= 10) {
        scaleFactor = 0.85;
      } else {
        scaleFactor = 0.7;
      }
    } else if (charCount <= 2) {
      scaleFactor = 1.4;
      effectiveMaxLines = 1;
    } else if (charCount <= 4) {
      scaleFactor = 1.15;
      effectiveMaxLines = 1;
    } else if (charCount <= 6) {
      scaleFactor = 1.0;
      effectiveMaxLines = 1;
    } else if (charCount <= 10) {
      scaleFactor = 0.85;
      effectiveMaxLines = 2;
    } else {
      scaleFactor = 0.7;
      effectiveMaxLines = 3;
    }

    final fontSize = baseFontSize * scaleFactor;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          color: color,
          fontWeight: fontWeight,
          decoration: decoration,
          height: 1.3,
        ),
        textAlign: TextAlign.center,
        maxLines: effectiveMaxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
