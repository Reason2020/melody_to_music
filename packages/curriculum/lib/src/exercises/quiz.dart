/// A multiple-choice knowledge check.
final class QuizQuestion {
  const QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
  // correctIndex is validated for every lesson by test/curriculum_test.dart.

  final String prompt;
  final List<String> options;
  final int correctIndex;

  /// Shown after any answer: why the right answer is right.
  final String explanation;

  bool isCorrect(int index) => index == correctIndex;
}
