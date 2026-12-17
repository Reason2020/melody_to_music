import 'dart:async';
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';

/// A microphone that "records" prepared samples: set [permissionState] and
/// [nextRecording], then drive the code under test. Nothing touches real
/// audio hardware. Follows the [AudioInput] contract of `RecordAudioInput`:
/// [start] throws without permission or while recording, [stop] throws when
/// not recording.
class FakeAudioInput implements AudioInput {
  FakeAudioInput({
    this.permissionState = MicPermission.granted,
    this.permissionAfterRequest = MicPermission.granted,
  });

  /// What [permission] returns.
  MicPermission permissionState;

  /// What [requestPermission] changes the permission to.
  MicPermission permissionAfterRequest;

  /// What [stop] returns. Defaults to half a second of silence at 16 kHz.
  Recording? nextRecording;

  /// When set, [start] throws this.
  AudioInputException? startError;

  /// Calls, in order: `request`, `settings`, `start`, `stop`, `cancel`.
  final List<String> log = [];

  final StreamController<double> _level = StreamController<double>.broadcast();
  bool _recording = false;
  void Function()? _onLimitReached;

  /// Sends a level reading to listeners of [level].
  void emitLevel(double value) => _level.add(value);

  /// Simulates the 15-second limit.
  void reachLimit() => _onLimitReached?.call();

  @override
  Future<MicPermission> permission() async => permissionState;

  @override
  Future<MicPermission> requestPermission() async {
    log.add('request');
    return permissionState = permissionAfterRequest;
  }

  @override
  Future<bool> openSettings() async {
    log.add('settings');
    return true;
  }

  @override
  Future<void> start({
    Duration maxLength = const Duration(seconds: 15),
    void Function()? onLimitReached,
  }) async {
    log.add('start');
    if (startError case final error?) throw error;
    if (_recording) throw const AudioInputException('Already recording.');
    if (permissionState != MicPermission.granted) {
      throw const AudioInputException('No microphone permission.');
    }
    _recording = true;
    _onLimitReached = onLimitReached;
  }

  @override
  Stream<double> get level => _level.stream;

  @override
  bool get isRecording => _recording;

  @override
  Future<Recording> stop() async {
    log.add('stop');
    if (!_recording) throw const AudioInputException('Not recording.');
    _recording = false;
    return nextRecording ??
        Recording(samples: Float32List(8000), sampleRate: 16000);
  }

  @override
  Future<void> cancel() async {
    log.add('cancel');
    _recording = false;
  }

  @override
  Future<void> dispose() => _level.close();
}
