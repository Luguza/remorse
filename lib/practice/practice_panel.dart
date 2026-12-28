import 'package:material_ui/material_ui.dart';

import '../palette.dart';
import '../station/text_tab.dart';
import 'practice_session.dart';

class PracticePanel extends StatelessWidget {
  const PracticePanel({super.key, required this.session});

  final PracticeSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => Column(
        children: [
          Row(
            children: [
              for (final level in PracticeLevel.values)
                TextTab(
                  label: level.label,
                  isSelected: level == session.level,
                  onTap: () => session.changeLevel(level),
                ),
              const Spacer(),
              TextTab(label: 'Show code', onTap: session.showHint),
            ],
          ),
          _TargetText(target: session.target, solvedCount: session.solvedCount),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(session.feedback),
              Text(
                'Streak ${session.streak}, best ${session.bestStreak}',
                style: const TextStyle(color: textDim),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TargetText extends StatelessWidget {
  const _TargetText({required this.target, required this.solvedCount});

  final String target;
  final int solvedCount;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: target.substring(0, solvedCount),
            style: const TextStyle(color: lampLight),
          ),
          TextSpan(text: target[solvedCount]),
          TextSpan(
            text: target.substring(solvedCount + 1),
            style: const TextStyle(color: lineBlue),
          ),
        ],
      ),
      style: const TextStyle(
        fontSize: 46,
        height: 1.1,
        fontWeight: FontWeight.w600,
        letterSpacing: 2,
      ),
    );
  }
}
