import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import '../route_drawing/route_flow_header.dart';
import '../../shared/widgets/runline_map_view.dart';
import 'recommended_route.dart';
import '../route_generation/route_api.dart';
import '../running/running_screen.dart';
import '../running/running_goal.dart';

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
  });

  final RouteGenerationInput input;

  /// Null is the explicit developer preview; an empty API result stays empty.
  final List<RecommendedRoute>? routes;
  final RouteResult? result;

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

  // 시작 조건과 이동은 기존 그대로
  VoidCallback? get _onStart =>
      _preview ||
          _selection == null ||
          !_selectedRoute.canRun ||
          widget.result?.source == 'synthetic'
      ? null
      : () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => RunningScreen(
              selectedRoute: _selectedRoute,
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
            const RouteFlowHeader(
              backLabel: '다시 그리기',
              title: '루트 그리기',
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
                                        ? '지도 예시: ${_selectedRoute.name} · ${_km(_selectedRoute)}'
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
                                '이 루트로 달려볼까요?',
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
                                      ? '연결 테스트 결과 · synthetic 가상 도로이며 실제 러닝 코스가 아닙니다.'
                                      : '추천 가능한 경로가 없습니다. 거리·그림·기준 위치를 변경하여 다시 시도해주세요.',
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
                child: FilledButton(
                  key: const Key('route-running-start'),
                  onPressed: _onStart,
                  child: const Text('이 루트로 러닝 시작'),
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
    if (_preview) return '예시 경로 $count개를 보여드려요';
    final radius = widget.searchRadiusLabel;
    final target = widget.targetDistanceKm;
    if (radius == null || target == null) return '그린 모양과 비슷한 길 $count개를 찾았어요';
    final km = target == target.roundToDouble()
        ? target.toStringAsFixed(0)
        : target.toStringAsFixed(1);
    return '출발지 반경 $radius 안에서 $km km에 가까운 길 $count개를 찾았어요';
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
        ? '예시 경로'
        : route.approachMeters == null
        ? null
        : '출발점까지 ${route.approachMeters!.round()} m';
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
                        ? const Center(
                            child: RunlineIcon(
                              RunlineIcons.check,
                              size: 13,
                              strokeWidth: 3,
                              color: Colors.white,
                              semanticLabel: '선택됨',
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
                        '약 ${route.estimatedDuration.inMinutes}분',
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
