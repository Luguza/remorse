import 'dart:async';

import 'package:flutter/foundation.dart';

import 'morse_alphabet.dart';
import 'morse_timing.dart';

/// What the keyer waits for, and for how long.
enum KeyPhase {
  idle(Duration.zero),
  holding(dashThreshold),
  betweenSignals(letterPause),
  betweenLetters(remainingWordPause);

  const KeyPhase(this.duration);

  final Duration duration;
}

/// Turns key presses and pauses into Morse letters.
class MorseKeyer extends ChangeNotifier {
  MorseKeyer({required this.onLetter, required this.onWordEnd});

  /// Receives the finished letter, or null if no letter has the keyed code.
  final void Function(String? letter) onLetter;
  final VoidCallback onWordEnd;

  String _code = '';
  KeyPhase _phase = KeyPhase.idle;
  Timer? _timer;

  /// Dots and dashes of the letter in progress, including the current press.
  String get code => _code;
  KeyPhase get phase => _phase;
  bool get isPressed => _phase == KeyPhase.holding;

  void press() {
    if (isPressed) return;
    _code += dot;
    _enter(KeyPhase.holding, onElapsed: _lengthenDotToDash);
  }

  void release() {
    if (!isPressed) return;
    _enter(KeyPhase.betweenSignals, onElapsed: _finishLetter);
  }

  void reset() {
    _code = '';
    _enterIdle();
  }

  void _lengthenDotToDash() {
    _code = _code.substring(0, _code.length - 1) + dash;
    notifyListeners();
  }

  void _finishLetter() {
    final letter = letterByCode[_code];
    _code = '';
    _enter(KeyPhase.betweenLetters, onElapsed: _finishWord);
    onLetter(letter);
  }

  void _finishWord() {
    _enterIdle();
    onWordEnd();
  }

  void _enter(KeyPhase phase, {required VoidCallback onElapsed}) {
    _timer?.cancel();
    _timer = Timer(phase.duration, onElapsed);
    _phase = phase;
    notifyListeners();
  }

  void _enterIdle() {
    _timer?.cancel();
    _phase = KeyPhase.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
