import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/app_wheel_picker.dart';
import '../../shared/widgets/runline_icon.dart';
import 'drawing_canvas.dart';
import 'drawing_controller.dart';
import 'drawing_presets.dart';
import 'route_generation_screen.dart';
import '../../app/app_strings.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

/// 루트 그리기 1단계. 기준 시안: docs/design/RUNLINE_screens/06_draw_step1.png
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

  /// 기존 허용 범위 4~8 km, 0.5 km 단위 (시안의 1~42 km 대신).
  static final _distances = [for (var i = 0; i <= 8; i++) 4 + i * .5];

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
          SizedBox(
            height: (MediaQuery.sizeOf(context).height - 450).clamp(
              240.0,
              280.0, // 시안 캔버스 높이 280
            ),
            child: Stack(
              children: [
                Positioned.fill(child: DrawingCanvas(controller: _drawing)),
                if (!_drawing.hasDrawing)
                  const Positioned.fill(
                    child: IgnorePointer(child: _CanvasPlaceholder()),
                  ),
                // TODO: 기능 연결 필요 (시안 06_draw_step1) - 여러 획 지원 시 되돌리기 버튼 추가
                Positioned(
                  top: AppSpacing.xs,
                  right: AppSpacing.xs,
                  child: _CanvasToolButton(
                    tooltip: context.tr('모두 지우기'),
                    icon: RunlineIcons.trash,
                    onPressed: _drawing.hasDrawing ? _drawing.clear : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('또는 추천 모양 고르기'),
            style: TextStyle(
              color: context.tokens.label,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          // 추천 모양이 많아 가로로 넘겨 보는 한 줄로 둔다.
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              // 버튼이 몇 개 안 되므로 화면 밖 버튼도 미리 만들어 둔다.
              scrollCacheExtent: const ScrollCacheExtent.pixels(2000),
              itemCount: DrawingPreset.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final preset = DrawingPreset.values[index];
                return SizedBox(
                  width: 108,
                  child: _ShapeAction(
                    preset: preset,
                    selected: _drawing.selectedPreset == preset,
                    onPressed: () => _drawing.selectPreset(preset),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      distanceControl: AppWheelPicker<double>(
        key: const Key('target-distance-wheel'),
        semanticLabel: context.tr('달릴 거리'),
        items: _distances,
        value: _distanceKm,
        labelOf: (km) =>
            '${km == km.roundToDouble() ? km.toStringAsFixed(0) : km.toStringAsFixed(1)} km',
        onChanged: (value) => setState(() => _distanceKm = value),
      ),
    ),
  );
}

class _CanvasPlaceholder extends StatelessWidget {
  const _CanvasPlaceholder();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RunlineIcon(RunlineIcons.pencil, size: 28, color: t.tertiary),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.tr('여기에 손가락으로 그려주세요'),
          style: TextStyle(color: t.secondary, fontSize: 15),
        ),
        const SizedBox(height: 2),
        Text(
          context.tr('한 번에 이어서 그리면 더 정확해요'),
          style: TextStyle(color: t.secondary, fontSize: 13),
        ),
      ],
    );
  }
}

class _CanvasToolButton extends StatelessWidget {
  const _CanvasToolButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final String icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Opacity(
      opacity: onPressed == null ? .4 : 1,
      child: Material(
        color: t.card,
        shape: const CircleBorder(),
        elevation: 1,
        shadowColor: Colors.black26,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(fixedSize: const Size.square(44)),
          icon: RunlineIcon(icon, size: 18, color: t.label),
        ),
      ),
    );
  }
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
    final t = context.tokens;
    final (icon, label) = switch (preset) {
      DrawingPreset.star => (RunlineIcons.star, context.tr('별')),
      DrawingPreset.heart => (RunlineIcons.heart, context.tr('하트')),
      DrawingPreset.crescent => (RunlineIcons.moon, context.tr('달')),
      DrawingPreset.circle => (RunlineIcons.circle, context.tr('원')),
      DrawingPreset.hexagon => (RunlineIcons.hexagon, context.tr('육각형')),
      DrawingPreset.diamond => (RunlineIcons.diamond, context.tr('다이아')),
      DrawingPreset.lightning => (RunlineIcons.lightning, context.tr('번개')),
      DrawingPreset.fish => (RunlineIcons.fish, context.tr('물고기')),
      DrawingPreset.house => (RunlineIcons.house, context.tr('집')),
    };
    return Semantics(
      selected: selected,
      child: SizedBox(
        height: 64,
        child: TextButton(
          key: ValueKey('preset-${preset.name}'),
          onPressed: onPressed,
          style: TextButton.styleFrom(
            backgroundColor: selected ? t.strong : t.grouped,
            foregroundColor: selected ? t.onStrong : t.label,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RunlineIcon(icon, size: 22, color: selected ? t.accent : t.tint),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
