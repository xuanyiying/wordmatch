import 'package:flutter/material.dart';
import 'package:wordmatch/core/theme/app_color_scheme.dart';
import 'package:wordmatch/features/feed/presentation/screens/feed_screen.dart';
import 'package:wordmatch/features/learning/presentation/screens/home_screen.dart';
import 'package:wordmatch/features/profile/presentation/screens/profile_screen.dart';
import 'package:wordmatch/features/today/presentation/screens/today_screen.dart';

/// 应用主框架：底部导航四 Tab（学习 / 今日 / 资讯 / 我的）
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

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
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                _navItem(0, Icons.menu_book_outlined, Icons.menu_book, '学习'),
                _navItem(1, Icons.star_outline, Icons.star, '今日'),
                _navItem(2, Icons.article_outlined, Icons.article, '资讯'),
                _navItem(3, Icons.person_outline, Icons.person, '我的'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData inactive, IconData active, String label) {
    final selected = _index == i;
    final colors = context.appColors;
    return Expanded(
      child: Semantics(
        // 未选中项仅显示图标，补上语义标签保证无障碍可读。
        label: label,
        button: true,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => setState(() => _index = i),
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: AnimatedContainer(
                // 弹性伸缩：选中项展开为「图标+文字」胶囊，其余项缩成纯图标。
                // 宽度与位置由 AnimatedSize + AnimatedContainer 连续过渡，
                // 各项始终等分 Expanded，总宽保持不变。
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: selected ? 14 : 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: [colors.mintLight, colors.mintDeep],
                        )
                      : null,
                  borderRadius: const BorderRadius.all(Radius.circular(14)),
                ),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.center,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.7,
                          end: 1.0,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: selected
                        ? Row(
                            key: const ValueKey('selected'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _JellyIcon(
                                icon: active,
                                selected: true,
                                color: colors.ink,
                              ),
                              const SizedBox(width: 5),
                              // 大字号下限宽省略，避免胶囊超出 Expanded 宽度溢出。
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: colors.ink,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Icon(
                            inactive,
                            key: const ValueKey('unselected'),
                            color: colors.inkFaint,
                            size: 23,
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
}

/// 导航图标：选中切换时以果冻式弹性曲线弹出。
class _JellyIcon extends StatelessWidget {
  const _JellyIcon({
    required this.icon,
    required this.selected,
    required this.color,
  });

  final IconData icon;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // begin 随选中状态变化触发重播：新选中时从 0.5 弹到 1.0，
    // 取消选中时保持 1.0 不再跳动。缩放仅作用于绘制，不影响布局宽度。
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: selected ? 0.5 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Icon(icon, color: color, size: 23),
    );
  }
}
