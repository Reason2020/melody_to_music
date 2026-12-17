/// Errors the engine reports for inputs it cannot represent.
///
/// These are expected, recoverable conditions (for example a transposition that
/// would need a triple sharp), so they are [Exception]s rather than [Error]s.
sealed class MusicTheoryException implements Exception {
  const MusicTheoryException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Text that is not valid note or interval notation.
final class InvalidNotationException extends MusicTheoryException {
  const InvalidNotationException(super.message);
}

/// A result that would need more than a double sharp or double flat.
final class SpellingOutOfRangeException extends MusicTheoryException {
  const SpellingOutOfRangeException(super.message);
}

/// An interval that cannot exist, such as a "major fifth" or a "perfect third".
final class InvalidIntervalException extends MusicTheoryException {
  const InvalidIntervalException(super.message);
}

/// A time signature that cannot exist (0/4, 3/5) or is not supported yet
/// (3/32). See docs/theory-conventions.md, "Rhythm and meter".
final class InvalidTimeSignatureException extends MusicTheoryException {
  const InvalidTimeSignatureException(super.message);
}

/// A tempo that cannot exist, such as 0 beats per minute.
final class InvalidTempoException extends MusicTheoryException {
  const InvalidTempoException(super.message);
}
