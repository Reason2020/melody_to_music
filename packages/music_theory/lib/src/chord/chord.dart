import '../exceptions.dart';
import '../interval/interval.dart';
import '../pitch/note.dart';
import '../pitch/pitch_class.dart';
import 'chord_type.dart';

/// A [ChordType] built on a spelled root, in a given inversion: C major,
/// F♯m7, B♭/D (B♭ major, first inversion).
///
/// Every tone is spelled by transposing the root by the tone's interval, so a
/// tertian chord in root position skips one letter between tones: E major is
/// E G♯ B (not E A♭ B), and B°7 is B D F A♭ (not B D F G♯).
///
/// The root carries an octave. [notes] is the chord in close position: in root
/// position the tones go up from the root; each inversion moves the lowest tone
/// up an octave, so C4 major in first inversion is E4 G4 C5.
final class Chord {
  Chord._(this.root, this.type, this.inversion, this.tones, this.notes);

  /// Builds the chord, or throws [SpellingOutOfRangeException] when a tone
  /// would need more than a double sharp or flat (e.g. B♯ augmented, whose
  /// 5th would be F triple sharp). Throws [RangeError] for an inversion the
  /// chord does not have (a triad has inversions 0–2, a seventh chord 0–3).
  factory Chord(Note root, ChordType type, {int inversion = 0}) {
    RangeError.checkValueInInterval(inversion, 0, type.size - 1, 'inversion');
    final List<Note> tones;
    try {
      tones = List.unmodifiable(type.intervals.map(root.transpose));
    } on SpellingOutOfRangeException {
      throw SpellingOutOfRangeException(
        '${root.displayName}${type.symbol} would need more than a double '
        'sharp or flat. Try its enharmonic root instead.',
      );
    }
    final notes = List<Note>.unmodifiable([
      ...tones.skip(inversion),
      for (final tone in tones.take(inversion))
        Note(tone.letter, tone.accidental, tone.octave + 1),
    ]);
    return Chord._(root, type, inversion, tones, notes);
  }

  final Note root;
  final ChordType type;

  /// 0 = root position, 1 = first inversion (3rd in the bass), 2 = second
  /// inversion (5th in the bass), 3 = third inversion (7th in the bass).
  final int inversion;

  /// The chord tones in root position, root first: root, 3rd, 5th (, 7th).
  final List<Note> tones;

  /// The chord as played, lowest note first: close position in [inversion].
  final List<Note> notes;

  /// The lowest note.
  Note get bass => notes.first;

  /// Interval above the root of each tone (same order as [tones]).
  List<Interval> get intervals => type.intervals;

  /// Lead-sheet symbol, e.g. "C", "F♯m7", "B♭ø7"; inversions add the bass
  /// after a slash: "C/E", "G7/F".
  String get symbol {
    final base = '${root.displayName}${type.symbol}';
    return inversion == 0 ? base : '$base/${bass.displayName}';
  }

  /// English name such as "F♯ minor seventh" or "C major triad".
  String get name => '${root.displayName} ${type.name}';

  /// "root position", "first inversion", "second inversion" or "third
  /// inversion".
  String get inversionName => switch (inversion) {
    0 => 'root position',
    1 => 'first inversion',
    2 => 'second inversion',
    _ => 'third inversion',
  };

  /// The same chord in another inversion.
  Chord inverted(int inversion) => Chord(root, type, inversion: inversion);

  /// The pitch classes the chord sounds, whatever the spelling.
  Set<PitchClass> get pitchClasses => {for (final n in tones) n.pitchClass};

  /// True when [notes] sound exactly this chord's pitch classes, in any
  /// octave, order or doubling. Use it for keys pressed on the keyboard, which
  /// have no spelling.
  bool soundsLike(Iterable<Note> notes) {
    final played = {for (final n in notes) n.pitchClass};
    return played.length == pitchClasses.length &&
        played.containsAll(pitchClasses);
  }

  /// The index in [tones] (0 = root) of the tone spelled like [note], ignoring
  /// octave, or null if [note] is not a chord tone. Spelling matters: A♭ is
  /// the 7th of B°7, G♯ is not in it.
  int? toneIndexOf(Note note) {
    for (var i = 0; i < tones.length; i++) {
      if (_sameSpelling(tones[i], note)) return i;
    }
    return null;
  }

  /// Every chord the spelled [notes] form, in any octave, order or doubling.
  ///
  /// The lowest-sounding note decides the inversion, and the root's octave is
  /// chosen so that [notes] of the result starts on that bass note (so a
  /// close-position voicing comes back unchanged). Chords are matched by
  /// spelling, so C E G♯ is C augmented but C E A♭ is A♭ augmented in first
  /// inversion. Usually there is one answer; suspended chords can have two
  /// (C D G is Csus2 and also Gsus4 in second inversion). Results with the
  /// root in the bass come first, then in [ChordType.values] order. Returns an
  /// empty list when the notes form none of the known chord types.
  static List<Chord> identify(Iterable<Note> notes) {
    final list = notes.toList();
    if (list.isEmpty) return const [];
    final lowest = list.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final spellings = <Note>[];
    for (final n in list) {
      if (!spellings.any((s) => _sameSpelling(s, n))) spellings.add(n);
    }
    final matches = <Chord>[];
    for (final candidateRoot in spellings) {
      for (final type in ChordType.values) {
        if (type.size != spellings.length) continue;
        final Chord chord;
        try {
          chord = Chord(candidateRoot, type);
        } on SpellingOutOfRangeException {
          continue;
        }
        if (!spellings.every((s) => chord.toneIndexOf(s) != null)) continue;
        // Place the root so that the chord's close voicing starts on the
        // actual bass note.
        final bassIndex = chord.toneIndexOf(lowest)!;
        final root = lowest.transpose(
          type.intervals[bassIndex],
          descending: true,
        );
        matches.add(Chord(root, type, inversion: bassIndex));
      }
    }
    final typeOrder = ChordType.values;
    matches.sort((a, b) {
      final byInversion = (a.inversion == 0 ? 0 : 1).compareTo(
        b.inversion == 0 ? 0 : 1,
      );
      if (byInversion != 0) return byInversion;
      return typeOrder.indexOf(a.type).compareTo(typeOrder.indexOf(b.type));
    });
    return matches;
  }

  static bool _sameSpelling(Note a, Note b) =>
      a.letter == b.letter && a.accidental == b.accidental;

  @override
  bool operator ==(Object other) =>
      other is Chord &&
      other.root == root &&
      other.type == type &&
      other.inversion == inversion;

  @override
  int get hashCode => Object.hash(root, type, inversion);

  @override
  String toString() => symbol;
}
