import '../exceptions.dart';

/// The seven letters of the musical alphabet, in ascending order from C.
///
/// [naturalPitchClass] is the number of semitones above C for the unaltered
/// (white-key) note.
enum NoteLetter {
  c(0),
  d(2),
  e(4),
  f(5),
  g(7),
  a(9),
  b(11);

  const NoteLetter(this.naturalPitchClass);

  final int naturalPitchClass;

  /// Upper-case letter name: `C`, `D`, … `B`.
  String get symbol => name.toUpperCase();

  /// The letter [steps] positions away, wrapping around the alphabet.
  /// `NoteLetter.b.shift(1)` is `C`; `NoteLetter.c.shift(-1)` is `B`.
  NoteLetter shift(int steps) => values[(index + steps) % values.length];

  /// Parses a single upper-case letter `A`–`G`.
  static NoteLetter parse(String text) {
    for (final letter in values) {
      if (letter.symbol == text) return letter;
    }
    throw InvalidNotationException('"$text" is not a note letter (A–G).');
  }
}
