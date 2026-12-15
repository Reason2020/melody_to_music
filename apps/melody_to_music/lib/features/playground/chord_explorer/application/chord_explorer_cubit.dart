import 'package:audio_engine/audio_engine.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/key_sounder.dart';

final class ChordExplorerState extends Equatable {
  ChordExplorerState({
    this.rootMidi = 60,
    this.preference = AccidentalPreference.sharps,
    ChordType? type,
    this.inversion = 0,
    this.firstMidi = 48,
  }) : type = type ?? ChordType.major;

  final int rootMidi;
  final AccidentalPreference preference;
  final ChordType type;

  /// 0 = root position … 3 = third inversion (seventh chords only).
  final int inversion;

  /// Lowest key shown (a C); the keyboard shows two octaves.
  final int firstMidi;

  int get lastMidi => firstMidi + 24;

  Note get root => Note.fromMidi(rootMidi, prefer: preference);

  /// The chord spelled by the engine, voiced upward from the tapped root, or
  /// whole octaves lower if it would run off the top of the keyboard (every
  /// voicing spans less than the two octaves shown). Null if a tone would
  /// need more than a double sharp or flat.
  Chord? get chord {
    final r = root;
    try {
      for (var down = 0; ; down++) {
        final c = Chord(
          Note(r.letter, r.accidental, r.octave - down),
          type,
          inversion: inversion,
        );
        if (c.notes.last.midi <= lastMidi) return c;
      }
    } on SpellingOutOfRangeException {
      return null;
    }
  }

  /// Other chords with exactly the same spelled notes and bass, e.g. Gsus4/C
  /// for Csus2.
  List<Chord> get alsoReadAs {
    final c = chord;
    if (c == null) return const [];
    return [
      for (final other in Chord.identify(c.notes))
        if (other.type != c.type || other.root != c.root) other,
    ];
  }

  ChordExplorerState copyWith({
    int? rootMidi,
    AccidentalPreference? preference,
    ChordType? type,
    int? inversion,
    int? firstMidi,
  }) => ChordExplorerState(
    rootMidi: rootMidi ?? this.rootMidi,
    preference: preference ?? this.preference,
    type: type ?? this.type,
    inversion: inversion ?? this.inversion,
    firstMidi: firstMidi ?? this.firstMidi,
  );

  @override
  List<Object?> get props => [rootMidi, preference, type, inversion, firstMidi];
}

/// Playground: choose a root (tap a key), a chord type and an inversion; the
/// engine spells the chord.
class ChordExplorerCubit extends Cubit<ChordExplorerState> {
  ChordExplorerCubit(
    this._audio, {
    AccidentalPreference preference = AccidentalPreference.sharps,
  }) : _sounder = KeySounder(_audio),
       super(ChordExplorerState(preference: preference));

  final AudioEngine _audio;
  final KeySounder _sounder;
  ScheduledPlayback? _playback;

  static final List<ChordType> types = ChordType.values;
  static const _noteGap = Duration(milliseconds: 300);
  static const _ring = Duration(milliseconds: 1500);

  Future<void> start() => _audio.initialize();

  /// Pressing a key makes it the root.
  void keyDown(int midi) {
    _playback?.cancel();
    _sounder.down(midi);
    emit(state.copyWith(rootMidi: midi));
  }

  void keyUp(int midi) => _sounder.up(midi);

  /// Switching to a type with fewer tones falls back to root position if the
  /// inversion no longer exists (a triad has no third inversion).
  void selectType(ChordType type) {
    emit(
      state.copyWith(
        type: type,
        inversion: state.inversion < type.size ? state.inversion : 0,
      ),
    );
    play();
  }

  void selectInversion(int inversion) {
    if (inversion < 0 || inversion >= state.type.size) return;
    emit(state.copyWith(inversion: inversion));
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

  /// Plays the chord, all notes together.
  void play() {
    final c = state.chord;
    if (c == null || !_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      for (final n in c.notes)
        ScheduledNote(midi: n.midi, offset: Duration.zero, duration: _ring),
    ]);
  }

  /// Plays the chord one note at a time, from the bass up.
  void playBroken() {
    final c = state.chord;
    if (c == null || !_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      for (final (i, n) in c.notes.indexed)
        ScheduledNote(midi: n.midi, offset: _noteGap * i, duration: _noteGap),
    ]);
  }

  @override
  Future<void> close() {
    _playback?.cancel();
    _sounder.releaseAll();
    return super.close();
  }
}
