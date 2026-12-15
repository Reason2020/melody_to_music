import 'dart:convert';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../domain/lesson_progress.dart';
import '../domain/progress_repository.dart';
import 'key_value_store.dart';

/// Stores each lesson's progress as a JSON document on the device.
final class LocalProgressRepository implements ProgressRepository {
  LocalProgressRepository(this._store);

  final KeyValueStore _store;

  static String keyFor(String lessonId) => 'progress.v1.$lessonId';

  @override
  Future<Result<LessonProgress>> load(String lessonId) async {
    try {
      final raw = await _store.read(keyFor(lessonId));
      if (raw == null) return Ok(LessonProgress(lessonId: lessonId));
      return Ok(
        LessonProgress.fromJson(jsonDecode(raw) as Map<String, Object?>),
      );
    } on Object catch (e) {
      return Err(StorageFailure('Could not read progress for $lessonId: $e'));
    }
  }

  @override
  Future<Result<void>> save(LessonProgress progress) async {
    try {
      await _store.write(
        keyFor(progress.lessonId),
        jsonEncode(progress.toJson()),
      );
      return const Ok(null);
    } on Object catch (e) {
      return Err(StorageFailure('Could not save progress: $e'));
    }
  }

  @override
  Future<Result<void>> reset(Iterable<String> lessonIds) async {
    try {
      for (final id in lessonIds) {
        await _store.delete(keyFor(id));
      }
      return const Ok(null);
    } on Object catch (e) {
      return Err(StorageFailure('Could not reset progress: $e'));
    }
  }
}
