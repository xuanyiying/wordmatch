import 'package:flutter/material.dart';

/// 语义色板 —「年轻通透 / 果冻气泡」单一主张。
///
/// 颜色在这里只做两件事：
/// 1. 编码卡片的交互状态（待选 / 选中 / 已完成）；
/// 2. 编码学习状态（新词 / 待复习 / 已掌握），供首页与报告的状态角标使用。
///
/// typeA（词形）与 typeB（释义）不靠颜色区分，而靠字号、字重与词根药丸
/// 这些「形态」手段。这是「颜色即信息」的具体落实。
///
/// 字段命名保留自旧版（paper / raised / hairline 等）以兼容全部引用点，
/// 但语义已从「冷纸标本」改为「纯白通透 + 鲜亮语义色」。
class SemanticInk {
  SemanticInk._();

  // ---- 通透底：纯白 + 墨蓝紫（不是纸白 + 松墨） ----
  static const Color paper = Color(0xFFFFFFFF);
  static const Color raised = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF2D2A5E);
  static const Color inkSoft = Color(0xFF6E6F94);
  static const Color hairline = Color(0xFFE8EAF3);
  static const Color hairlineStrong = Color(0xFFB9BCD0);

  // ---- 交互状态语义 ----
  static const Color selectedStroke = Color(0xFFFF6B57); // 珊瑚：唯一强调色
  static const Color selectedWash = Color(0xFFFF6B57); // 选中态整卡铺珊瑚
  static const Color matchedSurface = Color(0xFFF4F5FA);
  static const Color matchedInk = Color(0xFFB9BCD0);

  // ---- 学习状态语义 ----
  static const Color fresh = Color(0xFF2BC48A); // 新词：薄荷
  static const Color due = Color(0xFFFFA02E); // 待复习：芒果
  static const Color mastered = Color(0xFF3FA2F7); // 已掌握：湖蓝

  // ---- 词根标注语义 ----
  static const Color rootMark = Color(0xFF7B61FF); // 词根：葡萄紫
  static const Color affixMark = Color(0xFF6E6F94); // 前后缀：次墨

  // ---- 游戏台面（淡青底 + 极淡圆点，无暗色渐变无光晕） ----
  static const Color stageTop = Color(0xFFEEF8FB);
  static const Color stageBottom = Color(0xFFE4F3F8);

  // ---- 选中态上的文字（珊瑚底用白字） ----
  static const Color onSelected = Color(0xFFFFFFFF);

  // ---- 暗色变体 ----
  static const Color paperDark = Color(0xFF1B1A2E);
  static const Color raisedDark = Color(0xFF272642);
  static const Color inkDark = Color(0xFFF2F1FF);
  static const Color inkSoftDark = Color(0xFFA8A8C8);
  static const Color hairlineDark = Color(0xFF3A3958);
  static const Color selectedStrokeDark = Color(0xFFFF8B78);
  static const Color selectedWashDark = Color(0xFFFF8B78);
  static const Color matchedSurfaceDark = Color(0xFF2A2942);
  static const Color matchedInkDark = Color(0xFF6E6E8F);
  static const Color rootMarkDark = Color(0xFFA99BFF);
  static const Color onSelectedDark = Color(0xFF1B1A2E);
  static const Color stageTopDark = Color(0xFF121126);
  static const Color stageBottomDark = Color(0xFF1A1930);
}
