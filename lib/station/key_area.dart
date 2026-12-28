import 'package:material_ui/material_ui.dart';

/// The invisible Morse key: every touch inside it is a press.
class KeyArea extends StatelessWidget {
  const KeyArea({super.key, required this.onPress, required this.onRelease});

  final VoidCallback onPress;
  final VoidCallback onRelease;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onPress(),
      onPointerUp: (_) => onRelease(),
      onPointerCancel: (_) => onRelease(),
      child: const SizedBox.expand(),
    );
  }
}
