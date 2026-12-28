import 'dart:math';

import 'package:flutter/foundation.dart';

import '../morse/morse_alphabet.dart';
import 'practice_words.dart';

enum PracticeLevel {
  letters('Letters'),
  words('Words');

  const PracticeLevel(this.label);

  final String label;
}

enum PracticeResult { mistake, solved, milestone }

const _streakMilestone = 5;

/// Asks for letters or words and scores the keyed letters.
class PracticeSession extends ChangeNotifier {
  PracticeSession({Random? random}) : _random = random ?? Random() {
    _nextTarget();
  }

  final Random _random;

  PracticeLevel _level = PracticeLevel.letters;
  String _target = '';
  int _solvedCount = 0;
  int _streak = 0;
  int _bestStreak = 0;
  bool _isHintVisible = false;
  String _feedback = 'Key the letter';

  PracticeLevel get level => _level;
  String get target => _target;

  /// Number of letters at the start of [target] that are already keyed.
  int get solvedCount => _solvedCount;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  String get feedback => _feedback;
  String get expectedLetter => _target[_solvedCount];

  /// Code to show for the expected letter; empty while the hint is hidden.
  String get hintCode => _isHintVisible ? codeByLetter[expectedLetter]! : '';

  void changeLevel(PracticeLevel level) {
    _level = level;
    _isHintVisible = false;
    _feedback = level == PracticeLevel.letters
        ? 'Key the letter'
        : 'Key the word';
    _nextTarget();
    notifyListeners();
  }

  void showHint() {
    _isHintVisible = true;
    notifyListeners();
  }

  PracticeResult submit(String? letter) {
    final result = letter == expectedLetter
        ? _acceptLetter()
        : _rejectLetter(letter);
    notifyListeners();
    return result;
  }

  /// A finished word or every fifth letter in a row is a milestone.
  PracticeResult _acceptLetter() {
    _feedback = 'Correct: $expectedLetter';
    final extendsStreak = !_isHintVisible;
    if (extendsStreak) _streak++;
    _bestStreak = max(_bestStreak, _streak);
    _isHintVisible = false;
    _solvedCount++;
    final isTargetSolved = _solvedCount == _target.length;
    if (isTargetSolved) _nextTarget();

    final isMilestone = switch (_level) {
      PracticeLevel.words => isTargetSolved,
      PracticeLevel.letters => extendsStreak && _streak % _streakMilestone == 0,
    };
    return isMilestone ? PracticeResult.milestone : PracticeResult.solved;
  }

  PracticeResult _rejectLetter(String? letter) {
    _feedback = letter == null
        ? 'No letter has that code'
        : 'You keyed $letter';
    _streak = 0;
    _isHintVisible = true;
    return PracticeResult.mistake;
  }

  void _nextTarget() {
    final targets = _level == PracticeLevel.letters
        ? codeByLetter.keys
        : practiceWords;
    final newTargets = targets.where((target) => target != _target).toList();
    _target = newTargets[_random.nextInt(newTargets.length)];
    _solvedCount = 0;
  }
}
