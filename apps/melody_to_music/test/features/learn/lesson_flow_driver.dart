// Drives a whole lesson through the UI with fakes, as a learner would:
// every activity, exercise, quiz and composition. Used by
// all_lessons_flow_test.dart for the curriculum and by tests with lessons
// built for a feature (e.g. rhythm).
import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/learn/application/exercise_cubit.dart';
import 'package:melody_to_music/features/learn/application/lesson_player_cubit.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/presentation/blocks/rhythm_block_views.dart';
import 'package:melody_to_music/features/learn/presentation/lesson_page.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/keyboard_layout.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

/// Completes [lesson] through the UI. [melody] answers its composition
/// challenge (MIDI numbers); [melodyValues] gives each note its value when
/// the challenge has a rhythm.
Future<void> completeLessonThroughUi(
  WidgetTester tester,
  Lesson lesson, {
  required List<int> melody,
  List<RhythmicValue>? melodyValues,
}) async {
  tester.view.physicalSize = const Size(900, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = LocalProgressRepository(InMemoryKeyValueStore());
  await tester.pumpWidget(
    MaterialApp(
      home: RepositoryProvider<AudioEngine>.value(
        value: FakeAudioEngine(),
        child: BlocProvider(
          create: (_) => LessonPlayerCubit(lesson: lesson, repository: repo),
          child: const LessonPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  Finder inBlock(int s, int b, Finder f) =>
      find.descendant(of: find.byKey(ValueKey('$s:$b')), matching: f);

  Future<void> tapKey(Finder keyboard, int midi) async {
    final widget = tester.widget<PianoKeyboard>(keyboard);
    final area = tester.getRect(keyboard);
    final rect = KeyboardLayout(
      firstMidi: widget.firstMidi,
      lastMidi: widget.lastMidi,
      size: area.size,
    ).geometryOf(midi).rect;
    final point = KeyboardLayout.isBlackKey(midi)
        ? rect.center
        : Offset(rect.center.dx, rect.bottom - 4);
    await tester.tapAt(area.topLeft + point);
    await tester.pumpAndSettle();
  }

  for (final (s, section) in lesson.sections.indexed) {
    for (final (b, block) in section.blocks.indexed) {
      final keyboard = inBlock(s, b, find.byType(PianoKeyboard));
      switch (block) {
        case KeyboardTaskBlock(:final targets):
          for (final t in targets) {
            await tapKey(keyboard, t);
          }
        case ExerciseBlock(:final generator):
          final cubit = tester
              .element(
                inBlock(
                  s,
                  b,
                  find.byType(BlocConsumer<ExerciseCubit, ExerciseState>),
                ),
              )
              .read<ExerciseCubit>();
          while (!cubit.state.done) {
            final q = cubit.state.current!;
            if (q is KeyQuestion) {
              for (
                var m = generator.firstMidi;
                m <= generator.lastMidi && !cubit.state.answeredCorrectly;
                m++
              ) {
                await tapKey(keyboard.first, m);
              }
            } else if (q is KeysQuestion) {
              for (final m in q.exampleAnswer) {
                await tapKey(keyboard.first, m);
              }
              expect(cubit.state.selectedKeys, q.exampleAnswer);
              await tester.tap(
                inBlock(s, b, find.widgetWithText(OutlinedButton, 'Check')),
              );
              await tester.pumpAndSettle();
            } else if (q is RhythmBuildQuestion) {
              for (final v in q.exampleAnswer) {
                await tester.tap(
                  inBlock(s, b, find.byKey(RhythmBuildControls.addKey(v))),
                );
                await tester.pumpAndSettle();
              }
              await tester.tap(
                inBlock(s, b, find.widgetWithText(OutlinedButton, 'Check')),
              );
              await tester.pumpAndSettle();
            } else if (q is ChoiceQuestion) {
              for (final option in q.options) {
                if (cubit.state.answeredCorrectly) break;
                final button = inBlock(
                  s,
                  b,
                  find.widgetWithText(OutlinedButton, option),
                );
                await tester.tap(button);
                await tester.pumpAndSettle();
              }
            }
            expect(cubit.state.answeredCorrectly, isTrue, reason: q.prompt);
            await tester.tap(
              inBlock(s, b, find.widgetWithText(FilledButton, 'Next')),
            );
            await tester.pumpAndSettle();
          }
        case QuizBlock(:final questions):
          for (final q in questions) {
            await tester.tap(
              inBlock(s, b, find.text(q.options[q.correctIndex])),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              inBlock(s, b, find.widgetWithText(FilledButton, 'Next')),
            );
            await tester.pumpAndSettle();
          }
        case CompositionBlock(:final successMessage, :final rhythm):
          for (final (i, m) in melody.indexed) {
            if (rhythm != null) {
              await tester.tap(
                inBlock(
                  s,
                  b,
                  find.byKey(
                    RhythmCompositionControls.valueKey(melodyValues![i]),
                  ),
                ),
              );
              await tester.pumpAndSettle();
            }
            await tapKey(keyboard, m);
          }
          await tester.tap(inBlock(s, b, find.text('Check')));
          await tester.pumpAndSettle();
          expect(find.text(successMessage), findsOneWidget);
        default:
          break;
      }
    }
    final label = s == lesson.sections.length - 1
        ? 'Finish lesson'
        : 'Continue';
    await tester.tap(find.widgetWithText(FilledButton, label));
    await tester.pumpAndSettle();
  }

  expect(find.text('Lesson complete'), findsOneWidget);
  final stored = (await repo.load(lesson.id)) as Ok<LessonProgress>;
  expect(stored.value.isComplete, isTrue);
  expect(stored.value.exerciseScores.keys.toSet(), {
    for (final s in lesson.sections)
      for (final b in s.blocks.whereType<ExerciseBlock>()) b.id,
  });
}
