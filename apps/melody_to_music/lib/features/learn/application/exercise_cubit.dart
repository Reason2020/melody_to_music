import 'dart:math';

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../shared/music_ui/rhythm_playback.dart';
import '../domain/lesson_progress.dart';

final class ExerciseState extends Equatable {
  const ExerciseState({
    required this.questions,
    this.index = 0,
    this.feedback,
    this.firstTryCorrect = 0,
    this.missedCurrent = false,
    this.wrongChoices = const {},
    this.selectedKeys = const {},
    this.addedValues = const [],
  });

  final List<ExerciseQuestion> questions;
  final int index;

  /// Feedback on the latest answer to the current question.
  final AnswerFeedback? feedback;
  final int firstTryCorrect;

  /// The current question already had a wrong answer.
  final bool missedCurrent;

  /// Options already tried (wrongly) for the current choice question.
  final Set<int> wrongChoices;

  /// Keys selected so far for the current [KeysQuestion].
  final Set<int> selectedKeys;

  /// Values added so far for the current [RhythmBuildQuestion].
  final List<RhythmicValue> addedValues;

  bool get done => index >= questions.length;
  ExerciseQuestion? get current => done ? null : questions[index];
  bool get answeredCorrectly => feedback?.correct ?? false;

  ExerciseScore get score =>
      ExerciseScore(firstTryCorrect: firstTryCorrect, total: questions.length);

  @override
  List<Object?> get props => [
    questions,
    index,
    feedback?.correct,
    feedback?.message,
    firstTryCorrect,
    missedCurrent,
    wrongChoices,
    selectedKeys,
    addedValues,
  ];
}

/// Runs one exercise. Wrong answers explain and allow another try; the score
/// only counts questions answered right the first time. Questions with a
/// sound are played when they appear and on [playCurrent].
class ExerciseCubit extends Cubit<ExerciseState> {
  ExerciseCubit(ExerciseGenerator generator, this._audio, {Random? random})
    : super(ExerciseState(questions: generator.generate(random ?? Random()))) {
    _rhythmPlayer = RhythmPlayer(_audio, onStep: (_) {});
  }

  final AudioEngine _audio;
  ScheduledPlayback? _playback;
  late final RhythmPlayer _rhythmPlayer;

  /// Tempo for playing back a built rhythm (beats of its meter per minute)
  /// when the question has no tempo of its own.
  static const builtRhythmBpm = 80;

  static const melodicGap = Duration(milliseconds: 700);
  static const harmonicLength = Duration(milliseconds: 1500);

  /// Time between the chords of a [ExerciseQuestion.chordSequence].
  static const chordGap = Duration(milliseconds: 900);

  /// Plays the first question's sound. Call once the audio engine is ready.
  void start() => playCurrent();

  /// Plays the current question's [ExerciseQuestion.sound], then its
  /// [ExerciseQuestion.chordSequence].
  void playCurrent() {
    final q = state.current;
    if (q == null || !q.hasSound || !_audio.isReady) return;
    _playback?.cancel();
    _rhythmPlayer.stop();
    if (q.rhythm case final r?) {
      // Rhythm questions are heard over the metronome after a bar of
      // count-in, so the beat is clear before the rhythm starts.
      _rhythmPlayer.play(r.sequence, r.tempo, r.meter, countInBars: 1);
    }
    if (q.sound.isEmpty && q.chordSequence.isEmpty) return;
    final soundLength = q.sound.isEmpty
        ? Duration.zero
        : q.harmonic
        ? harmonicLength
        : melodicGap * q.sound.length;
    final chords = q.chordSequence;
    _playback = _audio.schedule([
      for (final (i, midi) in q.sound.indexed)
        ScheduledNote(
          midi: midi,
          offset: q.harmonic ? Duration.zero : melodicGap * i,
          duration: q.harmonic ? harmonicLength : melodicGap,
        ),
      for (final (i, chord) in chords.indexed)
        for (final midi in chord)
          ScheduledNote(
            midi: midi,
            offset: soundLength + chordGap * i,
            duration: i == chords.length - 1 ? harmonicLength : chordGap,
          ),
    ]);
  }

  void answerKey(int midi) {
    final q = state.current;
    if (q is KeyQuestion && !state.answeredCorrectly) _apply(q.check(midi));
  }

  /// Selects or deselects a key for a [KeysQuestion]; the key sounds either
  /// way (the keyboard plays it).
  void toggleKey(int midi) {
    if (state.current is! KeysQuestion || state.answeredCorrectly) return;
    final keys = state.selectedKeys.contains(midi)
        ? ({...state.selectedKeys}..remove(midi))
        : {...state.selectedKeys, midi};
    emit(_copy(selectedKeys: keys));
  }

  void clearKeys() {
    if (state.answeredCorrectly) return;
    emit(_copy(selectedKeys: const {}));
  }

  /// Checks the selected keys; plays them together when they are right.
  void checkKeys() {
    final q = state.current;
    if (q is! KeysQuestion ||
        state.answeredCorrectly ||
        state.selectedKeys.isEmpty) {
      return;
    }
    final feedback = q.check(state.selectedKeys);
    _apply(feedback);
    if (feedback.correct) _playTogether(state.selectedKeys);
  }

  void _playTogether(Set<int> keys) {
    if (!_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      for (final midi in keys.toList()..sort())
        ScheduledNote(
          midi: midi,
          offset: Duration.zero,
          duration: const Duration(milliseconds: 1500),
        ),
    ]);
  }

  /// The current state with a new key or value selection.
  ExerciseState _copy({
    Set<int>? selectedKeys,
    List<RhythmicValue>? addedValues,
  }) => ExerciseState(
    questions: state.questions,
    index: state.index,
    feedback: state.feedback,
    firstTryCorrect: state.firstTryCorrect,
    missedCurrent: state.missedCurrent,
    wrongChoices: state.wrongChoices,
    selectedKeys: selectedKeys ?? state.selectedKeys,
    addedValues: addedValues ?? state.addedValues,
  );

  /// Adds a note of [value] to the current [RhythmBuildQuestion].
  void addValue(RhythmicValue value) {
    if (state.current is! RhythmBuildQuestion || state.answeredCorrectly) {
      return;
    }
    emit(_copy(addedValues: [...state.addedValues, value]));
  }

  void undoValue() {
    if (state.answeredCorrectly || state.addedValues.isEmpty) return;
    emit(
      _copy(
        addedValues: state.addedValues.sublist(0, state.addedValues.length - 1),
      ),
    );
  }

  void clearValues() {
    if (state.answeredCorrectly) return;
    emit(_copy(addedValues: const []));
  }

  /// The given events followed by notes of the added values, as checked:
  /// added notes use the pitch of the given notes (the question's pitch),
  /// or [rhythmPitch] when nothing is given.
  static List<TimedEvent> builtEvents(
    RhythmBuildQuestion q,
    List<RhythmicValue> added,
  ) {
    final pitch =
        q.given.whereType<TimedNote>().firstOrNull?.note ?? rhythmPitch;
    return [...q.given, for (final v in added) TimedNote(pitch, v)];
  }

  /// Checks the added values; plays the finished rhythm when it is right.
  void checkRhythm() {
    final q = state.current;
    if (q is! RhythmBuildQuestion ||
        state.answeredCorrectly ||
        state.addedValues.isEmpty) {
      return;
    }
    final feedback = q.check(state.addedValues);
    _apply(feedback);
    if (feedback.correct && _audio.isReady) {
      _rhythmPlayer.play(
        TimedSequence(builtEvents(q, state.addedValues)),
        // The question's own tempo when it has one (CompleteBarQuestion).
        q.rhythm?.tempo ?? Tempo.forMeter(builtRhythmBpm, q.meter),
        q.meter,
      );
    }
  }

  void choose(int option) {
    final q = state.current;
    if (q is ChoiceQuestion &&
        !state.answeredCorrectly &&
        !state.wrongChoices.contains(option)) {
      _apply(q.choose(option), option: option);
    }
  }

  void _apply(AnswerFeedback feedback, {int? option}) {
    final firstTry = feedback.correct && !state.missedCurrent;
    emit(
      ExerciseState(
        questions: state.questions,
        index: state.index,
        feedback: feedback,
        firstTryCorrect: state.firstTryCorrect + (firstTry ? 1 : 0),
        missedCurrent: state.missedCurrent || !feedback.correct,
        wrongChoices: !feedback.correct && option != null
            ? {...state.wrongChoices, option}
            : state.wrongChoices,
        selectedKeys: state.selectedKeys,
        addedValues: state.addedValues,
      ),
    );
  }

  /// Moves on after a correct answer.
  void next() {
    if (!state.answeredCorrectly) return;
    emit(
      ExerciseState(
        questions: state.questions,
        index: state.index + 1,
        firstTryCorrect: state.firstTryCorrect,
      ),
    );
    playCurrent();
  }

  @override
  Future<void> close() {
    _playback?.cancel();
    _rhythmPlayer.dispose();
    return super.close();
  }
}
