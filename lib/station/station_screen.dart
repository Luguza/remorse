import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../morse/morse_alphabet.dart';
import '../morse/morse_keyer.dart';
import '../output/output_switchboard.dart';
import '../practice/practice_panel.dart';
import '../practice/practice_session.dart';
import '../scene/fleet.dart';
import '../scene/lighthouse_scene.dart';
import '../scene/scene_art.dart';
import 'key_area.dart';
import 'message_panel.dart';
import 'output_buttons.dart';
import 'text_tab.dart';

const _widestControls = 520.0;
const _controlsHeight = 168.0;

enum StationMode {
  free('Free', null),
  letters('Letters', PracticeLevel.letters),
  words('Words', PracticeLevel.words);

  const StationMode(this.label, this.practiceLevel);

  final String label;

  /// What to practise, or null when nothing is asked.
  final PracticeLevel? practiceLevel;

  bool get isPractice => practiceLevel != null;
}

/// The one screen of the app: controls on top, the lighthouse scene below.
class StationScreen extends StatefulWidget {
  const StationScreen({
    super.key,
    required this.art,
    required this.switchboard,
  });

  final SceneArt art;
  final OutputSwitchboard switchboard;

  @override
  State<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends State<StationScreen> {
  late final MorseKeyer _keyer = MorseKeyer(
    onLetter: _receiveLetter,
    onWordEnd: _receiveWordEnd,
  );
  final PracticeSession _practice = PracticeSession();
  final ValueNotifier<double> _sceneClock = ValueNotifier(0);
  late final Fleet _fleet = Fleet(clock: _sceneClock);
  late final AppLifecycleListener _lifecycle;

  StationMode _mode = StationMode.free;
  String _message = '';

  @override
  void initState() {
    super.initState();
    // The release event is lost when the app loses focus during a press.
    _lifecycle = AppLifecycleListener(onInactive: _release);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _keyer.dispose();
    _practice.dispose();
    _sceneClock.dispose();
    super.dispose();
  }

  void _press() {
    widget.switchboard.start();
    _keyer.press();
  }

  void _release() {
    widget.switchboard.stop();
    _keyer.release();
  }

  void _receiveLetter(String? letter) {
    if (_mode.isPractice) {
      _practiceLetter(letter);
    } else {
      setState(() => _message += letter ?? '?');
    }
  }

  void _practiceLetter(String? letter) {
    final code = codeByLetter[_practice.expectedLetter]!;
    switch (_practice.submit(letter)) {
      case PracticeResult.mistake:
        _fleet.wreck();
      case PracticeResult.solved:
        _fleet.welcome(code, isMilestone: false);
      case PracticeResult.milestone:
        _fleet.welcome(code, isMilestone: true);
    }
  }

  void _receiveWordEnd() {
    if (!_mode.isPractice) setState(() => _message += ' ');
  }

  void _clearMessage() {
    _keyer.reset();
    setState(() => _message = '');
  }

  void _changeMode(StationMode mode) {
    _keyer.reset();
    final level = mode.practiceLevel;
    if (level != null) _practice.changeLevel(level);
    final isEnteringPractice = mode.isPractice && !_mode.isPractice;
    if (isEnteringPractice) _fleet.startVoyage();
    setState(() => _mode = mode);
  }

  KeyEventResult _handleKeyboard(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) _press();
    if (event is KeyUpEvent) _release();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;
    return Focus(
      autofocus: true,
      onKeyEvent: _handleKeyboard,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            _buildScene(topInset: statusBarHeight + _controlsHeight),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // A focused button would take the space bar from the key.
                  ExcludeFocus(child: _buildControls()),
                  Expanded(
                    child: KeyArea(onPress: _press, onRelease: _release),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScene({required double topInset}) {
    return ListenableBuilder(
      listenable: _practice,
      builder: (context, _) => LighthouseScene(
        art: widget.art,
        keyer: _keyer,
        hintCode: _mode.isPractice ? _practice.hintCode : '',
        showsWordTimer: !_mode.isPractice,
        topInset: topInset,
        clock: _sceneClock,
        fleet: _mode.isPractice ? _fleet : null,
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      height: _controlsHeight,
      constraints: const BoxConstraints(maxWidth: _widestControls),
      padding: const EdgeInsets.only(left: 8, right: 8, top: 8),
      child: Column(
        children: [
          Row(
            children: [
              for (final mode in StationMode.values)
                TextTab(
                  label: mode.label,
                  isSelected: mode == _mode,
                  onTap: () => _changeMode(mode),
                ),
              const Spacer(),
              OutputButtons(switchboard: widget.switchboard),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _mode.isPractice
                  ? PracticePanel(session: _practice)
                  : _buildMessagePanel(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagePanel() {
    return ListenableBuilder(
      listenable: _keyer,
      builder: (context, _) => MessagePanel(
        message: _message,
        keyedCode: _keyer.code,
        onClear: _clearMessage,
      ),
    );
  }
}
