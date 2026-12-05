import 'package:flutter/material.dart';

import '../../app/app_fonts.dart';
import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'running_measurement.dart';
import '../../app/app_strings.dart';

/// 러닝 중 화면 색 (시안은 테마와 무관하게 항상 어두운 화면).
abstract final class RunningColors {
  static const bg = Color(0xFF121214);
  static const card = RunlinePalette.darkCard;
  static const control = Color(0xFF2C2C2E);
  static const label = Color(0xFFFFFFFF);
  static const sub = RunlinePalette.darkSecondary;
  static const sub75 = Color(0xBFEBEBF5); // rgba(235,235,245,0.75)
  static const track = Color(0x1FFFFFFF); // rgba(255,255,255,0.12)
  static const faint = Color(0x14FFFFFF); // rgba(255,255,255,0.08)
  static const paused = Color(0xFFFFB547);
  static const separator = RunlinePalette.darkSeparator;
}

/// 목표·루트 진행 막대 한 줄 (기록 페이지).
class RunningGoalProgress {
  const RunningGoalProgress({
    required this.value,
    required this.remaining,
    required this.reached,
  });

  final double value;

  /// "남은 거리 5.33km" / "남은 시간 03:10".
  final String remaining;
  final bool reached;
}

/// 루트 러닝일 때 지도 페이지 아래 정보.
class RunningRouteInfo {
  const RunningRouteInfo({required this.progress, required this.guidance});

  final double progress;
  final Widget guidance;
}

/// 하단 조작 버튼. 버튼의 동작과 활성 조건은 화면(RunningScreen)이 정한다.
class RunningControls {
  const RunningControls({
    required this.running,
    required this.toggleLabel,
    required this.onToggle,
    this.onToggleLongPress,
    this.onFinish,
    this.onFinishLongPress,
    this.finishHint,
  });

  /// true면 일시정지 아이콘, false면 재생 아이콘.
  final bool running;
  final String toggleLabel;
  final VoidCallback? onToggle;
  final VoidCallback? onToggleLongPress;
  final VoidCallback? onFinish;
  final VoidCallback? onFinishLongPress;

  /// 종료 버튼을 짧게 눌렀을 때 보여줄 안내 (길게 눌러야 끝나는 러닝).
  final String? finishHint;
}

/// 러닝 중 화면. 기준 시안: docs/design/RUNLINE_screens/10~12.
///
/// 기록 · 지도 · 구간 페이스 세 페이지를 옆으로 넘기고, 조작 버튼은 엄지 영역에 고정한다.
class RunningDashboard extends StatefulWidget {
  const RunningDashboard({
    super.key,
    required this.status,
    required this.statusColor,
    required this.planLabel,
    required this.gpsStatus,
    required this.distanceKm,
    required this.elapsed,
    required this.pace,
    required this.measurement,
    required this.map,
    required this.controls,
    this.goal,
    this.route,
    this.notices = const [],
  });

  final String status;
  final Color statusColor;
  final Widget planLabel;
  final Widget gpsStatus;
  final double distanceKm;
  final String elapsed;
  final String pace;
  final RunningMeasurement measurement;
  final Widget map;
  final RunningControls controls;
  final RunningGoalProgress? goal;
  final RunningRouteInfo? route;

  /// 저장 확인 중·저장 실패처럼 기록 페이지 위에 띄울 안내.
  final List<Widget> notices;

  @override
  State<RunningDashboard> createState() => _RunningDashboardState();
}

class _RunningDashboardState extends State<RunningDashboard> {
  static List<String> get _pageLabels => [tr('기록'), tr('지도'), tr('구간 페이스')];

  final _pages = PageController();
  int _page = 0;
  bool _locked = false;
  bool _showFinishHint = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    setState(() => _page = page);
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: RunningColors.bg,
      body: DefaultTextStyle.merge(
        style: const TextStyle(color: RunningColors.label),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: media.padding.top + 5),
                    _header(),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        onPageChanged: (page) => setState(() => _page = page),
                        children: [
                          _KeepAlive(child: _recordPage()),
                          _KeepAlive(child: _mapPage()),
                          _KeepAlive(child: _splitPage()),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _controls(media.padding.bottom),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 24,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              widget.status,
              style: TextStyle(
                color: widget.statusColor,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        DefaultTextStyle.merge(
          style: const TextStyle(color: RunningColors.sub, fontSize: 13),
          child: widget.planLabel,
        ),
        DefaultTextStyle.merge(
          style: const TextStyle(color: RunningColors.sub, fontSize: 13),
          child: widget.gpsStatus,
        ),
        const SizedBox(height: AppSpacing.md - 4),
        Semantics(
          container: true,
          label: context.tr('러닝 정보'),
          child: Row(
            children: [
              for (final (index, label) in _pageLabels.indexed) ...[
                if (index > 0) const SizedBox(width: 20),
                _PageTab(
                  label: label,
                  selected: _page == index,
                  onTap: () => _goTo(index),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  /// 하단 고정 조작 영역에 가려지지 않도록 각 페이지 아래에 두는 여백.
  static const _bottomInset = 150.0;

  Widget _recordPage() {
    final goal = widget.goal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        20,
        AppSpacing.lg,
        _bottomInset,
      ),
      children: [
        for (final notice in widget.notices) ...[
          notice,
          const SizedBox(height: AppSpacing.sm),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            widget.distanceKm.toStringAsFixed(2),
            key: const Key('running-distance'),
            style: const TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 108,
              fontWeight: FontWeight.w900,
              height: .9,
              letterSpacing: -2,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('킬로미터'),
          style: TextStyle(
            color: RunningColors.sub,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (goal != null) ...[
          const SizedBox(height: AppSpacing.md),
          _Bar(value: goal.value, height: 8),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.reached
                      ? context.tr('목표 달성! 계속 달려도 기록돼요')
                      : goal.remaining,
                  style: const TextStyle(
                    color: RunningColors.sub75,
                    fontSize: 13,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                '${(goal.value.clamp(0, 1) * 100).round()}%',
                style: const TextStyle(
                  color: RunlinePalette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        // TODO: 데이터 연결 필요 (시안 10_running_1_record) - 칼로리, 심박수, 고도, 누적 상승
        // 측정 데이터가 없어 시간·평균 페이스만 표시한다 (가짜 숫자 금지).
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Stat(label: context.tr('시간'), value: widget.elapsed),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: _Stat(label: context.tr('평균 페이스'), value: widget.pace),
            ),
          ],
        ),
      ],
    );
  }

  Widget _mapPage() {
    final route = widget.route;
    final legend = <(Widget, String)>[
      (const _LegendLine(), context.tr('달린 길')),
      if (route != null) (const _LegendLine(opacity: .35), context.tr('남은 루트')),
      (const _LegendDot(), context.tr('현재 위치')),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.md, 20, _bottomInset),
      children: [
        SizedBox(
          height: 400,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.map,
                Positioned(
                  left: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: _MapPill(
                    child: Text.rich(
                      TextSpan(
                        text: widget.distanceKm.toStringAsFixed(2),
                        children: const [
                          TextSpan(
                            text: ' km',
                            style: TextStyle(
                              color: RunningColors.sub,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: _MapPill(child: Text(widget.elapsed)),
                ),
              ],
            ),
          ),
        ),
        if (route != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('루트 진행'),
                  style: TextStyle(color: RunningColors.sub, fontSize: 13),
                ),
              ),
              Text(
                '${(route.progress.clamp(0, 1) * 100).round()}%',
                style: const TextStyle(
                  color: RunlinePalette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _Bar(
            value: route.progress,
            height: 6,
            key: const Key('course-progress'),
          ),
          const SizedBox(height: AppSpacing.xs),
          DefaultTextStyle.merge(
            style: const TextStyle(color: RunningColors.sub75, fontSize: 13),
            child: route.guidance,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            for (final (mark, label) in legend)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  mark,
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      color: RunningColors.sub75,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _splitPage() => RunningSplitPage(
    measurement: widget.measurement,
    distanceKm: widget.distanceKm,
    pace: widget.pace,
    bottomInset: _bottomInset,
  );

  Widget _controls(double bottomPadding) {
    final controls = widget.controls;
    final locked = _locked;
    final hint = locked
        ? context.tr('화면이 잠겨 있어요 · 자물쇠를 눌러 풀어요')
        : _showFinishHint
        ? controls.finishHint
        : null;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [RunningColors.bg, RunningColors.bg, Color(0x00121214)],
          stops: [0, .72, 1],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: AppSpacing.xl, bottom: bottomPadding + 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _pageLabels.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _page == i ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _page == i
                            ? RunlinePalette.accent
                            : const Color(0x4DFFFFFF),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RoundButton(
                  tooltip: locked
                      ? context.tr('화면 잠금 해제')
                      : context.tr('화면 잠금'),
                  selected: locked,
                  onPressed: () => setState(() {
                    _locked = !locked;
                    _showFinishHint = false;
                  }),
                  child: RunlineIcon(
                    RunlineIcons.lock,
                    size: 20,
                    color: locked ? Colors.black : Colors.white,
                  ),
                ),
                const SizedBox(width: 28),
                _ToggleButton(
                  tooltip: controls.toggleLabel,
                  running: controls.running,
                  onPressed: locked ? null : controls.onToggle,
                  onLongPress: locked ? null : controls.onToggleLongPress,
                ),
                const SizedBox(width: 28),
                _RoundButton(
                  tooltip: context.tr('종료'),
                  onPressed: locked
                      ? null
                      : controls.onFinish ??
                            (controls.onFinishLongPress == null
                                ? null
                                : () => setState(() => _showFinishHint = true)),
                  onLongPress: locked ? null : controls.onFinishLongPress,
                  child: const RunlineIcon(
                    RunlineIcons.stop,
                    size: 20,
                    color: Colors.white,
                    fill: true,
                  ),
                ),
              ],
            ),
            if (hint != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                hint,
                style: const TextStyle(color: Color(0xB3EBEBF5), fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 구간 페이스 페이지 (시안 12). 자유·목표 러닝과 루트 러닝이 같이 쓴다.
class RunningSplitPage extends StatefulWidget {
  const RunningSplitPage({
    super.key,
    required this.measurement,
    required this.distanceKm,
    required this.pace,
    required this.bottomInset,
    this.light = false,
  });

  final RunningMeasurement measurement;
  final double distanceKm;
  final String pace;

  /// true면 밝은 배경용 색(루트 러닝). 기본은 어두운 러닝 화면 색.
  final bool light;

  /// 아래 조작 영역에 가려지지 않도록 비워 둘 높이.
  final double bottomInset;

  @override
  State<RunningSplitPage> createState() => _RunningSplitPageState();
}

class _RunningSplitPageState extends State<RunningSplitPage> {
  int _splitPointCount = -1;
  List<Duration> _splits = const [];

  /// 측정 지점 수가 바뀔 때만 구간을 다시 계산한다.
  List<Duration> _splitsOf(RunningMeasurement measurement) {
    if (_splitPointCount != measurement.pointCount) {
      _splitPointCount = measurement.pointCount;
      _splits = _buildSplits(measurement);
    }
    return _splits;
  }

  @override
  Widget build(BuildContext context) {
    final splits = _splitsOf(widget.measurement);
    final fastest = splits.isEmpty
        ? null
        : splits.reduce((a, b) => a <= b ? a : b);
    final completedKm = splits.length;
    final currentKm = (widget.distanceKm - completedKm).clamp(0.0, 1.0);
    final c = widget.light
        ? _SplitColors.light(context.tokens)
        : _SplitColors.dark;
    final divider = Divider(height: .5, thickness: .5, color: c.separator);
    return ListView(
      padding: EdgeInsets.fromLTRB(20, AppSpacing.md, 20, widget.bottomInset),
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: context.tr('평균 페이스'),
                value: widget.pace,
                colors: c,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _SummaryCard(
                label: context.tr('가장 빠른 구간'),
                value: fastest == null ? '--' : _formatPace(fastest),
                accent: fastest != null,
                colors: c,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: ColoredBox(
            color: c.card,
            child: Column(
              children: [
                for (final (index, split) in splits.indexed) ...[
                  if (index > 0) divider,
                  _SplitRow(
                    km: index + 1,
                    // 가장 빠른 구간을 가득 찬 막대로 두고 나머지는 상대 길이로 그린다.
                    fraction: fastest!.inMicroseconds / split.inMicroseconds,
                    pace: _formatPace(split),
                    fastest: split == fastest,
                    colors: c,
                  ),
                ],
                if (splits.isNotEmpty) divider,
                _CurrentSplitRow(
                  km: completedKm + 1,
                  distanceKm: currentKm,
                  colors: c,
                ),
              ],
            ),
          ),
        ),
        if (splits.isEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr('1km를 달리면 첫 구간 기록이 생겨요'),
            textAlign: TextAlign.center,
            style: TextStyle(color: c.sub, fontSize: 13),
          ),
        ],
      ],
    );
  }
}

/// 구간 페이스 페이지 색. 어두운 러닝 화면(기본)과 밝은 루트 러닝 화면.
class _SplitColors {
  const _SplitColors({
    required this.card,
    required this.separator,
    required this.label,
    required this.sub,
    required this.faint,
    required this.current,
    required this.accentText,
  });

  static const dark = _SplitColors(
    card: RunningColors.card,
    separator: RunningColors.separator,
    label: RunningColors.label,
    sub: RunningColors.sub,
    faint: RunningColors.faint,
    current: Color(0x80FFFFFF),
    accentText: RunlinePalette.accent,
  );

  factory _SplitColors.light(RunlineTokens t) => _SplitColors(
    card: t.grouped,
    separator: t.separator,
    label: t.label,
    sub: t.secondary,
    faint: t.fill,
    current: t.tertiary,
    accentText: t.tint,
  );

  final Color card, separator, label, sub, faint, current, accentText;
}

class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

/// 지도 페이지를 한 번 띄운 뒤에는 다른 페이지로 넘겨도 지도를 다시 만들지 않는다.
class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _PageTab extends StatelessWidget {
  const _PageTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: SizedBox(
        height: 40,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? RunningColors.label : RunningColors.sub,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (selected)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: RunlinePalette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({super.key, required this.value, required this.height});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: height,
      backgroundColor: RunningColors.track,
      color: RunlinePalette.accent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: RunningColors.sub, fontSize: 13),
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            height: 1.25,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );
}

class _MapPill extends StatelessWidget {
  const _MapPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 36,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xD9121214), // rgba(18,18,20,0.85)
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: DefaultTextStyle.merge(
      style: const TextStyle(
        color: RunningColors.label,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      child: child,
    ),
  );
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({this.opacity = 1});

  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    height: 6,
    decoration: BoxDecoration(
      color: RunlinePalette.accent.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot();

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    // 지도 위 현재 위치 마커와 같은 모양: 진한 핑크 점 + 흰 테두리
    decoration: BoxDecoration(
      color: RunlinePalette.lightTint,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.colors,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;
  final _SplitColors colors;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: colors.card,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: colors.sub, fontSize: 12)),
        Text(
          value,
          style: TextStyle(
            color: accent ? colors.accentText : colors.label,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({
    required this.km,
    required this.fraction,
    required this.pace,
    required this.fastest,
    required this.colors,
  });

  final int km;
  final double fraction;
  final String pace;
  final bool fastest;
  final _SplitColors colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(
              '${km}km',
              style: TextStyle(
                color: colors.label,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _InlineBar(
              track: colors.faint,
              fraction: fraction,
              color: fastest
                  ? RunlinePalette.accent
                  : const Color(0x73FF6EF0), // rgba(255,110,240,0.45)
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 48,
            child: Text(
              pace,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.label,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (fastest) ...[
            const SizedBox(width: AppSpacing.sm),
            Container(
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: RunlinePalette.accent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                context.tr('최고'),
                style: TextStyle(
                  color: RunlinePalette.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _CurrentSplitRow extends StatelessWidget {
  const _CurrentSplitRow({
    required this.km,
    required this.distanceKm,
    required this.colors,
  });

  final int km;
  final double distanceKm;
  final _SplitColors colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(
              '${km}km',
              style: TextStyle(
                color: colors.accentText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _InlineBar(
              track: colors.faint,
              fraction: distanceKm,
              color: colors.current,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            context.tr('진행 중 {0}km', {'0': distanceKm.toStringAsFixed(2)}),
            style: TextStyle(
              color: colors.sub,
              fontSize: 13,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}

class _InlineBar extends StatelessWidget {
  const _InlineBar({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) => Container(
    height: 8,
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(
      color: track,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: FractionallySizedBox(
      widthFactor: fraction.clamp(0.0, 1.0),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    ),
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.onLongPress,
    this.selected = false,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null || onLongPress != null;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: enabled ? 1 : .4,
        child: Material(
          color: selected ? Colors.white : RunningColors.control,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            onLongPress: onLongPress,
            child: SizedBox.square(dimension: 56, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.tooltip,
    required this.running,
    required this.onPressed,
    this.onLongPress,
  });

  final String tooltip;
  final bool running;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null || onLongPress != null;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: enabled ? 1 : .4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: RunlinePalette.accent.withValues(alpha: .18),
                spreadRadius: 8,
              ),
            ],
          ),
          child: Material(
            color: RunlinePalette.accent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              onLongPress: onLongPress,
              child: SizedBox.square(
                dimension: 84,
                child: Center(
                  child: running
                      ? const RunlineIcon(
                          RunlineIcons.pause,
                          size: 32,
                          strokeWidth: 3.2,
                          color: RunlinePalette.ink,
                        )
                      : const RunlineIcon(
                          RunlineIcons.play,
                          size: 32,
                          color: RunlinePalette.ink,
                          fill: true,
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

String _formatPace(Duration pace) =>
    "${pace.inMinutes}'${(pace.inSeconds % 60).toString().padLeft(2, '0')}\"";

List<Duration> _buildSplits(RunningMeasurement measurement) {
  final points = measurement.points;
  final starts = measurement.segmentStarts.toSet();
  final result = <Duration>[];
  var meters = 0.0;
  var microseconds = 0.0;
  for (var i = 1; i < points.length; i++) {
    if (starts.contains(i)) continue;
    final distance = RunningMeasurement.surfaceDistance(
      points[i - 1],
      points[i],
    );
    if (distance <= 0) continue;
    final elapsed = points[i].timestamp.difference(points[i - 1].timestamp);
    if (elapsed <= Duration.zero) continue;
    final microsPerMeter = elapsed.inMicroseconds / distance;
    var remaining = distance;
    while (meters + remaining >= 1000) {
      final needed = 1000 - meters;
      microseconds += needed * microsPerMeter;
      result.add(Duration(microseconds: microseconds.round()));
      remaining -= needed;
      meters = 0;
      microseconds = 0;
    }
    meters += remaining;
    microseconds += remaining * microsPerMeter;
  }
  return result;
}

/// 루트 러닝 지도 위에 띄우는 동그란 흰 버튼 (뒤로·내 위치·화면 잠금).
class RouteMapButton extends StatelessWidget {
  const RouteMapButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.selected = false,
    this.fill = false,
  });

  final String tooltip;
  final String icon;
  final VoidCallback? onPressed;

  /// 켜진 상태(화면 잠금, 위치 따라가기)는 진한 배경으로 보여준다.
  final bool selected;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: onPressed == null ? .4 : 1,
        child: Material(
          color: selected ? t.strong : t.card,
          elevation: 3,
          shadowColor: const Color(0x40000000),
          shape: CircleBorder(side: BorderSide(color: t.separator, width: .5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 52,
              child: Center(
                child: RunlineIcon(
                  icon,
                  size: 22,
                  strokeWidth: 2.2,
                  fill: fill,
                  color: selected ? t.onStrong : t.label,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 지도 아래에 붙는 흰 시트. 위 모서리를 둥글게 해서 지도 위로 살짝 겹친다.
class RouteBottomSheet extends StatelessWidget {
  const RouteBottomSheet({super.key, required this.child});

  /// 지도 위로 겹치는 높이 (둥근 모서리 만큼).
  static const overlap = 24.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Transform.translate(
      offset: const Offset(0, -overlap),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F000000),
              blurRadius: 16,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// 루트 러닝 중 화면. 자유·목표 러닝(RunningDashboard)과 따로 둔다.
///
/// 1페이지는 지도를 전체에 깔고 위에 루트 진행률, 오른쪽에 동그란 버튼 줄을 둔다.
/// 옆으로 넘기면 2페이지에 자유 러닝과 같은 구간 페이스 페이지가 나온다.
/// 아래 흰 시트(시간·거리·페이스, 일시정지·종료)는 두 페이지에 같이 보인다.
/// 버튼의 동작과 활성 조건은 RunningDashboard와 같다 (RunningControls).
// TODO(route-run): 시안의 '지도 어둡게'·'음성 안내' 버튼은 기능이 없어 넣지 않았다.
class RouteRunningDashboard extends StatefulWidget {
  const RouteRunningDashboard({
    super.key,
    required this.status,
    required this.statusColor,
    required this.planLabel,
    required this.gpsStatus,
    required this.distanceKm,
    required this.elapsed,
    required this.pace,
    required this.measurement,
    required this.map,
    required this.controls,
    required this.progress,
    required this.guidance,
    this.mapButtons = const [],
    this.notices = const [],
  });

  final String status;
  final Color statusColor;
  final Widget planLabel;
  final Widget gpsStatus;
  final double distanceKm;
  final String elapsed;
  final String pace;
  final RunningMeasurement measurement;

  /// 지도만 (버튼 없이). 버튼은 [mapButtons]로 오른쪽 줄에 놓는다.
  final Widget map;
  final RunningControls controls;

  /// 코스 통과 비율 (0~1).
  final double progress;
  final Widget guidance;

  /// 오른쪽 버튼 줄에 화면 잠금 아래로 놓을 버튼 (시설 표시, 내 위치).
  final List<Widget> mapButtons;
  final List<Widget> notices;

  @override
  State<RouteRunningDashboard> createState() => _RouteRunningDashboardState();
}

class _RouteRunningDashboardState extends State<RouteRunningDashboard> {
  static const _pageCount = 2;

  final _pages = PageController();
  int _page = 0;
  bool _locked = false;
  bool _showFinishHint = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (page < 0 || page >= _pageCount || page == _page) return;
    setState(() => _page = page);
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final media = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: t.card,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (page) => setState(() => _page = page),
              children: [
                _KeepAlive(child: _mapPage(media)),
                _KeepAlive(
                  child: ColoredBox(
                    color: context.tokens.bg,
                    child: Padding(
                      padding: EdgeInsets.only(top: media.padding.top),
                      child: RunningSplitPage(
                        measurement: widget.measurement,
                        distanceKm: widget.distanceKm,
                        pace: widget.pace,
                        bottomInset: RouteBottomSheet.overlap + AppSpacing.md,
                        light: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 지도는 손가락 이동을 지도가 받으므로, 시트를 옆으로 밀어도 페이지가 넘어간다.
          // 시트는 위로 겹쳐 올라가 있어 감지기는 시트 안쪽에 둔다.
          RouteBottomSheet(
            child: GestureDetector(
              key: const Key('route-run-sheet'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -150) _goTo(_page + 1);
                if (velocity > 150) _goTo(_page - 1);
              },
              child: _sheet(media),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapPage(MediaQueryData media) {
    final t = context.tokens;
    final percent = (widget.progress.clamp(0, 1) * 100).round();
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: t.mapBg, child: widget.map),
        Positioned(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: media.padding.top + AppSpacing.xs,
          child: Material(
            color: t.card,
            elevation: 3,
            shadowColor: const Color(0x40000000),
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('루트 진행'),
                          style: TextStyle(color: t.secondary, fontSize: 13),
                        ),
                      ),
                      Text(
                        '$percent%',
                        key: const Key('course-progress-percent'),
                        style: TextStyle(
                          color: t.tint,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      key: const Key('course-progress'),
                      value: widget.progress.clamp(0, 1),
                      minHeight: 6,
                      backgroundColor: t.fill,
                      color: t.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DefaultTextStyle.merge(
                    style: TextStyle(color: t.secondary, fontSize: 12),
                    child: widget.guidance,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: AppSpacing.md,
          bottom: RouteBottomSheet.overlap + AppSpacing.md,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RouteMapButton(
                tooltip: _locked ? context.tr('화면 잠금 해제') : context.tr('화면 잠금'),
                icon: RunlineIcons.lock,
                selected: _locked,
                onPressed: () => setState(() {
                  _locked = !_locked;
                  _showFinishHint = false;
                }),
              ),
              for (final button in widget.mapButtons) ...[
                const SizedBox(height: AppSpacing.sm),
                button,
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sheet(MediaQueryData media) {
    final t = context.tokens;
    final controls = widget.controls;
    final locked = _locked;
    final hint = locked
        ? context.tr('화면이 잠겨 있어요 · 자물쇠를 눌러 풀어요')
        : _showFinishHint
        ? controls.finishHint
        : null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm + media.padding.bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: context.tr('페이지 {0} / {1}', {
                  '0': _page + 1,
                  '1': _pageCount,
                }),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pageCount; i++)
                      GestureDetector(
                        key: ValueKey('route-run-page-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _goTo(i),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: _page == i ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _page == i ? t.accent : t.tertiary,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  Text(
                    widget.status,
                    style: TextStyle(
                      color: widget.statusColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: t.secondary, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: widget.planLabel,
                    ),
                  ),
                ],
              ),
              DefaultTextStyle.merge(
                style: TextStyle(color: t.secondary, fontSize: 12),
                child: widget.gpsStatus,
              ),
              for (final notice in widget.notices) ...[
                const SizedBox(height: AppSpacing.xs),
                notice,
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _SheetStat(
                      value: widget.elapsed,
                      label: context.tr('시간'),
                    ),
                  ),
                  Expanded(
                    child: _SheetStat(
                      value: widget.distanceKm.toStringAsFixed(2),
                      label: context.tr('거리(km)'),
                      valueKey: const Key('running-distance'),
                    ),
                  ),
                  Expanded(
                    child: _SheetStat(
                      value: widget.pace,
                      label: context.tr('페이스'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Spacer(),
                  _ToggleButton(
                    tooltip: controls.toggleLabel,
                    running: controls.running,
                    onPressed: locked ? null : controls.onToggle,
                    onLongPress: locked ? null : controls.onToggleLongPress,
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.center,
                      child: _RoundButton(
                        tooltip: context.tr('종료'),
                        onPressed: locked
                            ? null
                            : controls.onFinish ??
                                  (controls.onFinishLongPress == null
                                      ? null
                                      : () => setState(
                                          () => _showFinishHint = true,
                                        )),
                        onLongPress: locked ? null : controls.onFinishLongPress,
                        child: const RunlineIcon(
                          RunlineIcons.stop,
                          size: 20,
                          color: Colors.white,
                          fill: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (hint != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.secondary, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetStat extends StatelessWidget {
  const _SheetStat({required this.value, required this.label, this.valueKey});

  final String value;
  final String label;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            key: valueKey,
            maxLines: 1,
            style: TextStyle(
              color: t.label,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(label, style: TextStyle(color: t.secondary, fontSize: 13)),
      ],
    );
  }
}
