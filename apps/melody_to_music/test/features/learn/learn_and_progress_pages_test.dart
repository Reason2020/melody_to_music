// What to do next, moving between lessons, and the Progress tab, in the whole
// app with fakes.
import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/features/learn/application/lesson_catalog_cubit.dart';
import 'package:melody_to_music/features/learn/domain/game_stats.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';
import 'package:melody_to_music/shared/widgets/app_logo.dart';

import '../../helpers/test_dependencies.dart';

LessonProgress finished(Lesson l) => LessonProgress(
  lessonId: l.id,
  completedSections: const {0, 1, 2, 3},
  completedAt: DateTime(2026),
);

/// The logo at the top of a tab, labelled with the tab's name.
Finder tabLogo(String tab) => find.byWidgetPredicate(
  (w) => w is AppLogo && w.semanticLabel == 'Melody to Music, $tab',
);

void main() {
  const lessons = Curriculum.lessons;

  Future<void> start(
    WidgetTester tester, [
    List<LessonProgress> stored = const [],
  ]) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await registerTestDependencies();
    for (final p in stored) {
      await getIt<ProgressRepository>().save(p);
    }
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();
  }

  test('nextUp: a started lesson first, then the first unfinished one', () {
    LessonEntry entry(int i, [LessonProgress? p]) =>
        LessonEntry(lessons[i], p ?? LessonProgress(lessonId: lessons[i].id));
    final started = LessonProgress(
      lessonId: lessons[2].id,
      completedSections: const {0},
    );
    expect(
      LessonCatalogCubit.nextUp([entry(0), entry(1), entry(2, started)]),
      entry(2, started),
    );
    expect(
      LessonCatalogCubit.nextUp([entry(0, finished(lessons[0])), entry(1)]),
      entry(1),
    );
    expect(LessonCatalogCubit.nextUp([entry(0, finished(lessons[0]))]), isNull);
  });

  test('Curriculum.after follows the teaching order', () {
    for (var i = 0; i + 1 < lessons.length; i++) {
      expect(Curriculum.after(lessons[i]), lessons[i + 1]);
    }
    expect(Curriculum.after(lessons.last), isNull);
  });

  testWidgets('a new learner is offered lesson 1; every lesson is listed', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Lesson 1: ${lessons.first.title}'), findsOneWidget);
    for (final l in lessons) {
      expect(find.text(l.title), findsOneWidget);
    }
    expect(find.textContaining('on the way'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    await tester.pumpAndSettle();
    expect(find.text('In this lesson you will'), findsOneWidget);
  });

  testWidgets('finishing a lesson leads to the next; the list is up to date', (
    tester,
  ) async {
    // Lesson 1 has only its last step left, and that step is already done.
    await start(tester, [
      LessonProgress(
        lessonId: lessons.first.id,
        completedSections: const {0, 1, 2, 3},
      ),
    ]);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Finish lesson'));
    await tester.pumpAndSettle();
    expect(find.text('Lesson complete'), findsOneWidget);

    await tester.tap(find.text('Next lesson: ${lessons[1].title}'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, lessons[1].title), findsOneWidget);
    expect(find.text('In this lesson you will'), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.text('Lesson 2: ${lessons[1].title}'), findsOneWidget);
    expect(find.textContaining('Completed'), findsOneWidget);
  });

  testWidgets('when every lesson is done, the Playground is suggested', (
    tester,
  ) async {
    await start(tester, [for (final l in lessons) finished(l)]);
    await tester.tap(find.text('Open the Playground'));
    await tester.pumpAndSettle();
    expect(tabLogo('Playground'), findsOneWidget);
  });

  testWidgets('Progress shows exercise titles, not ids', (tester) async {
    final lesson = lessons.first;
    final exercise = lesson.exercises.first;
    await start(tester, [
      LessonProgress(
        lessonId: lesson.id,
        completedSections: const {0, 1},
        exerciseScores: {
          exercise.id: const ExerciseScore(firstTryCorrect: 6, total: 7),
          'removed-exercise': const ExerciseScore(firstTryCorrect: 1, total: 2),
        },
      ),
    ]);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(
      find.text('${exercise.title}: 6 of 7 right first time'),
      findsOneWidget,
    );
    expect(find.text('2 of 4 steps done'), findsOneWidget);
    expect(find.textContaining(exercise.id), findsNothing);
    expect(find.textContaining('removed-exercise'), findsNothing);
  });

  testWidgets('a perfect lesson shows 3 stars, its XP, the level and badges', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final lesson = lessons.first;
    final perfect = LessonProgress(
      lessonId: lesson.id,
      completedSections: const {0, 1, 2, 3},
      exerciseScores: {
        for (final e in lesson.exercises)
          e.id: const ExerciseScore(firstTryCorrect: 5, total: 5),
      },
    );
    await start(tester, [perfect]);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Finish lesson'));
    await tester.pumpAndSettle();

    final done = perfect.completed(DateTime(2026));
    final xp = GameRules.lessonXp(lesson, done);
    expect(GameRules.lessonStars(lesson, done), 3);
    expect(
      find.text('3 of 3 stars · $xp XP earned in this lesson'),
      findsOneWidget,
    );

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    final level = Level.forXp(xp);
    expect(find.text('Level ${level.number} · ${level.title}'), findsOneWidget);
    // The path row merges its semantics; the stars are part of its label.
    expect(find.bySemanticsLabel(RegExp('3 of 3 stars')), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text(Award.perfectExercise.title), findsOneWidget);
    expect(find.text('Earned'), findsNWidgets(4));
    semantics.dispose();
  });
}
