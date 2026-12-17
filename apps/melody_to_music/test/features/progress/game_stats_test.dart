// XP, stars, levels and badges are worked out from stored progress.
import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/progress/domain/game_stats.dart';

void main() {
  const lessons = Curriculum.lessons;
  final lesson = lessons.firstWhere((l) => l.exercises.isNotEmpty);
  final exercises = lesson.exercises.toList();
  final allSections = {for (var i = 0; i < lesson.sections.length; i++) i};

  LessonProgress done({required int right, required int total}) =>
      LessonProgress(
        lessonId: lesson.id,
        completedSections: allSections,
        exerciseScores: {
          for (final e in exercises)
            e.id: ExerciseScore(firstTryCorrect: right, total: total),
        },
        completedAt: DateTime(2026),
      );

  group('lessonXp', () {
    test('nothing done is 0 XP', () {
      expect(
        GameRules.lessonXp(lesson, LessonProgress(lessonId: lesson.id)),
        0,
      );
    });

    test('steps, completion and first-try answers all count', () {
      final p = done(right: 6, total: 7);
      expect(
        GameRules.lessonXp(lesson, p),
        lesson.sections.length * GameRules.xpPerStep +
            GameRules.xpPerLesson +
            exercises.length * 6 * GameRules.xpPerFirstTryAnswer,
      );
    });

    test('scores of exercises no longer in the lesson are ignored', () {
      final p = LessonProgress(
        lessonId: lesson.id,
        exerciseScores: const {
          'removed-exercise': ExerciseScore(firstTryCorrect: 9, total: 9),
        },
      );
      expect(GameRules.lessonXp(lesson, p), 0);
    });
  });

  group('lessonStars', () {
    test('0 until complete', () {
      expect(
        GameRules.lessonStars(
          lesson,
          LessonProgress(lessonId: lesson.id, completedSections: allSections),
        ),
        0,
      );
    });

    test('1, 2 or 3 by share right first time', () {
      expect(GameRules.lessonStars(lesson, done(right: 3, total: 7)), 1);
      expect(GameRules.lessonStars(lesson, done(right: 6, total: 7)), 2);
      expect(GameRules.lessonStars(lesson, done(right: 7, total: 7)), 3);
    });

    test('a lesson without exercises earns 3 when complete', () {
      final plain = lessons.where((l) => l.exercises.isEmpty).firstOrNull;
      if (plain == null) return; // Every lesson currently has an exercise.
      expect(
        GameRules.lessonStars(
          plain,
          LessonProgress(lessonId: plain.id, completedAt: DateTime(2026)),
        ),
        3,
      );
    });
  });

  group('Level', () {
    test('starts at 1 and climbs at each threshold', () {
      expect(Level.forXp(0).number, 1);
      expect(Level.forXp(49).number, 1);
      expect(Level.forXp(50).number, 2);
      expect(Level.forXp(50).title, 'Hummer');
    });

    test('progress runs from 0 to 1 within a level, 1 at the top', () {
      expect(Level.forXp(0).progress(0), 0);
      expect(Level.forXp(85).progress(85), closeTo(0.5, 1e-9));
      final top = Level.forXp(100000);
      expect(top.nextXp, isNull);
      expect(top.progress(100000), 1);
    });
  });

  group('GameStats', () {
    test('a new learner has nothing earned', () {
      final stats = GameStats.from([
        for (final l in lessons) (l, LessonProgress(lessonId: l.id)),
      ]);
      expect(stats.xp, 0);
      expect(stats.level.number, 1);
      expect(stats.stars, 0);
      expect(stats.maxStars, lessons.length * 3);
      expect(stats.badgesEarned, 0);
    });

    test('badges follow progress', () {
      final stats = GameStats.from([
        (lesson, done(right: 7, total: 7)),
        for (final l in lessons.where((l) => l.id != lesson.id))
          (l, LessonProgress(lessonId: l.id)),
      ]);
      final earned = {
        for (final b in stats.badges)
          if (b.earned) b.id,
      };
      expect(earned, {
        'first-step',
        'first-lesson',
        'perfect-exercise',
        'three-stars',
      });
    });

    test('finishing every lesson earns Maestro', () {
      final stats = GameStats.from([
        for (final l in lessons)
          (l, LessonProgress(lessonId: l.id, completedAt: DateTime(2026))),
      ]);
      expect(stats.lessonsDone, lessons.length);
      expect(stats.badges.firstWhere((b) => b.id == 'maestro').earned, isTrue);
    });
  });
}
