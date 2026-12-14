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
