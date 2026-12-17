// Runs the real SoLoud engine: `fvm flutter test integration_test -d macos`.
// M10 risk check: RhythmPlayer schedules notes and metronome clicks in two
// separate calls, each reading the engine clock. If the reads differed, notes
// and clicks would be offset by about one audio buffer (11.6 ms). This
// measures the gap between a click and a note due 300 ms later.
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late SoloudAudioEngine engine;
  setUpAll(() async {
    engine = SoloudAudioEngine();
    await engine.initialize();
  });
  tearDownAll(() => engine.dispose());

  // Two separate schedule() calls, same note: identical attacks, so any gap
  // error comes from the two clock reads alone.
  testWidgets('two separate schedule calls share the engine clock', (
    tester,
  ) async {
    final gaps = <double>[];
    for (var trial = 0; trial < 6; trial++) {
      final onsets = await _captureOnsets(() async {
        engine
          ..schedule([
            const ScheduledNote(
              midi: 60,
              offset: Duration.zero,
              duration: Duration(milliseconds: 100),
            ),
          ])
          ..schedule([
            const ScheduledNote(
              midi: 60,
              offset: Duration(milliseconds: 300),
              duration: Duration(milliseconds: 100),
            ),
          ]);
      }, const Duration(milliseconds: 900));
      expect(onsets, hasLength(2), reason: 'trial $trial: $onsets');
      gaps.add(onsets[1] - onsets[0]);
    }
    // ignore: avoid_print
    print('MEASURE separate_calls_note_to_note_ms=${gaps.map(_fmt).toList()}');
    for (final g in gaps) {
      expect((g - 300).abs(), lessThan(0.1), reason: '$gaps');
    }
  });

  // What RhythmPlayer does: notes, then clicks, in two calls. The click's
  // attack is instant and the piano's takes a few ms to reach the detection
  // threshold, so a small constant offset is expected; a clock mismatch would
  // instead vary between trials by about one buffer (11.6 ms).
  testWidgets('click to note offset is constant and inaudible', (tester) async {
    const noteOffset = Duration(milliseconds: 300);
    final gaps = <double>[];
    for (var trial = 0; trial < 6; trial++) {
      final onsets = await _captureOnsets(() async {
        engine
          ..schedule([
            const ScheduledNote(
              midi: 60,
              offset: noteOffset,
              duration: Duration(milliseconds: 100),
            ),
          ])
          ..scheduleClicks(
            count: 1,
            interval: const Duration(milliseconds: 500),
            accentEvery: 0,
          );
      }, const Duration(milliseconds: 900));
      expect(onsets, hasLength(2), reason: 'trial $trial: $onsets');
      gaps.add(onsets[1] - onsets[0]);
    }
    // ignore: avoid_print
    print('MEASURE click_to_note_ms=${gaps.map(_fmt).toList()}');
    final spread =
        gaps.reduce((a, b) => a > b ? a : b) -
        gaps.reduce((a, b) => a < b ? a : b);
    expect(spread, lessThan(0.1), reason: 'not constant: $gaps');
    for (final g in gaps) {
      expect((g - 300).abs(), lessThan(5), reason: '$gaps');
    }
  });
}

String _fmt(double v) => v.toStringAsFixed(2);

const _sampleRate = 44100;

Future<List<double>> _captureOnsets(
  Future<void> Function() action,
  Duration listenFor,
) async {
  final soloud = SoLoud.instance;
  final levels = <double>[];
  final sub = soloud.startMixerOutputStream().listen((chunk) {
    final data = ByteData.sublistView(chunk);
    for (var i = 0; i + 8 <= data.lengthInBytes; i += 8) {
      levels.add(data.getFloat32(i, Endian.little).abs());
    }
  });
  await action();
  await Future<void>.delayed(listenFor);
  soloud.stopMixerOutputStream();
  await sub.cancel();

  const threshold = 0.02;
  const quietFrames = _sampleRate * 40 ~/ 1000;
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
