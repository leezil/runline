import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/app_empty_state.dart';
import '../../shared/widgets/coming_soon.dart';
import '../../shared/widgets/record_thumbnail.dart';
import '../../shared/widgets/runline_icon.dart';
import '../running/history/running_history_repository.dart';
import '../running/history/running_record.dart';
import '../running/running_goal.dart';
import '../route_recommendation/recommended_route.dart';
import '../../app/app_strings.dart';
import 'route_detail_screen.dart';
import 'saved_routes.dart';

/// 내 루트 탭. 기준 시안: docs/design/RUNLINE_screens/13_routes.png
///
/// 완료한 러닝 기록을 보여준다. "저장됨" 칩을 누르면 경로 생성 결과에서 저장한
/// 루트 목록으로 바뀐다. 종류·거리·기간 필터와 비교는 준비 중.
class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key, this.savedRoutes});

  /// 저장한 루트 저장소. 없으면 [SavedRoutes.instance]를 쓴다.
  final SavedRoutes? savedRoutes;

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

enum _RouteSort {
  latest('최신순'),
  distance('거리순');

  const _RouteSort(this._label);
  final String _label;
  String get label => tr(_label);
}

class _RouteScreenState extends State<RouteScreen> {
  late Future<List<RunningRecord>> _records;
  final _query = TextEditingController();
  _RouteSort _sort = _RouteSort.latest;
  bool _grid = false;

  /// true면 러닝 기록 대신 저장한 루트를 보여준다.
  bool _savedOnly = false;
  late final SavedRoutes _savedRepository =
      widget.savedRoutes ?? SavedRoutes.instance;
  late Future<List<RecommendedRoute>> _savedRoutes;

  @override
  void initState() {
    super.initState();
    _load();
    _savedRoutes = _savedRepository.list();
    RunningHistory.completedRuns.addListener(_refresh);
    _savedRepository.changes.addListener(_reloadSaved);
    _query.addListener(_queryChanged);
  }

  @override
  void dispose() {
    RunningHistory.completedRuns.removeListener(_refresh);
    _savedRepository.changes.removeListener(_reloadSaved);
    _query.dispose();
    super.dispose();
  }

  void _reloadSaved() {
    final routes = _savedRepository.list();
    setState(() {
      _savedRoutes = routes;
    });
  }

  List<RecommendedRoute> _visibleSaved(List<RecommendedRoute> routes) {
    final query = _query.text.trim();
    final visible = [
      for (final route in routes)
        if (query.isEmpty || route.name.contains(query)) route,
    ];
    // 저장소는 최근 저장순으로 돌려준다.
    if (_sort == _RouteSort.distance) {
      visible.sort((a, b) => b.distanceKm.compareTo(a.distanceKm));
    }
    return visible;
  }

  void _load() {
    _records = RunningHistory.open().then(
      (repository) => repository.list(finished: true),
    );
  }

  void _refresh() => setState(_load);

  void _queryChanged() => setState(() {});

  List<RunningRecord> _visible(List<RunningRecord> records) {
    final query = _query.text.trim();
    final visible = [
      for (final record in records)
        if (query.isEmpty || recordTitle(record).contains(query)) record,
    ];
    visible.sort(
      (a, b) => switch (_sort) {
        _RouteSort.latest => b.startedAt.compareTo(a.startedAt),
        _RouteSort.distance => b.distanceMeters.compareTo(a.distanceMeters),
      },
    );
    return visible;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ColoredBox(
      color: t.bg,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: _savedOnly
              ? _savedBuilder(t)
              : FutureBuilder<List<RunningRecord>>(
                  future: _records,
                  builder: (context, snapshot) {
                    final loading =
                        snapshot.connectionState != ConnectionState.done;
                    final all = snapshot.data ?? const <RunningRecord>[];
                    final records = _visible(all);
                    return CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _header(t)),
                        SliverToBoxAdapter(child: _summary(t, records)),
                        if (loading)
                          const SliverToBoxAdapter(child: SizedBox.shrink())
                        else if (all.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: AppEmptyState(
                                icon: Icons.map_outlined,
                                title: context.tr('아직 달린 루트가 없어요'),
                                body: context.tr('러닝을 마치면 달린 길이 여기에 모여요'),
                              ),
                            ),
                          )
                        else if (records.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.xl),
                              child: Text(
                                context.tr('"{0}"에 맞는 루트가 없어요', {
                                  '0': _query.text.trim(),
                                }),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: t.secondary,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          )
                        else if (_grid)
                          _gridSliver(records)
                        else
                          ..._listSlivers(t, records),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppSpacing.lg),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _savedBuilder(
    RunlineTokens t,
  ) => FutureBuilder<List<RecommendedRoute>>(
    future: _savedRoutes,
    builder: (context, snapshot) {
      final all = snapshot.data ?? const <RecommendedRoute>[];
      final routes = _visibleSaved(all);
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(t)),
          SliverToBoxAdapter(
            child: _summaryBar(
              t,
              routes.length,
              routes.fold<double>(0, (sum, r) => sum + r.distanceKm),
            ),
          ),
          if (snapshot.hasError)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: TextButton(
                    onPressed: _reloadSaved,
                    style: TextButton.styleFrom(foregroundColor: t.tint),
                    child: Text(context.tr('저장한 루트 다시 불러오기')),
                  ),
                ),
              ),
            )
          else if (!snapshot.hasData)
            const SliverToBoxAdapter(child: SizedBox.shrink())
          else if (all.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppEmptyState(
                  icon: Icons.bookmark_border,
                  title: context.tr('아직 저장한 루트가 없어요'),
                  body: context.tr('경로 생성 결과에서 루트를 저장하면 여기에 표시돼요.'),
                ),
              ),
            )
          else if (routes.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  context.tr('"{0}"에 맞는 루트가 없어요', {'0': _query.text.trim()}),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.secondary, fontSize: 15),
                ),
              ),
            )
          else if (_grid)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  mainAxisExtent: 220,
                ),
                itemCount: routes.length,
                itemBuilder: (context, index) => _SavedRouteTile(
                  key: ValueKey('saved-route-tile-${routes[index].id}'),
                  route: routes[index],
                  onTap: () => _openSaved(routes[index]),
                ),
              ),
            )
          else
            SliverList.list(
              children: [
                for (final (index, route) in routes.indexed) ...[
                  if (index > 0)
                    Divider(
                      height: .5,
                      thickness: .5,
                      color: t.separator,
                      indent: AppSpacing.md,
                    ),
                  _SavedRouteRow(
                    key: ValueKey('saved-route-row-${route.id}'),
                    route: route,
                    onTap: () => _openSaved(route),
                  ),
                ],
              ],
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        ],
      );
    },
  );

  void _openSaved(RecommendedRoute route) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          RouteDetailScreen(route: route, repository: _savedRepository),
    ),
  );

  Widget _header(RunlineTokens t) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('내 루트'),
                style: TextStyle(
                  color: t.label,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 41 / 34,
                ),
              ),
            ),
            // TODO: 기능 연결 필요 (시안 13_routes) - 루트 비교
            TextButton(
              onPressed: () => showComingSoon(context),
              style: TextButton.styleFrom(
                foregroundColor: t.tint,
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(context.tr('비교')),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 44,
          child: TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            style: TextStyle(color: t.label, fontSize: 17),
            decoration: InputDecoration(
              hintText: context.tr('이름으로 검색'),
              hintStyle: TextStyle(color: t.secondary, fontSize: 17),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 12, right: 6),
                child: RunlineIcon(
                  RunlineIcons.search,
                  size: 18,
                  color: t.secondary,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(),
              filled: true,
              fillColor: t.fill,
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // TODO: 기능 연결 필요 (시안 13_routes) - 종류·거리·기간 필터
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                key: const Key('route-filter-saved'),
                label: context.tr('저장됨'),
                leading: RunlineIcons.bookmark,
                selected: _savedOnly,
                onTap: () => setState(() => _savedOnly = !_savedOnly),
              ),
              for (final label in [
                context.tr('종류'),
                context.tr('거리'),
                context.tr('기간'),
              ]) ...[
                const SizedBox(width: AppSpacing.xs),
                _FilterChip(
                  label: label,
                  trailing: RunlineIcons.chevronDown,
                  onTap: () => showComingSoon(context),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ),
  );

  Widget _summary(RunlineTokens t, List<RunningRecord> records) => _summaryBar(
    t,
    records.length,
    records.fold<double>(0, (sum, r) => sum + r.distanceMeters) / 1000,
  );

  Widget _summaryBar(RunlineTokens t, int count, double km) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.separator, width: .5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: context.tr('{0}개', {'0': count}),
                  style: TextStyle(
                    color: t.label,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    TextSpan(
                      text: context.tr(' · 총 {0}km', {
                        '0': km.toStringAsFixed(1),
                      }),
                      style: TextStyle(
                        color: t.secondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            TextButton.icon(
              key: const Key('route-sort'),
              onPressed: () => setState(
                () => _sort = _RouteSort
                    .values[(_sort.index + 1) % _RouteSort.values.length],
              ),
              style: TextButton.styleFrom(
                foregroundColor: t.tint,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: RunlineIcon(RunlineIcons.sort, size: 16, color: t.tint),
              label: Text(_sort.label),
            ),
            const SizedBox(width: AppSpacing.xs),
            _ViewToggle(
              grid: _grid,
              onChanged: (v) => setState(() => _grid = v),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _listSlivers(RunlineTokens t, List<RunningRecord> records) {
    // 최신순일 때만 월별로 묶는다. 거리순은 한 목록.
    if (_sort != _RouteSort.latest) {
      return [
        SliverList.list(
          children: [
            for (final record in records)
              _RouteRow(record: record, onTap: () => _open(record)),
          ],
        ),
      ];
    }
    final groups = <(int, int), List<RunningRecord>>{};
    for (final record in records) {
      final start = record.startedAt.toLocal();
      groups.putIfAbsent((start.year, start.month), () => []).add(record);
    }
    final thisYear = DateTime.now().year;
    return [
      for (final MapEntry(key: (year, month), value: items) in groups.entries)
        SliverList.list(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xxs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      year == thisYear
                          ? context.tr('{0}월', {'0': month})
                          : context.tr('{0}년 {1}월', {'0': year, '1': month}),
                      style: TextStyle(
                        color: t.label,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    context.tr('{0}회 · {1}km', {
                      '0': items.length,
                      '1':
                          (items.fold<double>(
                                    0,
                                    (s, r) => s + r.distanceMeters,
                                  ) /
                                  1000)
                              .toStringAsFixed(1),
                    }),
                    style: TextStyle(
                      color: t.secondary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            for (final (index, record) in items.indexed) ...[
              if (index > 0)
                Divider(
                  height: .5,
                  thickness: .5,
                  color: t.separator,
                  indent: AppSpacing.md,
                ),
              _RouteRow(record: record, onTap: () => _open(record)),
            ],
          ],
        ),
    ];
  }

  Widget _gridSliver(List<RunningRecord> records) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      0,
    ),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        mainAxisExtent: 220,
      ),
      itemCount: records.length,
      itemBuilder: (context, index) => _RouteTile(
        record: records[index],
        onTap: () => _open(records[index]),
      ),
    ),
  );

  void _open(RunningRecord record) => RouteDetailSheet.show(context, record);
}

/// 기록의 표시 이름: 루트 이름 → 목표 러닝 → 자유 러닝.
String recordTitle(RunningRecord record) =>
    record.route?.name ??
    switch (record.goal) {
      DistanceGoal(:final distanceKm) => tr('목표 {0}km 러닝', {
        '0': distanceKm.toStringAsFixed(distanceKm % 1 == 0 ? 0 : 1),
      }),
      DurationGoal(:final duration) => tr('목표 {0}분 러닝', {
        '0': duration.inMinutes,
      }),
      null => tr('자유 러닝'),
    };

String _recordKind(RunningRecord record) => record.route != null
    ? tr('그림 러닝')
    : record.goal != null
    ? tr('목표 러닝')
    : tr('자유 러닝');

String _date(RunningRecord record) {
  final date = record.startedAt.toLocal();
  return date.year == DateTime.now().year
      ? tr('{0}월 {1}일', {'0': date.month, '1': date.day})
      : tr('{0}년 {1}월 {2}일', {'0': date.year, '1': date.month, '2': date.day});
}

String _duration(Duration duration) {
  final seconds = duration.inSeconds;
  final h = seconds ~/ 3600;
  final m = (seconds % 3600 ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.record,
    required this.radius,
    this.strokeWidth = 3,
    this.compact = false,
  });

  /// 작은 칸(목록 행)이면 빈 상태에서 아이콘만 보여준다.
  final bool compact;

  final RunningRecord record;
  final double radius;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RecordThumbnail(
            record: record,
            strokeWidth: strokeWidth,
            compact: compact,
          ),
          if (record.route != null)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: t.accent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  context.tr('그림'),
                  style: TextStyle(
                    color: t.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.record, required this.onTap});

  final RunningRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dot = TextSpan(
      text: ' · ',
      style: TextStyle(color: t.tertiary),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 60,
              child: _Thumbnail(record: record, radius: 12, compact: true),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recordTitle(record),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        color: t.label,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      children: [
                        TextSpan(
                          text:
                              '${(record.distanceMeters / 1000).toStringAsFixed(1)}km',
                        ),
                        dot,
                        TextSpan(text: _duration(record.activeTime)),
                        dot,
                        TextSpan(text: record.averagePace),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  // TODO: 데이터 연결 필요 (시안 13_routes) - 출발 장소 이름
                  Text(
                    _date(record),
                    style: TextStyle(color: t.secondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            // TODO: 기능 연결 필요 (시안 13_routes) - 루트 저장(북마크). 저장 데이터가 없어 숨김
          ],
        ),
      ),
    );
  }
}

class _RouteTile extends StatelessWidget {
  const _RouteTile({required this.record, required this.onTap});

  final RunningRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Thumbnail(record: record, radius: AppRadius.md),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            recordTitle(record),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${(record.distanceMeters / 1000).toStringAsFixed(1)}km · ${_date(record)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: t.secondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// 저장한 루트 목록 행 (러닝 기록 행과 같은 모양).
class _SavedRouteRow extends StatelessWidget {
  const _SavedRouteRow({super.key, required this.route, required this.onTap});

  final RecommendedRoute route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 60,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: RouteThumbnail(
                  id: route.id,
                  coordinates: route.coordinates,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    route.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${route.distanceKm.toStringAsFixed(2)}km',
                    style: TextStyle(
                      color: t.label,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr('저장한 루트'),
                    style: TextStyle(color: t.secondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            RunlineIcon(RunlineIcons.bookmark, size: 18, color: t.tint),
          ],
        ),
      ),
    );
  }
}

/// 저장한 루트 격자 칸.
class _SavedRouteTile extends StatelessWidget {
  const _SavedRouteTile({super.key, required this.route, required this.onTap});

  final RecommendedRoute route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: RouteThumbnail(
                id: route.id,
                coordinates: route.coordinates,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            route.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${route.distanceKm.toStringAsFixed(2)}km',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: t.secondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.trailing,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final String? leading;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = selected ? t.ink : t.label;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: selected ? t.accent : null,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          side: BorderSide(color: selected ? t.accent : t.separator),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              RunlineIcon(leading!, size: 15, color: color),
              const SizedBox(width: 4),
            ],
            Text(label),
            if (trailing != null) ...[
              const SizedBox(width: 4),
              RunlineIcon(trailing!, size: 14, color: color),
            ],
          ],
        ),
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.grid, required this.onChanged});

  final bool grid;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget option(bool value, String icon, String tooltip) {
      final selected = grid == value;
      return Tooltip(
        message: tooltip,
        child: Semantics(
          selected: selected,
          button: true,
          child: InkWell(
            onTap: () => onChanged(value),
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: Container(
              width: 44,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? t.segment : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: Color(0x1F000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: RunlineIcon(
                icon,
                size: 18,
                color: selected ? t.label : t.secondary,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: t.fill,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(false, RunlineIcons.list, context.tr('목록으로 보기')),
          option(true, RunlineIcons.grid, context.tr('격자로 보기')),
        ],
      ),
    );
  }
}

/// 루트 상세 시트. 기준 시안: docs/design/RUNLINE_screens/14_route_detail.png
class RouteDetailSheet extends StatelessWidget {
  const RouteDetailSheet({super.key, required this.record});

  final RunningRecord record;

  static Future<void> show(BuildContext context, RunningRecord record) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.tokens.bg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        builder: (_) => RouteDetailSheet(record: record),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 6),
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: t.tertiary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recordTitle(record),
                      style: TextStyle(
                        color: t.label,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // TODO: 데이터 연결 필요 (시안 14_route_detail) - 출발 장소 이름
                    Text(
                      '${_date(record)} · ${_recordKind(record)}',
                      style: TextStyle(color: t.secondary, fontSize: 15),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('닫기'),
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(
                  backgroundColor: t.fill,
                  fixedSize: const Size.square(30),
                  minimumSize: const Size.square(30),
                  padding: EdgeInsets.zero,
                ),
                icon: RunlineIcon(
                  RunlineIcons.close,
                  size: 14,
                  strokeWidth: 2.6,
                  color: t.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 200,
            child: Semantics(
              label: context.tr('{0} 경로', {'0': recordTitle(record)}),
              child: _Thumbnail(
                record: record,
                radius: AppRadius.card,
                strokeWidth: 5,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: t.grouped,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _DetailStat(
                    label: context.tr('거리'),
                    value:
                        '${(record.distanceMeters / 1000).toStringAsFixed(1)}km',
                  ),
                  VerticalDivider(width: 1, color: t.separator),
                  _DetailStat(
                    label: context.tr('시간'),
                    value: _duration(record.activeTime),
                  ),
                  VerticalDivider(width: 1, color: t.separator),
                  _DetailStat(
                    label: context.tr('평균 페이스'),
                    value: record.averagePace,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // TODO: 기능 연결 필요 (시안 14_route_detail) - 이 루트로 다시 달리기
          FilledButton(
            onPressed: () => showComingSoon(context),
            child: Text(context.tr('이 루트로 다시 달리기')),
          ),
          const SizedBox(height: AppSpacing.xs),
          // TODO: 기능 연결 필요 (시안 14_route_detail) - 저장·기록 비교·공유
          Row(
            children: [
              for (final (index, (icon, label)) in [
                (RunlineIcons.bookmark, context.tr('저장')),
                (RunlineIcons.chart, context.tr('기록 비교')),
                (RunlineIcons.share, context.tr('공유')),
              ].indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextButton(
                    onPressed: () => showComingSoon(context),
                    style: TextButton.styleFrom(
                      backgroundColor: t.grouped,
                      foregroundColor: t.label,
                      minimumSize: const Size(0, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RunlineIcon(icon, size: 20, color: t.label),
                        const SizedBox(height: 2),
                        Text(label),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Expanded(
      child: Column(
        children: [
          Text(label, style: TextStyle(color: t.secondary, fontSize: 13)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: t.label,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
