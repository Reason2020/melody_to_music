import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/learn/presentation/blocks/chord_block_views.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  const block = ChordDemoBlock(
    caption: 'Pick one.',
    chords: [
      ChordRef('E4', 'major'),
      ChordRef('C4', 'major', inversion: 1),
      ChordRef('G4', 'dominant_seventh'),
    ],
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
            child: const SingleChildScrollView(child: ChordDemoView(block)),
          ),
        ),
      ),
    );
    return audio;
  }

  testWidgets('tapping a chord plays it broken then together, marks and '
      'labels its tones, and names it', (tester) async {
    final audio = await pump(tester);
    expect(find.text('E'), findsOneWidget);
    expect(find.text('C/E'), findsOneWidget);
    expect(find.text('G7'), findsOneWidget);

    await tester.tap(find.text('E'));
    await tester.pumpAndSettle();
    // 3 notes one at a time + 3 together.
    expect(audio.log, ['schedule 6']);
    expect(find.text('E: E G♯ B'), findsOneWidget);
    expect(find.text('E major triad'), findsOneWidget);
    expect(find.text('E–G♯: major 3rd (4 semitones)'), findsOneWidget);
    expect(find.text('G♯–B: minor 3rd (3 semitones)'), findsOneWidget);
    var keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights.keys.toSet(), {64, 68, 71});
    expect(
      [
        for (final m in [64, 68, 71]) keyboard.highlights[m]!.badge,
      ],
      ['R', '3', '5'],
    );

    await tester.tap(find.text('C/E'));
    await tester.pumpAndSettle();
    expect(find.text('C/E: E G C'), findsOneWidget);
    expect(find.text('C major triad, first inversion'), findsOneWidget);
    keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights[72]!.badge, 'R');
    expect(keyboard.highlights[64]!.badge, '3');

    await tester.tap(find.text('G7'));
    await tester.pumpAndSettle();
    expect(find.text('G7: G B D F'), findsOneWidget);
    keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights[77]!.badge, '7');
  });
}
