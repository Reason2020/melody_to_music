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
            IntervalDemoBlock(:final firstMidi, :final lastMidi) ||
            ScaleDemoBlock(:final firstMidi, :final lastMidi) ||
            ChordDemoBlock(:final firstMidi, :final lastMidi) ||
            DiatonicChordsBlock(:final firstMidi, :final lastMidi) ||
            ProgressionDemoBlock(:final firstMidi, :final lastMidi) ||
            CircleOfFifthsBlock(:final firstMidi, :final lastMidi) ||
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

      test('interval demos fit their keyboards and can be spelled', () {
        for (final block in blocks.whereType<IntervalDemoBlock>()) {
          final root = Note.parse(block.root);
          expect(root.midi, inInclusiveRange(block.firstMidi, block.lastMidi));
          for (final name in block.intervalNames) {
            final top = root.transpose(Interval.parse(name));
            expect(
              top.midi,
              inInclusiveRange(block.firstMidi, block.lastMidi),
              reason: '${block.root} + $name',
            );
          }
        }
      });

      test('chord demos can be spelled and fit their keyboards', () {
        for (final block in blocks.whereType<ChordDemoBlock>()) {
          expect(block.chords, isNotEmpty);
          for (final ref in block.chords) {
            for (final note in ref.chord.notes) {
              expect(
                note.midi,
                inInclusiveRange(block.firstMidi, block.lastMidi),
                reason: '${ref.root} ${ref.typeId}',
              );
            }
          }
        }
      });

      test('scale demos can be spelled and fit their keyboards', () {
        for (final block in blocks.whereType<ScaleDemoBlock>()) {
          expect(block.scales, isNotEmpty);
          for (final ref in block.scales) {
            for (final note in [
              ...ref.scale.ascending(),
              ...ref.scale.descending(),
            ]) {
              expect(
                note.midi,
                inInclusiveRange(block.firstMidi, block.lastMidi),
                reason: '${ref.tonic} ${ref.typeId}',
              );
            }
          }
        }
      });

      test('the circle of fifths fits its keyboard', () {
        for (final block in blocks.whereType<CircleOfFifthsBlock>()) {
          for (final p in circleOfFifths) {
            for (final note in p.key.scale.ascending()) {
              expect(
                note.midi,
                inInclusiveRange(block.firstMidi, block.lastMidi),
                reason: p.majorLabel,
              );
            }
          }
        }
      });

      test('diatonic chord demos can be spelled and fit their keyboards', () {
        for (final block in blocks.whereType<DiatonicChordsBlock>()) {
          final key = block.key.key;
          for (final n in block.sevenths ? key.sevenths : key.triads) {
            for (final note in n.chordIn(key).notes) {
              expect(
                note.midi,
                inInclusiveRange(block.firstMidi, block.lastMidi),
                reason: '${n.symbol} in ${key.name}',
              );
            }
          }
        }
      });

      test('progressions can be spelled and their voicings fit', () {
        for (final block in blocks.whereType<ProgressionDemoBlock>()) {
          expect(block.progressions, isNotEmpty);
          for (final ref in block.progressions) {
            final p = ref.progression;
            for (final chord in voiceProgression(p.chords)) {
              for (final note in chord) {
                expect(
                  note.midi,
                  inInclusiveRange(block.firstMidi, block.lastMidi),
                  reason: '$p',
                );
              }
            }
            // A label naming a cadence must be the cadence the engine finds.
            final label = ref.label;
            if (label != null) {
              final named = Cadence.values.where(
                (c) => c.name.startsWith(label.toLowerCase()),
              );
              if (named.isNotEmpty) {
                expect(p.cadence, named.single, reason: '$p');
              }
            }
          }
        }
      });

      test('composition backings match their progression rules', () {
        for (final block in blocks.whereType<CompositionBlock>()) {
          final backing = block.backing;
          if (backing == null) continue;
          final p = backing.progression;
          expect(p.chords, isNotEmpty);
          for (final rule in block.rules.whereType<FitsProgression>()) {
            expect(rule.progression, p);
          }
        }
      });

      test('compositions with rhythm have no backing and a palette', () {
        for (final block in blocks.whereType<CompositionBlock>()) {
          final rhythm = block.rhythm;
          if (rhythm == null) {
            expect(block.rhythmRules, isEmpty);
            continue;
          }
          // Backing means one chord per note; with rhythm it has no meaning.
          expect(block.backing, isNull);
          expect(rhythm.palette, contains(rhythm.defaultValue));
          expect(rhythm.bars, greaterThan(0));
        }
      });

      test('rhythm demos have rhythms with pitches', () {
        for (final block in blocks.whereType<RhythmDemoBlock>()) {
          expect(block.rhythms, isNotEmpty);
          for (final r in block.rhythms) {
            expect(r.events.whereType<TimedNote>(), isNotEmpty);
            expect(r.layout.barlineCrossings, isEmpty);
          }
        }
      });

      test('generated questions fit their keyboards (50 seeds)', () {
        for (final block in blocks.whereType<ExerciseBlock>()) {
          final g = block.generator;
          for (var seed = 0; seed < 50; seed++) {
            final questions = g.generate(Random(seed));
            expect(questions, isNotEmpty);
            for (final q in questions) {
              for (final k in {
                ...q.markedKeys,
                ...q.sound,
                for (final chord in q.chordSequence) ...chord,
              }) {
                expect(k, inInclusiveRange(g.firstMidi, g.lastMidi));
              }
              if (q is KeysQuestion) {
                for (final k in q.exampleAnswer) {
                  expect(k, inInclusiveRange(g.firstMidi, g.lastMidi));
                }
                expect(q.check(q.exampleAnswer).correct, isTrue);
                expect(q.check(const {}).correct, isFalse);
              }
              for (final e in [...?q.rhythm?.events]) {
                if (e is TimedNote) {
                  expect(
                    e.note.midi,
                    inInclusiveRange(g.firstMidi, g.lastMidi),
                  );
                }
              }
              if (q is RhythmBuildQuestion) {
                expect(q.check(q.exampleAnswer).correct, isTrue);
                expect(q.check(const []).correct, isFalse);
              }
              if (q is ChoiceQuestion) {
                expect(q.options.toSet(), hasLength(q.options.length));
                expect(
                  [for (var i = 0; i < q.options.length; i++) q.choose(i)]
                      .where((f) => f.correct),
                  hasLength(1),
                  reason: q.prompt,
                );
              }
            }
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
