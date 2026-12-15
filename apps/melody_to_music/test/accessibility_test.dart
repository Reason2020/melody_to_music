// Accessibility checks: large text, contrast, tap targets and labels on the
// main screens, in light and dark themes.
import 'dart:math' as math;

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/theme/app_theme.dart';
import 'package:melody_to_music/features/learn/application/lesson_player_cubit.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/presentation/blocks/block_views.dart';
import 'package:melody_to_music/features/learn/presentation/lesson_page.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import 'helpers/fake_audio_engine.dart';
import 'helpers/test_dependencies.dart';

/// WCAG relative luminance and contrast ratio.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    test('$name theme: text colour pairs reach 4.5:1 (WCAG AA)', () {
      final s = theme.colorScheme;
      final pairs = {
        'onSurface/surface': (s.onSurface, s.surface),
        'onSurfaceVariant/surface': (s.onSurfaceVariant, s.surface),
        'onSurfaceVariant/surfaceContainerHighest': (
          s.onSurfaceVariant,
          s.surfaceContainerHighest,
        ),
        'onPrimary/primary': (s.onPrimary, s.primary),
        'onPrimaryContainer/primaryContainer': (
          s.onPrimaryContainer,
          s.primaryContainer,
        ),
        'onSecondaryContainer/secondaryContainer': (
          s.onSecondaryContainer,
          s.secondaryContainer,
        ),
        'onTertiaryContainer/tertiaryContainer': (
          s.onTertiaryContainer,
          s.tertiaryContainer,
        ),
      };
      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: label);
      }
    });
  }

  test('piano key labels are readable on the fixed key colours', () {
    expect(
      contrast(PianoColors.whiteLabel, PianoColors.white),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(PianoColors.blackLabel, PianoColors.black),
      greaterThanOrEqualTo(4.5),
    );
  });

  Future<void> phone(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  for (final onboarding in [false, true]) {
    testWidgets('text at 200% fits on a phone '
        '(${onboarding ? 'tabs and settings' : 'welcome tour'})', (
      tester,
    ) async {
      await phone(tester, textScale: 2);
      await registerTestDependencies(onboardingDone: onboarding);
      await tester.pumpWidget(const MelodyToMusicApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (!onboarding) return;
      for (final tab in ['Playground', 'Progress', 'Learn']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Settings');
    });
  }

  testWidgets('every lesson page fits a phone at 200% text', (tester) async {
    await phone(tester, textScale: 2);
    for (final lesson in Curriculum.lessons) {
      await tester.pumpWidget(
        MaterialApp(
          home: RepositoryProvider<AudioEngine>.value(
            value: FakeAudioEngine(),
            child: BlocProvider(
              create: (_) => LessonPlayerCubit(
                lesson: lesson,
                repository: LocalProgressRepository(InMemoryKeyValueStore()),
              ),
              child: const LessonPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: lesson.id);
    }
  });

  testWidgets('main screens meet tap-target and label guidelines', (
    tester,
  ) async {
    await phone(tester);
    final handle = tester.ensureSemantics();
    await registerTestDependencies();
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();
    for (final tab in ['Learn', 'Playground', 'Progress']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    handle.dispose();
  });

  testWidgets('unlabelled keys are named by colour and position; feedback is '
      'announced', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(
                height: 200,
                child: PianoKeyboard(
                  firstMidi: 60,
                  lastMidi: 72,
                  onKeyDown: (_) {},
                  onKeyUp: (_) {},
                ),
              ),
              const FeedbackMessage(text: 'Yes, that is C.', positive: true),
            ],
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('white key 1 of 8'), findsOneWidget);
    expect(find.bySemanticsLabel('black key 5 of 5'), findsOneWidget);
    final feedback = tester.getSemantics(find.byType(FeedbackMessage));
    expect(feedback.flagsCollection.isLiveRegion, isTrue);
    expect(feedback.label, contains('Correct.'));
    handle.dispose();
  });
}
