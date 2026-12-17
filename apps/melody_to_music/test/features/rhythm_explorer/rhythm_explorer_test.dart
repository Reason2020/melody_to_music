// Playground → Rhythm: the cubit (meter, tempo, values, fill, playback with
// clicks) and the page, with a fake audio engine.
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/playground/rhythm_explorer/application/rhythm_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/rhythm_explorer/presentation/rhythm_explorer_page.dart';
import 'package:melody_to_music/shared/music_ui/rhythm_grid.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;
  setUp(() async {
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  /// A cubit that is closed when the test ends (its player uses timers).
  RhythmExplorerCubit make([FakeAudioEngine? engine]) {
    final c = RhythmExplorerCubit(engine ?? audio);
    addTearDown(c.close);
    return c;
  }

  group('RhythmExplorerCubit', () {
    test('starts empty in 4/4 at 80 BPM with quarter notes', () {
      final s = make().state;
      expect(s.meter, TimeSignature.fourFour);
      expect(s.bpm, 80);
      expect(s.pen, RhythmicValue.quarter);
      expect(s.events, isEmpty);
      expect(s.bars, 1);
      expect(s.metronome, isTrue);
      expect(s.fill, BarFill.under);
    });

    blocTest<RhythmExplorerCubit, RhythmExplorerState>(
      'notes and rests take the chosen value; undo and clear',
      build: () => RhythmExplorerCubit(audio), // blocTest closes it
      act: (c) => c
        ..addNote()
        ..setPen(RhythmicValue.half)
        ..addRest()
        ..undo()
        ..addNote(),
      verify: (c) => expect(c.state.events, const [
        TimedNote(RhythmExplorerCubit.pitch, RhythmicValue.quarter),
        TimedNote(RhythmExplorerCubit.pitch, RhythmicValue.half),
      ]),
    );

    test('clear empties; undo on empty does nothing', () {
      final c = make()
        ..addNote()
        ..clear();
      expect(c.state.events, isEmpty);
      final before = c.state;
      c.undo();
      expect(c.state, same(before));
    });

    test('fill status: under, exact, over (4/4 and 3/4)', () {
      final c = make()
        ..setPen(RhythmicValue.half)
        ..addNote();
      expect(c.state.fill, BarFill.under);
      c.addNote();
      expect(c.state.fill, BarFill.exact);
      c.addRest();
      expect(c.state.fill, BarFill.over);

      c
        ..clear()
        ..setMeter(TimeSignature.threeFour)
        ..setPen(RhythmicValue.dottedHalf)
        ..addNote();
      expect(c.state.fill, BarFill.exact);
      c.setBars(2);
      expect(c.state.fill, BarFill.under);
    });

    test('only the taught meters; tempo stays within 40–200', () {
      final c = make()..setMeter(TimeSignature.sixEight);
      expect(c.state.meter, TimeSignature.fourFour);
      c.setBpm(10);
      expect(c.state.bpm, RhythmExplorerCubit.minBpm);
      c.setBpm(1000);
      expect(c.state.bpm, RhythmExplorerCubit.maxBpm);
      c
        ..setBpm(80)
        ..faster();
      expect(c.state.bpm, 85);
      c.slower();
      expect(c.state.bpm, 80);
      c.setBars(3);
      expect(c.state.bars, 1);
    });

    test('play schedules the notes after a one-bar count-in, with clicks', () {
      final c = make()
        ..addNote()
        ..addRest()
        ..setPen(RhythmicValue.half)
        ..addNote()
        ..play();
      expect(c.state.playing, isTrue);
      // Two notes sound; the rest does not.
      expect(audio.scheduled, hasLength(1));
      final notes = audio.scheduled.single;
      expect(notes, hasLength(2));
      // ♩ = 80: one beat = 750 ms; a 4/4 count-in = 3 s.
      expect(notes[0].offset, const Duration(seconds: 3));
      expect(notes[1].offset, const Duration(milliseconds: 4500));
      expect(notes.every((n) => n.midi == 72), isTrue);
      final click = audio.clicks.single;
      expect(click.interval, const Duration(milliseconds: 750));
      expect(click.accentEvery, 4);
      // Count-in bar + one bar of rhythm.
      expect(click.count, 8);
    });

    test('without the metronome: no clicks and no count-in', () {
      final c = make()
        ..setMetronome(false)
        ..addNote()
        ..play();
      expect(audio.clicks, isEmpty);
      expect(audio.scheduled.single.single.offset, Duration.zero);
      c.stop();
      expect(c.state.playing, isFalse);
    });

    test('play does nothing when empty or the audio is not ready', () async {
      make().play();
      expect(audio.scheduled, isEmpty);
      final cold = FakeAudioEngine();
      make(cold)
        ..addNote()
        ..play();
      expect(cold.scheduled, isEmpty);
    });

    // Review finding (M10): the player used to report "finished" at the end
    // of the last event, while the last bar's clicks were still sounding.
    testWidgets('still playing while the last bar\'s clicks sound', (
      tester,
    ) async {
      final c = make()
        ..addNote()
        ..play();
      // ♩ = 80: count-in 3 s; the quarter ends at 3.75 s; clicks run to 6 s.
      await tester.pump(const Duration(milliseconds: 4000));
      expect(c.state.playing, isTrue);
      await tester.pump(const Duration(milliseconds: 2100));
      expect(c.state.playing, isFalse);
      c.stop();
      expect(audio.cancelled, 2); // still cancellable after the end
    });

    test('editing while playing stops the sound', () {
      final c = make()
        ..addNote()
        ..play()
        ..addNote();
      expect(audio.cancelled, greaterThan(0));
      expect(c.state.playing, isFalse);
    });
  });

  group('RhythmExplorerPage', () {
    Future<RhythmExplorerCubit> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = RhythmExplorerCubit(audio);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const RhythmExplorerPage(),
          ),
        ),
      );
      await tester.pump();
      return cubit;
    }

    testWidgets('build a bar with the buttons and see it fill', (tester) async {
      final cubit = await pump(tester);
      expect(find.text('Nothing yet: add a note or a rest.'), findsOneWidget);
      expect(find.byType(RhythmGrid), findsOneWidget);

      await tester.tap(find.text('half'));
      await tester.pump();
      await tester.tap(find.text('Add half note'));
      await tester.tap(find.text('Add half rest'));
      await tester.pump();
      expect(cubit.state.events, hasLength(2));
      expect(cubit.state.fill, BarFill.exact);
      expect(find.textContaining('exactly'), findsOneWidget);

      await tester.tap(find.text('3/4'));
      await tester.pump();
      expect(cubit.state.meter, TimeSignature.threeFour);
      expect(find.textContaining('too many'), findsOneWidget);
    });

    testWidgets('Play turns into Stop while playing', (tester) async {
      // FilledButton.icon builds a FilledButton subtype.
      Finder button(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      final cubit = await pump(tester);
      expect(tester.widget<FilledButton>(button('Play')).onPressed, isNull);
      await tester.tap(find.text('Add quarter note'));
      await tester.pump();
      await tester.tap(button('Play'));
      await tester.pump();
      expect(cubit.state.playing, isTrue);
      expect(button('Stop'), findsOneWidget);
      await tester.tap(button('Stop'));
      await tester.pump();
      expect(button('Play'), findsOneWidget);
    });

    // Review: driving the cubit directly (not through a tap) does rebuild
    // the page; there is no second cubit. The state stream is delivered
    // asynchronously, so one pump delivers it and a second draws it.
    testWidgets('cubit changes show on the page after pumps', (tester) async {
      final cubit = await pump(tester);
      cubit.addNote();
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('so far'), findsOneWidget);
      // The suggestion uses only the explorer's palette.
      expect(
        find.textContaining('for example a dotted half note'),
        findsOneWidget,
      );
    });

    testWidgets('tempo buttons change the tempo', (tester) async {
      final cubit = await pump(tester);
      await tester.tap(find.byTooltip('Faster'));
      await tester.pump();
      expect(cubit.state.bpm, 85);
      expect(find.text('85 beats a minute'), findsOneWidget);
      await tester.tap(find.byTooltip('Slower'));
      await tester.pump();
      expect(cubit.state.bpm, 80);
    });
  });
}
