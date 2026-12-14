import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'keyboard_landmarks.dart';

/// The result of checking one answer. Mistakes are information, not failure:
/// [message] always explains what happened.
final class AnswerFeedback {
  const AnswerFeedback({required this.correct, required this.message});

  final bool correct;
  final String message;
}

/// One question of an exercise.
sealed class ExerciseQuestion {
  const ExerciseQuestion();

  String get prompt;
}

/// "Play a D": answered by pressing a key. Any octave counts.
final class FindKeyQuestion extends ExerciseQuestion {
  const FindKeyQuestion(this.letter);

  final NoteLetter letter;

  @override
  String get prompt => 'Play ${_article(letter)} ${letter.symbol}.';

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
final class NameKeyQuestion extends ExerciseQuestion {
  const NameKeyQuestion(this.midi);

  /// A white key.
  final int midi;

  NoteLetter get answer => Note.fromMidi(midi).letter;

  @override
  String get prompt => 'Which note is the marked key?';

  /// The choices offered, in alphabet order starting from C.
  List<NoteLetter> get options => NoteLetter.values;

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
sealed class ExerciseGenerator {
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
