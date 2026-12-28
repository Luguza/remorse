import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../morse/morse_alphabet.dart';
import '../morse/morse_keyer.dart';
import '../palette.dart';
import 'constellation.dart';
import 'scene_art.dart';
import 'scene_frame.dart';

const _gapAroundLetter = 13.0;
const _signalThickness = 7.0;
const _dashMarkLength = 42.0;
const _letterRingRadius = 20.0;
const _lampRingRadius = 27.0;

enum _StarState { resting, faded, reachable, lit }

/// Paints the letters and lines, the keyed path and the running timer.
class ConstellationPainter extends CustomPainter {
  ConstellationPainter({
    required this.spark,
    required this.frame,
    required this.keyedCode,
    required this.hintCode,
    required this.phase,
    required this.phaseProgress,
    required this.showsWordTimer,
  }) : super(repaint: phaseProgress);

  final ui.Image spark;
  final SceneFrame frame;
  final String keyedCode;
  final String hintCode;
  final KeyPhase phase;
  final Animation<double> phaseProgress;
  final bool showsWordTimer;

  @override
  void paint(Canvas canvas, Size size) {
    frame.applyTo(canvas);
    for (final code in letterByCode.keys) {
      _paintConnection(canvas, code, _stateOf(code));
    }
    for (final code in letterByCode.keys) {
      _paintLetter(canvas, code, _stateOf(code));
    }
    _paintTimer(canvas);
    _paintLegend(canvas, 'HOLD', const Offset(84, 500), isDash: true);
    _paintLegend(canvas, 'TAP', const Offset(328, 500), isDash: false);
  }

  void _paintLegend(
    Canvas canvas,
    String action,
    Offset centre, {
    required bool isDash,
  }) {
    _paintSignal(
      canvas,
      centre,
      0,
      isDash: isDash,
      color: textWhite,
      glowColor: textWhite,
      glow: 0.3,
    );
    _paintText(canvas, action, centre + const Offset(0, 18), 13, letterBlue);
  }

  _StarState _stateOf(String code) {
    if (keyedCode.startsWith(code)) return _StarState.lit;
    if (hintCode.isNotEmpty) {
      return hintCode.startsWith(code)
          ? _StarState.reachable
          : _StarState.faded;
    }
    if (keyedCode.isEmpty) return _StarState.resting;
    return code.startsWith(keyedCode) ? _StarState.reachable : _StarState.faded;
  }

  /// A faint thread that carries its signal: a glowing orb or a light streak.
  void _paintConnection(Canvas canvas, String code, _StarState state) {
    final from = starPosition(previousCode(code));
    final to = starPosition(code);
    final direction = (to - from) / (to - from).distance;
    final gapAtStart = code.length == 1 ? _lampRingRadius : _gapAroundLetter;
    final start = from + direction * gapAtStart;
    final end = to - direction * _gapAroundLetter;
    final (threadColor, signalColor, glow) = switch (state) {
      _StarState.resting => (letterBlue, letterBlue, 0.4),
      _StarState.faded => (lineFaint, lineBlue, 0.0),
      _StarState.reachable => (starWhite, starWhite, 0.45),
      _StarState.lit => (lampLight, lampCore, 1.0),
    };

    _paintThread(canvas, start, end, threadColor);
    if (state == _StarState.lit) {
      final lightEnd = Offset.lerp(start, end, _litFraction(code))!;
      canvas.drawLine(
        start,
        lightEnd,
        _linePaint(lampLight, 5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawLine(start, lightEnd, _linePaint(lampCore, 1.6));
      paintGlow(canvas, spark, lightEnd, 11, lampLight);
    }
    _paintSignal(
      canvas,
      (start + end) / 2,
      (end - start).direction,
      isDash: code.endsWith(dash),
      color: signalColor,
      glowColor: state == _StarState.lit ? lampLight : signalColor,
      glow: glow,
    );
  }

  /// A line that is thin at its ends, like a thread of light.
  void _paintThread(Canvas canvas, Offset start, Offset end, Color color) {
    canvas.drawLine(
      start,
      end,
      Paint()
        ..strokeWidth = 1.3
        ..shader = ui.Gradient.linear(
          start,
          end,
          [
            color.withValues(alpha: 0.35),
            color.withValues(alpha: 0.8),
            color.withValues(alpha: 0.35),
          ],
          [0, 0.5, 1],
        ),
    );
  }

  void _paintSignal(
    Canvas canvas,
    Offset centre,
    double angle, {
    required bool isDash,
    required Color color,
    required Color glowColor,
    required double glow,
  }) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(angle);
    if (isDash) {
      const tip = Offset((_dashMarkLength - _signalThickness) / 2, 0);
      if (glow > 0) {
        canvas.drawLine(
          -tip,
          tip,
          _linePaint(glowColor.withValues(alpha: glow), _signalThickness + 3)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawLine(-tip, tip, _linePaint(color, _signalThickness));
    } else {
      if (glow > 0) {
        paintGlow(
          canvas,
          spark,
          Offset.zero,
          13 + 8 * glow,
          glowColor.withValues(alpha: min(1, glow + 0.2)),
        );
      }
      canvas.drawCircle(Offset.zero, 4.5, Paint()..color = color);
    }
    canvas.restore();
  }

  /// The light travels along a new dot until the press becomes a dash.
  double _litFraction(String code) {
    final isNewDot =
        phase == KeyPhase.holding && code == keyedCode && code.endsWith(dot);
    return isNewDot ? phaseProgress.value : 1;
  }

  void _paintLetter(Canvas canvas, String code, _StarState state) {
    final (color, fontSize) = switch (state) {
      _StarState.resting => (textWhite, 21.0),
      _StarState.faded => (textDim, 21.0),
      _StarState.reachable => (starWhite, 25.0),
      _StarState.lit => (lampLight, 25.0),
    };
    _paintText(
      canvas,
      letterByCode[code]!,
      starPosition(code),
      fontSize,
      color,
      hasGlow: state == _StarState.lit,
    );
  }

  void _paintText(
    Canvas canvas,
    String content,
    Offset centre,
    double fontSize,
    Color color, {
    bool hasGlow = false,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: content,
        style: TextStyle(
          fontFamily: appFontFamily,
          fontWeight: FontWeight.w600,
          fontSize: fontSize,
          height: 1,
          color: color,
          shadows: [if (hasGlow) Shadow(color: color, blurRadius: 16)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, centre - text.size.center(Offset.zero));
    text.dispose();
  }

  void _paintTimer(Canvas canvas) {
    switch (phase) {
      case KeyPhase.betweenSignals:
        final reachedStar = starPosition(lastKnownCode(keyedCode));
        _paintDrainingRing(canvas, reachedStar, _letterRingRadius, 2.5);
      case KeyPhase.betweenLetters when showsWordTimer:
        _paintDrainingRing(canvas, lampPosition, _lampRingRadius, 1.5);
      default:
        break;
    }
  }

  void _paintDrainingRing(
    Canvas canvas,
    Offset centre,
    double radius,
    double strokeWidth,
  ) {
    final area = Rect.fromCircle(center: centre, radius: radius);
    final sweep = 2 * pi * (1 - phaseProgress.value);
    canvas.drawArc(
      area,
      -pi / 2,
      sweep,
      false,
      _linePaint(lampLight.withValues(alpha: 0.7), strokeWidth + 3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawArc(
      area,
      -pi / 2,
      sweep,
      false,
      _linePaint(lampCore, strokeWidth * 0.8),
    );
    final head = Offset.fromDirection(-pi / 2 + sweep, radius);
    paintGlow(canvas, spark, centre + head, 9, lampLight);
  }

  Paint _linePaint(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  @override
  bool shouldRepaint(ConstellationPainter oldDelegate) =>
      keyedCode != oldDelegate.keyedCode ||
      hintCode != oldDelegate.hintCode ||
      phase != oldDelegate.phase ||
      showsWordTimer != oldDelegate.showsWordTimer ||
      frame != oldDelegate.frame;
}
