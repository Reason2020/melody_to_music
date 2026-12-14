import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/learn/presentation/blocks/scale_block_views.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  const block = ScaleDemoBlock(
    caption: 'Pick one.',
    scales: [ScaleRef('G4', 'major'), ScaleRef('C4', 'natural_minor')],
    firstMidi: 60,
    lastMidi: 84,
  );

  Future<FakeAudioEngine> pump(WidgetTester tester) async {
    final audio = FakeAudioEngine();
    await audio.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepositoryProvider<AudioEngine>.value(
            value: audio,
            child: const SingleChildScrollView(child: ScaleDemoView(block)),
          ),
        ),
      ),
    );
    return audio;
  }

  testWidgets('tapping a scale plays it, marks its keys and names it', (
    tester,
  ) async {
    final audio = await pump(tester);
    expect(find.text('G major'), findsOneWidget);
    expect(find.text('C natural minor'), findsOneWidget);
    expect(find.textContaining('Steps:'), findsNothing);

    await tester.tap(find.text('G major'));
    await tester.pumpAndSettle();

    expect(audio.log, ['schedule 8']);
    expect(find.text('G A B C D E F♯ G'), findsOneWidget);
    expect(find.text('Steps: W W H W W W H'), findsOneWidget);
    final keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights.keys.toSet(), {
      67, 69, 71, 72, 74, 76, 78, 79, //
    });
    expect(keyboard.highlights[78]!.badge, '7');

    await tester.tap(find.text('C natural minor'));
    await tester.pumpAndSettle();
    expect(find.text('C D E♭ F G A♭ B♭ C'), findsOneWidget);
    expect(find.text('Steps: W H W W H W W'), findsOneWidget);
  });
}
