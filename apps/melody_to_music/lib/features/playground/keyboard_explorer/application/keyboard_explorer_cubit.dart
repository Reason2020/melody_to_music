import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import 'keyboard_explorer_state.dart';

class KeyboardExplorerCubit extends Cubit<KeyboardExplorerState> {
  KeyboardExplorerCubit(
    this._audio, {
    AccidentalPreference preference = AccidentalPreference.sharps,
  }) : super(KeyboardExplorerState(preference: preference));

  final AudioEngine _audio;
  final Map<int, VoiceId> _sounding = {};

  /// Prepares audio. Safe to call more than once.
  Future<void> start() => _audio.initialize();

  void keyDown(int midi) {
    if (_audio.isReady) {
      final previous = _sounding.remove(midi);
      if (previous != null) _audio.noteOff(previous);
      _sounding[midi] = _audio.noteOn(midi);
    }
    emit(state.copyWith(selection: _nextSelection(midi)));
  }

  void keyUp(int midi) {
    final voice = _sounding.remove(midi);
    if (voice != null) _audio.noteOff(voice);
  }

  List<int> _nextSelection(int midi) => switch (state.mode) {
    ExplorerMode.identify => [midi],
    // A third tap starts a new measurement.
    ExplorerMode.steps =>
      state.selection.length == 1 ? [state.selection.first, midi] : [midi],
  };

  void setMode(ExplorerMode mode) =>
      emit(state.copyWith(mode: mode, selection: const []));

  void setLabelMode(LabelMode labelMode) =>
      emit(state.copyWith(labelMode: labelMode));

  void togglePreference() => emit(
    state.copyWith(
      preference: state.preference == AccidentalPreference.sharps
          ? AccidentalPreference.flats
          : AccidentalPreference.sharps,
    ),
  );

  void shiftOctave(int direction) {
    final allowed = direction < 0 ? state.canShiftDown : state.canShiftUp;
    if (!allowed) return;
    emit(state.copyWith(firstMidi: state.firstMidi + 12 * direction.sign));
  }

  void setOctaves(int octaves) {
    final clamped = octaves.clamp(1, 4);
    var first = state.firstMidi;
    while (first + 12 * clamped > KeyboardExplorerState.highestC) {
      first -= 12;
    }
    emit(state.copyWith(octaves: clamped, firstMidi: first));
  }

  void clearSelection() => emit(state.copyWith(selection: const []));

  @override
  Future<void> close() {
    _sounding.values.forEach(_audio.noteOff);
    _sounding.clear();
    return super.close();
  }
}
