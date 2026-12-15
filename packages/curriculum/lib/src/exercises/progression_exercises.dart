import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'chord_exercises.dart';
import 'exercise.dart';
import 'progression_teaching.dart';

/// "In G major, which chord is marked?" The chord (root position) is shown
/// and played; the learner picks its Roman numeral from the key's seven
/// triads.
final class NameNumeralQuestion extends ChoiceQuestion {
  NameNumeralQuestion(this.key, this.numeral) : chord = numeral.chordIn(key);

  final MusicalKey key;
  final RomanNumeral numeral;
  final Chord chord;

  List<RomanNumeral> get _choices => key.triads;

  @override
  String get prompt =>
      'In ${key.name}, which Roman numeral is the marked chord, '
      '${chord.symbol} (${chord.notes.map((n) => n.displayName).join(' ')})?';

  @override
  Set<int> get markedKeys => {for (final n in chord.notes) n.midi};

  @override
  List<int> get sound => [for (final n in chord.notes) n.midi];

  @override
  bool get harmonic => true;

  @override
  List<String> get options => [for (final n in _choices) n.symbol];

  @override
  AnswerFeedback choose(int index) {
    final why = explainNumeral(numeral, key);
    return _choices[index] == numeral
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(
            correct: false,
            message: 'Not ${_choices[index].symbol}. $why',
          );
  }
}

/// "In F major, build IV." Checked by sound like [BuildChordQuestion]; the
/// key's tonic is marked as a starting point.
final class BuildNumeralQuestion extends KeysQuestion {
  BuildNumeralQuestion(this.key, this.numeral)
    : chord = numeral.chordIn(key),
      _build = BuildChordQuestion(numeral.chordIn(key));

  final MusicalKey key;
  final RomanNumeral numeral;
  final Chord chord;
  final BuildChordQuestion _build;

  @override
  String get prompt =>
      'In ${key.name}, build ${numeral.symbol}. The tonic, '
      '${key.tonic.displayName}, is marked. Select the chord\'s keys, then '
      'press Check.';

  @override
  Set<int> get markedKeys => {key.tonic.midi};

  @override
  Set<int> get exampleAnswer => _build.exampleAnswer;

  @override
  AnswerFeedback check(Set<int> keys) {
    final result = _build.check(keys);
    final why = explainNumeral(numeral, key);
    return AnswerFeedback(
      correct: result.correct,
      message: result.correct
          ? 'Yes. $why'
          : '$why ${result.message.replaceFirst(RegExp(r'^[^.]*\. ?'), '')}'
                .trim(),
    );
  }
}

/// "In C major, what is the usual function of IV?" Tonic, predominant or
/// dominant (a tendency, explained as such).
final class ChordFunctionQuestion extends ChoiceQuestion {
  ChordFunctionQuestion(this.key, this.numeral)
    : answer = HarmonicFunction.of(numeral)!;

  final MusicalKey key;
  final RomanNumeral numeral;
  final HarmonicFunction answer;

  @override
  String get prompt =>
      'In ${key.name}, what is the usual function of ${numeral.symbol} '
      '(${numeral.chordIn(key).symbol})?';

  @override
  List<int> get sound => [for (final n in numeral.chordIn(key).notes) n.midi];

  @override
  bool get harmonic => true;

  @override
  bool get showKeyboard => false;

  @override
  List<String> get options => [for (final f in HarmonicFunction.values) f.name];

  @override
  AnswerFeedback choose(int index) {
    final chosen = HarmonicFunction.values[index];
    final why = explainFunction(numeral, key);
    return chosen == answer
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(correct: false, message: 'Not ${chosen.name}. $why');
  }
}

/// Ear training: a short phrase is played (keyboard hidden). How does it
/// end?
final class HearCadenceQuestion extends ChoiceQuestion {
  HearCadenceQuestion(this.progression) : answer = progression.cadence!;

  final Progression progression;
  final Cadence answer;

  @override
  String get prompt => 'Listen to the phrase. How does it end?';

  @override
  bool get showKeyboard => false;

  @override
  List<List<int>> get chordSequence => [
    for (final chord in voiceProgression(progression.chords))
      [for (final n in chord) n.midi],
  ];

  @override
  List<String> get options => [for (final c in Cadence.values) c.name];

  @override
  AnswerFeedback choose(int index) {
    final chosen = Cadence.values[index];
    final why =
        'The phrase was ${progression.symbol} in ${progression.key.name} '
        '(${progression.chordSymbols}): ${explainCadence(answer)}';
    return chosen == answer
        ? AnswerFeedback(correct: true, message: 'Yes, ${answer.name}. $why')
        : AnswerFeedback(
            correct: false,
            message: 'It was a ${answer.name}. $why',
          );
  }
}

/// Picks [count] items, cycling through [pool] in shuffled rounds so each
/// appears about equally often.
List<T> _cycle<T>(List<T> pool, int count, Random random) {
  final out = <T>[];
  while (out.length < count) {
    out.addAll([...pool]..shuffle(random));
  }
  return out.sublist(0, count);
}

MusicalKey _key(String tonic) => MusicalKey(Note.parse(tonic), KeyMode.major);

final class NameNumeralExercise extends ExerciseGenerator {
  const NameNumeralExercise({
    required this.tonics,
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  /// Major-key tonics with octave, e.g. ['C4', 'G4', 'F4'].
  final List<String> tonics;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final degree in _cycle([1, 2, 3, 4, 5, 6, 7], count, random))
      _question(_key(tonics[random.nextInt(tonics.length)]), degree),
  ];

  NameNumeralQuestion _question(MusicalKey key, int degree) =>
      NameNumeralQuestion(key, key.triads[degree - 1]);
}

final class BuildNumeralExercise extends ExerciseGenerator {
  const BuildNumeralExercise({
    required this.tonics,
    this.numerals = const ['I', 'ii', 'IV', 'V', 'vi'],
    this.count = 5,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> tonics;
  final List<String> numerals;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final n in _cycle(numerals, count, random))
      BuildNumeralQuestion(
        _key(tonics[random.nextInt(tonics.length)]),
        RomanNumeral.parse(n),
      ),
  ];
}

final class ChordFunctionExercise extends ExerciseGenerator {
  const ChordFunctionExercise({
    required this.tonics,
    this.numerals = const ['I', 'ii', 'IV', 'V', 'vii°', 'vi'],
    this.count = 6,
  });

  final List<String> tonics;
  final List<String> numerals;
  final int count;

  @override
  int get firstMidi => 48;
  @override
  int get lastMidi => 84;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final n in _cycle(numerals, count, random))
      ChordFunctionQuestion(
        _key(tonics[random.nextInt(tonics.length)]),
        RomanNumeral.parse(n),
      ),
  ];
}

final class HearCadenceExercise extends ExerciseGenerator {
  const HearCadenceExercise({
    required this.tonics,
    this.phrases = defaultPhrases,
    this.count = 6,
  });

  /// Four phrases for each cadence.
  static const List<String> defaultPhrases = [
    'I IV V I',
    'I ii V7 I',
    'I IV I V',
    'I vi ii V',
    'I V IV I',
    'I vi IV I',
    'I IV V vi',
    'I ii V vi',
  ];

  final List<String> tonics;
  final List<String> phrases;
  final int count;

  @override
  int get firstMidi => 48;
  @override
  int get lastMidi => 84;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final p in _cycle(phrases, count, random))
      HearCadenceQuestion(
        Progression.parse(_key(tonics[random.nextInt(tonics.length)]), p),
      ),
  ];
}
