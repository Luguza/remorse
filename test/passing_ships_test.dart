import 'dart:ui';

import 'package:dahdit/scene/passing_ships.dart';
import 'package:dahdit/scene/ship_type.dart';
import 'package:flutter_test/flutter_test.dart';

const _visible = Rect.fromLTWH(0, 0, 412, 540);

/// Finds when the ship, which sails to the right, has its centre at [x].
double _secondsAt(PassingShip ship, double x) {
  const step = 0.01;
  var seconds = 0.0;
  while ((ship.waterlineAt(seconds, _visible).dx - x).abs() > 0.05) {
    seconds += step;
  }
  return seconds;
}

void main() {
  const ship = PassingShip(
    firstType: ShipType.steamer,
    crossingSeconds: 80,
    start: 0,
    belowHorizon: 1,
    scale: 0.5,
    sailsLeft: false,
  );
  HorizonSpan? hullAt(double x) =>
      ship.visibleHullAt(_secondsAt(ship, x), _visible, [islandSpan]);

  test('the whole hull is visible on the open sea', () {
    final hull = hullAt(60)!;
    expect(hull.right - hull.left, closeTo(ship.hullLength, 0.001));
  });

  test('an obstacle hides the part of the hull behind it', () {
    final hull = hullAt(islandSpan.left)!;
    expect(hull.right, islandSpan.left);
    expect(hull.right - hull.left, closeTo(ship.hullLength / 2, 0.1));
  });

  test('every crossing brings another type', () {
    expect(ship.typeAt(0), ShipType.steamer);
    expect(ship.typeAt(81), isNot(ShipType.steamer));
  });

  test('nothing is visible behind the island', () {
    expect(hullAt(212), isNull);
  });
}
