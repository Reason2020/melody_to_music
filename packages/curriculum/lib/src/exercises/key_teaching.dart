import 'package:music_theory/music_theory.dart';

/// "2 sharps", "1 flat" or "no sharps or flats" for a signature count
/// (positive = sharps, negative = flats; see [MusicalKey.signatureCount]).
String signatureSize(int count) => switch (count) {
  0 => 'no sharps or flats',
  1 => '1 sharp',
  -1 => '1 flat',
  > 0 => '$count sharps',
  _ => '${-count} flats',
};

/// The notes of the key signature in their standard order: "F♯ C♯", or "" for
/// C major and A minor.
String signatureNotes(MusicalKey key) =>
    key.signature.map((n) => n.displayName).join(' ');

/// One position on the circle of fifths: a major key, and the same-sounding
/// key with another name where both are in use (B/C♭, F♯/G♭, D♭/C♯).
final class CirclePosition {
  const CirclePosition(this.key, {this.enharmonic});

  /// The major key with the fewer accidentals (F♯ where they tie). Its tonic
  /// lies from C4 to B4.
  final MusicalKey key;
  final MusicalKey? enharmonic;

  /// "C", "F♯/G♭": the major key(s) at this position.
  String get majorLabel => [
    key.tonic.displayName,
    if (enharmonic case final e?) e.tonic.displayName,
  ].join('/');

  /// "Am", "D♯m/E♭m": the relative minor key(s).
  String get minorLabel => [
    '${key.relative.tonic.displayName}m',
    if (enharmonic case final e?) '${e.relative.tonic.displayName}m',
  ].join('/');
}

/// The twelve positions clockwise from C: each key is a perfect 5th above the
/// one before, counted through the keys with at most seven sharps or flats.
final List<CirclePosition> circleOfFifths = List.unmodifiable([
  for (var i = 0; i < 12; i++)
    if (i <= 6)
      CirclePosition(
        majorKeyWithSignature(i),
        enharmonic: i >= 5 ? majorKeyWithSignature(i - 12) : null,
      )
    else
      CirclePosition(
        majorKeyWithSignature(i - 12),
        enharmonic: i == 7 ? majorKeyWithSignature(i) : null,
      ),
]);

/// The major key with [count] sharps (positive) or flats (negative), −7 to 7,
/// found by moving in perfect 5ths from C. The tonic is in octave 4.
MusicalKey majorKeyWithSignature(int count) {
  RangeError.checkValueInInterval(count, -7, 7, 'count');
  var tonic = Note.parse('C4');
  for (var i = 0; i < count.abs(); i++) {
    final next = tonic.transpose(Interval.perfectFifth, descending: count < 0);
    tonic = Note(next.letter, next.accidental, 4);
  }
  return MusicalKey(tonic, KeyMode.major);
}

/// Why [key] has its signature, with the usual shortcut for reading it.
///
/// Example (D major): "D major is D E F♯ G A B C♯, so its key signature has 2
/// sharps: F♯ C♯. The last sharp, C♯, is a half step below the tonic."
String explainSignature(MusicalKey key) {
  final names = key.scale.notes.map((n) => n.displayName).join(' ');
  final signature = key.signature;
  final count = key.signatureCount;
  final base = count == 0
      ? '${key.name} is $names: no sharps or flats.'
      : '${key.name} is $names, so its key signature has '
            '${signatureSize(count)}: ${signatureNotes(key)}.';
  if (key.mode == KeyMode.minor) {
    return '$base It shares it with its relative major, ${key.relative.name}.';
  }
  return switch (count) {
    0 => base,
    > 0 =>
      '$base The last sharp, ${signature.last.displayName}, is a half step '
          'below the tonic.',
    -1 => '$base This is the one flat key to remember by heart.',
    _ =>
      '$base The second-to-last flat, '
          '${signature[signature.length - 2].displayName}, names the key.',
  };
}

/// How to get from a major key to its relative minor.
///
/// Example: "The relative minor starts on the 6th note of the major scale. In
/// G major that is E, so E minor has the same signature: 1 sharp."
String explainRelative(MusicalKey major) {
  final minor = major.relative;
  return 'The relative minor starts on the 6th note of the major scale. In '
      '${major.name} that is ${minor.tonic.displayName}, so ${minor.name} has '
      'the same signature: ${signatureSize(major.signatureCount)}.';
}
