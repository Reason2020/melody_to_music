import 'dart:math';

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/lesson_progress.dart';

final class ExerciseState extends Equatable {
  const ExerciseState({
    required this.questions,
    this.index = 0,
    this.feedback,
    this.firstTryCorrect = 0,
    this.missedCurrent = false,
    this.wrongChoices = const {},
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
  ];
}

/// Runs one exercise. Wrong answers explain and allow another try; the score
/// only counts questions answered right the first time. Questions with a
/// sound are played when they appear and on [playCurrent].
class ExerciseCubit extends Cubit<ExerciseState> {
  ExerciseCubit(ExerciseGenerator generator, this._audio, {Random? random})
    : super(ExerciseState(questions: generator.generate(random ?? Random())));

  final AudioEngine _audio;
  ScheduledPlayback? _playback;

  static const melodicGap = Duration(milliseconds: 700);

  /// Plays the first question's sound. Call once the audio engine is ready.
  void start() => playCurrent();

  void playCurrent() {
    final q = state.current;
    if (q == null || q.sound.isEmpty || !_audio.isReady) return;
    _playback?.cancel();
    _playback = _audio.schedule([
      for (final (i, midi) in q.sound.indexed)
        ScheduledNote(
          midi: midi,
          offset: q.harmonic ? Duration.zero : melodicGap * i,
          duration: q.harmonic
              ? const Duration(milliseconds: 1500)
              : melodicGap,
        ),
    ]);
  }

  void answerKey(int midi) {
    final q = state.current;
    if (q is KeyQuestion && !state.answeredCorrectly) _apply(q.check(midi));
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
    return super.close();
  }
}
