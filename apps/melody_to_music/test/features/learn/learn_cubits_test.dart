import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/core/error/failure.dart';
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/learn/application/composition_cubit.dart';
import 'package:melody_to_music/features/learn/application/exercise_cubit.dart';
import 'package:melody_to_music/features/learn/application/keyboard_task_cubit.dart';
import 'package:melody_to_music/features/learn/application/lesson_player_cubit.dart';
import 'package:melody_to_music/features/learn/application/quiz_cubit.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

class _FailingRepository implements ProgressRepository {
  @override
  Future<Result<LessonProgress>> load(String lessonId) async =>
      const Err(StorageFailure('disk'));

  @override
  Future<Result<void>> save(LessonProgress progress) async =>
      const Err(StorageFailure('disk'));
}

void main() {
  const lesson = keyboardAndAlphabet;
  final now = DateTime.utc(2026, 12, 14);

  group('LessonPlayerCubit', () {
    late LocalProgressRepository repo;

    LessonPlayerCubit player() =>
        LessonPlayerCubit(lesson: lesson, repository: repo, clock: () => now);

    setUp(() => repo = LocalProgressRepository(InMemoryKeyValueStore()));

    test(
      'Learn has no required activities, so it can continue at once',
      () async {
        final c = player();
        await c.start();
        expect(c.state.sectionIndex, 0);
        expect(c.state.canContinue, isTrue);
      },
    );

    test('Experiment is gated until both keyboard tasks are done', () async {
      final c = player();
      await c.start();
      await c.next();
      expect(c.state.section.kind, SectionKind.experiment);
      expect(c.state.remainingInSection, 2);
      await c.next(); // ignored
      expect(c.state.section.kind, SectionKind.experiment);
      c
        ..completeBlock(0)
        ..completeBlock(1);
      expect(c.state.canContinue, isTrue);
    });

    test('progress is saved and the lesson resumes where it stopped', () async {
      final c = player();
      await c.start();
      await c.next(); // Learn done
      final resumed = player();
      await resumed.start();
      expect(resumed.state.sectionIndex, 1);
      expect(resumed.state.progress.completedSections, {0});
    });

    test('finishing the last section completes the lesson', () async {
      final c = player();
      await c.start();
      for (var s = 0; s < lesson.sections.length; s++) {
        for (final (i, b) in c.state.section.blocks.indexed) {
          if (b.requiresCompletion) c.completeBlock(i);
        }
        await c.next();
      }
      expect(c.state.finished, isTrue);
      expect(c.state.progress.completedAt, now);
      final stored = (await repo.load(lesson.id)) as Ok<LessonProgress>;
      expect(stored.value.isComplete, isTrue);
    });

    test('completed sections can be revisited without redoing them', () async {
      final c = player();
      await c.start();
      await c.next();
      c
        ..completeBlock(0)
        ..completeBlock(1);
      await c.next();
      c.goToSection(1);
      expect(c.state.canContinue, isTrue);
    });

    test('sections not yet reached cannot be jumped to', () async {
      final c = player();
      await c.start();
      c.goToSection(3);
      expect(c.state.sectionIndex, 0);
    });

    test('storage failure is reported but the lesson still works', () async {
      final c = LessonPlayerCubit(
        lesson: lesson,
        repository: _FailingRepository(),
        clock: () => now,
      );
      await c.start();
      expect(c.state.saveError, isNotNull);
      await c.next();
      expect(c.state.sectionIndex, 1);
      expect(c.state.saveError, 'Progress could not be saved.');
    });
  });

  group('ExerciseCubit', () {
    const generator = FindWhiteKeyExercise(firstMidi: 60, lastMidi: 72);

    group('multi-key questions (build a chord)', () {
      const build = BuildChordExercise(
        rootNames: ['D4'],
        typeIds: ['major'],
        count: 2,
        firstMidi: 60,
        lastMidi: 84,
      );

      test('keys toggle; checking a wrong set explains and keeps the keys', () {
        final audio = FakeAudioEngine();
        final c = ExerciseCubit(build, audio, random: Random(1))
          ..toggleKey(62)
          ..toggleKey(65)
          ..toggleKey(69);
        expect(c.state.selectedKeys, {62, 65, 69});
        c.checkKeys();
        expect(c.state.feedback!.correct, isFalse);
        expect(c.state.feedback!.message, contains('Missing: F♯.'));
        expect(c.state.selectedKeys, {62, 65, 69});
        c
          ..toggleKey(65) // deselect F
          ..toggleKey(66) // F♯
          ..checkKeys();
        expect(c.state.feedback!.correct, isTrue);
        expect(c.state.firstTryCorrect, 0);
      });

      test('a right first try scores, plays the chord, and resets for the next '
          'question', () async {
        final audio = FakeAudioEngine();
        await audio.initialize();
        final c = ExerciseCubit(build, audio, random: Random(1))
          ..toggleKey(62)
          ..toggleKey(66)
          ..toggleKey(69)
          ..checkKeys();
        expect(c.state.answeredCorrectly, isTrue);
        expect(audio.log.last, 'schedule 3');
        c
          ..toggleKey(70) // ignored once answered
          ..next();
        expect(c.state.firstTryCorrect, 1);
        expect(c.state.selectedKeys, isEmpty);
      });

      test('checking with nothing selected does nothing; clear empties', () {
        final c = ExerciseCubit(build, FakeAudioEngine(), random: Random(1))
          ..checkKeys();
        expect(c.state.feedback, isNull);
        c
          ..toggleKey(62)
          ..clearKeys();
        expect(c.state.selectedKeys, isEmpty);
      });

      test('key selection is ignored for other question kinds', () {
        final c = ExerciseCubit(generator, FakeAudioEngine(), random: Random(1))
          ..toggleKey(60);
        expect(c.state.selectedKeys, isEmpty);
      });
    });

    int keyFor(NoteLetter letter) => [
      60,
      62,
      64,
      65,
      67,
      69,
      71,
    ].firstWhere((m) => Note.fromMidi(m).letter == letter);

    test('a wrong answer explains, allows retry, and does not score', () {
      final c = ExerciseCubit(generator, FakeAudioEngine(), random: Random(1));
      final q = c.state.current! as FindKeyQuestion;
      final wrong = keyFor(q.letter) == 60 ? 62 : 60;
      c.answerKey(wrong);
      expect(c.state.feedback!.correct, isFalse);
      c.next(); // cannot move on yet
      expect(c.state.index, 0);
      c
        ..answerKey(keyFor(q.letter))
        ..next();
      expect(c.state.index, 1);
      expect(c.state.firstTryCorrect, 0);
    });

    test('all right first time scores 7 of 7', () {
      final c = ExerciseCubit(generator, FakeAudioEngine(), random: Random(2));
      while (!c.state.done) {
        c
          ..answerKey(keyFor((c.state.current! as FindKeyQuestion).letter))
          ..next();
      }
      expect(c.state.score, const ExerciseScore(firstTryCorrect: 7, total: 7));
    });

    test('name-the-key questions are answered with letters', () {
      final c = ExerciseCubit(
        const NameWhiteKeyExercise(firstMidi: 60, lastMidi: 72),
        FakeAudioEngine(),
        random: Random(3),
      );
      final q = c.state.current! as NameKeyQuestion;
      final wrong = (q.letters.indexOf(q.answer) + 1) % 7;
      c
        ..choose(wrong)
        ..choose(wrong); // a repeated wrong choice is ignored
      expect(c.state.wrongChoices, {wrong});
      c.choose(q.letters.indexOf(q.answer));
      expect(c.state.answeredCorrectly, isTrue);
    });

    test('ear questions play when shown and on replay', () async {
      final audio = FakeAudioEngine();
      await audio.initialize();
      final c = ExerciseCubit(
        const HearIntervalExercise(intervalNames: ['M3', 'P5']),
        audio,
        random: Random(5),
      )..start();
      expect(audio.log, ['schedule 2']);
      c.playCurrent();
      expect(audio.log, ['schedule 2', 'schedule 2']);
      final q = c.state.current! as HearIntervalQuestion;
      c
        ..choose(q.choices.indexOf(q.interval))
        ..next();
      expect(audio.log, hasLength(3));
    });
  });

  test('QuizCubit: wrong choices are remembered; right one moves on', () {
    final quiz = keyboardAndAlphabet.sections[2].blocks
        .whereType<QuizBlock>()
        .single;
    final c = QuizCubit(quiz.questions);
    final right = c.state.current!.correctIndex;
    final wrong = right == 0 ? 1 : 0;
    c.choose(wrong);
    expect(c.state.wrongChoices, {wrong});
    expect(c.state.answeredCorrectly, isFalse);
    c
      ..choose(right)
      ..next();
    expect(c.state.index, 1);
    expect(c.state.wrongChoices, isEmpty);
  });

  test('QuizCubit: options are shuffled and keep their right answer', () {
    final questions = [
      for (final lesson in Curriculum.lessons)
        for (final s in lesson.sections)
          for (final b in s.blocks.whereType<QuizBlock>()) ...b.questions,
    ];
    final positions = <int>{};
    for (var seed = 0; seed < 5; seed++) {
      final shuffled = QuizCubit(questions, random: Random(seed)).state;
      for (final (i, q) in shuffled.questions.indexed) {
        expect(q.options.toSet(), questions[i].options.toSet());
        expect(
          q.options[q.correctIndex],
          questions[i].options[questions[i].correctIndex],
        );
        positions.add(q.correctIndex);
      }
    }
    expect(positions, {0, 1, 2, 3});
  });

  test('KeyboardTaskCubit: done when every target is played', () {
    final c = KeyboardTaskCubit({48, 60, 72})
      ..played(60)
      ..played(61)
      ..played(48);
    expect(c.done, isFalse);
    c.played(72);
    expect(c.done, isTrue);
  });

  group('CompositionCubit', () {
    const rules = [
      LengthBetween(4, 8),
      StartsOn(NoteLetter.c),
      EndsOn(NoteLetter.c),
    ];

    test('a valid melody succeeds and is played back', () async {
      final audio = FakeAudioEngine();
      await audio.initialize();
      final c = CompositionCubit(rules, audio);
      [60, 64, 67, 72].forEach(c.addNote);
      c.check();
      expect(c.state.succeeded, isTrue);
      expect(c.state.problems, isEmpty);
      expect(audio.log, ['schedule 4']);
    });

    test('problems are listed; undo and clear edit the melody', () async {
      final c = CompositionCubit(rules, FakeAudioEngine());
      [62, 64].forEach(c.addNote);
      c.check();
      expect(c.state.succeeded, isFalse);
      expect(c.state.problems, hasLength(3));
      c.undo();
      expect(c.state.notes, [62]);
      c.clear();
      expect(c.state.notes, isEmpty);
    });
  });

  group('M8: progressions in exercises and compositions', () {
    test('a cadence question plays its chords one after another', () async {
      final audio = FakeAudioEngine();
      await audio.initialize();
      final cubit = ExerciseCubit(
        const HearCadenceExercise(tonics: ['C4'], count: 2),
        audio,
        random: Random(1),
      )..start();
      final q = cubit.state.current! as HearCadenceQuestion;
      final batch = audio.scheduled.single;
      final notes = q.chordSequence.expand((c) => c).toList();
      expect([for (final n in batch) n.midi], notes);
      // Chord i starts at i × chordGap; the last one rings longer.
      final offsets = {for (final n in batch) n.offset};
      expect(offsets, {
        for (var i = 0; i < q.chordSequence.length; i++)
          ExerciseCubit.chordGap * i,
      });
      expect(batch.last.duration, ExerciseCubit.harmonicLength);
      cubit.playCurrent();
      expect(audio.scheduled, hasLength(2));
    });

    test('a composition with backing plays chords under the melody', () async {
      final audio = FakeAudioEngine();
      await audio.initialize();
      final block = [for (final s in chordsInAKey.sections) ...s.blocks]
          .whereType<CompositionBlock>()
          .single;
      final backing = [
        for (final c in voiceProgression(block.backing!.progression.chords))
          [for (final n in c) n.midi],
      ];
      final cubit = CompositionCubit(block.rules, audio, backing: backing);
      for (final m in [72, 69, 65, 67, 72]) {
        cubit.addNote(m);
      }
      cubit.check();
      expect(cubit.state.succeeded, isTrue);
      final batch = audio.scheduled.single;
      // 5 melody notes + 5 chords of 4 notes, an octave lower.
      expect(batch, hasLength(5 + 20));
      final chordNotes = batch.skip(5).toList();
      expect(
        [for (final n in chordNotes.take(4)) n.midi],
        [for (final m in backing.first) m - 12],
      );
      expect(chordNotes.last.offset, CompositionCubit.backedNoteLength * 4);
    });
  });
}
