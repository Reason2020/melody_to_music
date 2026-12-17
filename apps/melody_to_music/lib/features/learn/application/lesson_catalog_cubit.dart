import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/result.dart';
import '../../progress/domain/game_stats.dart';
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
/// tabs. The lesson player reports changes through [update].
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

  /// Shows [progress] for its lesson without reading storage again.
  void update(LessonProgress progress) => emit([
    for (final e in state)
      e.lesson.id == progress.lessonId ? LessonEntry(e.lesson, progress) : e,
  ]);

  /// The lesson to suggest: the first one started but not finished, otherwise
  /// the first not finished. Null when every lesson is complete.
  static LessonEntry? nextUp(List<LessonEntry> entries) {
    final open = entries.where((e) => !e.progress.isComplete);
    return open.where((e) => e.progress.isStarted).firstOrNull ??
        open.firstOrNull;
  }
}

/// Rewards for the lessons in [entries].
GameStats gameStatsOf(List<LessonEntry> entries) =>
    GameStats.from([for (final e in entries) (e.lesson, e.progress)]);
