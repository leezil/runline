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
/// - 루트 러닝: 코스 모양(연한 핑크, 다크는 조금 더 진하게) 위에 달린 길(진한 핑크).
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
    // 다크 지도 배경 위에서는 45% 핑크가 탁한 보라로 보여서 더 진하게 칠한다.
    // 달린 길(100% 핑크 + 테두리)과는 여전히 구분된다.
    final dark = t.mapBg.computeLuminance() < .5;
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
              backdrop: MapBackdrop.forId(record.id),
              course: course.length > 1 ? course : const [],
              track: track,
              colors: _ThumbnailColors(
                background: t.mapBg,
                road: t.mapRoad,
                park: t.mapPark,
                river: t.mapRiver,
                course: t.accent.withValues(alpha: dark ? .7 : .45),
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

/// 저장한 루트 썸네일: [RecordThumbnail]과 같은 지도 느낌 배경 위에 코스 모양만 그린다.
class RouteThumbnail extends StatelessWidget {
  const RouteThumbnail({
    super.key,
    required this.id,
    required this.coordinates,
    this.strokeWidth = 3,
  });

  final String id;
  final List<LatLng> coordinates;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _ThumbnailPainter(
          backdrop: MapBackdrop.forId(id),
          course: coordinates.length > 1 ? coordinates : const [],
          track: const [],
          colors: _ThumbnailColors(
            background: t.mapBg,
            road: t.mapRoad,
            park: t.mapPark,
            river: t.mapRiver,
            // 달린 길이 없으므로 코스를 진한 색으로 그린다.
            course: t.accent,
            track: t.accent,
            outline: t.tint,
          ),
          strokeWidth: strokeWidth,
        ),
        child: const SizedBox.expand(),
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
    required this.backdrop,
    required this.course,
    required this.track,
    required this.colors,
    required this.strokeWidth,
  });

  final List<LatLng> course;
  final List<List<LatLng>> track;
  final _ThumbnailColors colors;
  final double strokeWidth;
  final MapBackdrop backdrop;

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

  /// 시안 MapBase(390×300)처럼 그리되, 기록마다 정해진 [backdrop] 배치로
  /// 칸에 꽉 차게(slice) 맞춰 그린다.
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
    if (backdrop.mirrored) {
      canvas
        ..translate(390, 0)
        ..scale(-1, 1);
    }
    final river = backdrop.river;
    canvas.drawPath(
      Path()
        ..moveTo(-20, river.$1)
        ..cubicTo(
          80,
          river.$1 - river.$2,
          150,
          river.$1 + river.$3,
          260,
          river.$1 + 7,
        )
        ..cubicTo(370, river.$1 - 16, 400, river.$1 - 25, 420, river.$1 - 9)
        ..lineTo(420, 320)
        ..lineTo(-20, 320)
        ..close(),
      Paint()..color = colors.river,
    );
    final park = Paint()..color = colors.park;
    for (final rect in backdrop.parks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(11)),
        park,
      );
    }
    final road = Paint()
      ..color = colors.road
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (from, to, width) in backdrop.roads) {
      canvas.drawLine(from, to, road..strokeWidth = width);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) =>
      !identical(oldDelegate.course, course) ||
      oldDelegate.track.length != track.length ||
      oldDelegate.colors != colors ||
      oldDelegate.backdrop != backdrop ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// 썸네일 지도 배경 배치 (390×300 기준). 기록 id로 정해져서
/// 같은 기록은 항상 같은 무늬, 다른 기록은 도로 각도·공원·강 위치가 조금씩 다르다.
@immutable
class MapBackdrop {
  const MapBackdrop._({
    required this.seed,
    required this.roads,
    required this.parks,
    required this.river,
    required this.mirrored,
  });

  /// [id]의 FNV-1a 해시로 배치를 만든다 (실행·기기와 무관하게 항상 같은 값).
  factory MapBackdrop.forId(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      // FNV 소수 0x01000193 = 2^24 + 0x193. 웹(JS 숫자)에서도 정밀도를 잃지 않게
      // 나눠 곱하고 32비트로 자른다.
      final x = hash ^ unit;
      hash = (x * 0x193 + ((x & 0xff) << 24)) & 0xffffffff;
    }
    final random = math.Random(hash);
    double jitter(double range) => (random.nextDouble() * 2 - 1) * range;

    // 큰 도로 4개(가로 2·세로 2)와 작은 도로 5개. 시안 위치에서 위치·기울기를 흔든다.
    final roads = <(Offset, Offset, double)>[];
    for (final (y, width) in [(78.0, 12.0), (179.0, 10.0)]) {
      final base = y + jitter(22);
      final tilt = jitter(28);
      roads.add((Offset(-10, base - tilt), Offset(400, base + tilt), width));
    }
    for (final (x, width) in [(135.0, 10.0), (260.0, 12.0)]) {
      final base = x + jitter(26);
      final tilt = jitter(24);
      roads.add((Offset(base - tilt, -10), Offset(base + tilt, 320), width));
    }
    for (final y in [128.0, 228.0]) {
      final base = y + jitter(14);
      final tilt = jitter(14);
      roads.add((Offset(-10, base - tilt), Offset(400, base + tilt), 5));
    }
    for (final x in [50.0, 202.0, 335.0]) {
      final base = x + jitter(18);
      final tilt = jitter(14);
      roads.add((Offset(base - tilt, -10), Offset(base + tilt, 320), 5));
    }

    // 공원 2개: 왼쪽 위 / 오른쪽 가운데 근처에서 위치·크기를 흔든다.
    final parks = [
      Rect.fromLTWH(
        22 + jitter(18),
        30 + jitter(16),
        62 + jitter(14),
        48 + jitter(10),
      ),
      Rect.fromLTWH(
        298 + jitter(22),
        142 + jitter(26),
        72 + jitter(14),
        60 + jitter(12),
      ),
    ];

    return MapBackdrop._(
      seed: hash,
      roads: List.unmodifiable(roads),
      parks: List.unmodifiable(parks),
      // (강 기준 높이, 첫 굽이 위로, 첫 굽이 아래로)
      river: (250 + jitter(18), 25 + jitter(14), 30 + jitter(14)),
      mirrored: random.nextBool(),
    );
  }

  /// 같은 배치인지 비교할 때 쓰는 해시 값.
  final int seed;
  final List<(Offset, Offset, double)> roads;
  final List<Rect> parks;
  final (double, double, double) river;

  /// 좌우를 뒤집어 그릴지 (공원·강 굽이 방향이 달라 보이게).
  final bool mirrored;

  @override
  bool operator ==(Object other) => other is MapBackdrop && other.seed == seed;

  @override
  int get hashCode => seed;
}
