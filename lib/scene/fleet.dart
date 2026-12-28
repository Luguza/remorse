import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import '../morse/morse_alphabet.dart';
import 'fireworks.dart';

const boulderPosition = Offset(320, 461);
const boulderSpan = (left: 305.0, right: 335.0);

const _seaLane = 460.0;
const _arrivalX = 392.0;
const _closestDriftX = 362.0;
const _impactX = 343.0;
const _lanePastBoulder = 476.0;
const _sceneMargin = 40.0;

const _arrivalSeconds = 2.2;
const _driftSeconds = 15.0;
const _cruiseSpeed = 62.0;
const _acceleration = 1.2;
const _impactSeconds = 0.55;
const _sinkingSeconds = 2.4;
const _nextShipDelay = 1.0;

const _dotSeconds = 0.08;
const _dashSeconds = 3 * _dotSeconds;
const _milestoneFireworkCount = 6;
const _deckAboveWaterline = 9.0;

/// Where and how to paint a ship; [sinking] runs from 0 to 1.
typedef ShipPose = ({
  Offset waterline,
  double scale,
  double tilt,
  double sinking,
  bool isSignalling,
});

/// A ship that drifts towards the boulder until it departs or is wrecked.
class _Ship {
  _Ship({required this.launchedAt});

  final double launchedAt;
  double? departedAt;
  double? wreckedAt;
  String signalCode = '';

  bool get isWaiting => departedAt == null && wreckedAt == null;

  ShipPose poseAt(double seconds, Rect visible) {
    final departedAt = this.departedAt;
    final wreckedAt = this.wreckedAt;
    if (wreckedAt != null) return _wreckedPose(seconds, wreckedAt, visible);
    if (departedAt != null) return _departedPose(seconds, departedAt, visible);
    return _pose(Offset(_waitingX(seconds, visible), _seaLane));
  }

  Offset deckAt(double seconds, Rect visible) {
    final pose = poseAt(seconds, visible);
    return pose.waterline - Offset(0, _deckAboveWaterline * pose.scale);
  }

  /// Sails into view, then drifts ever slower and never reaches the boulder.
  double _waitingX(double seconds, Rect visible) {
    final elapsed = seconds - launchedAt;
    if (elapsed < _arrivalSeconds) {
      final edge = visible.right + _sceneMargin;
      final progress = max(0.0, elapsed / _arrivalSeconds);
      return edge + (_arrivalX - edge) * Curves.easeOut.transform(progress);
    }
    final drifted = exp(-(elapsed - _arrivalSeconds) / _driftSeconds);
    return _closestDriftX + (_arrivalX - _closestDriftX) * drifted;
  }

  /// Steers to a lane in front of the boulder, then sails off to the left.
  ShipPose _departedPose(double seconds, double departedAt, Rect visible) {
    final elapsed = seconds - departedAt;
    final startX = _waitingX(departedAt, visible);
    final sailed =
        _cruiseSpeed *
        (elapsed - (1 - exp(-_acceleration * elapsed)) / _acceleration);
    final swerve = Curves.easeInOut.transform(min(1, elapsed / 1.1));
    final turning = sin(pi * min(1, elapsed / 1.1));
    return _pose(
      Offset(
        startX - sailed,
        _seaLane + (_lanePastBoulder - _seaLane) * swerve,
      ),
      scale: 1 + 0.22 * swerve,
      tilt: -0.09 * turning,
      isSignalling: _isSignalling(elapsed),
    );
  }

  ShipPose _wreckedPose(double seconds, double wreckedAt, Rect visible) {
    final elapsed = seconds - wreckedAt;
    final startX = _waitingX(wreckedAt, visible);
    final approach = Curves.easeIn.transform(min(1, elapsed / _impactSeconds));
    final sinking = ((elapsed - _impactSeconds) / _sinkingSeconds).clamp(
      0.0,
      1.0,
    );
    return _pose(
      Offset(startX + (_impactX - startX) * approach, _seaLane),
      tilt: 0.5 * Curves.easeOut.transform(sinking),
      sinking: sinking,
    );
  }

  ShipPose _pose(
    Offset waterline, {
    double scale = 1,
    double tilt = 0,
    double sinking = 0,
    bool isSignalling = false,
  }) => (
    waterline: waterline,
    scale: scale,
    tilt: tilt,
    sinking: sinking,
    isSignalling: isSignalling,
  );

  bool _isSignalling(double elapsed) {
    var signalStart = 0.0;
    for (final signal in signalCode.split('')) {
      final signalEnd =
          signalStart + (signal == dash ? _dashSeconds : _dotSeconds);
      if (elapsed >= signalStart && elapsed < signalEnd) return true;
      signalStart = signalEnd + _dotSeconds;
    }
    return false;
  }

  bool isGoneAt(double seconds, Rect visible) {
    final pose = poseAt(seconds, visible);
    return pose.sinking == 1 || pose.waterline.dx < visible.left - _sceneMargin;
  }
}

/// The ships that depend on the answers in practice mode.
class Fleet {
  Fleet({required this.clock});

  /// Seconds since the scene started.
  final ValueListenable<double> clock;

  final List<_Ship> _ships = [_Ship(launchedAt: 0)];
  final List<Firework> _fireworks = [];
  int _fireworkSeed = 0;

  /// The waiting ship flashes [code], passes the boulder and fires rockets.
  void welcome(String code, {required bool isMilestone}) {
    final now = clock.value;
    final ship = _ships.last
      ..departedAt = now
      ..signalCode = code;
    _ships.add(_Ship(launchedAt: now + _nextShipDelay));

    final fireworkCount = isMilestone ? _milestoneFireworkCount : 1;
    for (var index = 0; index < fireworkCount; index++) {
      final launchedAt = now + 0.28 * index;
      _fireworks.add(
        Firework(
          launchedAt: launchedAt,
          launchSite: (visible) => ship.deckAt(launchedAt, visible),
          seed: _fireworkSeed++,
        ),
      );
    }
  }

  /// The waiting ship hits the boulder and sinks.
  void wreck() {
    final now = clock.value;
    _ships.last.wreckedAt = now;
    _ships.add(_Ship(launchedAt: now + _impactSeconds + _nextShipDelay));
  }

  List<ShipPose> visibleShips(Rect visible) {
    _ships.removeWhere(
      (ship) => !ship.isWaiting && ship.isGoneAt(clock.value, visible),
    );
    return [for (final ship in _ships) ship.poseAt(clock.value, visible)];
  }

  List<Firework> get activeFireworks {
    _fireworks.removeWhere((firework) => firework.isOverAt(clock.value));
    return _fireworks;
  }
}
