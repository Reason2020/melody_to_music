// Unit tests for note segmentation (lib/src/notes/segmenter.dart) on
// hand-made fractional-MIDI tracks (10 ms frames): gaps split, vibrato stays
// one note, semitone steps split near the change, scoops join the note they
// lead into, blips are dropped, and the documented legato-repeat limit.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pitch_analysis/src/notes/segmenter.dart';
import 'package:test/test.dart';

const nan = double.nan;

/// Builds a track from (frames, pitch-at-frame) pieces; NaN = unvoiced.
(Float64List, Float64List) track(List<(int, double Function(int))> pieces) {
  final midi = <double>[];
  for (final (frames, pitch) in pieces) {
    for (var i = 0; i < frames; i++) {
      midi.add(pitch(i));
    }
  }
  final m = Float64List.fromList(midi);
  final p = Float64List.fromList([for (final x in midi) x.isNaN ? 0 : 0.95]);
  return (m, p);
}

double Function(int) steady(double midi) =>
    (_) => midi;

List<NoteSegment> segment((Float64List, Float64List) t, {double offset = 0}) =>
    segmentNotes(t.$1, t.$2, minNoteFrames: 8, offsetSemitones: offset);

void main() {
  test('unvoiced gaps split notes, even at the same pitch', () {
    final notes = segment(
      track([
        (30, steady(60)),
        (5, steady(nan)),
        (30, steady(60)),
        (5, steady(nan)),
        (30, steady(62)),
      ]),
    );
    expect(notes.map((n) => (n.start, n.end)), [(0, 30), (35, 65), (70, 100)]);
    expect(notes.map((n) => n.pitch), [60, 60, 62]);
  });

  test('vibrato ±50 cents at 5 and 7 Hz stays one note at its centre', () {
    for (final rate in [5.0, 7.0]) {
      final notes = segment(
        track([
          (150, (i) => 64.2 + 0.5 * math.sin(2 * math.pi * rate * i / 100)),
        ]),
      );
      expect(notes, hasLength(1), reason: '$rate Hz');
      expect(notes.single.pitch, closeTo(64.2, 0.08));
    }
  });

  test('a legato semitone step splits within 30 ms of the change', () {
    final notes = segment(track([(40, steady(60)), (40, steady(61))]));
    expect(notes, hasLength(2));
    expect(notes[1].start, inInclusiveRange(37, 43));
    expect(notes.map((n) => n.pitch), [60, 61]);
  });

  test('a 100 ms scoop from 2 semitones below joins the note; pitch from '
      'the steady part', () {
    final notes = segment(
      track([(10, (i) => 60 + 2 * i / 10), (50, steady(62.1))]),
    );
    expect(notes, hasLength(1));
    expect(notes.single.start, 0);
    expect(notes.single.pitch, closeTo(62.1, 0.02));
  });

  test('a slow 3-semitone glide between notes makes no extra notes', () {
    final notes = segment(
      track([(40, steady(60)), (20, (i) => 60 + 3 * i / 20), (40, steady(63))]),
    );
    expect(notes.map((n) => n.pitch.round()), [60, 63]);
    expect(notes[1].start, inInclusiveRange(45, 55));
  });

  test('blips shorter than the minimum are dropped', () {
    final notes = segment(
      track([(5, steady(70)), (10, steady(nan)), (30, steady(60))]),
    );
    expect(notes, hasLength(1));
    expect(notes.single.pitch, 60);
  });

  test('a 50 ms passing note inside a run is absorbed, not kept', () {
    final notes = segment(
      track([(40, steady(60)), (5, steady(62)), (40, steady(60))]),
    );
    expect(notes.every((n) => n.pitch.round() == 60), isTrue);
  });

  test('tuning offset moves the semitone grid: a phrase 45 cents sharp does '
      'not flip between notes', () {
    final notes = segment(
      track([(80, (i) => 60.45 + 0.1 * math.sin(i / 3))]),
      offset: 0.45,
    );
    expect(notes, hasLength(1));
  });

  test('known limit: the same pitch twice legato (no gap) is one note', () {
    final notes = segment(track([(30, steady(60)), (30, steady(60))]));
    expect(notes, hasLength(1));
  });

  test('confidence follows the voicing probability', () {
    final t = track([(30, steady(60))]);
    t.$2.fillRange(0, 30, 0.5);
    expect(segment(t).single.confidence, closeTo(0.5, 0.01));
  });

  test('hzToMidi: A4 = 440 Hz = 69', () {
    expect(hzToMidi(440), closeTo(69, 1e-12));
    expect(hzToMidi(261.6255653), closeTo(60, 1e-6));
  });
}
