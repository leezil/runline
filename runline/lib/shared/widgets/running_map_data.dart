import 'package:flutter/material.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;

import '../../features/running/running_location.dart';

// 루트 선은 반투명 브랜드 핑크(약 35%)로, 진한 핑크인 달린 선과 구분한다.
// 이름은 기존 참조를 그대로 두기 위해 유지한다.
const routeBlue = Color(0x59FF6EF0);
const pendingRouteBlue = Color(0x66FF6EF0);
// 실제로 달린 선도 시안대로 브랜드 핑크. 이름은 기존 참조를 그대로 두기 위해 유지한다.
const passageGreen = Color(0xFFFF6EF0);
const actualPurple = Color(0xFFFF6EF0);
const directionAmber = Color(0xFFF59E0B);

/// Never connect endpoints on opposite sides of a pause or signal outage.
List<List<LatLng>> gpsSegments(List<GpsPoint> points, List<int> starts) {
  final boundaries = starts.toSet()..add(0);
  final result = <List<LatLng>>[];
  for (var i = 0; i < points.length; i++) {
    if (boundaries.contains(i)) result.add(<LatLng>[]);
    result.last.add(LatLng(points[i].latitude, points[i].longitude));
  }
  return List.unmodifiable(result.map((e) => List<LatLng>.unmodifiable(e)));
}

class RunningMapLine {
  const RunningMapLine(this.points, this.color, this.width);
  final List<LatLng> points;
  final Color color;
  final double width;
}

List<RunningMapLine> runningMapLines({
  required List<LatLng> route,
  List<List<LatLng>>? remaining,
  required List<List<LatLng>> tracks,
  required List<List<LatLng>> passed,
  required List<LatLng> direction,
  required bool routeRun,
}) => [
  for (final track in tracks)
    if (track.length > 1)
      RunningMapLine(
        track,
        routeRun ? actualPurple : passageGreen,
        routeRun ? 4 : 5,
      ),
  if (remaining == null && route.length > 1)
    RunningMapLine(
      route,
      routeRun ? pendingRouteBlue : routeBlue,
      routeRun ? 7 : 9,
    ),
  if (remaining != null)
    for (final part in remaining)
      if (part.length > 1) RunningMapLine(part, pendingRouteBlue, 7),
  for (final part in passed)
    if (part.length > 1) RunningMapLine(part, routeBlue, 7),
  if (direction.length > 1) RunningMapLine(direction, directionAmber, 5),
];
