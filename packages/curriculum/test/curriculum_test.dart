// Integrity checks over all lesson content: these run for every lesson added.
import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

void main() {
  test('lesson ids are unique', () {
    final ids = Curriculum.lessons.map((l) => l.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });

  for (final lesson in Curriculum.lessons) {
    group(lesson.id, () {
      test('follows Learn → Experiment → Practice → Apply', () {
        expect(lesson.sections.map((s) => s.kind), SectionKind.values);
      });

      test('has objectives and references', () {
        expect(lesson.objectives, isNotEmpty);
        expect(lesson.references, isNotEmpty);
        for (final r in lesson.references) {
          expect(Uri.parse(r.url).isScheme('https'), isTrue, reason: r.url);
        }
      });

      final blocks = [for (final s in lesson.sections) ...s.blocks];

      test('keyboard ranges start and end on white keys', () {
        for (final block in blocks) {
          final range = switch (block) {
            KeyboardDemoBlock(:final firstMidi, :final lastMidi) ||
            ListenBlock(:final firstMidi, :final lastMidi) ||
            KeyboardTaskBlock(:final firstMidi, :final lastMidi) ||
            CompositionBlock(
              :final firstMidi,
              :final lastMidi,
            ) => (firstMidi, lastMidi),
            ExerciseBlock(:final generator) => (
              generator.firstMidi,
              generator.lastMidi,
            ),
            _ => null,
          };
          if (range == null) continue;
          expect(PitchClass(range.$1).isBlackKey, isFalse);
          expect(PitchClass(range.$2).isBlackKey, isFalse);
          expect(range.$2, greaterThan(range.$1));
        }
      });

      test('marked, played and target keys are inside their keyboards', () {
        for (final block in blocks) {
          final (keys, first, last) = switch (block) {
            KeyboardDemoBlock(
              :final highlighted,
              :final firstMidi,
              :final lastMidi,
            ) =>
              (highlighted, firstMidi, lastMidi),
            ListenBlock(:final notes, :final firstMidi, :final lastMidi) => (
              notes.toSet(),
              firstMidi,
              lastMidi,
            ),
            KeyboardTaskBlock(
              :final targets,
              :final firstMidi,
              :final lastMidi,
            ) =>
              (targets, firstMidi, lastMidi),
            _ => (<int>{}, 0, 127),
          };
          for (final k in keys) {
            expect(k, inInclusiveRange(first, last));
          }
        }
      });

      test('quiz answers are valid and options are distinct', () {
        for (final block in blocks.whereType<QuizBlock>()) {
          for (final q in block.questions) {
            expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
            expect(q.options.toSet(), hasLength(q.options.length));
            expect(q.explanation, isNotEmpty);
          }
        }
      });

      test('exercise ids are unique within the lesson', () {
        final ids = blocks.whereType<ExerciseBlock>().map((b) => b.id).toList();
        expect(ids.toSet(), hasLength(ids.length));
      });

      test('every section can be completed (has a required block or none)', () {
        // Exercises must generate questions answerable inside their range.
        for (final block in blocks.whereType<ExerciseBlock>()) {
          final questions = block.generator.generate(Random(1));
          expect(questions, isNotEmpty);
          for (final q in questions) {
            if (q is NameKeyQuestion) {
              expect(
                q.midi,
                inInclusiveRange(
                  block.generator.firstMidi,
                  block.generator.lastMidi,
                ),
              );
            }
          }
        }
      });
    });
  }
}
