import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/key_sounder.dart';
import '../../../../shared/music_ui/progression_player.dart';
import '../domain/saved_progression.dart';

final class ProgressionExplorerState extends Equatable {
  const ProgressionExplorerState({
    this.tonicMidi = 60,
    this.preference = AccidentalPreference.sharps,
    this.mode = KeyMode.major,
    this.numerals = const [],
    this.sevenths = false,
    this.bpm = 90,
    this.active,
  });

  final int tonicMidi;
  final AccidentalPreference preference;
  final KeyMode mode;
  final List<RomanNumeral> numerals;

  /// Whether the palette offers seventh chords instead of triads.
  final bool sevenths;

  /// Tempo; each chord lasts two beats.
  final int bpm;

  /// The chord being played or looked at, or null.
  final int? active;

  static const maxChords = 8;
  static const minBpm = 40, maxBpm = 200;

  MusicalKey get key =>
      MusicalKey(Note.fromMidi(tonicMidi, prefer: preference), mode);

  Duration get chordLength =>
      Duration(microseconds: (2 * 60 * 1000000 / bpm).round());

  Progression get progression => Progression(key, numerals);

  /// The chords spelled in [key], or null if one would need more than a
  /// double sharp or flat.
  List<Chord>? get chords {
    try {
      return progression.chords;
    } on SpellingOutOfRangeException {
      return null;
    }
  }

  /// The chords of the key offered in the palette.
  List<RomanNumeral> get diatonicPalette =>
      sevenths ? key.sevenths : key.triads;

  /// Applied chords offered in the palette: V7 and vii°7 of each triad the
  /// key can tonicize (V/x and vii°/x when triads are chosen), leaving out any
  /// that cannot be spelled.
  List<RomanNumeral> get appliedPalette => [
    for (final target in key.secondaryTargets)
      for (final (degree, type)
          in sevenths
              ? [
                  (5, ChordType.dominantSeventh),
                  (7, ChordType.diminishedSeventh),
                ]
              : [(5, ChordType.major), (7, ChordType.diminished)])
        RomanNumeral(degree, type, target: target),
  ].where(_spellable).toList();

  bool _spellable(RomanNumeral n) {
    try {
      n.chordIn(key);
      return true;
    } on SpellingOutOfRangeException {
      return false;
    }
  }

  ProgressionExplorerState copyWith({
    int? tonicMidi,
    AccidentalPreference? preference,
    KeyMode? mode,
    List<RomanNumeral>? numerals,
    bool? sevenths,
    int? bpm,
    int? Function()? active,
  }) => ProgressionExplorerState(
    tonicMidi: tonicMidi ?? this.tonicMidi,
    preference: preference ?? this.preference,
    mode: mode ?? this.mode,
    numerals: numerals ?? this.numerals,
    sevenths: sevenths ?? this.sevenths,
    bpm: bpm ?? this.bpm,
    active: active == null ? this.active : active(),
  );

  @override
  List<Object?> get props => [
    tonicMidi,
    preference,
    mode,
    numerals,
    sevenths,
    bpm,
    active,
  ];
}

/// A ready-made progression for the presets menu.
final class ProgressionPreset {
  const ProgressionPreset(this.name, this.numerals);

  final String name;

  /// Roman numerals separated by spaces.
  final String numerals;
}

/// Playground: build a progression from the chords of a key (and applied
/// chords), hear it at a tempo, see numerals, symbols, functions and the
/// cadence.
class ProgressionExplorerCubit extends Cubit<ProgressionExplorerState> {
  ProgressionExplorerCubit(this._audio)
    : _sounder = KeySounder(_audio),
      super(const ProgressionExplorerState()) {
    _player = ProgressionPlayer(_audio, onStep: _onStep);
  }

  final AudioEngine _audio;
  final KeySounder _sounder;
  late final ProgressionPlayer _player;

  static const majorPresets = [
    ProgressionPreset('I–IV–V–I', 'I IV V I'),
    ProgressionPreset('I–V–vi–IV (pop)', 'I V vi IV'),
    ProgressionPreset('I–vi–IV–V (50s)', 'I vi IV V'),
    ProgressionPreset('ii7–V7–I (jazz)', 'ii7 V7 IM7'),
    ProgressionPreset('I–vi–ii–V–I', 'I vi ii V I'),
    ProgressionPreset('With V7/V', 'I IV V7/V V7 I'),
    ProgressionPreset('Deceptive', 'I IV V vi'),
  ];

  static const minorPresets = [
    ProgressionPreset('i–iv–V–i', 'i iv V i'),
    ProgressionPreset('i–VI–III–VII', 'i VI III VII'),
    ProgressionPreset('iiø7–V7–i (jazz)', 'iiø7 V7 i'),
    ProgressionPreset('i–VII–VI–V', 'i VII VI V'),
    ProgressionPreset('With V7/iv', 'i V7/iv iv V7 i'),
    ProgressionPreset('Deceptive', 'i iv V VI'),
  ];

  List<ProgressionPreset> get presets =>
      state.mode == KeyMode.major ? majorPresets : minorPresets;

  Future<void> start() => _audio.initialize();

  void _onStep(int? index) {
    if (!isClosed) emit(state.copyWith(active: () => index));
  }

  /// Pressing a key makes it the tonic; the chords keep their numerals.
  void keyDown(int midi) {
    _player.stop();
    _sounder.down(midi);
    emit(state.copyWith(tonicMidi: midi, active: () => null));
  }

  void keyUp(int midi) => _sounder.up(midi);

  /// Switching mode starts a new progression: numerals of one mode rarely
  /// make sense in the other.
  void selectMode(KeyMode mode) {
    if (mode == state.mode) return;
    _player.stop();
    emit(state.copyWith(mode: mode, numerals: const [], active: () => null));
  }

  void toggleSevenths() => emit(state.copyWith(sevenths: !state.sevenths));

  void togglePreference() => emit(
    state.copyWith(
      preference: state.preference == AccidentalPreference.sharps
          ? AccidentalPreference.flats
          : AccidentalPreference.sharps,
    ),
  );

  /// Adds a chord at the end (up to [ProgressionExplorerState.maxChords]) and
  /// plays it.
  void add(RomanNumeral numeral) {
    if (state.numerals.length >= ProgressionExplorerState.maxChords) return;
    _player.stop();
    final numerals = [...state.numerals, numeral];
    emit(state.copyWith(numerals: numerals, active: () => numerals.length - 1));
    _playChord(numerals.length - 1);
  }

  /// Shows and plays chord [index].
  void select(int index) {
    if (index < 0 || index >= state.numerals.length) return;
    _player.stop();
    emit(state.copyWith(active: () => index));
    _playChord(index);
  }

  void removeLast() {
    if (state.numerals.isEmpty) return;
    _player.stop();
    emit(
      state.copyWith(
        numerals: state.numerals.sublist(0, state.numerals.length - 1),
        active: () => null,
      ),
    );
  }

  void clear() {
    _player.stop();
    emit(state.copyWith(numerals: const [], active: () => null));
  }

  void loadPreset(ProgressionPreset preset) {
    _player.stop();
    emit(
      state.copyWith(
        numerals: Progression.parse(state.key, preset.numerals).numerals,
        active: () => null,
      ),
    );
    play();
  }

  /// Opens a saved progression: its key, chords and tempo, and plays it.
  void loadSaved(SavedProgression saved) {
    _player.stop();
    final key = saved.progression.key;
    emit(
      state.copyWith(
        tonicMidi: key.tonic.midi,
        // A natural tonic reads the same either way: keep the user's choice.
        preference: switch (key.tonic.accidental.alteration) {
          > 0 => AccidentalPreference.sharps,
          < 0 => AccidentalPreference.flats,
          _ => null,
        },
        mode: key.mode,
        numerals: saved.progression.numerals,
        bpm: saved.bpm,
        active: () => null,
      ),
    );
    play();
  }

  void changeTempo(int delta) {
    final bpm = (state.bpm + delta).clamp(
      ProgressionExplorerState.minBpm,
      ProgressionExplorerState.maxBpm,
    );
    emit(state.copyWith(bpm: bpm));
  }

  /// The voicing of every chord (see [voiceProgression]).
  List<List<Note>> get voicing => switch (state.chords) {
    final chords? => voiceProgression(chords),
    null => const [],
  };

  void play() {
    final v = voicing;
    if (v.isEmpty) return;
    _player.play([
      for (final chord in v) [for (final n in chord) n.midi],
    ], chordLength: state.chordLength);
  }

  void stop() => _player.stop();

  bool get isPlaying => _player.isPlaying;

  void _playChord(int index) {
    final v = voicing;
    if (index >= v.length) return;
    _player.playChord([for (final n in v[index]) n.midi]);
  }

  @override
  Future<void> close() {
    _player.dispose();
    _sounder.releaseAll();
    return super.close();
  }
}
