import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/card_theme.dart';

/// 游戏背景画笔 —「果冻气泡」方向
///
/// 绘制静态极淡圆点网格，给通透台面一点结构感。
/// 旧版按主题绘制浮尘 / 光斑 / 星场的氛围动效已移除——那些是装饰不是信息。
/// [themeType] 与 [animationValue] 参数保留以兼容调用方，但不再影响绘制。
class GameBackgroundPainter extends CustomPainter {
  final CardThemeType themeType;
  final Color elementColor;
  final double animationValue; // 保留兼容，不再参与绘制

  GameBackgroundPainter({
    required this.themeType,
    required this.elementColor,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 「果冻气泡」方向：三种旧主题统一为静态极淡圆点网格（通透台面）。
    // 不再有浮尘 / 光斑 / 星场的氛围动效——那些是装饰，不是信息。
    _drawDotGrid(canvas, size);
  }

  /// 极淡圆点网格：18px 间距、1px 点，仅给淡青台面一点结构感。
  void _drawDotGrid(Canvas canvas, Size size) {
    const spacing = 18.0;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = elementColor.withValues(alpha: 0.07);
    for (var x = spacing / 2; x < size.width; x += spacing) {
      for (var y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GameBackgroundPainter old) {
    // 圆点网格是静态的，不再随动画值重绘。
    return false;
  }
}

/// 暗角叠加层：顶部/底部渐变，营造深度感
class VignetteOverlay extends StatelessWidget {
  final Color color;
  final double intensity; // 0.0-0.3

  const VignetteOverlay({
    super.key,
    required this.color,
    this.intensity = 0.15,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: intensity),
              Colors.transparent,
              Colors.transparent,
              color.withValues(alpha: intensity),
            ],
            stops: const [0.0, 0.2, 0.8, 1.0],
          ),
        ),
      ),
    );
  }
}
