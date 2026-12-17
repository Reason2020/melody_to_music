import '../pitch/note.dart';
import 'note_value.dart';
import 'time_signature.dart';

/// One event of a [TimedSequence]: a spelled note or a rest, with a value.
sealed class TimedEvent {
  const TimedEvent(this.value);

  /// How long the event lasts.
  final RhythmicValue value;

  /// Length in ticks.
  int get ticks => value.ticks;
}

/// A spelled note held for [value].
final class TimedNote extends TimedEvent {
  const TimedNote(this.note, super.value);

  final Note note;

  @override
  bool operator ==(Object other) =>
      other is TimedNote && other.note == note && other.value == value;

  @override
  int get hashCode => Object.hash(note, value);

  @override
  String toString() => '$note ${value.americanName}';
}

/// Silence for [value]. A rest lasts as long as the note of the same name.
final class TimedRest extends TimedEvent {
  const TimedRest(super.value);

  @override
  bool operator ==(Object other) => other is TimedRest && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => '${value.americanName} rest';
}

/// Notes and rests one after another, starting at tick 0, with no gaps or
/// overlaps (a melody line with rhythm).
///
/// The sequence itself has no meter; [layoutIn] places it in one.
final class TimedSequence {
  TimedSequence(Iterable<TimedEvent> events)
    : events = List.unmodifiable(events);

  /// The sequence with no events.
  static final TimedSequence empty = TimedSequence(const []);

  final List<TimedEvent> events;

  /// Sum of the event lengths.
  int get totalTicks => events.fold(0, (sum, e) => sum + e.ticks);

  /// Places each event in bars of [meter] and checks how the bars fill.
  BarLayout layoutIn(TimeSignature meter) {
    final placed = <PlacedEvent>[];
    var tick = 0;
    for (final (i, event) in events.indexed) {
      placed.add(
        PlacedEvent._(
          index: i,
          event: event,
          startTick: tick,
          position: meter.positionOf(tick),
          ticksPerBar: meter.ticksPerBar,
        ),
      );
      tick += event.ticks;
    }
    return BarLayout._(meter, List.unmodifiable(placed), tick);
  }

  @override
  bool operator ==(Object other) {
    if (other is! TimedSequence || other.events.length != events.length) {
      return false;
    }
    for (var i = 0; i < events.length; i++) {
      if (other.events[i] != events[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(events);

  @override
  String toString() => events.join(', ');
}

/// An event of a sequence with its place in a meter.
final class PlacedEvent {
  PlacedEvent._({
    required this.index,
    required this.event,
    required this.startTick,
    required this.position,
    required int ticksPerBar,
  }) : barlinesCrossed = (position.tickInBar + event.ticks - 1) ~/ ticksPerBar;

  /// Position of the event in [TimedSequence.events].
  final int index;

  final TimedEvent event;

  /// Ticks from the start of bar 1.
  final int startTick;

  /// Ticks from the start of bar 1 to the end of the event.
  int get endTick => startTick + event.ticks;

  /// Bar and beat where the event starts.
  final MetricPosition position;

  /// How many barlines fall strictly inside the event. An event that ends
  /// exactly on a barline does not cross it.
  final int barlinesCrossed;

  /// True when the event starts in one bar and continues into the next.
  /// Without ties this cannot be written as one note, so it is reported,
  /// not split (docs/theory-conventions.md).
  bool get crossesBarline => barlinesCrossed > 0;

  @override
  String toString() => '$event at $position';
}

/// How a sequence's length compares with a number of bars.
enum BarFill {
  /// Shorter: the last bar is not full.
  under,

  /// Exactly that many bars.
  exact,

  /// Longer: more music than the bars hold.
  over,
}

/// A [TimedSequence] placed in a [TimeSignature]: where each event falls, how
/// many bars it fills and which events cross a barline.
final class BarLayout {
  const BarLayout._(this.timeSignature, this.events, this.totalTicks);

  final TimeSignature timeSignature;

  /// Every event, in order, with its position.
  final List<PlacedEvent> events;

  /// Length of the whole sequence in ticks.
  final int totalTicks;

  /// Bars the sequence reaches into, counting an unfinished last bar
  /// (0 for an empty sequence).
  int get barCount =>
      (totalTicks + timeSignature.ticksPerBar - 1) ~/ timeSignature.ticksPerBar;

  /// Bars that are completely filled.
  int get fullBarCount => totalTicks ~/ timeSignature.ticksPerBar;

  /// Ticks in the unfinished last bar; 0 when the sequence ends on a barline.
  int get ticksInLastBar => totalTicks % timeSignature.ticksPerBar;

  /// Ticks still needed to finish the last bar; 0 when it ends on a barline.
  int get ticksToFillLastBar =>
      ticksInLastBar == 0 ? 0 : timeSignature.ticksPerBar - ticksInLastBar;

  /// True when the sequence ends exactly on a barline (also when empty).
  bool get endsOnBarline => ticksInLastBar == 0;

  /// Whether the sequence is shorter than, exactly, or longer than [bars]
  /// bars. Throws [RangeError] for a negative count.
  BarFill fillOf(int bars) {
    RangeError.checkNotNegative(bars, 'bars');
    final target = bars * timeSignature.ticksPerBar;
    return totalTicks < target
        ? BarFill.under
        : totalTicks == target
        ? BarFill.exact
        : BarFill.over;
  }

  /// Events that continue past the barline after their start.
  List<PlacedEvent> get barlineCrossings => [
    for (final e in events)
      if (e.crossesBarline) e,
  ];

  /// Events that start in [bar] (1-based).
  List<PlacedEvent> eventsStartingInBar(int bar) => [
    for (final e in events)
      if (e.position.bar == bar) e,
  ];
}
