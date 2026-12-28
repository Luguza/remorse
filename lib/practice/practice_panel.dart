import 'package:material_ui/material_ui.dart';

import '../palette.dart';
import 'practice_session.dart';

/// The target, which shows its code when tapped, and the score.
class PracticePanel extends StatelessWidget {
  const PracticePanel({super.key, required this.session});

  final PracticeSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => Column(
        children: [
          Tooltip(
            message: 'Show the code',
            child: TextButton(
              onPressed: session.showHint,
              child: _TargetText(
                target: session.target,
                solvedCount: session.solvedCount,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(session.feedback, style: const TextStyle(fontSize: 16)),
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
        color: textWhite,
        fontSize: 60,
        height: 1.1,
        fontWeight: FontWeight.w600,
        letterSpacing: 2,
      ),
    );
  }
}
