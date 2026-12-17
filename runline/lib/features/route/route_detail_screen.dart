import 'package:flutter/material.dart';

import '../../shared/widgets/runline_map_view.dart';
import '../route_recommendation/recommended_route.dart';
import '../running/running_goal.dart';
import '../running/running_screen.dart';
import 'route_title_dialog.dart';
import 'saved_routes.dart';

class RouteDetailScreen extends StatefulWidget {
  const RouteDetailScreen({
    super.key,
    required this.route,
    required this.repository,
  });

  final RecommendedRoute route;
  final SavedRoutes repository;

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  late RecommendedRoute route = widget.route;
  bool _saving = false;

  Future<void> _editTitle() async {
    final title = await showRouteTitleDialog(
      context,
      initialTitle: route.name,
      editing: true,
    );
    if (!mounted || title == null || title == route.name) return;
    setState(() => _saving = true);
    try {
      final updated = await widget.repository.rename(route, title);
      if (mounted) setState(() => route = updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('제목을 수정하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(route.name),
      actions: [
        IconButton(
          tooltip: '루트 제목 수정',
          onPressed: _saving ? null : _editTitle,
          icon: const Icon(Icons.edit_outlined),
        ),
      ],
    ),
    body: SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 280,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: RunlineMapView(routeCoordinates: route.coordinates),
            ),
          ),
          const SizedBox(height: 8),
          Text('코스 거리 ${route.distanceKm.toStringAsFixed(2)} km'),
          const Text('© OpenStreetMap contributors'),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: FilledButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => RunningScreen(
                selectedRoute: route,
                goal: RunningGoal.distance(route.distanceKm),
              ),
            ),
          ),
          child: const Text('이 코스로 달리기'),
        ),
      ),
    ),
  );
}
