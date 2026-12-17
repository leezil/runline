import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;

import '../../app/app_spacing.dart';
import '../route_recommendation/recommended_route.dart';
import 'route_detail_screen.dart';
import 'saved_routes.dart';

enum _RouteSort { newest, distance, name }

class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key, this.savedRoutes});

  final SavedRoutes? savedRoutes;

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  late final _repository = widget.savedRoutes ?? SavedRoutes.instance;
  late Future<List<RecommendedRoute>> _routes;
  _RouteSort _sort = _RouteSort.newest;

  @override
  void initState() {
    super.initState();
    _routes = _repository.list();
    _repository.changes.addListener(_reload);
  }

  void _reload() {
    final routes = _repository.list();
    setState(() {
      _routes = routes;
    });
  }

  @override
  void dispose() {
    _repository.changes.removeListener(_reload);
    super.dispose();
  }

  List<RecommendedRoute> _sorted(List<RecommendedRoute> routes) =>
      switch (_sort) {
        _RouteSort.newest => routes,
        _RouteSort.distance => [
          ...routes,
        ]..sort((a, b) => a.distanceKm.compareTo(b.distanceKm)),
        _RouteSort.name => [
          ...routes,
        ]..sort((a, b) => a.name.compareTo(b.name)),
      };

  @override
  Widget build(BuildContext context) => FutureBuilder<List<RecommendedRoute>>(
    future: _routes,
    builder: (context, snapshot) {
      final theme = Theme.of(context).textTheme;
      final routes = _sorted(snapshot.data ?? const []);
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const SizedBox(height: AppSpacing.md),
          Text('내 루트', style: theme.headlineMedium),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: Text('저장한 루트', style: theme.titleMedium)),
              if (routes.length > 1)
                DropdownButton<_RouteSort>(
                  value: _sort,
                  items: const [
                    DropdownMenuItem(
                      value: _RouteSort.newest,
                      child: Text('최근 저장순'),
                    ),
                    DropdownMenuItem(
                      value: _RouteSort.distance,
                      child: Text('거리순'),
                    ),
                    DropdownMenuItem(
                      value: _RouteSort.name,
                      child: Text('이름순'),
                    ),
                  ],
                  onChanged: (sort) {
                    if (sort != null) setState(() => _sort = sort);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (snapshot.hasError)
            OutlinedButton(
              onPressed: _reload,
              child: const Text('저장한 루트 다시 불러오기'),
            )
          else if (!snapshot.hasData)
            const Center(child: CircularProgressIndicator())
          else if (routes.isEmpty)
            const Text('경로 생성 결과에서 루트를 저장하면 여기에 표시돼요.')
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                mainAxisExtent:
                    112 + MediaQuery.textScalerOf(context).scale(60),
              ),
              itemCount: routes.length,
              itemBuilder: (context, index) {
                final route = routes[index];
                return _SavedRouteCard(
                  key: ValueKey(route.id),
                  route: route,
                  repository: _repository,
                );
              },
            ),
        ],
      );
    },
  );
}

class _SavedRouteCard extends StatelessWidget {
  const _SavedRouteCard({
    super.key,
    required this.route,
    required this.repository,
  });

  final RecommendedRoute route;
  final SavedRoutes repository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      color: colors.surface,
      child: InkWell(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                RouteDetailScreen(route: route, repository: repository),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: CustomPaint(
                    painter: _RoutePreviewPainter(
                      route.coordinates,
                      colors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                route.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
              Text(
                '${route.distanceKm.toStringAsFixed(2)} km',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutePreviewPainter extends CustomPainter {
  const _RoutePreviewPainter(this.coordinates, this.color);

  final List<LatLng> coordinates;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 12.0;
    if (coordinates.isEmpty || size.shortestSide <= padding * 2) return;
    final reference = coordinates.first;
    final longitudeScale = math.cos(reference.latitude * math.pi / 180);
    final points = [
      for (final point in coordinates)
        Offset(
          (point.longitude - reference.longitude) * longitudeScale,
          reference.latitude - point.latitude,
        ),
    ];
    var bounds = Rect.fromPoints(Offset.zero, Offset.zero);
    for (final point in points) {
      bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
    }
    final scale = math.min(
      (size.width - padding * 2) / bounds.width,
      (size.height - padding * 2) / bounds.height,
    );
    final center = size.center(Offset.zero);
    final positions = [
      for (final point in points)
        scale.isFinite ? center + (point - bounds.center) * scale : center,
    ];
    canvas.drawPath(
      Path()..addPolygon(positions, false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(positions.first, 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RoutePreviewPainter oldDelegate) =>
      oldDelegate.coordinates != coordinates || oldDelegate.color != color;
}
