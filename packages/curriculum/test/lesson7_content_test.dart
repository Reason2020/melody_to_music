// Musical claims in lesson 7 ("Key signatures"), and
// the key-signature teaching helpers and exercises.
import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

MusicalKey key(String text) => MusicalKey.parse(text);
Set<String> names(MusicalKey k) => {
  for (final n in k.scale.notes) n.displayName,
};

void main() {
  final blocks = [for (final s in keySignatures.sections) ...s.blocks];
  final scaleDemos = blocks.whereType<ScaleDemoBlock>().toList();
  final quiz = blocks.whereType<QuizBlock>().single.questions;
  String answer(int i) => quiz[i].options[quiz[i].correctIndex];
  List<int> counts(ScaleDemoBlock b) => [
    for (final r in b.scales)
      MusicalKey(r.scale.tonic, KeyMode.major).signatureCount,
  ];

  test('C G D A have 0 1 2 3 sharps; F B♭ E♭ have 1 2 3 flats', () {
    expect(counts(scaleDemos[0]), [0, 1, 2, 3]);
    expect(counts(scaleDemos[1]), [-1, -2, -3]);
  });

  test('D major is F♯ and C♯ and no other accidental', () {
    expect(signatureNotes(key('D major')), 'F♯ C♯');
  });

  test('going up in 5ths adds one sharp and keeps the rest, in the standard '
      'order; down in 5ths adds flats in the reverse order', () {
    expect(signatureNotes(majorKeyWithSignature(7)), 'F♯ C♯ G♯ D♯ A♯ E♯ B♯');
    expect(signatureNotes(majorKeyWithSignature(-7)), 'B♭ E♭ A♭ D♭ G♭ C♭ F♭');
    for (var n = 1; n <= 7; n++) {
      for (final sign in [1, -1]) {
        final k = majorKeyWithSignature(sign * n);
        final before = majorKeyWithSignature(sign * (n - 1));
        expect(k.signatureCount, sign * n);
        expect(k.signature.take(n - 1), before.signature);
        // A perfect 5th apart, going up for sharps.
        final (low, high) = sign > 0 ? (before, k) : (k, before);
        expect(
          low.tonic.transpose(Interval.perfectFifth).displayName,
          high.tonic.displayName,
        );
      }
    }
  });

  test('the last sharp is the 7th note, a half step below the tonic', () {
    for (var n = 1; n <= 7; n++) {
      final k = majorKeyWithSignature(n);
      final seventh = k.scale.degree(7);
      expect(k.signature.last.displayName, seventh.displayName);
      expect(seventh.semitonesTo(k.scale.degree(8)), 1);
      expect(explainSignature(k), contains('half step below the tonic'));
    }
  });

  test('with two or more flats the second-to-last names the key', () {
    for (var n = 2; n <= 7; n++) {
      final k = majorKeyWithSignature(-n);
      expect(
        k.signature[n - 2].displayName,
        k.tonic.displayName,
        reason: k.name,
      );
    }
    expect(signatureNotes(key('Eb major')), 'B♭ E♭ A♭');
  });

  group('circle of fifths', () {
    test('twelve different-sounding keys, each a 5th above the last, and back '
        'to the start', () {
      expect(circleOfFifths, hasLength(12));
      final pcs = [
        for (final p in circleOfFifths) p.key.tonic.pitchClass.value,
      ];
      expect(pcs.toSet(), hasLength(12));
      for (var i = 0; i < 12; i++) {
        expect((pcs[i] + 7) % 12, pcs[(i + 1) % 12]);
      }
    });

    test('covers all 15 key signatures; pairs sound the same', () {
      final all = [
        for (final p in circleOfFifths) ...[p.key, ?p.enharmonic],
      ];
      expect(
        {for (final k in all) k.signatureCount},
        {for (var i = -7; i <= 7; i++) i},
      );
      for (final p in circleOfFifths) {
        if (p.enharmonic case final e?) {
          expect(e.tonic.pitchClass, p.key.tonic.pitchClass);
        }
      }
    });

    test('F♯ (6 sharps) and G♭ (6 flats) meet at the bottom', () {
      final bottom = circleOfFifths[6];
      expect(bottom.majorLabel, 'F♯/G♭');
      expect(bottom.minorLabel, 'D♯m/E♭m');
      expect(bottom.key.signatureCount, 6);
      expect(bottom.enharmonic!.signatureCount, -6);
      expect(circleOfFifths.first.majorLabel, 'C');
      expect(circleOfFifths.first.minorLabel, 'Am');
    });

    test('neighbours share six of seven notes; C and G differ in F/F♯', () {
      for (var n = -7; n < 7; n++) {
        final a = names(majorKeyWithSignature(n));
        final b = names(majorKeyWithSignature(n + 1));
        expect(a.intersection(b), hasLength(6));
      }
      expect(names(key('C major')).difference(names(key('G major'))), {'F'});
      expect(names(key('G major')).difference(names(key('C major'))), {'F♯'});
    });

    test('the neighbours of C are the roots of its IV and V', () {
      final c = key('C major');
      expect(
        circleOfFifths.last.majorLabel,
        c.chord(RomanNumeral.parse('IV')).root.displayName,
      );
      expect(
        circleOfFifths[1].majorLabel,
        c.chord(RomanNumeral.parse('V')).root.displayName,
      );
    });
  });

  test('the relative minor is on the 6th note and shares every note; the '
      'parallel minor does not', () {
    for (var n = -7; n <= 7; n++) {
      final k = majorKeyWithSignature(n);
      expect(k.relative.tonic.displayName, k.scale.degree(6).displayName);
      expect(names(k.relative), names(k));
      expect(k.relative.signatureCount, n);
    }
    expect(key('C major').relative.name, 'A minor');
    expect(key('G major').relative.name, 'E minor');
    expect(key('C minor').signatureCount, -3);
    expect(explainSignature(key('E minor')), contains('G major'));
  });

  test('the keyboard task is D major', () {
    expect(blocks.whereType<KeyboardTaskBlock>().single.targets, {
      for (final n in key('D major').scale.ascending()) n.midi,
    });
  });

  test('quiz answers agree with the engine', () {
    expect(answer(0), key('G major').signature.single.displayName);
    expect(signatureNotes(key(answer(1).replaceAll('♭', 'b'))), 'B♭ E♭ A♭ D♭');
    expect(answer(2), contains('perfect 5th'));
    expect(answer(3), key('F major').relative.name);
    expect(key('F minor').signatureCount, -4);
  });

  test('questions: wrong answers name the chosen key and explain', () {
    final q = KeyFromSignatureQuestion(key('D major'), [
      key('G major'),
      key('D major'),
    ]);
    expect(q.prompt, 'Which major key has 2 sharps: F♯ C♯?');
    expect(q.choose(1).correct, isTrue);
    final wrong = q.choose(0);
    expect(wrong.correct, isFalse);
    expect(wrong.message, contains('G major, which has 1 sharp'));

    final r = RelativeMinorQuestion(key('G major'), [
      key('G minor'),
      key('G major').relative,
    ]);
    expect(r.choose(1).correct, isTrue);
    expect(r.choose(0).message, contains('parallel minor'));
  });

  test('signature questions always offer four options', () {
    for (final generator in [
      const SignatureSizeExercise(signatures: [-7, -6, 0, 6, 7]),
      const KeyFromSignatureExercise(signatures: [-7, -6, 0, 6, 7]),
      const RelativeMinorExercise(),
    ]) {
      for (var seed = 0; seed < 20; seed++) {
        for (final q in generator.generate(Random(seed))) {
          expect((q as ChoiceQuestion).options.toSet(), hasLength(4));
        }
      }
    }
  });
}
