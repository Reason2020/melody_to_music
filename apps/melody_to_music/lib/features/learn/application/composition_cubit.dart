import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class CompositionState extends Equatable {
  const CompositionState({
    this.notes = const [],
    this.problems,
    this.succeeded = false,
  });

  final List<int> notes;

  /// Null until checked; empty when the melody meets every rule.
  final List<String>? problems;
  final bool succeeded;

  @override
  List<Object?> get props => [notes, problems, succeeded];
}

/// A tiny composition task: collect notes, check them against the rules, play
/// them back, over [backing] chords if there are any.
class CompositionCubit extends Cubit<CompositionState> {
  CompositionCubit(this.rules, this._audio, {this.backing = const []})
    : super(const CompositionState());

  final List<MelodyRule> rules;
  final AudioEngine _audio;

  /// Chords (MIDI notes) played under the melody, one per note. They sound
  /// an octave lower than written so the melody stands out.
  final List<List<int>> backing;
  ScheduledPlayback? _playback;

  static const noteLength = Duration(milliseconds: 450);

  /// Note length when there are chords underneath: slower, so each chord can
  /// be heard.
  static const backedNoteLength = Duration(milliseconds: 900);

  void addNote(int midi) => emit(
    CompositionState(notes: [...state.notes, midi], succeeded: state.succeeded),
  );

  void undo() {
    if (state.notes.isEmpty) return;
    emit(
      CompositionState(
        notes: state.notes.sublist(0, state.notes.length - 1),
        succeeded: state.succeeded,
      ),
    );
  }

  void clear() => emit(CompositionState(succeeded: state.succeeded));

  /// Checks the melody; plays it back when it meets every rule.
  void check() {
    final problems = problemsWith(state.notes, rules);
    final ok = problems.isEmpty;
    emit(
      CompositionState(
        notes: state.notes,
        problems: problems,
        succeeded: state.succeeded || ok,
      ),
    );
    if (ok) play();
  }

  void play() {
    if (state.notes.isEmpty || !_audio.isReady) return;
    _playback?.cancel();
    final length = backing.isEmpty ? noteLength : backedNoteLength;
    _playback = _audio.schedule([
      for (final (i, midi) in state.notes.indexed)
        ScheduledNote(midi: midi, offset: length * i, duration: length),
      for (final (i, chord) in backing.take(state.notes.length).indexed)
        for (final midi in chord)
          ScheduledNote(
            midi: midi - 12,
            offset: length * i,
            duration: length,
            velocity: 0.5,
          ),
    ]);
  }

  @override
  Future<void> close() {
    _playback?.cancel();
    return super.close();
  }
}
