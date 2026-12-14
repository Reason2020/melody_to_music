import 'dart:async';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Plays a sequence. The sound is scheduled on the audio clock; the state (the
/// index of the note sounding, or null) only drives the key highlight.
class ListenCubit extends Cubit<int?> {
  ListenCubit(this.notes, this.noteLength, this._audio) : super(null);

  final List<int> notes;
  final Duration noteLength;
  final AudioEngine _audio;
  ScheduledPlayback? _playback;
  Timer? _timer;

  void play() {
    if (!_audio.isReady) return;
    stop();
    _playback = _audio.schedule([
      for (final (i, midi) in notes.indexed)
        ScheduledNote(midi: midi, offset: noteLength * i, duration: noteLength),
    ]);
    emit(0);
    var i = 0;
    _timer = Timer.periodic(noteLength, (t) {
      i++;
      if (i >= notes.length) {
        t.cancel();
        emit(null);
      } else {
        emit(i);
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _playback?.cancel();
    if (!isClosed) emit(null);
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _playback?.cancel();
    return super.close();
  }
}
