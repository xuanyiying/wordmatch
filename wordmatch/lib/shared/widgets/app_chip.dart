import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/app_color_scheme.dart';
import 'package:wordmatch/core/theme/design_tokens.dart';

/// 统一可选芯片 —— 替换词库标签、每局词数、筛选等自绘 chip。
///
/// 选中态使用品牌渐变（薄荷），未选中为描边卡；最小高度 44 保证触控面积。
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.dotColor,
    this.trailing,
    this.center = false,
    this.semanticLabel,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// 左侧色点（如词库主题色）。
  final Color? dotColor;

  /// 右侧附加文字（如词数）。
  final String? trailing;

  /// 内容是否居中（用于等宽排列的选择器）。
  final bool center;

  /// 无障碍标签，默认使用 [label]。
  final String? semanticLabel;

  /// 紧凑模式（横向筛选工具栏），高度约 40，较小内边距。
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fg = selected ? colors.ink : colors.inkSoft;
    final radius = BorderRadius.circular(AppRadius.sm);

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: selected
                ? LinearGradient(colors: [colors.mintLight, colors.mintDeep])
                : null,
            color: selected ? null : colors.card,
            borderRadius: radius,
            border:
                selected ? null : Border.all(color: colors.border, width: 1.5),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: colors.mintDeep.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Container(
              constraints: BoxConstraints(minHeight: dense ? 40 : 44),
              padding: EdgeInsets.symmetric(
                horizontal: dense ? 10 : 12,
                vertical: dense ? 8 : 10,
              ),
              child: Row(
                mainAxisSize: center ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: center
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  if (dotColor != null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: center ? TextAlign.center : TextAlign.start,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      trailing!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: selected
                            ? colors.ink.withValues(alpha: 0.7)
                            : colors.inkFaint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
