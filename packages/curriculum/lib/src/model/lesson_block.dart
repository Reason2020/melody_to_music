import 'package:music_theory/music_theory.dart';

import '../exercises/exercise.dart';
import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../exercises/rhythm_rule.dart';
import 'rhythm_ref.dart';

/// One piece of a lesson section. Blocks are data; the app decides how to
/// show them.
sealed class LessonBlock {
  const LessonBlock();

  /// Whether the learner must finish this block before moving on.
  bool get requiresCompletion => false;
}

/// Explanatory text. Paragraphs are separated by blank lines.
final class TextBlock extends LessonBlock {
  const TextBlock(this.text);

  final String text;
}

/// A playable keyboard, optionally with marked keys, to look at and try.
final class KeyboardDemoBlock extends LessonBlock {
  const KeyboardDemoBlock({
    required this.caption,
    required this.firstMidi,
    required this.lastMidi,
    this.highlighted = const {},
    this.showLabels = true,
  });

  final String caption;
  final int firstMidi;
  final int lastMidi;
  final Set<int> highlighted;
  final bool showLabels;
}

/// A short sequence to listen to, shown on a keyboard as it plays.
final class ListenBlock extends LessonBlock {
  const ListenBlock({
    required this.caption,
    required this.notes,
    required this.firstMidi,
    required this.lastMidi,
    this.noteLength = const Duration(milliseconds: 500),
  });

  final String caption;
  final List<int> notes;
  final int firstMidi;
  final int lastMidi;
  final Duration noteLength;
}

/// Rhythms to choose from: tap one to hear it over the metronome (after a
/// count-in) and see it on a beat grid.
final class RhythmDemoBlock extends LessonBlock {
  const RhythmDemoBlock({
    required this.caption,
    required this.rhythms,
    this.metronome = true,
    this.countInBars = 1,
  });

  final String caption;
  final List<RhythmRef> rhythms;

  /// Whether clicks mark the beats while a rhythm plays.
  final bool metronome;

  /// Bars of clicks before the rhythm starts.
  final int countInBars;
}

/// Intervals from one root: tap an interval to hear it and see it.
final class IntervalDemoBlock extends LessonBlock {
  const IntervalDemoBlock({
    required this.caption,
    required this.root,
    required this.intervalNames,
    required this.firstMidi,
    required this.lastMidi,
  });

  final String caption;

  /// Spelled root, e.g. 'C4'.
  final String root;

  /// e.g. ['M2', 'M3', 'P4', 'P5'].
  final List<String> intervalNames;
  final int firstMidi;
  final int lastMidi;
}

/// A table of intervals and their sizes. Sizes are computed by the theory
/// engine when shown, never written by hand.
final class IntervalTableBlock extends LessonBlock {
  const IntervalTableBlock({required this.title, required this.intervalNames});

  final String title;
  final List<String> intervalNames;
}

/// A scale named by its spelled tonic and its [ScaleType.id], e.g.
/// `ScaleRef('G4', 'major')`.
final class ScaleRef {
  const ScaleRef(this.tonic, this.typeId);

  /// Spelled tonic with octave, e.g. 'B♭3' written as 'Bb3'.
  final String tonic;
  final String typeId;

  /// The scale, built by the theory engine.
  Scale get scale => Scale(Note.parse(tonic), ScaleType.byId(typeId)!);
}

/// Scales to choose from: tap one to hear it go up and see its notes and
/// step pattern. Names and steps come from the theory engine.
final class ScaleDemoBlock extends LessonBlock {
  const ScaleDemoBlock({
    required this.caption,
    required this.scales,
    required this.firstMidi,
    required this.lastMidi,
  });

  final String caption;
  final List<ScaleRef> scales;
  final int firstMidi;
  final int lastMidi;
}

/// The circle of fifths: tap a position to hear the major scale and see its
/// key signature and relative minor. Everything shown comes from the theory
/// engine.
final class CircleOfFifthsBlock extends LessonBlock {
  const CircleOfFifthsBlock({
    required this.caption,
    required this.firstMidi,
    required this.lastMidi,
  });

  final String caption;
  final int firstMidi;
  final int lastMidi;
}

/// A chord named by its spelled root, its [ChordType.id] and inversion, e.g.
/// `ChordRef('C4', 'major', inversion: 1)` for C/E.
final class ChordRef {
  const ChordRef(this.root, this.typeId, {this.inversion = 0});

  /// Spelled root with octave, e.g. 'Bb3'.
  final String root;
  final String typeId;
  final int inversion;

  /// The chord, built by the theory engine.
  Chord get chord =>
      Chord(Note.parse(root), ChordType.byId(typeId)!, inversion: inversion);
}

/// Chords to choose from: tap one to hear it (one note at a time, then
/// together) and see its notes, chord-tone labels and stacked intervals.
/// Everything shown comes from the theory engine.
final class ChordDemoBlock extends LessonBlock {
  const ChordDemoBlock({
    required this.caption,
    required this.chords,
    required this.firstMidi,
    required this.lastMidi,
  });

  final String caption;
  final List<ChordRef> chords;
  final int firstMidi;
  final int lastMidi;
}

/// A key named by its spelled tonic and mode, e.g. `KeyRef('G4', 'major')`.
final class KeyRef {
  const KeyRef(this.tonic, this.mode);

  /// Spelled tonic with octave; chords are built from it upward.
  final String tonic;

  /// 'major' or 'minor'.
  final String mode;

  /// The key, built by the theory engine.
  MusicalKey get key =>
      MusicalKey(Note.parse(tonic), KeyMode.values.byName(mode));
}

/// A chord progression in a key, written as Roman numerals, e.g.
/// `ProgressionRef(KeyRef('C4', 'major'), 'I IV V I')`.
final class ProgressionRef {
  const ProgressionRef(this.key, this.numerals, {this.label});

  final KeyRef key;

  /// Roman numerals separated by spaces, e.g. 'ii7 V7 I'.
  final String numerals;

  /// Optional name shown instead of the numerals, e.g. "Authentic cadence".
  final String? label;

  /// The progression, built by the theory engine.
  Progression get progression => Progression.parse(key.key, numerals);
}

/// The seven triads (or seventh chords) of a key: tap one to hear it and see
/// its Roman numeral, chord symbol, notes and function. Everything shown
/// comes from the theory engine.
final class DiatonicChordsBlock extends LessonBlock {
  const DiatonicChordsBlock({
    required this.caption,
    required this.key,
    this.sevenths = false,
    required this.firstMidi,
    required this.lastMidi,
  });

  final String caption;
  final KeyRef key;
  final bool sevenths;
  final int firstMidi;
  final int lastMidi;
}

/// Progressions to choose from: tap one to hear its chords in turn, shown on
/// the keyboard with numerals, symbols, functions and the cadence.
final class ProgressionDemoBlock extends LessonBlock {
  const ProgressionDemoBlock({
    required this.caption,
    required this.progressions,
    required this.firstMidi,
    required this.lastMidi,
  });

  final String caption;
  final List<ProgressionRef> progressions;
  final int firstMidi;
  final int lastMidi;
}

/// "Find and play every C": done when every target key has been played.
/// Wrong keys simply sound; there is no penalty.
final class KeyboardTaskBlock extends LessonBlock {
  const KeyboardTaskBlock({
    required this.instruction,
    required this.targets,
    required this.firstMidi,
    required this.lastMidi,
    required this.successMessage,
    this.showLabels = false,
  });

  final String instruction;
  final Set<int> targets;
  final int firstMidi;
  final int lastMidi;
  final String successMessage;
  final bool showLabels;

  @override
  bool get requiresCompletion => true;
}

/// A set of generated questions answered on the keyboard or by choice.
final class ExerciseBlock extends LessonBlock {
  const ExerciseBlock({
    required this.id,
    required this.title,
    required this.generator,
  });

  /// Stable id within the lesson; scores are stored under it.
  final String id;
  final String title;
  final ExerciseGenerator generator;

  @override
  bool get requiresCompletion => true;
}

/// Knowledge check: multiple-choice questions with explanations.
final class QuizBlock extends LessonBlock {
  const QuizBlock({required this.title, required this.questions});

  final String title;
  final List<QuizQuestion> questions;

  @override
  bool get requiresCompletion => true;
}

/// A small composition task checked against rules, then played back.
final class CompositionBlock extends LessonBlock {
  const CompositionBlock({
    required this.instruction,
    required this.rules,
    required this.firstMidi,
    required this.lastMidi,
    required this.successMessage,
    this.backing,
    this.rhythm,
    this.rhythmRules = const [],
  });

  final String instruction;

  /// Pitch rules; they see only the notes' sounds, in order (rests skipped).
  final List<MelodyRule> rules;
  final int firstMidi;
  final int lastMidi;
  final String successMessage;

  /// Chords played under the melody on playback, one per melody note.
  /// Not used together with [rhythm].
  final ProgressionRef? backing;

  /// When set, each note gets a value from the palette and the melody is
  /// played in time. Null: notes are played evenly, as before.
  final RhythmSpec? rhythm;

  /// Rhythm rules, checked only when [rhythm] is set.
  final List<RhythmRule> rhythmRules;

  @override
  bool get requiresCompletion => true;
}
