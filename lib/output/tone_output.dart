import 'package:flutter_soloud/flutter_soloud.dart';

import 'key_output.dart';
import 'sound_engine.dart';

const _toneFrequencyHertz = 650.0;
const _toneVolume = 0.5;

/// Short enough to feel instant, long enough to avoid a click.
const _fadeDuration = Duration(milliseconds: 6);

/// Loops a silent sine wave and fades it in while the key is down.
///
/// The wave starts on the first press, because browsers block audio that
/// starts before the user acts.
class ToneOutput implements KeyOutput {
  late final Future<SoundHandle> _voice = _startSilentVoice();

  @override
  Future<void> start() => _fadeTo(_toneVolume);

  @override
  Future<void> stop() => _fadeTo(0);

  Future<void> _fadeTo(double volume) async {
    SoLoud.instance.fadeVolume(await _voice, volume, _fadeDuration);
  }
}

Future<SoundHandle> _startSilentVoice() async {
  final engine = await soundEngine;
  final sineWave = await engine.loadWaveform(WaveForm.sin, false, 1, 0);
  engine.setWaveformFreq(sineWave, _toneFrequencyHertz);
  return engine.play(sineWave, volume: 0, looping: true);
}
