import 'package:audio_engine/audio_engine.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/rhythm_playback.dart';

final class RhythmExplorerState extends Equatable {
  const RhythmExplorerState({
    this.meter = TimeSignature.fourFour,
    this.bpm = RhythmExplorerCubit.defaultBpm,
    this.events = const [],
    this.pen = RhythmicValue.quarter,
    this.metronome = true,
    this.bars = 1,
    this.playing = false,
    this.playingIndex,
  });

  /// One of [RhythmExplorerCubit.meters].
  final TimeSignature meter;
  final int bpm;

  /// Notes (all on [RhythmExplorerCubit.pitch]) and rests, in order.
  final List<TimedEvent> events;

  /// The value the next note or rest gets.
  final RhythmicValue pen;
  final bool metronome;

  /// How many bars the rhythm should fill: 1 or 2.
  final int bars;

  /// True from Play until the rhythm (and its count-in) has finished.
  final bool playing;

  /// The event sounding now; null during the count-in or when not playing.
  final int? playingIndex;

  TimedSequence get sequence => TimedSequence(events);
  BarLayout get layout => sequence.layoutIn(meter);
  BarFill get fill => layout.fillOf(bars);

  /// The tempo counts the meter's beat (quarter notes in 2/4, 3/4, 4/4).
  Tempo get tempo => Tempo.forMeter(bpm, meter);

  RhythmExplorerState copyWith({
    TimeSignature? meter,
    int? bpm,
    List<TimedEvent>? events,
    RhythmicValue? pen,
    bool? metronome,
    int? bars,
    bool? playing,
    int? Function()? playingIndex,
  }) => RhythmExplorerState(
    meter: meter ?? this.meter,
    bpm: bpm ?? this.bpm,
    events: events ?? this.events,
    pen: pen ?? this.pen,
    metronome: metronome ?? this.metronome,
    bars: bars ?? this.bars,
    playing: playing ?? this.playing,
    playingIndex: playingIndex == null ? this.playingIndex : playingIndex(),
  );

  @override
  List<Object?> get props => [
    meter,
    bpm,
    events,
    pen,
    metronome,
    bars,
    playing,
    playingIndex,
  ];
}

/// Playground → Rhythm: build a bar or two from note values and rests, see
/// it on the beat grid, and hear it over the metronome. Nothing is saved.
class RhythmExplorerCubit extends Cubit<RhythmExplorerState> {
  RhythmExplorerCubit(this._audio) : super(const RhythmExplorerState()) {
    _player = RhythmPlayer(_audio, onStep: _onStep);
  }

  final AudioEngine _audio;
  late final RhythmPlayer _player;

  /// The meters taught in lesson 11.
  static const List<TimeSignature> meters = [
    TimeSignature.twoFour,
    TimeSignature.threeFour,
    TimeSignature.fourFour,
  ];

  /// The values offered, longest first.
  static const List<RhythmicValue> palette = [
    RhythmicValue.whole,
    RhythmicValue.dottedHalf,
    RhythmicValue.half,
    RhythmicValue.dottedQuarter,
    RhythmicValue.quarter,
    RhythmicValue.eighth,
  ];

  static const int minBpm = 40;
  static const int maxBpm = 200;
  static const int defaultBpm = 80;
  static const int bpmStep = 5;

  /// Every note is played on this pitch: the rhythm is what matters here.
  static const Note pitch = Note(NoteLetter.c, Accidental.natural, 5);

  Future<void> start() => _audio.initialize();

  void setMeter(TimeSignature meter) {
    if (!meters.contains(meter) || meter == state.meter) return;
    _stopPlayback();
    emit(state.copyWith(meter: meter));
  }

  void setBpm(int bpm) {
    final clamped = bpm.clamp(minBpm, maxBpm);
    if (clamped == state.bpm) return;
    _stopPlayback();
    emit(state.copyWith(bpm: clamped));
  }

  void faster() => setBpm(state.bpm + bpmStep);
  void slower() => setBpm(state.bpm - bpmStep);

  void setPen(RhythmicValue value) => emit(state.copyWith(pen: value));

  void setBars(int bars) {
    if (bars < 1 || bars > 2 || bars == state.bars) return;
    emit(state.copyWith(bars: bars));
  }

  void setMetronome(bool on) {
    _stopPlayback();
    emit(state.copyWith(metronome: on));
  }

  void addNote() => _add(TimedNote(pitch, state.pen));
  void addRest() => _add(TimedRest(state.pen));

  void _add(TimedEvent event) {
    _stopPlayback();
    emit(state.copyWith(events: [...state.events, event]));
  }

  void undo() {
    if (state.events.isEmpty) return;
    _stopPlayback();
    emit(
      state.copyWith(events: state.events.sublist(0, state.events.length - 1)),
    );
  }

  void clear() {
    if (state.events.isEmpty) return;
    _stopPlayback();
    emit(state.copyWith(events: const []));
  }

  /// Plays the rhythm (with a one-bar count-in when the metronome is on).
  /// Does nothing when there is nothing to play or the audio is not ready.
  void play() {
    if (state.events.isEmpty || !_audio.isReady) return;
    _player.play(
      state.sequence,
      state.tempo,
      state.meter,
      metronome: state.metronome,
      countInBars: state.metronome ? 1 : 0,
    );
    emit(state.copyWith(playing: true));
  }

  void stop() => _stopPlayback();

  void _stopPlayback() => _player.stop();

  void _onStep(int? index) {
    if (isClosed) return;
    emit(
      state.copyWith(
        playingIndex: () => index,
        playing: index == null ? false : null,
      ),
    );
  }

  @override
  Future<void> close() {
    _player.dispose();
    return super.close();
  }
}
