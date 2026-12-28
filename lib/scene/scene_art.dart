import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../palette.dart';
import 'ship_type.dart';

const _sparkSize = 64;

/// The images and the shader of the scene.
class SceneArt {
  SceneArt._({
    required this.nightShader,
    required this.sky,
    required this.lighthouse,
    required this.boulder,
    required this.surf,
    required this.ships,
    required this.spark,
  });

  final ui.FragmentShader nightShader;
  final ui.Image sky;
  final ui.Image lighthouse;
  final ui.Image boulder;

  /// Frames of breaking waves, played by `paintSurf`.
  final ui.Image surf;
  final Map<ShipType, ui.Image> ships;

  /// A soft white glow that is tinted when it is painted.
  final ui.Image spark;

  static Future<SceneArt> load() async {
    final night = await ui.FragmentProgram.fromAsset('shaders/night.frag');
    return SceneArt._(
      nightShader: night.fragmentShader(),
      sky: await _loadImage('assets/scene/sky.webp'),
      lighthouse: await _loadImage('assets/scene/lighthouse.png'),
      boulder: await _loadImage('assets/scene/boulder.png'),
      surf: await _loadImage('assets/scene/surf.webp'),
      ships: {
        for (final type in ShipType.values) type: await _loadImage(type.asset),
      },
      spark: await _paintSpark(),
    );
  }
}

Future<ui.Image> _loadImage(String asset) async {
  final data = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  return (await codec.getNextFrame()).image;
}

Future<ui.Image> _paintSpark() {
  const centre = ui.Offset(_sparkSize / 2, _sparkSize / 2);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawCircle(
    centre,
    _sparkSize / 2,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        centre,
        _sparkSize / 2,
        [
          starWhite,
          starWhite.withValues(alpha: 0.55),
          starWhite.withValues(alpha: 0.12),
          starWhite.withValues(alpha: 0),
        ],
        [0, 0.16, 0.45, 1],
      ),
  );
  return recorder.endRecording().toImage(_sparkSize, _sparkSize);
}

/// Paints a tinted glow that adds light to what is below it.
void paintGlow(
  ui.Canvas canvas,
  ui.Image spark,
  ui.Offset centre,
  double radius,
  ui.Color color,
) {
  canvas.drawImageRect(
    spark,
    ui.Offset.zero & ui.Size(spark.width.toDouble(), spark.height.toDouble()),
    ui.Rect.fromCircle(center: centre, radius: radius),
    ui.Paint()
      ..colorFilter = ui.ColorFilter.mode(color, ui.BlendMode.modulate)
      ..blendMode = ui.BlendMode.plus
      ..filterQuality = ui.FilterQuality.low,
  );
}
