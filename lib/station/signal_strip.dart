import 'package:material_ui/material_ui.dart';

import '../morse/morse_alphabet.dart';
import '../palette.dart';

const _dotLength = 6.0;
const _dashLength = 3 * _dotLength;
const _letterGap = 2 * _dotLength;

/// Shows codes as dots and dashes and keeps the newest one in view.
class SignalStrip extends StatelessWidget {
  const SignalStrip({super.key, required this.codes});

  final List<String> codes;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        children: [
          for (final code in codes) ...[
            for (final signal in code.split('')) _SignalMark(signal: signal),
            const SizedBox(width: _letterGap),
          ],
        ],
      ),
    );
  }
}

class _SignalMark extends StatelessWidget {
  const _SignalMark({required this.signal});

  final String signal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: signal == dash ? _dashLength : _dotLength,
      height: _dotLength,
      margin: const EdgeInsets.only(right: _dotLength),
      decoration: BoxDecoration(
        color: lampLight,
        borderRadius: BorderRadius.circular(_dotLength / 2),
      ),
    );
  }
}
