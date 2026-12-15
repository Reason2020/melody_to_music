import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/features/learn/presentation/blocks/circle_of_fifths_view.dart';
import 'package:melody_to_music/features/learn/presentation/blocks/scale_block_views.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;
  setUp(() async {
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  Future<void> pump(WidgetTester tester, Widget child, {double width = 360}) {
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepositoryProvider<AudioEngine>.value(
            value: audio,
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
  }

  const circle = CircleOfFifthsBlock(
    caption: 'Tap',
    firstMidi: 60,
    lastMidi: 84,
  );

  testWidgets('tapping D shows its signature, relative minor, scale', (
    tester,
  ) async {
    await pump(tester, const CircleOfFifthsView(circle));
    await tester.tap(find.byKey(const ValueKey('fifths-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('has 2 sharps: F♯ C♯.'), findsOneWidget);
    expect(find.textContaining('B minor has the same'), findsOneWidget);
    expect(audio.scheduled.single.map((n) => n.midi), [
      62, 64, 66, 67, 69, 71, 73, 74, //
    ]);
    final keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights.keys, contains(66));
  });

  testWidgets('the bottom of the circle explains both names', (tester) async {
    await pump(tester, const CircleOfFifthsView(circle));
    await tester.tap(find.byKey(const ValueKey('fifths-6')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('also called G♭ major, with 6 flats'),
      findsOneWidget,
    );
  });

  testWidgets('keys do not overlap and are big enough to tap on a small '
      'phone', (tester) async {
    await pump(tester, const CircleOfFifthsView(circle), width: 320);
    expect(tester.takeException(), isNull);
    final rects = [
      for (var i = 0; i < 12; i++)
        tester.getRect(find.byKey(ValueKey('fifths-$i'))),
    ];
    for (var i = 0; i < 12; i++) {
      expect(rects[i].width, greaterThanOrEqualTo(48));
      final next = rects[(i + 1) % 12];
      expect(
        (rects[i].center - next.center).distance,
        greaterThanOrEqualTo(rects[i].width - 0.01),
      );
    }
  });

  testWidgets('melodic minor is played and shown coming down as well', (
    tester,
  ) async {
    await pump(
      tester,
      const ScaleDemoView(
        ScaleDemoBlock(
          caption: 'Melodic',
          scales: [ScaleRef('A3', 'melodic_minor')],
          firstMidi: 48,
          lastMidi: 84,
        ),
      ),
    );
    await tester.tap(find.text('A melodic minor'));
    await tester.pumpAndSettle();
    expect(find.text('Coming down: A G F E D C B A'), findsOneWidget);
    expect(audio.scheduled.single.map((n) => n.midi), [
      57, 59, 60, 62, 64, 66, 68, 69, 67, 65, 64, 62, 60, 59, 57, //
    ]);
  });
}
