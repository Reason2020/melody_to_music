import 'package:music_theory/music_theory.dart';

import 'rhythm_teaching.dart';

/// A rhythm constraint for a composition challenge. Pitch rules stay
/// [MelodyRule]s; these look only at the rhythm. [problemWith] returns null
/// when the rhythm satisfies the rule, or a friendly explanation.
sealed class RhythmRule {
  const RhythmRule();

  /// Shown to the learner as part of the challenge.
  String get description;

  /// [palette]: the values the learner can add, used only for suggestions
  /// (see [explainBarFill]); null gives no example values.
  String? problemWith(BarLayout layout, {List<RhythmicValue>? palette});
}

/// The rhythm fills exactly [bars] bars.
final class FillsBars extends RhythmRule {
  const FillsBars(this.bars);

  final int bars;

  @override
  String get description => 'Fill exactly $bars bar${bars == 1 ? '' : 's'}.';

  @override
  String? problemWith(BarLayout layout, {List<RhythmicValue>? palette}) =>
      layout.fillOf(bars) == BarFill.exact
      ? null
      : explainBarFill(layout, bars, palette: palette);
}

/// The last event is a note at least as long as [minimum] (a rest at the end
/// does not count).
final class EndsOnLongNote extends RhythmRule {
  const EndsOnLongNote(this.minimum);

  final RhythmicValue minimum;

  @override
  String get description =>
      'End on a note at least as long as ${withArticle(valueName(minimum))}.';

  @override
  String? problemWith(BarLayout layout, {List<RhythmicValue>? palette}) {
    if (layout.events.isEmpty) return 'Add some notes first.';
    final last = layout.events.last.event;
    if (last is! TimedNote) {
      return 'It ends on a rest. End on a note at least as long as '
          '${withArticle(valueName(minimum))}.';
    }
    if (last.ticks >= minimum.ticks) return null;
    return 'It ends on ${withArticle(valueName(last.value))}. A longer last '
        'note (at least ${withArticle(valueName(minimum))}) often sounds more '
        'finished.';
  }
}

/// At least one note has [value].
final class UsesValue extends RhythmRule {
  const UsesValue(this.value);

  final RhythmicValue value;

  @override
  String get description => 'Use at least one ${valueName(value)}.';

  @override
  String? problemWith(BarLayout layout, {List<RhythmicValue>? palette}) =>
      layout.events.any((e) => e.event is TimedNote && e.event.value == value)
      ? null
      : 'There is no ${valueName(value)} yet. Give one of the notes that '
            'value.';
}

/// At least one rest.
final class IncludesRest extends RhythmRule {
  const IncludesRest();

  @override
  String get description => 'Include at least one rest.';

  @override
  String? problemWith(BarLayout layout, {List<RhythmicValue>? palette}) =>
      layout.events.any((e) => e.event is TimedRest)
      ? null
      : 'There is no rest yet. Add a moment of silence somewhere.';
}

/// Every problem with a rhythm: each failed rule, then every note or rest
/// that runs over a barline. Crossings are always checked, because without
/// ties such a note cannot be written (docs/theory-conventions.md).
/// [palette] is passed to the rules for their suggestions.
List<String> rhythmProblemsWith(
  BarLayout layout,
  List<RhythmRule> rules, {
  List<RhythmicValue>? palette,
}) => [
  for (final rule in rules) ?rule.problemWith(layout, palette: palette),
  for (final crossing in layout.barlineCrossings)
    explainBarlineCrossing(crossing),
];
