/// The broad family of an interval's quality.
enum QualityKind { diminished, minor, perfect, major, augmented }

/// An interval quality: perfect, major, minor, or (multiply) augmented or
/// diminished.
///
/// [multiplicity] is 1 for ordinary qualities and counts the repetitions for
/// augmented/diminished: doubly augmented has kind [QualityKind.augmented] and
/// multiplicity 2.
final class IntervalQuality {
  const IntervalQuality._(this.kind, this.multiplicity);

  factory IntervalQuality.augmented([int multiplicity = 1]) {
    _checkMultiplicity(multiplicity);
    return IntervalQuality._(QualityKind.augmented, multiplicity);
  }

  factory IntervalQuality.diminished([int multiplicity = 1]) {
    _checkMultiplicity(multiplicity);
    return IntervalQuality._(QualityKind.diminished, multiplicity);
  }

  static const IntervalQuality perfect = IntervalQuality._(
    QualityKind.perfect,
    1,
  );
  static const IntervalQuality major = IntervalQuality._(QualityKind.major, 1);
  static const IntervalQuality minor = IntervalQuality._(QualityKind.minor, 1);

  final QualityKind kind;
  final int multiplicity;

  /// Standard abbreviation: `P`, `M`, `m`, `A`, `AA`, `d`, `dd`, …
  String get abbreviation => switch (kind) {
    QualityKind.perfect => 'P',
    QualityKind.major => 'M',
    QualityKind.minor => 'm',
    QualityKind.augmented => 'A' * multiplicity,
    QualityKind.diminished => 'd' * multiplicity,
  };

  /// English name: "perfect", "minor", "doubly augmented", …
  String get name {
    final base = kind.name;
    return switch (multiplicity) {
      1 => base,
      2 => 'doubly $base',
      3 => 'triply $base',
      _ => '$multiplicity× $base',
    };
  }

  static void _checkMultiplicity(int multiplicity) {
    if (multiplicity < 1) {
      throw ArgumentError.value(multiplicity, 'multiplicity', 'must be ≥ 1');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is IntervalQuality &&
      other.kind == kind &&
      other.multiplicity == multiplicity;

  @override
  int get hashCode => Object.hash(kind, multiplicity);

  @override
  String toString() => abbreviation;
}
