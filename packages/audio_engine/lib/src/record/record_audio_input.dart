import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:record/record.dart';

import '../audio_input.dart';

/// [AudioInput] on the `record` package (ADR 0011): raw 16-bit mono PCM,
/// collected in memory and never written to disk.
///
/// `record`'s own iOS session handling is turned off: `audio_engine` owns the
/// session. While recording it is *playAndRecord* in *measurement* mode (no
/// automatic gain or voice processing, which would colour the pitch), with
/// the speaker as the output and no Bluetooth microphone (M11 decision 6).
/// [stop] and [cancel] put back the *playback* configuration the piano uses
/// and, on Android, give audio focus back to other apps.
///
/// Safe against overlapping calls: [stop], [cancel] and [dispose] made while
/// the microphone is still opening wait for it, so the microphone is never
/// left running after the caller has gone.
final class RecordAudioInput implements AudioInput {
  RecordAudioInput({
    this.sampleRate = 44100,
    this.androidSource = AndroidAudioSource.voiceRecognition,
    @visibleForTesting RecorderBackend? recorder,
    @visibleForTesting InputSession? session,
    @visibleForTesting MicPermissions? permissions,
  }) : _recorder = recorder ?? RecordPackageBackend(),
       _session = session ?? AudioSessionControl(),
       _permissions = permissions ?? PlatformMicPermissions();

  final RecorderBackend _recorder;
  final InputSession _session;
  final MicPermissions _permissions;

  /// Requested sample rate. The analysis downsamples itself (ADR 0011), so
  /// asking for the hardware's usual rate avoids a resampler we cannot see.
  final int sampleRate;

  /// Android input source. `voiceRecognition` must have noise reduction and
  /// automatic gain off (Android CDD 5.11), which suits pitch tracking.
  final AndroidAudioSource androidSource;

  final StreamController<double> _level = StreamController<double>.broadcast();
  final BytesBuilder _bytes = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _subscription;
  Completer<void>? _streamDone;
  Future<void>? _starting;
  bool _abortStart = false;
  bool _recording = false;
  bool _disposed = false;
  int _maxBytes = 0;
  bool _limitReported = false;

  @override
  Future<MicPermission> permission() => _permissions.status();

  @override
  Future<MicPermission> requestPermission() => _permissions.request();

  @override
  Future<bool> openSettings() => _permissions.openSettings();

  @override
  bool get isRecording => _recording;

  @override
  Stream<double> get level => _level.stream;

  @override
  Future<void> start({
    Duration maxLength = const Duration(seconds: 15),
    void Function()? onLimitReached,
  }) {
    if (_disposed) throw const AudioInputException('Input was disposed.');
    if (_starting != null || _recording) {
      throw const AudioInputException('Already recording.');
    }
    _abortStart = false;
    final starting = _start(maxLength, onLimitReached);
    _starting = starting;
    return starting.whenComplete(() => _starting = null);
  }

  Future<void> _start(
    Duration maxLength,
    void Function()? onLimitReached,
  ) async {
    var sessionChanged = false;
    try {
      if (await _permissions.status() != MicPermission.granted) {
        throw const AudioInputException('No microphone permission.');
      }
      await _recorder.prepare();
      sessionChanged = true;
      await _session.enterRecording();
      _bytes.clear();
      _limitReported = false;
      _maxBytes = maxLength.inMicroseconds * sampleRate ~/ 1000000 * 2;
      final stream = await _recorder.startStream(
        RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: sampleRate,
          numChannels: 1,
          androidConfig: AndroidRecordConfig(
            audioSource: androidSource,
            manageBluetooth: false,
          ),
        ),
      );
      final done = Completer<void>();
      _streamDone = done;
      _subscription = stream.listen(
        (chunk) => _onChunk(chunk, onLimitReached),
        onDone: () => done.isCompleted ? null : done.complete(),
        onError: (Object _) => done.isCompleted ? null : done.complete(),
      );
      _recording = true;
    } on Object catch (e) {
      _recording = false;
      if (sessionChanged) await _restoreQuietly();
      if (e is AudioInputException) rethrow;
      throw AudioInputException('Could not start the microphone: $e');
    }
    // cancel() or dispose() arrived while the microphone was opening.
    if (_abortStart) await _finish(_recorder.cancel);
  }

  void _onChunk(Uint8List chunk, void Function()? onLimitReached) {
    if (_bytes.length < _maxBytes) {
      final room = _maxBytes - _bytes.length;
      _bytes.add(
        chunk.length <= room ? chunk : Uint8List.sublistView(chunk, 0, room),
      );
    } else if (!_limitReported) {
      _limitReported = true;
      onLimitReached?.call();
    }
    if (!_level.isClosed) _level.add(levelOf(chunk));
  }

  @override
  Future<Recording> stop() async {
    await _waitForStart();
    if (!_recording) throw const AudioInputException('Not recording.');
    await _finish(_recorder.stop);
    return Recording(
      samples: pcm16ToFloat(_bytes.takeBytes()),
      sampleRate: sampleRate,
    );
  }

  @override
  Future<void> cancel() async {
    if (_starting != null) {
      _abortStart = true;
      await _waitForStart();
      return;
    }
    if (!_recording) return;
    await _finish(_recorder.cancel);
    _bytes.clear();
  }

  Future<void> _waitForStart() async {
    final starting = _starting;
    if (starting == null) return;
    try {
      await starting;
    } on Object {
      // The caller of start() sees the error; here only the state matters.
    }
  }

  /// Stops the recorder, lets the last queued chunks arrive, then gives the
  /// session back to playback, whatever fails on the way.
  Future<void> _finish(Future<void> Function() stopRecorder) async {
    _recording = false;
    try {
      await stopRecorder();
      await _streamDone?.future.timeout(
        const Duration(milliseconds: 500),
        onTimeout: () {},
      );
    } finally {
      await _subscription?.cancel();
      _subscription = null;
      _streamDone = null;
      await _restoreQuietly();
    }
  }

  Future<void> _restoreQuietly() async {
    try {
      await _session.leaveRecording();
    } on Object {
      // Nothing more to do: the next start() configures the session again.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await cancel();
    } finally {
      await _level.close();
      await _recorder.dispose();
    }
  }
}

/// The parts of the `record` package [RecordAudioInput] uses; a seam so
/// tests can drive start/stop races without a microphone.
abstract interface class RecorderBackend {
  /// Called before each recording (turns off `record`'s session handling).
  Future<void> prepare();
  Future<Stream<Uint8List>> startStream(RecordConfig config);
  Future<void> stop();
  Future<void> cancel();
  Future<void> dispose();
}

/// [RecorderBackend] on `record`'s [AudioRecorder].
final class RecordPackageBackend implements RecorderBackend {
  RecordPackageBackend([AudioRecorder? recorder])
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<void> prepare() async =>
      await _recorder.ios?.manageAudioSession(false);

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) =>
      _recorder.startStream(config);

  @override
  Future<void> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();
}

/// Switches the audio session for recording and back; a seam for tests.
abstract interface class InputSession {
  Future<void> enterRecording();
  Future<void> leaveRecording();
}

/// [InputSession] on `audio_session`.
final class AudioSessionControl implements InputSession {
  static const AudioSessionConfiguration recording = AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
    avAudioSessionCategoryOptions:
        AVAudioSessionCategoryOptions.defaultToSpeaker,
    avAudioSessionMode: AVAudioSessionMode.measurement,
    androidAudioAttributes: AndroidAudioAttributes(
      contentType: AndroidAudioContentType.music,
      usage: AndroidAudioUsage.media,
    ),
  );

  @override
  Future<void> enterRecording() async {
    final session = await AudioSession.instance;
    await session.configure(recording);
    await session.setActive(true);
  }

  @override
  Future<void> leaveRecording() async {
    final session = await AudioSession.instance;
    // Android: give audio focus back. iOS stays active: deactivating would
    // also stop SoLoud's output until something reactivates the session.
    if (Platform.isAndroid) await session.setActive(false);
    await session.configure(const AudioSessionConfiguration.music());
  }
}

/// Microphone permission; a seam for tests.
abstract interface class MicPermissions {
  Future<MicPermission> status();
  Future<MicPermission> request();
  Future<bool> openSettings();
}

/// permission_handler on iOS and Android. It has no macOS support, so on
/// macOS `record` asks, and Settings cannot be opened from the app.
final class PlatformMicPermissions implements MicPermissions {
  PlatformMicPermissions([AudioRecorder? recorder])
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  bool get _handler => Platform.isIOS || Platform.isAndroid;

  @override
  Future<MicPermission> status() async {
    if (!_handler) {
      return await _recorder.hasPermission(request: false)
          ? MicPermission.granted
          : MicPermission.undetermined;
    }
    return fromStatus(await ph.Permission.microphone.status);
  }

  @override
  Future<MicPermission> request() async {
    if (!_handler) {
      return await _recorder.hasPermission()
          ? MicPermission.granted
          : MicPermission.denied;
    }
    return fromStatus(await ph.Permission.microphone.request());
  }

  @override
  Future<bool> openSettings() =>
      _handler ? ph.openAppSettings() : Future.value(false);

  /// permission_handler's `denied` also means "not asked yet" on iOS, so it
  /// maps to [MicPermission.denied], which the app treats as "ask".
  static MicPermission fromStatus(ph.PermissionStatus status) =>
      switch (status) {
        ph.PermissionStatus.granted ||
        ph.PermissionStatus.limited ||
        ph.PermissionStatus.provisional => MicPermission.granted,
        ph.PermissionStatus.denied => MicPermission.denied,
        ph.PermissionStatus.permanentlyDenied ||
        ph.PermissionStatus.restricted => MicPermission.permanentlyDenied,
      };
}

/// Little-endian signed 16-bit PCM to samples from −1 to 1. A trailing odd
/// byte (half a sample) is ignored.
Float32List pcm16ToFloat(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final out = Float32List(bytes.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = data.getInt16(i * 2, Endian.little) / 32768;
  }
  return out;
}

/// Loudness of one PCM16 chunk for a level meter: RMS in dBFS mapped from
/// −60…0 dB to 0…1.
double levelOf(Uint8List chunk) {
  final samples = pcm16ToFloat(chunk);
  if (samples.isEmpty) return 0;
  var sum = 0.0;
  for (final s in samples) {
    sum += s * s;
  }
  final rms = math.sqrt(sum / samples.length);
  if (rms <= 0) return 0;
  final db = 20 * math.log(rms) / math.ln10;
  return ((db + 60) / 60).clamp(0.0, 1.0);
}
