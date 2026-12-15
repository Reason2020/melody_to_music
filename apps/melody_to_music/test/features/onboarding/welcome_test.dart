import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/onboarding/presentation/welcome_page.dart';
import 'package:melody_to_music/features/settings/application/settings_cubit.dart';

import '../../helpers/test_dependencies.dart';

void main() {
  testWidgets('first run: the tour, then lesson 1; next start goes to Learn', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    await registerTestDependencies(onboardingDone: false, store: store);
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Melody to Music'), findsOneWidget);
    for (var i = 1; i < WelcomePage.steps.length; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text(WelcomePage.steps[i].title), findsWidgets);
    }
    expect(find.bySemanticsLabel('Page 4 of 4'), findsOneWidget);
    await tester.tap(find.text('Start lesson 1'));
    await tester.pumpAndSettle();
    expect(find.text(Curriculum.lessons.first.title), findsWidgets);
    expect(getIt<SettingsCubit>().settings.onboardingDone, isTrue);

    // A new start with the same storage skips the tour.
    await registerTestDependencies(onboardingDone: false, store: store);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Learn'), findsOneWidget);
  });

  testWidgets('skip goes straight to Learn', (tester) async {
    await registerTestDependencies(onboardingDone: false);
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Learn'), findsOneWidget);
    expect(getIt<SettingsCubit>().settings.onboardingDone, isTrue);
  });
}
