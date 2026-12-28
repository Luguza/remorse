import 'package:flutter_soloud/flutter_soloud.dart';

/// The audio engine, which starts when it is first needed.
final Future<SoLoud> soundEngine = _startEngine();

Future<SoLoud> _startEngine() async {
  final engine = SoLoud.instance;
  await engine.init();
  return engine;
}
