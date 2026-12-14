import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';

void main() {
  final t = DateTime.utc(2026, 12, 14, 10);

  test('JSON round trip keeps everything', () {
    final p = const LessonProgress(lessonId: 'x')
        .withSectionCompleted(0, t)
        .withSectionCompleted(2, t)
        .withScore('find', const ExerciseScore(firstTryCorrect: 5, total: 7), t)
        .completed(t);
    expect(LessonProgress.fromJson(p.toJson()), p);
  });

  test('keeps the best score only', () {
    const best = ExerciseScore(firstTryCorrect: 6, total: 7);
    final p = const LessonProgress(lessonId: 'x')
        .withScore('e', best, t)
        .withScore('e', const ExerciseScore(firstTryCorrect: 3, total: 7), t);
    expect(p.exerciseScores['e'], best);
  });

  test('completion time is kept when completing again', () {
    final first = const LessonProgress(lessonId: 'x').completed(t);
    final again = first.completed(t.add(const Duration(days: 1)));
    expect(again.completedAt, t);
  });

  group('LocalProgressRepository', () {
    test('unknown lesson loads as empty progress', () async {
      final repo = LocalProgressRepository(InMemoryKeyValueStore());
      final result = await repo.load('new');
      expect(
        (result as Ok<LessonProgress>).value,
        const LessonProgress(lessonId: 'new'),
      );
    });

    test('saves and loads', () async {
      final store = InMemoryKeyValueStore();
      final repo = LocalProgressRepository(store);
      final p = const LessonProgress(lessonId: 'a').withSectionCompleted(1, t);
      expect(await repo.save(p), isA<Ok<void>>());
      expect(((await repo.load('a')) as Ok<LessonProgress>).value, p);
      expect(store.values.keys, ['progress.v1.a']);
    });

    test('corrupt data is reported, not thrown', () async {
      final store = InMemoryKeyValueStore()..values['progress.v1.a'] = '{oops';
      final result = await LocalProgressRepository(store).load('a');
      expect(result, isA<Err<LessonProgress>>());
    });
  });
}
