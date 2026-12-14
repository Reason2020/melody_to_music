import '../exceptions.dart';

/// How far a note is raised or lowered from its natural letter, in semitones.
///
/// The engine supports double flats through double sharps. These are enough for
/// every note of every standard major and minor key, including harmonic and
/// melodic minor; anything further is reported as a
/// [SpellingOutOfRangeException].
final class Accidental {
  const Accidental._(this.alteration, this.symbol, this.ascii, this.name);

  static const Accidental doubleFlat = Accidental._(
    -2,
    '𝄫',
    'bb',
    'double flat',
  );
  static const Accidental flat = Accidental._(-1, '♭', 'b', 'flat');
  static const Accidental natural = Accidental._(0, '', '', 'natural');
  static const Accidental sharp = Accidental._(1, '♯', '#', 'sharp');
  static const Accidental doubleSharp = Accidental._(
    2,
    '𝄪',
    '##',
    'double sharp',
  );

  static const List<Accidental> values = [
    doubleFlat,
    flat,
    natural,
    sharp,
    doubleSharp,
  ];

  static const int maxAlteration = 2;

  /// Semitones of alteration: -2 (𝄫) through +2 (𝄪).
  final int alteration;

  /// Display symbol. Empty for natural; use [naturalSign] when a natural must
  /// be shown explicitly.
  final String symbol;

  /// ASCII spelling used for parsing and debugging: `bb`, `b`, ``, `#`, `##`.
  final String ascii;

  /// English name, e.g. "double sharp".
  final String name;

  static const String naturalSign = '♮';

  static Accidental fromAlteration(int alteration) {
    if (alteration.abs() > maxAlteration) {
      throw SpellingOutOfRangeException(
        'An alteration of $alteration semitones needs more than a double '
        'sharp or double flat.',
      );
    }
    return values[alteration + maxAlteration];
  }

  /// Parses an accidental written in ASCII (`#`, `##`, `x`, `b`, `bb`) or with
  /// Unicode symbols (`♯`, `𝄪`, `♭`, `𝄫`, `♮`). An empty string is natural.
  static Accidental parse(String text) {
    final accidental = _parseTable[text];
    if (accidental == null) {
      throw InvalidNotationException('"$text" is not an accidental.');
    }
    return accidental;
  }

  static const Map<String, Accidental> _parseTable = {
    '': natural,
    '♮': natural,
    'b': flat,
    '♭': flat,
    'bb': doubleFlat,
    '♭♭': doubleFlat,
    '𝄫': doubleFlat,
    '#': sharp,
    '♯': sharp,
    '##': doubleSharp,
    '♯♯': doubleSharp,
    'x': doubleSharp,
    '𝄪': doubleSharp,
  };

  @override
  bool operator ==(Object other) =>
      other is Accidental && other.alteration == alteration;

  @override
  int get hashCode => alteration.hashCode;

  @override
  String toString() => ascii.isEmpty ? 'natural' : ascii;
}
