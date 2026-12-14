import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/shared/music_ui/lesson_keyboard.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../helpers/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;
  late List<int> played;

  Future<void> pump(WidgetTester tester, double width) async {
    audio = FakeAudioEngine();
    await audio.initialize();
    played = [];
    await tester.pumpWidget(
      MaterialApp(
        home: RepositoryProvider<AudioEngine>.value(
          value: audio,
          child: Scaffold(
            body: ListView(
              children: [
                Center(
                  child: SizedBox(
                    width: width,
                    // C3–C5: 15 white keys, needs 15 × 36 = 540 px.
                    child: LessonKeyboard(
                      firstMidi: 48,
                      lastMidi: 72,
                      onPlayed: played.add,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('fits without scrolling when wide enough', (tester) async {
    await pump(tester, 600);
    expect(find.byType(Scrollbar), findsNothing);
  });

  testWidgets('too narrow: keeps 36 px keys and pans with the bar', (
    tester,
  ) async {
    await pump(tester, 300);
    expect(find.byType(Scrollbar), findsOneWidget);
    final keyboardWidth = tester
        .getSize(find.byType(GestureDetector).last)
        .width;
    expect(keyboardWidth, 540);

    // A glissando on the keys plays notes and does not pan.
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    final start = tester.getTopLeft(find.byType(LessonKeyboard));
    final finger = await tester.startGesture(start + const Offset(10, 140));
    for (var dx = 10.0; dx <= 210; dx += 6) {
      await finger.moveTo(start + Offset(dx, 140));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    expect(played.length, greaterThan(3));

    // Dragging the bar pans.
    await tester.dragFrom(start + const Offset(40, 158), const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
  });

  testWidgets('scrolls marked keys into view', (tester) async {
    audio = FakeAudioEngine();
    await tester.pumpWidget(
      MaterialApp(
        home: RepositoryProvider<AudioEngine>.value(
          value: audio,
          child: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: LessonKeyboard(
                  firstMidi: 48,
                  lastMidi: 72,
                  highlights: {
                    72: KeyHighlight(color: Color(0xFF00FF00)), // C5, far right
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    expect(position.pixels, position.maxScrollExtent);
  });
}
