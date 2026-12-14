/// A note to play at [offset] after the moment it is scheduled.
final class ScheduledNote {
  const ScheduledNote({
    required this.midi,
    required this.offset,
    required this.duration,
    this.velocity = 0.8,
  });

  final int midi;
  final Duration offset;
  final Duration duration;

  /// 0–1.
  final double velocity;

  @override
  String toString() => 'ScheduledNote($midi @ $offset for $duration)';
}
