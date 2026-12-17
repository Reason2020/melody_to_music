import 'package:curriculum/curriculum.dart';

import '../../learn/domain/lesson_progress.dart';

/// Game rewards (XP, levels, stars, badges), worked out from stored lesson
/// progress. Nothing here is stored, so the rules can change without a
/// migration and the rewards always agree with the progress.
abstract final class GameRules {
  static const int xpPerStep = 10;
  static const int xpPerLesson = 50;
  static const int xpPerFirstTryAnswer = 5;

  /// XP earned in one lesson: finished steps, completion, and answers right
  /// first time (best score of each exercise still in the lesson).
  static int lessonXp(Lesson lesson, LessonProgress progress) {
    final steps = progress.completedSections
        .where((i) => i >= 0 && i < lesson.sections.length)
        .length;
    var xp = steps * xpPerStep;
    if (progress.isComplete) xp += xpPerLesson;
    for (final e in lesson.exercises) {
      final score = progress.exerciseScores[e.id];
      if (score != null) xp += score.firstTryCorrect * xpPerFirstTryAnswer;
    }
    return xp;
  }

  /// 0 until the lesson is complete. Then 1 star, 2 for at least 80 % right
  /// first time over its exercises, 3 for every exercise scored and perfect.
  /// A lesson without exercises earns 3 stars when complete.
  static int lessonStars(Lesson lesson, LessonProgress progress) {
    if (!progress.isComplete) return 0;
    final exercises = lesson.exercises.toList();
    if (exercises.isEmpty) return 3;
    var right = 0;
    var total = 0;
    var allScored = true;
    for (final e in exercises) {
      final score = progress.exerciseScores[e.id];
      if (score == null) {
        allScored = false;
        continue;
      }
      right += score.firstTryCorrect;
      total += score.total;
    }
    if (total == 0) return 1;
    if (allScored && right == total) return 3;
    return right / total >= 0.8 ? 2 : 1;
  }
}

/// A level and how far the learner is towards the next one.
final class Level {
  const Level({
    required this.number,
    required this.title,
    required this.startXp,
    required this.nextXp,
  });

  final int number;
  final String title;
  final int startXp;

  /// XP needed for the next level; null at the top level.
  final int? nextXp;

  static const List<(int, String)> _ladder = [
    (0, 'Listener'),
    (50, 'Hummer'),
    (120, 'Busker'),
    (220, 'Apprentice'),
    (350, 'Player'),
    (500, 'Performer'),
    (700, 'Soloist'),
    (950, 'Arranger'),
    (1250, 'Composer'),
  ];

  static Level forXp(int xp) {
    var i = 0;
    while (i + 1 < _ladder.length && xp >= _ladder[i + 1].$1) {
      i++;
    }
    return Level(
      number: i + 1,
      title: _ladder[i].$2,
      startXp: _ladder[i].$1,
      nextXp: i + 1 < _ladder.length ? _ladder[i + 1].$1 : null,
    );
  }

  /// Fraction of the way from this level to the next (1 at the top).
  double progress(int xp) {
    final next = nextXp;
    if (next == null) return 1;
    return ((xp - startXp) / (next - startXp)).clamp(0, 1);
  }
}

/// An achievement shown in the trophy room.
final class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.earned,
  });

  final String id;
  final String title;

  /// How to earn it.
  final String description;
  final bool earned;
}

/// Everything the game UI shows, for all lessons.
final class GameStats {
  const GameStats({
    required this.xp,
    required this.level,
    required this.stars,
    required this.maxStars,
    required this.lessonsDone,
    required this.lessonCount,
    required this.badges,
  });

  factory GameStats.from(List<(Lesson, LessonProgress)> lessons) {
    var xp = 0;
    var stars = 0;
    var done = 0;
    var anyStep = false;
    var perfectExercise = false;
    var threeStars = false;
    for (final (lesson, progress) in lessons) {
      xp += GameRules.lessonXp(lesson, progress);
      final s = GameRules.lessonStars(lesson, progress);
      stars += s;
      if (s == 3) threeStars = true;
      if (progress.isComplete) done++;
      if (progress.isStarted) anyStep = true;
      for (final e in lesson.exercises) {
        final score = progress.exerciseScores[e.id];
        if (score != null &&
            score.total > 0 &&
            score.firstTryCorrect == score.total) {
          perfectExercise = true;
        }
      }
    }
    final count = lessons.length;
    return GameStats(
      xp: xp,
      level: Level.forXp(xp),
      stars: stars,
      maxStars: count * 3,
      lessonsDone: done,
      lessonCount: count,
      badges: [
        Achievement(
          id: 'first-step',
          title: 'First notes',
          description: 'Finish your first lesson step.',
          earned: anyStep,
        ),
        Achievement(
          id: 'first-lesson',
          title: 'Warmed up',
          description: 'Finish a whole lesson.',
          earned: done >= 1,
        ),
        Achievement(
          id: 'perfect-exercise',
          title: 'Sharp ear',
          description: 'Get every question in an exercise right first time.',
          earned: perfectExercise,
        ),
        Achievement(
          id: 'three-stars',
          title: 'Star performer',
          description: 'Earn 3 stars in a lesson.',
          earned: threeStars,
        ),
        Achievement(
          id: 'halfway',
          title: 'Halfway there',
          description: 'Finish half of the lessons.',
          earned: count > 0 && done * 2 >= count,
        ),
        Achievement(
          id: 'maestro',
          title: 'Maestro',
          description: 'Finish every lesson.',
          earned: count > 0 && done == count,
        ),
      ],
    );
  }

  final int xp;
  final Level level;
  final int stars;
  final int maxStars;
  final int lessonsDone;
  final int lessonCount;
  final List<Achievement> badges;

  int get badgesEarned => badges.where((b) => b.earned).length;
}
