import 'package:music_theory/music_theory.dart';

/// The simple intervals a beginner meets first, smallest to largest. Both
/// spellings of the 6-semitone tritone (augmented 4th, diminished 5th) are
/// included.
final List<Interval> intervalsWithinOctave = [
  for (final n in const [
    'P1',
    'm2',
    'M2',
    'm3',
    'M3',
    'P4',
    'A4',
    'd5',
    'P5',
    'm6',
    'M6',
    'm7',
    'M7',
    'P8',
  ])
    Interval.parse(n),
];

/// The letter names an interval spans, both ends included: C up a 3rd is
/// C, D, E.
List<NoteLetter> lettersSpanned(Note lower, int number) => [
  for (var i = 0; i < number; i++) lower.letter.shift(i),
];

/// Short ordinal used in explanations: "unison", "2nd", … "octave".
String shortNumber(int number) => switch (number) {
  1 => 'unison',
  2 => '2nd',
  3 => '3rd',
  8 => 'octave',
  _ => '${number}th',
};

/// A two-step explanation of an interval: count letters for the number,
/// count semitones for the quality.
///
/// Example: C4 → E♭4: "C–D–E spans 3 letter names, so it is a 3rd. It is 3
/// semitones; a major 3rd has 4, one fewer is minor. So: a minor 3rd."
String explainInterval(Note lower, Note upper) {
  final interval = Interval.between(lower, upper);
  final n = interval.semiSimple.number;
  final letters = lettersSpanned(lower, n).map((l) => l.symbol).join('–');
  final numberPart = n == 1
      ? 'Both notes use the letter ${lower.letter.symbol}, so it is a unison.'
      : n == 8
      ? '$letters spans 8 letter names (the same letter again), so it is an '
            'octave.'
      : '$letters spans $n letter names, so it is a ${shortNumber(n)}.';
  final semis = interval.semitones;
  final perfectClass = const {1, 4, 5, 8}.contains(n);
  final reference = Interval(
    perfectClass ? IntervalQuality.perfect : IntervalQuality.major,
    n,
  );
  final refName = '${reference.quality.name} ${shortNumber(n)}';
  final diff = semis - reference.semitones;
  final qualityPart = switch ((perfectClass, diff)) {
    (_, 0) => 'It is $semis semitone${semis == 1 ? '' : 's'}: a $refName.',
    (false, -1) =>
      'It is $semis semitone${semis == 1 ? '' : 's'}; a $refName has '
          '${reference.semitones}, and one fewer makes it minor.',
    (_, > 0) =>
      'It is $semis semitones; a $refName has ${reference.semitones}, and one '
          'more makes it augmented.',
    _ =>
      'It is $semis semitone${semis == 1 ? '' : 's'}; a $refName has '
          '${reference.semitones}, so this one is diminished.',
  };
  return '$numberPart $qualityPart '
      'So: ${lower.displayName} up to ${upper.displayName} is a '
      '${interval.fullName}.';
}
