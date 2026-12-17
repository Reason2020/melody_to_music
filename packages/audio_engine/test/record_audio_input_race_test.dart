// RecordAudioInput state handling with fake recorder, session and
// permissions: overlapping start/stop/cancel/dispose never leave the
// microphone running or the session in recording mode (M11 review fix).
import 'dart:async';
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:audio_engine/src/record/record_audio_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

class _FakeRecorder implements RecorderBackend {
  final List<String> log = [];
  StreamController<Uint8List>? controller;
  Completer<void>? gate;
  Object? startError;

  bool get running => controller != null && !controller!.isClosed;

  @override
  Future<void> prepare() async => log.add('prepare');

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    log.add('startStream');
    if (gate != null) await gate!.future;
    if (startError != null) throw startError!;
    controller = StreamController<Uint8List>();
    return controller!.stream;
  }

  void send(List<int> samples) {
    final d = ByteData(samples.length * 2);
    for (final (i, s) in samples.indexed) {
      d.setInt16(i * 2, s, Endian.little);
    }
    controller!.add(d.buffer.asUint8List());
  }

  @override
  Future<void> stop() async {
    log.add('stop');
    await controller?.close();
  }

  @override
  Future<void> cancel() async {
    log.add('cancel');
    await controller?.close();
  }

  @override
  Future<void> dispose() async => log.add('dispose');
}

class _FakeSession implements InputSession {
  bool recording = false;
  Object? enterError;

  @override
  Future<void> enterRecording() async {
    if (enterError != null) throw enterError!;
    recording = true;
  }

  @override
  Future<void> leaveRecording() async => recording = false;
}

class _FakePermissions implements MicPermissions {
  MicPermission value = MicPermission.granted;

  @override
  Future<MicPermission> status() async => value;
  @override
  Future<MicPermission> request() async => value;
  @override
  Future<bool> openSettings() async => false;
}

void main() {
  late _FakeRecorder recorder;
  late _FakeSession session;
  late _FakePermissions permissions;
  late RecordAudioInput input;

  setUp(() {
    recorder = _FakeRecorder();
    session = _FakeSession();
    permissions = _FakePermissions();
    input = RecordAudioInput(
      sampleRate: 1000,
      recorder: recorder,
      session: session,
      permissions: permissions,
    );
  });

  test('records chunks and restores the session on stop', () async {
    await input.start();
    expect(session.recording, isTrue);
    expect(input.isRecording, isTrue);
    recorder.send([16384, -16384]);
    final r = await input.stop();
    expect(r.samples, [0.5, -0.5]);
    expect(r.sampleRate, 1000);
    expect(session.recording, isFalse);
    expect(input.isRecording, isFalse);
  });

  test('chunks still queued when stop is called are kept', () async {
    await input.start();
    recorder
      ..send([16384])
      ..send([8192]);
    final r = await input.stop();
    expect(r.samples, [0.5, 0.25]);
  });

  test(
    'without permission start throws and the session is untouched',
    () async {
      permissions.value = MicPermission.denied;
      await expectLater(input.start(), throwsA(isA<AudioInputException>()));
      expect(recorder.log, isEmpty);
      expect(session.recording, isFalse);
    },
  );

  test('a session error is wrapped and playback is restored', () async {
    session.enterError = StateError('phone call');
    await expectLater(input.start(), throwsA(isA<AudioInputException>()));
    expect(session.recording, isFalse);
    expect(input.isRecording, isFalse);
  });

  test('a recorder error is wrapped and playback is restored', () async {
    recorder.startError = Exception('busy');
    await expectLater(input.start(), throwsA(isA<AudioInputException>()));
    expect(session.recording, isFalse);
  });

  test('start while starting throws; no second stream', () async {
    recorder.gate = Completer<void>();
    final first = input.start();
    expect(input.start, throwsA(isA<AudioInputException>()));
    recorder.gate!.complete();
    await first;
    expect(recorder.log.where((e) => e == 'startStream'), hasLength(1));
    await input.cancel();
  });

  test('cancel during start closes the microphone once it opens', () async {
    recorder.gate = Completer<void>();
    final starting = input.start();
    final cancelling = input.cancel();
    recorder.gate!.complete();
    await starting;
    await cancelling;
    expect(recorder.log, contains('cancel'));
    expect(recorder.running, isFalse);
    expect(session.recording, isFalse);
    expect(input.isRecording, isFalse);
  });

  test(
    'dispose during start closes the microphone and the level stream',
    () async {
      recorder.gate = Completer<void>();
      final starting = input.start();
      final disposing = input.dispose();
      recorder.gate!.complete();
      await starting;
      await disposing;
      expect(recorder.running, isFalse);
      expect(session.recording, isFalse);
      expect(recorder.log.last, 'dispose');
      expect(input.start, throwsA(isA<AudioInputException>()));
    },
  );

  test('stop during start waits and returns the recording', () async {
    recorder.gate = Completer<void>();
    final starting = input.start();
    final stopping = input.stop();
    recorder.gate!.complete();
    await starting;
    final r = await stopping;
    expect(r.samples, isEmpty);
    expect(session.recording, isFalse);
  });

  test('stop when not recording throws', () async {
    await expectLater(input.stop(), throwsA(isA<AudioInputException>()));
  });

  test(
    'the length limit is reported once and extra audio is dropped',
    () async {
      var reported = 0;
      await input.start(
        maxLength: const Duration(milliseconds: 2), // 2 samples at 1 kHz
        onLimitReached: () => reported++,
      );
      recorder
        ..send([1, 2, 3])
        ..send([4])
        ..send([5]);
      final r = await input.stop();
      expect(r.samples, hasLength(2));
      expect(reported, 1);
    },
  );

  test('level readings are sent while recording', () async {
    final levels = <double>[];
    final sub = input.level.listen(levels.add);
    await input.start();
    recorder.send(List.filled(16, 32767));
    await input.stop();
    await sub.cancel();
    expect(levels.single, closeTo(1, 1e-3));
  });
}
