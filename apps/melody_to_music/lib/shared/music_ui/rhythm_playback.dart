import 'dart:async';

import 'package:audio_engine/audio_engine.dart';
import 'package:music_theory/music_theory.dart';

/// Everything needed to play a [TimedSequence]: the notes to schedule, when
/// each event starts (for a highlight), and the metronome clicks.
///
/// All times are relative to the moment playback starts, and include the
/// count-in.
final class RhythmPlan {
  const RhythmPlan({
    required this.notes,
    required this.eventStarts,
    required this.total,
    required this.clickInterval,
    required this.clickCount,
    required this.accentEvery,
  });

  /// One per note; rests produce none.
  final List<ScheduledNote> notes;

  /// Start of every event (notes *and* rests), in sequence order.
  final List<Duration> eventStarts;

  /// From the start to the end of the last event.
  final Duration total;

  /// Time between metronome clicks: one beat of the meter.
  final Duration clickInterval;

  /// Clicks covering the count-in and every bar the sequence reaches.
  final int clickCount;

  /// Beats per bar; the first click of each bar is accented.
  final int accentEvery;

  /// When the last click has sounded: the click track runs to the end of the
  /// last bar the sequence reaches, which can be after [total].
  Duration get clicksEnd => clickInterval * clickCount;
}

/// How long the last note rings after its value ends.
const Duration lastNoteRing = Duration(milliseconds: 600);

/// Turns [sequence] into scheduled notes at [tempo] in [meter].
///
/// - Every time is computed from the event's **absolute** tick position with
///   [Tempo.microsecondsAt], so rounding never builds up along the melody.
/// - Notes sound for [articulation] × their value (so repeated notes are
///   heard as separate notes); the last note rings on for [lastNoteRing].
/// - [countInBars] whole bars of clicks come before the first event.
/// - Clicks cover the count-in and every bar the sequence reaches, an
///   unfinished last bar included. Their interval is one beat rounded to the
///   microsecond, so over n clicks the click track can differ from the notes
///   by at most n / 2 µs.
RhythmPlan planRhythm(
  TimedSequence sequence,
  Tempo tempo,
  TimeSignature meter, {
  int countInBars = 0,
  double articulation = 0.9,
  double velocity = 0.8,
}) {
  RangeError.checkNotNegative(countInBars, 'countInBars');
  final countIn = countInBars * meter.ticksPerBar;
  final layout = sequence.layoutIn(meter);
  Duration at(int tick) => Duration(microseconds: tempo.microsecondsAt(tick));

  final notes = <ScheduledNote>[];
  final starts = <Duration>[];
  final last = layout.events.length - 1;
  for (final placed in layout.events) {
    final start = countIn + placed.startTick;
    final end = countIn + placed.endTick;
    starts.add(at(start));
    if (placed.event case TimedNote(:final note)) {
      final length = tempo.microsecondsBetween(start, end);
      notes.add(
        ScheduledNote(
          midi: note.midi,
          offset: at(start),
          duration: placed.index == last
              ? Duration(microseconds: length) + lastNoteRing
              : Duration(microseconds: (length * articulation).round()),
          velocity: velocity,
        ),
      );
    }
  }
  final bars = layout.barCount;
  return RhythmPlan(
    notes: notes,
    eventStarts: starts,
    total: at(countIn + layout.totalTicks),
    clickInterval: Duration(
      microseconds: tempo.microsecondsBetween(0, meter.ticksPerBeat),
    ),
    clickCount: (countInBars + bars) * meter.beatCount,
    accentEvery: meter.beatCount,
  );
}

/// Plays rhythms with an optional metronome and reports which event is
/// sounding, so the UI can highlight it.
///
/// Sound is scheduled on the audio clock in one batch; Dart timers only move
/// the highlight. There is one timer per event, each measured from the start
/// (not chained), so the highlight does not drift along a long melody.
///
/// The highlight starts when [play] is called, while the real engine starts
/// the sound after its scheduling lead-in (50 ms for `SoloudAudioEngine`),
/// so the highlight leads the sound by about that much. Accepted for M10: the
/// lead-in is not part of the [AudioEngine] interface, and the highlight is
/// cosmetic (docs/milestones/M10-rhythm.md).
///
/// Playback counts as running ([isPlaying], no final `onStep(null)`) until
/// both the last event and, with the metronome, the last click have
/// finished. Scheduled sound stays cancellable by [stop], [play] and
/// [dispose] even after that (the last note still rings).
class RhythmPlayer {
  RhythmPlayer(this._audio, {required this.onStep});

  final AudioEngine _audio;

  /// Called with the index of the event that starts, and with null when
  /// playback ends or is stopped. Not called during the count-in.
  final void Function(int? index) onStep;

  final List<ScheduledPlayback> _playbacks = [];
  final List<Timer> _timers = [];

  bool get isPlaying => _timers.isNotEmpty;

  /// Plays [sequence] at [tempo] in [meter]. Does nothing for an empty
  /// sequence or when the audio engine is not ready.
  void play(
    TimedSequence sequence,
    Tempo tempo,
    TimeSignature meter, {
    bool metronome = true,
    int countInBars = 0,
  }) {
    stop();
    if (sequence.events.isEmpty || !_audio.isReady) return;
    final plan = planRhythm(sequence, tempo, meter, countInBars: countInBars);
    if (plan.notes.isNotEmpty) _playbacks.add(_audio.schedule(plan.notes));
    if (metronome) {
      _playbacks.add(
        _audio.scheduleClicks(
          count: plan.clickCount,
          interval: plan.clickInterval,
          accentEvery: plan.accentEvery,
        ),
      );
    }
    for (final (i, start) in plan.eventStarts.indexed) {
      _timers.add(Timer(start, () => onStep(i)));
    }
    final end = metronome && plan.clicksEnd > plan.total
        ? plan.clicksEnd
        : plan.total;
    _timers.add(Timer(end, _finish));
  }

  /// The highlight is over. The playback handles are kept, so a ringing last
  /// note can still be silenced by [stop] or [dispose].
  void _finish() {
    _cancelTimers();
    onStep(null);
  }

  /// Stops the sound and the highlight.
  void stop() {
    for (final p in _playbacks) {
      p.cancel();
    }
    _playbacks.clear();
    if (_timers.isNotEmpty) {
      _cancelTimers();
      onStep(null);
    }
  }

  void _cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  /// Stops everything without reporting a step.
  void dispose() {
    for (final p in _playbacks) {
      p.cancel();
    }
    _playbacks.clear();
    _cancelTimers();
  }
}
