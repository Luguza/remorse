import 'package:material_ui/material_ui.dart';

import '../output/output_switchboard.dart';
import '../palette.dart';

const _iconSize = 24.0;

/// One on/off button per available output.
class OutputButtons extends StatelessWidget {
  const OutputButtons({super.key, required this.switchboard});

  final OutputSwitchboard switchboard;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: switchboard,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final kind in switchboard.availableKinds)
            _OutputButton(
              kind: kind,
              isOn: switchboard.isEnabled(kind),
              onToggle: () => switchboard.toggle(kind),
            ),
        ],
      ),
    );
  }
}

class _OutputButton extends StatelessWidget {
  const _OutputButton({
    required this.kind,
    required this.isOn,
    required this.onToggle,
  });

  final OutputKind kind;
  final bool isOn;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (kind) {
      OutputKind.sound => (Icons.volume_up, 'Sound'),
      OutputKind.vibration => (Icons.vibration, 'Vibration'),
      OutputKind.light => (Icons.flashlight_on, 'Light'),
    };
    return IconButton(
      onPressed: onToggle,
      tooltip: isOn ? '$label is on' : '$label is off',
      icon: CustomPaint(
        foregroundPainter: isOn ? null : _StrikePainter(),
        child: Icon(icon, size: _iconSize, color: isOn ? textWhite : lineBlue),
      ),
    );
  }
}

class _StrikePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset.zero,
      size.bottomRight(Offset.zero),
      Paint()
        ..color = textDim
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_StrikePainter oldDelegate) => false;
}
