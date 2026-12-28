import 'dart:ui';

import 'package:dahdit/morse/morse_alphabet.dart';
import 'package:dahdit/scene/constellation.dart';
import 'package:flutter_test/flutter_test.dart';

double _lineLength(String code) =>
    (starPosition(code) - starPosition(previousCode(code))).distance;

/// Positive when [point] lies on one side of the line, negative on the other.
double _side(Offset start, Offset end, Offset point) =>
    (end.dx - start.dx) * (point.dy - start.dy) -
    (end.dy - start.dy) * (point.dx - start.dx);

bool _cross(String first, String second) {
  final (a, b) = (starPosition(previousCode(first)), starPosition(first));
  final (c, d) = (starPosition(previousCode(second)), starPosition(second));
  return _side(a, b, c) * _side(a, b, d) < 0 &&
      _side(c, d, a) * _side(c, d, b) < 0;
}

void main() {
  test('every dash is clearly longer than every dot', () {
    final dots = letterByCode.keys.where((code) => code.endsWith(dot));
    final dashes = letterByCode.keys.where((code) => code.endsWith(dash));
    final longestDot = dots.map(_lineLength).reduce((a, b) => a > b ? a : b);
    for (final code in dashes) {
      expect(_lineLength(code), greaterThan(1.5 * longestDot));
    }
  });

  test('no two connections cross', () {
    final codes = letterByCode.keys.toList();
    for (final first in codes) {
      for (final second in codes.skip(codes.indexOf(first) + 1)) {
        final shareStar =
            previousCode(first) == previousCode(second) ||
            previousCode(first) == second ||
            previousCode(second) == first;
        if (!shareStar) expect(_cross(first, second), isFalse);
      }
    }
  });

  test('every letter is inside the sky', () {
    for (final code in letterByCode.keys) {
      final sky = Offset.zero & const Size(sceneWidth, horizonHeight);
      expect(sky.contains(starPosition(code)), isTrue);
    }
  });
}
