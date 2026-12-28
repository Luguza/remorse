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
    fleet = Fleet(clock: clock);
  });

  test('a welcomed ship steers past the boulder and a new one arrives', () {
    fleet.welcome('.-', isMilestone: false);
    clock.value = 10.02;
    expect(fleet.visibleShips(_visible).first.isSignalling, isTrue);
    clock.value = 12;
    final ship = fleet.visibleShips(_visible).first;
    expect(ship.waterline.dx, lessThan(boulderPosition.dx));
    expect(ship.waterline.dy, greaterThan(boulderPosition.dy + 10));
    expect(ship.sinking, 0);
    clock.value = 25;
    expect(fleet.visibleShips(_visible), hasLength(1));
  });

  test('a waiting ship drifts towards the boulder but never reaches it', () {
    double shipX() => fleet.visibleShips(_visible).single.waterline.dx;
    final before = shipX();
    clock.value = 15;
    expect(shipX(), lessThan(before));
    clock.value = 600;
    expect(shipX(), greaterThan(boulderPosition.dx + 40));
  });

  test('a rocket starts from the ship', () {
    final ship = fleet.visibleShips(_visible).single;
    fleet.welcome('.', isMilestone: false);
    final launchSite = fleet.activeFireworks.single.launchSite(_visible);
    expect(launchSite.dx, ship.waterline.dx);
    expect(launchSite.dy, lessThan(ship.waterline.dy));
  });

  test('a wrecked ship sinks at the boulder and is replaced', () {
    fleet.wreck();
    clock.value = 12;
    final ship = fleet.visibleShips(_visible).first;
    expect(ship.sinking, inExclusiveRange(0, 1));
    expect(ship.waterline.dx, greaterThan(boulderPosition.dx));
    clock.value = 20;
    expect(fleet.visibleShips(_visible).single.sinking, 0);
  });

  test('every correct answer has a firework, a milestone has several', () {
    fleet.welcome('.', isMilestone: false);
    expect(fleet.activeFireworks, hasLength(1));
    fleet.welcome('.', isMilestone: true);
    expect(fleet.activeFireworks.length, greaterThan(5));
    clock.value = 20;
    expect(fleet.activeFireworks, isEmpty);
  });
}
