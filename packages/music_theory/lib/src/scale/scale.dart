import '../exceptions.dart';
import '../interval/interval.dart';
import '../pitch/note.dart';
import 'scale_type.dart';

/// A [ScaleType] built on a spelled tonic, such as D major or F♯ harmonic
/// minor.
///
/// Every note is spelled by transposing the tonic by the degree's interval, so
/// a seven-note scale uses each letter name exactly once: F major has B♭ (not
/// A♯), F♯ major has E♯ (not F), and G♯ harmonic minor has F𝄪 (not G).
///
/// The tonic carries an octave; the notes of the first octave start there.
final class Scale {
  Scale._(this.tonic, this.type, this.notes, this._descendingNotes);

  /// Builds the scale, or throws [SpellingOutOfRangeException] when a degree
  /// would need more than a double sharp or flat (e.g. B♯ harmonic minor,
  /// whose 7th would be A triple sharp).
  factory Scale(Note tonic, ScaleType type) {
    List<Note> spell(List<Interval> degrees) {
      try {
        return List.unmodifiable(degrees.map(tonic.transpose));
      } on SpellingOutOfRangeException {
        throw SpellingOutOfRangeException(
          '${tonic.displayName} ${type.name} would need more than a double '
          'sharp or flat. Try its enharmonic tonic instead.',
        );
      }
    }

    final notes = spell(type.degrees);
    final descending = type.differsDescending
        ? spell(type.descendingDegrees)
        : notes;
    return Scale._(tonic, type, notes, descending);
  }

  final Note tonic;
  final ScaleType type;

  /// The scale's notes going up, one per degree, from the tonic up to (not
  /// including) the octave.
  final List<Note> notes;

  final List<Note> _descendingNotes;

  /// Display name such as "F♯ harmonic minor" or "D Dorian".
  String get name => '${tonic.displayName} ${type.name}';

  /// Note of degree [n] (1 = tonic) in the ascending form. Degrees past the
  /// scale's length continue into higher octaves: in C major, degree 8 is C5
  /// and degree 9 is D5 (with the tonic on C4).
  Note degree(int n) => _degree(notes, n);

  /// Like [degree], but in the descending form (differs only for scales such
  /// as the classical melodic minor).
  Note descendingDegree(int n) => _degree(_descendingNotes, n);

  Note _degree(List<Note> source, int n) {
    if (n < 1) throw RangeError.value(n, 'n', 'Scale degrees start at 1');
    final index = (n - 1) % source.length;
    final octaves = (n - 1) ~/ source.length;
    final note = source[index];
    return Note(note.letter, note.accidental, note.octave + octaves);
  }

  /// The scale going up over [octaves] octaves, ending on the tonic.
  List<Note> ascending({int octaves = 1}) => [
    for (var n = 1; n <= notes.length * octaves + 1; n++) degree(n),
  ];

  /// The scale coming down from the tonic [octaves] octaves above, ending on
  /// [tonic]. Uses the descending form.
  List<Note> descending({int octaves = 1}) => [
    for (var n = _descendingNotes.length * octaves + 1; n >= 1; n--)
      descendingDegree(n),
  ];

  /// Interval between each pair of neighbouring notes going up, including the
  /// step from the last degree to the octave. For major: M2 M2 m2 M2 M2 M2 m2
  /// (whole, whole, half, whole, whole, whole, half).
  List<Interval> get steps => _stepsOf(ascending());

  /// Steps of the descending form, in the order they are played (from the top).
  List<Interval> get descendingSteps => _stepsOf(descending());

  static List<Interval> _stepsOf(List<Note> line) => [
    for (var i = 0; i + 1 < line.length; i++)
      Interval.between(line[i], line[i + 1]),
  ];

  /// The degree (1-based) whose spelling matches [note], ignoring octave, in
  /// the ascending form, then the descending form. Null if the note is not in
  /// the scale. Spelling matters: G♭ is not in D major even though F♯ is.
  int? degreeOf(Note note) {
    for (final source in [notes, _descendingNotes]) {
      for (var i = 0; i < source.length; i++) {
        if (source[i].letter == note.letter &&
            source[i].accidental == note.accidental) {
          return i + 1;
        }
      }
    }
    return null;
  }

  /// True when [note]'s spelling (ignoring octave) belongs to the scale in
  /// either direction.
  bool contains(Note note) => degreeOf(note) != null;

  /// True when some note of the scale sounds like [note] (same pitch class),
  /// whatever its spelling. Use it for keys pressed on the keyboard.
  bool containsPitchOf(Note note) => [
    ...notes,
    ..._descendingNotes,
  ].any((n) => n.pitchClass == note.pitchClass);

  /// The traditional name of degree [n] (1–7) of a major or minor scale going
  /// up: tonic, supertonic, mediant, subdominant, dominant, submediant, and
  /// for the 7th either "leading tone" (a semitone below the tonic) or
  /// "subtonic" (a whole tone below). Returns null for modes and pentatonic
  /// scales, which these names are not traditionally used for.
  String? degreeName(int n) => _degreeName(type.degrees, n, _hasDegreeNames);

  /// [degreeName] for the descending form: in the classical melodic minor the
  /// 7th is the leading tone going up and the subtonic coming down.
  String? descendingDegreeName(int n) =>
      _degreeName(type.descendingDegrees, n, _hasDegreeNames);

  bool get _hasDegreeNames =>
      type.family == ScaleFamily.major || type.family == ScaleFamily.minor;

  static String? _degreeName(List<Interval> degrees, int n, bool named) {
    if (!named) return null;
    if (n < 1 || n > 7) {
      throw RangeError.range(n, 1, 7, 'n', 'Degree names cover degrees 1–7');
    }
    return switch (n) {
      1 => 'tonic',
      2 => 'supertonic',
      3 => 'mediant',
      4 => 'subdominant',
      5 => 'dominant',
      6 => 'submediant',
      _ => degrees[6].semitones == 11 ? 'leading tone' : 'subtonic',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is Scale && other.tonic == tonic && other.type == type;

  @override
  int get hashCode => Object.hash(tonic, type);

  @override
  String toString() => name;
}
