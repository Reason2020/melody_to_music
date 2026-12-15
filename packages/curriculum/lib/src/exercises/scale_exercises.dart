import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'exercise.dart';
import 'interval_teaching.dart';
import 'mode_teaching.dart';
import 'scale_teaching.dart';

/// "In D major, which note is the 3rd?" The options include the right
/// spelling, enharmonic respellings and the same letter with other
/// accidentals, so the learner must spell, not just find the key.
final class SpellScaleNoteQuestion extends ChoiceQuestion {
  SpellScaleNoteQuestion(this.scale, this.degree, this.choices)
    : answer = scale.degree(degree);

  final Scale scale;
  final int degree;
  final Note answer;

  /// Distinct by name; exactly one has [answer]'s name.
  final List<Note> choices;

  @override
  String get prompt =>
      'In ${scale.name}, what is the ${shortNumber(degree)} note called?';

  @override
  Set<int> get markedKeys => {scale.tonic.midi};

  @override
  List<String> get options => [for (final c in choices) c.displayName];

  @override
  AnswerFeedback choose(int index) {
    final chosen = choices[index];
    final why = explainScaleDegree(scale, degree);
    if (chosen.displayName == answer.displayName) {
      return AnswerFeedback(correct: true, message: 'Yes. $why');
    }
    final sameKey = chosen.pitchClass == answer.pitchClass;
    return AnswerFeedback(
      correct: false,
      message: sameKey
          ? '${chosen.displayName} is the right key but the wrong name. $why'
          : 'Not ${chosen.displayName}. $why',
    );
  }
}

/// "Play the 4th note of D major, starting from D4": answered on the
/// keyboard. Any key with the right pitch counts; the feedback names it.
final class FindScaleNoteQuestion extends KeyQuestion {
  FindScaleNoteQuestion(this.scale, this.degree)
    : target = scale.degree(degree);

  final Scale scale;
  final int degree;
  final Note target;

  @override
  String get prompt =>
      'Play the ${shortNumber(degree)} note of ${scale.name}, going up from '
      '${scale.tonic.displayNameWithOctave}.';

  @override
  Set<int> get markedKeys => {scale.tonic.midi};

  @override
  AnswerFeedback check(int midi) {
    if (midi == target.midi) {
      return AnswerFeedback(
        correct: true,
        message:
            'Yes: ${target.displayNameWithOctave}. '
            '${explainScaleDegree(scale, degree)}',
      );
    }
    final upTo = scale
        .ascending()
        .take(degree)
        .map((n) => n.displayName)
        .join(' ');
    final steps = scale.steps.take(degree - 1).map(stepLabel).join(' ');
    return AnswerFeedback(
      correct: false,
      message:
          'You played ${Note.fromMidi(midi).displayNameWithOctave}. Count up '
          'from ${scale.tonic.displayName} with the pattern $steps: $upTo.',
    );
  }
}

/// Ear training: a scale is played going up (keyboard hidden). Which of
/// [choices] is it?
final class HearScaleQuestion extends ChoiceQuestion {
  HearScaleQuestion(this.scale, this.choices);

  final Scale scale;
  final List<ScaleType> choices;

  @override
  String get prompt => 'Listen to the scale. Which kind is it?';

  @override
  bool get showKeyboard => false;

  @override
  List<int> get sound => [for (final n in scale.ascending()) n.midi];

  @override
  List<String> get options => [for (final c in choices) c.name];

  @override
  AnswerFeedback choose(int index) {
    final chosen = choices[index];
    final n = _tellingDegree;
    final interval = scale.type.degrees[n - 1];
    final hint = scale.type.family == ScaleFamily.mode
        ? explainMode(scale)
        : 'Its ${shortNumber(n)} note is a ${interval.fullName} '
              '(${interval.semitones} semitones) above the first.';
    return chosen == scale.type
        ? AnswerFeedback(
            correct: true,
            message: 'Yes, ${scale.type.name}. $hint',
          )
        : AnswerFeedback(
            correct: false,
            message:
                'It was ${scale.type.name}. $hint Play it again and listen '
                'to the ${shortNumber(n)} note.',
          );
  }

  /// The degree to listen for: what sets a mode apart from major or minor,
  /// otherwise the first degree in which the choices differ (the 3rd for major
  /// and minor, the 7th for natural and harmonic minor).
  int get _tellingDegree {
    if (scale.type.family == ScaleFamily.mode) {
      final altered = modeAlterations(scale.type);
      return altered.isEmpty ? 3 : altered.first.$1;
    }
    for (var i = 0; i < scale.type.length; i++) {
      if (choices.any((c) => c.degrees[i] != scale.type.degrees[i])) {
        return i + 1;
      }
    }
    return 3;
  }
}

/// Up to four names for [answer]: itself, its enharmonic spellings with at
/// most one accidental, and its letter with ♭, ♮ or ♯. Shuffled, distinct by
/// name.
List<Note> spellingChoices(Note answer, Random random) {
  final byName = <String, Note>{answer.displayName: answer};
  final others = [
    for (final e in answer.enharmonicSpellings)
      if (e.accidental.alteration.abs() <= 1) e,
    for (final alteration in const [-1, 0, 1])
      Note(answer.letter, Accidental.fromAlteration(alteration), answer.octave),
  ]..shuffle(random);
  for (final n in others) {
    if (byName.length == 4) break;
    byName.putIfAbsent(n.displayName, () => n);
  }
  return byName.values.toList()..shuffle(random);
}

final class SpellScaleNoteExercise extends ExerciseGenerator {
  const SpellScaleNoteExercise({
    required this.tonicNames,
    this.typeId = 'major',
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> tonicNames;
  final String typeId;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final type = ScaleType.byId(typeId)!;
    final tonics = [...tonicNames.map(Note.parse)]..shuffle(random);
    return [
      for (var i = 0; i < count; i++)
        _question(Scale(tonics[i % tonics.length], type), random),
    ];
  }

  /// Prefers a degree with an accidental, where spelling matters most.
  SpellScaleNoteQuestion _question(Scale scale, Random random) {
    final degrees = [for (var n = 2; n <= scale.notes.length; n++) n];
    final altered = degrees
        .where((n) => scale.degree(n).accidental != Accidental.natural)
        .toList();
    final pool = altered.isEmpty ? degrees : altered;
    final degree = pool[random.nextInt(pool.length)];
    return SpellScaleNoteQuestion(
      scale,
      degree,
      spellingChoices(scale.degree(degree), random),
    );
  }
}

final class FindScaleNoteExercise extends ExerciseGenerator {
  const FindScaleNoteExercise({
    required this.tonicNames,
    this.typeId = 'major',
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> tonicNames;
  final String typeId;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final type = ScaleType.byId(typeId)!;
    final tonics = tonicNames.map(Note.parse).toList();
    final degrees = [for (var n = 2; n <= type.length + 1; n++) n]
      ..shuffle(random);
    return [
      for (var i = 0; i < count; i++)
        FindScaleNoteQuestion(
          Scale(tonics[random.nextInt(tonics.length)], type),
          degrees[i % degrees.length],
        ),
    ];
  }
}

final class HearScaleExercise extends ExerciseGenerator {
  const HearScaleExercise({
    this.typeIds = const ['major', 'natural_minor'],
    this.count = 6,
    this.lowest = 55,
    this.highest = 67,
    this.tonicNames,
  });

  final List<String> typeIds;
  final int count;

  /// Range of the tonic (MIDI). The scale goes an octave up from it.
  final int lowest;
  final int highest;

  /// Tonics to choose from instead of the range, e.g. ['D4', 'A3']. Use it
  /// for scales whose feedback names notes, to avoid double flats.
  final List<String>? tonicNames;

  @override
  int get firstMidi => 48;
  @override
  int get lastMidi => 84;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final types = typeIds.map((id) => ScaleType.byId(id)!).toList();
    final order = [for (var i = 0; i < count; i++) types[i % types.length]]
      ..shuffle(random);
    return [
      for (final type in order)
        HearScaleQuestion(
          Scale(switch (tonicNames) {
            final names? => Note.parse(names[random.nextInt(names.length)]),
            null => Note.fromMidi(
              lowest + random.nextInt(highest - lowest + 1),
              prefer: AccidentalPreference.flats,
            ),
          }, type),
          types,
        ),
    ];
  }
}
