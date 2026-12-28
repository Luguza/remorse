import 'dart:math';
import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../palette.dart';
import 'beam.dart';
import 'constellation.dart';
import 'fleet.dart';
import 'passing_ships.dart';
import 'scene_art.dart';
import 'scene_frame.dart';
import 'ship_type.dart';
import 'surf.dart';

const _boulderSize = Size(46, 30.2);
const _boulderAnchor = Offset(23, 26.3);

const _lighthouseSize = Size(203.6, 98.9);
const _lampInLighthouse = Offset(94.5, 20.5);
const _chimneyTop = Offset(241, 454);
const _chimneySmokeScale = 0.6;

/// Paints everything solid: ships, boulder, lighthouse, and the fireworks.
class HarbourPainter extends CustomPainter {
  HarbourPainter({
    required this.art,
    required this.frame,
    required this.clock,
    required this.beam,
    required this.fleet,
  }) : super(repaint: clock);

  final SceneArt art;
  final SceneFrame frame;
  final ValueListenable<double> clock;
  final Beam beam;

  /// The answering ships, or null outside practice mode.
  final Fleet? fleet;

  double get _seconds => clock.value;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    frame.applyTo(canvas);
    final visible = frame.visibleScene;

    for (final firework in fleet?.activeFireworks ?? const []) {
      firework.paint(canvas, art.spark, seconds: _seconds, visible: visible);
    }
    for (final ship in passingShips) {
      _paintPassingShip(canvas, ship, visible);
    }
    _paintImage(
      canvas,
      art.boulder,
      (boulderPosition - _boulderAnchor) & _boulderSize,
    );
    _paintImage(
      canvas,
      art.lighthouse,
      (lampPosition - _lampInLighthouse) & _lighthouseSize,
    );
    paintSurf(canvas, art.surf, _seconds);
    _paintChimneySmoke(canvas);
    _paintLampGlow(canvas);
    for (final pose in fleet?.visibleShips(visible) ?? const <ShipPose>[]) {
      _paintFleetShip(canvas, pose);
    }
  }

  void _paintChimneySmoke(Canvas canvas) {
    canvas.save();
    canvas.translate(_chimneyTop.dx, _chimneyTop.dy);
    canvas.scale(_chimneySmokeScale);
    _paintSmoke(canvas, Offset.zero);
    canvas.restore();
  }

  void _paintLampGlow(Canvas canvas) {
    final flicker = 1 + 0.03 * sin(_seconds * 9) + 0.02 * sin(_seconds * 23);
    final strength = (0.35 + 0.65 * beam.strength) * flicker;
    paintGlow(
      canvas,
      art.spark,
      lampPosition,
      34 * strength + 12,
      lampLight.withValues(alpha: 0.75),
    );
  }

  void _paintPassingShip(Canvas canvas, PassingShip ship, Rect visible) {
    canvas.save();
    _moveToShip(
      canvas,
      ship.waterlineAt(_seconds, visible),
      ship.scale,
      phase: ship.start * 9,
    );
    if (!ship.sailsLeft) _turnRight(canvas);
    final type = ship.typeAt(_seconds);
    _paintSmoke(canvas, type.funnel);
    _paintHull(canvas, type, brightness: 0.8);
    canvas.restore();
  }

  void _paintFleetShip(Canvas canvas, ShipPose pose) {
    final isAfloat = pose.sinking == 0;
    canvas.save();
    _moveToShip(canvas, pose.waterline, pose.scale, phase: 0);
    _turnRight(canvas);
    if (isAfloat) _paintSmoke(canvas, pose.type.funnel);

    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(-60, -60, 60, 1.5));
    canvas.translate(0, 34 * Curves.easeIn.transform(pose.sinking));
    canvas.rotate(-pose.tilt);
    final flickering = sin(_seconds * 37) > -0.2 ? 1.0 : 0.35;
    _paintHull(
      canvas,
      pose.type,
      brightness: isAfloat ? 1 : flickering * (1 - 0.8 * pose.sinking),
    );
    if (pose.isSignalling) {
      paintGlow(canvas, art.spark, pose.type.signalLamp, 26, lampLight);
      paintGlow(canvas, art.spark, pose.type.signalLamp, 9, lampCore);
    }
    canvas.restore();

    _paintFoam(canvas, opacity: isAfloat ? 0.4 : 0.6 * (1 - pose.sinking));
    if (!isAfloat) _paintSplash(canvas, pose.sinking);
    canvas.restore();
  }

  /// Puts the origin on the waterline of a ship that rides the waves.
  void _moveToShip(
    Canvas canvas,
    Offset waterline,
    double scale, {
    required double phase,
  }) {
    canvas.translate(
      waterline.dx,
      waterline.dy + 0.7 * scale * sin(_seconds * 1.3 + phase),
    );
    canvas.scale(scale);
  }

  /// Mirrors a ship, because all of them are drawn sailing left.
  void _turnRight(Canvas canvas) => canvas.scale(-1, 1);

  void _paintHull(Canvas canvas, ShipType type, {required double brightness}) {
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(-60, -60, 60, 40));
    canvas.rotate(0.022 * sin(_seconds * 1.05));
    _paintImage(
      canvas,
      art.ships[type]!,
      Offset.zero - type.anchor & type.size,
      brightness: brightness,
      visibleHeight: type.anchor.dy + 1,
    );
    canvas.restore();
  }

  void _paintSmoke(Canvas canvas, Offset? chimney) {
    if (chimney == null) return;
    const puffCount = 7;
    for (var index = 0; index < puffCount; index++) {
      final age = (_seconds * 0.22 + index / puffCount) % 1;
      final drift = Offset(
        20 * age + 2 * sin(index * 2.1 + age * 5),
        -13 * age,
      );
      canvas.drawImageRect(
        art.spark,
        Offset.zero & _imageSize(art.spark),
        Rect.fromCircle(center: chimney + drift, radius: 2.5 + 7 * age),
        Paint()
          ..colorFilter = ColorFilter.mode(
            textDim.withValues(alpha: 0.42 * (1 - age) * min(1, age * 8)),
            BlendMode.modulate,
          ),
      );
    }
  }

  void _paintFoam(Canvas canvas, {required double opacity}) {
    for (var index = 0; index < 5; index++) {
      final wobble = sin(_seconds * 2.1 + index * 1.9);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-15 + index * 7.5 + wobble, 0.8 + 0.4 * wobble),
          width: 10 + 2 * wobble,
          height: 1.3,
        ),
        Paint()
          ..color = letterBlue.withValues(alpha: opacity * 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      );
    }
  }

  /// Spray at the impact, then rising bubbles and spreading rings.
  void _paintSplash(Canvas canvas, double sinking) {
    for (var index = 0; index < 22; index++) {
      final side = (index * 0.618) % 1;
      final delay = 0.5 * ((index * 0.377) % 1);
      final age = (sinking * 1.7 - delay) / 0.8;
      if (age <= 0 || age >= 1) continue;
      final height = (10 + 9 * ((index * 0.71) % 1)) * 4 * age * (1 - age);
      paintGlow(
        canvas,
        art.spark,
        Offset(-20 + side * 34 + (side - 0.5) * 10 * age, -height * 0.7),
        1.6 + 1.4 * (1 - age),
        letterBlue.withValues(alpha: 0.7 * (1 - age)),
      );
    }
    for (var ring = 0; ring < 3; ring++) {
      final age = sinking * 1.5 - ring * 0.22;
      if (age <= 0 || age >= 1) continue;
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(-3, 2),
          width: 14 + 62 * age,
          height: 2 + 8 * age,
        ),
        Paint()
          ..color = letterBlue.withValues(alpha: 0.4 * (1 - age))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      );
    }
  }

  void _paintImage(
    Canvas canvas,
    Image image,
    Rect target, {
    double brightness = 1,
    double? visibleHeight,
  }) {
    final visiblePart = (visibleHeight ?? target.height) / target.height;
    final source = _imageSize(image);
    final shade = (255 * brightness).round();
    canvas.drawImageRect(
      image,
      Offset.zero & Size(source.width, source.height * visiblePart),
      target.topLeft & Size(target.width, target.height * visiblePart),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.mode(
          Color.fromARGB(255, shade, shade, shade),
          BlendMode.modulate,
        ),
    );
  }

  Size _imageSize(Image image) =>
      Size(image.width.toDouble(), image.height.toDouble());

  @override
  bool shouldRepaint(HarbourPainter oldDelegate) =>
      beam != oldDelegate.beam ||
      fleet != oldDelegate.fleet ||
      frame != oldDelegate.frame;
}
