/// Turns a recorded, monophonic sung phrase into notes (ADR 0011).
///
/// Pure Dart, no runtime dependencies. Spelling is not done here: pass
/// [SungNote.midi] to `music_theory`'s `MusicalKey.spellMidi`.
library;

export 'src/pitch_analysis_types.dart';
export 'src/pitch_analyzer.dart';
