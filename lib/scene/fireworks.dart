import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import '../palette.dart';

const _riseSeconds = 0.75;
const _launchFlashSeconds = 0.18;
const _burstSeconds = 1.9;
const _sparkCount = 96;
const _trailLength = 6;
const _trailStepSeconds = 0.035;
const _drag = 2.3;
const _gravity = 26.0;

const _tints = [
  Color(0xFFFFC76B),
  Color(0xFFFF8FA0),
  Color(0xFF8FD0FF),
  Color(0xFFA6F0C6),
];

/// A rocket that rises from a ship and bursts into falling sparks.
class Firework {
  Firework({
    required this.launchedAt,
    required this.launchSite,
    required int seed,
  }) : _random = Random(seed),
       tint = _tints[seed % _tints.length] {
    _horizontal = 0.35 + 0.45 * _random.nextDouble();
    _vertical = 0.25 + 0.5 * _random.nextDouble();
    _reach = 125 + 45 * _random.nextDouble();
    for (var index = 0; index < _sparkCount; index++) {
      // Even directions on a sphere, seen from the side.
      final depth = 2 * _random.nextDouble() - 1;
      final direction = Offset.fromDirection(2 * pi * _random.nextDouble());
      final speed = _reach * (0.82 + 0.18 * _random.nextDouble());
      _velocities.add(direction * sqrt(1 - depth * depth) * speed);
    }
  }

  final double launchedAt;

  /// The deck of the ship at launch, for the visible part of the scene.
  final Offset Function(Rect visible) launchSite;
  final Color tint;
  final Random _random;
  final List<Offset> _velocities = [];
  late final double _horizontal;
  late final double _vertical;
  late final double _reach;

  bool isOverAt(double seconds) =>
      seconds > launchedAt + _riseSeconds + _burstSeconds;

  Offset burstPosition(Rect openSky) => Offset(
    openSky.left + openSky.width * _horizontal,
    openSky.top + openSky.height * _vertical,
  );

  /// Light on the surroundings, brightest at the moment of the burst.
  double brightnessAt(double seconds) {
    final age = seconds - launchedAt - _riseSeconds;
    return age < 0 ? 0 : exp(-2.6 * age);
  }

  void paint(
    Canvas canvas,
    Image spark, {
    required double seconds,
    required Rect openSky,
    required Rect visible,
  }) {
    final age = seconds - launchedAt;
    if (age < 0) return;
    final sprites = _SparkBatch(spark);
    final burst = burstPosition(openSky);
    if (age < _riseSeconds) {
      _addRocket(sprites, age, launchSite(visible), burst);
    } else {
      _addSparks(sprites, age - _riseSeconds, burst);
    }
    sprites.paint(canvas);
  }

  /// Climbs steeply first, then leans towards the burst.
  void _addRocket(_SparkBatch sprites, double age, Offset from, Offset to) {
    if (age < _launchFlashSeconds) {
      final fading = 1 - age / _launchFlashSeconds;
      sprites.add(from, 16, lampLight.withValues(alpha: fading));
    }
    for (var step = 0; step < 14; step++) {
      final progress = (age - step * 0.012) / _riseSeconds;
      if (progress < 0) continue;
      final eased = 1 - pow(1 - progress, 2.2).toDouble();
      final fading = 1 - step / 14;
      sprites.add(
        Offset(
          lerpDouble(from.dx, to.dx, pow(eased, 1.7).toDouble())!,
          lerpDouble(from.dy, to.dy, eased)!,
        ),
        3.4 * fading + 0.8,
        lampLight.withValues(alpha: 0.8 * fading),
      );
    }
  }

  void _addSparks(_SparkBatch sprites, double age, Offset centre) {
    if (age < 0.16) {
      sprites.add(
        centre,
        60 * (0.4 + age * 5),
        lampCore.withValues(alpha: 0.9 * (1 - age / 0.16)),
      );
    }
    for (var index = 0; index < _sparkCount; index++) {
      final life = _burstSeconds * (0.62 + 0.38 * ((index * 37) % 100) / 100);
      for (var step = 0; step < _trailLength; step++) {
        final sparkAge = age - step * _trailStepSeconds;
        if (sparkAge < 0 || sparkAge > life) continue;
        final remaining = 1 - sparkAge / life;
        final isGlittering = remaining < 0.45;
        final glitter = isGlittering
            ? 0.35 + 0.65 * (0.5 + 0.5 * sin(sparkAge * 46 + index * 2.4))
            : 1.0;
        final fading = 1 - step / _trailLength;
        final hot = Color.lerp(tint, lampCore, max(0, 1 - sparkAge * 3.2))!;
        sprites.add(
          centre + _travelled(_velocities[index], sparkAge),
          (step == 0 ? 3.6 : 2.6 * fading) * (0.55 + 0.45 * remaining),
          hot.withValues(alpha: remaining * glitter * fading * fading),
        );
      }
    }
  }

  Offset _travelled(Offset velocity, double age) =>
      velocity * ((1 - exp(-_drag * age)) / _drag) +
      Offset(0, 0.5 * _gravity * age * age);
}

/// Collects glowing sprites and paints them in one call.
class _SparkBatch {
  _SparkBatch(this._spark);

  final Image _spark;
  final List<double> _transforms = [];
  final List<int> _colors = [];

  void add(Offset centre, double radius, Color color) {
    final scale = 2 * radius / _spark.width;
    _transforms.addAll([scale, 0, centre.dx - radius, centre.dy - radius]);
    _colors.add(color.toARGB32());
  }

  void paint(Canvas canvas) {
    final sprite = [
      0.0,
      0.0,
      _spark.width.toDouble(),
      _spark.height.toDouble(),
    ];
    canvas.drawRawAtlas(
      _spark,
      Float32List.fromList(_transforms),
      Float32List.fromList([for (final _ in _colors) ...sprite]),
      Int32List.fromList(_colors),
      BlendMode.modulate,
      null,
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.low,
    );
  }
}
