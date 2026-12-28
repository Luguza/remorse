import 'dart:math';
import 'dart:ui';

import 'constellation.dart';

const _smallestSeaHeight = 101.0;
const _largestSeaShare = 0.21;

/// Fits the sky below [topInset]; the sea fills the rest of the screen.
class SceneFrame {
  SceneFrame(Size screen, {required double topInset})
    : scale = min(
        screen.width / sceneWidth,
        (screen.height - topInset) / (horizonHeight + _smallestSeaHeight),
      ),
      _screen = screen,
      _topInset = topInset;

  final Size _screen;
  final double _topInset;
  final double scale;

  Offset get origin {
    final highestHorizon = _screen.height * (1 - _largestSeaShare);
    return Offset(
      (_screen.width - sceneWidth * scale) / 2,
      max(_topInset, highestHorizon - horizonHeight * scale),
    );
  }

  Offset toScreen(Offset scenePosition) => origin + scenePosition * scale;

  /// The part of the scene plane that the screen shows.
  Rect get visibleScene => (-origin / scale) & (_screen / scale);

  /// Makes the canvas use scene positions.
  void applyTo(Canvas canvas) {
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
  }

  @override
  bool operator ==(Object other) =>
      other is SceneFrame &&
      other._screen == _screen &&
      other._topInset == _topInset;

  @override
  int get hashCode => Object.hash(_screen, _topInset);
}
