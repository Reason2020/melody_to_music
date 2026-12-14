// Runs the real SoLoud engine on a device: `fvm flutter test integration_test -d macos`.
// Verifies the M2 audio engine works and records measurements for the spike.
import 'dart:async';
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late SoloudAudioEngine engine;
  final soloud = SoLoud.instance;

  setUpAll(() async {
    engine = SoloudAudioEngine();
    await engine.initialize();
    // ignore: avoid_print
    print('MEASURE load_ms=${engine.loadTime!.inMilliseconds}');
  });

  tearDownAll(() => engine.dispose());

  testWidgets('loads every sample and reports ready', (tester) async {
    expect(engine.isReady, isTrue);
    expect(soloud.getMaxActiveVoiceCount(), 64);
  });

  testWidgets('noteOn starts voices for every key of the 88-key range', (
    tester,
  ) async {
    final micros = <int>[];
    final voices = <VoiceId>[];
    for (var midi = 21; midi <= 108; midi += 7) {
      final sw = Stopwatch()..start();
      voices.add(engine.noteOn(midi));
      micros.add(sw.elapsedMicroseconds);
    }
    expect(soloud.getActiveVoiceCount(), voices.length);
    micros.sort();
    // ignore: avoid_print
    print(
      'MEASURE noteOn_us median=${micros[micros.length ~/ 2]} '
      'max=${micros.last} n=${micros.length}',
    );
    voices.forEach(engine.noteOff);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(soloud.getActiveVoiceCount(), 0);
  });

  testWidgets('a 10-note chord plays all notes together', (tester) async {
    engine.playNotes([36, 43, 48, 52, 55, 60, 64, 67, 72, 76]);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(soloud.getActiveVoiceCount(), 10);
    engine.stopAll();
  });

  testWidgets('scheduled piano notes land exactly on time in the output', (
    tester,
  ) async {
    const step = Duration(milliseconds: 500);
    Future<List<double>> run(List<int> midis) => captureOnsets(() async {
      engine.schedule([
        for (final (i, midi) in midis.indexed)
          ScheduledNote(
            midi: midi,
            offset: step * i,
            duration: const Duration(milliseconds: 100),
          ),
      ]);
    }, step * midis.length + const Duration(milliseconds: 400));

    // Same note repeated: identical attacks, so gaps measure scheduling only.
    final same = intervalsMs(await run(List.filled(6, 60)));
    // Different notes: gaps also include differences between recordings'
    // attack shapes, reported for information.
    final mixed = intervalsMs(await run([60, 62, 64, 65, 67, 69]));
    // ignore: avoid_print
    print('MEASURE piano_gaps_same_note_ms=${same.map(fmt).toList()}');
    // ignore: avoid_print
    print('MEASURE piano_gaps_mixed_notes_ms=${mixed.map(fmt).toList()}');
    expect(same, hasLength(5));
    expect(maxError(same, 500), lessThan(0.1));
    expect(mixed, hasLength(5));
    expect(maxError(mixed, 500), lessThan(5)); // below audible threshold
  });

  testWidgets('scheduled clicks vs Dart Timer: timing accuracy', (
    tester,
  ) async {
    const interval = Duration(milliseconds: 250);
    final scheduled = await captureOnsets(() async {
      engine.scheduleClicks(count: 8, interval: interval, accentEvery: 0);
    }, interval * 8 + const Duration(milliseconds: 300));

    final click = await soloud.loadAsset(
      'packages/audio_engine/assets/metronome/click.wav',
    );
    final timed = await captureOnsets(() async {
      var n = 0;
      soloud.play(click);
      Timer.periodic(interval, (t) {
        soloud.play(click);
        if (++n == 7) t.cancel();
      });
    }, interval * 8 + const Duration(milliseconds: 300));

    final s = intervalsMs(scheduled);
    final t = intervalsMs(timed);
    // ignore: avoid_print
    print('MEASURE click_gaps_scheduled_ms=${s.map(fmt).toList()}');
    // ignore: avoid_print
    print('MEASURE click_gaps_timer_ms=${t.map(fmt).toList()}');
    // ignore: avoid_print
    print(
      'MEASURE max_error_ms scheduled=${fmt(maxError(s, 250))} '
      'timer=${fmt(maxError(t, 250))}',
    );
    expect(scheduled, hasLength(8));
    expect(maxError(s, 250), lessThan(0.1));
  });

  testWidgets('fast glissando does not clip', (tester) async {
    // A finger sliding across two octaves: a new key every 25 ms, each
    // released 60 ms later (as the finger moves on), with full release tails.
    final levels = await captureLevels(() async {
      for (var midi = 48; midi <= 72; midi++) {
        final voice = engine.noteOn(midi, velocity: 1);
        unawaited(
          Future<void>.delayed(
            const Duration(milliseconds: 60),
            () => engine.noteOff(voice),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    }, const Duration(milliseconds: 800));
    final peak = levels.fold<double>(0, (m, v) => v.abs() > m ? v.abs() : m);
    final clipped = levels.where((v) => v.abs() >= 0.999).length;
    // ignore: avoid_print
    print(
      'MEASURE glissando peak=${fmt(peak)} clipped_samples=$clipped '
      'of ${levels.length}',
    );
    expect(clipped, 0);
  });

  testWidgets('a loud 10-note chord does not clip', (tester) async {
    final levels = await captureLevels(() async {
      engine.playNotes([36, 43, 48, 52, 55, 60, 64, 67, 72, 76], velocity: 1);
    }, const Duration(milliseconds: 600));
    final peak = levels.fold<double>(0, (m, v) => v.abs() > m ? v.abs() : m);
    final clipped = levels.where((v) => v.abs() >= 0.999).length;
    // ignore: avoid_print
    print('MEASURE chord10 peak=${fmt(peak)} clipped_samples=$clipped');
    engine.stopAll();
    expect(clipped, 0);
  });

  testWidgets('reports engine latency figures', (tester) async {
    engine.playNotes([60]);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final bufferMs = engine.bufferSize / 44100 * 1000;
    // ignore: avoid_print
    print(
      'MEASURE buffer_ms=${fmt(bufferMs)} '
      'hardware_output_latency_ms='
      '${fmt(soloud.getHardwareOutputLatency().inMicroseconds / 1000)}',
    );
    engine.stopAll();
  });

  testWidgets('metronome clicks are scheduled', (tester) async {
    final playback = engine.scheduleClicks(
      count: 4,
      interval: const Duration(milliseconds: 100),
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(soloud.getActiveVoiceCount(), greaterThan(0));
    playback.cancel();
  });
}

const _sampleRate = 44100;

/// Records the engine's mixed output (left channel, signed) while [action]
/// runs.
Future<List<double>> captureLevels(
  Future<void> Function() action,
  Duration listenFor,
) async {
  final soloud = SoLoud.instance;
  final levels = <double>[];
  final sub = soloud.startMixerOutputStream().listen((chunk) {
    final data = ByteData.sublistView(chunk);
    for (var i = 0; i + 8 <= data.lengthInBytes; i += 8) {
      levels.add(data.getFloat32(i, Endian.little));
    }
  });
  await action();
  await Future<void>.delayed(listenFor);
  soloud.stopMixerOutputStream();
  await sub.cancel();
  return levels;
}

/// Times (ms from capture start) at which sound starts after silence.
Future<List<double>> captureOnsets(
  Future<void> Function() action,
  Duration listenFor,
) async {
  final levels = [
    for (final v in await captureLevels(action, listenFor)) v.abs(),
  ];

  const threshold = 0.02;
  const quietFrames = _sampleRate * 40 ~/ 1000; // 40 ms of silence before
  final onsets = <double>[];
  var quiet = quietFrames;
  for (var i = 0; i < levels.length; i++) {
    if (levels[i] > threshold) {
      if (quiet >= quietFrames) onsets.add(i * 1000 / _sampleRate);
      quiet = 0;
    } else {
      quiet++;
    }
  }
  return onsets;
}

List<double> intervalsMs(List<double> onsets) => [
  for (var i = 1; i < onsets.length; i++) onsets[i] - onsets[i - 1],
];

double maxError(List<double> gaps, double nominal) =>
    gaps.fold(0, (m, g) => (g - nominal).abs() > m ? (g - nominal).abs() : m);

String fmt(double v) => v.toStringAsFixed(2);
