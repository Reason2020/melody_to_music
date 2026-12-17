import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';

import 'lesson_progress.dart';

/// Game rewards (XP, levels, stars, badges), worked out from stored lesson
/// progress. Nothing here is stored, so the rules can change without a
/// migration and the rewards always agree with the progress (ADR 0010).
abstract final class GameRules {
  static const int xpPerStep = 10;
  static const int xpPerLesson = 50;
  static const int xpPerFirstTryAnswer = 5;

  /// Finished steps that still exist in [lesson]. Stored indexes beyond the
  /// lesson's sections (after a lesson is shortened) are ignored.
  static int stepsDone(Lesson lesson, LessonProgress progress) => progress
      .completedSections
      .where((i) => i >= 0 && i < lesson.sections.length)
      .length;

  /// Share of steps done, 0–1.
  static double stepsFraction(Lesson lesson, LessonProgress progress) =>
      lesson.sections.isEmpty
      ? 0
      : stepsDone(lesson, progress) / lesson.sections.length;

  /// "Completed" or "2 of 4 steps done".
  static String stepsStatus(Lesson lesson, LessonProgress progress) =>
      progress.isComplete
      ? 'Completed'
      : '${stepsDone(lesson, progress)} of ${lesson.sections.length} steps '
            'done';

  /// "Find the key: 6 of 7 right first time", for each exercise still in the
  /// lesson that has a score.
  static List<String> scoreLines(Lesson lesson, LessonProgress progress) => [
    for (final e in lesson.exercises)
      if (progress.exerciseScores[e.id] case final s?)
        '${e.title}: ${s.firstTryCorrect} of ${s.total} right first time',
  ];

  /// XP earned in one lesson: finished steps, completion, and answers right
  /// first time (best score of each exercise still in the lesson).
  static int lessonXp(Lesson lesson, LessonProgress progress) {
    var xp = stepsDone(lesson, progress) * xpPerStep;
    if (progress.isComplete) xp += xpPerLesson;
    for (final e in lesson.exercises) {
      final score = progress.exerciseScores[e.id];
      if (score != null) xp += score.firstTryCorrect * xpPerFirstTryAnswer;
    }
    return xp;
  }

  /// Stars for one lesson:
  /// - 0 until the lesson is complete;
  /// - 3 when every exercise in the lesson has a score and every answer was
  ///   right first time (or the lesson has no exercises);
  /// - 2 when at least 80 % of the *scored* answers were right first time;
  /// - 1 otherwise, including when no exercise has a score yet.
  ///
  /// An exercise without a score (e.g. added after the lesson was finished)
  /// keeps the lesson below 3 stars but does not count as wrong answers.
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
    // right / total >= 80 %, in integers.
    return right * 5 >= total * 4 ? 2 : 1;
  }
}

/// A level and how far the learner is towards the next one.
final class Level extends Equatable {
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

  @override
  List<Object?> get props => [number, title, startXp, nextXp];
}

/// The badges a learner can earn. (Not `Badge`: Material has a widget of
/// that name.)
enum Award {
  firstStep('First notes', 'Finish your first lesson step.'),
  firstLesson('Warmed up', 'Finish a whole lesson.'),
  perfectExercise(
    'Sharp ear',
    'Get every question in an exercise right first time.',
  ),
  threeStars('Star performer', 'Earn 3 stars in a lesson.'),
  halfway('Halfway there', 'Finish half of the lessons.'),
  maestro('Maestro', 'Finish every lesson.');

  const Award(this.title, this.description);

  final String title;

  /// How to earn it.
  final String description;
}

/// An [Award] and whether it has been earned.
final class Achievement extends Equatable {
  const Achievement(this.award, {required this.earned});

  final Award award;
  final bool earned;

  @override
  List<Object?> get props => [award, earned];
}

/// Everything the game UI shows, for all lessons.
final class GameStats extends Equatable {
  const GameStats({
    required this.xp,
    required this.level,
    required this.stars,
    required this.maxStars,
    required this.lessonsDone,
    required this.lessonCount,
    required this.achievements,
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
    bool earned(Award b) => switch (b) {
      Award.firstStep => anyStep,
      Award.firstLesson => done >= 1,
      Award.perfectExercise => perfectExercise,
      Award.threeStars => threeStars,
      Award.halfway => count > 0 && done * 2 >= count,
      Award.maestro => count > 0 && done == count,
    };
    return GameStats(
      xp: xp,
      level: Level.forXp(xp),
      stars: stars,
      maxStars: count * 3,
      lessonsDone: done,
      lessonCount: count,
      achievements: [
        for (final b in Award.values) Achievement(b, earned: earned(b)),
      ],
    );
  }

  final int xp;
  final Level level;
  final int stars;
  final int maxStars;
  final int lessonsDone;
  final int lessonCount;

  /// Every badge, in [Award] order.
  final List<Achievement> achievements;

  int get badgesEarned => achievements.where((a) => a.earned).length;

  @override
  List<Object?> get props => [
    xp,
    level,
    stars,
    maxStars,
    lessonsDone,
    lessonCount,
    achievements,
  ];
}
