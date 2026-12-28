import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'output_switchboard.dart';
import 'sound_engine.dart';

const _seaVolume = 0.30;
const _lullabyVolume = 0.32;
const _openingFade = Duration(seconds: 4);
const _pauseFade = Duration(milliseconds: 400);
const _hiddenStates = {AppLifecycleState.hidden, AppLifecycleState.paused};

/// The sea and a lullaby, heard while the sound is on and the app is visible.
class Ambience {
  Ambience(this._switchboard);

  final OutputSwitchboard _switchboard;
  final List<SoundHandle> _voices = [];
  bool _isAppVisible = !_hiddenStates.contains(
    WidgetsBinding.instance.lifecycleState,
  );

  /// Starts at once, or in a browser at the first touch or key press, because
  /// browsers block audio before that.
  void start() {
    _switchboard.addListener(_update);
    AppLifecycleListener(
      onHide: () => _setAppVisible(false),
      onShow: () => _setAppVisible(true),
    );
    if (kIsWeb) {
      GestureBinding.instance.pointerRouter.addGlobalRoute(_playAtFirstTouch);
      HardwareKeyboard.instance.addHandler(_playAtFirstKey);
    } else {
      _play();
    }
  }

  void _playAtFirstTouch(PointerEvent event) {
    if (event is PointerDownEvent) _playInBrowser();
  }

  bool _playAtFirstKey(KeyEvent event) {
    _playInBrowser();
    return false;
  }

  void _playInBrowser() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_playAtFirstTouch);
    HardwareKeyboard.instance.removeHandler(_playAtFirstKey);
    _play();
  }

  Future<void> _play() async {
    final engine = await soundEngine;
    for (final (asset, volume) in [
      ('assets/scene/sea.wav', _seaVolume),
      ('assets/scene/lullaby.wav', _lullabyVolume),
    ]) {
      final sound = await engine.loadAsset(asset);
      _voices.add(
        engine.play(
          sound,
          volume: volume,
          looping: true,
          fadeIn: _openingFade,
          paused: !_isAudible,
        ),
      );
    }
    _update();
  }

  bool get _isAudible =>
      _isAppVisible && _switchboard.isEnabled(OutputKind.sound);

  void _setAppVisible(bool isVisible) {
    _isAppVisible = isVisible;
    _update();
  }

  void _update() {
    for (final voice in _voices) {
      if (SoLoud.instance.getPause(voice) == _isAudible) {
        SoLoud.instance.setPause(voice, !_isAudible, fade: _pauseFade);
      }
    }
  }
}
