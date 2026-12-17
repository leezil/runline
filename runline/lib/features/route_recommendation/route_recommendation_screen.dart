import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import '../route_drawing/route_flow_header.dart';
import '../../shared/widgets/runline_map_view.dart';
import 'recommended_route.dart';
import '../route_generation/route_api.dart';
import '../route/saved_routes.dart';
import '../route/route_title_dialog.dart';
import '../running/running_screen.dart';
import '../running/running_goal.dart';
import '../running/running_location.dart';
import '../running/running_tabs.dart';
import '../../app/app_strings.dart';

/// 루트 그리기 2단계. 기준 시안: docs/design/RUNLINE_screens/09_draw_step2.png
///
/// Uses the existing response snapshot; starting never issues a new API call.
class RouteRecommendationScreen extends StatefulWidget {
  const RouteRecommendationScreen({
    super.key,
    required this.input,
    this.routes,
    this.result,
    this.searchRadiusLabel,
    this.targetDistanceKm,
    this.savedRoutes,
  });

  final RouteGenerationInput input;

  /// Null is the explicit developer preview; an empty API result stays empty.
  final List<RecommendedRoute>? routes;
  final RouteResult? result;
  final SavedRoutes? savedRoutes;

  /// 1단계에서 고른 검색 범위("1 km")와 목표 거리. 부제 표시용이며 요청에는 쓰지 않는다.
  final String? searchRadiusLabel;
  final double? targetDistanceKm;

  @override
  State<RouteRecommendationScreen> createState() =>
      _RouteRecommendationScreenState();
}

class _RouteRecommendationScreenState extends State<RouteRecommendationScreen> {
  bool get _preview => widget.routes == null;
  late final List<RecommendedRoute> _routes = List.unmodifiable(
    _preview
        ? mockRecommendedRoutes
        : widget.routes!.where((route) => route.source == RouteDataSource.api),
  );
  late RecommendedRoute? _selection = _routes.firstOrNull;
  RecommendedRoute get _selectedRoute => _selection!;
  bool _saving = false;

  bool get _canUseRoute =>
      !_preview &&
      _selection?.canRun == true &&
      widget.result?.source != 'synthetic';

  Future<void> _saveRoute() async {
    final route = _selectedRoute;
    final title = await showRouteTitleDialog(
      context,
      initialTitle: route.name,
      editing: false,
    );
    if (!mounted || title == null) return;
    setState(() => _saving = true);
    String message;
    try {
      final added = await (widget.savedRoutes ?? SavedRoutes.instance).save(
        route,
        title: title,
      );
      message = added ? '저장한 루트에 추가했어요.' : '이미 저장한 루트예요.';
    } catch (_) {
      message = '루트를 저장하지 못했어요. 다시 시도해 주세요.';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr(message))));
  }

  // 시작 조건과 이동은 기존 그대로
  VoidCallback? get _onStart => !_canUseRoute
      ? null
      : () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            // 바로 달리지 않고 시작 전 화면에서 코스를 확인한 뒤 '시작'을 누른다.
            builder: (_) => RouteStartScreen(
              route: _selectedRoute,
              goal: RunningGoal.distance(_selectedRoute.distanceKm),
            ),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RouteFlowHeader(
              backLabel: context.tr('다시 그리기'),
              title: context.tr('루트 그리기'),
              step: '2 / 2',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppLayout.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_selection != null) ...[
                          SizedBox(
                            height: 300,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ColoredBox(
                                    color: t.mapBg,
                                    child: RunlineMapView(
                                      routeCoordinates:
                                          _selectedRoute.coordinates,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: AppSpacing.sm,
                                  top: AppSpacing.sm,
                                  child: _MapChip(
                                    text: _preview
                                        ? context.tr('지도 예시: {0} · {1}', {
                                            '0': _selectedRoute.name,
                                            '1': _km(_selectedRoute),
                                          })
                                        : '${_selectedRoute.name} · ${_km(_selectedRoute)}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!_preview)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.xxs,
                                AppSpacing.md,
                                0,
                              ),
                              child: Text(
                                '© OpenStreetMap contributors',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: t.secondary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.tr('이 루트로 달려볼까요?'),
                                style: TextStyle(
                                  color: t.label,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              if (_routes.isEmpty)
                                Text(
                                  widget.result?.source == 'synthetic'
                                      ? context.tr(
                                          '연결 테스트 결과 · synthetic 가상 도로이며 실제 러닝 코스가 아닙니다.',
                                        )
                                      : context.tr(
                                          '추천 가능한 경로가 없습니다. 거리·그림·기준 위치를 변경하여 다시 시도해주세요.',
                                        ),
                                  key: const Key('empty-routes'),
                                  style: TextStyle(
                                    color: t.secondary,
                                    fontSize: 15,
                                  ),
                                )
                              else
                                Text(
                                  _subtitle,
                                  style: TextStyle(
                                    color: t.secondary,
                                    fontSize: 15,
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.sm),
                              for (final route in _routes) ...[
                                _RouteOption(
                                  cardKey: ValueKey(route.id),
                                  route: route,
                                  preview: _preview,
                                  selected: identical(route, _selection),
                                  onTap: () =>
                                      setState(() => _selection = route),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            RouteBottomBar(
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: Row(
                  key: const Key('route-actions'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_canUseRoute) ...[
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('route-save'),
                          onPressed: _saving ? null : _saveRoute,
                          child: Text(
                            _saving ? context.tr('저장 중…') : context.tr('루트 저장'),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        key: const Key('route-running-start'),
                        onPressed: _onStart,
                        child: Text(context.tr('이 루트로 러닝 시작')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _subtitle {
    final count = _routes.length;
    if (_preview) return context.tr('예시 경로 {0}개를 보여드려요', {'0': count});
    final radius = widget.searchRadiusLabel;
    final target = widget.targetDistanceKm;
    if (radius == null || target == null) {
      return context.tr('그린 모양과 비슷한 길 {0}개를 찾았어요', {'0': count});
    }
    final km = target == target.roundToDouble()
        ? target.toStringAsFixed(0)
        : target.toStringAsFixed(1);
    return context.tr('출발지 반경 {0} 안에서 {1} km에 가까운 길 {2}개를 찾았어요', {
      '0': radius,
      '1': km,
      '2': count,
    });
  }

  static String _km(RecommendedRoute route) =>
      '${route.distanceKm.toStringAsFixed(1)}km';
}

class _MapChip extends StatelessWidget {
  const _MapChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        key: const Key('selected-route-label'),
        style: TextStyle(
          color: t.label,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 추천 루트 선택 카드 (라디오).
class _RouteOption extends StatelessWidget {
  const _RouteOption({
    required this.cardKey,
    required this.route,
    required this.preview,
    required this.selected,
    required this.onTap,
  });

  final Key cardKey;
  final RecommendedRoute route;
  final bool preview;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // TODO: 기능 연결 필요 (시안 09_draw_step2) - 루트별 설명("큰길 위주" 등). 서버가 이름만 제공
    final detail = preview
        ? context.tr('예시 경로')
        : route.approachMeters == null
        ? null
        : context.tr('출발점까지 {0} m', {'0': route.approachMeters!.round()});
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        key: cardKey,
        color: selected ? t.soft : t.grouped,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          side: BorderSide(
            color: selected ? t.tint : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? t.tint : null,
                      border: selected
                          ? null
                          : Border.all(color: t.tertiary, width: 1.5),
                    ),
                    child: selected
                        ? Center(
                            child: RunlineIcon(
                              RunlineIcons.check,
                              size: 13,
                              strokeWidth: 3,
                              color: t.onStrong,
                              semanticLabel: context.tr('선택됨'),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          route.name,
                          style: TextStyle(
                            color: t.label,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (detail != null)
                          Text(
                            detail,
                            style: TextStyle(color: t.secondary, fontSize: 13),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${route.distanceKm.toStringAsFixed(1)}km',
                        style: TextStyle(
                          color: t.label,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        context.tr('약 {0}분', {
                          '0': route.estimatedDuration.inMinutes,
                        }),
                        style: TextStyle(color: t.secondary, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 루트 러닝 시작 전 화면: 지도 전체에 코스를 깔고, 아래 시트에서 '시작'을 누른다.
///
/// '시작'은 예전 추천 화면의 시작 버튼과 같은 RunningScreen을 띄운다. 이 화면을
/// 대신하므로 러닝 중 "나가기"는 예전처럼 추천 화면으로 돌아간다.
// TODO(route-run): 시안의 출발점 표시와 출발점 위 말풍선은 지도 위젯이 출발점 마커와
// 화면 좌표 변환을 제공하지 않아 넣지 않았다. "한 바퀴 코스예요 / 어디서 시작해도 돼요"는
// 코스 통과 판정이 시작점에서 출발해야 진행되므로(route_navigation) 보여주지 않는다.
class RouteStartScreen extends StatefulWidget {
  const RouteStartScreen({
    super.key,
    required this.route,
    required this.goal,
    this.locate,
  });

  final RecommendedRoute route;
  final RunningGoal goal;

  /// 내 위치 버튼이 쓰는 한 번짜리 위치 확인. 없으면 기기 GPS를 한 번 읽는다.
  final Future<LatLng?> Function()? locate;

  @override
  State<RouteStartScreen> createState() => _RouteStartScreenState();
}

class _RouteStartScreenState extends State<RouteStartScreen> {
  LatLng? _position;
  bool _locating = false;
  bool _following = false;
  int _recenter = 0;

  /// 권한·위치 서비스 확인은 러닝과 같은 방식을 쓰고, 위치는 한 번만 읽는다.
  static Future<LatLng?> _deviceLocation() async {
    if (await GeolocatorRunningLocation().prepare() != null) return null;
    final position = await Geolocator.getCurrentPosition();
    return LatLng(position.latitude, position.longitude);
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    LatLng? position;
    try {
      position = await (widget.locate ?? _deviceLocation)();
    } catch (_) {
      position = null;
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (position != null) {
        _position = position;
        _following = true;
        _recenter++;
      }
    });
    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('현재 위치를 확인하지 못했어요. 위치 권한과 GPS를 확인해주세요.')),
        ),
      );
    }
  }

  void _start() => Navigator.of(context).pushReplacement<void, void>(
    MaterialPageRoute(
      builder: (_) =>
          RunningScreen(selectedRoute: widget.route, goal: widget.goal),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final media = MediaQuery.of(context);
    final km = widget.route.distanceKm;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: t.card,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: t.mapBg,
                    child: Semantics(
                      label: context.tr('코스 지도'),
                      child: RunlineMapView(
                        routeCoordinates: widget.route.coordinates,
                        routeRun: true,
                        currentPosition: _position,
                        followLocation: _following,
                        recenterToken: _recenter,
                        onUserGesture: () {
                          if (_following) setState(() => _following = false);
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: AppSpacing.md,
                    top: media.padding.top + AppSpacing.xs,
                    child: RouteMapButton(
                      tooltip: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                      icon: RunlineIcons.chevronLeft,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Positioned(
                    right: AppSpacing.md,
                    bottom: RouteBottomSheet.overlap + AppSpacing.md,
                    child: RouteMapButton(
                      key: const Key('route-start-locate'),
                      tooltip: context.tr('내 위치'),
                      icon: RunlineIcons.location,
                      selected: _following,
                      onPressed: _locating ? null : _locate,
                    ),
                  ),
                ],
              ),
            ),
            RouteBottomSheet(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md + media.padding.bottom,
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
                        Text(
                          context.tr('코스 준비 완료'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: t.secondary, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.route.name} · ${km == km.roundToDouble() ? km.toStringAsFixed(0) : km.toStringAsFixed(1)}km',
                          key: const Key('route-start-summary'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.label,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton(
                          key: const Key('route-start-run'),
                          onPressed: _start,
                          style: FilledButton.styleFrom(
                            backgroundColor: t.accent,
                            foregroundColor: t.ink,
                            minimumSize: const Size.fromHeight(56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: Text(context.tr('시작')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
