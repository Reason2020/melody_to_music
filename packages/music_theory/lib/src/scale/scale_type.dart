import '../interval/interval.dart';

/// The family a [ScaleType] belongs to, for grouping in menus and lessons.
enum ScaleFamily { major, minor, mode, pentatonic }

/// A scale pattern: the intervals of each degree above the tonic.
///
/// A type has no tonic; combine it with one in a `Scale`. Each degree is
/// stored as an interval from the tonic (not as steps), because the interval
/// decides the *letter* of the degree: the 3rd degree of D major is a major 3rd
/// above D, so it is F♯, never G♭.
///
/// Most scales are the same in both directions. The classical melodic minor
/// is not: it raises the 6th and 7th going up and uses the natural minor
/// coming down (see docs/theory-conventions.md). Such a type has a separate
/// [descendingDegrees].
final class ScaleType {
  ScaleType._(
    this.id,
    this.name,
    this.family,
    List<String> degrees, {
    List<String>? descending,
  }) : degrees = List.unmodifiable(degrees.map(Interval.parse)),
       _descending = descending == null
           ? null
           : List.unmodifiable(descending.map(Interval.parse));

  /// Major (Ionian): W W H W W W H.
  static final ScaleType major = ScaleType._(
    'major',
    'major',
    ScaleFamily.major,
    _ionian,
  );

  /// Natural minor (Aeolian): W H W W H W W.
  static final ScaleType naturalMinor = ScaleType._(
    'natural_minor',
    'natural minor',
    ScaleFamily.minor,
    _aeolian,
  );

  /// Harmonic minor: natural minor with a raised 7th, giving a leading tone
  /// and an augmented 2nd between degrees 6 and 7.
  static final ScaleType harmonicMinor = ScaleType._(
    'harmonic_minor',
    'harmonic minor',
    ScaleFamily.minor,
    ['P1', 'M2', 'm3', 'P4', 'P5', 'm6', 'M7'],
  );

  /// Classical melodic minor: raised 6th and 7th going up, natural minor
  /// coming down.
  static final ScaleType melodicMinor = ScaleType._(
    'melodic_minor',
    'melodic minor',
    ScaleFamily.minor,
    _melodicAscending,
    descending: _aeolian,
  );

  /// "Jazz" melodic minor: the ascending melodic minor in both directions.
  /// Jazz theory treats it as a parent scale with its own modes.
  static final ScaleType jazzMinor = ScaleType._(
    'jazz_minor',
    'jazz melodic minor',
    ScaleFamily.minor,
    _melodicAscending,
  );

  static final ScaleType ionian = ScaleType._(
    'ionian',
    'Ionian',
    ScaleFamily.mode,
    _ionian,
  );
  static final ScaleType dorian = ScaleType._(
    'dorian',
    'Dorian',
    ScaleFamily.mode,
    ['P1', 'M2', 'm3', 'P4', 'P5', 'M6', 'm7'],
  );
  static final ScaleType phrygian = ScaleType._(
    'phrygian',
    'Phrygian',
    ScaleFamily.mode,
    ['P1', 'm2', 'm3', 'P4', 'P5', 'm6', 'm7'],
  );
  static final ScaleType lydian = ScaleType._(
    'lydian',
    'Lydian',
    ScaleFamily.mode,
    ['P1', 'M2', 'M3', 'A4', 'P5', 'M6', 'M7'],
  );
  static final ScaleType mixolydian = ScaleType._(
    'mixolydian',
    'Mixolydian',
    ScaleFamily.mode,
    ['P1', 'M2', 'M3', 'P4', 'P5', 'M6', 'm7'],
  );
  static final ScaleType aeolian = ScaleType._(
    'aeolian',
    'Aeolian',
    ScaleFamily.mode,
    _aeolian,
  );
  static final ScaleType locrian = ScaleType._(
    'locrian',
    'Locrian',
    ScaleFamily.mode,
    ['P1', 'm2', 'm3', 'P4', 'd5', 'm6', 'm7'],
  );

  /// Major pentatonic: degrees 1 2 3 5 6 of the major scale.
  static final ScaleType majorPentatonic = ScaleType._(
    'major_pentatonic',
    'major pentatonic',
    ScaleFamily.pentatonic,
    ['P1', 'M2', 'M3', 'P5', 'M6'],
  );

  /// Minor pentatonic: degrees 1 3 4 5 7 of the natural minor scale.
  static final ScaleType minorPentatonic = ScaleType._(
    'minor_pentatonic',
    'minor pentatonic',
    ScaleFamily.pentatonic,
    ['P1', 'm3', 'P4', 'P5', 'm7'],
  );

  /// The diatonic modes in the order of their starting degree in major
  /// (Ionian on 1, Dorian on 2, … Locrian on 7).
  static final List<ScaleType> modes = List.unmodifiable([
    ionian,
    dorian,
    phrygian,
    lydian,
    mixolydian,
    aeolian,
    locrian,
  ]);

  static final List<ScaleType> values = List.unmodifiable([
    major,
    naturalMinor,
    harmonicMinor,
    melodicMinor,
    jazzMinor,
    ...modes,
    majorPentatonic,
    minorPentatonic,
  ]);

  /// Looks a type up by its permanent [id].
  static ScaleType? byId(String id) {
    for (final type in values) {
      if (type.id == id) return type;
    }
    return null;
  }

  static const _ionian = ['P1', 'M2', 'M3', 'P4', 'P5', 'M6', 'M7'];
  static const _aeolian = ['P1', 'M2', 'm3', 'P4', 'P5', 'm6', 'm7'];
  static const _melodicAscending = ['P1', 'M2', 'm3', 'P4', 'P5', 'M6', 'M7'];

  /// Permanent identifier, safe to store.
  final String id;

  /// English name, e.g. "harmonic minor" or "Dorian".
  final String name;

  final ScaleFamily family;

  /// Interval above the tonic of each degree, going up. Starts with P1 and
  /// does not include the octave.
  final List<Interval> degrees;

  final List<Interval>? _descending;

  /// Interval above the tonic of each degree in the descending form, listed
  /// in degree order (1 first). Same as [degrees] unless the scale differs
  /// going down.
  List<Interval> get descendingDegrees => _descending ?? degrees;

  /// True when the scale uses different notes coming down.
  bool get differsDescending => _descending != null;

  /// Number of different notes in an octave (7 for diatonic scales).
  int get length => degrees.length;

  /// True for seven-note scales with one note per letter name.
  bool get isHeptatonic => degrees.length == 7;

  @override
  String toString() => name;
}
