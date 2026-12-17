import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/app_strings.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import '../../shared/widgets/runline_map_view.dart';
import '../club/club_ui.dart';
import '../route_recommendation/recommended_route.dart';
import '../running/running_goal.dart';
import '../running/running_screen.dart';
import 'route_title_dialog.dart';
import 'saved_routes.dart';

/// 저장한 루트 상세. 제목을 고치거나 이 코스로 다시 달릴 수 있다.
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
          SnackBar(content: Text(context.tr('제목을 수정하지 못했어요. 다시 시도해 주세요.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: clubAppBar(
        context,
        route.name,
        actions: [
          IconButton(
            tooltip: context.tr('루트 제목 수정'),
            onPressed: _saving ? null : _editTitle,
            icon: RunlineIcon(RunlineIcons.pencil, size: 20, color: t.tint),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                SizedBox(
                  height: 280,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Semantics(
                      label: context.tr('코스 지도'),
                      child: RunlineMapView(
                        routeCoordinates: route.coordinates,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: t.grouped,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('코스 거리'),
                        style: TextStyle(color: t.secondary, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${route.distanceKm.toStringAsFixed(2)} km',
                        style: TextStyle(
                          color: t.label,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(color: t.tertiary, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: FilledButton(
                key: const Key('saved-route-run'),
                style: FilledButton.styleFrom(
                  backgroundColor: t.accent,
                  foregroundColor: t.ink,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => RunningScreen(
                      selectedRoute: route,
                      goal: RunningGoal.distance(route.distanceKm),
                    ),
                  ),
                ),
                child: Text(context.tr('이 코스로 달리기')),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
