import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../morse/morse_alphabet.dart';
import '../morse/morse_keyer.dart';
import 'beam.dart';
import 'constellation.dart';
import 'constellation_painter.dart';
import 'fleet.dart';
import 'harbour_painter.dart';
import 'night_painter.dart';
import 'scene_art.dart';
import 'scene_frame.dart';

const _straightUp = -pi / 2;
const _beamTurnDuration = Duration(milliseconds: 220);

/// The lighthouse under the letter constellations, moved by [keyer].
class LighthouseScene extends StatefulWidget {
  const LighthouseScene({
    super.key,
    required this.art,
    required this.keyer,
    required this.hintCode,
    required this.showsWordTimer,
    required this.topInset,
    required this.clock,
    required this.fleet,
  });

  final SceneArt art;
  final MorseKeyer keyer;
  final String hintCode;
  final bool showsWordTimer;
  final double topInset;

  /// Seconds since the scene started; the scene keeps it running.
  final ValueNotifier<double> clock;

  /// The answering ships, or null outside practice mode.
  final Fleet? fleet;

  @override
  State<LighthouseScene> createState() => _LighthouseSceneState();
}

class _LighthouseSceneState extends State<LighthouseScene>
    with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(
    (elapsed) => widget.clock.value =
        elapsed.inMicroseconds / Duration.microsecondsPerSecond,
  );
  late final AnimationController _phaseProgress = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  KeyPhase _phase = KeyPhase.idle;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    widget.keyer.addListener(_followKeyer);
  }

  @override
  void dispose() {
    widget.keyer.removeListener(_followKeyer);
    _ticker.dispose();
    _phaseProgress.dispose();
    super.dispose();
  }

  void _followKeyer() {
    final newPhase = widget.keyer.phase;
    if (newPhase != _phase) {
      _phaseProgress.duration = newPhase.duration;
      _phaseProgress.forward(from: 0);
    }
    setState(() => _phase = newPhase);
  }

  Beam get _beam {
    final reachedCode = lastKnownCode(widget.keyer.code);
    if (reachedCode.isEmpty) return (angle: _straightUp, strength: 0.3);
    return (
      angle: (starPosition(reachedCode) - lampPosition).direction,
      strength: widget.keyer.isPressed ? 1.0 : 0.6,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final frame = SceneFrame(
          constraints.biggest,
          topInset: widget.topInset,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            TweenAnimationBuilder<Beam>(
              tween: BeamTween(end: _beam),
              duration: _beamTurnDuration,
              curve: Curves.easeOut,
              builder: (context, beam, _) => Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: NightPainter(
                        art: widget.art,
                        frame: frame,
                        clock: widget.clock,
                        beam: beam,
                        fleet: widget.fleet,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: HarbourPainter(
                        art: widget.art,
                        frame: frame,
                        clock: widget.clock,
                        beam: beam,
                        fleet: widget.fleet,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: ConstellationPainter(
                  spark: widget.art.spark,
                  frame: frame,
                  keyedCode: widget.keyer.code,
                  hintCode: widget.hintCode,
                  phase: _phase,
                  phaseProgress: _phaseProgress,
                  showsWordTimer: widget.showsWordTimer,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
