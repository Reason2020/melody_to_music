/// One of the 12 pitch classes: every C, B♯ and D𝄫 in every octave is pitch
/// class 0.
///
/// A pitch class deliberately carries no spelling. Use `Note` whenever the
/// spelling matters, which is almost always when teaching theory.
final class PitchClass {
  PitchClass(int value) : value = value % 12;

  /// 0 (C) through 11 (B).
  final int value;

  /// True for the five pitch classes played on black keys of a piano.
  bool get isBlackKey => const {1, 3, 6, 8, 10}.contains(value);

  @override
  bool operator ==(Object other) => other is PitchClass && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'PitchClass($value)';
}
