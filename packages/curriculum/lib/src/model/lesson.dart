import 'lesson_block.dart';

/// The four steps of every lesson: understand it, play with it, practise it,
/// then use it musically.
enum SectionKind {
  learn('Learn'),
  experiment('Experiment'),
  practice('Practice'),
  apply('Apply');

  const SectionKind(this.label);
  final String label;
}

final class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.summary,
    required this.objectives,
    required this.sections,
    required this.references,
  });

  /// Stable identifier; progress is stored under it, so never rename it.
  final String id;
  final String title;
  final String summary;

  /// What the learner can do after the lesson.
  final List<String> objectives;
  final List<LessonSection> sections;

  /// Sources the content follows.
  final List<Reference> references;

  /// The lesson's exercises, in order.
  Iterable<ExerciseBlock> get exercises =>
      sections.expand((s) => s.blocks).whereType<ExerciseBlock>();
}

final class LessonSection {
  const LessonSection({
    required this.kind,
    required this.title,
    required this.blocks,
  });

  final SectionKind kind;
  final String title;
  final List<LessonBlock> blocks;
}

final class Reference {
  const Reference({required this.title, required this.url});

  final String title;
  final String url;
}
