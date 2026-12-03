/// 字体角色表 —「果冻气泡」方向。
///
/// Fredoka 是圆润的展示字体，只承担**英文单词、词根、数字**。
/// 中文刻意保留系统字体（PingFang SC / Noto Sans CJK）：
/// Fredoka 没有中文字形，强行指定会掉到系统回退，反而失去控制；
/// 让中文走系统粗体，与圆体英文形成「饱满但不幼稚」的对比。
///
/// 使用方式：在 TextStyle 上设置 fontFamily: AppFonts.display。
/// 全局 ThemeData 不设 fontFamily，避免中文被错误地套用展示字体。
class AppFonts {
  AppFonts._();

  /// 展示字体：英文单词 / 词根 / 数字
  static const String display = 'Fredoka';

  /// 中文与正文：null 表示走系统默认（iOS PingFang SC / Android Noto Sans CJK）
  static const String? body = null;
}
