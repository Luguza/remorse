import 'package:dahdit/morse/morse_alphabet.dart';
import 'package:dahdit/morse/morse_keyer.dart';
import 'package:dahdit/morse/morse_timing.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

const _dotPress = Duration(milliseconds: 80);
const _dashPress = Duration(milliseconds: 300);
const _signalGap = Duration(milliseconds: 100);

void main() {
  late List<String?> letters;
  late int wordEndCount;
  late MorseKeyer keyer;

  setUp(() {
    letters = [];
    wordEndCount = 0;
    keyer = MorseKeyer(onLetter: letters.add, onWordEnd: () => wordEndCount++);
  });

  void keyCode(FakeAsync time, String code) {
    for (final signal in code.split('')) {
      keyer.press();
      time.elapse(signal == dot ? _dotPress : _dashPress);
      keyer.release();
      time.elapse(_signalGap);
    }
  }

  test('decodes every letter', () {
    fakeAsync((time) {
      for (final code in codeByLetter.values) {
        keyCode(time, code);
        time.elapse(letterPause);
      }
      expect(letters, codeByLetter.keys);
    });
  });

  test('reports an unknown code as null', () {
    fakeAsync((time) {
      keyCode(time, '..--');
      time.elapse(letterPause);
      expect(letters, [null]);
    });
  });

  test('ends the word once after the word pause', () {
    fakeAsync((time) {
      keyCode(time, codeByLetter['E']!);
      time.elapse(letterPause);
      expect(wordEndCount, 0);
      time.elapse(remainingWordPause * 3);
      expect(wordEndCount, 1);
    });
  });

  test('a long hold stays one dash', () {
    fakeAsync((time) {
      keyer.press();
      time.elapse(remainingWordPause);
      expect(keyer.code, dash);
      expect(letters, isEmpty);
      keyer.release();
      time.elapse(letterPause);
      expect(letters, ['T']);
    });
  });
}
