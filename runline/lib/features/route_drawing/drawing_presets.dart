import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Ordered outlines in a unit square. Only the closing point repeats; there
/// are no pen lifts, synthetic road coordinates, or API-specific shape fields.
enum DrawingPreset {
  star('별'),
  heart('하트'),
  crescent('초승달'),
  circle('원'),
  hexagon('육각형'),
  diamond('다이아몬드'),
  lightning('번개'),
  fish('물고기'),
  house('집');

  const DrawingPreset(this.label);
  final String label;

  List<Offset> get normalizedPoints {
    final points = switch (this) {
      star => [
        for (var i = 0; i < 10; i++)
          Offset(
            .5 +
                (i.isEven ? .46 : .20) *
                    math.cos(-math.pi / 2 + i * math.pi / 5),
            .5 +
                (i.isEven ? .46 : .20) *
                    math.sin(-math.pi / 2 + i * math.pi / 5),
          ),
      ],
      heart => [for (var i = 0; i < 96; i++) _heartPoint(i * 2 * math.pi / 96)],
      crescent => _crescentPoints(),
      circle => [
        for (var i = 0; i < 72; i++)
          Offset(
            .5 + .45 * math.cos(-math.pi / 2 + i * 2 * math.pi / 72),
            .5 + .45 * math.sin(-math.pi / 2 + i * 2 * math.pi / 72),
          ),
      ],
      hexagon => [
        for (var i = 0; i < 6; i++)
          Offset(
            .5 + .46 * math.cos(-math.pi / 2 + i * math.pi / 3),
            .5 + .46 * math.sin(-math.pi / 2 + i * math.pi / 3),
          ),
      ],
      diamond => const [
        Offset(.5, .04),
        Offset(.84, .5),
        Offset(.5, .96),
        Offset(.16, .5),
      ],
      lightning => const [
        Offset(.52, .04),
        Offset(.80, .04),
        Offset(.62, .38),
        Offset(.84, .38),
        Offset(.34, .96),
        Offset(.48, .54),
        Offset(.20, .54),
      ],
      fish => _fishPoints(),
      house => const [
        Offset(.5, .06),
        Offset(.92, .44),
        Offset(.80, .44),
        Offset(.80, .94),
        Offset(.20, .94),
        Offset(.20, .44),
        Offset(.08, .44),
      ],
    };
    final distinct = <Offset>[];
    for (final point in points) {
      if (distinct.isEmpty || (point - distinct.last).distance > 1e-9) {
        distinct.add(point);
      }
    }
    // Exact closure is intentional: the server receives a continuous outline.
    if ((distinct.last - distinct.first).distance > 1e-9) {
      distinct.add(distinct.first);
    } else {
      distinct[distinct.length - 1] = distinct.first;
    }
    return List.unmodifiable(distinct);
  }

  /// Uniform scale and centering preserve the shape on tall/wide canvases.
  List<Offset> pointsFor(Size canvasSize) {
    if (!canvasSize.isFinite || canvasSize.isEmpty) {
      throw ArgumentError.value(
        canvasSize,
        'canvasSize',
        'Must be finite and positive',
      );
    }
    final side = canvasSize.shortestSide * .85;
    final origin = Offset(
      (canvasSize.width - side) / 2,
      (canvasSize.height - side) / 2,
    );
    return List.unmodifiable(normalizedPoints.map((p) => origin + p * side));
  }
}

Offset _heartPoint(double t) => Offset(
  .5 + 16 * math.pow(math.sin(t), 3) / 36,
  .43 -
      (13 * math.cos(t) -
              5 * math.cos(2 * t) -
              2 * math.cos(3 * t) -
              math.cos(4 * t)) /
          36,
);

List<Offset> _crescentPoints() {
  // Intersect two circles. Trace the outer left arc down, then the inner
  // concave arc back up, sharing their tips without an artificial bridge.
  const outerRadius = 1.0, innerRadius = .9, separation = .5;
  const intersectionX =
      (outerRadius * outerRadius -
          innerRadius * innerRadius +
          separation * separation) /
      (2 * separation);
  final intersectionY = math.sqrt(1 - intersectionX * intersectionX);
  final outerAngle = math.acos(intersectionX);
  final innerAngle = math.atan2(intersectionY, intersectionX - separation);
  Offset normalized(double x, double y) =>
      Offset(.5 + .45 * (x + (1 - intersectionX) / 2), .5 + .45 * y);
  return [
    for (var i = 0; i <= 64; i++)
      normalized(
        math.cos(-outerAngle - (2 * math.pi - 2 * outerAngle) * i / 64),
        math.sin(-outerAngle - (2 * math.pi - 2 * outerAngle) * i / 64),
      ),
    for (var i = 1; i < 48; i++)
      normalized(
        separation +
            innerRadius *
                math.cos(innerAngle + (2 * math.pi - 2 * innerAngle) * i / 48),
        innerRadius *
            math.sin(innerAngle + (2 * math.pi - 2 * innerAngle) * i / 48),
      ),
  ];
}

List<Offset> _fishPoints() {
  // Oval body opening toward a forked tail; one continuous outline.
  const cx = .40, cy = .5, rx = .34, ry = .28, joint = .35;
  return [
    for (var i = 0; i <= 32; i++)
      Offset(
        cx + rx * math.cos(math.pi - (math.pi - joint) * i / 32),
        cy - ry * math.sin(math.pi - (math.pi - joint) * i / 32),
      ),
    const Offset(.95, .20),
    const Offset(.95, .80),
    for (var i = 0; i < 32; i++)
      Offset(
        cx + rx * math.cos(joint + (math.pi - joint) * i / 32),
        cy + ry * math.sin(joint + (math.pi - joint) * i / 32),
      ),
  ];
}
