const dot = '.';
const dash = '-';

const Map<String, String> codeByLetter = {
  'A': '.-',
  'B': '-...',
  'C': '-.-.',
  'D': '-..',
  'E': '.',
  'F': '..-.',
  'G': '--.',
  'H': '....',
  'I': '..',
  'J': '.---',
  'K': '-.-',
  'L': '.-..',
  'M': '--',
  'N': '-.',
  'O': '---',
  'P': '.--.',
  'Q': '--.-',
  'R': '.-.',
  'S': '...',
  'T': '-',
  'U': '..-',
  'V': '...-',
  'W': '.--',
  'X': '-..-',
  'Y': '-.--',
  'Z': '--..',
};

final Map<String, String> letterByCode = {
  for (final MapEntry(key: letter, value: code) in codeByLetter.entries)
    code: letter,
};

/// [code] without the last signals that lead to no letter.
String lastKnownCode(String code) {
  var known = code;
  while (known.isNotEmpty && !letterByCode.containsKey(known)) {
    known = known.substring(0, known.length - 1);
  }
  return known;
}
