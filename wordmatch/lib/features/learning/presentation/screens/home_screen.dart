import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordmatch/core/audio/sherpa_tts_engine.dart';
import 'package:wordmatch/core/constants/app_colors.dart';
import 'package:wordmatch/core/constants/app_sizes.dart';
import 'package:wordmatch/core/constants/app_strings.dart';
import 'package:wordmatch/core/router/app_router.dart';
import 'package:wordmatch/core/theme/app_color_scheme.dart';
import 'package:wordmatch/core/theme/app_fonts.dart';
import 'package:wordmatch/core/theme/design_tokens.dart';
import 'package:wordmatch/features/game/data/repositories/game_provider.dart';
import 'package:wordmatch/features/game/presentation/screens/game_screen.dart';
import 'package:wordmatch/features/learning/domain/services/plan_service.dart';
import 'package:wordmatch/features/learning/domain/services/sm2_service.dart';
import 'package:wordmatch/features/today/data/daily_content_service.dart';
import 'package:wordmatch/features/today/domain/models/daily_word.dart';
import 'package:wordmatch/features/today/presentation/providers/daily_content_provider.dart';
import 'package:wordmatch/features/wordbook/data/datasources/local_word_datasource.dart';
import 'package:wordmatch/features/wordbook/data/models/word.dart';
import 'package:wordmatch/shared/utils/haptic_util.dart';
import 'package:wordmatch/shared/widgets/app_button.dart';
import 'package:wordmatch/shared/widgets/app_card.dart';
import 'package:wordmatch/shared/widgets/app_chip.dart';
import 'package:wordmatch/shared/widgets/app_logo.dart';
import 'package:wordmatch/shared/widgets/entrance_reveal.dart';
import 'package:wordmatch/shared/widgets/gradient_page_header.dart';
import 'package:wordmatch/shared/widgets/speak_button.dart';

/// 学习 Tab（底部导航「学习」页内容）
class LearnTab extends ConsumerStatefulWidget {
  const LearnTab({super.key});

  @override
  ConsumerState<LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends ConsumerState<LearnTab> {
  LearningPlan? _currentPlan;
  DailyTask? _dailyTask;
  DailyTaskState? _taskState;
  bool _isLoading = true;
  int _masteredCount = 0;
  int _learnedCount = 0;
  List<BookInfo> _books = const [];
  int? _userDailyNewWords;
  int _pairCount = 8; // 每局配对数

  static const _pairCountPrefsKey = 'pref_pair_count';

  @override
  void initState() {
    super.initState();
    _initPlan();
    _loadPairCount();
  }

  Future<void> _loadPairCount() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _pairCount = prefs.getInt(_pairCountPrefsKey) ?? 8;
      });
    }
  }

  Future<void> _savePairCount(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pairCountPrefsKey, value);
  }

  Future<void> _initPlan() async {
    try {
      // 读取本地学习进度（启动时已加载到内存）
      final storage = ref.read(progressStorageProvider);
      _masteredCount = storage.getMasteredCount();
      _learnedCount = storage.getLearnedCount();

      _books = await ref.read(wordbookRepositoryProvider).getAvailableBooks();

      // 加载今日任务状态
      _taskState = storage.getDailyTaskState();
      // 校验 bookId 一致性
      if (_taskState != null &&
          _taskState!.bookId != ref.read(currentBookIdProvider)) {
        _taskState = null;
        await storage.clearDailyTaskState();
      }

      // 加载用户保存的每日新词设置
      final planSettings = storage.getPlanSettings();
      _userDailyNewWords = planSettings?['dailyNewWords'] as int?;

      // 直接通过仓库加载词库（绕过 wordListProvider，避免 Riverpod 状态卡死）
      final bookId = ref.read(currentBookIdProvider);
      final repo = ref.read(wordbookRepositoryProvider);
      final words = await repo
          .loadBook(bookId)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              debugPrint('[_initPlan] 词库加载超时!');
              return <Word>[];
            },
          );

      if (words.isNotEmpty) {
        final allProgress = storage.getAllProgress();

        final plan = PlanService.generatePlan(
          bookId: bookId,
          examDate: DateTime.now().add(const Duration(days: 90)),
          dailyMinutes: 30,
          totalWords: words.length,
          masteredWords: _masteredCount,
          allProgress: allProgress,
          dailyNewWordsOverride: _userDailyNewWords,
        );
        final task = PlanService.generateDailyTask(
          plan: plan,
          allWords: words,
          allProgress: allProgress,
          existingTaskState: _taskState,
        );
        if (mounted) {
          setState(() {
            _currentPlan = plan;
            _dailyTask = task;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e, st) {
      debugPrint('[_initPlan] 初始化失败: $e');
      debugPrint('[_initPlan] 堆栈: $st');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // 渐变头部（固定顶部，统一规格）
                  EntranceReveal(
                    beginOffset: const Offset(0, -0.12),
                    child: _buildHeader(context),
                  ),
                  const SizedBox(height: 4),

                  // 内容区：内容自然高度自上而下排布，超出视口时回落为滚动，
                  // 小屏也能完整读到每日一词；高度富余时空白留在页面底部。
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _initPlan,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSizes.pagePaddingH,
                            ),
                            sliver: SliverFillRemaining(
                              hasScrollBody: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 词库选择面板（标签快切 + 自定义导入）
                                  EntranceReveal(
                                    delay: const Duration(milliseconds: 60),
                                    child: _buildBookTagPanel(context),
                                  ),
                                  const SizedBox(height: 4),

                                  // 今日词汇（每日一词）：前置展示，无需滚动即可完整阅读
                                  EntranceReveal(
                                    delay: const Duration(milliseconds: 130),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildTtsBanner(),
                                        _buildDailyWord(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),

                                  // 今日计划卡：自然高度紧凑呈现，不再拉伸吸满剩余空间
                                  EntranceReveal(
                                    delay: const Duration(milliseconds: 200),
                                    child: _buildUnifiedCard(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 底部固定操作区（SafeArea 底部，保证不被 Home 指示条遮挡）
                  EntranceReveal(
                    delay: const Duration(milliseconds: 240),
                    beginOffset: const Offset(0, 0.3),
                    child: _buildBottomActions(context),
                  ),
                ],
              ),
      ),
    );
  }

  /// 底部固定操作区：主按钮 + 次要按钮。
  ///
  /// 不再自带阴影：底部导航已是悬浮层，这里若再叠一条带阴影的底栏会出现
  /// 「双底栏」。只保留与导航之间的间距，让按钮直接落在页面背景上。
  Widget _buildBottomActions(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        AppSizes.pagePaddingH,
        AppSpacing.xs,
        AppSizes.pagePaddingH,
        AppSpacing.xs,
      ),
      color: colors.background,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 主按钮（根据任务状态切换，标签与图标对齐设计稿）
            if (_dailyTask?.canAdvancePlan == true)
              _buildGradientButton(
                onPressed: () {
                  HapticUtil.buttonTap();
                  _advanceToNextPlan();
                },
                icon: Icons.arrow_forward_rounded,
                label: '进入下一计划 →',
              )
            else if (_dailyTask?.canPlayGame == true)
              _buildGradientButton(
                onPressed: () {
                  HapticUtil.buttonTap();
                  _startNewWordGame();
                },
                icon: Icons.sports_esports_rounded,
                label: '开始消消乐 →',
              )
            else if (_dailyTask != null &&
                _dailyTask!.newWords.isNotEmpty &&
                !(_dailyTask?.hasLearnedToday ?? false))
              _buildGradientButton(
                onPressed: () {
                  HapticUtil.buttonTap();
                  _startNewWordLearning(context);
                },
                icon: Icons.auto_stories_rounded,
                label: '开始学习 (${_dailyTask?.newWordsTarget ?? 0}词) →',
              )
            else if (_dailyTask != null && _dailyTask!.reviewWords.isNotEmpty)
              _buildGradientButton(
                onPressed: () {
                  HapticUtil.buttonTap();
                  _startReview(context);
                },
                icon: Icons.refresh_rounded,
                label: '开始复习 →',
              )
            else
              _buildGradientButton(
                onPressed: null,
                icon: Icons.check_circle_rounded,
                label: '今日任务已完成 ✓',
              ),

            // 次要按钮（词串烧 + 摸鱼刷词），可横向并排节省纵向空间
            if ((_dailyTask?.newWords.isNotEmpty == true) ||
                (_dailyTask?.reviewWords.isNotEmpty == true)) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  if (_dailyTask?.newWords.isNotEmpty == true) ...[
                    Expanded(
                      child: _buildGhostButton(
                        onPressed: () {
                          HapticUtil.buttonTap();
                          Navigator.of(context).pushNamed(
                            AppRouter.wordChainStory,
                            arguments: WordChainStoryArgs(
                              todaysWords: _dailyTask!.newWords,
                              bookName: _bookName(
                                ref.read(currentBookIdProvider),
                              ),
                            ),
                          );
                        },
                        icon: Icons.menu_book_rounded,
                        label: '词串烧 (${_dailyTask!.newWords.length}词)',
                      ),
                    ),
                  ],
                  if ((_dailyTask?.reviewWords.isNotEmpty == true) ||
                      (_dailyTask?.newWords.isNotEmpty == true)) ...[
                    if (_dailyTask?.newWords.isNotEmpty == true)
                      const SizedBox(width: 8),
                    Expanded(
                      child: _buildGhostButton(
                        onPressed: () {
                          HapticUtil.buttonTap();
                          final words = [
                            ...?_dailyTask?.reviewWords,
                            ...?_dailyTask?.newWords,
                          ];
                          Navigator.of(context).pushNamed(
                            AppRouter.wordStream,
                            arguments: WordStreamArgs(
                              words: words,
                              mode: 'today',
                            ),
                          );
                        },
                        icon: Icons.swipe_rounded,
                        label:
                            '摸鱼刷词 (${[...?_dailyTask?.reviewWords, ...?_dailyTask?.newWords].length}词)',
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 渐变头部区域（统一规格，与各子页面 header 一致）
  Widget _buildHeader(BuildContext context) {
    return const GradientPageHeader(
      title: AppStrings.appName,
      subtitle: '玩着玩着，单词就记住了',
      showBackButton: false,
      leading: AppLogoStatic(size: 40),
    );
  }

  /// 词库选择面板：标签快切 + 自定义导入入口
  Widget _buildBookTagPanel(BuildContext context) {
    final colors = context.appColors;
    final currentBookId = ref.read(currentBookIdProvider);
    final currentBook = _books.firstWhere(
      (b) => b.id == currentBookId,
      orElse: () =>
          const BookInfo(id: '', name: '', wordCount: 0, available: true),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题行
        Row(
          children: [
            Icon(Icons.library_books_outlined, size: 14, color: colors.ink),
            const SizedBox(width: 5),
            Text(
              '词库',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
            const Spacer(),
            if (currentBook.id.isNotEmpty)
              Text(
                '${currentBook.name} · ${currentBook.wordCount}词',
                style: TextStyle(
                  fontSize: 11,
                  color: colors.inkSoft,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        const SizedBox(height: 9),
        // 单行横滑：自定义入口紧跟内置词库，避免落单换行。
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final book in _books) ...[
                _buildBookTag(book, selected: book.id == currentBookId),
                const SizedBox(width: 6),
              ],
              _buildAddCustomTag(),
            ],
          ),
        ),
      ],
    );
  }

  /// 单个词库标签（统一 AppChip）
  Widget _buildBookTag(BookInfo book, {required bool selected}) {
    final dotColor = _bookTagColor(book.id);
    return AppChip(
      label: _bookShortName(book),
      selected: selected,
      dotColor: dotColor,
      trailing: '${book.wordCount}',
      onTap: () {
        HapticUtil.buttonTap();
        if (book.id != ref.read(currentBookIdProvider)) {
          ref.read(currentBookIdProvider.notifier).setBookId(book.id);
          _initPlan();
        }
      },
    );
  }

  /// 「自定义」导入入口标签
  Widget _buildAddCustomTag() {
    final colors = context.appColors;
    return InkWell(
      onTap: () async {
        HapticUtil.buttonTap();
        final result = await Navigator.of(
          context,
        ).pushNamed(AppRouter.importWordbook);
        if (result == true) _initPlan();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        alignment: Alignment.center,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.amberBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.amber, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 14, color: colors.amberInk),
            const SizedBox(width: 3),
            Text(
              '自定义',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.amberInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _bookName(String bookId) {
    switch (bookId) {
      case 'gaokao':
        return '高考词汇';
      case 'cet4':
        return '四级词汇';
      case 'cet6':
        return '六级词汇';
      case 'kaoyan':
        return '考研词汇';
      case 'it':
        return 'IT技术词汇';
      default:
        return '自定义词库';
    }
  }

  /// 标签短名（用于标签展示）
  String _bookShortName(BookInfo book) {
    if (book.isCustom) return book.name;
    switch (book.id) {
      case 'gaokao':
        return '高考';
      case 'cet4':
        return '四级';
      case 'cet6':
        return '六级';
      case 'kaoyan':
        return '考研';
      case 'it':
        return 'IT';
      default:
        return book.name;
    }
  }

  /// 标签圆点配色（年轻化辅助色）
  Color _bookTagColor(String bookId) {
    final colors = context.appColors;
    switch (bookId) {
      case 'gaokao':
        return colors.mintDeep;
      case 'cet4':
        return AppColors.sky;
      case 'cet6':
        return AppColors.lilac;
      case 'kaoyan':
        return AppColors.coral;
      case 'it':
        return colors.inkSoft;
      default:
        return colors.amber;
    }
  }

  /// 整合卡：今日计划（进度统计 + 任务入口，合并为一张绿色渐变卡）
  Widget _buildUnifiedCard(BuildContext context) {
    final learnedDone = _dailyTask?.hasLearnedToday == true;
    final reviewDone = _dailyTask?.hasPlayedGameToday == true;
    final newTarget = _dailyTask?.newWordsTarget ?? 0;
    final reviewTarget = _dailyTask?.reviewWordsTarget ?? 0;
    final dueReview = _currentPlan?.reviewDebt ?? 0;
    final newLearned = _taskState?.learnedWordIds.length ?? 0;

    final colors = context.appColors;
    return Container(
      // 浅薄荷卡面：与白卡片/导航同一材质语言，品牌绿只作点缀。
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.card, colors.mintBg],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.mintDeep.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // 装饰光晕
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    colors.mintDeep.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 头部：sparkle 图标 + 标题 + 调整按钮
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: colors.mintDeep.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.mintDeep.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 15,
                        color: colors.mintDeep,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '今日计划',
                      style: TextStyle(
                        color: colors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    // 「每局词数」摘要内联进头部行（原独立一行，省一行高度），点击同样进入计划设置
                    InkWell(
                      onTap: () {
                        HapticUtil.buttonTap();
                        _showPlanSettings();
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.view_module_rounded,
                              size: 13,
                              color: colors.inkSoft,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '每局 $_pairCount 对',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    InkWell(
                      onTap: () {
                        HapticUtil.buttonTap();
                        _showPlanSettings();
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors.mintDeep.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: colors.mintDeep.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: colors.mintDeep,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // 3 个进度统计（玻璃拟态）
                Row(
                  children: [
                    Expanded(
                      child: _buildUcStat('$_learnedCount', '已学习', false),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildUcStat('$_masteredCount', '已掌握', true),
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: _buildUcStat('$dueReview', '待复习', false)),
                  ],
                ),
                // 渐变分隔线
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        colors.mintDeep.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                // 2 个任务卡（并排，可点击）
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildUcTask(
                        icon: Icons.add_rounded,
                        num: newTarget,
                        label: '今日新词',
                        cta: learnedDone
                            ? '已完成 ✓'
                            : (newLearned > 0
                                  ? '继续 $newLearned/$newTarget'
                                  : '开始学习 →'),
                        isPrimary: !learnedDone,
                        onTap: learnedDone
                            ? null
                            : () {
                                HapticUtil.buttonTap();
                                if (_dailyTask?.canAdvancePlan == true) {
                                  _advanceToNextPlan();
                                } else {
                                  _startNewWordLearning(context);
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildUcTask(
                        icon: Icons.refresh_rounded,
                        num: reviewTarget,
                        label: '今日复习',
                        cta: reviewDone
                            ? '已完成 ✓'
                            : (reviewTarget > 0 ? '开始复习 →' : '无需复习'),
                        isPrimary: false,
                        onTap: (reviewTarget > 0 && !reviewDone)
                            ? () {
                                HapticUtil.buttonTap();
                                _startReview(context);
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 整合卡：单个进度统计（玻璃拟态）
  Widget _buildUcStat(String num, String label, bool isMaster) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        gradient: isMaster
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.mintDeep.withValues(alpha: 0.14),
                  colors.mintDeep.withValues(alpha: 0.06),
                ],
              )
            : null,
        color: isMaster ? null : colors.mintDeep.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMaster
              ? colors.mintDeep.withValues(alpha: 0.30)
              : colors.mintDeep.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          Text(
            num,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: colors.mintDeep,
              height: 1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: colors.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// 整合卡：单个任务卡（可点击，紧凑两行式：图标+标签+状态 / 大数字）
  Widget _buildUcTask({
    required IconData icon,
    required int num,
    required String label,
    required String cta,
    required bool isPrimary,
    required VoidCallback? onTap,
  }) {
    final colors = context.appColors;
    // 主卡 CTA：浅色下把品牌绿压深保证小字可读；深色下用提亮绿。
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctaColor = isPrimary
        ? (isDark
              ? colors.mintDeep
              : Color.alphaBlend(
                  Colors.black.withValues(alpha: 0.25),
                  colors.mintDeep,
                ))
        : colors.inkSoft;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(9, 7, 9, 3),
        decoration: BoxDecoration(
          gradient: isPrimary
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.mintDeep.withValues(alpha: 0.14),
                    colors.mintDeep.withValues(alpha: 0.05),
                  ],
                )
              : null,
          color: isPrimary ? null : colors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isPrimary
                ? colors.mintDeep.withValues(alpha: 0.32)
                : colors.mintDeep.withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    gradient: isPrimary
                        ? LinearGradient(
                            colors: [colors.mintLight, colors.mintDeep],
                          )
                        : null,
                    color: isPrimary ? null : colors.mintBg,
                    borderRadius: BorderRadius.circular(7),
                    border: isPrimary
                        ? null
                        : Border.all(
                            color: colors.mintDeep.withValues(alpha: 0.18),
                          ),
                  ),
                  child: Icon(
                    icon,
                    size: 13,
                    color: isPrimary ? colors.ink : colors.mintDeep,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                    ),
                  ),
                ),
                Text(
                  cta,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ctaColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '$num',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colors.ink,
                height: 1,
                letterSpacing: -0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 离线语音引擎进度/错误条：引擎就绪后自动隐藏（自「今日」页合并）。
  Widget _buildTtsBanner() {
    final colors = context.appColors;
    return ValueListenableBuilder<bool>(
      valueListenable: SherpaTtsEngine.instance.ready,
      builder: (_, isReady, _) {
        if (isReady) return const SizedBox.shrink();
        return ValueListenableBuilder<String?>(
          valueListenable: SherpaTtsEngine.instance.status,
          builder: (_, status, _) {
            final isError = status != null && status.contains('失败');
            if (isError) {
              return _buildTtsErrorBanner(status);
            }
            return ValueListenableBuilder<double>(
              valueListenable: SherpaTtsEngine.instance.progress,
              builder: (_, p, _) {
                final pct = (p * 100).clamp(0, 100).toInt();
                return Container(
                  margin: const EdgeInsets.fromLTRB(0, 0, 0, 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.mintBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.mintDeep.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          value: p > 0 ? p : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          p > 0 ? '正在准备离线语音引擎 $pct%（仅需一次）…' : '正在准备离线语音引擎…',
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.mintDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  /// TTS 解压失败时的错误横幅，带「重试」按钮。
  Widget _buildTtsErrorBanner(String status) {
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 0, 0, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE57373).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: Color(0xFFE57373)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              status,
              style: const TextStyle(fontSize: 11, color: Color(0xFFC62828)),
            ),
          ),
          GestureDetector(
            onTap: () {
              // 重新触发解压（ensureReady 内部会清除旧目录后重新提取）
              SherpaTtsEngine.instance.ensureReady();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE57373),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '重试',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 今日词汇区块（原「今日」页的每日一词卡片）
  Widget _buildDailyWord() {
    final wordAsync = ref.watch(dailyWordProvider);
    final wordOverride = ref.watch(dailyWordOverrideProvider);
    return wordOverride != null
        ? _buildWordCard(wordOverride)
        : wordAsync.when(
            data: (w) => _buildWordCard(w),
            loading: () => const SizedBox(
              height: 140,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const SizedBox.shrink(),
          );
  }

  String _dateLabel() {
    final now = DateTime.now();
    return '${now.month}月${now.day}日';
  }

  Widget _buildWordCard(DailyWord w) {
    final colors = context.appColors;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.mintBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.star, size: 11, color: colors.mintDeep),
                    const SizedBox(width: 3),
                    Text(
                      '每日一词 · 高频考点',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: colors.mintDeep,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                _dateLabel(),
                style: TextStyle(fontSize: 10, color: colors.inkFaint),
              ),
              // 「换一个」收进头部行：图标化，省一整行按钮高度
              InkWell(
                onTap: () async {
                  HapticUtil.buttonTap();
                  final next = await DailyContentService.getRandomWord(w);
                  if (mounted) {
                    ref.read(dailyWordOverrideProvider.notifier).set(next);
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 16,
                    color: colors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                w.word,
                style: TextStyle(
                  fontFamily: AppFonts.display,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                w.phonetic,
                style: TextStyle(fontSize: 12, color: colors.inkSoft),
              ),
              const Spacer(),
              SpeakButton(
                text: w.word,
                color: colors.mintDeep,
                size: 30,
                iconSize: 16,
                icon: Icons.volume_up,
              ),
              const SizedBox(width: 8),
              // 「加入生词本」图标化（发音按钮右侧）
              InkWell(
                onTap: () async {
                  HapticUtil.buttonTap();
                  final storage = ref.read(progressStorageProvider);
                  await storage.addWrongWord(
                    wordId: '${w.word}_daily',
                    bookId: 'daily',
                    context: '每日一词收藏',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('已将「${w.word}」加入生词本'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colors.mintBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.mintDeep.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: colors.mintDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${w.pos} ${w.meaning}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.mintDeep,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.mintBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.mintLight.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        '"${w.example}"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.ink,
                          height: 1.6,
                        ),
                      ),
                    ),
                    if (w.example.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      SpeakButton(
                        text: w.example,
                        color: colors.mintDeep,
                        size: 28,
                        iconSize: 14,
                        icon: Icons.volume_up,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                // 译文与出处合并为一行区域（限 2 行），节省卡片高度
                Text(
                  w.source.isEmpty
                      ? w.exampleTrans
                      : '${w.exampleTrans}  📝 ${w.source}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.inkSoft,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 每局词数摘要已内联进今日计划卡头部行（见 _buildUnifiedCard）。

  /// 渐变主按钮（统一 AppButton，品牌渐变）
  Widget _buildGradientButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
  }) {
    return AppButton(onPressed: onPressed, icon: icon, label: label);
  }

  /// 次要 ghost 按钮（描边风格，用于词串烧等次要操作）
  Widget _buildGhostButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
  }) {
    return AppButton(
      onPressed: onPressed,
      icon: icon,
      label: label,
      variant: AppButtonVariant.secondary,
      size: AppButtonSize.sm,
    );
  }

  void _startNewWordLearning(BuildContext context) {
    if (_dailyTask == null || _dailyTask!.newWords.isEmpty) return;
    Navigator.of(context).pushNamed(
      AppRouter.newWord,
      arguments: NewWordArgs(
        words: _dailyTask!.newWords,
        onComplete: () {
          // 新词学完后标记学习完成
          Navigator.of(context).pop();
          _markLearningCompleted();
        },
        onRecognitionComplete: (recognizedList) {
          // 根据用户自评保存初始 SM-2 进度
          _saveNewWordRecognition(recognizedList);
        },
      ),
    );
  }

  /// 标记新词学习完成
  Future<void> _markLearningCompleted() async {
    if (_dailyTask == null) return;
    final storage = ref.read(progressStorageProvider);
    final wordIds = _dailyTask!.newWords.map((w) => w.id).toList();

    _taskState = DailyTaskState(
      bookId: ref.read(currentBookIdProvider),
      date: DateTime.now(),
      learningCompleted: true,
      learnedWordIds: wordIds,
    );
    await storage.saveDailyTaskState(_taskState!);

    setState(() {
      _dailyTask = _dailyTask?.copyWith(taskState: _taskState);
    });
  }

  /// 学完新词后的消消乐（使用今日刚学的新词）
  Future<void> _startNewWordGame() async {
    if (_dailyTask == null || _taskState == null) return;
    final wordIds = _taskState!.learnedWordIds.toSet();
    final result = await Navigator.of(context).pushNamed(
      AppRouter.game,
      arguments: GameScreenArgs(
        pairCount: _pairCount,
        bookId: ref.read(currentBookIdProvider),
        newWordIds: wordIds,
        markDailyGameCompleted: true,
      ),
    );
    // 游戏完成后点击「进入下一个学习任务」：推进到下一计划并直接进入新词学习
    if (result == 'advance_next') {
      await _advanceToNextPlan();
      if (!mounted) return;
      _startNewWordLearning(context);
      return;
    }
    // 其它情况：返回后刷新状态
    _initPlan();
  }

  /// 根据新词学习的自评结果保存初始 SM-2 进度
  Future<void> _saveNewWordRecognition(List<bool> recognizedList) async {
    if (_dailyTask == null) return;
    final storage = ref.read(progressStorageProvider);
    final bookId = ref.read(currentBookIdProvider);

    final learnedCount = recognizedList.length > _dailyTask!.newWords.length
        ? _dailyTask!.newWords.length
        : recognizedList.length;

    final updated = <WordProgress>[];
    for (var i = 0; i < learnedCount; i++) {
      final word = _dailyTask!.newWords[i];
      final recognized = recognizedList[i];
      var progress = storage.getProgress(word.id);
      progress ??= WordProgress.newWord(word.id, bookId);

      // "认识"→ Q=4（初步了解但还需巩固），"不认识"→ Q=0（完全陌生）
      final quality = recognized ? 4 : 0;
      updated.add(Sm2Service.updateProgress(progress, quality));
    }
    // 一次性落盘，避免逐词写入反复序列化整份进度
    await storage.updateAllProgress(updated);

    // 记录今日新词学习量（每个新词约 0.7 分钟）
    if (learnedCount > 0) {
      await storage.recordDailyActivity(
        newWords: learnedCount,
        minutes: (learnedCount * 0.7).round(),
      );
    }
  }

  void _startReview(BuildContext context) {
    if (_dailyTask == null || _dailyTask!.reviewWords.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('今日无需复习，明天再来吧！')));
      return;
    }
    final reviewWordIds = _dailyTask!.reviewWords.map((w) => w.id).toSet();
    Navigator.of(context)
        .pushNamed(
          AppRouter.game,
          arguments: GameScreenArgs(
            pairCount: _pairCount,
            bookId: ref.read(currentBookIdProvider),
            reviewWordIds: reviewWordIds,
          ),
        )
        .then((_) => _initPlan());
  }

  /// 推进到下一个学习计划
  Future<void> _advanceToNextPlan() async {
    final storage = ref.read(progressStorageProvider);
    await storage.clearDailyTaskState();
    _taskState = null;
    await _initPlan();
    HapticUtil.levelComplete();
  }

  /// 显示计划设置弹窗
  void _showPlanSettings() {
    final currentNewWords = _currentPlan?.dailyNewWords ?? 10;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _PlanSettingsSheet(
        currentNewWords: currentNewWords,
        currentPairCount: _pairCount,
        onConfirm: (newCount, pairCount) async {
          final storage = ref.read(progressStorageProvider);
          await storage.savePlanSettings(
            bookId: ref.read(currentBookIdProvider),
            examDate: DateTime.now().add(const Duration(days: 90)),
            dailyMinutes: 30,
            dailyNewWords: newCount,
          );
          await _savePairCount(pairCount);
          if (!mounted) return;
          setState(() {
            _userDailyNewWords = newCount;
            _pairCount = pairCount;
          });
          _initPlan();
        },
      ),
    );
  }
}

/// 学习计划设置弹窗
class _PlanSettingsSheet extends StatefulWidget {
  final int currentNewWords;
  final int currentPairCount;
  final void Function(int newCount, int pairCount) onConfirm;

  const _PlanSettingsSheet({
    required this.currentNewWords,
    required this.currentPairCount,
    required this.onConfirm,
  });

  @override
  State<_PlanSettingsSheet> createState() => _PlanSettingsSheetState();
}

class _PlanSettingsSheetState extends State<_PlanSettingsSheet> {
  late int _selectedNewWords;
  late int _selectedPairCount;

  static const _presets = [0, 5, 10, 15, 20, 30, 50];
  static const _pairPresets = [4, 8, 12, 18];

  @override
  void initState() {
    super.initState();
    _selectedNewWords = widget.currentNewWords.clamp(0, 50);
    _selectedPairCount = widget.currentPairCount;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部拖拽条
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('调整学习计划', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            '每天学习新词数量，复习词由系统自动安排',
            style: TextStyle(color: colors.inkSoft, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // 每日新词量选择
          const Text(
            '每日新词',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presets.map((count) {
              final selected = count == _selectedNewWords;
              return ChoiceChip(
                label: count == 0 ? const Text('佛系躺平') : Text('$count 词'),
                selected: selected,
                onSelected: (_) => setState(() => _selectedNewWords = count),
                selectedColor: colors.mintBg,
                labelStyle: TextStyle(
                  color: selected ? colors.ink : colors.inkSoft,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
                side: BorderSide(
                  color: selected ? colors.mintDeep : colors.border,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // 自定义滑块
          Row(
            children: [
              Text('0', style: TextStyle(color: colors.inkSoft, fontSize: 12)),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: colors.mintDeep,
                    inactiveTrackColor: colors.mintBg,
                    thumbColor: colors.mintDeep,
                    overlayShape: SliderComponentShape.noOverlay,
                  ),
                  child: Slider(
                    value: _selectedNewWords.toDouble(),
                    min: 0,
                    max: 50,
                    divisions: 10,
                    onChanged: (v) =>
                        setState(() => _selectedNewWords = v.round()),
                  ),
                ),
              ),
              Text('50', style: TextStyle(color: colors.inkSoft, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),

          // 预估提示
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.mintDeep.withValues(alpha: 0.08),
                  colors.mintDeep.withValues(alpha: 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colors.mintBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: colors.mintDeep,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _selectedNewWords == 0
                        ? '今天就和老朋友叙叙旧，不见新朋友啦🌿'
                        : '预计每天学习 ${(_selectedNewWords * 0.7).round()} 分钟',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 每局配对数
          const Text(
            '每局配对数',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(_pairPresets.length, (idx) {
              final count = _pairPresets[idx];
              final selected = count == _selectedPairCount;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: idx == 0 ? 0 : 3,
                    right: idx == _pairPresets.length - 1 ? 0 : 3,
                  ),
                  child: AppChip(
                    label: '$count对',
                    selected: selected,
                    center: true,
                    onTap: () => setState(() => _selectedPairCount = count),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),

          // 确认按钮（渐变）
          SizedBox(
            width: double.infinity,
            height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: colors.headerGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: colors.mintDeep.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  widget.onConfirm(_selectedNewWords, _selectedPairCount);
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '确定',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
