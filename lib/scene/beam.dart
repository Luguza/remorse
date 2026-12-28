import 'package:flutter/animation.dart';

/// Direction in radians and strength from 0 to 1.
typedef Beam = ({double angle, double strength});

class BeamTween extends Tween<Beam> {
  BeamTween({super.end});

  @override
  Beam lerp(double t) => (
    angle: begin!.angle + (end!.angle - begin!.angle) * t,
    strength: begin!.strength + (end!.strength - begin!.strength) * t,
  );
}
