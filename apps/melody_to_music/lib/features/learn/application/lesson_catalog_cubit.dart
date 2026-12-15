import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/result.dart';
import '../domain/lesson_progress.dart';
import '../domain/progress_repository.dart';

final class LessonEntry extends Equatable {
  const LessonEntry(this.lesson, this.progress);

  final Lesson lesson;
  final LessonProgress progress;

  @override
  List<Object?> get props => [lesson.id, progress];
}

/// All lessons with the learner's progress. Shared by the Learn and Progress
/// tabs; [refresh] after a lesson changes progress.
class LessonCatalogCubit extends Cubit<List<LessonEntry>> {
  LessonCatalogCubit(this._repository, {List<Lesson>? lessons})
    : _lessons = lessons ?? Curriculum.lessons,
      super(const []);

  final ProgressRepository _repository;
  final List<Lesson> _lessons;

  Future<void> refresh() async {
    final entries = <LessonEntry>[];
    for (final lesson in _lessons) {
      final result = await _repository.load(lesson.id);
      entries.add(
        LessonEntry(lesson, switch (result) {
          Ok(:final value) => value,
          Err() => LessonProgress(lessonId: lesson.id),
        }),
      );
    }
    if (!isClosed) emit(entries);
  }
}

/// Helpers over the catalog, shared by the Learn and Progress tabs.
extension LessonCatalog on List<LessonEntry> {
  /// The lesson to continue: the first one started but not finished, else
  /// the first one not started. Null when every lesson is complete.
  LessonEntry? get next =>
      where((e) => e.progress.isStarted && !e.progress.isComplete)
          .firstOrNull ??
      where((e) => !e.progress.isStarted).firstOrNull;

  int get completed => where((e) => e.progress.isComplete).length;

  /// The entries of [unit], in its order.
  List<LessonEntry> inUnit(CurriculumUnit unit) => [
    for (final lesson in unit.lessons)
      ?where((e) => e.lesson.id == lesson.id).firstOrNull,
  ];

  /// Questions answered right the first time, and questions answered, over
  /// every exercise of every lesson.
  (int, int) get firstTryTotals {
    var right = 0, total = 0;
    for (final e in this) {
      for (final s in e.progress.exerciseScores.values) {
        right += s.firstTryCorrect;
        total += s.total;
      }
    }
    return (right, total);
  }
}

/// The title of exercise [exerciseId] in [lesson], or the id if it is no
/// longer in the lesson.
String exerciseTitle(Lesson lesson, String exerciseId) {
  for (final section in lesson.sections) {
    for (final block in section.blocks.whereType<ExerciseBlock>()) {
      if (block.id == exerciseId) return block.title;
    }
  }
  return exerciseId;
}
