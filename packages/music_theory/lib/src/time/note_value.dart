/// Ticks per quarter note (PPQ). All musical time in the engine is a whole
/// number of these ticks (ADR 0002).
const int ticksPerQuarter = 480;

/// A plain (undotted) note value, from whole note to sixteenth note.
///
/// Each value lasts half as long as the one before it. Names are American
/// (whole, half, quarter, …), with the British names (semibreve, minim,
/// crotchet, …) as the documented alternative (docs/theory-conventions.md).
///
/// Not called `Duration`: Dart already has one, for wall-clock time.
enum NoteValue {
  whole(1920, 'whole', 'semibreve'),
  half(960, 'half', 'minim'),
  quarter(480, 'quarter', 'crotchet'),
  eighth(240, 'eighth', 'quaver'),
  sixteenth(120, 'sixteenth', 'semiquaver');

  const NoteValue(this.ticks, this.americanName, this.britishName);

  /// Length at [ticksPerQuarter] ticks per quarter note.
  final int ticks;

  /// "quarter" (as in "quarter note" / "quarter rest").
  final String americanName;

  /// "crotchet". The rest is "crotchet rest".
  final String britishName;

  /// The value with exactly [ticks] ticks, or null if there is none.
  static NoteValue? withTicks(int ticks) {
    for (final v in values) {
      if (v.ticks == ticks) return v;
    }
    return null;
  }
}

/// A note value, optionally with one dot: the length of a note or a rest.
///
/// A dot adds half the value: a dotted quarter is 480 + 240 = 720 ticks, a
/// dotted sixteenth 120 + 60 = 180. Double dots, ties and tuplets are not
/// modelled yet.
final class RhythmicValue {
  const RhythmicValue(this.noteValue, {this.dotted = false});

  static const RhythmicValue whole = RhythmicValue(NoteValue.whole);
  static const RhythmicValue half = RhythmicValue(NoteValue.half);
  static const RhythmicValue quarter = RhythmicValue(NoteValue.quarter);
  static const RhythmicValue eighth = RhythmicValue(NoteValue.eighth);
  static const RhythmicValue sixteenth = RhythmicValue(NoteValue.sixteenth);
  static const RhythmicValue dottedWhole = RhythmicValue(
    NoteValue.whole,
    dotted: true,
  );
  static const RhythmicValue dottedHalf = RhythmicValue(
    NoteValue.half,
    dotted: true,
  );
  static const RhythmicValue dottedQuarter = RhythmicValue(
    NoteValue.quarter,
    dotted: true,
  );
  static const RhythmicValue dottedEighth = RhythmicValue(
    NoteValue.eighth,
    dotted: true,
  );
  static const RhythmicValue dottedSixteenth = RhythmicValue(
    NoteValue.sixteenth,
    dotted: true,
  );

  /// Every value the engine models, longest first.
  static const List<RhythmicValue> all = [
    dottedWhole,
    whole,
    dottedHalf,
    half,
    dottedQuarter,
    quarter,
    dottedEighth,
    eighth,
    dottedSixteenth,
    sixteenth,
  ];

  final NoteValue noteValue;
  final bool dotted;

  /// Length in ticks; always a whole number (the shortest dot adds 60).
  int get ticks =>
      dotted ? noteValue.ticks + noteValue.ticks ~/ 2 : noteValue.ticks;

  /// "dotted quarter" — add "note" or "rest" as needed.
  String get americanName =>
      dotted ? 'dotted ${noteValue.americanName}' : noteValue.americanName;

  /// "dotted crotchet".
  String get britishName =>
      dotted ? 'dotted ${noteValue.britishName}' : noteValue.britishName;

  @override
  bool operator ==(Object other) =>
      other is RhythmicValue &&
      other.noteValue == noteValue &&
      other.dotted == dotted;

  @override
  int get hashCode => Object.hash(noteValue, dotted);

  @override
  String toString() => americanName;
}
