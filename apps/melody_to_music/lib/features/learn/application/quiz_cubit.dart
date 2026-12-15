import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class QuizState extends Equatable {
  const QuizState({
    required this.questions,
    this.index = 0,
    this.chosen,
    this.wrongChoices = const {},
  });

  final List<QuizQuestion> questions;
  final int index;

  /// The option chosen most recently for the current question.
  final int? chosen;

  /// Options already tried and found wrong for the current question.
  final Set<int> wrongChoices;

  bool get done => index >= questions.length;
  QuizQuestion? get current => done ? null : questions[index];
  bool get answeredCorrectly =>
      chosen != null && current != null && current!.isCorrect(chosen!);

  @override
  List<Object?> get props => [index, chosen, wrongChoices];
}

/// A knowledge check: pick until right, with an explanation either way.
///
/// The options of each question are shuffled, so the position of the right
/// answer says nothing.
class QuizCubit extends Cubit<QuizState> {
  QuizCubit(List<QuizQuestion> questions, {Random? random})
    : super(QuizState(questions: _shuffled(questions, random ?? Random())));

  static List<QuizQuestion> _shuffled(List<QuizQuestion> qs, Random random) => [
    for (final q in qs)
      () {
        final order = [for (var i = 0; i < q.options.length; i++) i]
          ..shuffle(random);
        return QuizQuestion(
          prompt: q.prompt,
          options: [for (final i in order) q.options[i]],
          correctIndex: order.indexOf(q.correctIndex),
          explanation: q.explanation,
        );
      }(),
  ];

  void choose(int option) {
    final q = state.current;
    if (q == null || state.answeredCorrectly) return;
    emit(
      QuizState(
        questions: state.questions,
        index: state.index,
        chosen: option,
        wrongChoices: q.isCorrect(option)
            ? state.wrongChoices
            : {...state.wrongChoices, option},
      ),
    );
  }

  void next() {
    if (!state.answeredCorrectly) return;
    emit(QuizState(questions: state.questions, index: state.index + 1));
  }
}
