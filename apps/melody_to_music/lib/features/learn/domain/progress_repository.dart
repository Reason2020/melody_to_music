import '../../../core/error/result.dart';
import 'lesson_progress.dart';

abstract interface class ProgressRepository {
  /// The stored progress, or empty progress for a lesson never opened.
  Future<Result<LessonProgress>> load(String lessonId);

  Future<Result<void>> save(LessonProgress progress);

  /// Forgets all progress for [lessonIds].
  Future<Result<void>> reset(Iterable<String> lessonIds);
}
