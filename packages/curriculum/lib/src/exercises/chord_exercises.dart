import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'chord_teaching.dart';
import 'exercise.dart';
import 'scale_exercises.dart' show spellingChoices;

/// "Build D minor": select its keys, then check. Any octave, order or
/// doubling counts (keys have no spelling, so it is checked by sound); the
/// feedback names the spelled notes.
final class BuildChordQuestion extends KeysQuestion {
  const BuildChordQuestion(this.chord);

  final Chord chord;

  @override
  String get prompt =>
      'Build ${chord.symbol} (${chord.name}). Select its keys, then press '
      'Check.';

  @override
  Set<int> get markedKeys => {chord.root.midi};

  @override
  Set<int> get exampleAnswer => {for (final n in chord.notes) n.midi};

  @override
  AnswerFeedback check(Set<int> keys) {
    final names = chordNoteNames(chord);
    if (keys.isEmpty) {
      return AnswerFeedback(
        correct: false,
        message: 'Select the keys of ${chord.symbol} first: $names.',
      );
    }
    final played = [for (final k in keys) Note.fromMidi(k)];
    if (chord.soundsLike(played)) {
      return AnswerFeedback(
        correct: true,
        message:
            'Yes: ${chord.symbol} is $names. '
            '${explainChordQuality(chord)}',
      );
    }
    final playedClasses = {for (final n in played) n.pitchClass};
    final missing = [
      for (final t in chord.tones)
        if (!playedClasses.contains(t.pitchClass)) t.displayName,
    ];
    final extra = {
      for (final k in keys)
        if (!chord.pitchClasses.contains(PitchClass(k))) keyName(k),
    };
    return AnswerFeedback(
      correct: false,
      message: [
        '${chord.symbol} is $names.',
        if (missing.isNotEmpty) 'Missing: ${missing.join(', ')}.',
        if (extra.isNotEmpty) 'Not in the chord: ${extra.join(', ')}.',
        'Tap a selected key to remove it.',
      ].join(' '),
    );
  }
}

/// "The marked keys are a triad on D. Which kind?" The chord is shown and
/// played; the learner names its quality.
final class NameChordQualityQuestion extends ChoiceQuestion {
  const NameChordQualityQuestion(this.chord, this.choices);

  final Chord chord;
  final List<ChordType> choices;

  @override
  String get prompt =>
      'The marked keys are a chord with ${chord.root.displayName} as its root '
      '(${chordNoteNames(chord)}). Which kind is it?';

  @override
  Set<int> get markedKeys => {for (final n in chord.notes) n.midi};

  @override
  List<int> get sound => [for (final n in chord.notes) n.midi];

  @override
  bool get harmonic => true;

  @override
  List<String> get options => [for (final c in choices) c.name];

  @override
  AnswerFeedback choose(int index) {
    final why = explainChordQuality(chord);
    return choices[index] == chord.type
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(
            correct: false,
            message:
                'Not ${_article(choices[index].name)} '
                '${choices[index].name}. $why',
          );
  }
}

/// "Which inversion?" A chord is marked; the learner looks at the lowest
/// note.
final class NameInversionQuestion extends ChoiceQuestion {
  const NameInversionQuestion(this.chord);

  final Chord chord;

  @override
  String get prompt =>
      'These keys are ${chord.name} (${chordNoteNames(chord)}). Which '
      'inversion is it?';

  @override
  Set<int> get markedKeys => {for (final n in chord.notes) n.midi};

  @override
  List<int> get sound => [for (final n in chord.notes) n.midi];

  @override
  bool get harmonic => true;

  List<Chord> get _choices => [
    for (var i = 0; i < chord.type.size; i++) chord.inverted(i),
  ];

  @override
  List<String> get options => [for (final c in _choices) c.inversionName];

  @override
  AnswerFeedback choose(int index) {
    final why = explainInversion(chord);
    return index == chord.inversion
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(
            correct: false,
            message: 'Not ${_choices[index].inversionName}. $why',
          );
  }
}

/// Ear training: a chord is played (keyboard hidden). Which kind?
final class HearChordQuestion extends ChoiceQuestion {
  const HearChordQuestion(this.chord, this.choices);

  final Chord chord;
  final List<ChordType> choices;

  @override
  String get prompt => 'Listen to the chord. Which kind is it?';

  @override
  bool get showKeyboard => false;

  @override
  List<int> get sound => [for (final n in chord.notes) n.midi];

  @override
  bool get harmonic => true;

  @override
  List<String> get options => [for (final c in choices) c.name];

  @override
  AnswerFeedback choose(int index) {
    final third = chord.intervals[1];
    final seventh = chord.type.family == ChordFamily.seventh
        ? chord.intervals[3]
        : null;
    final hint =
        'Its ${chord.type.toneName(1)} is a ${third.fullName} '
        '(${third.semitones} semitones) above the root'
        '${seventh == null ? '' : ', and its 7th is a ${seventh.fullName} (${seventh.semitones})'}.';
    return choices[index] == chord.type
        ? AnswerFeedback(
            correct: true,
            message: 'Yes, ${chord.type.name}. $hint',
          )
        : AnswerFeedback(
            correct: false,
            message:
                'It was ${_article(chord.type.name)} ${chord.type.name}. '
                '$hint Play it again and listen to the '
                '${seventh == null ? 'middle note' : '3rd and the top note'}.',
          );
  }
}

/// "What is the 3rd of E major?" The options include enharmonic spellings,
/// so the learner must spell, not just find the key.
final class SpellChordToneQuestion extends ChoiceQuestion {
  SpellChordToneQuestion(this.chord, this.index, this.choices)
    : answer = chord.tones[index];

  final Chord chord;

  /// Index into [Chord.tones] (1 = 3rd, 2 = 5th, …).
  final int index;
  final Note answer;

  /// Distinct by name; exactly one has [answer]'s name.
  final List<Note> choices;

  @override
  String get prompt =>
      'What is the ${chord.type.toneName(index)} of the ${chord.name} '
      '(${chord.symbol})?';

  @override
  Set<int> get markedKeys => {chord.root.midi};

  @override
  List<String> get options => [for (final c in choices) c.displayName];

  @override
  AnswerFeedback choose(int i) {
    final chosen = choices[i];
    final why = explainChordTone(chord, index);
    if (chosen.displayName == answer.displayName) {
      return AnswerFeedback(correct: true, message: 'Yes. $why');
    }
    return AnswerFeedback(
      correct: false,
      message: chosen.pitchClass == answer.pitchClass
          ? '${chosen.displayName} is the right key but the wrong name. $why'
          : 'Not ${chosen.displayName}. $why',
    );
  }
}

/// Chords on the given roots, cycling through [types] so each type appears
/// about equally often, in shuffled order.
List<Chord> _chords(
  List<String> rootNames,
  List<String> typeIds,
  int count,
  Random random,
) {
  final roots = rootNames.map(Note.parse).toList();
  final types = [for (final id in typeIds) ChordType.byId(id)!];
  final order = [for (var i = 0; i < count; i++) types[i % types.length]]
    ..shuffle(random);
  return [
    for (final type in order) Chord(roots[random.nextInt(roots.length)], type),
  ];
}

final class BuildChordExercise extends ExerciseGenerator {
  const BuildChordExercise({
    required this.rootNames,
    this.typeIds = const ['major', 'minor'],
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> rootNames;
  final List<String> typeIds;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final c in _chords(rootNames, typeIds, count, random))
      BuildChordQuestion(c),
  ];
}

final class NameChordQualityExercise extends ExerciseGenerator {
  const NameChordQualityExercise({
    required this.rootNames,
    this.typeIds = const ['major', 'minor', 'diminished', 'augmented'],
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> rootNames;
  final List<String> typeIds;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final types = [for (final id in typeIds) ChordType.byId(id)!];
    return [
      for (final c in _chords(rootNames, typeIds, count, random))
        NameChordQualityQuestion(c, types),
    ];
  }
}

final class NameInversionExercise extends ExerciseGenerator {
  const NameInversionExercise({
    required this.rootNames,
    this.typeIds = const ['major', 'minor'],
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> rootNames;
  final List<String> typeIds;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final chords = _chords(rootNames, typeIds, count, random);
    final inversions = [for (var i = 0; i < count; i++) i % 3]..shuffle(random);
    return [
      for (final (i, c) in chords.indexed)
        NameInversionQuestion(c.inverted(inversions[i] % c.type.size)),
    ];
  }
}

final class HearChordExercise extends ExerciseGenerator {
  const HearChordExercise({
    this.typeIds = const ['major', 'minor'],
    this.count = 6,
    this.lowest = 55,
    this.highest = 67,
  });

  final List<String> typeIds;
  final int count;

  /// Range of the root (MIDI). The chord is built upward from it.
  final int lowest;
  final int highest;

  @override
  int get firstMidi => 48;
  @override
  int get lastMidi => 84;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final types = [for (final id in typeIds) ChordType.byId(id)!];
    final order = [for (var i = 0; i < count; i++) types[i % types.length]]
      ..shuffle(random);
    return [
      for (final type in order)
        HearChordQuestion(
          Chord(
            Note.fromMidi(
              lowest + random.nextInt(highest - lowest + 1),
              prefer: AccidentalPreference.flats,
            ),
            type,
          ),
          types,
        ),
    ];
  }
}

final class SpellChordToneExercise extends ExerciseGenerator {
  const SpellChordToneExercise({
    required this.rootNames,
    this.typeIds = const ['major', 'minor'],
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> rootNames;
  final List<String> typeIds;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final c in _chords(rootNames, typeIds, count, random))
      _question(c, random),
  ];

  /// Prefers a tone with an accidental, where spelling matters most.
  SpellChordToneQuestion _question(Chord chord, Random random) {
    final indices = [for (var i = 1; i < chord.tones.length; i++) i];
    final altered = indices
        .where((i) => chord.tones[i].accidental != Accidental.natural)
        .toList();
    final pool = altered.isEmpty ? indices : altered;
    final index = pool[random.nextInt(pool.length)];
    return SpellChordToneQuestion(
      chord,
      index,
      spellingChoices(chord.tones[index], random),
    );
  }
}

String _article(String word) =>
    'aeiou'.contains(word[0].toLowerCase()) ? 'an' : 'a';
