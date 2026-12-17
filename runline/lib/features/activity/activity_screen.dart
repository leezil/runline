import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/app_empty_state.dart';
import '../../shared/widgets/app_segmented.dart';
import '../../shared/widgets/runline_icon.dart';
import '../running/history/running_history_repository.dart';
import '../running/history/running_record.dart';
import '../running/history/running_record_detail_screen.dart';
import '../running/running_measurement.dart';
import '../../app/app_strings.dart';
import '../running/history/run_stats_filter.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  _ActivityPeriod _period = _ActivityPeriod.month;
  DateTime _referenceDate = DateTime.now();

  late Future<List<RunningRecord>> _records;

  @override
  void initState() {
    super.initState();
    _loadRecords();
    RunningHistory.completedRuns.addListener(_refreshRecords);
  }

  @override
  void dispose() {
    RunningHistory.completedRuns.removeListener(_refreshRecords);
    super.dispose();
  }

  void _loadRecords() {
    _records = RunningHistory.open().then(
      (repository) => repository.list(finished: true),
    );
  }

  void _refreshRecords() => setState(_loadRecords);

  DateTime get _periodStart => switch (_period) {
    _ActivityPeriod.week => DateTime(
      _referenceDate.year,
      _referenceDate.month,
      _referenceDate.day - _referenceDate.weekday + 1,
    ),
    _ActivityPeriod.month => DateTime(
      _referenceDate.year,
      _referenceDate.month,
    ),
    _ActivityPeriod.year => DateTime(_referenceDate.year),
  };

  DateTime get _periodEnd => switch (_period) {
    _ActivityPeriod.week => DateTime(
      _periodStart.year,
      _periodStart.month,
      _periodStart.day + 7,
    ),
    _ActivityPeriod.month => DateTime(
      _referenceDate.year,
      _referenceDate.month + 1,
    ),
    _ActivityPeriod.year => DateTime(_referenceDate.year + 1),
  };

  String get _periodRangeLabel {
    final lastDay = DateTime(
      _periodEnd.year,
      _periodEnd.month,
      _periodEnd.day - 1,
    );
    return switch (_period) {
      _ActivityPeriod.week => context.tr('{0}월 {1}일 - {2}월 {3}일', {
        '0': _periodStart.month,
        '1': _periodStart.day,
        '2': lastDay.month,
        '3': lastDay.day,
      }),
      _ActivityPeriod.month => context.tr('{0}년 {1}월', {
        '0': _referenceDate.year,
        '1': _referenceDate.month,
      }),
      _ActivityPeriod.year => context.tr('{0}년', {'0': _referenceDate.year}),
    };
  }

  void _movePeriod(int direction) {
    setState(() {
      _referenceDate = switch (_period) {
        _ActivityPeriod.week => DateTime(
          _referenceDate.year,
          _referenceDate.month,
          _referenceDate.day + 7 * direction,
        ),
        _ActivityPeriod.month => DateTime(
          _referenceDate.year,
          _referenceDate.month + direction,
        ),
        _ActivityPeriod.year => DateTime(
          _referenceDate.year + direction,
          _referenceDate.month,
        ),
      };
    });
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.tokens.bg,
    child: FutureBuilder<List<RunningRecord>>(
      future: _records,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _refreshRecords,
              child: Text(context.tr('기록을 불러오지 못했어요. 다시 시도')),
            ),
          );
        }
        return _buildActivity(context, snapshot.data);
      },
    ),
  );

  /// 기준 시안: docs/design/RUNLINE_screens/15_activity.png
  Widget _buildActivity(BuildContext context, List<RunningRecord>? records) {
    final t = context.tokens;
    final periodRecords = (records ?? const <RunningRecord>[]).where((record) {
      final date = record.startedAt.toLocal();
      return !date.isBefore(_periodStart) && date.isBefore(_periodEnd);
    }).toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    // 0.1km 미만 기록은 목록에는 보이지만 통계·달력 색에서는 뺀다 (홈과 같은 기준).
    final counted = periodRecords.where(countsInStats).toList();
    final stats = _ActivityStats(counted);
    final dailyMeters = <DateTime, double>{};
    for (final record in counted) {
      final day = DateUtils.dateOnly(record.startedAt.toLocal());
      dailyMeters.update(
        day,
        (meters) => meters + record.distanceMeters,
        ifAbsent: () => record.distanceMeters,
      );
    }
    final periodName = switch (_period) {
      _ActivityPeriod.week => context.tr('이번 주'),
      _ActivityPeriod.month => context.tr('이번 달'),
      _ActivityPeriod.year => context.tr('올해'),
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: ListView(
          key: const Key('activity-list'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          children: [
            Text(
              context.tr('활동'),
              style: TextStyle(
                color: t.label,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 41 / 34,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSegmented<_ActivityPeriod>(
              segments: _ActivityPeriod.values,
              value: _period,
              labelOf: (period) => switch (period) {
                _ActivityPeriod.week => context.tr('주'),
                _ActivityPeriod.month => context.tr('월|month'),
                _ActivityPeriod.year => context.tr('년'),
              },
              onChanged: (period) => setState(() => _period = period),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                IconButton(
                  onPressed: () => _movePeriod(-1),
                  tooltip: context.tr('이전 기간'),
                  icon: RunlineIcon(
                    RunlineIcons.chevronLeft,
                    size: 20,
                    color: t.tint,
                  ),
                ),
                Expanded(
                  child: Text(
                    _periodRangeLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _movePeriod(1),
                  tooltip: context.tr('다음 기간'),
                  icon: RunlineIcon(
                    RunlineIcons.chevronRight,
                    size: 20,
                    color: t.tint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (records == null) ...[
              _Skeleton(height: 150, color: t.skeleton),
              const SizedBox(height: AppSpacing.md),
              _Skeleton(height: 260, color: t.skeleton),
            ] else if (periodRecords.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: AppEmptyState(
                  icon: Icons.bar_chart_rounded,
                  title: context.tr('{0} 기록이 없어요', {'0': periodName}),
                  body: context.tr('첫 러닝을 마치면 거리와 페이스가 여기에 쌓여요'),
                ),
              )
            else ...[
              _SummaryCard(stats: stats),
              const SizedBox(height: AppSpacing.md),
              _GroupedCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('러닝 달력'),
                            style: TextStyle(
                              color: t.label,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          context.tr('{0}일 달렸어요', {'0': dailyMeters.length}),
                          style: TextStyle(color: t.secondary, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _RunningCalendar(
                      period: _period,
                      referenceDate: _referenceDate,
                      dailyMeters: dailyMeters,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.xxs,
                  bottom: AppSpacing.xs,
                ),
                child: Text(
                  context.tr('러닝 기록'),
                  style: TextStyle(
                    color: t.label,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _GroupedCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, record) in periodRecords.indexed) ...[
                      if (index > 0)
                        Divider(
                          height: .5,
                          thickness: .5,
                          indent: AppSpacing.md,
                          color: t.separator,
                        ),
                      _RecordRow(
                        record: record,
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) =>
                                RunningRecordDetailScreen(recordId: record.id),
                          ),
                        ),
                      ),
                    ],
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

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
  );
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.tokens.grouped,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: child,
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.stats});

  final _ActivityStats stats;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget item(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: t.secondary, fontSize: 12)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: t.label,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
    return _GroupedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('총 거리'),
            style: TextStyle(color: t.secondary, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              text: stats.totalKm,
              style: TextStyle(
                color: t.tint,
                fontSize: 48,
                fontWeight: FontWeight.w700,
                height: 1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              children: [
                TextSpan(
                  text: ' km',
                  style: TextStyle(color: t.label, fontSize: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: .5, thickness: .5, color: t.separator),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              item(
                context.tr('러닝|runs'),
                context.tr('{0}회', {'0': stats.runs}),
              ),
              item(context.tr('평균 페이스'), stats.pace),
              item(context.tr('총 시간'), stats.clock),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.onTap});

  final RunningRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final date = record.startedAt.toLocal();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.route?.name ??
                        switch (record.goalAchieved) {
                          true => context.tr('목표 러닝 · 달성'),
                          false => context.tr('목표 러닝 · 미달성'),
                          null => context.tr('자유 러닝'),
                        },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    context.tr('{0}월 {1}일 · {2}km', {
                      '0': date.month,
                      '1': date.day,
                      '2': (record.distanceMeters / 1000).toStringAsFixed(2),
                    }),
                    style: TextStyle(color: t.secondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            RunlineIcon(RunlineIcons.chevronRight, size: 16, color: t.tertiary),
          ],
        ),
      ),
    );
  }
}

enum _ActivityPeriod { week, month, year }

class _ActivityStats {
  _ActivityStats(Iterable<RunningRecord> records)
    : meters = records.fold(0.0, (sum, record) => sum + record.distanceMeters),
      elapsed = records.fold(
        Duration.zero,
        (sum, record) => sum + record.activeTime,
      ),
      runs = records.length.toString();

  final double meters;
  final Duration elapsed;
  final String runs;

  String get totalKm => (meters / 1000).toStringAsFixed(1);
  String get pace =>
      (RunningMeasurement()..distanceMeters = meters).pace(elapsed);

  /// 4:20:58 / 32:10
  String get clock {
    final seconds = elapsed.inSeconds;
    final h = seconds ~/ 3600;
    final m = (seconds % 3600 ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}

class _RunningCalendar extends StatelessWidget {
  const _RunningCalendar({
    required this.period,
    required this.referenceDate,
    required this.dailyMeters,
  });

  final _ActivityPeriod period;
  final DateTime referenceDate;
  final Map<DateTime, double> dailyMeters;

  @override
  Widget build(BuildContext context) {
    final calendar = switch (period) {
      _ActivityPeriod.week => _WeekCalendar(
        referenceDate: referenceDate,
        dailyMeters: dailyMeters,
      ),
      _ActivityPeriod.month => _MonthCalendar(
        year: referenceDate.year,
        month: referenceDate.month,
        dailyMeters: dailyMeters,
      ),
      _ActivityPeriod.year => _YearCalendar(
        year: referenceDate.year,
        dailyMeters: dailyMeters,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        calendar,
        const SizedBox(height: AppSpacing.sm),
        const _CalendarLegend(),
      ],
    );
  }
}

class _WeekCalendar extends StatelessWidget {
  const _WeekCalendar({required this.referenceDate, required this.dailyMeters});

  final DateTime referenceDate;
  final Map<DateTime, double> dailyMeters;

  @override
  Widget build(BuildContext context) {
    final firstDay = referenceDate.day - referenceDate.weekday + 1;
    final labels = [
      context.tr('월'),
      context.tr('화'),
      context.tr('수'),
      context.tr('목'),
      context.tr('금'),
      context.tr('토'),
      context.tr('일'),
    ];
    return Row(
      children: List.generate(7, (index) {
        final date = DateTime(
          referenceDate.year,
          referenceDate.month,
          firstDay + index,
        );
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              children: [
                _WeekdayText(labels[index]),
                const SizedBox(height: 6),
                SizedBox(
                  height: 32,
                  child: _CalendarDay(
                    meters: dailyMeters[DateUtils.dateOnly(date)],
                    label: '${date.day}',
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.year,
    required this.month,
    required this.dailyMeters,
  });

  final int year;
  final Map<DateTime, double> dailyMeters;
  final int month;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // 시안: 월요일부터
      Row(
        children: [
          _WeekdayLabel(context.tr('월')),
          _WeekdayLabel(context.tr('화')),
          _WeekdayLabel(context.tr('수')),
          _WeekdayLabel(context.tr('목')),
          _WeekdayLabel(context.tr('금')),
          _WeekdayLabel(context.tr('토')),
          _WeekdayLabel(context.tr('일')),
        ],
      ),
      const SizedBox(height: 6),
      _MonthGrid(year: year, month: month, dailyMeters: dailyMeters),
    ],
  );
}

class _YearCalendar extends StatelessWidget {
  const _YearCalendar({required this.year, required this.dailyMeters});

  final int year;
  final Map<DateTime, double> dailyMeters;

  @override
  Widget build(BuildContext context) => GridView.builder(
    itemCount: 12,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: AppSpacing.sm,
      mainAxisSpacing: AppSpacing.sm,
      childAspectRatio: 0.95,
    ),
    itemBuilder: (context, index) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('{0}월', {'0': index + 1}),
          style: TextStyle(color: context.tokens.secondary, fontSize: 11),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Expanded(
          child: _MonthGrid(
            year: year,
            month: index + 1,
            dailyMeters: dailyMeters,
            compact: true,
          ),
        ),
      ],
    ),
  );
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.year,
    required this.month,
    required this.dailyMeters,
    this.compact = false,
  });

  final int year;
  final Map<DateTime, double> dailyMeters;
  final int month;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(year, month, 1).weekday - 1; // 월요일 = 0
    final lastDay = DateTime(year, month + 1, 0).day;
    final itemCount = ((firstWeekday + lastDay + 6) ~/ 7) * 7;

    return GridView.builder(
      itemCount: itemCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: compact
          ? const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 1,
              mainAxisSpacing: 1,
              childAspectRatio: 1.5,
            )
          : const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              mainAxisExtent: 32,
            ),
      itemBuilder: (context, index) {
        final day = index - firstWeekday + 1;
        if (day < 1 || day > lastDay) return const SizedBox.shrink();
        final date = DateTime(year, month, day);
        return _CalendarDay(
          meters: dailyMeters[date],
          label: compact ? null : '$day',
          compact: compact,
        );
      },
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.meters,
    required this.label,
    this.compact = false,
  });

  final double? meters;
  final String? label;
  final bool compact;

  /// 0: 안 달림, 1: 5km 미만, 2: 5km 이상 (시안은 연한 핑크 / 핑크 두 단계)
  int get _stage {
    final distance = meters;
    if (distance == null) return 0;
    return distance < _CalendarDay.longRunMeters ? 1 : 2;
  }

  static const longRunMeters = 5000.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = switch (_stage) {
      0 => t.card,
      1 => t.softStrong,
      _ => t.accent,
    };
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(compact ? 2 : 8),
      ),
      child: label == null
          ? null
          : Text(
              label!,
              style: TextStyle(
                color: _stage == 2 ? t.ink : t.label,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      Expanded(child: Center(child: _WeekdayText(label)));
}

class _WeekdayText extends StatelessWidget {
  const _WeekdayText(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(color: context.tokens.secondary, fontSize: 11),
  );
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        _LegendItem(color: t.softStrong, label: context.tr('5km 미만')),
        _LegendItem(color: t.accent, label: context.tr('5km 이상')),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: AppSpacing.xxs),
      Text(
        label,
        style: TextStyle(color: context.tokens.secondary, fontSize: 11),
      ),
    ],
  );
}
