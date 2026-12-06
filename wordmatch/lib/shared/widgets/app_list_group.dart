import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/app_color_scheme.dart';
import 'package:wordmatch/core/theme/design_tokens.dart';

/// 设置页列表分组：圆角卡片 + 子项间细分隔线。
///
/// 内部使用 [Material] 作为 ink 画布，保证 [ListTile] 的水波纹正常渲染。
class AppListGroup extends StatelessWidget {
  const AppListGroup({
    super.key,
    required this.children,
    this.dividerIndent = 56,
    this.dividerEndIndent = 12,
    this.margin,
  });

  final List<Widget> children;
  final double dividerIndent;
  final double dividerEndIndent;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) {
        rows.add(Divider(
          height: 1,
          thickness: 0.5,
          indent: dividerIndent,
          endIndent: dividerEndIndent,
          color: colors.divider,
        ));
      }
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      ),
    );
  }
}
