import 'package:material_ui/material_ui.dart';

import '../app_title.dart';
import '../palette.dart';

const _hiddenWord = 'morse';

/// The game title, with the "morse" in "Remorse" lit like the lamp.
class TitleCard extends StatelessWidget {
  const TitleCard({super.key});

  @override
  Widget build(BuildContext context) {
    final [beforeHiddenWord, afterHiddenWord] = mainTitle.split(_hiddenWord);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: beforeHiddenWord,
              children: [
                const TextSpan(
                  text: _hiddenWord,
                  style: TextStyle(color: lampLight),
                ),
                TextSpan(text: afterHiddenWord),
              ],
            ),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
          ),
          const Text(
            subtitle,
            style: TextStyle(fontSize: 16, color: letterBlue),
          ),
        ],
      ),
    );
  }
}
