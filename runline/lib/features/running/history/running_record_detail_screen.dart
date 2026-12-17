import 'package:flutter/material.dart';

import '../../../app/app_spacing.dart';
import '../../../app/runline_tokens.dart';
import '../../../shared/widgets/runline_icon.dart';
import '../../../shared/widgets/runline_map_view.dart';
import '../../club/club_ui.dart';
import '../../../shared/widgets/running_map_data.dart';
import '../route_navigation.dart';
import 'running_history_repository.dart';
import 'running_record.dart';
import '../../../app/app_strings.dart';

/// Independent entry point for Activity's owner: only an ID and repository.
class RunningRecordDetailScreen extends StatefulWidget {
  const RunningRecordDetailScreen({
    super.key,
    required this.recordId,
    this.repository,
  });
  final String recordId;
  final RunningHistoryRepository? repository;
  @override
  State<RunningRecordDetailScreen> createState() => _DetailState();
}

class _DetailState extends State<RunningRecordDetailScreen> {
  late Future<RunningRecord?> _record;
  bool _showRoute = true, _showTrack = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _record =
        (widget.repository == null
                ? RunningHistory.open()
                : Future.value(widget.repository!))
            .then((repository) => repository.read(widget.recordId));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // 다크에서는 grouped와 card가 같은 색이라 카드가 보이도록 검은 배경을 쓴다.
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? context.tokens.bg
        : context.tokens.grouped,
    appBar: clubAppBar(context, context.tr('러닝 기록 상세')),
    body: FutureBuilder<RunningRecord?>(
      future: _record,
      builder: (context, state) {
        if (state.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(_load),
              child: Text(context.tr('기록을 불러오지 못했습니다. 다시 시도')),
            ),
          );
        }
        if (state.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final record = state.data;
        if (record == null) {
          return Center(child: Text(context.tr('기록을 찾을 수 없습니다.')));
        }
        final route = record.route?.canRun == true ? record.route : null;
        final passage = record.passage;
        final nav = route != null && passage != null
            ? RouteNavigation(
                route.coordinates,
                settings: RouteNavigationSettings(
                  cellMeters: passage.cellMeters,
                ),
                restored: passage,
              )
            : null;
        final t = context.tokens;
        final hasTrack = record.points.isNotEmpty;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasTrack || route != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: SizedBox(
                        height: 320,
                        child: RunlineMapView(
                          routeCoordinates: _showRoute
                              ? route?.coordinates ?? const []
                              : const [],
                          completedRouteSegments: _showRoute
                              ? nav?.completedSegments ?? const []
                              : const [],
                          trackSegments: _showTrack
                              ? gpsSegments(record.points, record.segmentStarts)
                              : const [],
                          remainingRouteSegments: _showRoute
                              ? nav?.unpassedSegments
                              : null,
                          routeRun: route != null,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (hasTrack)
                          _LegendChip(
                            color: actualPurple,
                            label: context.tr('달린 길'),
                          ),
                        if (route != null)
                          _LegendChip(
                            color: pendingRouteBlue,
                            label: context.tr('루트|route'),
                          ),
                      ],
                    ),
                  ],
                  if (!hasTrack) ...[
                    const SizedBox(height: AppSpacing.xs),
                    const _NoTrack(),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    route == null
                        ? context.tr('자유 러닝 기록')
                        : context.tr('그림 루트 러닝 · {0}', {'0': route.name}),
                    key: const Key('record-mode'),
                    style: TextStyle(
                      color: t.label,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dateLabel(record.startedAt.toLocal()),
                    style: TextStyle(color: t.secondary, fontSize: 15),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _StatsCard(record: record),
                  if (route != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _CourseCard(
                      courseKm: route.distanceKm,
                      progress: nav?.progress,
                      completed: nav?.completed,
                      showRoute: _showRoute,
                      showTrack: _showTrack,
                      hasTrack: hasTrack,
                      onRoute: (value) => setState(() => _showRoute = value),
                      onTrack: (value) => setState(() => _showTrack = value),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

List<String> get _weekdays => [
  tr('월'),
  tr('화'),
  tr('수'),
  tr('목'),
  tr('금'),
  tr('토'),
  tr('일'),
];

String _dateLabel(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  return tr('{0}년 {1}월 {2}일 ({3}) {4} {5}:{6}', {
    '0': date.year,
    '1': date.month,
    '2': date.day,
    '3': _weekdays[date.weekday - 1],
    '4': date.hour < 12 ? tr('오전') : tr('오후'),
    '5': hour,
    '6': date.minute.toString().padLeft(2, '0'),
  });
}

String _clock(Duration time) {
  final s = time.inSeconds;
  final mm = (s ~/ 60 % 60).toString().padLeft(2, '0');
  final ss = (s % 60).toString().padLeft(2, '0');
  return s >= 3600 ? '${s ~/ 3600}:$mm:$ss' : '${s ~/ 60}:$ss';
}

/// 지도 아래 작은 범례 칩.
class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: t.secondary, fontSize: 12)),
        ],
      ),
    );
  }
}

/// GPS 좌표가 하나도 없는 기록의 빈 상태.
class _NoTrack extends StatelessWidget {
  const _NoTrack();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      key: const Key('record-no-track'),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: t.soft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Center(
              child: RunlineIcon(RunlineIcons.map, size: 26, color: t.tint),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr('이번 러닝은 이동 기록이 없어요'),
            style: TextStyle(
              color: t.label,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 거리·시간·평균 페이스 큰 숫자 칸. 페이스를 셀 수 없으면 칸을 숨긴다.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.record});

  final RunningRecord record;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pace = record.averagePace;
    final cells = [
      (
        context.tr('거리'),
        (record.distanceMeters / 1000).toStringAsFixed(2),
        'km',
      ),
      (context.tr('시간'), _clock(record.activeTime), ''),
      if (pace.contains(RegExp(r'\d'))) (context.tr('평균 페이스'), pace, '/km'),
    ];
    return Container(
      key: const Key('record-stats'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (final (i, (label, value, unit)) in cells.indexed) ...[
              if (i > 0) VerticalDivider(width: 1, color: t.separator),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      label,
                      style: TextStyle(color: t.secondary, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          text: value,
                          children: [
                            if (unit.isNotEmpty)
                              TextSpan(
                                text: ' $unit',
                                style: TextStyle(
                                  color: t.secondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                        style: TextStyle(
                          color: t.label,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 루트 러닝 코스 카드: 선택 코스 거리, 진행률, 완주 배지, 지도 표시 칩.
class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.courseKm,
    required this.progress,
    required this.completed,
    required this.showRoute,
    required this.showTrack,
    required this.hasTrack,
    required this.onRoute,
    required this.onTrack,
  });

  final double courseKm;
  final double? progress;
  final bool? completed;
  final bool showRoute, showTrack, hasTrack;
  final ValueChanged<bool> onRoute, onTrack;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final done = completed == true;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('선택 코스'),
                      style: TextStyle(color: t.secondary, fontSize: 13),
                    ),
                    Text(
                      '${courseKm.toStringAsFixed(2)} km',
                      style: TextStyle(
                        color: t.label,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (completed != null)
                Container(
                  key: const Key('record-course-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: done ? t.accent : t.fill,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    done ? context.tr('완주') : context.tr('미완주'),
                    style: TextStyle(
                      color: done ? t.ink : t.secondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (progress case final value?) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: value.clamp(0, 1).toDouble(),
                minHeight: 8,
                color: t.accent,
                backgroundColor: t.skeleton,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('코스 통과 {0}%', {'0': (value * 100).toStringAsFixed(1)}),
              key: const Key('record-passage'),
              style: TextStyle(color: t.secondary, fontSize: 13),
            ),
          ] else
            Text(
              context.tr('이전 기록: 코스 통과 정보 없음'),
              style: TextStyle(color: t.secondary, fontSize: 13),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            context.tr('지도에 표시'),
            style: TextStyle(
              color: t.label,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _ToggleChip(
                label: context.tr('추천 코스'),
                selected: showRoute,
                onTap: onRoute,
              ),
              if (hasTrack)
                _ToggleChip(
                  label: context.tr('실제 이동'),
                  selected: showTrack,
                  onTap: onTrack,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.pill);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? t.soft : t.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? t.tint : t.separator),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => onTap(!selected),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  RunlineIcon(
                    RunlineIcons.check,
                    size: 14,
                    strokeWidth: 2.6,
                    color: t.tint,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? t.tint : t.label,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Optional independent browser; does not change or replace ActivityScreen.
class RunningHistoryListScreen extends StatefulWidget {
  const RunningHistoryListScreen({super.key, this.repository});
  final RunningHistoryRepository? repository;
  @override
  State<RunningHistoryListScreen> createState() => _HistoryListState();
}

class _HistoryListState extends State<RunningHistoryListScreen> {
  late Future<(RunningHistoryRepository, List<RunningRecord>)> _records;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _records = () async {
      final repository = widget.repository ?? await RunningHistory.open();
      return (repository, await repository.list(finished: true));
    }();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('러닝 기록'))),
    body: FutureBuilder<(RunningHistoryRepository, List<RunningRecord>)>(
      future: _records,
      builder: (context, state) {
        if (state.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(_load),
              child: Text(context.tr('기록 조회 다시 시도')),
            ),
          );
        }
        if (!state.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (repository, records) = state.data!;
        if (records.isEmpty) {
          return Center(child: Text(context.tr('완료한 러닝 기록이 없습니다.')));
        }
        return ListView.builder(
          itemCount: records.length,
          itemBuilder: (context, index) {
            final record = records[index];
            return ListTile(
              title: Text(record.route?.name ?? context.tr('자유 러닝')),
              subtitle: Text(
                '${record.startedAt.toLocal()} · ${(record.distanceMeters / 1000).toStringAsFixed(2)} km',
              ),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => RunningRecordDetailScreen(
                    recordId: record.id,
                    repository: repository,
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
