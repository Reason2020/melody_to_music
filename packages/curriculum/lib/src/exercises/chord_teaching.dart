import 'package:music_theory/music_theory.dart';

import 'interval_teaching.dart';

/// The chord's notes as played, lowest first: "E G♯ B".
String chordNoteNames(Chord chord) =>
    chord.notes.map((n) => n.displayName).join(' ');

/// A short label for chord tone [index] of [type], used as a key badge: R for
/// the root, then the tone's interval number (3, 5, 7; 2 or 4 in sus chords).
String chordToneBadge(ChordType type, int index) =>
    index == 0 ? 'R' : '${type.intervals[index].number}';

/// Name and size of [interval]: "major 3rd (4 semitones)".
String _sized(Interval interval) {
  final s = interval.semitones;
  return '${interval.quality.name} ${shortNumber(interval.number)} '
      '($s semitone${s == 1 ? '' : 's'})';
}

/// The interval between each pair of neighbouring tones in root position,
/// e.g. for C major: ["C–E: major 3rd (4 semitones)", "E–G: minor 3rd (3
/// semitones)"].
List<String> stackedIntervals(Chord chord) => [
  for (var i = 0; i + 1 < chord.tones.length; i++)
    '${chord.tones[i].displayName}–${chord.tones[i + 1].displayName}: '
        '${_sized(Interval.between(chord.tones[i], chord.tones[i + 1]))}',
];

/// Why [chord] has its quality, from the thirds it stacks.
///
/// Example (D minor): "D–F is a minor 3rd (3 semitones) and F–A is a major 3rd
/// (4 semitones). A minor 3rd with a major 3rd on top makes a minor triad."
String explainChordQuality(Chord chord) {
  final t = chord.tones;
  final steps = [
    for (var i = 0; i + 1 < t.length; i++) Interval.between(t[i], t[i + 1]),
  ];
  final parts = [
    for (var i = 0; i < steps.length; i++)
      '${t[i].displayName}–${t[i + 1].displayName} is a ${_sized(steps[i])}',
  ];
  final described = parts.length == 2
      ? '${parts[0]} and ${parts[1]}'
      : '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
  if (!chord.type.isTertian) {
    return '$described: no 3rd, so it is a ${chord.type.name} chord.';
  }
  final stack = [
    for (final s in steps) '${s.quality.name} ${shortNumber(s.number)}',
  ];
  final rule = stack.length == 2
      ? '${_capitalised(_article(stack[0]))} ${stack[0]} with a ${stack[1]} '
            'on top'
      : _capitalised(stack.join(' + '));
  return '$described. $rule makes ${_article(chord.type.name)} '
      '${chord.type.name}.';
}

/// Why chord tone [index] of [chord] is spelled as it is: the letter from
/// counting letter names, the accidental from the tone's interval.
///
/// Example (E major, 1): "The 3rd of E major uses the 3rd letter from E
/// (E–F–G). In a major triad the 3rd is a major 3rd (4 semitones) above the
/// root, so it is G♯."
String explainChordTone(Chord chord, int index) {
  final tone = chord.tones[index];
  final name = chord.type.toneName(index);
  if (index == 0) {
    return '${tone.displayName} is the root of the ${chord.name}, the note '
        'it is built on.';
  }
  final interval = chord.intervals[index];
  final letters = lettersSpanned(
    chord.root,
    interval.number,
  ).map((l) => l.symbol).join('–');
  return 'The $name of the ${chord.name} uses the '
      '${shortNumber(interval.number)} letter from '
      '${chord.root.displayName} ($letters). In ${_article(chord.type.name)} '
      '${chord.type.name} the $name is a ${_sized(interval)} above the root, '
      'so it is ${tone.displayName}.';
}

/// Why [chord] is in its inversion: which tone is in the bass.
///
/// Example (C/E): "The lowest note is E, the 3rd of C, so it is first
/// inversion: C/E."
String explainInversion(Chord chord) {
  final bassName = chord.type.toneName(chord.inversion);
  final rootSymbol = '${chord.root.displayName}${chord.type.symbol}';
  return 'The lowest note is ${chord.bass.displayName}, '
      '${chord.inversion == 0 ? 'the root' : 'the $bassName of $rootSymbol'}, '
      'so it is ${chord.inversionName}: ${chord.symbol}.';
}

/// Name of a key with no context: "E" or "C♯/D♭".
String keyName(int midi) {
  final sharp = Note.fromMidi(midi).displayName;
  final flat = Note.fromMidi(
    midi,
    prefer: AccidentalPreference.flats,
  ).displayName;
  return sharp == flat ? sharp : '$sharp/$flat';
}

String _article(String word) =>
    'aeiou'.contains(word[0].toLowerCase()) ? 'an' : 'a';

String _capitalised(String s) => s[0].toUpperCase() + s.substring(1);
