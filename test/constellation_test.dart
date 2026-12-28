import 'package:dahdit/morse/morse_alphabet.dart';
import 'package:dahdit/scene/constellation.dart';
import 'package:flutter_test/flutter_test.dart';

double _lineLength(String code) =>
    (starPosition(code) - starPosition(previousCode(code))).distance;

void main() {
  test('every dash is clearly longer than every dot', () {
    final dots = letterByCode.keys.where((code) => code.endsWith(dot));
    final dashes = letterByCode.keys.where((code) => code.endsWith(dash));
    final longestDot = dots.map(_lineLength).reduce((a, b) => a > b ? a : b);
    for (final code in dashes) {
      expect(_lineLength(code), greaterThan(1.5 * longestDot));
    }
  });

  test('every letter is inside the scene', () {
    for (final code in letterByCode.keys) {
      expect((Offset.zero & sceneSize).contains(starPosition(code)), isTrue);
    }
  });
}
