import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/learn/presentation/blocks/progression_block_views.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  Future<FakeAudioEngine> pump(WidgetTester tester, Widget child) async {
    final audio = FakeAudioEngine();
    await audio.initialize();
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepositoryProvider<AudioEngine>.value(
            value: audio,
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
    return audio;
  }

  PianoKeyboard keyboard(WidgetTester tester) =>
      tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));

  testWidgets('diatonic chords: numerals and symbols; tap shows and plays', (
    tester,
  ) async {
    final audio = await pump(
      tester,
      const DiatonicChordsView(
        DiatonicChordsBlock(
          caption: 'D major.',
          key: KeyRef('D4', 'major'),
          firstMidi: 60,
          lastMidi: 84,
        ),
      ),
    );
    expect(find.text('Chords of D major'), findsOneWidget);
    for (final s in ['I', 'ii', 'iii', 'IV', 'V', 'vi', 'vii°']) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.text('C♯°'), findsOneWidget);

    await tester.tap(find.text('vii°'));
    await tester.pumpAndSettle();
    expect(audio.log, ['schedule 3']);
    expect(find.text('vii° = C♯°: C♯ E G'), findsOneWidget);
    expect(find.textContaining('the 7th degree of D major'), findsOneWidget);
    expect(find.text('Usual function: dominant.'), findsOneWidget);
    // C♯5 E5 G5, root badged R.
    expect(keyboard(tester).highlights.keys.toSet(), {73, 76, 79});
    expect(keyboard(tester).highlights[73]!.badge, 'R');
  });

  testWidgets('progression demo: plays the voiced chords, steps the '
      'highlight, names the cadence', (tester) async {
    final audio = await pump(
      tester,
      const ProgressionDemoView(
        ProgressionDemoBlock(
          caption: 'Listen.',
          progressions: [
            ProgressionRef(KeyRef('C4', 'major'), 'I IV V I'),
            ProgressionRef(
              KeyRef('C4', 'major'),
              'I IV V vi',
              label: 'Deceptive',
            ),
          ],
          firstMidi: 48,
          lastMidi: 84,
        ),
      ),
    );
    expect(find.text('I–IV–V–I'), findsOneWidget);
    expect(find.text('Deceptive'), findsOneWidget);
    expect(keyboard(tester).highlights, isEmpty);

    await tester.tap(find.text('I–IV–V–I'));
    await tester.pump();
    expect(audio.log, ['schedule 16']);
    expect(find.text('I–IV–V–I in C major: C–F–G–C'), findsOneWidget);
    expect(
      find.textContaining('Ends with an authentic cadence'),
      findsOneWidget,
    );
    // First chord: C3 | C4 E4 G4, bass highlighted.
    expect(keyboard(tester).highlights.keys.toSet(), {48, 60, 64, 67});
    // Functions are shown under each chord.
    expect(find.text('PD'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);

    await tester.pump(ProgressionDemoViewTiming.chordLength);
    expect(keyboard(tester).highlights.keys.toSet(), {53, 60, 65, 69});
    await tester.pump(ProgressionDemoViewTiming.chordLength * 3);
    expect(keyboard(tester).highlights, isEmpty);

    await tester.tap(find.text('Deceptive'));
    await tester.pump();
    expect(find.textContaining('deceptive cadence'), findsOneWidget);
    await tester.pump(ProgressionDemoViewTiming.chordLength * 4);
  });
}

/// The demo's chord length (900 ms), kept here so the test reads clearly.
abstract final class ProgressionDemoViewTiming {
  static const chordLength = Duration(milliseconds: 900);
}
