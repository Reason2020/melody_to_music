import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SampleMap with the bundled piano layout', () {
    final map = SampleMap(PianoSamples.sampledMidi);

    test('covers the full 88-key range A0–C8 with 30 recordings', () {
      expect(map.lowest, 21);
      expect(map.highest, 108);
      expect(map.sampledNotes, hasLength(30));
    });

    test('every piano key is at most one semitone from a recording', () {
      for (var midi = 21; midi <= 108; midi++) {
        expect(map.choose(midi).semitoneShift.abs(), lessThanOrEqualTo(1));
      }
    });

    test('recorded notes play unshifted', () {
      final a4 = map.choose(69);
      expect(a4.sampleMidi, 69);
      expect(a4.playbackSpeed, 1.0);
    });

    test('neighbours shift by exactly one equal-tempered semitone', () {
      final bFlat4 = map.choose(70); // A4 sample, sped up
      expect(bFlat4.sampleMidi, 69);
      expect(bFlat4.playbackSpeed, closeTo(1.0594630943592953, 1e-12));
      final b4 = map.choose(71); // C5 sample, slowed down
      expect(b4.sampleMidi, 72);
      expect(b4.playbackSpeed, closeTo(1 / 1.0594630943592953, 1e-12));
    });
  });

  group('tuning correction', () {
    final map = SampleMap(
      PianoSamples.sampledMidi,
      tuningCorrectionCents: PianoSamples.tuningCorrectionCents,
    );

    test('a sharp recording is slowed down by its measured amount', () {
      // The recording labelled C8 (108) measured +99.6 cents sharp.
      expect(map.choose(108).playbackSpeed, closeTo(0.944092, 1e-6));
    });

    test('corrections combine with semitone shifts', () {
      // B4 (71) uses C5 (72, +5.3 cents sharp): down 100 + 5.3 cents.
      expect(map.choose(71).playbackSpeed, closeTo(0.940989, 1e-6));
    });

    test('the bass is left as recorded', () {
      expect(map.choose(21).playbackSpeed, 1.0);
    });

    test('corrections only refer to recorded notes', () {
      expect(
        PianoSamples.sampledMidi,
        containsAll(PianoSamples.tuningCorrectionCents.keys),
      );
    });
  });

  test('ties choose the lower sample', () {
    final map = SampleMap([60, 62]);
    expect(map.choose(61).sampleMidi, 60);
  });

  test('velocityToVolume is clamped and quadratic', () {
    expect(velocityToVolume(-1), 0);
    expect(velocityToVolume(0.5), 0.25);
    expect(velocityToVolume(2), 1);
  });
}
