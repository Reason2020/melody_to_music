import '../chord/chord_type.dart';
import 'roman_numeral.dart';

/// The role a chord tends to play in a phrase.
///
/// This is a **tendency model**, not a law (docs/theory-conventions.md →
/// Harmony): phrases often move tonic → predominant → dominant → tonic, but
/// music does many other things. The grouping follows Open Music Theory and
/// Kostka/Payne.
enum HarmonicFunction {
  /// Home, stable: I (and vi and iii, which share two of its notes).
  tonic('tonic', 'T'),

  /// Leads away from the tonic towards the dominant: IV and ii.
  predominant('predominant', 'PD'),

  /// Tension that wants to resolve to the tonic: V and vii°, which contain
  /// the leading tone.
  dominant('dominant', 'D');

  const HarmonicFunction(this.name, this.abbreviation);

  final String name;
  final String abbreviation;

  /// The usual function of [numeral], or null when it has no single one:
  /// applied chords (they act as a dominant of their target, not of the key),
  /// minor v and the subtonic VII in minor (no leading tone).
  ///
  /// - tonic: I/i, vi/VI, iii/III (vi also often leads on to a predominant,
  ///   and iii is a weak chord that usually moves to vi or IV);
  /// - predominant: ii/ii°, IV/iv;
  /// - dominant: V (with a major 3rd, the leading tone) and vii°.
  static HarmonicFunction? of(RomanNumeral numeral) {
    if (numeral.isApplied) return null;
    return switch (numeral.degree) {
      1 || 3 || 6 => tonic,
      2 || 4 => predominant,
      5 => numeral.isUpperCase ? dominant : null,
      _ =>
        numeral.type == ChordType.diminished ||
                numeral.type == ChordType.diminishedSeventh ||
                numeral.type == ChordType.halfDiminishedSeventh
            ? dominant
            : null,
    };
  }
}

/// Common cadences: how a phrase ends.
enum Cadence {
  /// V (or V7, or vii°) → I: the strongest ending.
  authentic('authentic cadence', 'V → I'),

  /// A phrase that stops on V: it sounds open, like a question.
  half('half cadence', '… → V'),

  /// IV → I: the "amen" ending.
  plagal('plagal cadence', 'IV → I'),

  /// V → vi: the ear expects I and gets vi instead.
  deceptive('deceptive cadence', 'V → vi');

  const Cadence(this.name, this.pattern);

  final String name;

  /// The pattern in major keys, for display.
  final String pattern;

  /// The cadence formed by the last two chords of [numerals], or null.
  ///
  /// The chords must be in root position, except a leading-tone chord
  /// (vii°, vii°7, viiø7) before I, which counts as authentic in any
  /// inversion. Applied chords never form these cadences. Telling a perfect
  /// from an imperfect authentic cadence needs the melody note, so it is not
  /// done here.
  static Cadence? of(List<RomanNumeral> numerals) {
    if (numerals.isEmpty) return null;
    final last = numerals.last;
    if (last.isApplied || last.inversion != 0) return null;
    if (last.degree == 5 && last.type == ChordType.major) return half;
    if (numerals.length < 2) return null;
    final before = numerals[numerals.length - 2];
    if (before.isApplied) return null;
    final tonicTriad =
        last.degree == 1 &&
        (last.type == ChordType.major || last.type == ChordType.minor);
    final dominant =
        before.degree == 5 &&
        before.inversion == 0 &&
        (before.type == ChordType.major ||
            before.type == ChordType.dominantSeventh);
    final leadingTone =
        before.degree == 7 &&
        HarmonicFunction.of(before) == HarmonicFunction.dominant;
    if (tonicTriad && (dominant || leadingTone)) return authentic;
    if (tonicTriad &&
        before.degree == 4 &&
        before.inversion == 0 &&
        before.type.size == 3) {
      return plagal;
    }
    if (dominant &&
        last.degree == 6 &&
        (last.type == ChordType.major || last.type == ChordType.minor)) {
      return deceptive;
    }
    return null;
  }
}
