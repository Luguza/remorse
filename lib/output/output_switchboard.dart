import 'package:flutter/foundation.dart';

import 'key_output.dart';
import 'light_output.dart';
import 'tone_output.dart';
import 'vibration_output.dart';

enum OutputKind { sound, vibration, light }

/// Passes key presses to the outputs that are switched on.
class OutputSwitchboard extends ChangeNotifier implements KeyOutput {
  OutputSwitchboard(this._outputs);

  /// The vibration and light plugins have no web version.
  factory OutputSwitchboard.forThisPlatform() => OutputSwitchboard({
    OutputKind.sound: ToneOutput(),
    if (!kIsWeb) OutputKind.vibration: VibrationOutput(),
    if (!kIsWeb) OutputKind.light: LightOutput(),
  });

  final Map<OutputKind, KeyOutput> _outputs;
  final Set<OutputKind> _enabledKinds = {
    OutputKind.sound,
    OutputKind.vibration,
  };

  Iterable<OutputKind> get availableKinds => _outputs.keys;

  bool isEnabled(OutputKind kind) => _enabledKinds.contains(kind);

  void toggle(OutputKind kind) {
    if (isEnabled(kind)) {
      _enabledKinds.remove(kind);
      _outputs[kind]!.stop();
    } else {
      _enabledKinds.add(kind);
    }
    notifyListeners();
  }

  @override
  void start() {
    for (final output in _enabledOutputs) {
      output.start();
    }
  }

  @override
  void stop() {
    for (final output in _enabledOutputs) {
      output.stop();
    }
  }

  Iterable<KeyOutput> get _enabledOutputs => _outputs.entries
      .where((entry) => isEnabled(entry.key))
      .map((entry) => entry.value);
}
