import 'dart:ui';

import '../morse/morse_alphabet.dart';

/// Size of the drawing that all scene positions refer to.
const sceneSize = Size(412, 540);

const lampPosition = Offset(206, 398);

const horizonHeight = 456.0;

/// Star of each letter, placed so that a dash is a long line, a dot a short
/// one, and no two lines cross.
const Map<String, Offset> _starByLetter = {
  'A': Offset(265, 233),
  'B': Offset(203, 299),
  'C': Offset(171, 138),
  'D': Offset(155, 313),
  'E': Offset(251, 350),
  'F': Offset(386, 197),
  'G': Offset(26, 183),
  'H': Offset(377, 364),
  'I': Offset(296, 327),
  'J': Offset(306, 23),
  'K': Offset(133, 171),
  'L': Offset(253, 136),
  'M': Offset(25, 233),
  'N': Offset(113, 287),
  'O': Offset(23, 351),
  'P': Offset(381, 119),
  'Q': Offset(35, 65),
  'R': Offset(248, 186),
  'S': Offset(327, 366),
  'T': Offset(90, 332),
  'U': Offset(341, 218),
  'V': Offset(388, 265),
  'W': Offset(335, 137),
  'X': Offset(192, 201),
  'Y': Offset(114, 55),
  'Z': Offset(76, 190),
};

/// Star reached by [code]; the empty code is the lamp, where every path starts.
Offset starPosition(String code) =>
    code.isEmpty ? lampPosition : _starByLetter[letterByCode[code]]!;

String previousCode(String code) => code.substring(0, code.length - 1);
