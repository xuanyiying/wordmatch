import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/app_fonts.dart';
import 'package:wordmatch/features/game/domain/services/root_engine.dart';

/// 词根药丸标注 —「果冻气泡」方向
///
/// 把 [RootBreakdown] 的形态三段（前缀 / 词根 / 后缀）画成三颗小药丸并排，
/// 每颗下方标注中文义。这是「装饰必须是信息」的落地：每颗药丸都是一个
/// 真实的构词成分，不是点缀。选中态时 [color] 传入白色，药丸随卡变白。
///
/// 只显示非空段：无前缀的单词不会出现空槽，避免占位噪音。
class MorphologyAnnotation extends StatelessWidget {
  final RootBreakdown breakdown;
  final Color color;
  final double maxWidth;

  const MorphologyAnnotation({
    super.key,
    required this.breakdown,
    required this.color,
    required this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final segments = <_Segment>[];
    if (breakdown.prefix.isNotEmpty) {
      segments.add(_Segment(breakdown.prefix, breakdown.prefixMeaning));
    }
    if (breakdown.root.isNotEmpty) {
      segments.add(_Segment(breakdown.root, breakdown.rootMeaning));
    }
    if (breakdown.suffix.isNotEmpty) {
      segments.add(_Segment(breakdown.suffix, breakdown.suffixMeaning));
    }
    if (segments.isEmpty) return const SizedBox.shrink();

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              _PillView(segment: segments[i], color: color),
            ],
          ],
        ),
      ),
    );
  }
}

class _Segment {
  final String form;
  final String meaning;

  const _Segment(this.form, this.meaning);
}

class _PillView extends StatelessWidget {
  final _Segment segment;
  final Color color;

  const _PillView({required this.segment, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            segment.form,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 10,
              height: 1.1,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          if (segment.meaning.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                segment.meaning,
                style: TextStyle(
                  fontSize: 8,
                  height: 1.1,
                  color: color.withValues(alpha: 0.78),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
