import 'package:dahdit/main.dart';
import 'package:dahdit/morse/morse_alphabet.dart';
import 'package:dahdit/morse/morse_timing.dart';
import 'package:dahdit/output/key_output.dart';
import 'package:dahdit/output/output_switchboard.dart';
import 'package:dahdit/scene/scene_art.dart';
import 'package:dahdit/station/key_area.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _phoneSize = Size(412, 890);
const _pixelRatio = 2.0;
const _dotPress = Duration(milliseconds: 50);

const _fontAssetsByFamily = {
  'IBMPlexMono': [
    'assets/fonts/IBMPlexMono-Regular.ttf',
    'assets/fonts/IBMPlexMono-SemiBold.ttf',
  ],
  'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
};

class _NoOutput implements KeyOutput {
  @override
  void start() {}

  @override
  void stop() {}
}

Future<void> _loadFonts() async {
  for (final MapEntry(key: family, value: assets)
      in _fontAssetsByFamily.entries) {
    final loader = FontLoader(family);
    assets.map(rootBundle.load).forEach(loader.addFont);
    await loader.load();
  }
}

Future<void> _keyLetter(WidgetTester tester, String letter) async {
  final keyCentre = tester.getCenter(find.byType(KeyArea));
  for (final signal in codeByLetter[letter]!.split('')) {
    final touch = await tester.startGesture(keyCentre);
    await tester.pump(signal == dash ? dashThreshold : _dotPress);
    await touch.up();
  }
}

/// Run with `flutter test --update-goldens` to refresh the image.
void main() {
  setUpAll(_loadFonts);

  testWidgets('preview image shows the current design', (tester) async {
    tester.view.physicalSize = _phoneSize * _pixelRatio;
    tester.view.devicePixelRatio = _pixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MorseApp(
        art: await tester.runAsync(SceneArt.load) as SceneArt,
        switchboard: OutputSwitchboard({
          for (final kind in OutputKind.values) kind: _NoOutput(),
        }),
      ),
    );

    for (final letter in ['H', 'E', 'L']) {
      await _keyLetter(tester, letter);
      await tester.pump(letterPause);
    }
    await _keyLetter(tester, 'P');
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byType(MorseApp),
      matchesGoldenFile('../preview/free_mode.png'),
    );
    await tester.pump(letterPause);
    await tester.pump(remainingWordPause);
  });
}
