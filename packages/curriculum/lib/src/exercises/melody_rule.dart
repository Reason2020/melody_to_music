import 'package:music_theory/music_theory.dart';

/// A constraint for a composition challenge. [problemWith] returns null when
/// the melody satisfies the rule, or a friendly explanation when it does not.
sealed class MelodyRule {
  const MelodyRule();

  /// Shown to the learner as part of the challenge.
  String get description;

  String? problemWith(List<int> melody);
}

final class LengthBetween extends MelodyRule {
  const LengthBetween(this.min, this.max);

  final int min;
  final int max;

  @override
  String get description => 'Use $min to $max notes.';

  @override
  String? problemWith(List<int> melody) {
    if (melody.length < min) {
      return 'Add ${min - melody.length} more '
          'note${min - melody.length == 1 ? '' : 's'} (at least $min).';
    }
    if (melody.length > max) {
      return 'That is ${melody.length} notes; use at most $max.';
    }
    return null;
  }
}

final class WhiteKeysOnly extends MelodyRule {
  const WhiteKeysOnly();

  @override
  String get description => 'Use only white keys.';

  @override
  String? problemWith(List<int> melody) {
    final black = melody.where((m) => PitchClass(m).isBlackKey).toList();
    if (black.isEmpty) return null;
    final name = Note.fromMidi(black.first).displayName;
    return 'It uses a black key ($name). Use only white keys.';
  }
}

final class StartsOn extends MelodyRule {
  const StartsOn(this.letter);

  final NoteLetter letter;

  @override
  String get description => 'Start on ${letter.symbol}.';

  @override
  String? problemWith(List<int> melody) {
    if (melody.isEmpty) return null;
    final first = Note.fromMidi(melody.first);
    return _isNatural(first, letter)
        ? null
        : 'It starts on ${first.displayName}; start on ${letter.symbol}.';
  }
}

final class EndsOn extends MelodyRule {
  const EndsOn(this.letter);

  final NoteLetter letter;

  @override
  String get description => 'End on ${letter.symbol}.';

  @override
  String? problemWith(List<int> melody) {
    if (melody.isEmpty) return null;
    final last = Note.fromMidi(melody.last);
    return _isNatural(last, letter)
        ? null
        : 'It ends on ${last.displayName}; end on ${letter.symbol}.';
  }
}

/// Every move is a half step or a whole step.
final class StepsOnly extends MelodyRule {
  const StepsOnly();

  @override
  String get description => 'Move only by half steps or whole steps.';

  @override
  String? problemWith(List<int> melody) {
    for (var i = 1; i < melody.length; i++) {
      final size = (melody[i] - melody[i - 1]).abs();
      if (size < 1 || size > 2) {
        final a = Note.fromMidi(melody[i - 1]).displayName;
        final b = Note.fromMidi(melody[i]).displayName;
        return size == 0
            ? '$a is repeated; move to a neighbouring key instead.'
            : '$a to $b is $size semitones, a leap. Move by 1 or 2.';
      }
    }
    return null;
  }
}

final class IncludesBlackKey extends MelodyRule {
  const IncludesBlackKey();

  @override
  String get description => 'Use at least one black key.';

  @override
  String? problemWith(List<int> melody) =>
      melody.any((m) => PitchClass(m).isBlackKey)
      ? null
      : 'Use at least one black key (a sharp or flat).';
}

/// Contains at least one move (up or down) of one of [semitones].
///
/// Combine with [WhiteKeysOnly] when the sizes stand for named intervals: on
/// white keys, 3 semitones is always a minor 3rd, 4 a major 3rd and 7 a
/// perfect 5th, so the count and the name agree.
final class IncludesLeap extends MelodyRule {
  const IncludesLeap(this.semitones, this.name);

  final Set<int> semitones;
  final String name;

  @override
  String get description => 'Include at least one $name (up or down).';

  @override
  String? problemWith(List<int> melody) {
    for (var i = 1; i < melody.length; i++) {
      if (semitones.contains((melody[i] - melody[i - 1]).abs())) return null;
    }
    return 'Include a $name somewhere (up or down).';
  }
}

bool _isNatural(Note note, NoteLetter letter) =>
    note.letter == letter && note.accidental == Accidental.natural;

/// All problems of [melody] against [rules], in rule order.
List<String> problemsWith(List<int> melody, List<MelodyRule> rules) => [
  for (final rule in rules) ?rule.problemWith(melody),
];
