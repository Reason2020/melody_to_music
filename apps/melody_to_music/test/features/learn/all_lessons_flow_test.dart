// Every lesson in the curriculum can be completed through the UI.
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
import 'package:melody_to_music/features/learn/presentation/lesson_page.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/keyboard_layout.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../../helpers/fake_audio_engine.dart';

/// A valid melody for each lesson's composition challenge.
const melodies = {
  'fundamentals.keyboard-alphabet': [60, 64, 67, 72],
  'fundamentals.sharps-flats-steps': [60, 61, 63, 65, 67],
  'intervals.basics': [60, 67, 64, 62, 60],
  // G4 B4 D5 F♯4 G4
  'scales.major-minor': [67, 71, 74, 66, 67],
  // F4 A4 C5 A4 F4
  'chords.triads': [65, 69, 72, 69, 65],
  // C5 A4 F4 G4 C5 over I–vi–IV–V–I
  'harmony.chords-in-a-key': [72, 69, 65, 67, 72],
  // D4 F4 B4 over ii7–V7–IM7
  'chords.sevenths': [62, 65, 71],
  // A4 D5 G♯4 A4 over i–iv–V–i in A minor
  'harmony.minor-keys': [69, 74, 68, 69],
  // E4 F♯4 G4 C5 over I–V7/V–V7–I
  'harmony.applied-chords': [64, 66, 67, 72],
  // D E F G A B A D
  'scales.modes': [62, 64, 65, 67, 69, 71, 69, 74],
};

void main() {
  test('every lesson has a test melody that satisfies its rules', () {
    for (final lesson in Curriculum.lessons) {
      final melody = melodies[lesson.id];
      expect(melody, isNotNull, reason: lesson.id);
      for (final block in [
        for (final s in lesson.sections) ...s.blocks,
      ].whereType<CompositionBlock>()) {
        expect(problemsWith(melody!, block.rules), isEmpty, reason: lesson.id);
      }
    }
  });

  for (final lesson in Curriculum.lessons) {
    testWidgets('complete "${lesson.title}" through the UI', (tester) async {
      tester.view.physicalSize = const Size(900, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = LocalProgressRepository(InMemoryKeyValueStore());
      await tester.pumpWidget(
        MaterialApp(
          home: RepositoryProvider<AudioEngine>.value(
            value: FakeAudioEngine(),
            child: BlocProvider(
              create: (_) =>
                  LessonPlayerCubit(lesson: lesson, repository: repo),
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
            case CompositionBlock(:final successMessage):
              for (final m in melodies[lesson.id]!) {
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
    });
  }
}
