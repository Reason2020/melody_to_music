import '../chord/chord.dart';
import '../exceptions.dart';
import 'harmonic_function.dart';
import 'musical_key.dart';
import 'roman_numeral.dart';

/// A chord progression: Roman numerals in a key, e.g. I–vi–IV–V in G major.
final class Progression {
  Progression(this.key, Iterable<RomanNumeral> numerals)
    : numerals = List.unmodifiable(numerals);

  /// Parses numerals separated by spaces, commas or dashes:
  /// `Progression.parse(key, 'I vi IV V')`, `'ii7–V7–I'`.
  factory Progression.parse(MusicalKey key, String numerals) => Progression(
    key,
    numerals
        .split(RegExp(r'[\s,–—]+|(?<![/])-(?![/])'))
        .where((s) => s.isNotEmpty)
        .map(RomanNumeral.parse),
  );

  final MusicalKey key;
  final List<RomanNumeral> numerals;

  /// The chords, spelled in [key]. Throws [SpellingOutOfRangeException] if
  /// one would need more than a double sharp or flat.
  List<Chord> get chords => [for (final n in numerals) n.chordIn(key)];

  /// "I–vi–IV–V".
  String get symbol => numerals.map((n) => n.symbol).join('–');

  /// The lead-sheet symbols: "G–Em–C–D".
  String get chordSymbols => chords.map((c) => c.symbol).join('–');

  /// The cadence formed by the last two chords, if any.
  Cadence? get cadence => Cadence.of(numerals);

  @override
  bool operator ==(Object other) =>
      other is Progression &&
      other.key == key &&
      other.numerals.length == numerals.length &&
      [
        for (var i = 0; i < numerals.length; i++)
          numerals[i] == other.numerals[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(key, Object.hashAll(numerals));

  @override
  String toString() => '$symbol in ${key.name}';
}
