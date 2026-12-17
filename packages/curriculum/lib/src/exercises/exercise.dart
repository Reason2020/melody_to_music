import 'dart:math';

import 'package:music_theory/music_theory.dart';

import '../model/rhythm_ref.dart';
import 'keyboard_landmarks.dart';

/// The result of checking one answer. Mistakes are information, not failure:
/// [message] always explains what happened.
final class AnswerFeedback {
  const AnswerFeedback({required this.correct, required this.message});

  final bool correct;
  final String message;
}

/// One question of an exercise.
///
/// A question can mark keys on the keyboard and play sounds; it is answered
/// on the keyboard ([KeyQuestion], [KeysQuestion]), by picking an option
/// ([ChoiceQuestion]) or by building a rhythm ([RhythmBuildQuestion]).
sealed class ExerciseQuestion {
  const ExerciseQuestion();

  String get prompt;

  /// Keys marked on the keyboard while the question is shown.
  Set<int> get markedKeys => const {};

  /// Notes played when the question appears (and on "play again").
  List<int> get sound => const [];

  /// Whether [sound] is played together (harmonic) or one after another.
  bool get harmonic => false;

  /// Chords played one after another when the question appears (and on
  /// "play again"), e.g. a phrase ending in a cadence. Played after [sound].
  List<List<int>> get chordSequence => const [];

  /// A rhythm played when the question appears (and on "play again"),
  /// over the metronome. Null for questions without rhythm.
  RhythmRef? get rhythm => null;

  /// Whether the question has anything to play.
  bool get hasSound =>
      sound.isNotEmpty || chordSequence.isNotEmpty || rhythm != null;

  /// Whether to show the keyboard. Ear-training questions hide it so the
  /// answer is not visible.
  bool get showKeyboard => true;
}

/// Answered by pressing a key.
abstract class KeyQuestion extends ExerciseQuestion {
  const KeyQuestion();

  AnswerFeedback check(int midi);
}

/// Answered by selecting several keys and then checking them together, e.g.
/// building a chord. Pressing a key toggles it.
abstract class KeysQuestion extends ExerciseQuestion {
  const KeysQuestion();

  /// One set of keys that answers the question (used by tests to make sure
  /// every question can be answered on its keyboard).
  Set<int> get exampleAnswer;

  AnswerFeedback check(Set<int> keys);
}

/// Answered by adding note values until the bar(s) are full, e.g. "complete
/// the bar". Any answer that fills [bars] bars exactly, without a note
/// running over a barline, is right; there is no single stored answer.
abstract class RhythmBuildQuestion extends ExerciseQuestion {
  const RhythmBuildQuestion();

  TimeSignature get meter;

  /// Notes and rests already in place, before the learner's values.
  List<TimedEvent> get given;

  /// How many bars the finished rhythm fills.
  int get bars;

  /// Values the learner can add.
  List<RhythmicValue> get palette;

  /// One right answer (used by tests to make sure every question can be
  /// answered with the palette).
  List<RhythmicValue> get exampleAnswer;

  /// Checks [given] followed by notes of the [added] values.
  AnswerFeedback check(List<RhythmicValue> added);

  @override
  bool get showKeyboard => false;
}

/// Answered by choosing one of [options].
abstract class ChoiceQuestion extends ExerciseQuestion {
  const ChoiceQuestion();

  List<String> get options;

  AnswerFeedback choose(int index);
}

/// "Play a D": answered by pressing a key. Any octave counts.
final class FindKeyQuestion extends KeyQuestion {
  const FindKeyQuestion(this.letter);

  final NoteLetter letter;

  @override
  String get prompt => 'Play ${_article(letter)} ${letter.symbol}.';

  @override
  AnswerFeedback check(int midi) {
    if (PitchClass(midi).isBlackKey) {
      final sharp = Note.fromMidi(midi).displayName;
      final flat = Note.fromMidi(
        midi,
        prefer: AccidentalPreference.flats,
      ).displayName;
      return AnswerFeedback(
        correct: false,
        message:
            'That was a black key ($sharp / $flat). '
            '${landmarkFor(letter)}',
      );
    }
    final played = Note.fromMidi(midi);
    if (played.letter == letter) {
      return AnswerFeedback(
        correct: true,
        message: 'Yes, that is ${played.displayNameWithOctave}.',
      );
    }
    return AnswerFeedback(
      correct: false,
      message: 'That was ${played.displayName}. ${landmarkFor(letter)}',
    );
  }
}

/// "Which note is this?": a white key is marked and the learner picks its
/// letter.
final class NameKeyQuestion extends ChoiceQuestion {
  const NameKeyQuestion(this.midi);

  /// A white key.
  final int midi;

  NoteLetter get answer => Note.fromMidi(midi).letter;

  @override
  String get prompt => 'Which note is the marked key?';

  @override
  Set<int> get markedKeys => {midi};

  /// The letters offered, in alphabet order starting from C.
  List<NoteLetter> get letters => NoteLetter.values;

  @override
  List<String> get options => [for (final l in letters) l.symbol];

  @override
  AnswerFeedback choose(int index) => check(letters[index]);

  AnswerFeedback check(NoteLetter chosen) => chosen == answer
      ? AnswerFeedback(
          correct: true,
          message: 'Yes, it is ${answer.symbol}. ${landmarkFor(answer)}',
        )
      : AnswerFeedback(
          correct: false,
          message:
              'Not ${chosen.symbol}: this key is ${answer.symbol}. '
              '${landmarkFor(answer)}',
        );
}

/// Produces the questions of an exercise. Generation is seeded so that a
/// given seed always gives the same questions (reproducible and testable).
abstract class ExerciseGenerator {
  const ExerciseGenerator();

  /// The keyboard range the questions use.
  int get firstMidi;
  int get lastMidi;

  List<ExerciseQuestion> generate(Random random);
}

/// "Play a D", for every letter, in shuffled order.
final class FindWhiteKeyExercise extends ExerciseGenerator {
  const FindWhiteKeyExercise({required this.firstMidi, required this.lastMidi});

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final letter in _shuffledLetters(random)) FindKeyQuestion(letter),
  ];
}

/// "Which note is the marked key?", once per letter, in shuffled order.
final class NameWhiteKeyExercise extends ExerciseGenerator {
  const NameWhiteKeyExercise({required this.firstMidi, required this.lastMidi});

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final whites = [
      for (var m = firstMidi; m <= lastMidi; m++)
        if (!PitchClass(m).isBlackKey) m,
    ];
    return [
      for (final letter in _shuffledLetters(random))
        NameKeyQuestion(
          // A random white key with this letter in range.
          (whites.where((m) => Note.fromMidi(m).letter == letter).toList()
                ..shuffle(random))
              .first,
        ),
    ];
  }
}

/// All seven letters, each once, shuffled.
List<NoteLetter> _shuffledLetters(Random random) =>
    [...NoteLetter.values]..shuffle(random);

String _article(NoteLetter letter) =>
    // "an A", "an E", "an F" (ef); "a B", "a C", "a D", "a G".
    const {NoteLetter.a, NoteLetter.e, NoteLetter.f}.contains(letter)
    ? 'an'
    : 'a';
