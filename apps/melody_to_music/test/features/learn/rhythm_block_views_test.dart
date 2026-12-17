// M10 rhythm in lessons: the rhythm demo plays over the metronome, rhythm
// questions are answered from the value palette, and composition
// challenges with a rhythm check and play their note values. A lesson built
// here runs through the same driver as the real curriculum, so its rhythm
// branches are exercised before lesson 11 exists.
import 'dart:async';
import 'dart:math';

import 'package:audio_engine/audio_engine.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/learn/application/composition_cubit.dart';
import 'package:melody_to_music/features/learn/application/exercise_cubit.dart';
import 'package:melody_to_music/features/learn/application/rhythm_demo_cubit.dart';
import 'package:melody_to_music/features/learn/presentation/blocks/rhythm_block_views.dart';
import 'package:melody_to_music/shared/music_ui/rhythm_grid.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';
import 'lesson_flow_driver.dart';

const _c5 = Note(NoteLetter.c, Accidental.natural, 5);
const _e5 = Note(NoteLetter.e, Accidental.natural, 5);

const _demo = RhythmDemoBlock(
  caption: 'Hear each value against the beat.',
  rhythms: [
    RhythmRef([
      TimedNote(_c5, RhythmicValue.half),
      TimedNote(_c5, RhythmicValue.quarter),
      TimedRest(RhythmicValue.quarter),
    ], label: 'Half, quarter, rest'),
    RhythmRef([
      TimedNote(_e5, RhythmicValue.dottedHalf),
    ], meter: TimeSignature.threeFour),
  ],
);

const _rhythmSpec = RhythmSpec(bars: 2);

/// A small lesson using every rhythm feature, for the flow driver.
const _rhythmLesson = Lesson(
  id: 'test.rhythm',
  title: 'Rhythm test lesson',
  summary: 'Built for tests.',
  objectives: ['Hear and build rhythms'],
  references: [],
  sections: [
    LessonSection(kind: SectionKind.learn, title: 'Hear', blocks: [_demo]),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Try',
      blocks: [TextBlock('Play with the values.')],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Practise',
      blocks: [
        ExerciseBlock(
          id: 'complete-bar',
          title: 'Complete the bar',
          generator: CompleteBarExercise(count: 3),
        ),
        ExerciseBlock(
          id: 'hear-rhythm',
          title: 'Which rhythm?',
          generator: HearRhythmExercise(count: 2),
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'Compose',
      blocks: [
        CompositionBlock(
          instruction: 'Write a melody that fills two bars of 4/4.',
          rules: [StartsOn(NoteLetter.c)],
          rhythm: _rhythmSpec,
          rhythmRules: [FillsBars(2), EndsOnLongNote(RhythmicValue.half)],
          firstMidi: 60,
          lastMidi: 72,
          successMessage: 'Two full bars!',
        ),
      ],
    ),
  ],
);

Future<FakeAudioEngine> _readyAudio() async {
  final audio = FakeAudioEngine();
  await audio.initialize();
  return audio;
}

void main() {
  group('RhythmDemoView', () {
    testWidgets('plays a rhythm over the metronome and shows it on a grid', (
      tester,
    ) async {
      final audio = await _readyAudio();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RepositoryProvider<AudioEngine>.value(
                value: audio,
                child: const RhythmDemoView(_demo),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Half, quarter, rest'), findsOneWidget);
      // Each row's button says which rhythm it plays (review finding).
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel('Play Half, quarter, rest'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^Play dotted half')),
        findsOneWidget,
      );
      semantics.dispose();
      // The unlabelled rhythm is described in words.
      expect(find.text('dotted half'), findsOneWidget);
      expect(find.byType(RhythmGrid), findsNWidgets(2));

      await tester.tap(find.widgetWithText(FilledButton, 'Play').first);
      await tester.pump();
      // Two notes (the rest is silent), clicks for count-in + 1 bar of 4/4.
      expect(audio.scheduled.single.map((n) => n.midi), [72, 72]);
      expect(audio.clicks.single.count, 8);
      expect(audio.clicks.single.accentEvery, 4);
      expect(find.widgetWithText(FilledButton, 'Stop'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Stop'));
      await tester.pump();
      expect(audio.cancelled, 2);
      expect(find.widgetWithText(FilledButton, 'Stop'), findsNothing);
    });
  });

  group('RhythmDemoCubit', () {
    blocTest<RhythmDemoCubit, RhythmDemoState>(
      'follows the events after the count-in, then goes quiet',
      build: () {
        final audio = FakeAudioEngine();
        unawaited(audio.initialize()); // the fake is ready at once
        return RhythmDemoCubit(
          const RhythmDemoBlock(
            caption: '',
            rhythms: [
              RhythmRef([
                TimedNote(_c5, RhythmicValue.half),
                TimedNote(_c5, RhythmicValue.half),
              ], bpm: 120),
            ],
            countInBars: 0,
          ),
          audio,
        );
      },
      act: (c) async {
        c.play(0);
        // ♩ = 120: a half note lasts 1 s; two of them 2 s.
        await Future<void>.delayed(const Duration(milliseconds: 2100));
      },
      expect: () => const [
        RhythmDemoState(rhythm: 0),
        RhythmDemoState(rhythm: 0, event: 0),
        RhythmDemoState(rhythm: 0, event: 1),
        RhythmDemoState(),
      ],
    );
  });

  group('ExerciseCubit with rhythm', () {
    test('a rhythm question plays its rhythm and clicks', () async {
      final audio = await _readyAudio();
      final cubit = ExerciseCubit(
        const HearRhythmExercise(count: 1),
        audio,
        random: Random(3),
      )..start();
      final q = cubit.state.current!;
      expect(q.rhythm, isNotNull);
      final notes = [
        for (final e in q.rhythm!.events)
          if (e is TimedNote) e.note.midi,
      ];
      expect(audio.scheduled.single.map((n) => n.midi), notes);
      expect(audio.clicks, hasLength(1));
      await cubit.close();
    });

    test('a complete-the-bar question is answered from the palette', () async {
      final audio = await _readyAudio();
      final cubit = ExerciseCubit(
        const CompleteBarExercise(count: 1),
        audio,
        random: Random(5),
      );
      final q = cubit.state.current! as RhythmBuildQuestion;
      // Too much first: the feedback explains, nothing is scored yet.
      cubit
        ..addValue(RhythmicValue.whole)
        ..addValue(RhythmicValue.whole)
        ..checkRhythm();
      expect(cubit.state.answeredCorrectly, isFalse);
      expect(cubit.state.feedback!.message, isNotEmpty);
      cubit.clearValues();
      expect(cubit.state.addedValues, isEmpty);
      q.exampleAnswer.forEach(cubit.addValue);
      cubit.checkRhythm();
      expect(cubit.state.answeredCorrectly, isTrue);
      expect(cubit.state.firstTryCorrect, 0); // the first try was wrong
      // The finished bar is played back.
      expect(audio.scheduled, hasLength(1));
      cubit.next();
      expect(cubit.state.addedValues, isEmpty);
      await cubit.close();
    });
  });

  group('CompositionCubit with a rhythm', () {
    test('values, rests and editing; rhythm rules after pitch rules', () async {
      final audio = await _readyAudio();
      final c = CompositionCubit(
        const [StartsOn(NoteLetter.c)],
        audio,
        rhythm: _rhythmSpec,
        rhythmRules: const [FillsBars(2)],
      );
      expect(c.state.pen, RhythmicValue.quarter);
      c
        ..setPen(RhythmicValue.half)
        ..addNote(62) // D: breaks the pitch rule
        ..setPen(RhythmicValue.quarter)
        ..addRest()
        ..setPen(RhythmicValue.whole)
        ..addNote(64);
      expect(c.state.notes, [62, 64]); // rests are not pitches
      expect(c.state.events[1], const TimedRest(RhythmicValue.quarter));
      c.check();
      // Pitch problem first, then rhythm: 7 beats, not 8, and the whole note
      // starting on beat 4 crosses the barline.
      expect(c.state.problems!.first, contains('C'));
      expect(c.state.problems, hasLength(3));
      expect(c.state.succeeded, isFalse);

      // Pick the rest and make it a half: 2 + 2 + 4 beats = two full bars.
      c
        ..select(1)
        ..chooseValue(RhythmicValue.half);
      expect(c.state.events[1], const TimedRest(RhythmicValue.half));
      expect(c.state.selectedIndex, 1);
      expect(c.state.problems, isNull); // editing clears the old check
      c.select(1);
      expect(c.state.selectedIndex, isNull);
      expect(c.layout!.fillOf(2), BarFill.exact);
      expect(c.layout!.barlineCrossings, isEmpty);
      await c.close();
    });

    test('a valid melody plays in its meter over the metronome', () async {
      final audio = await _readyAudio();
      final c =
          CompositionCubit(
              const [StartsOn(NoteLetter.c)],
              audio,
              rhythm: _rhythmSpec,
              rhythmRules: const [FillsBars(2)],
            )
            ..setPen(RhythmicValue.whole)
            ..addNote(60)
            ..addNote(67)
            ..check();
      expect(c.state.succeeded, isTrue);
      final batch = audio.scheduled.single;
      // One bar of count-in at ♩ = 80 (3 s), then one whole note (3 s).
      expect(batch.map((n) => n.offset), [
        const Duration(seconds: 3),
        const Duration(seconds: 6),
      ]);
      expect(audio.clicks.single.count, 12); // count-in + 2 bars of 4
      await c.close();
    });

    test('without a rhythm nothing changes: 450 ms per note', () async {
      final audio = await _readyAudio();
      final c = CompositionCubit(const [StartsOn(NoteLetter.c)], audio)
        ..addNote(60)
        ..addNote(64)
        ..addRest() // ignored without a rhythm
        ..check();
      expect(c.state.events, hasLength(2));
      expect(audio.scheduled.single.map((n) => n.offset), [
        Duration.zero,
        CompositionCubit.noteLength,
      ]);
      expect(audio.clicks, isEmpty);
      await c.close();
    });
  });

  testWidgets('a rhythm lesson can be completed through the UI', (
    tester,
  ) async {
    await completeLessonThroughUi(
      tester,
      _rhythmLesson,
      // C5 half, G4 quarter, E4 quarter | C4 whole: two full bars.
      melody: const [72, 67, 64, 60],
      melodyValues: const [
        RhythmicValue.half,
        RhythmicValue.quarter,
        RhythmicValue.quarter,
        RhythmicValue.whole,
      ],
    );
  });

  testWidgets('rhythm controls fit at 2× text on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 4000);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    final audio = await _readyAudio();
    final cubit = CompositionCubit(
      const [],
      audio,
      rhythm: _rhythmSpec,
      rhythmRules: const [FillsBars(2)],
    )..addNote(60);
    final exercise = ExerciseCubit(
      const CompleteBarExercise(count: 1),
      audio,
      random: Random(1),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                RhythmCompositionControls(
                  spec: _rhythmSpec,
                  state: cubit.state,
                  cubit: cubit,
                ),
                RhythmBuildControls(
                  question: exercise.state.current! as RhythmBuildQuestion,
                  state: exercise.state,
                  cubit: exercise,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(RhythmCompositionControls.valueKey(RhythmicValue.half)),
      findsOneWidget,
    );
    expect(find.text('C4 · quarter'), findsOneWidget);
    await cubit.close();
    await exercise.close();
  });
}
