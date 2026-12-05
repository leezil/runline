import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import 'drawing_controller.dart';
import '../../app/app_strings.dart';

class DrawingCanvas extends StatelessWidget {
  const DrawingCanvas({super.key, required this.controller});

  /// 캔버스 종이색 (라이트). 시안 --canvas
  static const paperColor = RunlinePalette.lightCanvas;

  /// 그린 선의 바깥(tint)·안쪽(accent) 색. 시안: tint 9px 위에 accent 5px.
  static const outlineColor = RunlinePalette.lightTint;
  static const strokeColor = RunlinePalette.accent;

  final DrawingController controller;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: context.tr('루트 그리기 캔버스'),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: t.canvas,
          borderRadius: BorderRadius.circular(18),
        ),
        // 점무늬 종이가 배경을 덮어 그리므로 테두리는 그 위에 그린다 (시안의 inset 1px 선).
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: t.separator),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewport = constraints.biggest;
            controller.updateViewport(viewport);
            return RawGestureDetector(
              key: const Key('drawing-canvas-input'),
              behavior: HitTestBehavior.opaque,
              gestures: {
                _DrawingGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      _DrawingGestureRecognizer
                    >(_DrawingGestureRecognizer.new, (recognizer) {
                      recognizer.dragStartBehavior = DragStartBehavior.down;
                      recognizer.onDown = (details) => controller.beginStroke(
                        details.localPosition,
                        viewport,
                      );
                      recognizer.onUpdate = (details) =>
                          controller.addPoint(details.localPosition, viewport);
                      recognizer.onEnd = (_) => controller.endStroke();
                      recognizer.onCancel = controller.endStroke;
                    }),
              },
              child: RepaintBoundary(
                child: CustomPaint(
                  foregroundPainter: _DrawingPainter(
                    controller,
                    outline: t.tint,
                    stroke: t.accent,
                    fill: t.accent.withValues(alpha: .12),
                  ),
                  painter: _DotsPainter(paper: t.canvas, dot: t.dots),
                  child: const SizedBox.expand(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 시안의 점무늬 종이 (20px 간격, 반지름 1.3).
class _DotsPainter extends CustomPainter {
  const _DotsPainter({required this.paper, required this.dot});

  final Color paper;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(paper, BlendMode.src);
    final paint = Paint()..color = dot;
    const gap = AppSpacing.md + 4;
    for (var y = 2.0; y < size.height; y += gap) {
      for (var x = 2.0; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) =>
      oldDelegate.paper != paper || oldDelegate.dot != dot;
}

class _DrawingGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    // Claim strokes before the enclosing scroll view can accept vertical drags.
    resolve(GestureDisposition.accepted);
  }
}

class _DrawingPainter extends CustomPainter {
  _DrawingPainter(
    this.controller, {
    required this.outline,
    required this.stroke,
    required this.fill,
  }) : _coordinateSize = controller.canvasSize,
       super(repaint: controller);

  final DrawingController controller;
  final Size _coordinateSize;
  final Color outline;
  final Color stroke;

  /// 추천 모양(닫힌 도형) 안쪽을 연하게 채움.
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (!controller.hasDrawing) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(
      size.width / controller.canvasSize.width,
      size.height / controller.canvasSize.height,
    );
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final outer = line(outline, 9);
    final inner = line(stroke, 5);
    for (final points in controller.strokes) {
      if (points.length == 1) {
        canvas.drawCircle(
          points.first,
          outer.strokeWidth / 2,
          Paint()..color = outline,
        );
        canvas.drawCircle(
          points.first,
          inner.strokeWidth / 2,
          Paint()..color = stroke,
        );
      } else {
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (final point in points.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        if (controller.selectedPreset != null) {
          canvas.drawPath(path, Paint()..color = fill);
        }
        canvas.drawPath(path, outer);
        canvas.drawPath(path, inner);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) =>
      oldDelegate.controller != controller ||
      oldDelegate._coordinateSize != _coordinateSize;
}
