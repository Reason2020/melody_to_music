import 'package:audio_engine/audio_engine.dart';

/// Records what would be played instead of making sound.
class FakeAudioEngine implements AudioEngine {
  final List<String> log = [];

  /// Every batch passed to [schedule], in order.
  final List<List<ScheduledNote>> scheduled = [];
  bool _ready = false;
  int _nextVoice = 1;
  final Map<VoiceId, int> _voices = {};

  @override
  bool get isReady => _ready;

  @override
  Future<void> initialize() async => _ready = true;

  @override
  VoiceId noteOn(int midi, {double velocity = 0.8}) {
    final voice = VoiceId(_nextVoice++);
    _voices[voice] = midi;
    log.add('on $midi');
    return voice;
  }

  @override
  void noteOff(VoiceId voice) => log.add('off ${_voices[voice]}');

  @override
  void playNotes(
    List<int> midis, {
    Duration duration = const Duration(seconds: 2),
    double velocity = 0.8,
  }) => log.add('chord $midis');

  @override
  ScheduledPlayback schedule(List<ScheduledNote> notes) {
    log.add('schedule ${notes.length}');
    scheduled.add(notes);
    return _NoPlayback();
  }

  @override
  ScheduledPlayback scheduleClicks({
    required int count,
    required Duration interval,
    int accentEvery = 4,
    Duration startOffset = Duration.zero,
  }) => _NoPlayback();

  @override
  void stopAll() => log.add('stopAll');

  @override
  double tuningA4 = 440;

  @override
  double volume = 1;

  @override
  Future<void> dispose() async => _ready = false;
}

class _NoPlayback implements ScheduledPlayback {
  @override
  void cancel() {}
}
