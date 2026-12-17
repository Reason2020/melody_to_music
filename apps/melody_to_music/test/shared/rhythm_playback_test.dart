// Rhythm playback: times come from absolute tick positions (no build-up of
// rounding), rests make no sound, count-in and metronome clicks cover whole
// bars, and the highlight follows uneven note starts.
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/shared/music_ui/rhythm_playback.dart';
import 'package:music_theory/music_theory.dart';

import '../helpers/fake_audio_engine.dart';

TimedNote n(String note, RhythmicValue v) => TimedNote(Note.parse(note), v);

void main() {
  const q = RhythmicValue.quarter;
  const h = RhythmicValue.half;
  const e = RhythmicValue.eighth;
  const four = TimeSignature.fourFour;
  const ms = Duration(milliseconds: 1);

  // C4 quarter, quarter rest, E4 half: one full bar of 4/4.
  final bar = TimedSequence([n('C4', q), const TimedRest(q), n('E4', h)]);

  group('planRhythm', () {
    test('offsets, lengths and rests at ♩ = 120', () {
      final plan = planRhythm(bar, Tempo(120), four);
      expect(plan.eventStarts, [ms * 0, ms * 500, ms * 1000]);
      expect(plan.notes.map((s) => s.midi), [60, 64]); // the rest is silent
      expect(plan.notes.map((s) => s.offset), [ms * 0, ms * 1000]);
      expect(plan.notes.first.duration, ms * 450); // 0.9 articulation
      expect(plan.notes.last.duration, ms * 1000 + lastNoteRing);
      expect(plan.total, ms * 2000);
      expect(plan.clickInterval, ms * 500);
      expect(plan.clickCount, 4);
      expect(plan.accentEvery, 4);
    });

    test('a count-in shifts everything by whole bars and adds clicks', () {
      final plan = planRhythm(bar, Tempo(120), four, countInBars: 1);
      expect(plan.eventStarts.first, ms * 2000);
      expect(plan.notes.first.offset, ms * 2000);
      expect(plan.total, ms * 4000);
      expect(plan.clickCount, 8);
    });

    test('clicks cover an unfinished last bar', () {
      final plan = planRhythm(
        TimedSequence([n('C4', q)]),
        Tempo(90),
        TimeSignature.threeFour,
      );
      expect(plan.clickCount, 3);
      expect(plan.accentEvery, 3);
    });

    test('compound meter clicks the dotted-quarter beat (♩. = 60 in 6/8)', () {
      const meter = TimeSignature.sixEight;
      final plan = planRhythm(
        TimedSequence([for (var i = 0; i < 6; i++) n('G4', e)]),
        Tempo.forMeter(60, meter),
        meter,
      );
      expect(plan.clickInterval, const Duration(seconds: 1));
      expect(plan.clickCount, 2);
      expect(plan.accentEvery, 2);
      // One eighth = a third of a second, rounded to the microsecond.
      expect(plan.eventStarts[1], const Duration(microseconds: 333333));
    });

    test('exact at an awkward tempo: 64 bars of eighths at ♩ = 70', () {
      final tempo = Tempo(70);
      final seq = TimedSequence([for (var i = 0; i < 64 * 8; i++) n('A4', e)]);
      final plan = planRhythm(seq, tempo, four);
      for (var i = 0; i < seq.events.length; i++) {
        expect(
          plan.eventStarts[i],
          Duration(microseconds: tempo.microsecondsAt(i * 240)),
        );
      }
      expect(
        plan.total,
        Duration(microseconds: tempo.microsecondsAt(64 * 1920)),
      );
      // Adding up rounded lengths instead would drift; absolute positions
      // do not.
      expect(plan.notes.last.offset, plan.eventStarts.last);
    });

    test('an empty sequence plans nothing', () {
      final plan = planRhythm(TimedSequence.empty, Tempo(100), four);
      expect(plan.notes, isEmpty);
      expect(plan.eventStarts, isEmpty);
      expect(plan.clickCount, 0);
      expect(plan.total, Duration.zero);
    });
  });

  group('RhythmPlayer', () {
    late FakeAudioEngine audio;
    late List<int?> steps;
    late RhythmPlayer player;

    setUp(() async {
      audio = FakeAudioEngine();
      await audio.initialize();
      steps = [];
      player = RhythmPlayer(audio, onStep: steps.add);
    });

    testWidgets('schedules notes and clicks; steps follow uneven starts', (
      tester,
    ) async {
      player.play(bar, Tempo(120), four);
      expect(audio.scheduled.single, hasLength(2));
      expect(audio.clicks.single.count, 4);
      expect(audio.clicks.single.interval, ms * 500);
      expect(audio.clicks.single.accentEvery, 4);

      // A bare pump() does not advance fake time; zero-delay timers need it.
      await tester.pump(Duration.zero);
      expect(steps, [0]);
      await tester.pump(ms * 499);
      expect(steps, [0]);
      await tester.pump(ms * 1);
      expect(steps, [0, 1]);
      await tester.pump(ms * 500);
      expect(steps, [0, 1, 2]);
      await tester.pump(ms * 1000);
      expect(steps, [0, 1, 2, null]);
      expect(player.isPlaying, isFalse);
    });

    testWidgets('no step during the count-in', (tester) async {
      player.play(bar, Tempo(120), four, countInBars: 1);
      await tester.pump(ms * 1999);
      expect(steps, isEmpty);
      await tester.pump(ms * 1);
      expect(steps, [0]);
      player.stop();
    });

    testWidgets('without the metronome no clicks are scheduled', (
      tester,
    ) async {
      player.play(bar, Tempo(120), four, metronome: false);
      expect(audio.clicks, isEmpty);
      player.dispose();
    });

    testWidgets('stop cancels sound and timers and clears the highlight', (
      tester,
    ) async {
      player.play(bar, Tempo(120), four);
      await tester.pump(ms * 600);
      player.stop();
      expect(audio.cancelled, 2); // notes + clicks
      expect(steps, [0, 1, null]);
      await tester.pump(ms * 5000);
      expect(steps, [0, 1, null]); // no late steps
    });

    // Review finding (M10): after the last event the click tail and the
    // ringing last note were no longer cancellable, and the player reported
    // "finished" while clicks still sounded.
    testWidgets('one quarter in 4/4: playing until the last click; sound '
        'stays cancellable afterwards', (tester) async {
      final one = TimedSequence([n('C5', q)]);
      player.play(one, Tempo(60), four);
      expect(audio.clicks.single.count, 4); // a whole bar of clicks
      await tester.pump(Duration.zero);
      // The quarter ends at 1 s; the 4th click sounds at 3 s, ends at 4 s.
      await tester.pump(ms * 1500);
      expect(player.isPlaying, isTrue);
      expect(steps, [0]);
      await tester.pump(ms * 2500);
      expect(player.isPlaying, isFalse);
      expect(steps, [0, null]);
      player.stop();
      expect(audio.cancelled, 2); // notes + clicks, still cancellable
      expect(steps, [0, null]); // no second null
    });

    testWidgets('without the metronome it finishes with the last event', (
      tester,
    ) async {
      final one = TimedSequence([n('C5', q)]);
      player.play(one, Tempo(60), four, metronome: false);
      await tester.pump(Duration.zero);
      await tester.pump(ms * 1000);
      expect(steps, [0, null]);
      player.dispose();
      expect(audio.cancelled, 1);
    });

    testWidgets('nothing happens when the engine is not ready', (tester) async {
      final cold = FakeAudioEngine();
      RhythmPlayer(cold, onStep: steps.add).play(bar, Tempo(120), four);
      await tester.pump(ms * 3000);
      expect(cold.scheduled, isEmpty);
      expect(cold.clicks, isEmpty);
      expect(steps, isEmpty);
    });
  });
}
