import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/music_ui/rhythm_playback.dart';

/// Which rhythm of a demo is playing, and which of its events sounds now.
final class RhythmDemoState extends Equatable {
  const RhythmDemoState({this.rhythm, this.event});

  /// Index of the rhythm being played; null when silent.
  final int? rhythm;

  /// Event of that rhythm sounding now; null during the count-in.
  final int? event;

  @override
  List<Object?> get props => [rhythm, event];
}

/// Plays the rhythms of a [RhythmDemoBlock] one at a time, over the
/// metronome, and follows playback for the highlight.
class RhythmDemoCubit extends Cubit<RhythmDemoState> {
  RhythmDemoCubit(this.block, AudioEngine audio)
    : super(const RhythmDemoState()) {
    _player = RhythmPlayer(audio, onStep: _onStep);
  }

  final RhythmDemoBlock block;
  late final RhythmPlayer _player;
  bool _starting = false;

  void play(int index) {
    if (index < 0 || index >= block.rhythms.length) return;
    final r = block.rhythms[index];
    // Stopping the previous rhythm reports a null step; ignore it.
    _starting = true;
    _player.play(
      r.sequence,
      r.tempo,
      r.meter,
      metronome: block.metronome,
      countInBars: block.countInBars,
    );
    _starting = false;
    if (_player.isPlaying) emit(RhythmDemoState(rhythm: index));
  }

  void stop() => _player.stop();

  void _onStep(int? event) {
    if (isClosed || _starting) return;
    emit(
      event == null
          ? const RhythmDemoState()
          : RhythmDemoState(rhythm: state.rhythm, event: event),
    );
  }

  @override
  Future<void> close() {
    _player.dispose();
    return super.close();
  }
}
