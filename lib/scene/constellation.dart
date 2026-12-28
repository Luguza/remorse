import 'dart:ui';

import '../morse/morse_alphabet.dart';

const sceneWidth = 412.0;

/// Distance from the top of the letters down to the horizon.
const horizonHeight = 481.0;

/// Distance down to the shore of the island, which lies before the horizon.
const shoreHeight = 502.0;

const lampPosition = Offset(206, 432);

/// Star of each letter, placed so that a dash is a long line, a dot a short
/// one, and no two lines cross.
const Map<String, Offset> _starByLetter = {
  'A': Offset(235, 263),
  'B': Offset(20, 295),
  'C': Offset(78, 221),
  'D': Offset(65, 304),
  'E': Offset(245, 402),
  'F': Offset(346, 268),
  'G': Offset(145, 165),
  'H': Offset(386, 353),
  'I': Offset(295, 385),
  'J': Offset(373, 127),
  'K': Offset(121, 230),
  'L': Offset(326, 213),
  'M': Offset(179, 206),
  'N': Offset(112, 321),
  'O': Offset(226, 124),
  'P': Offset(285, 119),
  'Q': Offset(87, 72),
  'R': Offset(289, 252),
  'S': Offset(349, 377),
  'T': Offset(164, 331),
  'U': Offset(319, 303),
  'V': Offset(390, 302),
  'W': Offset(266, 167),
  'X': Offset(20, 215),
  'Y': Offset(72, 149),
  'Z': Offset(163, 114),
};

/// Star reached by [code]; the empty code is the lamp, where every path starts.
Offset starPosition(String code) =>
    code.isEmpty ? lampPosition : _starByLetter[letterByCode[code]]!;

String previousCode(String code) => code.substring(0, code.length - 1);
