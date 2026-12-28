import 'package:material_ui/material_ui.dart';

import '../morse/morse_alphabet.dart';
import '../palette.dart';
import 'signal_strip.dart';
import 'text_tab.dart';
import 'title_card.dart';

const _titleFade = Duration(milliseconds: 400);

/// The decoded message of the free mode, with its signals below.
class MessagePanel extends StatelessWidget {
  const MessagePanel({
    super.key,
    required this.message,
    required this.keyedCode,
    required this.onClear,
  });

  final String message;
  final String keyedCode;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final sentCodes = message.split('').map((letter) => codeByLetter[letter]);
    final isUntouched = message.isEmpty && keyedCode.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 64,
          child: AnimatedSwitcher(
            duration: _titleFade,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topLeft,
              children: [...previous, ?current],
            ),
            child: isUntouched
                ? const TitleCard()
                : _MessageText(message: message),
          ),
        ),
        SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: isUntouched
                      ? const Text(
                          'Tap anywhere for a dot, hold for a dash.',
                          style: TextStyle(color: textDim),
                        )
                      : SignalStrip(codes: [...sentCodes.nonNulls, keyedCode]),
                ),
              ),
              if (message.isNotEmpty) TextTab(label: 'Clear', onTap: onClear),
            ],
          ),
        ),
      ],
    );
  }
}

/// One line that keeps the newest letters in view.
class _MessageText extends StatelessWidget {
  const _MessageText({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 52,
          height: 1.1,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
