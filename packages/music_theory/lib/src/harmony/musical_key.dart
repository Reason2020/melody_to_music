import '../chord/chord.dart';
import '../interval/interval.dart';
import '../pitch/accidental.dart';
import '../pitch/note.dart';
import '../pitch/note_letter.dart';
import '../scale/scale.dart';
import '../scale/scale_type.dart';
import 'roman_numeral.dart';

/// Major or minor.
enum KeyMode {
  major('major'),
  minor('minor');

  const KeyMode(this.name);
  final String name;
}

/// A key: a tonic and a mode, e.g. D major or F♯ minor.
///
/// Named `MusicalKey` because Flutter already has a `Key` class.
///
/// The tonic carries an octave; the chords of the key are built with their
/// roots from the tonic up to (not including) the octave above it.
///
/// Chords in a minor key come from all three forms of the minor scale (see
/// docs/theory-conventions.md → Harmony): the natural minor gives i, ii°, III,
/// iv, v, VI and VII; the harmonic minor's raised 7th gives the major V and the
/// diminished vii°; the melodic minor's raised 6th gives ii, IV and vi°.
final class MusicalKey {
  const MusicalKey(this.tonic, this.mode);

  /// Parses "C major", "f# minor", "Bb major" (the tonic gets [octave]).
  factory MusicalKey.parse(String text, {int octave = 4}) {
    final parts = text.trim().split(RegExp(r'\s+'));
    final mode = parts.length == 2
        ? KeyMode.values.where((m) => m.name == parts[1].toLowerCase())
        : const <KeyMode>[];
    if (mode.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Expected e.g. "C major"');
    }
    final name = parts[0];
    return MusicalKey(
      Note.parse('${name[0].toUpperCase()}${name.substring(1)}$octave'),
      mode.single,
    );
  }

  final Note tonic;
  final KeyMode mode;

  /// "D major", "F♯ minor".
  String get name => '${tonic.displayName} ${mode.name}';

  /// The key's scale: major, or natural minor.
  Scale get scale => Scale(
    tonic,
    mode == KeyMode.major ? ScaleType.major : ScaleType.naturalMinor,
  );

  /// The scales chords of the key are taken from: the major scale, or the
  /// natural, harmonic and (ascending) melodic minor.
  List<Scale> get scaleForms => mode == KeyMode.major
      ? [scale]
      : [
          scale,
          Scale(tonic, ScaleType.harmonicMinor),
          Scale(tonic, ScaleType.jazzMinor),
        ];

  /// The key with the same key signature in the other mode: C major ↔ A
  /// minor. The relative minor's tonic is a minor 3rd below (C4 major → A3
  /// minor), the relative major's a minor 3rd above.
  MusicalKey get relative => mode == KeyMode.major
      ? MusicalKey(
          tonic.transpose(Interval.minorThird, descending: true),
          KeyMode.minor,
        )
      : MusicalKey(tonic.transpose(Interval.minorThird), KeyMode.major);

  /// The key with the same tonic in the other mode: C major ↔ C minor.
  MusicalKey get parallel =>
      MusicalKey(tonic, mode == KeyMode.major ? KeyMode.minor : KeyMode.major);

  /// The sharps or flats of the key signature in their standard order
  /// (F♯ C♯ G♯ D♯ A♯ E♯ B♯, or B♭ E♭ A♭ D♭ G♭ C♭ F♭), without octaves.
  /// Keys that would need double sharps or flats (G♯ major) list them as they
  /// are spelled.
  List<Note> get signature {
    final altered = [
      for (final n in scale.notes)
        if (n.accidental != Accidental.natural) Note(n.letter, n.accidental, 4),
    ];
    const sharpOrder = [
      NoteLetter.f,
      NoteLetter.c,
      NoteLetter.g,
      NoteLetter.d,
      NoteLetter.a,
      NoteLetter.e,
      NoteLetter.b,
    ];
    final flats = altered.any((n) => n.accidental.alteration < 0);
    final order = flats ? sharpOrder.reversed.toList() : sharpOrder;
    altered.sort(
      (a, b) => order.indexOf(a.letter).compareTo(order.indexOf(b.letter)),
    );
    return altered;
  }

  /// Number of sharps (positive) or flats (negative) in the key signature,
  /// counting a double sharp or flat twice.
  int get signatureCount =>
      scale.notes.fold(0, (sum, n) => sum + n.accidental.alteration);

  /// The triad on each degree, as taught (Kostka/Payne): major keys I ii iii
  /// IV V vi vii°; minor keys i ii° III iv V VI vii° (the major V and the
  /// vii° use the leading tone of the harmonic minor).
  List<RomanNumeral> get triads => [
    for (final s in mode == KeyMode.major ? _majorTriads : _minorTriads)
      RomanNumeral.parse(s),
  ];

  /// The seventh chord on each degree, as taught: major keys IM7 ii7 iii7 IVM7
  /// V7 vi7 viiø7; minor keys i7 iiø7 IIIM7 iv7 V7 VIM7 vii°7.
  List<RomanNumeral> get sevenths => [
    for (final s in mode == KeyMode.major ? _majorSevenths : _minorSevenths)
      RomanNumeral.parse(s),
  ];

  static const _majorTriads = ['I', 'ii', 'iii', 'IV', 'V', 'vi', 'vii°'];
  static const _minorTriads = ['i', 'ii°', 'III', 'iv', 'V', 'VI', 'vii°'];
  static const _majorSevenths = [
    'IM7',
    'ii7',
    'iii7',
    'IVM7',
    'V7',
    'vi7',
    'viiø7',
  ];
  static const _minorSevenths = [
    'i7',
    'iiø7',
    'IIIM7',
    'iv7',
    'V7',
    'VIM7',
    'vii°7',
  ];

  /// Every triad and seventh chord (root position) that can be built on a
  /// degree from the notes of one of [scaleForms], in degree order. In major
  /// keys this is [triads] and [sevenths]; in minor keys it adds the other
  /// forms, e.g. v, VII, ii, IV, vi°, III+ (types the engine does not name,
  /// such as III+ with a major 7th, are left out).
  List<RomanNumeral> get diatonicNumerals {
    final found = <RomanNumeral>[];
    for (var degree = 1; degree <= 7; degree++) {
      for (final size in const [3, 4]) {
        for (final form in scaleForms) {
          final notes = [
            for (var i = 0; i < size; i++) form.degree(degree + 2 * i),
          ];
          for (final chord in Chord.identify(notes)) {
            if (chord.inversion != 0 ||
                !RomanNumeral.types.contains(chord.type)) {
              continue;
            }
            final numeral = RomanNumeral(degree, chord.type);
            if (!found.contains(numeral)) found.add(numeral);
          }
        }
      }
    }
    return found;
  }

  /// The triads that can be tonicized by an applied (secondary) chord: every
  /// major or minor triad of the key except the tonic. Major keys: ii iii IV V
  /// vi. Minor keys: III iv V VI VII (vii° and ii° are diminished, so they
  /// cannot be a temporary tonic).
  List<RomanNumeral> get secondaryTargets => [
    for (final s
        in mode == KeyMode.major
            ? const ['ii', 'iii', 'IV', 'V', 'vi']
            : const ['III', 'iv', 'V', 'VI', 'VII'])
      RomanNumeral.parse(s),
  ];

  /// The chord [numeral] stands for in this key.
  Chord chord(RomanNumeral numeral) => numeral.chordIn(this);

  @override
  bool operator ==(Object other) =>
      other is MusicalKey && other.tonic == tonic && other.mode == mode;

  @override
  int get hashCode => Object.hash(tonic, mode);

  @override
  String toString() => name;
}
