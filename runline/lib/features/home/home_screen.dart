import 'package:flutter/material.dart';

import '../../app/app_fonts.dart';
import '../../app/app_spacing.dart';
import '../../app/app_theme.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import '../settings/settings_screen.dart';
import '../route_drawing/route_drawing_screen.dart';
import '../route_recommendation/route_recommendation_screen.dart';
import '../running/running_screen.dart';
import '../running/running_goal.dart';
import '../running/history/running_record.dart';
import '../running/history/running_record_detail_screen.dart';
import '../running/history/running_history_repository.dart';
import 'running_goal_dialog.dart';
import 'weekly_goal.dart';
import '../../app/app_strings.dart';

/// 홈. 기준 시안: docs/design/RUNLINE_screens/03_home.png
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.signedIn = false, this.onLoginRequested});

  /// 로그인 여부 (MainShell의 세션 상태).
  final bool signedIn;

  /// 로그아웃 상태에서 상단 프로필을 눌렀을 때 (MainShell이 로그인 시트를 띄움).
  final VoidCallback? onLoginRequested;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// 이번 주 목표. 폰에 저장한 값을 읽기 전과 저장한 값이 없을 때는 기본 20 km.
  WeeklyGoal _goal = WeeklyGoal.fallback;

  /// 목표를 저장한 적이 있을 때만 진행 카드를 보여준다.
  bool _goalSaved = false;

  /// START 영역(위 여백 32 + START 176 + 아래 여백 24 + 남는 공간)의 최대 높이.
  /// 393×852에서는 최근 루트 카드가 없고 목표 카드가 작아도 남는 공간이 이보다 작아
  /// 하단 버튼이 탭바 위 16pt(시안 pb 99 - 탭바 83)에 붙는다. 더 긴 창에서만 상한이 걸린다.
  static const _maxStartAreaHeight = 420.0;

  /// 주간 목표 계산에 넣는 최소 거리 (0.1km).
  static const _minWeeklyRunMeters = 100.0;

  /// 이번 주(월~일) 완료 기록의 거리 합(km)과 러닝 횟수.
  late Future<({double km, int runs})> _weekly;
  late Future<bool> _hasAnyRecord;
  late Future<RunningRecord?> _recentRouteRecord;

  @override
  void initState() {
    super.initState();
    _loadWeeklyDistance();
    RunningHistory.completedRuns.addListener(_refreshWeeklyDistance);
    Future.wait([WeeklyGoalStore.load(), WeeklyGoalStore.isSaved()])
        .then((loaded) {
          if (!mounted) return;
          setState(() {
            _goal = loaded[0] as WeeklyGoal;
            _goalSaved = loaded[1] as bool;
          });
        });
  }

  /// 이번 주 목표 시트 (시안 05_weekly_goal). 저장하면 폰에 남는다.
  Future<void> _openGoalSheet(BuildContext context, double? weeklyKm) async {
    final goal = await showModalBottomSheet<WeeklyGoal>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.tokens.card,
      builder: (_) => WeeklyGoalSheet(initial: _goal, weeklyKm: weeklyKm),
    );
    if (goal == null || !context.mounted) return;
    setState(() => _goal = goal);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final saved = context.tr('주 {0}회 · {1}km로 저장했어요', {
      '0': goal.days,
      '1': goal.km,
    });
    final failed = context.tr('목표를 폰에 저장하지 못했어요. 다시 시도해주세요.');
    try {
      await WeeklyGoalStore.save(goal);
      if (mounted) setState(() => _goalSaved = true);
      messenger?.showSnackBar(SnackBar(content: Text(saved)));
    } catch (_) {
      messenger?.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  void dispose() {
    RunningHistory.completedRuns.removeListener(_refreshWeeklyDistance);
    super.dispose();
  }

  void _refreshWeeklyDistance() => setState(_loadWeeklyDistance);

  void _loadWeeklyDistance() {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    final finished = RunningHistory.open().then(
      (repository) => repository.list(finished: true),
    );
    _weekly = finished.then((records) {
      var meters = 0.0;
      var runs = 0;
      for (final record in records) {
        final start = record.startedAt.toLocal();
        // 0.1km 미만 기록은 기록으로 남기되 주간 목표 거리·횟수에는 넣지 않는다.
        if (record.distanceMeters < _minWeeklyRunMeters) continue;
        if (!start.isBefore(monday) && start.isBefore(nextMonday)) {
          meters += record.distanceMeters;
          runs++;
        }
      }
      return (km: meters / 1000, runs: runs);
    });
    _hasAnyRecord = finished.then((records) => records.isNotEmpty);
    // 최근 루트 카드: 루트를 따라 달린 가장 최근 완료 기록 (기존 저장 기록에서 읽기만 함)
    _recentRouteRecord = finished.then((records) {
      RunningRecord? latest;
      for (final record in records) {
        if (record.route == null) continue;
        if (latest == null || record.startedAt.isAfter(latest.startedAt)) {
          latest = record;
        }
      }
      return latest;
    });
  }

  Future<void> _setGoal(BuildContext context) async {
    final goal = await showDialog<RunningGoal>(
      context: context,
      builder: (_) => const RunningGoalDialog(),
    );
    if (!context.mounted || goal == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(
          name: RunningScreen.homeStartRunningRoute,
        ),
        builder: (_) => RunningScreen(goal: goal),
      ),
    );
  }

  /// 최근 루트 '다시 달리기': 기록에 저장된 코스로 루트 러닝 시작 전 화면을 연다.
  /// 추천 화면의 시작 버튼과 같은 조건(canRun)·같은 목표(코스 거리)를 쓴다.
  void _runAgain(BuildContext context, RunningRecord record) {
    final route = record.route;
    if (route == null || !route.canRun) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('이 기록의 코스 정보로는 다시 달릴 수 없어요.'))),
      );
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RouteStartScreen(
          route: route,
          goal: RunningGoal.distance(route.distanceKm),
        ),
      ),
    );
  }

  void _openSettings(BuildContext context) => Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => const SettingsScreen()));

  void _openRouteDrawing(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          settings: const RouteSettings(name: RouteDrawingScreen.routeName),
          builder: (_) => const RouteDrawingScreen(),
        ),
      );

  void _openHistory(BuildContext context) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => const RunningHistoryListScreen()),
  );

  void _openRecord(BuildContext context, RunningRecord record) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => RunningRecordDetailScreen(recordId: record.id),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ColoredBox(
      color: t.bg,
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.maxContentWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HomeHeader(
                        signedIn: widget.signedIn,
                        onOpenSettings: () => _openSettings(context),
                        onProfile: widget.signedIn
                            ? () => _openSettings(context)
                            : widget.onLoginRequested ??
                                  () => _openSettings(context),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.tr('오늘은 어떤 길을\n달릴까요?'),
                        style: TextStyle(
                          color: t.label,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 34 / 28,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FutureBuilder<({double km, int runs})>(
                        future: _weekly,
                        builder: (context, snapshot) => switch (snapshot) {
                          AsyncSnapshot(hasError: true) => _WeeklyGoalMessage(
                            message: context.tr('러닝 기록을 불러오지 못했습니다.'),
                          ),
                          // 저장한 목표가 있을 때만 진행 카드 (이번 주 기록이 0이어도).
                          // 저장 전에는 기본값 20 km 대신 목표 안내 카드를 보여준다.
                          AsyncSnapshot(:final data?) when _goalSaved =>
                            _WeeklyGoalProgress(
                              distanceKm: data.km,
                              runs: data.runs,
                              goalKm: _goal.km,
                              days: _goal.days,
                              onTap: () => _openGoalSheet(context, data.km),
                              onOpenHistory: () => _openHistory(context),
                            ),
                          AsyncSnapshot(:final data?) => FutureBuilder<bool>(
                            future: _hasAnyRecord,
                            builder: (context, history) => _WeeklyGoalEmpty(
                              onTap: () => _openGoalSheet(context, data.km),
                              // 지난 기록이 하나도 없으면 링크를 숨김
                              onOpenHistory: history.data == true
                                  ? () => _openHistory(context)
                                  : null,
                            ),
                          ),
                          _ => const _WeeklyGoalSkeleton(),
                        },
                      ),
                      FutureBuilder<RunningRecord?>(
                        future: _recentRouteRecord,
                        builder: (context, snapshot) {
                          final record = snapshot.data;
                          if (record == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: _RecentRouteCard(
                              record: record,
                              onOpen: () => _openRecord(context, record),
                              onRunAgain: () => _runAgain(context, record),
                            ),
                          );
                        },
                      ),
                      // 핵심 액션은 엄지 영역(화면 하단)으로 내리되, 세로로 긴 창에서
                      // 카드와 START 사이가 너무 벌어지지 않도록 영역 높이에 상한을 둔다.
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxHeight: _maxStartAreaHeight,
                          ),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.xl,
                                bottom: AppSpacing.lg,
                              ),
                              child: _StartButton(
                                onPressed: () => Navigator.of(context)
                                    .push<void>(
                                      MaterialPageRoute(
                                        builder: (_) => const RunningScreen(),
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _HomeAction(
                              icon: RunlineIcons.pencil,
                              label: context.tr('루트 그리기'),
                              onPressed: () => _openRouteDrawing(context),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _HomeAction(
                              icon: RunlineIcons.flag,
                              label: context.tr('오늘 목표'),
                              onPressed: () => _setGoal(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.signedIn,
    required this.onOpenSettings,
    required this.onProfile,
  });

  final bool signedIn;
  final VoidCallback onOpenSettings;

  /// 로그인: 설정 화면 / 로그아웃: 로그인 시트.
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final titleStyle = TextStyle(
      color: t.label,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 22 / 17,
    );
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: signedIn ? context.tr('프로필 및 설정') : context.tr('로그인하기'),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onProfile,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: signedIn ? t.avatar : t.grouped,
                      child: RunlineIcon(
                        RunlineIcons.person,
                        size: 22,
                        color: signedIn ? t.accent : t.secondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: signedIn
                          // TODO: 기능 연결 필요 (시안 03_home) - 닉네임 표시. 홈에는 프로필 데이터가 없음
                          ? Text(
                              context.tr('오늘도 좋은 하루예요'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      context.tr('로그인하기'),
                                      style: titleStyle,
                                    ),
                                    const SizedBox(width: 2),
                                    RunlineIcon(
                                      RunlineIcons.chevronRight,
                                      size: 14,
                                      strokeWidth: 2.6,
                                      color: t.tertiary,
                                    ),
                                  ],
                                ),
                                Text(
                                  context.tr('로그인하면 기록이 안전하게 저장돼요'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: t.secondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          IconButton(
            tooltip: context.tr('설정'),
            onPressed: onOpenSettings,
            style: IconButton.styleFrom(
              backgroundColor: t.grouped,
              foregroundColor: t.label,
              fixedSize: const Size.square(44),
            ),
            icon: const RunlineIcon(
              RunlineIcons.sliders,
              size: 20,
              strokeWidth: 1.9,
            ),
          ),
        ],
      ),
    );
  }
}

/// 이번 주 기록이 있을 때: 진행률 카드.
class _WeeklyGoalProgress extends StatelessWidget {
  const _WeeklyGoalProgress({
    required this.distanceKm,
    required this.runs,
    required this.goalKm,
    required this.onTap,
    required this.onOpenHistory,
    this.days,
  });

  final double distanceKm;

  /// 이번 주 완료한 러닝 횟수.
  final int runs;
  final int goalKm;

  /// 저장한 주간 횟수. 없으면 "N / M회"를 숨긴다.
  final int? days;
  final VoidCallback onTap;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ratio = (distanceKm / goalKm).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    // 목표를 넘으면 목표 값에서 멈추고 달성 체크를 보여준다.
    final distanceDone = distanceKm >= goalKm;
    final shownKm = distanceDone ? goalKm.toDouble() : distanceKm;
    final runsDone = days != null && runs >= days!;
    final shownRuns = runsDone ? days! : runs;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const tabular = [FontFeature.tabularFigures()];
    InlineSpan check(Key key) => WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Container(
          key: key,
          width: 18,
          height: 18,
          decoration: BoxDecoration(color: t.tint, shape: BoxShape.circle),
          child: Center(
            child: RunlineIcon(
              RunlineIcons.check,
              size: 11,
              strokeWidth: 3,
              // 라이트: 진한 핑크 위 흰색, 다크: 밝은 핑크 위 검정
              color: t.bg,
              semanticLabel: context.tr('달성'),
            ),
          ),
        ),
      ),
    );
    return _GoalSurface(
      onTap: onTap,
      semanticsLabel: context.tr('이번 주 목표 {0} km 중 {1} km, {2}% 달성', {
        '0': goalKm,
        '1': shownKm.toStringAsFixed(1),
        '2': percent,
      }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('이번 주 목표'),
                  style: TextStyle(color: t.secondary, fontSize: 13),
                ),
              ),
              _HistoryLink(onPressed: onOpenHistory),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text.rich(
            key: const Key('weekly-goal-distance'),
            TextSpan(
              children: [
                TextSpan(
                  text: shownKm.toStringAsFixed(1),
                  style: TextStyle(
                    color: t.label,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' / $goalKm km',
                  style: TextStyle(color: t.secondary, fontSize: 15),
                ),
                // 진행률은 거리 기준이라 거리 바로 옆에 붙인다.
                TextSpan(
                  text: ' · $percent%',
                  style: TextStyle(
                    color: t.tint,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (distanceDone) check(const Key('weekly-goal-distance-done')),
              ],
            ),
            style: const TextStyle(fontFeatures: tabular),
          ),
          if (days case final days?)
            Text.rich(
              key: const Key('weekly-goal-runs'),
              TextSpan(
                children: [
                  TextSpan(
                    text: '$shownRuns',
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: context.tr(' / {0}회', {'0': days}),
                    style: TextStyle(color: t.secondary, fontSize: 15),
                  ),
                  if (runsDone) check(const Key('weekly-goal-runs-done')),
                ],
              ),
              style: const TextStyle(fontFeatures: tabular),
            ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              color: t.tint,
              // 다크에서는 카드(#1C1C1E)와 skeleton(#2C2C2E)이 거의 같아 한 단계 밝게.
              backgroundColor: dark ? t.dots : t.skeleton,
            ),
          ),
        ],
      ),
    );
  }
}

/// 진행 카드 오른쪽 위 "기록 ›" (기존 러닝 기록 목록으로 이동).
class _HistoryLink extends StatelessWidget {
  const _HistoryLink({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: context.tr('러닝 기록'),
      excludeSemantics: true,
      child: InkWell(
        key: const Key('home-running-history'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.tr('기록|history'),
                style: TextStyle(
                  color: t.secondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              RunlineIcon(
                RunlineIcons.chevronRight,
                size: 12,
                strokeWidth: 2.6,
                color: t.tertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 이번 주 기록이 없을 때.
class _WeeklyGoalEmpty extends StatelessWidget {
  const _WeeklyGoalEmpty({required this.onTap, this.onOpenHistory});

  final VoidCallback onTap;

  /// 지난 기록이 있을 때만 "기록 ›" 링크를 chevron 자리에 표시.
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _GoalSurface(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: RunlineIcon(RunlineIcons.flag, size: 22, color: t.tint),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('이번 주 목표를 정해볼까요?'),
                  style: TextStyle(
                    color: t.label,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('목표가 있으면 꾸준히 달리기 쉬워요'),
                  style: TextStyle(color: t.secondary, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (onOpenHistory case final VoidCallback open)
            _HistoryLink(onPressed: open)
          else
            RunlineIcon(RunlineIcons.chevronRight, size: 16, color: t.tertiary),
        ],
      ),
    );
  }
}

class _WeeklyGoalMessage extends StatelessWidget {
  const _WeeklyGoalMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => _GoalSurface(
    child: Text(
      message,
      style: TextStyle(color: context.tokens.secondary, fontSize: 15),
    ),
  );
}

/// 불러오는 중. 정적 스켈레톤(애니메이션 없음).
class _WeeklyGoalSkeleton extends StatelessWidget {
  const _WeeklyGoalSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.skeleton;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return _GoalSurface(
      semanticsLabel: context.tr('러닝 기록을 불러오는 중입니다.'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(80, 12),
          const SizedBox(height: AppSpacing.sm),
          bar(128, 28),
          const SizedBox(height: AppSpacing.sm),
          bar(double.infinity, 6),
        ],
      ),
    );
  }
}

class _GoalSurface extends StatelessWidget {
  const _GoalSurface({required this.child, this.semanticsLabel, this.onTap});

  final Widget child;
  final String? semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    final surface = Material(
      color: context.tokens.grouped,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: child,
        ),
      ),
    );
    return semanticsLabel == null
        ? surface
        : Semantics(container: true, label: semanticsLabel, child: surface);
  }
}

/// 루트를 따라 달린 가장 최근 기록. 시안의 "최근 루트 · 다시 달리기" 카드.
class _RecentRouteCard extends StatelessWidget {
  const _RecentRouteCard({
    required this.record,
    required this.onOpen,
    required this.onRunAgain,
  });

  final RunningRecord record;
  final VoidCallback onOpen;
  final VoidCallback onRunAgain;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final route = record.route!;
    final date = record.startedAt.toLocal();
    final radius = BorderRadius.circular(AppRadius.md);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: t.separator, width: 0.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: context.tr('최근 루트: {0}, 기록 보기', {'0': route.name}),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
                child: Row(
                  children: [
                    // TODO: 기능 연결 필요 (시안 03_home) - 루트 지도 썸네일. 지금은 아이콘으로 대체
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: t.soft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: RunlineIcon(
                          RunlineIcons.map,
                          size: 22,
                          strokeWidth: 1.8,
                          color: t.tint,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('최근 루트 · {0}월 {1}일', {
                              '0': date.month,
                              '1': date.day,
                            }),
                            style: TextStyle(color: t.secondary, fontSize: 13),
                          ),
                          Text(
                            '${route.name} · ${route.distanceKm.toStringAsFixed(1)}km',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.label,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            height: 44,
            child: FilledButton(
              key: const Key('home-run-again'),
              onPressed: onRunAgain,
              // 라이트는 진한 바탕, 다크는 흰 바탕 대신 어두운 회색 바탕 + 흰 글씨.
              style: FilledButton.styleFrom(
                backgroundColor: dark ? t.dots : t.strong,
                foregroundColor: dark ? t.label : t.onStrong,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(context.tr('다시 달리기')),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onPressed});

  static const _diameter = 176.0;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Flutter는 목록 뒤쪽 그림자를 위에 그린다. 시안 CSS처럼 핑크 링이 보라 그림자 위에 오도록 링을 마지막에 둔다.
        boxShadow: [
          BoxShadow(
            color: t.tint.withValues(alpha: 0.25),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
          BoxShadow(color: t.accent.withValues(alpha: 0.16), spreadRadius: 12),
        ],
      ),
      child: ElevatedButton(
        key: const Key('home-start-button'),
        onPressed: onPressed,
        style:
            ElevatedButton.styleFrom(
              backgroundColor: t.accent,
              foregroundColor: t.ink,
              shape: const CircleBorder(),
              minimumSize: const Size.square(_diameter),
              fixedSize: const Size.square(_diameter),
              padding: EdgeInsets.zero,
            ).copyWith(
              overlayColor: AppTheme.accentOverlay,
              elevation: AppTheme.flatElevation,
              shadowColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'START',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 38,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                height: 1,
              ),
            ),
            SizedBox(height: 6),
            Text(
              context.tr('자유 러닝'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final String icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      height: 52,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: t.grouped,
          foregroundColor: t.label,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RunlineIcon(icon, size: 20, color: t.tint),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

/// 이번 주 목표 시트. 기준 시안: docs/design/RUNLINE_screens/05_weekly_goal.png
///
/// 저장을 누르면 고른 목표를 돌려주고, 취소나 바깥을 누르면 null.
class WeeklyGoalSheet extends StatefulWidget {
  const WeeklyGoalSheet({super.key, required this.initial, this.weeklyKm});

  final WeeklyGoal initial;

  /// 이번 주 실제 기록(km). 모르면 달성률 줄을 숨긴다.
  final double? weeklyKm;

  @override
  State<WeeklyGoalSheet> createState() => _WeeklyGoalSheetState();
}

class _WeeklyGoalSheetState extends State<WeeklyGoalSheet> {
  late int _km = widget.initial.km;
  late int _days = widget.initial.days ?? WeeklyGoal.defaultDays;

  void _save() => Navigator.of(context).pop(WeeklyGoal(km: _km, days: _days));

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final perRun = _km / _days;
    final weeklyKm = widget.weeklyKm;
    Widget caption(String text) => Text(
      text,
      style: TextStyle(
        color: t.secondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
    final headerButton = TextButton.styleFrom(
      foregroundColor: t.tint,
      textStyle: const TextStyle(fontSize: 17),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    context.tr('이번 주 목표'),
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: headerButton,
                      child: Text(context.tr('취소')),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: const Key('weekly-goal-save-top'),
                      onPressed: _save,
                      style: headerButton.copyWith(
                        textStyle: const WidgetStatePropertyAll(
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                        ),
                      ),
                      child: Text(context.tr('저장')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            caption(context.tr('일주일에 달릴 거리')),
            const SizedBox(height: AppSpacing.xs),
            _GoalStepper(
              label: context.tr('목표 거리'),
              value: _km,
              unit: 'km',
              min: WeeklyGoal.minKm,
              max: WeeklyGoal.maxKm,
              onChanged: (v) => setState(() => _km = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final (i, km) in const [10, 15, 20, 30].indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Semantics(
                      selected: _km == km,
                      child: TextButton(
                        key: ValueKey('weekly-goal-preset-$km'),
                        onPressed: () => setState(() => _km = km),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          backgroundColor: _km == km ? t.strong : t.grouped,
                          foregroundColor: _km == km ? t.onStrong : t.label,
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        child: Text('${km}km'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            caption(context.tr('일주일에 달릴 횟수')),
            const SizedBox(height: AppSpacing.xs),
            _GoalStepper(
              label: context.tr('러닝 횟수'),
              value: _days,
              unit: context.tr('회'),
              min: WeeklyGoal.minDays,
              max: WeeklyGoal.maxDays,
              onChanged: (v) => setState(() => _days = v),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  RunlineIcon(RunlineIcons.flag, size: 20, color: t.tint),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: context.tr('한 번에 ')),
                              TextSpan(
                                text: context.tr('약 {0}km', {
                                  '0': perRun.toStringAsFixed(1),
                                }),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              TextSpan(text: context.tr('씩 달리면 돼요.')),
                            ],
                          ),
                          style: TextStyle(color: t.label, fontSize: 15),
                        ),
                        if (weeklyKm != null)
                          Text(
                            context.tr('이번 주 기록 {0}km 기준 {1}% 달성', {
                              '0': weeklyKm.toStringAsFixed(1),
                              '1': (weeklyKm / _km * 100).round().clamp(0, 100),
                            }),
                            style: TextStyle(color: t.secondary, fontSize: 15),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (perRun > 12)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  context.tr('한 번에 12km가 넘어요. 횟수를 늘리면 부담이 줄어요.'),
                  style: TextStyle(color: t.warnText, fontSize: 13),
                ),
              ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('weekly-goal-save'),
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: t.accent,
                foregroundColor: t.ink,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(context.tr('이 목표로 저장')),
            ),
          ],
        ),
      ),
    );
  }
}

/// 시트의 − 숫자 + 줄.
class _GoalStepper extends StatelessWidget {
  const _GoalStepper({
    required this.label,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final String unit;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget button(String tooltip, String icon, int? next) => IconButton(
      tooltip: tooltip,
      onPressed: next == null ? null : () => onChanged(next),
      style: IconButton.styleFrom(
        backgroundColor: t.grouped,
        disabledBackgroundColor: t.grouped.withValues(alpha: .5),
        fixedSize: const Size(56, 56),
      ),
      icon: RunlineIcon(
        icon,
        size: 22,
        strokeWidth: 2.6,
        color: next == null ? t.tertiary : t.label,
      ),
    );
    return Row(
      children: [
        button(
          context.tr('{0} 줄이기', {'0': label}),
          RunlineIcons.minus,
          value > min ? value - 1 : null,
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$value',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.label,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        button(
          context.tr('{0} 늘리기', {'0': label}),
          RunlineIcons.plus,
          value < max ? value + 1 : null,
        ),
      ],
    );
  }
}
