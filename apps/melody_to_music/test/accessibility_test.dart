// Accessibility of the main screens: labels, tap targets, contrast in both
// themes, and layouts with text at twice the normal size.
import 'package:curriculum/curriculum.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/app/router/app_router.dart';
import 'package:melody_to_music/app/router/app_routes.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';
import 'package:melody_to_music/shared/music_ui/spoken_music.dart';
import 'package:music_theory/music_theory.dart';

import 'helpers/test_dependencies.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    String route, {
    Size size = const Size(390, 844),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Set<int> doneSections = const {},
    // Every lesson finished with perfect scores: shows stars, XP, badges.
    bool allComplete = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..platformBrightnessTestValue = brightness;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    await registerTestDependencies();
    for (final l in Curriculum.lessons) {
      await getIt<ProgressRepository>().save(
        allComplete
            ? LessonProgress(
                lessonId: l.id,
                completedSections: {
                  for (var i = 0; i < l.sections.length; i++) i,
                },
                exerciseScores: {
                  for (final e in l.exercises)
                    e.id: const ExerciseScore(firstTryCorrect: 5, total: 5),
                },
                completedAt: DateTime(2026),
              )
            : LessonProgress(lessonId: l.id, completedSections: doneSections),
      );
    }
    final router = createAppRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(MelodyToMusicApp(router: router));
    await tester.pumpAndSettle();
    router.go(route);
    await tester.pumpAndSettle();
  }

  const tabs = [AppRoutes.learn, AppRoutes.playground, AppRoutes.progress];
  // Portrait screens: the tabs plus pages opened from them.
  const pages = [...tabs, AppRoutes.about];
  const tools = [
    AppRoutes.keyboard,
    AppRoutes.intervals,
    AppRoutes.scales,
    AppRoutes.chords,
    AppRoutes.progressions,
    AppRoutes.rhythm,
  ];

  for (final route in pages) {
    for (final brightness in Brightness.values) {
      testWidgets('$route (${brightness.name}): labels, targets, contrast', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await open(tester, route, brightness: brightness);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  // Earned state: done path nodes and stars, "all clear" card, earned badges.
  for (final route in [AppRoutes.learn, AppRoutes.progress]) {
    for (final brightness in Brightness.values) {
      testWidgets('$route all earned (${brightness.name}): targets, contrast', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await open(tester, route, brightness: brightness, allComplete: true);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
    testWidgets('$route all earned fits at 2× text on a small phone', (
      tester,
    ) async {
      await open(
        tester,
        route,
        size: const Size(320, 640),
        textScale: 2,
        allComplete: true,
      );
      expect(tester.takeException(), isNull);
    });
  }

  // The lesson-complete screen with its rewards panel.
  for (final brightness in Brightness.values) {
    testWidgets('lesson summary (${brightness.name}): 2× text, contrast', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final lesson = Curriculum.lessons.first;
      await open(
        tester,
        AppRoutes.lesson(lesson.id),
        size: const Size(320, 2400),
        textScale: 2,
        brightness: brightness,
        doneSections: {for (var i = 0; i < lesson.sections.length; i++) i},
      );
      // Every step is done: continue to the last one (the player resumes
      // part-way), then finish.
      final finish = find.widgetWithText(FilledButton, 'Finish lesson');
      for (
        var i = 0;
        i < lesson.sections.length && finish.evaluate().isEmpty;
        i++
      ) {
        await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
        await tester.pumpAndSettle();
      }
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(find.text('Lesson complete'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }

  for (final route in pages) {
    testWidgets('$route fits at 2× text on a small phone', (tester) async {
      await open(tester, route, size: const Size(320, 640), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  for (final route in tools) {
    testWidgets('$route fits at 2× text on a landscape phone', (tester) async {
      await open(tester, route, size: const Size(740, 360), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  for (final lesson in Curriculum.lessons) {
    testWidgets('"${lesson.title}" fits at 2× text on a small phone', (
      tester,
    ) async {
      for (var s = 0; s < lesson.sections.length; s++) {
        await open(
          tester,
          AppRoutes.lesson(lesson.id),
          // Tall, so that every block is laid out.
          size: const Size(320, 12000),
          textScale: 2,
          doneSections: {for (var i = 0; i < s; i++) i},
        );
        expect(find.text(lesson.sections[s].title), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'section $s');
        // Start again with fresh widgets.
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('piano keys: read low to high, with marks', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: PianoKeyboard(
          firstMidi: 60,
          lastMidi: 64,
          onKeyDown: (_) {},
          onKeyUp: (_) {},
          semanticLabelFor: spokenKeyName,
          highlights: const {62: KeyHighlight(color: Colors.amber, badge: '2')},
        ),
      ),
    );
    final keys = <SemanticsNode>[];
    void visit(SemanticsNode node) {
      if (node.label.isNotEmpty) keys.add(node);
      for (final c in node.debugListChildrenInOrder(
        DebugSemanticsDumpOrder.traversalOrder,
      )) {
        visit(c);
      }
    }

    visit(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    expect(
      [for (final k in keys) k.label],
      ['C 4', 'C sharp or D flat, 4', 'D 4', 'D sharp or E flat, 4', 'E 4'],
    );
    expect(keys[2].value, 'marked, 2');
    expect(keys[0].value, isEmpty);
    handle.dispose();
  });

  test('an unlabelled key is described by its place, never named', () {
    final positions = [for (var m = 60; m < 72; m++) keyPosition(m)];
    expect(positions.toSet(), hasLength(12));
    for (var m = 60; m < 72; m++) {
      expect(keyPosition(m), keyPosition(m + 12));
      expect(keyPosition(m).startsWith('Black'), PitchClass(m).isBlackKey);
    }
    expect(keyPosition(60), contains('left of two'));
    expect(keyPosition(65), contains('left of three'));
  });

  test('symbols are spoken as words', () {
    expect(spokenMusic('F♯4'), 'F sharp 4');
    expect(spokenMusic('B𝄫'), 'B double flat');
    final c = MusicalKey.parse('C major');
    String step(String n) {
      final numeral = RomanNumeral.parse(n);
      return spokenChordStep(numeral, numeral.chordIn(c));
    }

    expect(step('ii7'), 'ii7, D minor seventh, predominant');
    expect(step('V7/V'), 'V7 of V, D dominant seventh');
    expect(step('I6'), contains('first inversion'));
  });

  test('text on any coloured key has at least 4.5:1 contrast', () {
    for (var h = 0; h < 360; h += 15) {
      for (var l = 0.0; l <= 1; l += 0.05) {
        final fill = HSLColor.fromAHSL(1, h.toDouble(), 0.8, l).toColor();
        final a = fill.computeLuminance();
        final b = PianoColors.textOn(fill).computeLuminance();
        final ratio = a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: '$fill');
      }
    }
  });
}
