import 'package:torch_light/torch_light.dart';

import 'key_output.dart';

class LightOutput implements KeyOutput {
  @override
  Future<void> start() => TorchLight.enableTorch();

  @override
  Future<void> stop() => TorchLight.disableTorch();
}
