import 'package:flutter/material.dart';
import 'package:wordmatch/core/constants/app_colors.dart';
import 'package:wordmatch/core/theme/app_color_scheme.dart';
import 'package:wordmatch/core/theme/design_tokens.dart';
import 'package:wordmatch/features/feed/presentation/screens/feed_screen.dart';
import 'package:wordmatch/features/learning/presentation/screens/home_screen.dart';
import 'package:wordmatch/features/profile/presentation/screens/profile_screen.dart';
import 'package:wordmatch/features/today/presentation/screens/today_screen.dart';
import 'package:wordmatch/shared/utils/haptic_util.dart';

/// 应用主框架：底部导航四 Tab（学习 / 今日 / 资讯 / 我的）
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// 导航栏高度与图标尺寸（无对应 token，与槽位高度一起固定）。
  static const double _navHeight = 62;
  static const double _iconSize = 23;

  /// 选中胶囊内的图标/文字色。
  ///
  /// 胶囊底色 `mintLight` 在浅色与深色下都偏亮，若跟随 `colors.ink`（深色下为
  /// 近白）对比度只有 1.4:1；固定用深墨绿可同时满足两种模式（5.7:1 / 8.8:1）。
  static const Color _capsuleInk = AppColors.ink;

  /// 四个 Tab 页面（保持常驻，IndexedStack 保留状态）
  final List<Widget> _screens = const [
    LearnTab(),
    TodayScreen(),
    FeedScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: _buildBottomNav(colors),
    );
  }

  /// 悬浮式底部导航：圆角、描边与阴影与卡片语言一致。
  ///
  /// 浅色下用「白 → 浅薄荷」轻量渐变，与页面白卡片同材质；深色下由
  /// [AppColorScheme.headerGradient] 提亮派生，保留品牌绿相又脱离页面背景。
  Widget _buildBottomNav(AppColorScheme colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
      child: Container(
        height: _navHeight,
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          gradient: _navGradient(colors, isDark),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : colors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.07),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            _navItem(0, Icons.menu_book_outlined, Icons.menu_book, '学习'),
            _navItem(1, Icons.star_outline, Icons.star, '今日'),
            _navItem(2, Icons.article_outlined, Icons.article, '资讯'),
            _navItem(3, Icons.person_outline, Icons.person, '我的'),
          ],
        ),
      ),
    );
  }

  /// 底色：浅色下用「白 → 浅薄荷」的轻量渐变，清爽不压色；
  /// 深色下由 header 渐变轻微提亮派生，避免与页面背景糊在一起。
  LinearGradient _navGradient(AppColorScheme colors, bool isDark) {
    if (!isDark) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.card, colors.mintBg],
      );
    }
    final source = colors.headerGradient;
    final stops = source.colors;
    const darkenStart = 0.18;
    const darkenEnd = 0.06;
    const lift = 0.12;

    Color tone(int i) {
      final t = stops.length == 1
          ? darkenStart
          : darkenStart + (darkenEnd - darkenStart) * i / (stops.length - 1);
      final darkened = Color.lerp(stops[i], Colors.black, t)!;
      return Color.lerp(darkened, Colors.white, lift)!;
    }

    return LinearGradient(
      begin: source.begin,
      end: source.end,
      colors: [for (var i = 0; i < stops.length; i++) tone(i)],
    );
  }

  Widget _navItem(int i, IconData inactive, IconData active, String label) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = _index == i;
    // 浅色底板偏白，未选中图标用次要文字色；深色底板用白色。
    final idleIcon = isDark
        ? Colors.white.withValues(alpha: 0.82)
        : colors.inkSoft;
    // 水波跟随底色明暗：亮胶囊上用深色，深色底板上用白色。
    final ripple = selected ? _capsuleInk : (isDark ? Colors.white : colors.ink);
    return Expanded(
      child: Semantics(
        // 未选中项仅显示图标，补上语义标签与点击动作保证无障碍可读、可激活。
        label: label,
        button: true,
        selected: selected,
        excludeSemantics: true,
        onTap: () => _select(i),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AnimatedContainer(
            // 等宽槽位内切换「胶囊（图标 + 文字）」与「纯图标」。
            duration: AppMotion.slow,
            curve: AppMotion.standard,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: selected ? colors.mintLight : null,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              // 浅色底板为白色，薄荷胶囊需要一圈描边才不与底板糊在一起。
              border: selected && !isDark
                  ? Border.all(
                      color: colors.mintDeep.withValues(alpha: 0.55),
                    )
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.18 : 0.10,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            // 水波绘制在胶囊底色之上，因此 InkWell 放在装饰容器内部并裁剪成胶囊形。
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                splashColor: ripple.withValues(alpha: 0.14),
                highlightColor: ripple.withValues(alpha: 0.08),
                onTap: () => _select(i),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: AppMotion.base,
                    switchInCurve: AppMotion.standard,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.85, end: 1.0)
                            .animate(animation),
                        child: child,
                      ),
                    ),
                    child: selected
                        ? Padding(
                            key: const ValueKey('selected'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _JellyIcon(
                                  icon: active,
                                  selected: true,
                                  color: _capsuleInk,
                                  size: _iconSize,
                                ),
                                const SizedBox(width: 5),
                                // 大字号下限宽省略，避免胶囊超出 Expanded 宽度溢出。
                                Flexible(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    softWrap: false,
                                    style: const TextStyle(
                                      fontSize: AppType.caption,
                                      fontWeight: FontWeight.w700,
                                      color: _capsuleInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Icon(
                            inactive,
                            key: const ValueKey('unselected'),
                            color: idleIcon,
                            size: _iconSize,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _select(int i) {
    if (_index == i) return;
    HapticUtil.buttonTap();
    setState(() => _index = i);
  }
}

/// 导航图标：选中切换时以弹性曲线弹出。
class _JellyIcon extends StatelessWidget {
  const _JellyIcon({
    required this.icon,
    required this.selected,
    required this.color,
    required this.size,
  });

  final IconData icon;
  final bool selected;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    // begin 随选中状态变化触发重播：新选中时从 0.5 弹到 1.0，
    // 取消选中时保持 1.0 不再跳动。缩放仅作用于绘制，不影响布局宽度。
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: selected ? 0.5 : 1.0, end: 1.0),
      duration: AppMotion.emphasis,
      curve: AppMotion.emphasisCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Icon(icon, color: color, size: size),
    );
  }
}
