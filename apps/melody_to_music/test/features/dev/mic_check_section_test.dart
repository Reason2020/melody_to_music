// M11 step A mic check: the WAV writer and the recording summary, plus the
// section's record → stop flow against FakeAudioInput.
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/features/dev/audio_lab/mic_check_section.dart';
import 'package:pitch_analysis/pitch_analysis.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_audio_input.dart';

void main() {
  test('wavBytes writes a 16-bit mono PCM header and samples', () {
    final wav = wavBytes(
      Recording(samples: Float32List.fromList([0, 0.5, -1]), sampleRate: 16000),
    );
    final d = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 16)), 'WAVEfmt ');
    expect(d.getUint16(20, Endian.little), 1); // PCM
    expect(d.getUint16(22, Endian.little), 1); // mono
    expect(d.getUint32(24, Endian.little), 16000);
    expect(d.getUint16(34, Endian.little), 16);
    expect(d.getUint32(40, Endian.little), 6);
    expect(wav.length, 44 + 6);
    expect(
      [for (var i = 0; i < 3; i++) d.getInt16(44 + i * 2, Endian.little)],
      [0, 16384, -32768],
    );
  });

  test('describe reports peak, clipping and length', () {
    final r = Recording(
      samples: Float32List.fromList([0.5, -1, 0.25, 0]),
      sampleRate: 4,
    );
    final s = describe(r, closeMs: 7);
    expect(s, contains('1.00 s at 4 Hz'));
    expect(s, contains('peak 0.0 dBFS'));
    expect(s, contains('clipped 1'));
    expect(s, contains('stopped in 7 ms'));
    expect(
      describe(Recording(samples: Float32List(0), sampleRate: 4), closeMs: 1),
      contains('empty'),
    );
  });

  testWidgets('records, stops and summarises; stops the piano first', (
    tester,
  ) async {
    final engine = FakeAudioEngine();
    final input = FakeAudioInput();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MicCheckSection(engine: engine, input: input),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Permission: granted'), findsOneWidget);

    await tester.tap(find.text('Record (max 15 s)'));
    await tester.pump();
    expect(input.log, ['start']);
    expect(engine.log, contains('stopAll'));
    expect(find.text('Stop'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(input.log, ['start', 'stop']);
    expect(find.textContaining('Take 1 · 0.50 s at 16000 Hz'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows the error when the microphone cannot open', (
    tester,
  ) async {
    final input = FakeAudioInput()
      ..startError = const AudioInputException('No microphone permission.');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MicCheckSection(engine: FakeAudioEngine(), input: input),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Record (max 15 s)'));
    await tester.pump();
    expect(find.text('No microphone permission.'), findsOneWidget);
  });

  test('measuredRate estimates the delivered rate from wall-clock time', () {
    final r = Recording(samples: Float32List(48000), sampleRate: 44100);
    expect(measuredRate(r, const Duration(seconds: 1)), 'measured ≈ 48000 Hz');
    expect(
      measuredRate(r, const Duration(milliseconds: 200)),
      contains('too short'),
    );
  });

  test('heardText names notes with cents and times', () {
    final result = PitchAnalysis(
      notes: const [
        SungNote(
          midi: 69,
          cents: -12.4,
          start: Duration(milliseconds: 500),
          end: Duration(milliseconds: 1250),
          confidence: 0.9,
        ),
      ],
      track: F0Track(
        hop: const Duration(milliseconds: 10),
        hz: const [],
        voicedProbability: const [],
      ),
      tuningOffsetCents: -11.6,
      verdict: AnalysisVerdict.ok,
    );
    expect(
      heardText(result, 42),
      'ok, tuning −12c, analysed in 42 ms: A4 −12c (0.50–1.25 s)',
    );
  });

  testWidgets('without permission Record shows the error, not a crash', (
    tester,
  ) async {
    final input = FakeAudioInput(permissionState: MicPermission.denied);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MicCheckSection(engine: FakeAudioEngine(), input: input),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Record (max 15 s)'));
    await tester.pump();
    expect(find.text('No microphone permission.'), findsOneWidget);
    expect(input.isRecording, isFalse);
  });
}
