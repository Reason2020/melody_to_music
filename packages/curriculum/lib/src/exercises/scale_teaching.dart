import 'package:music_theory/music_theory.dart';

import 'interval_teaching.dart';

/// Step vocabulary for scales: H = half step (1 semitone), W = whole step
/// (2), W+H = a step and a half (3, e.g. the augmented 2nd in harmonic minor).
/// Other sizes fall back to the interval name.
String stepLabel(Interval step) => switch (step.semitones) {
  1 => 'H',
  2 => 'W',
  3 => 'W+H',
  _ => step.name,
};

/// The scale's step pattern going up, e.g. "W W H W W W H" for major.
String stepPattern(Scale scale) => scale.steps.map(stepLabel).join(' ');

/// The note names going up, tonic to tonic: "G A B C D E F♯ G".
String noteNames(Scale scale) =>
    scale.ascending().map((n) => n.displayName).join(' ');

/// Why degree [n] of [scale] is spelled as it is: the letter comes from
/// counting letter names, the accidental from the degree's interval.
///
/// Example (D major, 3): "The 3rd note of D major uses the 3rd letter from D
/// (D–E–F). In a major scale the 3rd note is a major 3rd (4 semitones) above
/// the tonic, so it is F♯."
String explainScaleDegree(Scale scale, int n) {
  final note = scale.degree(n);
  if (n == 1) {
    return '${note.displayName} is the tonic, the note ${scale.name} starts '
        'on.';
  }
  if (n == scale.notes.length + 1) {
    return 'The ${shortNumber(n)} note is the tonic again, an octave higher: '
        '${note.displayName}.';
  }
  final interval = scale.type.degrees[n - 1];
  final letters = lettersSpanned(scale.tonic, n).map((l) => l.symbol).join('–');
  final semis = interval.semitones;
  return 'The ${shortNumber(n)} note of ${scale.name} uses the '
      '${shortNumber(n)} letter from ${scale.tonic.displayName} ($letters). '
      'In a ${scale.type.name} scale the ${shortNumber(n)} note is a '
      '${interval.fullName} ($semis semitone${semis == 1 ? '' : 's'}) above '
      'the tonic, so it is ${note.displayName}.';
}
