import 'dart:math';

import 'package:dahdit/morse/morse_alphabet.dart';
import 'package:dahdit/practice/practice_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late PracticeSession session;

  setUp(() => session = PracticeSession(random: Random(1)));

  test('a correct letter extends the streak and changes the target', () {
    final firstTarget = session.target;
    session.submit(session.expectedLetter);
    expect(session.streak, 1);
    expect(session.target, isNot(firstTarget));
  });

  test('a wrong letter resets the streak and shows the code', () {
    session.submit(session.expectedLetter);
    session.submit(null);
    expect(session.streak, 0);
    expect(session.bestStreak, 1);
    expect(session.hintCode, codeByLetter[session.expectedLetter]);
  });

  test('a letter keyed with the hint does not count', () {
    session.showHint();
    session.submit(session.expectedLetter);
    expect(session.streak, 0);
    expect(session.hintCode, isEmpty);
  });

  test('a word advances letter by letter, then changes', () {
    session.changeLevel(PracticeLevel.words);
    final word = session.target;
    for (var position = 0; position < word.length; position++) {
      expect(session.target, word);
      expect(session.solvedCount, position);
      session.submit(word[position]);
    }
    expect(session.target, isNot(word));
  });

  test('every fifth letter in a row is a milestone', () {
    final results = [
      for (var count = 0; count < 5; count++)
        session.submit(session.expectedLetter),
    ];
    expect(results.take(4), everyElement(PracticeResult.solved));
    expect(results.last, PracticeResult.milestone);
  });

  test('only the last letter of a word is a milestone', () {
    session.changeLevel(PracticeLevel.words);
    final results = [
      for (final letter in session.target.split('')) session.submit(letter),
    ];
    expect(results.last, PracticeResult.milestone);
    expect(
      results.take(results.length - 1),
      everyElement(PracticeResult.solved),
    );
  });
}
