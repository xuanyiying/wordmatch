import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/app_color_scheme.dart';
import 'package:wordmatch/core/theme/design_tokens.dart';

/// 按钮层级
enum AppButtonVariant {
  /// 主操作：品牌渐变实心
  primary,

  /// 次要操作：薄荷描边
  secondary,
}

/// 按钮尺寸
enum AppButtonSize {
  /// 紧凑（卡片内并排操作）
  sm,

  /// 标准（页面级主 CTA）
  md,
}

/// 统一按钮组件 —— 收敛此前 4 套主按钮实现。
///
/// - [AppButtonVariant.primary]：品牌渐变 + 白字，禁用态灰化。
/// - [AppButtonVariant.secondary]：薄荷底 + 描边 + 主题色文字。
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final AppButtonSize size;

  /// 是否撑满父级宽度（默认 true）。
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final height = size == AppButtonSize.sm ? 44.0 : 54.0;
    final labelSize = size == AppButtonSize.sm ? 13.0 : 16.0;
    final iconSize = size == AppButtonSize.sm ? 16.0 : 20.0;
    final radius = BorderRadius.circular(AppRadius.sm);

    return SizedBox(
      width: expand ? double.infinity : null,
      height: height,
      child: variant == AppButtonVariant.primary
          ? _buildPrimary(colors, radius, labelSize, iconSize)
          : _buildSecondary(colors, radius, labelSize, iconSize),
    );
  }

  Widget _buildPrimary(
    AppColorScheme colors,
    BorderRadius radius,
    double labelSize,
    double iconSize,
  ) {
    final enabled = onPressed != null;
    final fg = enabled ? Colors.white : Colors.grey.shade500;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? colors.headerGradient : null,
        color: enabled ? null : Colors.grey[300],
        borderRadius: radius,
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: colors.mintDeep.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        child: _content(fg, labelSize, iconSize),
      ),
    );
  }

  Widget _buildSecondary(
    AppColorScheme colors,
    BorderRadius radius,
    double labelSize,
    double iconSize,
  ) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.mintBg,
        padding: EdgeInsets.zero,
        side: BorderSide(
          color: colors.mintDeep.withValues(alpha: 0.3),
          width: 1.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      child: _content(colors.mintDeep, labelSize, iconSize),
    );
  }

  Widget _content(Color color, double labelSize, double iconSize) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: iconSize, color: color),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: labelSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
