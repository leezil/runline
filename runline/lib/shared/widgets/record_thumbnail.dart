import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;

import '../../app/app_strings.dart';
import '../../app/runline_tokens.dart';
import '../../features/running/history/running_record.dart';
import 'runline_icon.dart';
import 'running_map_data.dart';

/// 러닝 기록 썸네일: 지도 느낌의 배경 위에 코스·달린 길을 그린다.
///
/// 썸네일마다 지도 위젯을 띄우면 무거워서, 시안(RunlinePrototype `MapBase`)의
/// 도로·공원·강 패턴을 테마 색(mapBg·mapRoad·mapPark·mapRiver)으로 직접 그린다.
/// 실제 위치의 지도는 아니다. 카카오는 앱에서 쓸 수 있는 정적 지도 이미지 URL을
/// 제공하지 않는다(웹 JS SDK의 StaticMap만 있음).
///
/// - 루트 러닝: 코스 모양(연한 핑크) 위에 달린 길(진한 핑크).
/// - 자유·목표 러닝: GPS 기록이 있으면 달린 길.
/// - 그릴 경로가 없으면 러닝 아이콘과 "이동 기록 없음".
class RecordThumbnail extends StatelessWidget {
  const RecordThumbnail({
    super.key,
    required this.record,
    this.strokeWidth = 3,
    this.compact = false,
  });

  final RunningRecord record;
  final double strokeWidth;

  /// 작은 칸(목록 행)에서는 빈 상태 글자를 숨기고 아이콘만 보여준다.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final course = record.route?.coordinates ?? const <LatLng>[];
    final track = gpsSegments(
      record.points,
      record.segmentStarts,
    ).where((segment) => segment.length > 1).toList();
    final empty = course.length < 2 && track.isEmpty;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _ThumbnailPainter(
              course: course.length > 1 ? course : const [],
              track: track,
              colors: _ThumbnailColors(
                background: t.mapBg,
                road: t.mapRoad,
                park: t.mapPark,
                river: t.mapRiver,
                course: t.accent.withValues(alpha: .45),
                track: t.accent,
                outline: t.tint,
              ),
              strokeWidth: strokeWidth,
            ),
          ),
          if (empty)
            Center(
              key: const Key('record-thumbnail-empty'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RunlineIcon(
                    RunlineIcons.runner,
                    size: compact ? 18 : 22,
                    color: t.secondary,
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 2),
                    Text(
                      context.tr('이동 기록 없음'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.secondary, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ThumbnailColors {
  const _ThumbnailColors({
    required this.background,
    required this.road,
    required this.park,
    required this.river,
    required this.course,
    required this.track,
    required this.outline,
  });

  final Color background, road, park, river, course, track, outline;

  @override
  bool operator ==(Object other) =>
      other is _ThumbnailColors &&
      other.background == background &&
      other.road == road &&
      other.park == park &&
      other.river == river &&
      other.course == course &&
      other.track == track &&
      other.outline == outline;

  @override
  int get hashCode =>
      Object.hash(background, road, park, river, course, track, outline);
}

class _ThumbnailPainter extends CustomPainter {
  _ThumbnailPainter({
    required this.course,
    required this.track,
    required this.colors,
    required this.strokeWidth,
  });

  final List<LatLng> course;
  final List<List<LatLng>> track;
  final _ThumbnailColors colors;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _paintBackdrop(canvas, size);
    final all = [...course, ...track.expand((s) => s)];
    if (all.length < 2) return;

    // 위도에 따라 경도 간격이 줄어드는 만큼 보정해 모양이 찌그러지지 않게 한다.
    final midLatitude =
        all.map((p) => p.latitude).reduce((a, b) => a + b) / all.length;
    final xScale = math.cos(midLatitude * math.pi / 180);
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final p in all) {
      final x = p.longitude * xScale;
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      minY = math.min(minY, p.latitude);
      maxY = math.max(maxY, p.latitude);
    }
    const padding = 0.16;
    final spanX = math.max(maxX - minX, 1e-9);
    final spanY = math.max(maxY - minY, 1e-9);
    final scale = math.min(
      size.width * (1 - padding * 2) / spanX,
      size.height * (1 - padding * 2) / spanY,
    );
    final offset = Offset(
      (size.width - spanX * scale) / 2,
      (size.height - spanY * scale) / 2,
    );
    Path pathOf(List<LatLng> points) {
      final path = Path();
      for (final (index, p) in points.indexed) {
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
      return path;
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (course.isNotEmpty) {
      canvas.drawPath(
        pathOf(course),
        stroke
          ..color = colors.course
          ..strokeWidth = strokeWidth + 3,
      );
    }
    for (final segment in track) {
      final path = pathOf(segment);
      canvas
        ..drawPath(
          path,
          stroke
            ..color = colors.outline
            ..strokeWidth = strokeWidth + 2,
        )
        ..drawPath(
          path,
          stroke
            ..color = colors.track
            ..strokeWidth = strokeWidth,
        );
    }
  }

  /// 시안 MapBase(390×300)를 칸에 꽉 차게(slice) 맞춰 그린다.
  void _paintBackdrop(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.background);
    final scale = math.max(size.width / 390, size.height / 300);
    canvas
      ..save()
      ..translate(
        (size.width - 390 * scale) / 2,
        (size.height - 300 * scale) / 2,
      )
      ..scale(scale);
    canvas.drawPath(
      Path()
        ..moveTo(-20, 255)
        ..cubicTo(80, 230, 150, 285, 260, 262)
        ..cubicTo(370, 239, 400, 230, 420, 246)
        ..lineTo(420, 320)
        ..lineTo(-20, 320)
        ..close(),
      Paint()..color = colors.river,
    );
    final park = Paint()..color = colors.park;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(22, 30, 92, 82, const Radius.circular(10)),
        park,
      )
      ..drawRRect(
        RRect.fromLTRBR(300, 150, 378, 216, const Radius.circular(12)),
        park,
      );
    final road = Paint()
      ..color = colors.road
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (from, to, width) in const [
      (Offset(-10, 60), Offset(400, 96), 12.0),
      (Offset(-10, 190), Offset(400, 168), 10.0),
      (Offset(120, -10), Offset(150, 320), 10.0),
      (Offset(270, -10), Offset(250, 320), 12.0),
      (Offset(-10, 128), Offset(400, 132), 5.0),
      (Offset(60, -10), Offset(40, 320), 5.0),
      (Offset(200, -10), Offset(205, 320), 5.0),
      (Offset(340, -10), Offset(330, 320), 5.0),
      (Offset(-10, 236), Offset(400, 220), 5.0),
    ]) {
      canvas.drawLine(from, to, road..strokeWidth = width);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) =>
      !identical(oldDelegate.course, course) ||
      oldDelegate.track.length != track.length ||
      oldDelegate.colors != colors ||
      oldDelegate.strokeWidth != strokeWidth;
}
