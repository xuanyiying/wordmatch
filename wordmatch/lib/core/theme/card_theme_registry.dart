import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/app_fonts.dart';
import 'package:wordmatch/core/theme/card_theme.dart';
import 'package:wordmatch/core/theme/semantic_ink.dart';

/// 卡片主题注册表 —「果冻气泡」单一主张
///
/// 颜色编码状态，形态编码卡面：
/// - 未选：纯白底 + 墨蓝紫字 + 淡青柔影，词形卡用 Fredoka 圆体 + 葡萄紫词根药丸。
/// - 选中：整卡铺珊瑚 + 白字 + 放大鼓起（在 CardWidget 中做 scale）。
/// - 已配：淡灰底 + 褪色划除 + 缩小，无印章无粒子。
///
/// 枚举 [CardThemeType] 与全部公开字段保留，确保已有持久化偏好、路由与
/// widget 测试无需改动；[get] 对任意旧枚举值都返回同一套主题。
class CardThemeRegistry {
  CardThemeRegistry._();

  /// 语义状态色（明色）
  static const _paper = SemanticInk.paper;
  static const _ink = SemanticInk.ink;
  static const _hairline = SemanticInk.hairline;
  static const _selectedStroke = SemanticInk.selectedStroke;
  static const _selectedWash = SemanticInk.selectedWash;
  static const _onSelected = SemanticInk.onSelected;
  static const _matchedSurface = SemanticInk.matchedSurface;
  static const _matchedInk = SemanticInk.matchedInk;
  static const _rootMark = SemanticInk.rootMark;
  static const _affixMark = SemanticInk.affixMark;

  /// 语义状态色（暗色）
  static const _paperDark = SemanticInk.paperDark;
  static const _inkDark = SemanticInk.inkDark;
  static const _hairlineDark = SemanticInk.hairlineDark;
  static const _selectedStrokeDark = SemanticInk.selectedStrokeDark;
  static const _selectedWashDark = SemanticInk.selectedWashDark;
  static const _onSelectedDark = SemanticInk.onSelectedDark;
  static const _matchedSurfaceDark = SemanticInk.matchedSurfaceDark;
  static const _matchedInkDark = SemanticInk.matchedInkDark;
  static const _rootMarkDark = SemanticInk.rootMarkDark;

  /// 空装饰壳：保留字段兼容，不渲染任何 emoji / 光斑 / 闪光。
  static CardDecorations _emptyDecorations(Color ruleColor) =>
      CardDecorations(
        ribbonText: '',
        cornerEmojis: const <String>[],
        bgIcons: const <BgIconSpec>[],
        bgBlobColors: const <Color>[],
        sparkles: const <SparkleSpec>[],
        badgeText: '',
        frameColor: ruleColor,
        ribbonColor: ruleColor,
        badgeColor: ruleColor,
        sparkleColor: ruleColor,
        sealColor: ruleColor,
      );

  /// 明色变体
  static final CardThemeVariant _light = CardThemeVariant(
    // 词形卡：纯白底 + 墨蓝紫 Fredoka 大词 + 葡萄紫词根药丸
    typeAIdle: CardStateColors(
      background: _paper,
      border: _hairline,
      borderWidth: 1,
      text: _ink,
      fontWeight: FontWeight.w600,
      fontFamily: AppFonts.display,
      morphologyColor: _rootMark,
      decorations: _emptyDecorations(_hairline),
    ),
    // 释义卡：同底色，中文走系统粗体，靠字重区分
    typeBIdle: CardStateColors(
      background: _paper,
      border: _hairline,
      borderWidth: 1,
      text: _ink,
      fontWeight: FontWeight.w700,
      fontFamily: AppFonts.body,
      decorations: _emptyDecorations(_hairline),
    ),
    typeASelected: CardStateColors(
      background: _selectedWash,
      border: _selectedStroke,
      borderWidth: 2,
      text: _onSelected,
      fontWeight: FontWeight.w600,
      fontFamily: AppFonts.display,
      morphologyColor: _onSelected,
      decorations: _emptyDecorations(_selectedStroke),
    ),
    typeBSelected: CardStateColors(
      background: _selectedWash,
      border: _selectedStroke,
      borderWidth: 2,
      text: _onSelected,
      fontWeight: FontWeight.w700,
      fontFamily: AppFonts.body,
      decorations: _emptyDecorations(_selectedStroke),
    ),
    matched: CardStateColors(
      background: _matchedSurface,
      border: _hairline,
      borderWidth: 1,
      text: _matchedInk,
      fontWeight: FontWeight.w500,
      fontFamily: AppFonts.body,
      useLineThrough: true,
      opacity: 0.9,
      decorations: _emptyDecorations(_hairline),
    ),
    gameBgGradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [SemanticInk.stageTop, SemanticInk.stageBottom],
    ),
    gameBgGlow: Colors.transparent,
    material: const CardMaterial(
      textureType: CardTextureType.paper,
      noiseColor: _hairline,
      noiseOpacity: 0, // 无纸纹，纯色通透
      shimmerColor: Colors.transparent,
      shadowDepth: 8,
      shadowOpacity: 0.1,
      borderGlowWidth: 0,
    ),
    idleAnimation: IdleAnimationType.paperFlutter,
    burstColors: const [
      SemanticInk.selectedStroke,
      SemanticInk.rootMark,
      SemanticInk.fresh,
      SemanticInk.due,
    ],
    ambientElementColor: _affixMark,
  );

  /// 暗色变体
  static final CardThemeVariant _dark = CardThemeVariant(
    typeAIdle: CardStateColors(
      background: _paperDark,
      border: _hairlineDark,
      borderWidth: 1,
      text: _inkDark,
      fontWeight: FontWeight.w600,
      fontFamily: AppFonts.display,
      morphologyColor: _rootMarkDark,
      decorations: _emptyDecorations(_hairlineDark),
    ),
    typeBIdle: CardStateColors(
      background: _paperDark,
      border: _hairlineDark,
      borderWidth: 1,
      text: _inkDark,
      fontWeight: FontWeight.w700,
      fontFamily: AppFonts.body,
      decorations: _emptyDecorations(_hairlineDark),
    ),
    typeASelected: CardStateColors(
      background: _selectedWashDark,
      border: _selectedStrokeDark,
      borderWidth: 2,
      text: _onSelectedDark,
      fontWeight: FontWeight.w600,
      fontFamily: AppFonts.display,
      morphologyColor: _onSelectedDark,
      decorations: _emptyDecorations(_selectedStrokeDark),
    ),
    typeBSelected: CardStateColors(
      background: _selectedWashDark,
      border: _selectedStrokeDark,
      borderWidth: 2,
      text: _onSelectedDark,
      fontWeight: FontWeight.w700,
      fontFamily: AppFonts.body,
      decorations: _emptyDecorations(_selectedStrokeDark),
    ),
    matched: CardStateColors(
      background: _matchedSurfaceDark,
      border: _hairlineDark,
      borderWidth: 1,
      text: _matchedInkDark,
      fontWeight: FontWeight.w500,
      fontFamily: AppFonts.body,
      useLineThrough: true,
      opacity: 0.9,
      decorations: _emptyDecorations(_hairlineDark),
    ),
    gameBgGradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [SemanticInk.stageTopDark, SemanticInk.stageBottomDark],
    ),
    gameBgGlow: Colors.transparent,
    material: const CardMaterial(
      textureType: CardTextureType.paper,
      noiseColor: _hairlineDark,
      noiseOpacity: 0,
      shimmerColor: Colors.transparent,
      shadowDepth: 8,
      shadowOpacity: 0.1,
      borderGlowWidth: 0,
    ),
    idleAnimation: IdleAnimationType.paperFlutter,
    burstColors: const [
      SemanticInk.selectedStrokeDark,
      SemanticInk.rootMarkDark,
      SemanticInk.fresh,
      SemanticInk.due,
    ],
    ambientElementColor: _affixMark,
  );

  /// 唯一主题。旧枚举值全部映射到它。
  static final CardVisualTheme specimen = CardVisualTheme(
    type: CardThemeType.academic,
    label: '果冻气泡',
    description: '纯白通透 · 珊瑚选中 · 圆体单词 · 词根药丸',
    tag: '气泡',
    light: _light,
    dark: _dark,
  );

  /// 主题选择页只展示这一套主张。
  static final List<CardVisualTheme> all = <CardVisualTheme>[specimen];

  /// 任意旧枚举值都返回同一套主题，保证持久化偏好与调用方零改动。
  static CardVisualTheme get(CardThemeType type) => specimen;
}
