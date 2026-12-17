import 'dart:typed_data';

/// Whether the app may use the microphone.
enum MicPermission {
  /// Not asked yet: [AudioInput.requestPermission] will show the system prompt.
  undetermined,

  /// Allowed.
  granted,

  /// Not granted, but asking may still show the system prompt: refused once
  /// on Android, or (on iOS, where the plugin cannot tell) not asked yet.
  /// Treat it like [undetermined]: ask when the learner taps Record.
  denied,

  /// Refused for good (or blocked by parental controls): only the system
  /// Settings app can change it, so offer [AudioInput.openSettings].
  permanentlyDenied,
}

/// A finished recording: mono samples from −1 to 1 at [sampleRate].
final class Recording {
  Recording({required this.samples, required this.sampleRate})
    : assert(sampleRate > 0, 'sampleRate must be positive');

  /// Mono samples, −1 to 1.
  final Float32List samples;

  /// Samples per second.
  final int sampleRate;

  /// How long the recording is.
  Duration get length =>
      Duration(microseconds: samples.length * 1000000 ~/ sampleRate);
}

/// Records from the microphone. Deliberately small, like [AudioEngine]:
/// features talk to this interface only, and tests use a fake.
///
/// Record, then analyse (ADR 0011): [stop] returns the whole phrase. The
/// implementation owns the audio session while recording and gives it back
/// to playback afterwards. Callers stop any playback before [start] (no
/// playback while recording in v1: the piano would leak into the microphone).
abstract interface class AudioInput {
  /// The current permission, without asking.
  Future<MicPermission> permission();

  /// Shows the system prompt if the learner has not answered yet, and returns
  /// the result. Call this only when the learner starts a recording.
  Future<MicPermission> requestPermission();

  /// Opens the app's page in the system Settings app. Returns false if that
  /// is not possible on this platform.
  Future<bool> openSettings();

  /// Starts recording. Throws [AudioInputException] if the microphone cannot
  /// be opened (for example, without permission).
  ///
  /// Recording stops collecting samples after [maxLength] and then calls
  /// [onLimitReached]; the caller still calls [stop] to get the result.
  Future<void> start({
    Duration maxLength = const Duration(seconds: 15),
    void Function()? onLimitReached,
  });

  /// Input loudness while recording, about 20 times a second: 0 (silence,
  /// −60 dBFS or below) to 1 (full scale). For a level meter only.
  Stream<double> get level;

  /// Whether a recording is running.
  bool get isRecording;

  /// Stops recording and returns everything recorded since [start].
  Future<Recording> stop();

  /// Stops recording and throws the audio away.
  Future<void> cancel();

  /// Releases the microphone.
  Future<void> dispose();
}

/// The microphone could not be used.
final class AudioInputException implements Exception {
  const AudioInputException(this.message);

  final String message;

  @override
  String toString() => 'AudioInputException: $message';
}
