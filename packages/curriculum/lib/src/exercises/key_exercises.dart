import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'exercise.dart';
import 'key_teaching.dart';

/// "How many sharps or flats does D major have?"
final class SignatureSizeQuestion extends ChoiceQuestion {
  const SignatureSizeQuestion(this.key, this.choices);

  final MusicalKey key;

  /// Signature counts (sharps positive, flats negative), distinct.
  final List<int> choices;

  @override
  String get prompt => 'What is the key signature of ${key.name}?';

  @override
  bool get showKeyboard => false;

  @override
  List<String> get options => [for (final c in choices) signatureSize(c)];

  @override
  AnswerFeedback choose(int index) {
    final why = explainSignature(key);
    return choices[index] == key.signatureCount
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(
            correct: false,
            message: 'Not ${signatureSize(choices[index])}. $why',
          );
  }
}

/// "Which major key has this signature: B♭ E♭?"
final class KeyFromSignatureQuestion extends ChoiceQuestion {
  const KeyFromSignatureQuestion(this.key, this.choices);

  final MusicalKey key;
  final List<MusicalKey> choices;

  @override
  String get prompt {
    final count = key.signatureCount;
    return count == 0
        ? 'Which major key has no sharps or flats?'
        : 'Which major key has ${signatureSize(count)}: '
              '${signatureNotes(key)}?';
  }

  @override
  bool get showKeyboard => false;

  @override
  List<String> get options => [for (final k in choices) k.name];

  @override
  AnswerFeedback choose(int index) {
    final chosen = choices[index];
    return chosen == key
        ? AnswerFeedback(
            correct: true,
            message: 'Yes. ${explainSignature(key)}',
          )
        : AnswerFeedback(
            correct: false,
            message:
                'Not ${chosen.name}, which has '
                '${signatureSize(chosen.signatureCount)}. '
                '${explainSignature(key)}',
          );
  }
}

/// "Which minor key shares the signature of G major?" The options are minor
/// keys on other notes of the scale, including the parallel minor.
final class RelativeMinorQuestion extends ChoiceQuestion {
  const RelativeMinorQuestion(this.major, this.choices);

  final MusicalKey major;
  final List<MusicalKey> choices;

  @override
  String get prompt =>
      'Which minor key has the same key signature as ${major.name}?';

  @override
  bool get showKeyboard => false;

  @override
  List<String> get options => [for (final k in choices) k.name];

  @override
  AnswerFeedback choose(int index) {
    final chosen = choices[index];
    final why = explainRelative(major);
    if (chosen == major.relative) {
      return AnswerFeedback(correct: true, message: 'Yes. $why');
    }
    final parallel = chosen.tonic.displayName == major.tonic.displayName
        ? ' It starts on the same note (the parallel minor), but uses other '
              'notes.'
        : '';
    return AnswerFeedback(
      correct: false,
      message: 'Not ${chosen.name}.$parallel $why',
    );
  }
}

/// Shared settings of the key-signature exercises: which signatures to ask
/// about. They hide the keyboard, so the range is nominal.
abstract class _SignatureExercise extends ExerciseGenerator {
  const _SignatureExercise(this.signatures, this.count);

  /// Signature counts, −7 to 7 (sharps positive).
  final List<int> signatures;
  final int count;

  @override
  int get firstMidi => 48;
  @override
  int get lastMidi => 84;

  ExerciseQuestion question(int signature, Random random);

  @override
  List<ExerciseQuestion> generate(Random random) {
    final pool = [...signatures]..shuffle(random);
    return [
      for (var i = 0; i < count; i++) question(pool[i % pool.length], random),
    ];
  }
}

const _easySignatures = [-4, -3, -2, -1, 0, 1, 2, 3, 4];

/// [signature] with three likely mix-ups: the same number of the other
/// accidental, and near neighbours on the circle. Shuffled, distinct.
List<int> _signatureChoices(int signature, Random random) {
  final others = <int>{
    -signature,
    signature + 1,
    signature - 1,
    signature + 2,
    signature - 2,
  }.where((c) => c != signature && c.abs() <= 7).take(3);
  return [signature, ...others]..shuffle(random);
}

final class SignatureSizeExercise extends _SignatureExercise {
  const SignatureSizeExercise({
    List<int> signatures = _easySignatures,
    int count = 6,
  }) : super(signatures, count);

  @override
  ExerciseQuestion question(int signature, Random random) =>
      SignatureSizeQuestion(
        majorKeyWithSignature(signature),
        _signatureChoices(signature, random),
      );
}

final class KeyFromSignatureExercise extends _SignatureExercise {
  const KeyFromSignatureExercise({
    List<int> signatures = _easySignatures,
    int count = 6,
  }) : super(signatures, count);

  @override
  ExerciseQuestion question(int signature, Random random) =>
      KeyFromSignatureQuestion(majorKeyWithSignature(signature), [
        for (final c in _signatureChoices(signature, random))
          majorKeyWithSignature(c),
      ]);
}

final class RelativeMinorExercise extends _SignatureExercise {
  const RelativeMinorExercise({
    List<int> signatures = _easySignatures,
    int count = 5,
  }) : super(signatures, count);

  @override
  ExerciseQuestion question(int signature, Random random) {
    final major = majorKeyWithSignature(signature);
    return RelativeMinorQuestion(
      major,
      [
        major.relative,
        major.parallel,
        // Minor keys on the 2nd and 3rd notes of the scale.
        for (final degree in const [2, 3])
          MusicalKey(major.scale.degree(degree), KeyMode.minor),
      ]..shuffle(random),
    );
  }
}
