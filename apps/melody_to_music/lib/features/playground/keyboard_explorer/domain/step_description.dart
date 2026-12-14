import 'package:equatable/equatable.dart';
import 'package:music_theory/music_theory.dart';

enum StepKind { sameKey, halfStep, wholeStep, octaves, other }

/// The distance between two keys, counted in semitones (half steps).
///
/// This is about *how far apart* two keys are, not yet about interval names
/// (those depend on spelling and come with the interval lessons).
final class StepDescription extends Equatable {
  const StepDescription._(this.from, this.to);

  factory StepDescription.between(int from, int to) =>
      StepDescription._(from, to);

  final int from;
  final int to;

  int get semitones => (to - from).abs();
  bool get ascending => to > from;

  StepKind get kind => switch (semitones) {
    0 => StepKind.sameKey,
    1 => StepKind.halfStep,
    2 => StepKind.wholeStep,
    final n when n % 12 == 0 => StepKind.octaves,
    _ => StepKind.other,
  };

  /// True for the two half steps between white keys: E–F and B–C.
  bool get isWhiteKeyHalfStep =>
      kind == StepKind.halfStep &&
      !PitchClass(from).isBlackKey &&
      !PitchClass(to).isBlackKey;

  /// Keys passed through, in order, ending on [to] (empty for the same key).
  List<int> get path => [
    for (var i = 1; i <= semitones; i++) from + (ascending ? i : -i),
  ];

  String get summary => switch (kind) {
    StepKind.sameKey => 'Same key',
    StepKind.halfStep => '1 semitone = a half step',
    StepKind.wholeStep => '2 semitones = a whole step',
    StepKind.octaves =>
      '$semitones semitones = '
          '${semitones == 12 ? 'an octave' : '${semitones ~/ 12} octaves'}',
    StepKind.other => '$semitones semitones',
  };

  String get explanation {
    switch (kind) {
      case StepKind.sameKey:
        return 'Both taps were on the same key, so there is no distance.';
      case StepKind.halfStep:
        final a = Note.fromMidi(from).displayName;
        final b = Note.fromMidi(to).displayName;
        return isWhiteKeyHalfStep
            ? '$a and $b are neighbours with no black key between them, so '
                  'they are only a half step apart. E–F and B–C are the only '
                  'white keys like this.'
            : 'A half step (semitone) moves to the very next key, black or '
                  'white. It is the smallest distance on the piano.';
      case StepKind.wholeStep:
        return 'A whole step (whole tone) is two half steps: it skips exactly '
            'one key in between.';
      case StepKind.octaves:
        return 'Every 12 half steps the letter names repeat: the two keys have '
            'the same name, one octave higher.';
      case StepKind.other:
        final whole = semitones ~/ 2;
        final half = semitones % 2;
        return 'That is $whole whole step${whole == 1 ? '' : 's'}'
            '${half == 1 ? ' and a half step' : ''}. Count the numbered keys.';
    }
  }

  @override
  List<Object?> get props => [from, to];
}
