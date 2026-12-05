import 'package:flutter/material.dart';

/// 设计 Token —— 全应用共享的半径 / 间距 / 字阶 / 动效标尺。
///
/// 目的：收敛此前散落在各页面的圆角（16 种）、间距、字号与动画时长，
/// 让「果冻气泡」的品牌语言保持一致。新组件优先使用这里的常量；
/// 既有 `AppSizes` 保留用于游戏网格等特定场景。
class AppRadius {
  AppRadius._();

  /// 小元素：标签、chips、图标底
  static const double xs = 8;

  /// 常规按钮 / 紧凑卡片
  static const double sm = 12;

  /// 标准卡片
  static const double md = 16;

  /// 大卡片 / 弹层
  static const double lg = 20;

  /// 页面级容器（底部弹层顶部圆角等）
  static const double xl = 24;

  /// 全圆角（胶囊 / 徽标）
  static const double pill = 999;
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// 模块化字阶：12 / 14 / 16 / 20 / 24 / 32。
class AppType {
  AppType._();

  /// 辅助文字（日期、徽标）
  static const double caption = 12;

  /// 正文
  static const double body = 14;

  /// 大正文 / 列表主标题
  static const double bodyLg = 16;

  /// 区块标题
  static const double title = 20;

  /// 页面标题
  static const double headline = 24;

  /// 展示型数字 / 品牌标题
  static const double display = 32;
}

class AppMotion {
  AppMotion._();

  /// 颜色 / 位移的快速反馈
  static const Duration fast = Duration(milliseconds: 180);

  /// 状态切换（滑入、淡入）
  static const Duration base = Duration(milliseconds: 280);

  /// 布局形态过渡（导航胶囊、卡片尺寸）
  static const Duration slow = Duration(milliseconds: 380);

  /// 强调型弹性揭示（图标弹出）
  static const Duration emphasis = Duration(milliseconds: 650);

  /// 默认减速曲线
  static const Curve standard = Curves.easeOutCubic;

  /// 强调型回弹曲线
  static const Curve emphasisCurve = Curves.easeOutBack;
}
