import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'exercise.dart';

/// "Play D♭": find a note named with a sharp or flat (or a natural).
final class FindNoteQuestion extends KeyQuestion {
  const FindNoteQuestion(this.note);

  /// Octave is ignored: any key with this pitch class counts.
  final Note note;

  @override
  String get prompt => 'Play ${note.displayName}.';

  @override
  AnswerFeedback check(int midi) {
    if (PitchClass(midi) == note.pitchClass) {
      final other = [
        for (final n in Note.fromMidi(midi).enharmonicSpellings)
          if (n.letter != note.letter && n.accidental.alteration.abs() <= 1) n,
      ];
      return AnswerFeedback(
        correct: true,
        message: other.isEmpty
            ? 'Yes, that is ${note.displayName}.'
            : 'Yes. ${note.displayName} is the same key as '
                  '${other.first.displayName}.',
      );
    }
    return AnswerFeedback(correct: false, message: _hint);
  }

  String get _hint {
    final natural = Note.natural(note.letter, 4).displayName;
    return switch (note.accidental.alteration) {
      1 =>
        'Not that one. A sharp is one half step above: find $natural, then '
            'go to the very next key to the right.',
      -1 =>
        'Not that one. A flat is one half step below: find $natural, then go '
            'to the very next key to the left.',
      _ => 'Not that one. Look for the white key $natural.',
    };
  }
}

/// Two keys are marked and played: is it a half step or a whole step?
final class StepSizeQuestion extends ChoiceQuestion {
  const StepSizeQuestion(this.from, this.to);

  final int from;
  final int to;

  int get semitones => (to - from).abs();

  @override
  String get prompt => 'Half step or whole step?';

  @override
  Set<int> get markedKeys => {from, to};

  @override
  List<int> get sound => [from, to];

  @override
  List<String> get options => const ['Half step', 'Whole step'];

  @override
  AnswerFeedback choose(int index) {
    final correctIndex = semitones == 1 ? 0 : 1;
    final between = semitones == 1
        ? 'There is no key between them'
        : 'There is exactly one key between them';
    return AnswerFeedback(
      correct: index == correctIndex,
      message:
          '$between, so it is a ${semitones == 1 ? 'half' : 'whole'} step '
          '($semitones semitone${semitones == 1 ? '' : 's'}).',
    );
  }
}

/// "Play D♭" for a mix of sharps, flats and naturals.
final class FindNoteExercise extends ExerciseGenerator {
  const FindNoteExercise({
    required this.noteNames,
    required this.firstMidi,
    required this.lastMidi,
  });

  /// Without octave, e.g. ['C#', 'Db', 'F#', 'Bb', 'E'].
  final List<String> noteNames;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final name in [...noteNames]..shuffle(random))
      FindNoteQuestion(Note.parse('${name}4')),
  ];
}

/// Half or whole step between neighbouring keys.
final class StepSizeExercise extends ExerciseGenerator {
  const StepSizeExercise({
    this.count = 8,
    required this.firstMidi,
    required this.lastMidi,
  });

  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    // Equal numbers of half and whole steps, in random order; include the
    // white-key half steps E–F and B–C, which beginners often miss.
    final sizes = [for (var i = 0; i < count; i++) i.isEven ? 1 : 2]
      ..shuffle(random);
    final questions = <ExerciseQuestion>[];
    var halfSteps = 0;
    for (final size in sizes) {
      final int from;
      if (size == 1 && halfSteps++ < 2) {
        from = halfSteps == 1 ? 64 : 71; // E–F, then B–C
      } else {
        from = firstMidi + random.nextInt(lastMidi - firstMidi - size + 1);
      }
      final up = random.nextBool();
      questions.add(
        up
            ? StepSizeQuestion(from, from + size)
            : StepSizeQuestion(from + size, from),
      );
    }
    return questions;
  }
}
