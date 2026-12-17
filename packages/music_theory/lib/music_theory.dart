/// Pure Dart music theory engine for Melody to Music.
///
/// Conventions (scientific pitch notation, C4 = MIDI 60, A4 = 440 Hz equal
/// temperament, interval naming, rhythm at 480 ticks per quarter note) are
/// documented in docs/theory-conventions.md at the repository root.
library;

export 'src/chord/chord.dart';
export 'src/chord/chord_type.dart';
export 'src/exceptions.dart';
export 'src/harmony/harmonic_function.dart';
export 'src/harmony/musical_key.dart';
export 'src/harmony/progression.dart';
export 'src/harmony/roman_numeral.dart';
export 'src/interval/interval.dart';
export 'src/interval/interval_quality.dart';
export 'src/pitch/accidental.dart';
export 'src/pitch/note.dart';
export 'src/pitch/note_letter.dart';
export 'src/pitch/pitch_class.dart';
export 'src/scale/scale.dart';
export 'src/scale/scale_type.dart';
export 'src/time/note_value.dart';
export 'src/time/tempo.dart';
export 'src/time/time_signature.dart';
export 'src/time/timed_sequence.dart';
