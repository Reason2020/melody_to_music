import 'dart:math' as math;

import '../exceptions.dart';
import '../interval/interval.dart';
import 'accidental.dart';
import 'note_letter.dart';
import 'pitch_class.dart';

/// Which accidental to prefer when choosing a spelling for a black key.
enum AccidentalPreference { sharps, flats }

/// A spelled note: letter + accidental + octave, e.g. C♯4 or D♭4.
///
/// Spelling is identity: C♯4 and D♭4 are different notes that sound the same
/// (they are *enharmonic*). Use [isEnharmonicWith] to compare sound, `==` to
/// compare spelling.
///
/// Octaves use scientific pitch notation: C4 is middle C (MIDI 60), and the
/// octave number belongs to the letter, so B♯3 sounds like C4 and C♭4 sounds
/// like B3.
final class Note implements Comparable<Note> {
  const Note(this.letter, this.accidental, this.octave);

  /// Natural note shorthand: `Note.natural(NoteLetter.c, 4)` is C4.
  const Note.natural(this.letter, this.octave)
    : accidental = Accidental.natural;

  /// Parses notation such as `C4`, `F#3`, `Bb5`, `E♭4`, `G##2`, `Dx3`, `Cb-1`.
  /// The letter must be upper case.
  factory Note.parse(String text) {
    final match = _pattern.firstMatch(text.trim());
    if (match == null) {
      throw InvalidNotationException(
        '"$text" is not a note. Expected a letter A–G, an optional accidental '
        'and an octave number, e.g. "C#4".',
      );
    }
    return Note(
      NoteLetter.parse(match.group(1)!),
      Accidental.parse(match.group(2) ?? ''),
      int.parse(match.group(3)!),
    );
  }

  /// Chooses a conventional spelling for a MIDI note number: a natural for
  /// white keys, otherwise a single sharp or flat according to [prefer].
  ///
  /// This is a display convenience for context-free notes (e.g. a key tapped on
  /// the keyboard). Inside a key, scale or chord, spelling comes from theory,
  /// not from this method.
  factory Note.fromMidi(
    int midi, {
    AccidentalPreference prefer = AccidentalPreference.sharps,
  }) {
    final pitchClass = midi % 12;
    final octave = (midi - pitchClass) ~/ 12 - 1;
    for (final letter in NoteLetter.values) {
      if (letter.naturalPitchClass == pitchClass) {
        return Note.natural(letter, octave);
      }
    }
    return switch (prefer) {
      AccidentalPreference.sharps => Note(
        NoteLetter.values.lastWhere((l) => l.naturalPitchClass < pitchClass),
        Accidental.sharp,
        octave,
      ),
      AccidentalPreference.flats => Note(
        NoteLetter.values.firstWhere((l) => l.naturalPitchClass > pitchClass),
        Accidental.flat,
        octave,
      ),
    };
  }

  static final RegExp _pattern = RegExp(
    r'^([A-G])(bb|b|##|#|x|♭♭|♭|♯♯|♯|𝄫|𝄪|♮)?(-?\d+)$',
    unicode: true,
  );

  final NoteLetter letter;
  final Accidental accidental;
  final int octave;

  /// MIDI note number. C4 = 60, A4 = 69. May fall outside 0–127 for extreme
  /// notes; check [isInMidiRange] before sending it to a synthesizer.
  int get midi =>
      (octave + 1) * 12 + letter.naturalPitchClass + accidental.alteration;

  bool get isInMidiRange => midi >= 0 && midi <= 127;

  PitchClass get pitchClass => PitchClass(midi);

  /// Position on the staff, counting letter names only (C0 = 0, D0 = 1, …).
  /// Used to measure interval *numbers*, which ignore accidentals.
  int get staffPosition => octave * 7 + letter.index;

  /// Frequency in hertz in twelve-tone equal temperament, tuned so that A4 is
  /// [a4] Hz.
  double frequency({double a4 = 440}) =>
      a4 * math.pow(2, (midi - 69) / 12).toDouble();

  /// True when both notes sound the same pitch (same MIDI number), regardless
  /// of spelling.
  bool isEnharmonicWith(Note other) => midi == other.midi;

  /// Signed distance in semitones from this note to [other].
  int semitonesTo(Note other) => other.midi - midi;

  /// Every spelling of this exact pitch using at most a double accidental,
  /// ordered from lowest letter position to highest. Includes this note.
  List<Note> get enharmonicSpellings {
    final result = <Note>[];
    for (
      var position = staffPosition - 2;
      position <= staffPosition + 2;
      position++
    ) {
      final candidate = _spell(position, midi);
      if (candidate != null) result.add(candidate);
    }
    return result;
  }

  /// The note [interval] above this one (or below, if [descending]).
  ///
  /// The letter moves by the interval's number and the accidental is whatever
  /// makes the semitone distance correct, so a major third above E is G♯,
  /// never A♭.
  ///
  /// Throws [SpellingOutOfRangeException] when the result would need more than
  /// a double accidental (e.g. an augmented second above G𝄪).
  Note transpose(Interval interval, {bool descending = false}) {
    final direction = descending ? -1 : 1;
    final position = staffPosition + direction * (interval.number - 1);
    final target = midi + direction * interval.semitones;
    final result = _spell(position, target);
    if (result == null) {
      throw SpellingOutOfRangeException(
        '${interval.name} ${descending ? 'below' : 'above'} $this would need '
        'more than a double accidental.',
      );
    }
    return result;
  }

  /// Spells [midi] on the given staff position, or returns null if that needs
  /// more than a double accidental.
  static Note? _spell(int staffPosition, int midi) {
    final letterIndex = staffPosition % 7;
    final octave = (staffPosition - letterIndex) ~/ 7;
    final letter = NoteLetter.values[letterIndex];
    final naturalMidi = (octave + 1) * 12 + letter.naturalPitchClass;
    final alteration = midi - naturalMidi;
    if (alteration.abs() > Accidental.maxAlteration) return null;
    return Note(letter, Accidental.fromAlteration(alteration), octave);
  }

  /// Letter and accidental without the octave, using display symbols: `C♯`.
  String get displayName => '${letter.symbol}${accidental.symbol}';

  /// Full display name with octave: `C♯4`.
  String get displayNameWithOctave => '$displayName$octave';

  /// Orders by sounding pitch, then by staff position (so B♯3 sorts before C4).
  @override
  int compareTo(Note other) {
    final byPitch = midi.compareTo(other.midi);
    return byPitch != 0
        ? byPitch
        : staffPosition.compareTo(other.staffPosition);
  }

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.letter == letter &&
      other.accidental == accidental &&
      other.octave == octave;

  @override
  int get hashCode => Object.hash(letter, accidental, octave);

  /// ASCII form that [Note.parse] accepts, e.g. `C#4`.
  @override
  String toString() => '${letter.symbol}${accidental.ascii}$octave';
}
