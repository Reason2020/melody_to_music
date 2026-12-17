// Hand tests for musical time: note values, time signatures, tempo and bar
// layout. Conventions: docs/theory-conventions.md, "Rhythm and meter"
// (PPQ 480; Kostka/Payne and Open Music Theory for meter). music21 agreement
// is in test/oracle/time_oracle_test.dart.
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

TimedNote n(String note, RhythmicValue value) =>
    TimedNote(Note.parse(note), value);

void main() {
  group('note values', () {
    test('each value is half the one before (whole 1920 … sixteenth 120)', () {
      expect(
        [for (final v in NoteValue.values) v.ticks],
        [1920, 960, 480, 240, 120],
      );
      expect(ticksPerQuarter, 480);
    });

    test('a dot adds half the value: dotted sixteenth = 180 ticks', () {
      expect(RhythmicValue.dottedSixteenth.ticks, 180);
      expect(RhythmicValue.dottedQuarter.ticks, 720);
      expect(RhythmicValue.dottedWhole.ticks, 2880);
    });

    test('a dotted value equals the plain value plus the next shorter', () {
      for (final v in NoteValue.values.take(4)) {
        expect(
          RhythmicValue(v, dotted: true).ticks,
          v.ticks + NoteValue.values[v.index + 1].ticks,
        );
      }
    });

    test('American names, British alternatives', () {
      expect(RhythmicValue.quarter.americanName, 'quarter');
      expect(RhythmicValue.quarter.britishName, 'crotchet');
      expect(RhythmicValue.dottedHalf.americanName, 'dotted half');
      expect(RhythmicValue.dottedHalf.britishName, 'dotted minim');
      expect(NoteValue.whole.britishName, 'semibreve');
      expect(NoteValue.eighth.britishName, 'quaver');
      expect(NoteValue.sixteenth.britishName, 'semiquaver');
    });

    test('value equality; withTicks finds plain values only', () {
      expect(
        const RhythmicValue(NoteValue.quarter, dotted: true),
        RhythmicValue.dottedQuarter,
      );
      expect(RhythmicValue.quarter, isNot(RhythmicValue.dottedQuarter));
      expect(NoteValue.withTicks(240), NoteValue.eighth);
      expect(NoteValue.withTicks(720), isNull);
    });

    test('a rest lasts as long as the note of the same name', () {
      for (final v in RhythmicValue.all) {
        expect(TimedRest(v).ticks, n('C4', v).ticks);
      }
      expect(const TimedRest(RhythmicValue.half).toString(), 'half rest');
    });
  });

  group('time signatures', () {
    test('parse and print', () {
      expect(TimeSignature.parse('3/4'), TimeSignature.threeFour);
      expect(TimeSignature.parse(' 6 / 8 '), TimeSignature.sixEight);
      expect(TimeSignature.parse('12/8').toString(), '12/8');
    });

    test('2/4, 3/4, 4/4: top = beats, bottom = quarter beat', () {
      for (final (ts, beats) in [
        (TimeSignature.twoFour, 2),
        (TimeSignature.threeFour, 3),
        (TimeSignature.fourFour, 4),
      ]) {
        expect(ts.isSimple, isTrue);
        expect(ts.beatCount, beats);
        expect(ts.beatValue, RhythmicValue.quarter);
        expect(ts.ticksPerBeat, 480);
        expect(ts.ticksPerBar, beats * 480);
        expect(ts.beatDivisionCount, 2);
      }
    });

    test('6/8 vs 3/4: same bar length, different beats', () {
      const six = TimeSignature.sixEight;
      const three = TimeSignature.threeFour;
      expect(six.ticksPerBar, 1440);
      expect(three.ticksPerBar, 1440);
      expect(six.isCompound, isTrue);
      expect(three.isCompound, isFalse);
      expect(six.beatCount, 2);
      expect(three.beatCount, 3);
      expect(six.beatValue, RhythmicValue.dottedQuarter);
      expect(three.beatValue, RhythmicValue.quarter);
      // Tick 720 is beat 2 in 6/8 but halfway through beat 2 in 3/4.
      expect(six.positionOf(720).beat, 2);
      expect(six.positionOf(720).isOnBeat, isTrue);
      expect(three.positionOf(720).beat, 2);
      expect(three.positionOf(720).tickInBeat, 240);
    });

    test('9/8 and 12/8: compound triple and quadruple', () {
      expect(TimeSignature.nineEight.beatCount, 3);
      expect(TimeSignature.twelveEight.beatCount, 4);
      expect(TimeSignature.twelveEight.ticksPerBar, 2880);
      expect(TimeSignature.twelveEight.beatDivisionCount, 3);
      expect(TimeSignature.parse('6/16').beatValue, RhythmicValue.dottedEighth);
      expect(TimeSignature.parse('6/4').beatValue, RhythmicValue.dottedHalf);
    });

    test('3/8 and 3/16 are simple triple (Kostka/Payne; music21 differs)', () {
      final ts = TimeSignature.parse('3/8');
      expect(ts.isSimple, isTrue);
      expect(ts.beatCount, 3);
      expect(ts.beatValue, RhythmicValue.eighth);
      expect(TimeSignature.parse('3/16').beatValue, RhythmicValue.sixteenth);
    });

    test('1/4: one beat that divides in two (music21 says division 1)', () {
      final ts = TimeSignature.parse('1/4');
      expect(ts.beatCount, 1);
      expect(ts.beatDivisionCount, 2);
    });

    test(
      '5/8 and 7/8 are counted as simple (uneven grouping not modelled)',
      () {
        expect(TimeSignature.parse('5/8').beatCount, 5);
        expect(TimeSignature.parse('7/8').isCompound, isFalse);
      },
    );

    test('2/2 (cut time): two half-note beats', () {
      final ts = TimeSignature.parse('2/2');
      expect(ts.beatValue, RhythmicValue.half);
      expect(ts.ticksPerBar, 1920);
    });

    test('impossible or unsupported signatures are rejected', () {
      for (final text in ['0/4', '3/5', '4/0', '4/6', '3/32', '6/1']) {
        expect(
          () => TimeSignature.parse(text),
          throwsA(isA<InvalidTimeSignatureException>()),
          reason: text,
        );
      }
      for (final text in [
        '3',
        '3/4/4',
        'three/4',
        '-3/4',
        '',
        // Too long for an int: still bad notation, not a FormatException.
        '99999999999999999999/4',
        '4/99999999999999999999',
      ]) {
        expect(
          () => TimeSignature.parse(text),
          throwsA(isA<InvalidNotationException>()),
          reason: text,
        );
      }
    });

    test('positions: downbeat is bar n beat 1; barline wraps', () {
      const ts = TimeSignature.threeFour;
      expect(
        ts.positionOf(0),
        const MetricPosition(bar: 1, tickInBar: 0, beat: 1, tickInBeat: 0),
      );
      expect(ts.positionOf(0).isDownbeat, isTrue);
      expect(ts.positionOf(1439).bar, 1);
      expect(ts.positionOf(1439).beat, 3);
      expect(ts.positionOf(1439).tickInBeat, 479);
      expect(ts.positionOf(1440).bar, 2);
      expect(ts.positionOf(1440).isDownbeat, isTrue);
      expect(() => ts.positionOf(-1), throwsRangeError);
    });
  });

  group('tempo (whole microseconds, nearest, halves up)', () {
    test('60 BPM: a quarter lasts one second', () {
      final tempo = Tempo(60);
      expect(tempo.microsecondsAt(480), 1000000);
      expect(tempo.microsecondsAt(1920), 4000000);
      expect(tempo.timeAt(480), const Duration(seconds: 1));
      // 1 tick = 2083.33… µs → 2083.
      expect(tempo.microsecondsAt(1), 2083);
    });

    test('120 BPM: a quarter lasts half a second', () {
      final tempo = Tempo(120);
      expect(tempo.microsecondsAt(480), 500000);
      expect(tempo.microsecondsAt(120), 125000);
      // 1 tick = 1041.67 µs → 1042.
      expect(tempo.microsecondsAt(1), 1042);
    });

    test('97 BPM: rounding from absolute positions does not accumulate', () {
      final tempo = Tempo(97);
      // 60 000 000 / 97 = 618 556.70… → 618 557.
      expect(tempo.microsecondsAt(480), 618557);
      // 2 × 618 556.70… = 1 237 113.40… → 1 237 113 (not 2 × 618 557).
      expect(tempo.microsecondsAt(960), 1237113);
      expect(tempo.microsecondsBetween(480, 960), 618556);
      // Four bars of 4/4: 16 × 618 556.70… = 9 896 907.21… → 9 896 907.
      expect(tempo.microsecondsAt(7680), 9896907);
      var sum = 0;
      for (var t = 0; t < 7680; t += 480) {
        sum += tempo.microsecondsBetween(t, t + 480);
      }
      expect(sum, tempo.microsecondsAt(7680));
    });

    test('an exact half rounds up: 80 BPM, 1 tick = 1562.5 µs → 1563', () {
      expect(Tempo(80).microsecondsAt(1), 1563);
    });

    test('tickAt is the nearest tick (halves up)', () {
      expect(Tempo(60).tickAt(1000000), 480);
      // 100 BPM: 1 tick = 1250 µs, so 625 µs is exactly half a tick.
      expect(Tempo(100).tickAt(625), 1);
      expect(Tempo(100).tickAt(624), 0);
      for (final t in [0, 1, 179, 480, 7777]) {
        expect(Tempo(97).tickAt(Tempo(97).microsecondsAt(t)), t);
      }
    });

    test('compound meter: BPM counts the dotted beat', () {
      final tempo = Tempo.forMeter(60, TimeSignature.sixEight);
      expect(tempo, Tempo(60, beat: RhythmicValue.dottedQuarter));
      expect(tempo.microsecondsAt(720), 1000000);
      // An eighth is a third of a beat: 333 333.33… → 333 333.
      expect(tempo.microsecondsAt(240), 333333);
      // Simple meter: the quarter, the default.
      expect(Tempo.forMeter(60, TimeSignature.threeFour), Tempo(60));
    });

    test('invalid input', () {
      expect(() => Tempo(0), throwsA(isA<InvalidTempoException>()));
      expect(() => Tempo(-60), throwsA(isA<InvalidTempoException>()));
      expect(() => Tempo(60).microsecondsAt(-1), throwsRangeError);
      expect(() => Tempo(60).microsecondsBetween(10, 5), throwsRangeError);
      expect(() => Tempo(60).tickAt(-1), throwsRangeError);
    });
  });

  group('bar layout', () {
    test('empty sequence: no bars, ends on a barline, under one bar', () {
      final layout = TimedSequence.empty.layoutIn(TimeSignature.fourFour);
      expect(layout.events, isEmpty);
      expect(layout.totalTicks, 0);
      expect(layout.barCount, 0);
      expect(layout.endsOnBarline, isTrue);
      expect(layout.fillOf(0), BarFill.exact);
      expect(layout.fillOf(1), BarFill.under);
      expect(layout.barlineCrossings, isEmpty);
      expect(() => layout.fillOf(-1), throwsRangeError);
    });

    test('a bar of 4/4 exactly full vs one sixteenth short vs over', () {
      final full = TimedSequence([
        n('C4', RhythmicValue.half),
        n('D4', RhythmicValue.quarter),
        const TimedRest(RhythmicValue.eighth),
        n('E4', RhythmicValue.eighth),
      ]).layoutIn(TimeSignature.fourFour);
      expect(full.totalTicks, 1920);
      expect(full.fillOf(1), BarFill.exact);
      expect(full.endsOnBarline, isTrue);
      expect(full.barlineCrossings, isEmpty);

      final short = TimedSequence([
        n('C4', RhythmicValue.dottedHalf),
        n('D4', RhythmicValue.dottedEighth),
      ]).layoutIn(TimeSignature.fourFour);
      expect(short.fillOf(1), BarFill.under);
      expect(short.ticksToFillLastBar, 120);
      expect(short.barCount, 1);
      expect(short.fullBarCount, 0);

      final over = TimedSequence([
        n('C4', RhythmicValue.dottedHalf),
        n('D4', RhythmicValue.dottedQuarter),
      ]).layoutIn(TimeSignature.fourFour);
      expect(over.fillOf(1), BarFill.over);
      expect(over.barlineCrossings.single.index, 1);
    });

    test('a dotted half fills 3/4 exactly; one more tick would not fit', () {
      final layout = TimedSequence([n('G4', RhythmicValue.dottedHalf)])
          .layoutIn(TimeSignature.threeFour);
      expect(layout.fillOf(1), BarFill.exact);
      // There is no 1-tick value, so check the boundary on the meter itself:
      // tick 1440 is already bar 2.
      expect(TimeSignature.threeFour.positionOf(1440).bar, 2);
      expect(layout.events.single.crossesBarline, isFalse);
    });

    test('positions of each event: bar, beat and offset', () {
      final layout = TimedSequence([
        n('C4', RhythmicValue.dottedQuarter),
        n('D4', RhythmicValue.eighth),
        n('E4', RhythmicValue.half),
        n('F#4', RhythmicValue.quarter),
      ]).layoutIn(TimeSignature.threeFour);
      final p = [for (final e in layout.events) e.position];
      expect(p[0].toString(), 'bar 1, beat 1');
      expect(p[1].toString(), 'bar 1, beat 2 +240');
      expect(p[2].toString(), 'bar 1, beat 3');
      expect(p[3].toString(), 'bar 2, beat 2');
      // E4 (beat 3, a half) crosses into bar 2.
      expect(layout.barlineCrossings.map((e) => e.index), [2]);
      expect(layout.events[2].endTick, 1920);
      expect(
        layout.eventsStartingInBar(2).single.event,
        n('F#4', RhythmicValue.quarter),
      );
      expect(layout.barCount, 2);
      expect(layout.ticksInLastBar, 960); // 2400 − 1440
    });

    test('same rhythm, different meter: 6/8 vs 3/4', () {
      final seq = TimedSequence([
        for (var i = 0; i < 6; i++) n('A4', RhythmicValue.eighth),
      ]);
      final six = seq.layoutIn(TimeSignature.sixEight);
      final three = seq.layoutIn(TimeSignature.threeFour);
      expect(six.fillOf(1), BarFill.exact);
      expect(three.fillOf(1), BarFill.exact);
      expect([for (final e in six.events) e.position.beat], [1, 1, 1, 2, 2, 2]);
      expect(
        [for (final e in three.events) e.position.beat],
        [1, 1, 2, 2, 3, 3],
      );
    });

    test('a value can cross more than one barline (whole note in 2/4)', () {
      final layout = TimedSequence([
        n('C4', RhythmicValue.quarter),
        n('D4', RhythmicValue.whole),
        n('E4', RhythmicValue.quarter),
      ]).layoutIn(TimeSignature.twoFour);
      expect(layout.events[1].barlinesCrossed, 2);
      expect(layout.events[2].position.bar, 3);
      expect(layout.events[2].position.beat, 2);
      expect(layout.fillOf(3), BarFill.exact);
    });

    test('an event ending exactly on a barline does not cross it', () {
      final layout = TimedSequence([
        n('C4', RhythmicValue.whole),
        n('C5', RhythmicValue.whole),
      ]).layoutIn(TimeSignature.fourFour);
      expect(layout.barlineCrossings, isEmpty);
      expect(layout.fillOf(2), BarFill.exact);
      expect(layout.fillOf(3), BarFill.under);
      expect(layout.fillOf(1), BarFill.over);
    });

    test('spelling is kept: B#3 and C4 are different events', () {
      final a = TimedSequence([n('B#3', RhythmicValue.quarter)]);
      final b = TimedSequence([n('C4', RhythmicValue.quarter)]);
      expect(a, isNot(b));
      expect(a, TimedSequence([n('B#3', RhythmicValue.quarter)]));
      expect(
        a.hashCode,
        TimedSequence([n('B#3', RhythmicValue.quarter)]).hashCode,
      );
      final note = a.events.single as TimedNote;
      expect(note.note.toString(), 'B#3');
    });

    test('events list is unmodifiable', () {
      final seq = TimedSequence([n('C4', RhythmicValue.quarter)]);
      expect(
        () => seq.events.add(const TimedRest(RhythmicValue.quarter)),
        throwsUnsupportedError,
      );
    });
  });
}
