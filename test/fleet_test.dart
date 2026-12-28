import 'package:dahdit/scene/fleet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _visible = Rect.fromLTRB(0, -300, 412, 540);

void main() {
  late ValueNotifier<double> clock;
  late Fleet fleet;

  setUp(() {
    clock = ValueNotifier(10);
    fleet = Fleet(clock: clock)..startVoyage();
    clock.value = 20;
  });

  test('the first ship sails in from outside the scene', () {
    fleet.startVoyage();
    double shipX() => fleet.visibleShips(_visible).single.waterline.dx;
    expect(shipX(), lessThan(_visible.left - 20));
    clock.value += 5;
    expect(shipX(), greaterThan(_visible.left - 20));
  });

  test('a welcomed ship steers past the boulder and a new one arrives', () {
    fleet.welcome('.-', isMilestone: false);
    clock.value = 20.02;
    expect(fleet.visibleShips(_visible).first.isSignalling, isTrue);
    clock.value = 22;
    final ship = fleet.visibleShips(_visible).first;
    expect(ship.waterline.dx, greaterThan(boulderPosition.dx));
    expect(ship.waterline.dy, greaterThan(boulderPosition.dy + 10));
    expect(ship.sinking, 0);
    clock.value = 35;
    expect(fleet.visibleShips(_visible), hasLength(1));
  });

  test('a waiting ship drifts towards the boulder but never reaches it', () {
    double shipX() => fleet.visibleShips(_visible).single.waterline.dx;
    final before = shipX();
    clock.value = 25;
    expect(shipX(), greaterThan(before));
    clock.value = 600;
    expect(shipX(), lessThan(boulderPosition.dx - 40));
  });

  test('the next ship is of another type', () {
    final before = fleet.visibleShips(_visible).single.type;
    fleet.welcome('.', isMilestone: false);
    clock.value = 35;
    expect(fleet.visibleShips(_visible).single.type, isNot(before));
  });

  test('a rocket starts from the ship and bursts right above it', () {
    final ship = fleet.visibleShips(_visible).single;
    fleet.welcome('.', isMilestone: false);
    final firework = fleet.activeFireworks.single;
    final launchSite = firework.deckAt(firework.launchedAt, _visible);
    expect(launchSite.dx, ship.waterline.dx);
    expect(launchSite.dy, lessThan(ship.waterline.dy));
    final burst = firework.burstPosition(_visible);
    expect(burst.dx, closeTo(ship.waterline.dx, 45));
    expect(burst.dy, lessThan(launchSite.dy - 80));
  });

  test('a wrecked ship sinks at the boulder and is replaced', () {
    fleet.wreck();
    clock.value = 22;
    final ship = fleet.visibleShips(_visible).first;
    expect(ship.sinking, inExclusiveRange(0, 1));
    expect(ship.waterline.dx, lessThan(boulderPosition.dx));
    clock.value = 30;
    expect(fleet.visibleShips(_visible).single.sinking, 0);
  });

  test('every correct answer has a firework, a milestone has several', () {
    fleet.welcome('.', isMilestone: false);
    expect(fleet.activeFireworks, hasLength(1));
    fleet.welcome('.', isMilestone: true);
    expect(fleet.activeFireworks.length, greaterThan(5));
    clock.value = 30;
    expect(fleet.activeFireworks, isEmpty);
  });
}
