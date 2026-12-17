import 'package:music_theory/music_theory.dart';

/// "a quarter note", "an eighth rest": the value with its article.
String withArticle(String name) =>
    '${name.startsWith(RegExp('[aeiou]')) ? 'an' : 'a'} $name';

/// "quarter note", "dotted half rest".
String valueName(RhythmicValue value, {bool rest = false}) =>
    '${value.americanName} ${rest ? 'rest' : 'note'}';

/// A rhythm in words, e.g. "quarter, quarter, half" or
/// "half, quarter rest, quarter". Notes are named by value only; rests say
/// "rest".
String describeRhythm(Iterable<TimedEvent> events) => [
  for (final e in events)
    switch (e) {
      TimedNote() => e.value.americanName,
      TimedRest() => '${e.value.americanName} rest',
    },
].join(', ');

const Map<(int, int), String> _fractions = {
  (1, 2): '½',
  (1, 3): '⅓',
  (2, 3): '⅔',
  (1, 4): '¼',
  (3, 4): '¾',
  (1, 6): '⅙',
  (5, 6): '⅚',
  (1, 8): '⅛',
  (3, 8): '⅜',
  (5, 8): '⅝',
  (7, 8): '⅞',
};

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

/// [ticks] as a number of beats of [meter]: "1", "2½", "¾" (computed from
/// the engine's ticks, never rounded).
String beatCount(int ticks, TimeSignature meter) {
  final perBeat = meter.ticksPerBeat;
  final whole = ticks ~/ perBeat;
  final rest = ticks % perBeat;
  if (rest == 0) return '$whole';
  final g = _gcd(rest, perBeat);
  final (n, d) = (rest ~/ g, perBeat ~/ g);
  final fraction = _fractions[(n, d)] ?? '$n/$d';
  return whole == 0 ? fraction : '$whole$fraction';
}

/// "1 beat", "2½ beats", "½ beat".
String beatsText(int ticks, TimeSignature meter) {
  final count = beatCount(ticks, meter);
  final one = count == '1' || !RegExp(r'^\d').hasMatch(count);
  return '$count beat${one ? '' : 's'}';
}

/// Values that add up to [ticks], longest first, taken from [palette]
/// (greedy). Null when [ticks] cannot be made from the palette that way.
List<RhythmicValue>? valuesFor(int ticks, List<RhythmicValue> palette) {
  final sorted = [...palette]..sort((a, b) => b.ticks.compareTo(a.ticks));
  final result = <RhythmicValue>[];
  var left = ticks;
  while (left > 0) {
    final next = sorted.where((v) => v.ticks <= left).firstOrNull;
    if (next == null) return null;
    result.add(next);
    left -= next.ticks;
  }
  return result;
}

/// What would complete the bars, from [palette] only, bar by bar: first the
/// rest of the current bar, then each whole bar, so no suggested value runs
/// over a barline. "a half note and a quarter note" within a bar, ", then "
/// between bars. Null when the palette cannot make it greedily.
String? _suggest(BarLayout layout, int need, List<RhythmicValue> palette) {
  final perBar = layout.timeSignature.ticksPerBar;
  var at = layout.totalTicks;
  final parts = <String>[];
  while (at < need) {
    final barEnd = (at ~/ perBar + 1) * perBar;
    final end = barEnd < need ? barEnd : need;
    final values = valuesFor(end - at, palette);
    if (values == null || values.isEmpty) return null;
    parts.add(
      [for (final v in values) withArticle(valueName(v))].join(' and '),
    );
    at = end;
  }
  return parts.join(', then ');
}

String _bars(int bars, TimeSignature meter) =>
    '$bars bar${bars == 1 ? '' : 's'} of $meter';

/// How a rhythm fills [bars] bars, in words: what it has, what the bars
/// need, and (when short) what would complete them. Computed from the
/// engine's layout.
///
/// The "for example" suggestion uses only values from [palette] (the values
/// the learner can actually add) and never runs over a barline. Without a
/// palette, or when the palette cannot fill the gap, no example is given.
String explainBarFill(
  BarLayout layout,
  int bars, {
  List<RhythmicValue>? palette,
}) {
  final meter = layout.timeSignature;
  final need = bars * meter.ticksPerBar;
  final have = layout.totalTicks;
  final needText =
      '${_bars(bars, meter)} hold${bars == 1 ? 's' : ''} '
      '${beatsText(need, meter)}';
  switch (layout.fillOf(bars)) {
    case BarFill.exact:
      return 'That fills ${_bars(bars, meter)} exactly: '
          '${beatsText(have, meter)}.';
    case BarFill.under:
      final missing = need - have;
      final example = palette == null ? null : _suggest(layout, need, palette);
      return 'That is ${beatsText(have, meter)} so far; $needText. Add '
          '${beatsText(missing, meter)} more'
          '${example == null ? '' : ', for example $example'}.';
    case BarFill.over:
      return 'That is ${beatsText(have, meter)}, but $needText: '
          '${beatsText(have - need, meter)} too many.';
  }
}

/// Why an event that runs over a barline is a problem (no ties yet).
String explainBarlineCrossing(PlacedEvent event) {
  final e = event.event;
  final name = switch (e) {
    TimedNote() => 'The ${valueName(e.value)}',
    TimedRest() => 'The ${valueName(e.value, rest: true)}',
  };
  final p = event.position;
  final where = p.isOnBeat ? 'on beat ${p.beat}' : 'just after beat ${p.beat}';
  return '$name starting $where of bar ${p.bar} runs over the barline. '
      'Each note has to fit inside its bar (tied notes come in a later '
      'lesson).';
}
