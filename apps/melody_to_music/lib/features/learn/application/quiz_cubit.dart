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
class QuizCubit extends Cubit<QuizState> {
  QuizCubit(List<QuizQuestion> questions)
    : super(QuizState(questions: questions));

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
