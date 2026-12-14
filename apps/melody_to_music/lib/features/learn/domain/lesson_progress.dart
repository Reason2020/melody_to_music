import 'package:equatable/equatable.dart';

/// Best result in one exercise: how many questions were right first time.
final class ExerciseScore extends Equatable {
  const ExerciseScore({required this.firstTryCorrect, required this.total});

  final int firstTryCorrect;
  final int total;

  @override
  List<Object?> get props => [firstTryCorrect, total];
}

/// What the learner has done in one lesson.
final class LessonProgress extends Equatable {
  const LessonProgress({
    required this.lessonId,
    this.completedSections = const {},
    this.exerciseScores = const {},
    this.completedAt,
    this.updatedAt,
  });

  factory LessonProgress.fromJson(Map<String, Object?> json) {
    final scores = (json['exerciseScores'] as Map<String, Object?>?) ?? {};
    return LessonProgress(
      lessonId: json['lessonId']! as String,
      completedSections: {
        for (final i in (json['completedSections'] as List<Object?>? ?? []))
          i! as int,
      },
      exerciseScores: {
        for (final e in scores.entries)
          e.key: ExerciseScore(
            firstTryCorrect:
                (e.value! as Map<String, Object?>)['firstTryCorrect']! as int,
            total: (e.value! as Map<String, Object?>)['total']! as int,
          ),
      },
      completedAt: _date(json['completedAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  final String lessonId;

  /// Indexes of finished sections.
  final Set<int> completedSections;

  /// Best score per exercise block id.
  final Map<String, ExerciseScore> exerciseScores;
  final DateTime? completedAt;
  final DateTime? updatedAt;

  bool get isComplete => completedAt != null;
  bool get isStarted => completedSections.isNotEmpty || isComplete;

  LessonProgress withSectionCompleted(int index, DateTime now) =>
      _copy(completedSections: {...completedSections, index}, updatedAt: now);

  /// Keeps the better of the stored and the new score.
  LessonProgress withScore(
    String exerciseId,
    ExerciseScore score,
    DateTime now,
  ) {
    final previous = exerciseScores[exerciseId];
    if (previous != null && previous.firstTryCorrect >= score.firstTryCorrect) {
      return this;
    }
    return _copy(
      exerciseScores: {...exerciseScores, exerciseId: score},
      updatedAt: now,
    );
  }

  LessonProgress completed(DateTime now) =>
      _copy(completedAt: completedAt ?? now, updatedAt: now);

  LessonProgress _copy({
    Set<int>? completedSections,
    Map<String, ExerciseScore>? exerciseScores,
    DateTime? completedAt,
    DateTime? updatedAt,
  }) => LessonProgress(
    lessonId: lessonId,
    completedSections: completedSections ?? this.completedSections,
    exerciseScores: exerciseScores ?? this.exerciseScores,
    completedAt: completedAt ?? this.completedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'v': 1,
    'lessonId': lessonId,
    'completedSections': completedSections.toList()..sort(),
    'exerciseScores': {
      for (final e in exerciseScores.entries)
        e.key: {
          'firstTryCorrect': e.value.firstTryCorrect,
          'total': e.value.total,
        },
    },
    'completedAt': completedAt?.toUtc().toIso8601String(),
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
  };

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  @override
  List<Object?> get props => [
    lessonId,
    completedSections,
    exerciseScores,
    completedAt,
    updatedAt,
  ];
}
