import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/key_sounder.dart';

final class IntervalExplorerState extends Equatable {
  const IntervalExplorerState({
    this.rootMidi = 60,
    this.preference = AccidentalPreference.sharps,
    this.interval = Interval.majorThird,
    this.descending = false,
    this.firstMidi = 48,
  });

  final int rootMidi;
  final AccidentalPreference preference;
  final Interval interval;
  final bool descending;

  /// Lowest key shown (a C); the keyboard shows two octaves.
  final int firstMidi;

  int get lastMidi => firstMidi + 24;

  Note get root => Note.fromMidi(rootMidi, prefer: preference);

  /// The other note, spelled by the theory engine; null if it would need
  /// more than a double sharp or flat.
  Note? get other {
    try {
      return root.transpose(interval, descending: descending);
    } on SpellingOutOfRangeException {
      return null;
    }
  }

  /// Lower and upper note, for explanations.
  (Note, Note)? get pair {
    final o = other;
    if (o == null) return null;
    return descending ? (o, root) : (root, o);
  }

  IntervalExplorerState copyWith({
    int? rootMidi,
    AccidentalPreference? preference,
    Interval? interval,
    bool? descending,
    int? firstMidi,
  }) => IntervalExplorerState(
    rootMidi: rootMidi ?? this.rootMidi,
    preference: preference ?? this.preference,
    interval: interval ?? this.interval,
    descending: descending ?? this.descending,
    firstMidi: firstMidi ?? this.firstMidi,
  );

  @override
  List<Object?> get props => [
    rootMidi,
    preference,
    interval,
    descending,
    firstMidi,
  ];
}

/// Playground: choose a starting note and an interval; the engine spells the
/// other note.
class IntervalExplorerCubit extends Cubit<IntervalExplorerState> {
  IntervalExplorerCubit(
    this._audio, {
    AccidentalPreference preference = AccidentalPreference.sharps,
  }) : _sounder = KeySounder(_audio),
       super(IntervalExplorerState(preference: preference));

  final AudioEngine _audio;
  final KeySounder _sounder;
  ScheduledPlayback? _playback;

  static final List<Interval> intervals = intervalsWithinOctave;
  static const _gap = Duration(milliseconds: 600);

  Future<void> start() => _audio.initialize();

  /// Pressing a key makes it the starting note.
  void keyDown(int midi) {
    _playback?.cancel();
    _sounder.down(midi);
    emit(state.copyWith(rootMidi: midi));
  }

  void keyUp(int midi) => _sounder.up(midi);

  void selectInterval(Interval interval) {
    emit(state.copyWith(interval: interval));
    playMelodic();
  }

  void setDescending(bool descending) {
    emit(state.copyWith(descending: descending));
    playMelodic();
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

  /// Starting note, then the other note.
  void playMelodic() {
    final other = state.other;
    if (other == null || !_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      ScheduledNote(
        midi: state.rootMidi,
        offset: Duration.zero,
        duration: _gap,
      ),
      ScheduledNote(midi: other.midi, offset: _gap, duration: _gap),
    ]);
  }

  /// Both notes together.
  void playHarmonic() {
    final other = state.other;
    if (other == null || !_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      for (final m in [state.rootMidi, other.midi])
        ScheduledNote(midi: m, offset: Duration.zero, duration: _gap * 2),
    ]);
  }

  @override
  Future<void> close() {
    _playback?.cancel();
    _sounder.releaseAll();
    return super.close();
  }
}
