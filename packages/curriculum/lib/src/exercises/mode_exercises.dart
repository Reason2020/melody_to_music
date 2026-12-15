import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'exercise.dart';
import 'mode_teaching.dart';

/// "Play only white keys from D to D. Which mode is it?"
final class WhiteKeyModeQuestion extends ChoiceQuestion {
  WhiteKeyModeQuestion(this.mode)
    : scale = Scale(
        Scale(
          Note.parse('C4'),
          ScaleType.major,
        ).degree(ScaleType.modes.indexOf(mode) + 1),
        mode,
      );

  final ScaleType mode;

  /// The mode on its white-key tonic, from C4 to B4.
  final Scale scale;

  @override
  String get prompt {
    final name = scale.tonic.displayName;
    return 'Only white keys, from $name up to the next $name: which mode is '
        'it?';
  }

  @override
  Set<int> get markedKeys => {scale.tonic.midi, scale.tonic.midi + 12};

  @override
  List<int> get sound => [for (final n in scale.ascending()) n.midi];

  @override
  List<String> get options => [for (final m in ScaleType.modes) m.name];

  @override
  AnswerFeedback choose(int index) {
    final chosen = ScaleType.modes[index];
    return chosen == mode
        ? AnswerFeedback(
            correct: true,
            message: 'Yes, ${scale.name}. ${explainMode(scale)}',
          )
        : AnswerFeedback(
            correct: false,
            message:
                'Not ${chosen.name}. Count the white keys up from C in the '
                'order ${ScaleType.modes.map((m) => m.name).join(', ')}.',
          );
  }
}

/// "How does G Mixolydian differ from G major?"
final class ModeColourQuestion extends ChoiceQuestion {
  const ModeColourQuestion(this.scale, this.choices);

  final Scale scale;

  /// Modes whose colours are offered, distinct.
  final List<ScaleType> choices;

  @override
  String get prompt =>
      'Compared with ${scale.tonic.displayName} '
      '${modeReference(scale.type).name}, what is different in '
      '${scale.name}?';

  @override
  Set<int> get markedKeys => {scale.tonic.midi};

  @override
  List<int> get sound => [for (final n in scale.ascending()) n.midi];

  @override
  List<String> get options => [for (final c in choices) modeColour(c)];

  @override
  AnswerFeedback choose(int index) {
    final why = explainMode(scale);
    return choices[index] == scale.type
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(
            correct: false,
            message: 'Not a ${modeColour(choices[index])}. $why',
          );
  }
}

/// Each mode once, on the white keys, in shuffled order.
final class WhiteKeyModeExercise extends ExerciseGenerator {
  const WhiteKeyModeExercise({
    this.count = 7,
    required this.firstMidi,
    required this.lastMidi,
  });

  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final mode in ([...ScaleType.modes]..shuffle(random)).take(count))
      WhiteKeyModeQuestion(mode),
  ];
}

/// The five modes that differ from major and natural minor, on given tonics.
final class ModeColourExercise extends ExerciseGenerator {
  const ModeColourExercise({
    required this.tonicNames,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> tonicNames;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final modes = [
      for (final m in ScaleType.modes)
        if (modeAlterations(m).isNotEmpty) m,
    ];
    return [
      for (final mode in [...modes]..shuffle(random))
        ModeColourQuestion(
          Scale(
            Note.parse(tonicNames[random.nextInt(tonicNames.length)]),
            mode,
          ),
          [...modes]..shuffle(random),
        ),
    ];
  }
}
