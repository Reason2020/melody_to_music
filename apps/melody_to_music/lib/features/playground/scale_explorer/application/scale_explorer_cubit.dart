import 'package:audio_engine/audio_engine.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/key_sounder.dart';

final class ScaleExplorerState extends Equatable {
  ScaleExplorerState({
    this.tonicMidi = 60,
    this.preference = AccidentalPreference.sharps,
    ScaleType? type,
    this.descending = false,
    this.firstMidi = 48,
  }) : type = type ?? ScaleType.major;

  final int tonicMidi;
  final AccidentalPreference preference;
  final ScaleType type;

  /// Show and play the scale coming down (from the tonic an octave up).
  final bool descending;

  /// Lowest key shown (a C); the keyboard shows two octaves.
  final int firstMidi;

  int get lastMidi => firstMidi + 24;

  Note get tonic => Note.fromMidi(tonicMidi, prefer: preference);

  /// The scale spelled by the engine; null if it would need more than a
  /// double sharp or flat.
  Scale? get scale {
    try {
      return Scale(tonic, type);
    } on SpellingOutOfRangeException {
      return null;
    }
  }

  /// One octave in the chosen direction, tonic to tonic.
  List<Note> get line {
    final s = scale;
    if (s == null) return const [];
    return descending ? s.descending() : s.ascending();
  }

  /// Degree number (1 = tonic, 8 = tonic an octave up) of each note in
  /// [line].
  List<int> get degreeNumbers {
    final n = line.length;
    return [for (var i = 0; i < n; i++) descending ? n - i : i + 1];
  }

  ScaleExplorerState copyWith({
    int? tonicMidi,
    AccidentalPreference? preference,
    ScaleType? type,
    bool? descending,
    int? firstMidi,
  }) => ScaleExplorerState(
    tonicMidi: tonicMidi ?? this.tonicMidi,
    preference: preference ?? this.preference,
    type: type ?? this.type,
    descending: descending ?? this.descending,
    firstMidi: firstMidi ?? this.firstMidi,
  );

  @override
  List<Object?> get props => [
    tonicMidi,
    preference,
    type,
    descending,
    firstMidi,
  ];
}

/// Playground: choose a tonic (tap a key) and a scale type; the engine spells
/// the scale.
class ScaleExplorerCubit extends Cubit<ScaleExplorerState> {
  ScaleExplorerCubit(
    this._audio, {
    AccidentalPreference preference = AccidentalPreference.sharps,
  }) : _sounder = KeySounder(_audio),
       super(ScaleExplorerState(preference: preference));

  final AudioEngine _audio;
  final KeySounder _sounder;
  ScheduledPlayback? _playback;

  static final List<ScaleType> types = ScaleType.values;
  static const _noteLength = Duration(milliseconds: 350);

  Future<void> start() => _audio.initialize();

  /// Pressing a key makes it the tonic.
  void keyDown(int midi) {
    _playback?.cancel();
    _sounder.down(midi);
    emit(state.copyWith(tonicMidi: midi));
  }

  void keyUp(int midi) => _sounder.up(midi);

  void selectType(ScaleType type) {
    emit(state.copyWith(type: type));
    play();
  }

  void setDescending(bool descending) {
    emit(state.copyWith(descending: descending));
    play();
  }

  void togglePreference() => emit(
    state.copyWith(
      preference: state.preference == AccidentalPreference.sharps
          ? AccidentalPreference.flats
          : AccidentalPreference.sharps,
    ),
  );

  void shiftOctave(int direction) {
    final first = state.firstMidi + 12 * direction.sign;
    if (first < 24 || first + 24 > 108) return;
    emit(state.copyWith(firstMidi: first));
  }

  /// Plays the scale one octave in the chosen direction.
  void play() {
    final line = state.line;
    if (line.isEmpty || !_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      for (final (i, note) in line.indexed)
        ScheduledNote(
          midi: note.midi,
          offset: _noteLength * i,
          duration: _noteLength,
        ),
    ]);
  }

  @override
  Future<void> close() {
    _playback?.cancel();
    _sounder.releaseAll();
    return super.close();
  }
}
