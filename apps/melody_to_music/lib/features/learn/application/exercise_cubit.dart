import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../domain/lesson_progress.dart';

final class ExerciseState extends Equatable {
  const ExerciseState({
    required this.questions,
    this.index = 0,
    this.feedback,
    this.firstTryCorrect = 0,
    this.missedCurrent = false,
  });

  final List<ExerciseQuestion> questions;
  final int index;

  /// Feedback on the latest answer to the current question.
  final AnswerFeedback? feedback;
  final int firstTryCorrect;

  /// The current question already had a wrong answer.
  final bool missedCurrent;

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
  ];
}

/// Runs one exercise. Wrong answers explain and allow another try; the score
/// only counts questions answered right the first time.
class ExerciseCubit extends Cubit<ExerciseState> {
  ExerciseCubit(ExerciseGenerator generator, {Random? random})
    : super(ExerciseState(questions: generator.generate(random ?? Random())));

  void answerKey(int midi) {
    final q = state.current;
    if (q is FindKeyQuestion && !state.answeredCorrectly) _apply(q.check(midi));
  }

  void answerLetter(NoteLetter letter) {
    final q = state.current;
    if (q is NameKeyQuestion && !state.answeredCorrectly) {
      _apply(q.check(letter));
    }
  }

  void _apply(AnswerFeedback feedback) {
    final firstTry = feedback.correct && !state.missedCurrent;
    emit(
      ExerciseState(
        questions: state.questions,
        index: state.index,
        feedback: feedback,
        firstTryCorrect: state.firstTryCorrect + (firstTry ? 1 : 0),
        missedCurrent: state.missedCurrent || !feedback.correct,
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
  }
}
