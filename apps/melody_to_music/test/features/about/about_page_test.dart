// About & credits: reachable from every tab, shows the attributions the
// licences require, and opens the full licence list.
import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/licenses.dart';
import 'package:melody_to_music/shared/widgets/app_logo.dart';

import '../../helpers/test_dependencies.dart';

/// The logo at the top of a tab, labelled with the tab's name.
Finder tabLogo(String tab) => find.byWidgetPredicate(
  (w) => w is AppLogo && w.semanticLabel == 'Melody to Music, $tab',
);

void main() {
  testWidgets('every tab opens About & credits; licences page opens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await registerTestDependencies();
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();

    for (final tab in ['Learn', 'Playground', 'Progress']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('About & credits'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'About & credits'), findsOneWidget);
      expect(find.text(PianoSamples.attribution), findsOneWidget);
      expect(find.text(bravuraAttribution), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tabLogo(tab), findsOneWidget);
    }

    await tester.tap(find.byTooltip('About & credits'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View all licences'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
