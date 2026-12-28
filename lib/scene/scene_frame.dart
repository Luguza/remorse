import 'dart:math';
import 'dart:ui';

import 'constellation.dart';

/// Fits the scene to the bottom of the screen, below [topInset].
class SceneFrame {
  SceneFrame(Size screen, {required double topInset})
    : scale = min(
        screen.width / sceneSize.width,
        (screen.height - topInset) / sceneSize.height,
      ),
      _screen = screen,
      _topInset = topInset;

  final Size _screen;
  final double _topInset;
  final double scale;

  Offset get origin => Offset(
    (_screen.width - sceneSize.width * scale) / 2,
    _screen.height - sceneSize.height * scale,
  );

  Offset toScreen(Offset scenePosition) => origin + scenePosition * scale;

  /// The part of the scene plane that the screen shows.
  Rect get visibleScene => (-origin / scale) & (_screen / scale);

  /// The sky between the controls and the letters.
  Rect get openSky {
    final visible = visibleScene;
    final top = visible.top + _topInset / scale;
    return Rect.fromLTRB(60, top, sceneSize.width - 60, max(top, 0) + 30);
  }

  /// Makes the canvas use scene positions.
  void applyTo(Canvas canvas) {
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
  }

  @override
  bool operator ==(Object other) =>
      other is SceneFrame && other.scale == scale && other._screen == _screen;

  @override
  int get hashCode => Object.hash(scale, _screen);
}
