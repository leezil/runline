import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../running/history/running_record.dart';

/// 저장된 러닝 기록의 GPS 좌표를 GPX 1.1 파일로 만든다 (서버 없음).
///
/// 일시정지로 끊긴 구간(segmentStarts)은 따로 `<trkseg>`로 나눈다.
String gpxFor(RunningRecord record, {String? name}) {
  final title = _escape(name ?? record.route?.name ?? 'RUNLINE');
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<gpx version="1.1" creator="RUNLINE" '
      'xmlns="http://www.topografix.com/GPX/1/1">',
    )
    ..writeln(
      '  <metadata><name>$title</name>'
      '<time>${_time(record.startedAt)}</time></metadata>',
    )
    ..writeln('  <trk>')
    ..writeln('    <name>$title</name>')
    ..writeln('    <type>running</type>');
  final points = record.points;
  final starts = {
    0,
    for (final i in record.segmentStarts)
      if (i > 0 && i < points.length) i,
  }.toList()..sort();
  for (final (n, start) in starts.indexed) {
    final end = n + 1 < starts.length ? starts[n + 1] : points.length;
    if (start >= end) continue;
    out.writeln('    <trkseg>');
    for (final p in points.sublist(start, end)) {
      out.writeln(
        '      <trkpt lat="${p.latitude.toStringAsFixed(7)}" '
        'lon="${p.longitude.toStringAsFixed(7)}">'
        '<time>${_time(p.timestamp)}</time></trkpt>',
      );
    }
    out.writeln('    </trkseg>');
  }
  out
    ..writeln('  </trk>')
    ..writeln('</gpx>');
  return out.toString();
}

/// runline-20261205-0712.gpx (시작 시각, 폰 시간 기준). 같은 분이면 id 앞부분을 붙인다.
String gpxFileName(RunningRecord record, {bool withId = false}) {
  final d = record.startedAt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  final stamp =
      '${d.year}${two(d.month)}${two(d.day)}-${two(d.hour)}${two(d.minute)}';
  final id = record.id.length > 6 ? record.id.substring(0, 6) : record.id;
  return 'runline-$stamp${withId ? '-$id' : ''}.gpx';
}

/// 기록들을 GPX 파일로 만들어 공유 시트로 넘기는 함수. 테스트에서 바꿔 끼운다.
typedef GpxSharer = Future<bool> Function(List<GpxFile> files);

typedef GpxFile = ({String name, String content});

List<GpxFile> gpxFilesFor(Iterable<RunningRecord> records) {
  final list = records.toList();
  final names = list.map(gpxFileName).toList();
  return [
    for (final (i, record) in list.indexed)
      (
        name: names.where((n) => n == names[i]).length > 1
            ? gpxFileName(record, withId: true)
            : names[i],
        content: gpxFor(record),
      ),
  ];
}

/// 휴대폰 공유 시트로 내보낸다. 공유 시트를 열 수 없으면 false.
Future<bool> shareGpxFiles(List<GpxFile> files) async {
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [
        for (final f in files)
          XFile.fromData(
            utf8.encode(f.content),
            name: f.name,
            mimeType: 'application/gpx+xml',
          ),
      ],
      fileNameOverrides: [for (final f in files) f.name],
    ),
  );
  return result.status != ShareResultStatus.unavailable;
}

String _time(DateTime t) => t.toUtc().toIso8601String();

String _escape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
