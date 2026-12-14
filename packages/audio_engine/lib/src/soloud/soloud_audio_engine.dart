import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../audio_engine.dart';
import '../piano_samples.dart';
import '../sample_map.dart';
import '../scheduled_note.dart';

/// [AudioEngine] backed by SoLoud (via flutter_soloud) playing a sampled
/// piano.
///
/// - Live notes use [SoLoud.play], which starts at the next output buffer, for
///   the lowest latency.
/// - Chords, sequences and metronome clicks use [SoLoud.playScheduled] against
///   the engine clock, so timing is sample-accurate and independent of Dart
///   timers.
final class SoloudAudioEngine implements AudioEngine {
  SoloudAudioEngine({
    SoLoud? soloud,
    this.bufferSize = 512,
    this.maxVoices = 64,
    this.release = const Duration(milliseconds: 150),
    this.scheduleLeadIn = const Duration(milliseconds: 50),
  }) : _soloud = soloud ?? SoLoud.instance;

  final SoLoud _soloud;

  /// Output buffer in frames. Smaller = lower latency, higher risk of
  /// dropouts. 512 frames at 44.1 kHz ≈ 11.6 ms.
  final int bufferSize;

  /// Simultaneous voices. Decaying notes keep voices busy, so this must be
  /// well above the number of keys held at once.
  final int maxVoices;

  /// Fade-out applied when a note ends, to avoid clicks.
  final Duration release;

  /// Delay added before scheduled batches, so the first note is not late
  /// while the batch is still being submitted.
  final Duration scheduleLeadIn;

  final SampleMap _map = SampleMap(
    PianoSamples.sampledMidi,
    tuningCorrectionCents: PianoSamples.tuningCorrectionCents,
  );
  final Map<int, AudioSource> _samples = {};
  AudioSource? _click;
  AudioSource? _accentClick;
  bool _ready = false;
  Future<void>? _initializing;

  /// How long [initialize] took the last time it ran.
  Duration? loadTime;

  @override
  bool get isReady => _ready;

  @override
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    final stopwatch = Stopwatch()..start();
    // SoLoud leaves the iOS audio session unset. The "music" configuration
    // (AVAudioSessionCategoryPlayback; media usage on Android) keeps the piano
    // audible when the iPhone's silent switch is on, like other instrument
    // apps.
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    if (!_soloud.isInitialized) {
      await _soloud.init(bufferSize: bufferSize);
    }
    _soloud.setMaxActiveVoiceCount(maxVoices);
    _enableSafetyLimiter();
    final loaded = await Future.wait([
      for (final midi in _map.sampledNotes)
        _soloud.loadAsset(PianoSamples.assetFor(midi)),
    ]);
    for (final (i, midi) in _map.sampledNotes.indexed) {
      _samples[midi] = loaded[i];
    }
    _click = await _soloud.loadAsset(
      'packages/audio_engine/assets/metronome/click.wav',
    );
    _accentClick = await _soloud.loadAsset(
      'packages/audio_engine/assets/metronome/click_accent.wav',
    );
    loadTime = stopwatch.elapsed;
    _ready = true;
  }

  /// A master limiter that only acts close to full scale, so many overlapping
  /// voices (a held chord plus a glissando) can never clip. Normal playing
  /// peaks around 0.8 and is not touched.
  void _enableSafetyLimiter() {
    final limiter = _soloud.filters.limiterFilter;
    if (!limiter.isActive) limiter.activate();
    limiter.threshold.value = -1; // dB: starts limiting at ~0.89
    limiter.outputCeiling.value = -0.5; // dB: never above ~0.94
  }

  @override
  VoiceId noteOn(int midi, {double velocity = 0.8}) {
    final choice = _choose(midi);
    final handle = _soloud.play(
      _samples[choice.sampleMidi]!,
      volume: velocityToVolume(velocity),
      scale: choice.playbackSpeed,
    );
    return VoiceId(handle.id);
  }

  @override
  void noteOff(VoiceId voice) {
    _checkReady();
    final handle = SoundHandle(voice.value);
    _soloud
      ..fadeVolume(handle, 0, release)
      ..scheduleStop(handle, release);
  }

  @override
  void playNotes(
    List<int> midis, {
    Duration duration = const Duration(seconds: 2),
    double velocity = 0.8,
  }) {
    // Scheduling every note at the same engine time guarantees they start on
    // the same sample instead of possibly straddling a buffer boundary.
    schedule([
      for (final midi in midis)
        ScheduledNote(
          midi: midi,
          offset: Duration.zero,
          duration: duration,
          velocity: velocity,
        ),
    ]);
  }

  @override
  SoloudScheduledPlayback schedule(List<ScheduledNote> notes) {
    final start = _soloud.getEngineTime() + scheduleLeadIn;
    final handles = <SoundHandle>[];
    for (final note in notes) {
      final choice = _choose(note.midi);
      final at = start + note.offset;
      final handle = _soloud.playScheduled(
        _samples[choice.sampleMidi]!,
        at,
        volume: velocityToVolume(note.velocity),
        scale: choice.playbackSpeed,
      );
      _soloud.fadeScheduled(
        handle,
        at + note.duration,
        0,
        release,
        thenStop: true,
      );
      handles.add(handle);
    }
    return SoloudScheduledPlayback(_soloud, handles);
  }

  @override
  SoloudScheduledPlayback scheduleClicks({
    required int count,
    required Duration interval,
    int accentEvery = 4,
    Duration startOffset = Duration.zero,
  }) {
    _checkReady();
    final start = _soloud.getEngineTime() + scheduleLeadIn + startOffset;
    final handles = [
      for (var beat = 0; beat < count; beat++)
        _soloud.playScheduled(
          accentEvery > 0 && beat % accentEvery == 0 ? _accentClick! : _click!,
          start + interval * beat,
        ),
    ];
    return SoloudScheduledPlayback(_soloud, handles);
  }

  @override
  void stopAll() {
    if (_soloud.isInitialized) _soloud.stopAll();
  }

  @override
  Future<void> dispose() async {
    if (!_soloud.isInitialized) return;
    _soloud.stopAll();
    await _soloud.disposeAllSources();
    _samples.clear();
    _ready = false;
    _initializing = null;
  }

  SampleChoice _choose(int midi) {
    _checkReady();
    if (midi < _map.lowest || midi > _map.highest) {
      throw RangeError.range(midi, _map.lowest, _map.highest, 'midi');
    }
    return _map.choose(midi);
  }

  void _checkReady() {
    if (!_ready) {
      throw StateError('Call AudioEngine.initialize() before playing notes.');
    }
  }
}

/// A batch of scheduled SoLoud voices.
final class SoloudScheduledPlayback implements ScheduledPlayback {
  SoloudScheduledPlayback(this._soloud, this._handles);

  final SoLoud _soloud;
  final List<SoundHandle> _handles;

  /// The voices of this batch, in scheduling order. For diagnostics and
  /// device tests; features should use [cancel] only.
  List<SoundHandle> get handles => List.unmodifiable(_handles);

  static const _fade = Duration(milliseconds: 20);

  @override
  void cancel() {
    for (final handle in _handles) {
      // A short fade avoids a click on notes that are already sounding.
      _soloud.fadeVolume(handle, 0, _fade);
    }
    unawaited(
      Future<void>.delayed(_fade, () async {
        for (final handle in _handles) {
          await _soloud.stop(handle);
        }
      }),
    );
  }
}
