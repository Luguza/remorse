import 'dart:ui';

import 'package:flutter/foundation.dart';

// The layout of the sheet; must match art/bake_surf.py.
const _frameSize = Size(44, 26);
const _waterlineInFrame = Offset(22, 20);
const _pixelsPerUnit = 5.0;
const _framesPerWave = 40;
const _waveVariants = 3;
const _sheetColumns = 8;

/// Slower than the 3.2 seconds that were baked, for a calm sea.
const _waveSeconds = 4.2;

/// A place where the sea breaks on rock, with its own rhythm.
@immutable
class Breaker {
  const Breaker(
    this.waterline, {
    required this.scale,
    required this.period,
    required this.start,
  }) : assert(period >= _waveSeconds, 'a wave must end before the next one');

  final Offset waterline;
  final double scale;

  /// Seconds from one wave to the next.
  final double period;

  /// Seconds by which the first wave is ahead.
  final double start;
}

/// The dock is left out: waves there would hide the dinghy.
const breakers = [
  Breaker(Offset(152, 502.2), scale: 0.62, period: 13.0, start: 1.5),
  Breaker(Offset(194, 501.7), scale: 0.50, period: 17.0, start: 9.0),
  Breaker(Offset(238, 502), scale: 0.58, period: 15.0, start: 5.0),
  Breaker(Offset(76, 516.5), scale: 0.55, period: 14.0, start: 12.0),
];

/// Paints the waves that break on the island and the boulder.
void paintSurf(Canvas canvas, Image sheet, double seconds) {
  // Frames add up inside the layer, so that a crossfade does not flicker.
  canvas.saveLayer(_surfBounds, Paint());
  for (final (index, breaker) in breakers.indexed) {
    final elapsed = seconds + breaker.start;
    final waveNumber = elapsed ~/ breaker.period;
    final frame = (elapsed % breaker.period) / _waveSeconds * _framesPerWave;
    final variant = (waveNumber + index) % _waveVariants;
    final isMirrored = (waveNumber + index) % 2 == 1;

    canvas.save();
    canvas.translate(breaker.waterline.dx, breaker.waterline.dy);
    canvas.scale(isMirrored ? -breaker.scale : breaker.scale, breaker.scale);
    final current = frame.floor();
    final progress = frame - current;
    _paintFrame(canvas, sheet, variant, current, opacity: 1 - progress);
    _paintFrame(canvas, sheet, variant, current + 1, opacity: progress);
    canvas.restore();
  }
  canvas.restore();
}

final _surfBounds = breakers
    .map(
      (breaker) =>
          breaker.waterline - _waterlineInFrame * breaker.scale &
          _frameSize * breaker.scale,
    )
    .reduce((bounds, frame) => bounds.expandToInclude(frame));

void _paintFrame(
  Canvas canvas,
  Image sheet,
  int variant,
  int frame, {
  required double opacity,
}) {
  if (frame >= _framesPerWave) return;
  final index = variant * _framesPerWave + frame;
  final sourceSize = _frameSize * _pixelsPerUnit;
  canvas.drawImageRect(
    sheet,
    Offset(
          index % _sheetColumns * sourceSize.width,
          (index ~/ _sheetColumns) * sourceSize.height,
        ) &
        sourceSize,
    Offset.zero - _waterlineInFrame & _frameSize,
    Paint()
      ..color = Color.fromRGBO(0, 0, 0, opacity)
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.low,
  );
}
