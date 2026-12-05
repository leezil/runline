import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../facilities/facility_api.dart';
import '../facilities/facility_controller.dart';
import '../facilities/facility_controls.dart';

import '../../app/app_spacing.dart';
import '../../shared/widgets/runline_icon.dart';
import '../../shared/widgets/runline_map_view.dart';
import 'running_timer.dart';
import 'running_goal.dart';
import '../../shared/widgets/running_map_data.dart';
import '../club/club_ui.dart';
import 'running_tabs.dart';
import 'route_navigation.dart';
import '../../app/runline_tokens.dart';
import 'running_controller.dart';
import 'running_location.dart';
import '../route_recommendation/recommended_route.dart';
import 'history/running_history_repository.dart';
import 'history/running_record.dart';
import 'history/running_session_recorder.dart';
import 'history/running_record_detail_screen.dart';
import '../../app/app_strings.dart';

class RunningScreen extends StatefulWidget {
  const RunningScreen({
    super.key,
    this.createTimer = RunningTimer.new,
    this.goal,
    this.selectedRoute,
    this.location,
    this.history,
    this.facilityApi,
  });

  static const homeStartRunningRoute = 'Home_startRunning';

  final RunningTimer Function() createTimer;
  final RunningLocation? location;
  final RunningHistoryRepository? history;
  final FacilityApi? facilityApi;

  /// The optional goal for this run. Direct START remains a run without a goal.
  final RunningGoal? goal;

  /// Validated API route snapshot. Navigation is outside this screen's scope.
  final RecommendedRoute? selectedRoute;

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen>
    with WidgetsBindingObserver {
  late final RunningTimer _timer;
  late final RunningController _run;
  RecommendedRoute? _route;
  RunningSessionRecorder? _recorder;
  bool _loadingHistory = true;
  bool _storageError = false;
  bool _saving = false;
  bool _retryingStorage = false;
  bool _foreground = true;
  bool _following = true;
  int _recenter = 0;
  late final FacilityController _facilities;

  @override
  void initState() {
    super.initState();
    _facilities = FacilityController(widget.facilityApi ?? FacilityApi())
      ..addListener(_facilityChanged);
    _timer = widget.createTimer();
    _run = RunningController(
      location: widget.location ?? GeolocatorRunningLocation(),
      timer: _timer,
      goal: widget.goal,
      route: widget.selectedRoute,
    );
    _route = widget.selectedRoute;
    WidgetsBinding.instance.addObserver(this);
    _initializeHistory();
  }

  Future<void> _initializeHistory() async {
    RunningRecord? restored;
    try {
      final repository = widget.history ?? await RunningHistory.open();
      final unfinished = await repository.list(finished: false);
      if (!mounted || _timer.status == RunningStatus.finished) return;
      if (unfinished.isNotEmpty) {
        final recover = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text(context.tr('미완료 러닝')),
            content: Text(
              context.tr('저장된 러닝을 이어서 진행할까요? 복구 후 재개를 누르면 GPS를 다시 확인합니다.'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('새 러닝')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.tr('이어서 진행')),
              ),
            ],
          ),
        );
        if (!mounted || _timer.status == RunningStatus.finished) return;
        if (recover == true) {
          restored = unfinished.first;
          _run.restore(restored);
          _route = restored.route;
        }
      }
      _recorder = RunningSessionRecorder(
        run: _run,
        repository: repository,
        route: _route,
        restored: restored,
      )..addListener(_historyChanged);
    } catch (_) {
      // Storage failure must not crash tracking or expose a raw database error.
      _storageError = true;
    }
    if (!mounted || _timer.status == RunningStatus.finished) return;
    setState(() => _loadingHistory = false);
    if (restored == null && _foreground) await _run.startOrResume();
  }

  void _historyChanged() {
    if (mounted) setState(() => _storageError = _recorder!.hasSaveError);
  }

  Future<void> _retryStorage() async {
    if (_retryingStorage) return;
    setState(() => _retryingStorage = true);
    try {
      if (_recorder == null) {
        final repository = widget.history ?? await RunningHistory.open();
        if (!mounted) return;
        _recorder = RunningSessionRecorder(
          run: _run,
          repository: repository,
          route: _route,
        )..addListener(_historyChanged);
      }
      _recorder!.checkpoint();
      await _recorder!.flush();
      if (mounted) setState(() => _storageError = _recorder!.hasSaveError);
    } catch (_) {
      if (mounted) setState(() => _storageError = true);
    } finally {
      if (mounted) setState(() => _retryingStorage = false);
    }
  }

  Future<void> _finish() async {
    if (_saving || _timer.status == RunningStatus.finished) return;
    setState(() => _saving = true);
    await _run.finish();
    await _recorder?.flush();
    if (mounted) setState(() => _saving = false);
  }

  /// 러닝 중 뒤로가기 확인 시트. "나가기"를 고르면 true.
  Future<bool> _confirmLeave() async {
    final leave = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final t = context.tokens;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('러닝을 그만할까요?'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t.label,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: FilledButton.styleFrom(
                    backgroundColor: t.accent,
                    foregroundColor: t.ink,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(context.tr('계속 달리기')),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: TextButton.styleFrom(
                    foregroundColor: t.red,
                    minimumSize: const Size.fromHeight(50),
                    textStyle: const TextStyle(fontSize: 17),
                  ),
                  child: Text(context.tr('나가기')),
                ),
              ],
            ),
          ),
        );
      },
    );
    return leave ?? false;
  }

  void _returnHome() {
    if (_saving || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  @override
  void dispose() {
    _facilities.removeListener(_facilityChanged);
    _facilities.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _recorder?.removeListener(_historyChanged);
    _recorder?.dispose();
    _run.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _facilities.setActive(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_foreground) return;
      _foreground = false;
      if (supportsBackgroundRunning && _timer.status == RunningStatus.running) {
        _recorder?.checkpoint();
      } else {
        _run.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      _foreground = true;
    }
  }

  void _facilityChanged() {
    if (mounted) setState(() {});
  }

  String _goalLabel(RunningGoal goal) => switch (goal) {
    DistanceGoal(:final distanceKm) => context.tr('오늘 목표 · {0}', {
      '0': _km(distanceKm),
    }),
    DurationGoal(:final duration) => context.tr('오늘 목표 · {0}분', {
      '0': duration.inMinutes,
    }),
  };

  /// 5 → "5km", 6.2 → "6.2km" (시안 표기).
  static String _km(double km) =>
      '${km == km.roundToDouble() ? km.toStringAsFixed(0) : km.toStringAsFixed(1)}km';

  static String _clock(Duration duration) {
    final seconds = duration.inSeconds;
    final h = seconds ~/ 3600;
    final m = (seconds % 3600 ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  /// 러닝 중 화면 (시안 10~12). 버튼 동작·활성 조건은 이전 화면과 같다.
  Widget _dashboard(
    RouteNavigation? nav,
    Widget map,
    Widget gpsStatus, {
    required Widget mapView,
  }) {
    final status = _timer.status;
    final active = status == RunningStatus.running;
    final ready = status == RunningStatus.ready;
    final goal = _run.goal;
    final distanceKm = _run.measurement.distanceMeters / 1000;

    // 루트 러닝은 GPS 총거리가 아니라 코스 통과 비율로 진행을 보여준다.
    final RunningGoalProgress? progress = nav != null
        ? RunningGoalProgress(
            value: nav.progress,
            remaining: context.tr('남은 거리 {0}km', {
              '0': (nav.remainingMeters / 1000).toStringAsFixed(2),
            }),
            reached: nav.completed,
          )
        : switch (goal) {
            DistanceGoal(:final distanceKm) => RunningGoalProgress(
              value: _run.goalProgress,
              remaining: context.tr('남은 거리 {0}km', {
                '0': math
                    .max(0, distanceKm - _run.measurement.distanceMeters / 1000)
                    .toStringAsFixed(2),
              }),
              reached: _run.goalProgress >= 1,
            ),
            DurationGoal(:final duration) => RunningGoalProgress(
              value: _run.goalProgress,
              remaining: context.tr('남은 시간 {0}', {
                '0': _clock(
                  duration > _timer.elapsed
                      ? duration - _timer.elapsed
                      : Duration.zero,
                ),
              }),
              reached: _run.goalProgress >= 1,
            ),
            null => null,
          };

    final RunningControls controls;
    if (nav == null && goal != null) {
      // 목표 러닝: 종료는 길게 눌러야 하고, 달리는 중에는 일시정지 버튼을 길게 눌러도 끝난다.
      controls = RunningControls(
        running: active,
        toggleLabel: active
            ? context.tr('일시정지')
            : (ready ? context.tr('다시 시작') : context.tr('재개')),
        onToggle: active
            ? _run.pause
            : _loadingHistory || _run.preparing
            ? null
            : _run.startOrResume,
        onToggleLongPress: active ? _finish : null,
        onFinishLongPress: _loadingHistory ? null : _finish,
        finishHint: context.tr('종료하려면 길게 눌러주세요'),
      );
    } else {
      final toggleDisabled = _run.preparing || _loadingHistory;
      controls = RunningControls(
        running: active,
        toggleLabel: switch (status) {
          RunningStatus.ready => context.tr('다시 시작'),
          RunningStatus.paused => context.tr('재개'),
          _ => context.tr('일시정지'),
        },
        onToggle: toggleDisabled
            ? null
            : () {
                if (_timer.status == RunningStatus.running) {
                  _run.pause();
                } else {
                  _run.startOrResume();
                }
              },
        onFinish: _loadingHistory ? null : _finish,
      );
    }

    // 루트 러닝은 지도를 전체에 까는 화면을 따로 쓴다. 버튼 동작은 위에서 정한 그대로다.
    if (nav != null) {
      final t = context.tokens;
      return RouteRunningDashboard(
        status: switch (status) {
          RunningStatus.running => context.tr('러닝 중'),
          RunningStatus.paused => context.tr('일시정지'),
          _ => context.tr('러닝 시작 준비'),
        },
        statusColor: switch (status) {
          RunningStatus.running => t.tint,
          RunningStatus.paused => RunningColors.paused,
          _ => t.secondary,
        },
        planLabel: Text(
          '${_route!.name} · ${_km(_route!.distanceKm)}',
          key: const Key('running-mode'),
        ),
        gpsStatus: gpsStatus,
        distanceKm: distanceKm,
        elapsed: _timer.formattedElapsed,
        pace: _run.pace,
        measurement: _run.measurement,
        map: mapView,
        controls: controls,
        progress: nav.progress,
        guidance: _routeGuidance(nav),
        mapButtons: [
          FacilityControls(controller: _facilities),
          RouteMapButton(
            key: const Key('recenter-location'),
            tooltip: _following
                ? context.tr('현재 위치 추적 중')
                : context.tr('현재 위치로 돌아가기'),
            icon: RunlineIcons.location,
            selected: _following,
            onPressed: _run.currentPosition == null
                ? null
                : () => setState(() {
                    _following = true;
                    _recenter++;
                  }),
          ),
        ],
        notices: _notices(sub: t.secondary),
      );
    }

    return RunningDashboard(
      status: switch (status) {
        RunningStatus.running => context.tr('러닝 중'),
        RunningStatus.paused => context.tr('일시정지'),
        _ => context.tr('러닝 시작 준비'),
      },
      statusColor: switch (status) {
        RunningStatus.running => RunlinePalette.accent,
        RunningStatus.paused => RunningColors.paused,
        _ => RunningColors.sub,
      },
      planLabel: nav != null
          ? Text(
              '${_route!.name} · ${_km(_route!.distanceKm)}',
              key: const Key('running-mode'),
            )
          : goal != null
          ? Text(_goalLabel(goal), key: const Key('running-goal-label'))
          : Text(context.tr('자유 러닝'), key: Key('running-mode')),
      gpsStatus: gpsStatus,
      distanceKm: distanceKm,
      elapsed: _timer.formattedElapsed,
      pace: _run.pace,
      measurement: _run.measurement,
      map: map,
      controls: controls,
      goal: progress,
      route: nav == null
          ? null
          : RunningRouteInfo(
              progress: nav.progress,
              guidance: _routeGuidance(nav),
            ),
      notices: _notices(),
    );
  }

  /// 루트 안내 문구 (루트 러닝 화면 공용).
  Widget _routeGuidance(RouteNavigation nav) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        !nav.passageReliable && _timer.status == RunningStatus.running
            ? context.tr('정확한 GPS 신호를 기다리고 있어요. 코스 통과 판정을 잠시 미뤄요.')
            : nav.offRoute
            ? context.tr('추천 코스를 벗어났어요. 핑크 코스로 돌아가세요.')
            : nav.completed
            ? context.tr('코스를 완주했어요.')
            : context.tr('코스 시작점에서 순서대로 달려주세요. 주황 화살표가 다음 방향이에요.'),
        key: const Key('route-guidance'),
      ),
      Text(
        context.tr('코스 통과 {0}km · 남은 코스 {1}km', {
          '0': (nav.passedMeters / 1000).toStringAsFixed(2),
          '1': (nav.remainingMeters / 1000).toStringAsFixed(2),
        }),
        key: const Key('course-distances'),
      ),
    ],
  );

  /// 저장 확인 중·저장 실패 안내 (러닝 중 화면 공용).
  List<Widget> _notices({Color sub = RunningColors.sub}) => [
    if (_loadingHistory)
      Text(
        context.tr('저장된 러닝 확인 중'),
        style: TextStyle(color: sub, fontSize: 13),
      ),
    if (_storageError)
      Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: RunlinePalette.darkWarnBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.tr('기록을 저장하지 못했어요. 저장 공간과 브라우저 설정을 확인해주세요.'),
                key: Key('running-storage-error'),
                style: TextStyle(
                  color: RunlinePalette.darkWarnText,
                  fontSize: 13,
                ),
              ),
            ),
            TextButton(
              onPressed: _retryingStorage ? null : _retryStorage,
              style: TextButton.styleFrom(
                foregroundColor: RunlinePalette.darkWarnText,
              ),
              child: Text(context.tr('저장 다시 시도')),
            ),
          ],
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _run,
    builder: (context, _) {
      final nav = _run.navigation;
      final finished = _timer.status == RunningStatus.finished;
      final mapView = Semantics(
        label: context.tr('러닝 지도'),
        child: RunlineMapView(
          facilities: _facilities.items,
          onBoundsChanged: _facilities.updateBounds,
          onFacilityTap: (facility) => showFacilityDetails(context, facility),
          routeCoordinates: _route?.canRun == true
              ? _route!.coordinates
              : const [],
          currentPosition: _run.currentPosition,
          trackSegments: _run.trackSegments,
          completedRouteSegments: nav?.completedSegments ?? const [],
          directionCoordinates: nav?.directionCoordinates ?? const [],
          remainingRouteSegments: nav?.unpassedSegments,
          routeRun: nav != null,
          followLocation: _following,
          recenterToken: _recenter,
          onUserGesture: () {
            if (_following) {
              setState(() => _following = false);
            }
          },
        ),
      );
      final map = Stack(
        fit: StackFit.expand,
        children: [
          mapView,
          // 지도 위쪽 양끝은 거리·시간 표시가 쓰고, 아래쪽은 하단 조작 버튼에 가려질 수 있어
          // 지도 버튼은 오른쪽 위 시간 표시 아래에 세로로 둔다.
          Positioned(
            right: 8,
            top: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FacilityControls(controller: _facilities),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'running-location',
                  key: const Key('recenter-location'),
                  tooltip: _following
                      ? context.tr('현재 위치 추적 중')
                      : context.tr('현재 위치로 돌아가기'),
                  onPressed: _run.currentPosition == null
                      ? null
                      : () => setState(() {
                          _following = true;
                          _recenter++;
                        }),
                  child: Icon(
                    _following ? Icons.gps_fixed : Icons.gps_not_fixed,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
      final gpsMessage = switch (_run.gpsStatus) {
        GpsStatus.connecting => context.tr('GPS 연결 중'),
        GpsStatus.tracking => context.tr('위치 측정 중'),
        GpsStatus.weak => context.tr('GPS 신호가 약합니다. 열린 공간에서 신호를 확인해주세요.'),
        GpsStatus.denied => context.tr('위치 권한이 필요합니다. 허용 후 다시 시작해주세요.'),
        GpsStatus.deniedForever => context.tr(
          '위치 권한이 차단되었습니다. 앱 또는 브라우저 설정에서 허용해주세요.',
        ),
        GpsStatus.serviceDisabled => context.tr('위치 서비스를 켜주세요.'),
        GpsStatus.unavailable => context.tr(
          '위치를 사용할 수 없습니다. 지원 환경과 연결을 확인해주세요.',
        ),
        GpsStatus.paused => context.tr('GPS 측정 일시정지'),
        GpsStatus.finished => context.tr('GPS 측정 종료'),
      };
      if (!finished) {
        // 시스템 뒤로가기는 확인 시트를 먼저 띄운다. "나가기"는 예전 뒤로가기와 같이
        // 이 화면을 닫고(닫힐 때 기록기가 일시정지·저장) 홈으로 돌아간다.
        return PopScope<void>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final leave = await _confirmLeave();
            if (leave && mounted) Navigator.of(this.context).pop();
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            // 루트 러닝은 밝은 지도 위라 상태 표시줄 글자를 어둡게 둔다.
            value: nav != null
                ? SystemUiOverlayStyle.dark
                : SystemUiOverlayStyle.light,
            child: _dashboard(
              nav,
              map,
              Text(gpsMessage, key: const Key('gps-status'), maxLines: 2),
              mapView: mapView,
            ),
          ),
        );
      }
      // 러닝 결과 (기록 상세와 같은 톤). 판정 값(목표 진행률·코스 완주)은
      // 러닝 중 화면과 같은 값을 읽기만 한다.
      final t = context.tokens;
      final goal = _run.goal;
      final distanceKm = _run.measurement.distanceMeters / 1000;
      final reached = _run.goalProgress >= 1;
      final title = nav != null
          ? context.tr('그림 루트 러닝 · {0}', {'0': _route!.name})
          : switch (goal) {
              DistanceGoal(:final distanceKm) => context.tr('거리 목표 러닝 · {0}', {
                '0': _km(distanceKm),
              }),
              DurationGoal(:final duration) => context.tr('시간 목표 러닝 · {0}분', {
                '0': duration.inMinutes,
              }),
              null => context.tr('자유 러닝'),
            };
      final (String, String, bool)? message = nav != null
          ? nav.completed
                ? (context.tr('그림 완성!'), context.tr('코스를 끝까지 달렸어요'), true)
                : (
                    context.tr('코스 {0}%', {'0': (nav.progress * 100).floor()}),
                    context.tr('코스 {0} / {1}km 통과', {
                      '0': (nav.passedMeters / 1000).toStringAsFixed(2),
                      '1': (nav.totalMeters / 1000).toStringAsFixed(2),
                    }),
                    false,
                  )
          : switch (goal) {
              DistanceGoal(:final distanceKm) when reached => (
                context.tr('목표 달성!'),
                context.tr('{0} 목표를 완주했어요', {'0': _km(distanceKm)}),
                true,
              ),
              DurationGoal(:final duration) when reached => (
                context.tr('목표 달성!'),
                context.tr('{0}분 목표를 채웠어요', {'0': duration.inMinutes}),
                true,
              ),
              DistanceGoal(distanceKm: final goalKm) => (
                '${distanceKm.toStringAsFixed(1)} / ${_km(goalKm)}',
                context.tr('다음엔 조금만 더 달려봐요'),
                false,
              ),
              DurationGoal(:final duration) => (
                context.tr('{0} / {1}분', {
                  '0': _timer.elapsed.inMinutes,
                  '1': duration.inMinutes,
                }),
                context.tr('다음엔 조금만 더 달려봐요'),
                false,
              ),
              null => null,
            };
      final hasTrack = _run.trackSegments.any((s) => s.isNotEmpty);
      final body = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: SizedBox(height: 240, child: mapView),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (hasTrack)
                  _ResultLegendChip(
                    color: actualPurple,
                    label: context.tr('달린 길'),
                  ),
                if (nav != null)
                  _ResultLegendChip(
                    color: pendingRouteBlue,
                    label: context.tr('루트|route'),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              title,
              key: const Key('running-mode'),
              style: TextStyle(
                color: t.label,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (message case (final headline, final detail, final good)) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                headline,
                key: const Key('running-result-message'),
                style: TextStyle(
                  color: good ? t.tint : t.label,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(detail, style: TextStyle(color: t.secondary, fontSize: 15)),
            ],
            const SizedBox(height: AppSpacing.md),
            _ResultStats(
              distanceKm: distanceKm,
              elapsed: _timer.formattedElapsed,
              pace: _run.pace,
            ),
            if (nav != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _ResultProgressCard(
                label: context.tr('선택 코스 {0}', {'0': _km(_route!.distanceKm)}),
                value: nav.progress,
                caption: context.tr('코스 통과 {0}%', {
                  '0': (nav.progress * 100).floor(),
                }),
                badge: nav.completed ? context.tr('완주') : context.tr('미완주'),
                done: nav.completed,
                progressKey: const Key('course-progress'),
              ),
            ] else if (goal != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _ResultProgressCard(
                label: _goalLabel(goal),
                labelKey: const Key('running-goal-label'),
                value: _run.goalProgress,
                caption: switch (goal) {
                  DistanceGoal(distanceKm: final goalKm) =>
                    '${distanceKm.toStringAsFixed(2)} / ${_km(goalKm)}',
                  DurationGoal(:final duration) =>
                    '${_timer.formattedElapsed} / ${_clock(duration)}',
                },
                badge: reached ? context.tr('달성') : null,
                done: reached,
                progressKey: const Key('running-goal-progress'),
              ),
            ],
            if (_loadingHistory) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.tr('저장된 러닝 확인 중'),
                textAlign: TextAlign.center,
                style: TextStyle(color: t.secondary, fontSize: 13),
              ),
            ],
            if (_storageError) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.tr('기록을 저장하지 못했습니다. 저장 공간과 브라우저 설정을 확인해주세요.'),
                key: const Key('running-storage-error'),
                textAlign: TextAlign.center,
                style: TextStyle(color: t.warnText, fontSize: 13),
              ),
              TextButton(
                onPressed: _retryingStorage ? null : _retryStorage,
                child: Text(context.tr('저장 다시 시도')),
              ),
            ],
          ],
        ),
      );
      final buttonShape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      );
      const buttonText = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
      final actions = Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (_recorder?.savedRecord?.isFinished == true) ...[
              Expanded(
                child: FilledButton(
                  key: const Key('open-running-record'),
                  style: FilledButton.styleFrom(
                    backgroundColor: t.fill,
                    foregroundColor: t.label,
                    minimumSize: const Size.fromHeight(52),
                    shape: buttonShape,
                    textStyle: buttonText,
                  ),
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => RunningRecordDetailScreen(
                              recordId: _recorder!.id,
                              repository: _recorder!.repository,
                            ),
                          ),
                        ),
                  child: Text(context.tr('기록 상세')),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: t.accent,
                  foregroundColor: t.ink,
                  minimumSize: const Size.fromHeight(52),
                  shape: buttonShape,
                  textStyle: buttonText,
                ),
                onPressed: _saving ? null : _returnHome,
                child: Text(context.tr('확인')),
              ),
            ),
          ],
        ),
      );
      final screen = Scaffold(
        // 다크에서는 grouped와 card가 같은 색이라 카드가 보이도록 검은 배경을 쓴다.
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? t.bg
            : t.grouped,
        appBar: clubAppBar(context, context.tr('러닝 결과')),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: Column(
              children: [
                Expanded(child: body),
                SafeArea(top: false, child: actions),
              ],
            ),
          ),
        ),
      );
      return PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _returnHome();
        },
        child: screen,
      );
    },
  );
}

/// 결과 화면 지도 아래 작은 범례 칩 (기록 상세와 같은 모양).
class _ResultLegendChip extends StatelessWidget {
  const _ResultLegendChip({required this.color, required this.label});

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

/// 거리·시간·평균 페이스 큰 숫자 3칸. 페이스를 셀 수 없으면 칸을 숨긴다.
class _ResultStats extends StatelessWidget {
  const _ResultStats({
    required this.distanceKm,
    required this.elapsed,
    required this.pace,
  });

  final double distanceKm;
  final String elapsed;
  final String pace;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cells = [
      (context.tr('거리'), distanceKm.toStringAsFixed(2), 'km'),
      (context.tr('시간'), elapsed, ''),
      if (pace.contains(RegExp(r'\d'))) (context.tr('평균 페이스'), pace, '/km'),
    ];
    return Container(
      key: const Key('running-result-stats'),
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

/// 목표·코스 진행 카드: 제목, 배지, 진행률 바, 아래 설명.
class _ResultProgressCard extends StatelessWidget {
  const _ResultProgressCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.done,
    required this.progressKey,
    this.badge,
    this.labelKey,
  });

  final String label;
  final double value;
  final String caption;
  final bool done;
  final String? badge;
  final Key progressKey;
  final Key? labelKey;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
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
                child: Text(
                  label,
                  key: labelKey,
                  style: TextStyle(
                    color: t.label,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (badge case final badge?)
                Container(
                  key: const Key('running-result-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: done ? t.accent : t.fill,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    badge,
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
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              key: progressKey,
              value: value.clamp(0.0, 1.0),
              minHeight: 8,
              color: t.tint,
              backgroundColor: t.skeleton,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            caption,
            style: TextStyle(
              color: t.secondary,
              fontSize: 13,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
