import 'package:flutter/material.dart';

import '../../app/app_colors.dart';
import '../../app/app_spacing.dart';
import 'drawing_canvas.dart';
import 'drawing_controller.dart';
import 'drawing_presets.dart';
import 'route_generation_screen.dart';

class RouteDrawingScreen extends StatefulWidget {
  const RouteDrawingScreen({super.key, this.onDrawingReady});

  static const routeName = 'Home_drawRoute';

  /// Optional observer of the drawing submitted for route generation.
  final ValueChanged<DrawingData>? onDrawingReady;

  @override
  State<RouteDrawingScreen> createState() => _RouteDrawingScreenState();
}

class _RouteDrawingScreenState extends State<RouteDrawingScreen> {
  final DrawingController _drawing = DrawingController();
  static final _emptyDrawing = DrawingData(
    canvasSize: Size.zero,
    strokes: const [],
  );
  double _distanceKm = 6;

  @override
  void dispose() {
    _drawing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _drawing,
    builder: (context, _) => RouteGenerationScreen(
      drawing: _drawing.snapshot() ?? _emptyDrawing,
      targetDistanceKm: _distanceKm,
      onDrawingReady: widget.onDrawingReady,
      drawingControls: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _drawing.hasDrawing ? _drawing.clear : null,
              child: const Text('초기화'),
            ),
          ),
          SizedBox(
            height: (MediaQuery.sizeOf(context).height - 450).clamp(
              240.0,
              340.0,
            ),
            child: DrawingCanvas(controller: _drawing),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final preset in DrawingPreset.values)
                _ShapeAction(
                  preset: preset,
                  selected: _drawing.selectedPreset == preset,
                  onPressed: () => _drawing.selectPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('달릴 거리', style: Theme.of(context).textTheme.titleMedium),
              Text(
                '${_distanceKm.toStringAsFixed(1)} km',
                key: const Key('distance-range-label'),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          Slider(
            key: const Key('target-distance-slider'),
            value: _distanceKm,
            min: 4,
            max: 8,
            divisions: 8,
            label: '${_distanceKm.toStringAsFixed(1)} km',
            semanticFormatterCallback: (value) =>
                '${value.toStringAsFixed(1)} 킬로미터',
            onChanged: (value) => setState(() => _distanceKm = value),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text('4 km'), Text('8 km')],
          ),
        ],
      ),
    ),
  );
}

class _ShapeAction extends StatelessWidget {
  const _ShapeAction({
    required this.preset,
    required this.selected,
    required this.onPressed,
  });

  final DrawingPreset preset;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = switch (preset) {
      DrawingPreset.star => Icons.star_outline_rounded,
      DrawingPreset.heart => Icons.favorite_border,
      DrawingPreset.crescent => Icons.dark_mode_outlined,
    };
    return Semantics(
      selected: selected,
      child: OutlinedButton.icon(
        key: ValueKey('preset-${preset.name}'),
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(preset.label),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          minimumSize: const Size(0, 36),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: selected ? DrawingCanvas.paperColor : null,
          foregroundColor: selected
              ? AppColors.primary
              : Theme.of(context).colorScheme.onSurface,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
      ),
    );
  }
}
