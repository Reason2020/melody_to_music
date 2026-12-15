import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/features/learn/application/lesson_catalog_cubit.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';

import '../../helpers/test_dependencies.dart';

LessonEntry entry(int i, {bool started = false, bool done = false}) =>
    LessonEntry(
      Curriculum.lessons[i],
      LessonProgress(
        lessonId: Curriculum.lessons[i].id,
        completedSections: started || done ? {0} : const {},
        completedAt: done ? DateTime.utc(2026) : null,
      ),
    );

void main() {
  group('catalog helpers', () {
    test('next: the started lesson, else the first not started', () {
      expect(
        [entry(0, done: true), entry(1), entry(2)].next!.lesson.id,
        Curriculum.lessons[1].id,
      );
      expect(
        [
          entry(0, done: true),
          entry(1),
          entry(2, started: true),
        ].next!.lesson.id,
        Curriculum.lessons[2].id,
      );
      expect([entry(0, done: true)].next, isNull);
    });

    test('exercise titles and first-try totals', () {
      final lesson = Curriculum.byId('harmony.chords-in-a-key')!;
      expect(exerciseTitle(lesson, 'hear-cadence'), 'Which cadence?');
      expect(exerciseTitle(lesson, 'gone'), 'gone');
      final e = LessonEntry(
        lesson,
        LessonProgress(
          lessonId: lesson.id,
          exerciseScores: const {
            'hear-cadence': ExerciseScore(firstTryCorrect: 6, total: 8),
            'name-numeral': ExerciseScore(firstTryCorrect: 7, total: 7),
          },
        ),
      );
      expect([e].firstTryTotals, (13, 15));
    });
  });

  testWidgets('Learn shows units, numbering and what to do next; Progress '
      'shows totals and exercise titles', (tester) async {
    tester.view.physicalSize = const Size(500, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await registerTestDependencies();
    final repo = getIt<ProgressRepository>();
    final first = Curriculum.lessons.first;
    await repo.save(
      LessonProgress(
        lessonId: first.id,
        completedSections: const {0, 1, 2, 3},
        completedAt: DateTime.utc(2026),
        exerciseScores: const {
          'find-white-key': ExerciseScore(firstTryCorrect: 5, total: 7),
        },
      ),
    );
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();

    for (final unit in Curriculum.units) {
      expect(find.text(unit.title), findsOneWidget);
    }
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text(Curriculum.lessons[1].title), findsOneWidget);
    expect(find.text('10. Modes'), findsOneWidget);
    expect(find.textContaining('lessons are on the way'), findsNothing);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 10 lessons completed'), findsOneWidget);
    final title = exerciseTitle(first, 'find-white-key');
    expect(title, isNot('find-white-key'));
    expect(find.text('$title: 5 of 7 right first time'), findsOneWidget);
    expect(find.textContaining('5 of 7 questions right'), findsOneWidget);
  });
}
