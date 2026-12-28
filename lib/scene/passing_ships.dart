import 'dart:ui';

import 'constellation.dart';
import 'ship_type.dart';

const _sceneMargin = 40.0;
const _hullLength = 46.0;

/// A stretch of the horizon, from left to right.
typedef HorizonSpan = ({double left, double right});

const islandSpan = (left: 126.0, right: 292.0);

/// A course on the horizon; each crossing brings the next type of ship.
class PassingShip {
  const PassingShip({
    required this.firstType,
    required this.crossingSeconds,
    required this.start,
    required this.belowHorizon,
    required this.scale,
    required this.sailsLeft,
  });

  final ShipType firstType;
  final double crossingSeconds;

  /// Part of the crossing that is done when the scene starts.
  final double start;

  /// A nearer lane lies further below the horizon.
  final double belowHorizon;
  final double scale;
  final bool sailsLeft;

  double _crossingsAt(double seconds) => seconds / crossingSeconds + start;

  ShipType typeAt(double seconds) =>
      ShipType.inTurn(firstType.index + _crossingsAt(seconds).floor());

  Offset waterlineAt(double seconds, Rect visible) {
    final crossed = _crossingsAt(seconds) % 1;
    final fromLeft = sailsLeft ? 1 - crossed : crossed;
    final path = visible.width + 2 * _sceneMargin;
    return Offset(
      visible.left - _sceneMargin + fromLeft * path,
      horizonHeight + belowHorizon,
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

/// The far lane comes first, so that nearer ships cover it.
const passingShips = [
  PassingShip(
    firstType: ShipType.cargoShip,
    crossingSeconds: 110,
    start: 0.7,
    belowHorizon: 1,
    scale: 0.4,
    sailsLeft: true,
  ),
  PassingShip(
    firstType: ShipType.sailingShip,
    crossingSeconds: 80,
    start: 0.1,
    belowHorizon: 9,
    scale: 0.6,
    sailsLeft: false,
  ),
];
