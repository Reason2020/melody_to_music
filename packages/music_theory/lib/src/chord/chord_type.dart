import '../interval/interval.dart';

/// The family a [ChordType] belongs to, for grouping in menus and lessons.
enum ChordFamily {
  /// Three notes stacked in thirds: major, minor, diminished, augmented.
  triad,

  /// A triad whose third is replaced by a 2nd or a 4th (sus2, sus4).
  suspended,

  /// Four notes stacked in thirds: a triad plus a 7th above the root.
  seventh,
}

/// A chord quality: the intervals of each chord tone above the root.
///
/// A type has no root; combine it with one in a `Chord`. Tones are stored as
/// intervals from the root (not as stacked steps), because the interval
/// decides the *letter* of each tone: the 3rd of E major is a major 3rd above
/// E, so it is G♯, never A♭.
///
/// Symbols follow lead-sheet style (see docs/theory-conventions.md → Chords):
/// C, Cm, C°, C+, Csus2, Csus4, Cmaj7, C7, Cm7, Cø7, C°7, Cm(maj7).
final class ChordType {
  ChordType._(this.id, this.name, this.symbol, this.family, List<String> tones)
    : intervals = List.unmodifiable(tones.map(Interval.parse));

  /// Major triad: major 3rd + perfect 5th.
  static final ChordType major = ChordType._(
    'major',
    'major triad',
    '',
    ChordFamily.triad,
    ['P1', 'M3', 'P5'],
  );

  /// Minor triad: minor 3rd + perfect 5th.
  static final ChordType minor = ChordType._(
    'minor',
    'minor triad',
    'm',
    ChordFamily.triad,
    ['P1', 'm3', 'P5'],
  );

  /// Diminished triad: minor 3rd + diminished 5th (two minor 3rds stacked).
  static final ChordType diminished = ChordType._(
    'diminished',
    'diminished triad',
    '°',
    ChordFamily.triad,
    ['P1', 'm3', 'd5'],
  );

  /// Augmented triad: major 3rd + augmented 5th (two major 3rds stacked).
  static final ChordType augmented = ChordType._(
    'augmented',
    'augmented triad',
    '+',
    ChordFamily.triad,
    ['P1', 'M3', 'A5'],
  );

  /// Suspended 2nd: the third is replaced by a major 2nd.
  static final ChordType sus2 = ChordType._(
    'sus2',
    'suspended second',
    'sus2',
    ChordFamily.suspended,
    ['P1', 'M2', 'P5'],
  );

  /// Suspended 4th: the third is replaced by a perfect 4th.
  static final ChordType sus4 = ChordType._(
    'sus4',
    'suspended fourth',
    'sus4',
    ChordFamily.suspended,
    ['P1', 'P4', 'P5'],
  );

  /// Major seventh: major triad + major 7th.
  static final ChordType majorSeventh = ChordType._(
    'major_seventh',
    'major seventh',
    'maj7',
    ChordFamily.seventh,
    ['P1', 'M3', 'P5', 'M7'],
  );

  /// Dominant seventh: major triad + minor 7th. Kostka/Payne also call it the
  /// "major-minor seventh" chord.
  static final ChordType dominantSeventh = ChordType._(
    'dominant_seventh',
    'dominant seventh',
    '7',
    ChordFamily.seventh,
    ['P1', 'M3', 'P5', 'm7'],
  );

  /// Minor seventh: minor triad + minor 7th.
  static final ChordType minorSeventh = ChordType._(
    'minor_seventh',
    'minor seventh',
    'm7',
    ChordFamily.seventh,
    ['P1', 'm3', 'P5', 'm7'],
  );

  /// Half-diminished seventh: diminished triad + minor 7th. Also written
  /// m7♭5.
  static final ChordType halfDiminishedSeventh = ChordType._(
    'half_diminished_seventh',
    'half-diminished seventh',
    'ø7',
    ChordFamily.seventh,
    ['P1', 'm3', 'd5', 'm7'],
  );

  /// Diminished seventh (fully diminished): diminished triad + diminished 7th,
  /// three minor 3rds stacked.
  static final ChordType diminishedSeventh = ChordType._(
    'diminished_seventh',
    'diminished seventh',
    '°7',
    ChordFamily.seventh,
    ['P1', 'm3', 'd5', 'd7'],
  );

  /// Minor-major seventh: minor triad + major 7th.
  static final ChordType minorMajorSeventh = ChordType._(
    'minor_major_seventh',
    'minor-major seventh',
    'm(maj7)',
    ChordFamily.seventh,
    ['P1', 'm3', 'P5', 'M7'],
  );

  static final List<ChordType> triads = List.unmodifiable([
    major,
    minor,
    diminished,
    augmented,
  ]);

  static final List<ChordType> suspended = List.unmodifiable([sus2, sus4]);

  static final List<ChordType> sevenths = List.unmodifiable([
    majorSeventh,
    dominantSeventh,
    minorSeventh,
    halfDiminishedSeventh,
    diminishedSeventh,
    minorMajorSeventh,
  ]);

  static final List<ChordType> values = List.unmodifiable([
    ...triads,
    ...suspended,
    ...sevenths,
  ]);

  /// Looks a type up by its permanent [id].
  static ChordType? byId(String id) {
    for (final type in values) {
      if (type.id == id) return type;
    }
    return null;
  }

  /// Permanent identifier, safe to store.
  final String id;

  /// English name, e.g. "minor triad" or "half-diminished seventh".
  final String name;

  /// What follows the root in a lead-sheet symbol: '' for major, 'm', '°',
  /// '+', 'maj7', '7', 'ø7', …
  final String symbol;

  final ChordFamily family;

  /// Interval above the root of each chord tone, lowest first. Starts with
  /// P1.
  final List<Interval> intervals;

  /// Number of different notes (3 for triads, 4 for seventh chords).
  int get size => intervals.length;

  /// True when every tone is a 3rd above the one below it (in root position).
  /// Suspended chords are not.
  bool get isTertian => family != ChordFamily.suspended;

  /// The name of chord tone [index] (0 = root): "root", "third", "fifth",
  /// "seventh", or "second"/"fourth" in a suspended chord.
  String toneName(int index) => switch (intervals[index].number) {
    1 => 'root',
    2 => 'second',
    3 => 'third',
    4 => 'fourth',
    5 => 'fifth',
    _ => 'seventh',
  };

  @override
  String toString() => name;
}
