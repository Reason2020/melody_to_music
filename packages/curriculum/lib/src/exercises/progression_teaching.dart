import 'package:music_theory/music_theory.dart';

/// Lowest and highest MIDI notes of the bass in [voiceProgression] (C3–B3).
const int bassLow = 48, bassHigh = 59;

/// Lowest MIDI note the upper voices start from in [voiceProgression] (C4).
const int upperLow = 60;

/// Voices [chords] for the piano, "keyboard style": the chord's bass note
/// (root, or the 3rd/5th/7th for an inversion) in the left hand between C3
/// and B3, and every chord tone in close position in the right hand, its
/// lowest note between C4 and B4. The first chord's right hand is in root
/// position; after that each right hand is the arrangement that moves the
/// least from the one before (a simple voice-leading habit, not a rule). Every
/// note keeps the chord's spelling.
///
/// Each result is lowest note first: bass, then the right hand. All notes lie
/// from C3 up to (not including) C6.
List<List<Note>> voiceProgression(List<Chord> chords) {
  final voiced = <List<Note>>[];
  List<Note>? previous;
  for (final chord in chords) {
    final candidates = [
      for (var r = 0; r < chord.tones.length; r++) _closeFrom(chord.tones, r),
    ];
    var best = candidates.first;
    if (previous != null) {
      var bestCost = _movement(previous, best);
      for (final c in candidates.skip(1)) {
        final cost = _movement(previous, c);
        if (cost < bestCost) {
          best = c;
          bestCost = cost;
        }
      }
    }
    voiced.add([_inRange(chord.bass, bassLow, bassHigh), ...best]);
    previous = best;
  }
  return voiced;
}

/// The chord tones starting with tone [first], stacked upward in close
/// position, the lowest between C4 and B4.
List<Note> _closeFrom(List<Note> tones, int first) {
  final order = [...tones.skip(first), ...tones.take(first)];
  final notes = [_inRange(order.first, upperLow, upperLow + 11)];
  for (final tone in order.skip(1)) {
    var n = Note(tone.letter, tone.accidental, notes.last.octave);
    while (n.staffPosition <= notes.last.staffPosition) {
      n = Note(n.letter, n.accidental, n.octave + 1);
    }
    notes.add(n);
  }
  return notes;
}

Note _inRange(Note note, int low, int high) {
  var n = Note(note.letter, note.accidental, 4);
  while (n.midi < low) {
    n = Note(n.letter, n.accidental, n.octave + 1);
  }
  while (n.midi > high) {
    n = Note(n.letter, n.accidental, n.octave - 1);
  }
  return n;
}

/// Total semitones each note of [to] lies from the nearest note of [from].
int _movement(List<Note> from, List<Note> to) {
  var total = 0;
  for (final n in to) {
    total += from
        .map((f) => (f.midi - n.midi).abs())
        .reduce((a, b) => a < b ? a : b);
  }
  return total;
}

/// The function shown under a chord: "T", "PD", "D", "→ V" for an applied
/// chord (it leads to its target), or "" when there is no single function.
String functionLabel(RomanNumeral numeral) {
  final target = numeral.target;
  if (target != null) return '→ ${target.symbol}';
  return HarmonicFunction.of(numeral)?.abbreviation ?? '';
}

/// "E G B" for a chord, lowest first.
String _names(Chord chord) => chord.notes.map((n) => n.displayName).join(' ');

/// Why [numeral] is the name of its chord in [key].
///
/// Example (vi in G major): "Em (E G B) is a minor triad on E, the 6th degree
/// of G major. Its numeral is VI in lower case for minor: vi."
String explainNumeral(RomanNumeral numeral, MusicalKey key) {
  final chord = numeral.chordIn(key);
  final target = numeral.target;
  if (target != null) {
    final targetChord = target.chordIn(key);
    final role = numeral.degree == 5
        ? 'the dominant (V)'
        : 'the leading-tone chord (vii°)';
    return '${chord.symbol} (${_names(chord)}) is not in ${key.name}. It is '
        '$role of ${targetChord.symbol}, which is ${target.symbol} in '
        '${key.name}, so it is written ${numeral.symbol}.';
  }
  final numberWord = const [
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
  ][numeral.degree - 1];
  final caseWord = numeral.isUpperCase
      ? 'upper case for a major 3rd'
      : 'lower case for a minor 3rd';
  final n = numeral.numeral;
  final mark = n.endsWith('°')
      ? ', with ° for diminished'
      : n.endsWith('ø')
      ? ', with ø for half-diminished'
      : n.endsWith('+')
      ? ', with + for augmented'
      : n.endsWith('M')
      ? ', with M for the major 7th'
      : '';
  final position = numeral.inversion == 0
      ? ''
      : ' In ${chord.inversionName} it gets the figure ${numeral.figure}.';
  // In minor, lower-case vi° and vii° stand on the raised degrees.
  final raised = key.scale.contains(chord.root) ? '' : 'raised ';
  return '${chord.symbol} (${_names(chord)}) is ${_article(chord.type.name)} '
      '${chord.type.name} on ${chord.root.displayName}, the '
      '$raised${degreeOrdinal(numeral.degree)} degree of ${key.name}. Its '
      'numeral is '
      '$numberWord, $caseWord$mark: ${numeral.numeral}.$position';
}

/// Why [numeral] usually has its function (tendency, not rule).
String explainFunction(RomanNumeral numeral, MusicalKey key) {
  final chord = numeral.chordIn(key);
  final function = HarmonicFunction.of(numeral);
  final name = '${numeral.symbol} (${chord.symbol})';
  return switch (function) {
    HarmonicFunction.tonic when numeral.degree == 1 =>
      '$name is the tonic chord: home, where phrases usually end.',
    HarmonicFunction.tonic =>
      '$name shares two notes with the tonic chord, so it often stands in for '
          'it (tonic function).',
    HarmonicFunction.predominant =>
      '$name usually leads away from the tonic towards the dominant '
          '(predominant).',
    HarmonicFunction.dominant =>
      '$name contains the leading tone, ${_leadingTone(key).displayName}, '
          'which pulls up to the tonic: it creates tension that wants to '
          'resolve to ${key.mode == KeyMode.major ? 'I' : 'i'} (dominant).',
    null => '$name has no single usual function.',
  };
}

/// The leading tone: a semitone below the tonic (raised 7th in minor).
Note _leadingTone(MusicalKey key) => key.tonic.transpose(Interval.majorSeventh);

/// What a cadence is and how it sounds, with the numerals of [mode] (in minor
/// the tonic is i, the subdominant iv and the submediant VI).
String explainCadence(Cadence cadence, {KeyMode mode = KeyMode.major}) {
  final (one, four, six) = mode == KeyMode.major
      ? ('I', 'IV', 'vi')
      : ('i', 'iv', 'VI');
  return switch (cadence) {
    Cadence.authentic =>
      'V goes to $one: the strongest ending, it sounds finished.',
    Cadence.half => 'The phrase stops on V: it sounds open, like a question.',
    Cadence.plagal =>
      '$four goes to $one: a gentle ending, the "amen" of hymns.',
    Cadence.deceptive =>
      'V goes to $six instead of $one: the ear expects home and gets a '
          'surprise.',
  };
}

String _article(String word) =>
    'aeiou'.contains(word[0].toLowerCase()) ? 'an' : 'a';

/// "1st" … "7th".
String degreeOrdinal(int degree) => switch (degree) {
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '${degree}th',
};
