import 'dart:ui';

import 'constellation.dart';

const _sceneMargin = 40.0;
const _hullLength = 46.0;

/// A stretch of the horizon, from left to right.
typedef HorizonSpan = ({double left, double right});

const islandSpan = (left: 138.0, right: 287.0);

/// A small ship that crosses the horizon again and again.
class PassingShip {
  const PassingShip({
    required this.crossingSeconds,
    required this.start,
    required this.scale,
    required this.sailsLeft,
  });

  final double crossingSeconds;

  /// Part of the crossing that is done when the scene starts.
  final double start;
  final double scale;
  final bool sailsLeft;

  Offset waterlineAt(double seconds, Rect visible) {
    final crossed = (seconds / crossingSeconds + start) % 1;
    final fromLeft = sailsLeft ? 1 - crossed : crossed;
    final path = visible.width + 2 * _sceneMargin;
    return Offset(
      visible.left - _sceneMargin + fromLeft * path,
      horizonHeight + 2 * scale,
    );
  }

  double get hullLength => _hullLength * scale;

  /// The part of the hull that no obstacle hides, or null if it is all hidden.
  HorizonSpan? visibleHullAt(
    double seconds,
    Rect visible,
    List<HorizonSpan> obstacles,
  ) {
    final centre = waterlineAt(seconds, visible).dx;
    var left = centre - hullLength / 2;
    var right = centre + hullLength / 2;
    for (final obstacle in obstacles) {
      final hidesLeftEnd = obstacle.left <= left && left < obstacle.right;
      final hidesRightEnd = obstacle.left < right && right <= obstacle.right;
      if (hidesLeftEnd) left = obstacle.right;
      if (hidesRightEnd) right = obstacle.left;
    }
    return left < right ? (left: left, right: right) : null;
  }
}

const passingShips = [
  PassingShip(crossingSeconds: 80, start: 0.1, scale: 0.55, sailsLeft: false),
  PassingShip(crossingSeconds: 110, start: 0.7, scale: 0.4, sailsLeft: true),
];
