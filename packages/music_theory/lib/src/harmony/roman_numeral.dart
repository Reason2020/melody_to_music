import '../chord/chord.dart';
import '../chord/chord_type.dart';
import '../exceptions.dart';
import '../interval/interval.dart';
import '../pitch/note.dart';
import 'musical_key.dart';

/// A chord named by its place in a key: V7, ii6, vii°7/V.
///
/// Notation follows Kostka/Payne (see docs/theory-conventions.md → Harmony):
/// - The numeral is the scale degree of the root. Its case shows the 3rd:
///   upper case for a major 3rd (I, V, III+), lower case for a minor 3rd (ii,
///   vii°). ° marks diminished, ø half-diminished, + augmented, and M a major
///   7th (IM7).
/// - Inversions use figured-bass figures: triads 6 (first) and 64 (second);
///   seventh chords 7 (root position), 65, 43 and 42.
/// - An applied (secondary) chord names its target after a slash: V7/V is the
///   dominant seventh of V.
///
/// A numeral has no key; [chordIn] spells it in one. In minor keys the root
/// of a chord on degree 6 or 7 is the raised note when the numeral is lower
/// case (vi°, vii°: from the melodic and harmonic minor) and the natural note
/// when it is upper case (VI, VII). music21 uses the same convention.
final class RomanNumeral {
  /// Throws [ArgumentError] for a combination that is not a Roman numeral
  /// this engine supports (see [types]; applied chords must be V, V7, vii°,
  /// vii°7 or viiø7 of a major or minor triad other than I).
  RomanNumeral(this.degree, this.type, {this.inversion = 0, this.target}) {
    RangeError.checkValueInInterval(degree, 1, 7, 'degree');
    if (!types.contains(type)) {
      throw ArgumentError.value(type, 'type', 'Not used in Roman numerals');
    }
    RangeError.checkValueInInterval(inversion, 0, type.size - 1, 'inversion');
    final t = target;
    if (t != null) {
      if (t.target != null ||
          t.inversion != 0 ||
          t.degree == 1 ||
          !(t.type == ChordType.major || t.type == ChordType.minor)) {
        throw ArgumentError.value(
          t,
          'target',
          'Must be a major or minor triad other than I, in root position',
        );
      }
      final dominant =
          degree == 5 &&
          (type == ChordType.major || type == ChordType.dominantSeventh);
      final leadingTone =
          degree == 7 &&
          (type == ChordType.diminished ||
              type == ChordType.diminishedSeventh ||
              (type == ChordType.halfDiminishedSeventh &&
                  t.type == ChordType.major));
      if (!dominant && !leadingTone) {
        throw ArgumentError.value(
          this,
          'numeral',
          'Applied chords are V, V7, vii°, vii°7, or viiø7 of a major triad',
        );
      }
    }
  }

  /// Parses Kostka/Payne-style numerals: "I", "ii6", "V65", "vii°7", "viio7",
  /// "viiø43", "IM7", "III+", "V42" (or "V2"), "V7/V", "vii°7/ii".
  factory RomanNumeral.parse(String text) {
    final match = _pattern.firstMatch(text.trim());
    if (match == null) {
      throw InvalidNotationException('"$text" is not a Roman numeral.');
    }
    final numeral = match.group(1)!;
    final upper = numeral == numeral.toUpperCase();
    final degree = _numerals.indexOf(numeral.toUpperCase()) + 1;
    final marker = match.group(2) ?? '';
    final figure = match.group(3) ?? '';
    final targetText = match.group(4);
    final seventh = _seventhFigures.containsKey(figure);
    final type = switch ((upper, marker, seventh)) {
      (true, '', false) => ChordType.major,
      (true, '+', false) => ChordType.augmented,
      (true, '', true) => ChordType.dominantSeventh,
      (true, 'M', true) => ChordType.majorSeventh,
      (false, '', false) => ChordType.minor,
      (false, '°' || 'o', false) => ChordType.diminished,
      (false, '', true) => ChordType.minorSeventh,
      (false, '°' || 'o', true) => ChordType.diminishedSeventh,
      (false, 'ø', true) => ChordType.halfDiminishedSeventh,
      _ => null,
    };
    if (type == null) {
      throw InvalidNotationException('"$text" is not a Roman numeral.');
    }
    final inversion = seventh
        ? _seventhFigures[figure]!
        : _triadFigures[figure]!;
    try {
      return RomanNumeral(
        degree,
        type,
        inversion: inversion,
        target: targetText == null ? null : RomanNumeral.parse(targetText),
      );
    } on ArgumentError catch (e) {
      throw InvalidNotationException('"$text": ${e.message}');
    }
  }

  static final RegExp _pattern = RegExp(
    r'^(VII|VI|IV|V|III|II|I|vii|vi|iv|v|iii|ii|i)(°|o|ø|\+|M)?'
    r'(7|65|43|42|2|64|6)?(?:/(.+))?$',
    unicode: true,
  );

  static const _numerals = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'];
  static const _triadFigures = {'': 0, '6': 1, '64': 2};
  static const _seventhFigures = {'7': 0, '65': 1, '43': 2, '42': 3, '2': 3};

  /// The chord types a Roman numeral can stand for: the four triads and the
  /// major, dominant, minor, half-diminished and diminished seventh chords.
  static final List<ChordType> types = List.unmodifiable([
    ...ChordType.triads,
    ChordType.majorSeventh,
    ChordType.dominantSeventh,
    ChordType.minorSeventh,
    ChordType.halfDiminishedSeventh,
    ChordType.diminishedSeventh,
  ]);

  /// Scale degree of the root (1–7). For an applied chord, the degree in the
  /// key of its [target] (5 for V/x, 7 for vii°/x).
  final int degree;
  final ChordType type;

  /// 0 = root position … 3 = third inversion.
  final int inversion;

  /// For an applied chord, the triad it leads to: V of [target].
  final RomanNumeral? target;

  bool get isApplied => target != null;

  /// Upper case when the 3rd above the root is major.
  bool get isUpperCase => type.intervals[1].semitones == 4;

  /// The numeral with its quality mark but no figure: "V", "vii°", "iiø",
  /// "IM", "III+".
  String get numeral {
    final base = _numerals[degree - 1];
    final mark = switch (type) {
      _
          when type == ChordType.diminished ||
              type == ChordType.diminishedSeventh =>
        '°',
      _ when type == ChordType.halfDiminishedSeventh => 'ø',
      _ when type == ChordType.augmented => '+',
      _ when type == ChordType.majorSeventh => 'M',
      _ => '',
    };
    return '${isUpperCase ? base : base.toLowerCase()}$mark';
  }

  /// The figured-bass figure: '' / '6' / '64' for triads; '7' / '65' / '43'
  /// / '42' for seventh chords.
  String get figure => type.size == 3
      ? const ['', '6', '64'][inversion]
      : const ['7', '65', '43', '42'][inversion];

  /// Full symbol: "V65", "vii°7/V", "IM7", "ii6".
  String get symbol =>
      '$numeral$figure${target == null ? '' : '/${target!.symbol}'}';

  /// The same numeral in another inversion.
  RomanNumeral inverted(int inversion) =>
      RomanNumeral(degree, type, inversion: inversion, target: target);

  /// The chord this numeral stands for in [key], spelled from the key. Its
  /// root lies from the key's tonic up to (not including) the octave above.
  /// Throws [SpellingOutOfRangeException] if a tone would need more than a
  /// double sharp or flat.
  Chord chordIn(MusicalKey key) {
    final t = target;
    final Note root;
    if (t == null) {
      root = _diatonicRoot(key);
    } else {
      final targetRoot = t._diatonicRoot(key);
      final tonicized = MusicalKey(
        targetRoot,
        t.isUpperCase ? KeyMode.major : KeyMode.minor,
      );
      root = _placeAbove(
        RomanNumeral(degree, type)._diatonicRoot(tonicized),
        key.tonic,
      );
    }
    return Chord(root, type, inversion: inversion);
  }

  /// The root as a degree of [key]'s scale; in minor, degrees 6 and 7 are
  /// raised when the numeral is lower case.
  Note _diatonicRoot(MusicalKey key) {
    var interval = key.scale.type.degrees[degree - 1];
    if (key.mode == KeyMode.minor && degree >= 6 && !isUpperCase) {
      interval = degree == 6 ? Interval.majorSixth : Interval.majorSeventh;
    }
    try {
      return key.tonic.transpose(interval);
    } on SpellingOutOfRangeException {
      throw SpellingOutOfRangeException(
        '$symbol in ${key.name} would need more than a double sharp or flat.',
      );
    }
  }

  /// [note] moved by whole octaves so that it lies from [bottom] up to the
  /// octave above (by staff position).
  static Note _placeAbove(Note note, Note bottom) {
    var octave = note.octave;
    while (Note(note.letter, note.accidental, octave).staffPosition <
        bottom.staffPosition) {
      octave++;
    }
    while (Note(note.letter, note.accidental, octave).staffPosition >=
        bottom.staffPosition + 7) {
      octave--;
    }
    return Note(note.letter, note.accidental, octave);
  }

  /// The Roman numerals [chord] can be read as in [key], matched by spelling
  /// (any octave) and in the chord's inversion.
  ///
  /// Chords of the key ([MusicalKey.diatonicNumerals]) come first, then
  /// applied chords (V, V7, vii°, vii°7 and viiø7 of each
  /// [MusicalKey.secondaryTargets]). C E G in C major is just I, even though
  /// it is also V/IV; C E G B♭ is V7/IV. Returns an empty list for chords
  /// that are neither (e.g. A♭ major in C major, borrowed from C minor).
  static List<RomanNumeral> identify(Chord chord, MusicalKey key) {
    final candidates = <RomanNumeral>[
      ...key.diatonicNumerals,
      for (final target in key.secondaryTargets)
        for (final (degree, type) in _appliedForms)
          if (type != ChordType.halfDiminishedSeventh ||
              target.type == ChordType.major)
            RomanNumeral(degree, type, target: target),
    ];
    final found = <RomanNumeral>[];
    for (final numeral in candidates) {
      if (numeral.type != chord.type) continue;
      final Chord built;
      try {
        built = numeral.chordIn(key);
      } on SpellingOutOfRangeException {
        continue;
      }
      if (built.root.letter == chord.root.letter &&
          built.root.accidental == chord.root.accidental) {
        final reading = numeral.inverted(chord.inversion);
        if (!found.contains(reading) &&
            !(reading.isApplied && found.any((f) => !f.isApplied))) {
          found.add(reading);
        }
      }
    }
    return found;
  }

  static final List<(int, ChordType)> _appliedForms = [
    (5, ChordType.major),
    (5, ChordType.dominantSeventh),
    (7, ChordType.diminished),
    (7, ChordType.diminishedSeventh),
    (7, ChordType.halfDiminishedSeventh),
  ];

  @override
  bool operator ==(Object other) =>
      other is RomanNumeral &&
      other.degree == degree &&
      other.type == type &&
      other.inversion == inversion &&
      other.target == target;

  @override
  int get hashCode => Object.hash(degree, type, inversion, target);

  @override
  String toString() => symbol;
}
