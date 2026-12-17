// XP, stars, levels and badges are worked out from stored progress
// (ADR 0010). Lessons are built by hand so every rule branch is exercised
// regardless of the real curriculum.
import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/features/learn/domain/game_stats.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';

/// Real exercise blocks, reused so hand-built lessons have valid generators.
final _exercises = [for (final l in Curriculum.lessons) ...l.exercises];

Lesson lesson({int sections = 4, int exercises = 2, String id = 'test'}) =>
    Lesson(
      id: id,
      title: 'Test lesson',
      summary: '',
      objectives: const [],
      references: const [],
      sections: [
        for (var i = 0; i < sections; i++)
          LessonSection(
            kind: SectionKind.values[i % SectionKind.values.length],
            title: 'Section $i',
            blocks: [
              const TextBlock('Text'),
              // All exercises go in the last section.
              if (i == sections - 1) ..._exercises.take(exercises),
            ],
          ),
      ],
    );

LessonProgress progress(
  Lesson l, {
  Set<int>? sections,
  bool complete = false,
  List<(int, int)?> scores = const [],
}) {
  final ex = l.exercises.toList();
  return LessonProgress(
    lessonId: l.id,
    completedSections:
        sections ?? {for (var i = 0; i < l.sections.length; i++) i},
    exerciseScores: {
      for (final (i, s) in scores.indexed)
        if (s != null)
          ex[i].id: ExerciseScore(firstTryCorrect: s.$1, total: s.$2),
    },
    completedAt: complete ? DateTime(2026) : null,
  );
}

void main() {
  setUpAll(() => expect(_exercises.length, greaterThanOrEqualTo(2)));

  group('steps', () {
    test('indexes beyond the lesson are ignored', () {
      final l = lesson(sections: 3);
      final p = progress(l, sections: {0, 1, 2, 3, 7, -1});
      expect(GameRules.stepsDone(l, p), 3);
      expect(GameRules.stepsFraction(l, p), 1);
      expect(GameRules.stepsStatus(l, p), '3 of 3 steps done');
      expect(GameRules.lessonXp(l, p), 3 * GameRules.xpPerStep);
    });

    test('a lesson without sections has fraction 0, not NaN', () {
      final l = lesson(sections: 0, exercises: 0);
      expect(GameRules.stepsFraction(l, progress(l, sections: {0})), 0);
    });

    test('status says Completed once complete', () {
      final l = lesson();
      expect(
        GameRules.stepsStatus(l, progress(l, complete: true)),
        'Completed',
      );
    });
  });

  group('lessonXp', () {
    test('nothing done is 0 XP', () {
      final l = lesson();
      expect(GameRules.lessonXp(l, progress(l, sections: {})), 0);
    });

    test('steps, completion and first-try answers all count', () {
      final l = lesson();
      final p = progress(l, complete: true, scores: [(6, 7), (3, 5)]);
      expect(
        GameRules.lessonXp(l, p),
        4 * GameRules.xpPerStep +
            GameRules.xpPerLesson +
            (6 + 3) * GameRules.xpPerFirstTryAnswer,
      );
    });

    test('scores of exercises no longer in the lesson are ignored', () {
      final l = lesson();
      final p = LessonProgress(
        lessonId: l.id,
        exerciseScores: const {
          'removed-exercise': ExerciseScore(firstTryCorrect: 9, total: 9),
        },
      );
      expect(GameRules.lessonXp(l, p), 0);
      expect(GameRules.scoreLines(l, p), isEmpty);
    });

    test('score lines use exercise titles', () {
      final l = lesson(exercises: 1);
      expect(GameRules.scoreLines(l, progress(l, scores: [(6, 7)])), [
        '${_exercises.first.title}: 6 of 7 right first time',
      ]);
    });
  });

  group('lessonStars', () {
    test('0 until complete, even with perfect scores', () {
      final l = lesson();
      expect(
        GameRules.lessonStars(l, progress(l, scores: [(7, 7), (7, 7)])),
        0,
      );
    });

    test('80 % boundary in integers: 4/5 → 2, 3/4 → 1', () {
      final l = lesson(exercises: 1);
      int stars(int right, int total) => GameRules.lessonStars(
        l,
        progress(l, complete: true, scores: [(right, total)]),
      );
      expect(stars(4, 5), 2);
      expect(stars(3, 4), 1);
      expect(stars(8, 10), 2);
      expect(stars(5, 5), 3);
    });

    test('3 stars need every exercise scored and perfect', () {
      final l = lesson();
      int stars(List<(int, int)?> scores) =>
          GameRules.lessonStars(l, progress(l, complete: true, scores: scores));
      expect(stars([(7, 7), (5, 5)]), 3);
      // One perfect, one unscored: 100 % of what was scored, but not 3.
      expect(stars([(7, 7), null]), 2);
      expect(stars([(7, 7), (3, 5)]), 2); // 10/12 = 83 %
    });

    test('complete but nothing scored, or total 0 → 1 star', () {
      final l = lesson(exercises: 1);
      expect(GameRules.lessonStars(l, progress(l, complete: true)), 1);
      expect(
        GameRules.lessonStars(l, progress(l, complete: true, scores: [(0, 0)])),
        1,
      );
    });

    test('a complete lesson without exercises earns 3', () {
      final l = lesson(exercises: 0);
      expect(GameRules.lessonStars(l, progress(l, complete: true)), 3);
    });
  });

  group('Level', () {
    test('starts at 1 and climbs at each threshold', () {
      expect(Level.forXp(-5).number, 1);
      expect(Level.forXp(0).number, 1);
      expect(Level.forXp(49).number, 1);
      expect(Level.forXp(50), Level.forXp(119));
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
    Set<Award> earned(GameStats s) => {
      for (final a in s.achievements)
        if (a.earned) a.award,
    };

    test('no lessons: nothing earned, no division by zero', () {
      final stats = GameStats.from(const []);
      expect(stats.xp, 0);
      expect(stats.maxStars, 0);
      expect(earned(stats), isEmpty);
      expect(stats.achievements.map((a) => a.award), Award.values);
    });

    test('a new learner has nothing earned', () {
      final ls = [for (var i = 0; i < 3; i++) lesson(id: 'l$i')];
      final stats = GameStats.from([
        for (final l in ls) (l, progress(l, sections: {})),
      ]);
      expect(stats.level.number, 1);
      expect(stats.maxStars, 9);
      expect(stats.badgesEarned, 0);
    });

    test('badges follow progress', () {
      final a = lesson(id: 'a');
      final b = lesson(id: 'b');
      final stats = GameStats.from([
        (a, progress(a, complete: true, scores: [(7, 7), (5, 5)])),
        (b, progress(b, sections: {})),
      ]);
      expect(earned(stats), {
        Award.firstStep,
        Award.firstLesson,
        Award.perfectExercise,
        Award.threeStars,
        Award.halfway, // 1 of 2
      });
    });

    test('halfway with an odd count needs more than half rounded down', () {
      final ls = [for (var i = 0; i < 3; i++) lesson(id: 'l$i')];
      GameStats withDone(int n) => GameStats.from([
        for (final (i, l) in ls.indexed)
          (l, progress(l, sections: {}, complete: i < n)),
      ]);
      expect(earned(withDone(1)), isNot(contains(Award.halfway)));
      expect(earned(withDone(2)), contains(Award.halfway));
    });

    test('finishing every lesson earns Maestro', () {
      final ls = [for (var i = 0; i < 2; i++) lesson(id: 'l$i')];
      final stats = GameStats.from([
        for (final l in ls) (l, progress(l, complete: true)),
      ]);
      expect(stats.lessonsDone, 2);
      expect(earned(stats), contains(Award.maestro));
    });

    test('value equality', () {
      final l = lesson();
      final p = progress(l, complete: true);
      expect(GameStats.from([(l, p)]), GameStats.from([(l, p)]));
    });
  });
}
