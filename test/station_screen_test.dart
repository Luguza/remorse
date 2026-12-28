import 'package:dahdit/main.dart';
import 'package:dahdit/morse/morse_timing.dart';
import 'package:dahdit/output/key_output.dart';
import 'package:dahdit/output/output_switchboard.dart';
import 'package:dahdit/scene/scene_art.dart';
import 'package:dahdit/station/key_area.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingOutput implements KeyOutput {
  bool isActive = false;

  @override
  void start() => isActive = true;

  @override
  void stop() => isActive = false;
}

late SceneArt _art;

MorseApp _appWith({KeyOutput? sound, KeyOutput? light}) => MorseApp(
  art: _art,
  switchboard: OutputSwitchboard({
    OutputKind.sound: sound ?? _RecordingOutput(),
    OutputKind.vibration: _RecordingOutput(),
    OutputKind.light: light ?? _RecordingOutput(),
  }),
);

void main() {
  setUpAll(() async => _art = await SceneArt.load());

  testWidgets('the buttons switch outputs on and off', (tester) async {
    final sound = _RecordingOutput();
    final light = _RecordingOutput();
    await tester.pumpWidget(_appWith(sound: sound, light: light));

    await tester.tap(find.byTooltip('Sound is on'));
    await tester.tap(find.byTooltip('Light is off'));
    await tester.pump();
    expect(find.byTooltip('Sound is off'), findsOneWidget);

    final touch = await tester.startGesture(
      tester.getCenter(find.byType(KeyArea)),
    );
    expect(sound.isActive, isFalse);
    expect(light.isActive, isTrue);
    await touch.up();
    expect(light.isActive, isFalse);
    await tester.pump(letterPause);
    await tester.pump(remainingWordPause);
  });

  testWidgets('touch keys a letter and sounds only while held', (tester) async {
    final sound = _RecordingOutput();
    await tester.pumpWidget(_appWith(sound: sound));

    final touch = await tester.startGesture(
      tester.getCenter(find.byType(KeyArea)),
    );
    expect(sound.isActive, isTrue);
    await tester.pump(dashThreshold);
    await touch.up();
    expect(sound.isActive, isFalse);

    await tester.pump(letterPause);
    await tester.pump();
    expect(find.text('T'), findsOneWidget);
    await tester.pump(remainingWordPause);
  });

  testWidgets('space bar still keys after a button was clicked', (
    tester,
  ) async {
    await tester.pumpWidget(_appWith());
    await tester.tap(find.byTooltip('Sound is on'));
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump(letterPause);
    await tester.pump();
    expect(find.text('E'), findsOneWidget);
    await tester.pump(remainingWordPause);
  });

  testWidgets('practice mode opens', (tester) async {
    await tester.pumpWidget(_appWith());
    await tester.tap(find.text('PRACTICE'));
    await tester.pump();
    expect(find.text('Key the letter'), findsOneWidget);
  });
}
