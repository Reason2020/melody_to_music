import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';

// Text for screen readers, which skip or misread musical symbols.

/// [text] with accidentals and chord marks in words: "F♯4" → "F sharp 4".
String spokenMusic(String text) => text
    .replaceAll('𝄪', ' double sharp ')
    .replaceAll('𝄫', ' double flat ')
    .replaceAll('♯', ' sharp ')
    .replaceAll('♭', ' flat ')
    .replaceAll('/', ' or ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// "C 4", or "C sharp or D flat, 4" for a black key.
String spokenKeyName(int midi) {
  final note = Note.fromMidi(midi);
  final name = spokenMusic(keyName(midi));
  return note.accidental == Accidental.natural
      ? '$name ${note.octave}'
      : '$name, ${note.octave}';
}

/// Where a key is in the pattern of black keys, without naming it: what a
/// sighted learner sees on an unlabelled keyboard (compare [landmarkFor]).
String keyPosition(int midi) => const [
  'White key, left of two black keys',
  'Black key, first of two',
  'White key, between two black keys',
  'Black key, second of two',
  'White key, right of two black keys',
  'White key, left of three black keys',
  'Black key, first of three',
  'White key, between first and second of three black keys',
  'Black key, second of three',
  'White key, between second and third of three black keys',
  'Black key, third of three',
  'White key, right of three black keys',
][midi % 12];

/// How a marked key is announced, with its number or letter if it has one.
String spokenMark(String? badge) => switch (badge) {
  null || '?' => 'marked',
  '✓' => 'selected',
  'R' => 'marked, root',
  _ => 'marked, $badge',
};

/// A chord of a progression: "ii7, D minor seventh, predominant".
String spokenChordStep(RomanNumeral numeral, Chord chord) {
  final target = numeral.target;
  final function = HarmonicFunction.of(numeral);
  return [
    target == null
        ? numeral.symbol
        : '${RomanNumeral(numeral.degree, numeral.type, inversion: numeral.inversion).symbol} of ${target.symbol}',
    spokenMusic(chord.name),
    if (chord.inversion != 0) chord.inversionName,
    ?function?.name,
  ].join(', ');
}

/// A spelled note for screen readers: "C 4", "F sharp 4".
String spokenNote(Note note) =>
    '${spokenMusic(note.displayName)} ${note.octave}';

/// "dotted quarter note", or "dotted quarter rest" when [rest].
String spokenValue(RhythmicValue value, {bool rest = false}) =>
    '${value.americanName} ${rest ? 'rest' : 'note'}';

/// One event of a rhythm, where it falls in the bar:
/// "C 4, quarter note, bar 1, beat 2"; "quarter rest, bar 1, after beat 3";
/// adds ", crosses the barline" when it does.
String spokenPlacedEvent(PlacedEvent placed) {
  final position = placed.position;
  final what = switch (placed.event) {
    TimedNote(:final note, :final value) =>
      '${spokenNote(note)}, ${spokenValue(value)}',
    TimedRest(:final value) => spokenValue(value, rest: true),
  };
  final beat = position.isOnBeat
      ? 'beat ${position.beat}'
      : 'after beat ${position.beat}';
  return [
    what,
    'bar ${position.bar}',
    beat,
    if (placed.crossesBarline) 'crosses the barline',
  ].join(', ');
}
