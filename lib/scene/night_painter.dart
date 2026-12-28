import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'beam.dart';
import 'constellation.dart';
import 'fireworks.dart';
import 'fleet.dart';
import 'passing_ships.dart';
import 'scene_art.dart';
import 'scene_frame.dart';

/// Must match the length of `uLights` in the shader.
const _lightCount = 6;

const _dockLantern = (waterline: Offset(298, 506), strength: 0.45, width: 3.0);

typedef _WaterLight = ({Offset waterline, double strength, double width});

/// Paints the sky, the beam and the sea with the night shader.
class NightPainter extends CustomPainter {
  NightPainter({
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

  @override
  void paint(Canvas canvas, Size size) {
    final (burst, burstColor) = _brightestBurst();
    final uniforms = [
      size.width,
      size.height,
      frame.origin.dx,
      frame.origin.dy,
      frame.scale,
      clock.value,
      lampPosition.dx,
      lampPosition.dy,
      horizonHeight,
      shoreHeight,
      beam.angle,
      beam.strength,
      art.sky.width.toDouble(),
      art.sky.height.toDouble(),
      ...burst,
      burstColor.r,
      burstColor.g,
      burstColor.b,
      1.0,
      for (final light in _waterLights()) ...[
        light.waterline.dx,
        light.waterline.dy,
        light.strength,
        light.width,
      ],
    ];
    final shader = art.nightShader;
    for (final (index, value) in uniforms.indexed) {
      shader.setFloat(index, value);
    }
    shader.setImageSampler(0, art.sky);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  (List<double>, Color) _brightestBurst() {
    Firework? brightest;
    var brightness = 0.0;
    for (final firework in fleet?.activeFireworks ?? <Firework>[]) {
      final candidate = firework.brightnessAt(clock.value);
      if (candidate > brightness) {
        brightest = firework;
        brightness = candidate;
      }
    }
    if (brightest == null) return ([0, 0, 0, 0], const Color(0xFF000000));
    final position = brightest.burstPosition(frame.visibleScene);
    return ([position.dx, position.dy, brightness, 0], brightest.tint);
  }

  List<_WaterLight> _waterLights() {
    final visible = frame.visibleScene;
    final lights = <_WaterLight>[
      _dockLantern,
      for (final ship in fleet?.visibleShips(visible) ?? <ShipPose>[])
        (
          waterline: ship.waterline,
          strength:
              (1 - ship.sinking) * (1 - ship.sinking) +
              (ship.isSignalling ? 1.6 : 0),
          width: 9,
        ),
      for (final ship in passingShips) ?_passingLight(ship, visible),
    ];
    const noLight = (waterline: Offset.zero, strength: 0.0, width: 1.0);
    return [
      ...lights,
      ...List.filled(_lightCount, noLight),
    ].take(_lightCount).toList();
  }

  /// The light of the visible part of [ship], or null behind a rock.
  _WaterLight? _passingLight(PassingShip ship, Rect visible) {
    final hull = ship.visibleHullAt(clock.value, visible, const [
      islandSpan,
      boulderSpan,
    ]);
    if (hull == null) return null;
    final visiblePart = (hull.right - hull.left) / ship.hullLength;
    return (
      waterline: Offset(
        (hull.left + hull.right) / 2,
        ship.waterlineAt(clock.value, visible).dy,
      ),
      strength: 0.7 * visiblePart,
      width: 9 * ship.scale * visiblePart,
    );
  }

  @override
  bool shouldRepaint(NightPainter oldDelegate) =>
      beam != oldDelegate.beam ||
      fleet != oldDelegate.fleet ||
      frame != oldDelegate.frame;
}
