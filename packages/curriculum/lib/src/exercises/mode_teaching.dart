import 'package:music_theory/music_theory.dart';

import 'interval_teaching.dart';

/// The familiar scale a mode is closest to: major when its 3rd is major,
/// otherwise natural minor.
ScaleType modeReference(ScaleType mode) =>
    mode.degrees[2].semitones == 4 ? ScaleType.major : ScaleType.naturalMinor;

/// The degrees in which [mode] differs from [modeReference], with +1 when the
/// mode's note is a half step higher and −1 when it is lower. Empty for
/// Ionian and Aeolian.
List<(int degree, int change)> modeAlterations(ScaleType mode) {
  final reference = modeReference(mode);
  return [
    for (var i = 0; i < mode.length; i++)
      if (mode.degrees[i].semitones - reference.degrees[i].semitones
          case final change when change != 0)
        (i + 1, change),
  ];
}

/// What sets [mode] apart: "raised 6th", "lowered 2nd and 5th", or "no
/// change".
String modeColour(ScaleType mode) {
  final altered = modeAlterations(mode);
  if (altered.isEmpty) return 'no change';
  final word = altered.first.$2 > 0 ? 'raised' : 'lowered';
  return '$word ${altered.map((a) => shortNumber(a.$1)).join(' and ')}';
}

/// What [scale] (a mode) is, compared with the major or natural minor scale on
/// the same tonic.
///
/// Example: "D Dorian is D natural minor with a raised 6th: B instead of B♭."
String explainMode(Scale scale) {
  final reference = Scale(scale.tonic, modeReference(scale.type));
  final altered = modeAlterations(scale.type);
  if (altered.isEmpty) {
    return '${scale.name} has the same notes as ${reference.name}.';
  }
  final swaps = [
    for (final (degree, _) in altered)
      '${scale.degree(degree).displayName} instead of '
          '${reference.degree(degree).displayName}',
  ].join(' and ');
  return '${scale.name} is ${reference.name} with a ${modeColour(scale.type)}: '
      '$swaps.';
}
