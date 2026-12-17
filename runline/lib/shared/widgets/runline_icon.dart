import 'package:flutter/material.dart';

/// 시안(docs/design/RunlinePrototype.jsx)의 `P` 아이콘 경로. 24×24 viewBox, 둥근 끝 선.
abstract final class RunlineIcons {
  static const map = 'M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2Z M9 4v14 M15 6v14';
  static const chart = 'M5 20v-7 M12 20V5 M19 20v-10';
  static const home = 'M3 11 12 4l9 7 M5.5 9.5V20h4.5v-5.5h4V20h4.5V9.5';
  static const club =
      'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z M2 21c0-3.9 3.1-7 7-7s7 3.1 7 7 M16 3.5a4 4 0 0 1 0 7.5 M18 14.5c2.4.8 4 3 4 6.5';
  static const feed = 'M4 5h16v11H9l-5 4V5Z';
  static const pencil = 'M4 20h4L19 9l-4-4L4 16v4Z M13.5 6.5l4 4';
  static const flag = 'M5 21V4 M5 4h11l-2 4 2 4H5';
  static const chevronRight = 'M9 6l6 6-6 6';
  static const chevronDown = 'M6 9l6 6 6-6';
  static const bookmark = 'M6 3h12v18l-6-4-6 4V3Z';
  static const sort = 'M7 4v16 M4 7l3-3 3 3 M17 20V4 M14 17l3 3 3-3';
  static const list = 'M8 6h12 M8 12h12 M8 18h12 M4 6h.01 M4 12h.01 M4 18h.01';
  static const grid = 'M4 4h7v7H4z M13 4h7v7h-7z M4 13h7v7H4z M13 13h7v7h-7z';
  static const share = 'M12 15V3 M7.5 7.5 12 3l4.5 4.5 M5 13v7h14v-7';
  static const person =
      'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z M4 21c0-4 3.6-7 8-7s8 3 8 7';

  /// 홈 상단 설정 버튼 (가로 슬라이더 2줄).
  static const close = 'M6 6l12 12 M18 6 6 18';
  static const chevronLeft = 'M15 5l-7 7 7 7';
  static const check = 'M5 12l5 5 9-10';
  static const search = 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14Z M20 20l-4-4';
  static const pin =
      'M12 21s7-6.2 7-11.5A7 7 0 0 0 5 9.5C5 14.8 12 21 12 21Z M12 12a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z';
  static const heart =
      'M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10Z';
  static const star =
      'M12 3l2.6 5.6 6 .6-4.5 4 1.3 6-5.4-3.1-5.4 3.1 1.3-6-4.5-4 6-.6L12 3Z';
  static const moon = 'M19 14.5A7.5 7.5 0 1 1 9.5 5 6 6 0 0 0 19 14.5Z';
  static const trash = 'M4 7h16 M9 7V4h6v3 M6 7l1 13h10l1-13';
  static const gear =
      'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1Z';
  static const circle = 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16Z';
  static const hexagon = 'M12 3l8 4.5v9L12 21l-8-4.5v-9L12 3Z';
  static const diamond = 'M12 3l7 9-7 9-7-9 7-9Z';
  static const lightning = 'M12 2h6l-4 7h5L9 22l3-9H7l5-11Z';
  static const fish = 'M2 12c3-5 9-6 13-2l6-4v12l-6-4c-4 4-10 3-13-2Z';
  static const house = 'M12 3 21 11h-3v10H6V11H3l9-8Z';
  static const camera =
      'M4 8.5A1.5 1.5 0 0 1 5.5 7h2l1.5-2h6l1.5 2h2A1.5 1.5 0 0 1 20 8.5v9a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 17.5v-9Z M12 16a3.2 3.2 0 1 0 0-6.4 3.2 3.2 0 0 0 0 6.4Z';
  static const megaphone = 'M4 10v4h3l6 4V6L7 10H4Z M17 9a4 4 0 0 1 0 6';
  static const runner =
      'M13 4a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z M7 22l3-6 3 2v5 M10 16l1-6 4 3h4 M11 10 8 9l-3 3';
  static const people =
      'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z M2 21c0-3.9 3.1-7 7-7s7 3.1 7 7';
  static const calendar = 'M4 5h16v15H4z M4 10h16 M9 3v4 M15 3v4';
  static const minus = 'M5 12h14';
  static const plus = 'M12 5v14 M5 12h14';
  static const send = 'M5 12h13 M13 6l6 6-6 6';
  static const lock = 'M5 11h14v10H5z M8 11V8a4 4 0 0 1 8 0v3';
  static const pause = 'M8 5v14 M16 5v14';

  /// 채우기용 (fill: true).
  static const stop = 'M6 6h12v12H6z';

  /// 채우기용 (fill: true).
  static const play = 'M8 5v14l11-7L8 5Z';
  static const location =
      'M12 2.5v3 M12 18.5v3 M2.5 12h3 M18.5 12h3 M12 17a5 5 0 1 0 0-10 5 5 0 0 0 0 10Z M12 13.6a1.6 1.6 0 1 0 0-3.2 1.6 1.6 0 0 0 0 3.2Z';

  /// 카카오 말풍선 마크 (채우기용).
  static const kakaoBubble =
      'M12 4C7 4 3 7.2 3 11.1c0 2.5 1.6 4.7 4.1 6l-.9 3.4c-.1.3.3.6.6.4l4-2.7c.4 0 .8.1 1.2.1 5 0 9-3.2 9-7.1S17 4 12 4Z';

  /// 시안 SHAPES.heart. 390×300 기준이므로 `viewBox: Size(390, 300)`과 함께 사용.
  static const heartShape =
      'M195 236 C120 180 92 140 110 104 C126 72 172 70 195 108 C218 70 264 72 280 104 C298 140 270 180 195 236 Z';

  static const sliders =
      'M4 7h9 M17 7h3 M4 17h3 M11 17h9 M15 9.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z M9 19.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z';
}

/// SVG 경로 문자열로 그리는 선 아이콘. [color]/[size]를 생략하면 [IconTheme]을 따릅니다.
class RunlineIcon extends StatelessWidget {
  const RunlineIcon(
    this.data, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
    this.viewBox = const Size(24, 24),
    this.fill = false,
  });

  final String data;
  final double? size;
  final Color? color;

  /// [viewBox] 기준 선 굵기 (시안의 `width` / `strokeWidth`).
  final double strokeWidth;
  final String? semanticLabel;

  /// 경로 좌표의 기준 크기. 비율을 유지한 채 가운데 맞춤 (SVG xMidYMid meet).
  final Size viewBox;

  /// true면 선 대신 면으로 채움.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final resolvedSize = size ?? iconTheme.size ?? 24;
    final resolvedColor = color ?? iconTheme.color ?? const Color(0xFF000000);
    final icon = SizedBox.square(
      dimension: resolvedSize,
      child: CustomPaint(
        painter: _SvgStrokePainter(
          _parse(data),
          resolvedColor,
          strokeWidth,
          viewBox,
          fill,
        ),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: icon)
        : Semantics(label: semanticLabel, child: icon);
  }

  static final _cache = <String, Path>{};
  static Path _parse(String d) =>
      _cache.putIfAbsent(d, () => _SvgPathParser(d).parse());
}

class _SvgStrokePainter extends CustomPainter {
  _SvgStrokePainter(
    this.path,
    this.color,
    this.strokeWidth,
    this.viewBox,
    this.fill,
  );

  final Path path;
  final Color color;
  final double strokeWidth;
  final Size viewBox;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / viewBox.width) < (size.height / viewBox.height)
        ? size.width / viewBox.width
        : size.height / viewBox.height;
    canvas.translate(
      (size.width - viewBox.width * scale) / 2,
      (size.height - viewBox.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SvgStrokePainter old) =>
      old.path != path ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.viewBox != viewBox ||
      old.fill != fill;
}

/// 시안 아이콘에 쓰이는 SVG path 명령(M L H V C S Q A Z, 상대/절대)만 지원하는 작은 파서.
class _SvgPathParser {
  _SvgPathParser(this.source);

  final String source;
  int _i = 0;

  static final _token = RegExp(
    r'[MmLlHhVvCcSsQqAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  );

  Path parse() {
    final tokens = _token.allMatches(source).map((m) => m.group(0)!).toList();
    final path = Path();
    var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
    double? lastCx, lastCy;
    String? cmd;

    bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
    double next() => double.parse(tokens[_i++]);
    bool hasNumber() => _i < tokens.length && !isCmd(tokens[_i]);
    bool flag() {
      // 플래그는 "0 1"처럼 붙어 있을 수 있음 (예: "a4 4 0 1 0")
      final t = tokens[_i];
      if (t.length > 1 &&
          (t.startsWith('0') || t.startsWith('1')) &&
          !t.contains('.')) {
        tokens[_i] = t.substring(1);
        return t[0] == '1';
      }
      _i++;
      return double.parse(t) != 0;
    }

    while (_i < tokens.length) {
      if (isCmd(tokens[_i])) cmd = tokens[_i++];
      if (cmd == null) break;
      final rel = cmd == cmd.toLowerCase();
      switch (cmd.toUpperCase()) {
        case 'M':
          final nx = next() + (rel ? x : 0), ny = next() + (rel ? y : 0);
          path.moveTo(nx, ny);
          x = startX = nx;
          y = startY = ny;
          lastCx = null;
          cmd = rel ? 'l' : 'L'; // 이어지는 좌표는 선
        case 'L':
          x = next() + (rel ? x : 0);
          y = next() + (rel ? y : 0);
          path.lineTo(x, y);
          lastCx = null;
        case 'H':
          x = next() + (rel ? x : 0);
          path.lineTo(x, y);
          lastCx = null;
        case 'V':
          y = next() + (rel ? y : 0);
          path.lineTo(x, y);
          lastCx = null;
        case 'C':
          final x1 = next() + (rel ? x : 0), y1 = next() + (rel ? y : 0);
          final x2 = next() + (rel ? x : 0), y2 = next() + (rel ? y : 0);
          final nx = next() + (rel ? x : 0), ny = next() + (rel ? y : 0);
          path.cubicTo(x1, y1, x2, y2, nx, ny);
          lastCx = x2;
          lastCy = y2;
          x = nx;
          y = ny;
        case 'S':
          final x1 = lastCx == null ? x : 2 * x - lastCx;
          final y1 = lastCy == null ? y : 2 * y - lastCy;
          final x2 = next() + (rel ? x : 0), y2 = next() + (rel ? y : 0);
          final nx = next() + (rel ? x : 0), ny = next() + (rel ? y : 0);
          path.cubicTo(x1, y1, x2, y2, nx, ny);
          lastCx = x2;
          lastCy = y2;
          x = nx;
          y = ny;
        case 'Q':
          final x1 = next() + (rel ? x : 0), y1 = next() + (rel ? y : 0);
          final nx = next() + (rel ? x : 0), ny = next() + (rel ? y : 0);
          path.quadraticBezierTo(x1, y1, nx, ny);
          lastCx = null;
          x = nx;
          y = ny;
        case 'A':
          final rx = next(), ry = next(), rotation = next();
          final largeArc = flag(), sweep = flag();
          final nx = next() + (rel ? x : 0), ny = next() + (rel ? y : 0);
          path.arcToPoint(
            Offset(nx, ny),
            radius: Radius.elliptical(rx, ry),
            rotation: rotation,
            largeArc: largeArc,
            clockwise: sweep,
          );
          lastCx = null;
          x = nx;
          y = ny;
        case 'Z':
          path.close();
          x = startX;
          y = startY;
          lastCx = null;
          cmd = null;
          continue;
      }
      // 숫자가 이어지면 같은 명령 반복, 아니면 다음 토큰이 새 명령
      if (!hasNumber()) continue;
    }
    return path;
  }
}
