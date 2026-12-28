import 'package:vibration/vibration.dart';

import 'key_output.dart';

/// Longer than any real press; the release ends the vibration.
const _longestPress = Duration(minutes: 1);

class VibrationOutput implements KeyOutput {
  @override
  Future<void> start() =>
      Vibration.vibrate(duration: _longestPress.inMilliseconds);

  @override
  Future<void> stop() => Vibration.cancel();
}
