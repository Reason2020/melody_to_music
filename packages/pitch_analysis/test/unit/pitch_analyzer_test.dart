// Unit tests for PitchAnalyzer end to end (lib/src/pitch_analyzer.dart):
// argument checks, verdicts, the track's shape, the minimum note length,
// pitches above the range, tuning, determinism and a loose speed guard.
// The independent acceptance tests live in test/acceptance/.
import 'dart:typed_data';

import 'package:pitch_analysis/pitch_analysis.dart';
import 'package:test/test.dart';

import '../support/signals.dart';

const rate = 16000;
const analyzer = PitchAnalyzer();

/// Notes of 400 ms with 100 ms gaps after a 300 ms lead-in.
Phrase phrase(List<SynthNote> notes) => renderPhrase(
  notes,
  sampleRate: rate,
  leadIn: const Duration(milliseconds: 300),
);

Float32List withNoise(Phrase p, double snrDb, {bool breath = false}) =>
    mixAtSnr(
      p.samples,
      breath
          ? breathNoise(p.duration, sampleRate: p.sampleRate, seed: 5)
          : whiteNoise(p.duration, sampleRate: p.sampleRate, seed: 5),
      snrDb,
      sampleRate: p.sampleRate,
    );

List<int> midis(PitchAnalysis r) => [for (final n in r.notes) n.midi];

void main() {
  final loud = tone(440, sampleRate: rate).samples;

  group('argument checks (ArgumentError, also in release builds)', () {
    void expectArgumentError(void Function() call) =>
        expect(call, throwsArgumentError);

    test('NaN sample', () {
      final x = Float32List.fromList(loud)..[1000] = double.nan;
      expectArgumentError(() => analyzer.analyze(x, rate));
    });

    test('infinite sample', () {
      final x = Float32List.fromList(loud)..[5] = double.infinity;
      expectArgumentError(() => analyzer.analyze(x, rate));
      final y = Float32List.fromList(loud)..[7] = double.negativeInfinity;
      expectArgumentError(() => analyzer.analyze(y, rate));
    });

    test('non-positive sample rate', () {
      expectArgumentError(() => analyzer.analyze(loud, 0));
      expectArgumentError(() => analyzer.analyze(loud, -16000));
    });

    test('more than 60 s of audio', () {
      expectArgumentError(() => analyzer.analyze(Float32List(61 * rate), rate));
      // 60 s exactly is accepted (digital silence → tooQuiet).
      expect(
        analyzer.analyze(Float32List(60 * rate), rate).verdict,
        AnalysisVerdict.tooQuiet,
      );
    });

    for (final (name, settings) in [
      ('minHz = 0', const PitchAnalysisSettings(minHz: 0)),
      ('minHz < 0', const PitchAnalysisSettings(minHz: -70)),
      ('maxHz = minHz', const PitchAnalysisSettings(minHz: 200, maxHz: 200)),
      ('maxHz < minHz', const PitchAnalysisSettings(minHz: 500, maxHz: 200)),
      ('hop = 0', const PitchAnalysisSettings(hop: Duration.zero)),
      (
        'hop < 0',
        const PitchAnalysisSettings(hop: Duration(milliseconds: -10)),
      ),
      ('analysisRate = 0', const PitchAnalysisSettings(analysisRate: 0)),
      (
        'analysisRate below 8 kHz (pre-filter stops at 3.5 kHz)',
        const PitchAnalysisSettings(analysisRate: 7000, maxHz: 800),
      ),
      (
        'maxHz above analysisRate / 8',
        const PitchAnalysisSettings(analysisRate: 8000, maxHz: 1100),
      ),
      (
        'maxHz above the 2.5 kHz pre-filter pass band',
        const PitchAnalysisSettings(analysisRate: 32000, maxHz: 3000),
      ),
    ]) {
      test('settings: $name', () {
        expectArgumentError(
          () => PitchAnalyzer(settings: settings).analyze(loud, rate),
        );
      });
    }

    test('settings at the limits are accepted', () {
      const settings = PitchAnalysisSettings(analysisRate: 8000, maxHz: 1000);
      expect(
        const PitchAnalyzer(settings: settings).analyze(loud, rate).verdict,
        AnalysisVerdict.ok,
      );
    });
  });

  group('verdicts', () {
    test('under 100 ms → tooShort, empty notes', () {
      final x = tone(
        440,
        sampleRate: rate,
        duration: const Duration(milliseconds: 90),
        leadIn: Duration.zero,
        tail: Duration.zero,
      ).samples;
      final r = analyzer.analyze(x, rate);
      expect(r.verdict, AnalysisVerdict.tooShort);
      expect(r.notes, isEmpty);
    });

    test('peak −50 dBFS → tooQuiet; the track still has one frame per hop', () {
      final x = tone(
        440,
        sampleRate: rate,
        duration: const Duration(milliseconds: 600),
        peakDbfs: -50,
      ).samples; // 1 s in total
      final r = analyzer.analyze(x, rate);
      expect(r.verdict, AnalysisVerdict.tooQuiet);
      expect(r.track.length, 100);
      expect(r.track.hz.every((h) => h == null), isTrue);
    });

    test('peak −40 dBFS is analysed', () {
      final x = tone(440, sampleRate: rate, peakDbfs: -40).samples;
      expect(analyzer.analyze(x, rate).verdict, AnalysisVerdict.ok);
    });

    test('loud white noise → nothingSung', () {
      final x = whiteNoise(
        const Duration(seconds: 2),
        sampleRate: rate,
        seed: 1,
        rmsDbfs: -14,
      );
      final r = analyzer.analyze(x, rate);
      expect(r.verdict, AnalysisVerdict.nothingSung);
      expect(r.notes, isEmpty);
    });

    test('breath-like noise → nothingSung', () {
      final x = breathNoise(
        const Duration(seconds: 2),
        sampleRate: rate,
        seed: 2,
      );
      expect(analyzer.analyze(x, rate).verdict, AnalysisVerdict.nothingSung);
    });

    final melody = phrase(const [SynthNote(60), SynthNote(64), SynthNote(67)]);

    test('phrase at 10 dB SNR → ok with the right notes', () {
      final r = analyzer.analyze(withNoise(melody, 10), rate);
      expect(r.verdict, AnalysisVerdict.ok);
      expect(midis(r), [60, 64, 67]);
    });

    test('phrase at 3 dB SNR → tooNoisy, no notes', () {
      final r = analyzer.analyze(withNoise(melody, 3), rate);
      expect(r.verdict, AnalysisVerdict.tooNoisy);
      expect(r.notes, isEmpty);
    });
  });

  group('pitch above the range (maxHz 1000 Hz, just below C6)', () {
    for (final hz in [1046.5, 1100.0]) {
      for (final timbre in [
        Timbre.sine,
        Timbre.voice,
        Timbre.weakFundamental,
      ]) {
        test('$hz Hz (${timbre.harmonics.length} harmonics) → no note, '
            'never one folded down an octave', () {
          final r = analyzer.analyze(
            tone(hz, sampleRate: 44100, timbre: timbre).samples,
            44100,
          );
          expect(r.verdict, AnalysisVerdict.nothingSung);
          expect(r.notes, isEmpty);
          expect(r.track.hz.whereType<double>(), isEmpty);
        });
      }
    }

    test('1000 Hz itself is still found (B5 + 21 cents)', () {
      final r = analyzer.analyze(tone(1000, sampleRate: rate).samples, rate);
      expect(midis(r), [83]);
    });
  });

  test('frame i is centred at hop·i; one frame per 10 ms', () {
    final p = phrase(const [SynthNote(69)]);
    final r = analyzer.analyze(p.samples, rate);
    expect(r.track.length, (p.samples.length - 1) ~/ 160 + 1);
    expect(r.track.hop, const Duration(milliseconds: 10));
    // The window spans ±23 ms, so frames within ~10 ms of the onset at
    // 300 ms may already be voiced; 30 ms before it must not be.
    expect(r.track.hz[27], isNull);
    expect(r.track.hz[35], closeTo(440, 0.5));
  });

  group('minimum note length (criterion 2: under 80 ms is dropped)', () {
    PitchAnalysis middle(int ms, {double? snrDb}) {
      final p = renderPhrase([
        const SynthNote(60),
        SynthNote(67, duration: Duration(milliseconds: ms)),
        const SynthNote(64),
      ], sampleRate: rate);
      final r = analyzer.analyze(
        snrDb == null ? p.samples : withNoise(p, snrDb),
        rate,
      );
      for (final n in r.notes) {
        expect(
          n.end - n.start,
          greaterThanOrEqualTo(const Duration(milliseconds: 80)),
        );
      }
      return r;
    }

    test('60 ms and 70 ms notes are dropped', () {
      expect(midis(middle(60)), [60, 64]);
      expect(midis(middle(70)), [60, 64]);
    });

    test('80 ms and 90 ms notes are kept', () {
      expect(midis(middle(80)), [60, 67, 64]);
      expect(midis(middle(90)), [60, 67, 64]);
    });

    test('a 90 ms note is still kept in white noise at 10 dB SNR', () {
      expect(midis(middle(90, snrDb: 10)), [60, 67, 64]);
    });
  });

  test('legato notes touch; separated notes keep their gap', () {
    final p = phrase(const [
      SynthNote(60, gapAfter: Duration.zero),
      SynthNote(62, gapAfter: Duration(milliseconds: 200)),
      SynthNote(64),
    ]);
    final notes = analyzer.analyze(p.samples, rate).notes;
    expect(notes.map((n) => n.midi), [60, 62, 64]);
    expect(notes[1].start, notes[0].end);
    expect(
      notes[2].start - notes[1].end,
      greaterThan(const Duration(milliseconds: 150)),
    );
  });

  test('30 cents flat → right MIDI numbers, cents and offset ≈ −30', () {
    final p = phrase(const [
      SynthNote(60, cents: -30),
      SynthNote(62, cents: -30),
      SynthNote(64, cents: -30),
      SynthNote(65, cents: -30),
    ]);
    final r = analyzer.analyze(p.samples, rate);
    expect(r.verdict, AnalysisVerdict.ok);
    expect(midis(r), [60, 62, 64, 65]);
    for (final n in r.notes) {
      expect(n.cents, closeTo(-30, 2));
    }
    expect(r.tuningOffsetCents, closeTo(-30, 2));
  });

  test('octave leap stays an octave (A3 → A4, legato)', () {
    final p = phrase(const [
      SynthNote(
        57,
        duration: Duration(milliseconds: 500),
        gapAfter: Duration.zero,
      ),
      SynthNote(69, duration: Duration(milliseconds: 500)),
    ]);
    expect(midis(analyzer.analyze(p.samples, rate)), [57, 69]);
  });

  test('deterministic: same input, same result', () {
    final x = withNoise(phrase(const [SynthNote(62), SynthNote(65)]), 12);
    final a = analyzer.analyze(x, rate);
    final b = analyzer.analyze(x, rate);
    expect(a.notes, b.notes);
    expect(a.track.hz, b.track.hz);
  });

  test('15 s at 44.1 kHz: 30 notes, and a loose speed guard (< 5 s)', () {
    // Only a regression guard, generous so a loaded CI machine does not
    // flake. Measured on an Apple M1: about 0.28 s (AOT) and 0.25 s (JIT);
    // the real target (< 1 s on a mid-range phone) is a device check.
    final p = renderPhrase(
      [
        for (var k = 0; k < 30; k++)
          SynthNote(
            55 + k % 12,
            duration: const Duration(milliseconds: 500),
            gapAfter: Duration.zero,
            vibratoRateHz: 5,
            vibratoDepthCents: 30,
          ),
      ],
      sampleRate: 44100,
      leadIn: Duration.zero,
      tail: Duration.zero,
    );
    final watch = Stopwatch()..start();
    final r = analyzer.analyze(p.samples, 44100);
    watch.stop();
    expect(r.notes, hasLength(30));
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });
}
