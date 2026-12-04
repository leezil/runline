import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;

/// 저장된 경로(위경도 목록)를 지도 칸 안에 맞춰 그린 미리보기.
///
/// 실제 지도 타일이 아니라 경로 모양만 보여준다 (시안의 RouteMap 썸네일).
/// 좌표는 읽기만 하고, 화면 비율에 맞추는 변환만 한다.
class RouteThumbnail extends StatelessWidget {
  const RouteThumbnail({
    super.key,
    required this.coordinates,
    required this.background,
    required this.line,
    required this.outline,
    this.strokeWidth = 4,
    this.padding = 0.16,
  });

  final List<LatLng> coordinates;
  final Color background;
  final Color line;
  final Color outline;

  /// 핑크 선 굵기. 바깥 테두리는 이보다 3 굵게 그린다.
  final double strokeWidth;

  /// 각 변에서 비워 둘 비율.
  final double padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RoutePainter(
      coordinates,
      background: background,
      line: line,
      outline: outline,
      strokeWidth: strokeWidth,
      padding: padding,
    ),
    child: const SizedBox.expand(),
  );
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(
    this.coordinates, {
    required this.background,
    required this.line,
    required this.outline,
    required this.strokeWidth,
    required this.padding,
  });

  final List<LatLng> coordinates;
  final Color background;
  final Color line;
  final Color outline;
  final double strokeWidth;
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    if (coordinates.length < 2) return;

    // 위도에 따라 경도 간격이 줄어드는 만큼 보정해 모양이 찌그러지지 않게 한다.
    final midLatitude =
        coordinates.map((p) => p.latitude).reduce((a, b) => a + b) /
        coordinates.length;
    final xScale = math.cos(midLatitude * math.pi / 180);
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final p in coordinates) {
      final x = p.longitude * xScale;
      final y = p.latitude;
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      minY = math.min(minY, y);
      maxY = math.max(maxY, y);
    }
    final spanX = math.max(maxX - minX, 1e-9);
    final spanY = math.max(maxY - minY, 1e-9);
    final inner = Size(
      size.width * (1 - padding * 2),
      size.height * (1 - padding * 2),
    );
    final scale = math.min(inner.width / spanX, inner.height / spanY);
    final offset = Offset(
      (size.width - spanX * scale) / 2,
      (size.height - spanY * scale) / 2,
    );
    final path = Path();
    for (final (index, p) in coordinates.indexed) {
      final point = Offset(
        offset.dx + (p.longitude * xScale - minX) * scale,
        // 화면 y는 아래로 커지므로 위도를 뒤집는다.
        offset.dy + (maxY - p.latitude) * scale,
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        path,
        stroke
          ..color = outline
          ..strokeWidth = strokeWidth + 3,
      )
      ..drawPath(
        path,
        stroke
          ..color = line
          ..strokeWidth = strokeWidth,
      );
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      !identical(oldDelegate.coordinates, coordinates) ||
      oldDelegate.background != background ||
      oldDelegate.line != line ||
      oldDelegate.outline != outline ||
      oldDelegate.strokeWidth != strokeWidth;
}
