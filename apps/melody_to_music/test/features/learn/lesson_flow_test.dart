// Plays lesson 1 from start to finish through the UI: the M4 learning loop.
import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/learn/application/exercise_cubit.dart';
import 'package:melody_to_music/features/learn/application/lesson_player_cubit.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/presentation/lesson_page.dart';
import 'package:melody_to_music/shared/music_ui/lesson_keyboard.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/keyboard_layout.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  testWidgets('complete lesson 1: learn, experiment, practise, apply', (
    tester,
  ) async {
    // A tall surface so every block of a section is built at once.
    tester.view.physicalSize = const Size(900, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final audio = FakeAudioEngine();
    final repo = LocalProgressRepository(InMemoryKeyValueStore());
    await tester.pumpWidget(
      MaterialApp(
        home: RepositoryProvider<AudioEngine>.value(
          value: audio,
          child: BlocProvider(
            create: (_) => LessonPlayerCubit(
              lesson: keyboardAndAlphabet,
              repository: repo,
            ),
            child: const LessonPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    /// Taps [midi] on the [n]th keyboard on screen.
    Future<void> tapKey(int n, int midi) async {
      final keyboard = find.byType(PianoKeyboard).at(n);
      final widget = tester.widget<PianoKeyboard>(keyboard);
      final area = tester.getRect(keyboard);
      final layout = KeyboardLayout(
        firstMidi: widget.firstMidi,
        lastMidi: widget.lastMidi,
        size: area.size,
      );
      final rect = layout.geometryOf(midi).rect;
      final point = KeyboardLayout.isBlackKey(midi)
          ? rect.center
          : Offset(rect.center.dx, rect.bottom - 4);
      await tester.tapAt(area.topLeft + point);
      await tester.pumpAndSettle();
    }

    Future<void> continueTo(String sectionTitle) async {
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      expect(find.text(sectionTitle), findsOneWidget);
    }

    // --- Learn -----------------------------------------------------------
    expect(find.text('Seven letters, one pattern'), findsOneWidget);
    expect(find.text('In this lesson you will'), findsOneWidget);
    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(audio.log.last, 'schedule 8');
    await continueTo('Find them yourself');

    // --- Experiment: gated until every C and every F is found -------------
    final continueButton = find.widgetWithText(FilledButton, 'Continue');
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
    expect(find.text('Finish 2 more activities to continue'), findsOneWidget);
    for (final c in [48, 60, 72]) {
      await tapKey(0, c);
    }
    expect(find.text('Found 3 of 3'), findsOneWidget);
    await tapKey(1, 53);
    await tapKey(1, 65);
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);
    await continueTo('Find and name notes');

    // --- Practice: answer each exercise, one wrong answer on purpose ------
    ExerciseCubit exercise(int n) => tester
        .element(find.byType(BlocConsumer<ExerciseCubit, ExerciseState>).at(n))
        .read<ExerciseCubit>();

    var madeMistake = false;
    while (!exercise(0).state.done) {
      final q = exercise(0).state.current! as FindKeyQuestion;
      final right = [
        60,
        62,
        64,
        65,
        67,
        69,
        71,
      ].firstWhere((m) => Note.fromMidi(m).letter == q.letter);
      if (!madeMistake) {
        madeMistake = true;
        await tapKey(0, right == 60 ? 62 : 60);
        expect(find.textContaining('That was'), findsOneWidget);
      }
      await tapKey(0, right);
      await tester.tap(find.widgetWithText(FilledButton, 'Next').first);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('6 of 7 right first time'), findsOneWidget);

    while (!exercise(1).state.done) {
      final q = exercise(1).state.current! as NameKeyQuestion;
      await tester.tap(find.widgetWithText(OutlinedButton, q.answer.symbol));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Next').first);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('7 of 7 right first time'), findsOneWidget);

    for (final q
        in keyboardAndAlphabet.sections[2].blocks
            .whereType<QuizBlock>()
            .single
            .questions) {
      await tester.tap(find.text(q.options[q.correctIndex]));
      await tester.pumpAndSettle();
      expect(find.text(q.explanation), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('All questions answered.'), findsOneWidget);
    await continueTo('Your first melody');

    // --- Apply: a melody that breaks a rule, then a valid one --------------
    final melody = find.byType(LessonKeyboard);
    expect(melody, findsOneWidget);
    await tapKey(0, 62);
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(find.textContaining('start on C'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    for (final m in [60, 64, 67, 72]) {
      await tapKey(0, m);
    }
    expect(find.text('Your melody: C  E  G  C'), findsOneWidget);
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(find.textContaining('That is your first melody'), findsOneWidget);
    expect(audio.log.last, 'schedule 4');

    await tester.tap(find.widgetWithText(FilledButton, 'Finish lesson'));
    await tester.pumpAndSettle();
    expect(find.text('Lesson complete'), findsOneWidget);
    expect(find.text('Find the key: 6 of 7 right first time'), findsOneWidget);

    // Progress was persisted.
    final stored =
        (await repo.load(keyboardAndAlphabet.id)) as Ok<LessonProgress>;
    expect(stored.value.isComplete, isTrue);
    expect(stored.value.completedSections, {0, 1, 2, 3});
    expect(
      stored.value.exerciseScores['find-white-key'],
      const ExerciseScore(firstTryCorrect: 6, total: 7),
    );
  });
}
