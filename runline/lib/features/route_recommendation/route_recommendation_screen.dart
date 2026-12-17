import 'package:flutter/material.dart';

import '../../app/app_colors.dart';
import '../../shared/widgets/runline_map_view.dart';
import 'recommended_route.dart';
import '../route_generation/route_api.dart';
import '../route/saved_routes.dart';
import '../route/route_title_dialog.dart';
import '../running/running_screen.dart';
import '../running/running_goal.dart';

/// Uses the existing response snapshot; starting never issues a new API call.
class RouteRecommendationScreen extends StatefulWidget {
  const RouteRecommendationScreen({
    super.key,
    required this.input,
    this.routes,
    this.result,
    this.savedRoutes,
  });

  final RouteGenerationInput input;

  /// Null is the explicit developer preview; an empty API result stays empty.
  final List<RecommendedRoute>? routes;
  final RouteResult? result;
  final SavedRoutes? savedRoutes;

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
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('추천 러닝 경로')),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_routes.isEmpty)
                Text(
                  widget.result?.source == 'synthetic'
                      ? '연결 테스트 결과 · synthetic 가상 도로이며 실제 러닝 코스가 아닙니다.'
                      : '추천 가능한 경로가 없습니다. 거리·그림·기준 위치를 변경하여 다시 시도해주세요.',
                  key: const Key('empty-routes'),
                ),
              if (_selection != null) ...[
                SizedBox(
                  height: 240,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ColoredBox(
                      color: AppColors.border,
                      child: RunlineMapView(
                        routeCoordinates: _selectedRoute.coordinates,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _preview
                      ? '지도 예시: ${_selectedRoute.name} · Mock'
                      : '선택 경로: ${_selectedRoute.name} · OSM',
                  key: const Key('selected-route-label'),
                ),
                if (!_preview) const Text('© OpenStreetMap contributors'),
              ],
              for (final route in _routes) ...[
                const SizedBox(height: 12),
                Semantics(
                  selected: identical(route, _selectedRoute),
                  button: true,
                  child: Material(
                    key: ValueKey(route.id),
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: identical(route, _selectedRoute)
                            ? AppColors.primary
                            : AppColors.border,
                        width: identical(route, _selectedRoute) ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => setState(() => _selection = route),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${route.name} · ${_preview ? 'Mock' : 'OSM'}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _preview
                                  ? '예시 ${route.distanceKm.toStringAsFixed(1)} km · 약 ${route.estimatedDuration.inMinutes}분'
                                  : '실제 코스 거리 ${(route.distanceKm * 1000).toStringAsFixed(1)} m',
                            ),
                            if (!_preview && route.approachMeters != null)
                              Text(
                                '기준 위치 → 코스 시작점 접근 거리 ${route.approachMeters!.toStringAsFixed(1)} m',
                              ),
                            if (identical(route, _selectedRoute))
                              const Text(
                                '선택됨',
                                style: TextStyle(color: AppColors.primary),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Row(
          children: [
            if (_canUseRoute) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : _saveRoute,
                  child: Text(_saving ? '저장 중' : '루트 저장'),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton(
                key: const Key('route-running-start'),
                onPressed: !_canUseRoute
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => RunningScreen(
                            selectedRoute: _selectedRoute,
                            goal: RunningGoal.distance(
                              _selectedRoute.distanceKm,
                            ),
                          ),
                        ),
                      ),
                child: const Text('이 코스로 달리기'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
