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
  static const person = 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z M4 21c0-4 3.6-7 8-7s8 3 8 7';

  /// 홈 상단 설정 버튼 (가로 슬라이더 2줄).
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
  });

  final String data;
  final double? size;
  final Color? color;

  /// 24px 기준 선 굵기 (시안의 `width`).
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final resolvedSize = size ?? iconTheme.size ?? 24;
    final resolvedColor = color ?? iconTheme.color ?? const Color(0xFF000000);
    final icon = SizedBox.square(
      dimension: resolvedSize,
      child: CustomPaint(
        painter: _SvgStrokePainter(_parse(data), resolvedColor, strokeWidth),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: icon)
        : Semantics(label: semanticLabel, child: icon);
  }

  static final _cache = <String, Path>{};
  static Path _parse(String d) => _cache.putIfAbsent(d, () => _SvgPathParser(d).parse());
}

class _SvgStrokePainter extends CustomPainter {
  _SvgStrokePainter(this.path, this.color, this.strokeWidth);

  final Path path;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SvgStrokePainter old) =>
      old.path != path || old.color != color || old.strokeWidth != strokeWidth;
}

/// 시안 아이콘에 쓰이는 SVG path 명령(M L H V C S Q A Z, 상대/절대)만 지원하는 작은 파서.
class _SvgPathParser {
  _SvgPathParser(this.source);

  final String source;
  int _i = 0;

  static final _token = RegExp(r'[MmLlHhVvCcSsQqAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');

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
      if (t.length > 1 && (t.startsWith('0') || t.startsWith('1')) && !t.contains('.')) {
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
