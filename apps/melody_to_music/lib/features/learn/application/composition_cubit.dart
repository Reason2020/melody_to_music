import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../shared/music_ui/rhythm_playback.dart';

final class CompositionState extends Equatable {
  const CompositionState({
    this.events = const [],
    this.problems,
    this.succeeded = false,
    this.pen = RhythmicValue.quarter,
    this.selectedIndex,
    this.playingIndex,
  });

  /// The melody so far: notes (spelled from the key pressed) and rests.
  /// Without a [RhythmSpec] every note is a quarter and the values are
  /// ignored.
  final List<TimedEvent> events;

  /// Null until checked; empty when the melody meets every rule.
  final List<String>? problems;
  final bool succeeded;

  /// The value the next added note or rest gets.
  final RhythmicValue pen;

  /// The event picked so its value can be changed.
  final int? selectedIndex;

  /// The event sounding during playback (rhythm compositions only).
  final int? playingIndex;

  /// MIDI numbers of the notes, rests skipped: what pitch rules check.
  List<int> get notes => [
    for (final e in events)
      if (e case TimedNote(:final note)) note.midi,
  ];

  @override
  List<Object?> get props => [
    events,
    problems,
    succeeded,
    pen,
    selectedIndex,
    playingIndex,
  ];
}

/// A composition task: collect notes (and, with a [rhythm], values and
/// rests), check them against the rules, play them back.
///
/// Without a [rhythm] this behaves as before M10: notes one after another at
/// [noteLength], over [backing] chords if there are any. With a [rhythm] the
/// melody is played in its meter and tempo over the metronome, and
/// [rhythmRules] (plus barline crossings) are checked after the pitch rules.
class CompositionCubit extends Cubit<CompositionState> {
  CompositionCubit(
    this.rules,
    this._audio, {
    this.backing = const [],
    this.rhythm,
    this.rhythmRules = const [],
  }) : super(
         CompositionState(pen: rhythm?.defaultValue ?? RhythmicValue.quarter),
       ) {
    _player = RhythmPlayer(_audio, onStep: _onStep);
  }

  final List<MelodyRule> rules;
  final AudioEngine _audio;

  /// Chords (MIDI notes) played under the melody, one per note. They sound
  /// an octave lower than written so the melody stands out.
  final List<List<int>> backing;

  /// How the melody is placed in time; null for pitch-only challenges.
  final RhythmSpec? rhythm;
  final List<RhythmRule> rhythmRules;

  ScheduledPlayback? _playback;
  late final RhythmPlayer _player;

  static const noteLength = Duration(milliseconds: 450);

  /// Note length when there are chords underneath: slower, so each chord can
  /// be heard.
  static const backedNoteLength = Duration(milliseconds: 900);

  /// Where the melody falls in the bars; null without a [rhythm].
  BarLayout? get layout => switch (rhythm) {
    final spec? => TimedSequence(state.events).layoutIn(spec.meter),
    null => null,
  };

  void addNote(int midi) =>
      _edit([...state.events, TimedNote(Note.fromMidi(midi), state.pen)]);

  /// Adds a rest of the current [CompositionState.pen] value. Only for
  /// rhythm challenges that allow rests.
  void addRest() {
    if (!(rhythm?.allowRests ?? false)) return;
    _edit([...state.events, TimedRest(state.pen)]);
  }

  void undo() {
    if (state.events.isEmpty) return;
    _edit(state.events.sublist(0, state.events.length - 1));
  }

  void clear() => _edit(const []);

  /// Sets the value for notes and rests added next.
  void setPen(RhythmicValue value) => emit(_copy(pen: value));

  /// Picks event [index] (or un-picks it when it is already picked).
  void select(int index) {
    if (index < 0 || index >= state.events.length) return;
    emit(
      state.selectedIndex == index
          ? _copy(clearSelected: true)
          : _copy(selectedIndex: index),
    );
  }

  /// Gives event [index] the value [value], keeping its pitch.
  void setValueAt(int index, RhythmicValue value) {
    if (index < 0 || index >= state.events.length) return;
    final events = [...state.events];
    events[index] = switch (events[index]) {
      TimedNote(:final note) => TimedNote(note, value),
      TimedRest() => TimedRest(value),
    };
    _edit(events, selectedIndex: index);
  }

  /// A palette tap: changes the picked event, or sets the pen when nothing
  /// is picked.
  void chooseValue(RhythmicValue value) {
    final i = state.selectedIndex;
    if (i == null) {
      setPen(value);
    } else {
      setValueAt(i, value);
    }
  }

  /// Checks the melody; plays it back when it meets every rule.
  void check() {
    final problems = [
      ...problemsWith(state.notes, rules),
      if (layout case final l?)
        ...rhythmProblemsWith(l, rhythmRules, palette: rhythm?.palette),
    ];
    final ok = problems.isEmpty;
    emit(
      CompositionState(
        events: state.events,
        problems: problems,
        succeeded: state.succeeded || ok,
        pen: state.pen,
        selectedIndex: state.selectedIndex,
      ),
    );
    if (ok) play();
  }

  void play() {
    if (state.events.isEmpty || !_audio.isReady) return;
    if (rhythm case final spec?) {
      _player.play(
        TimedSequence(state.events),
        spec.tempo,
        spec.meter,
        countInBars: 1,
      );
      return;
    }
    _playback?.cancel();
    final notes = state.notes;
    final length = backing.isEmpty ? noteLength : backedNoteLength;
    _playback = _audio.schedule([
      for (final (i, midi) in notes.indexed)
        ScheduledNote(midi: midi, offset: length * i, duration: length),
      for (final (i, chord) in backing.take(notes.length).indexed)
        for (final midi in chord)
          ScheduledNote(
            midi: midi - 12,
            offset: length * i,
            duration: length,
            velocity: 0.5,
          ),
    ]);
  }

  void stop() => _player.stop();

  void _onStep(int? index) {
    if (isClosed) return;
    emit(_copy(playingIndex: index, clearPlaying: index == null));
  }

  /// A new melody: earlier check results no longer apply.
  void _edit(List<TimedEvent> events, {int? selectedIndex}) {
    _player.stop();
    emit(
      CompositionState(
        events: events,
        succeeded: state.succeeded,
        pen: state.pen,
        selectedIndex: selectedIndex,
      ),
    );
  }

  CompositionState _copy({
    RhythmicValue? pen,
    int? selectedIndex,
    bool clearSelected = false,
    int? playingIndex,
    bool clearPlaying = false,
  }) => CompositionState(
    events: state.events,
    problems: state.problems,
    succeeded: state.succeeded,
    pen: pen ?? state.pen,
    selectedIndex: clearSelected ? null : selectedIndex ?? state.selectedIndex,
    playingIndex: clearPlaying ? null : playingIndex ?? state.playingIndex,
  );

  @override
  Future<void> close() {
    _playback?.cancel();
    _player.dispose();
    return super.close();
  }
}
