import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

MusicalKey key(String text) => MusicalKey.parse(text);
RomanNumeral rn(String text) => RomanNumeral.parse(text);

void main() {
  group('voiceProgression', () {
    List<List<String>> voiced(String k, String numerals) => [
      for (final chord in voiceProgression(
        Progression.parse(key(k), numerals).chords,
      ))
        [for (final n in chord) '$n'],
    ];

    test('bass C3–B3, right hand from C4, smallest movement', () {
      expect(voiced('C major', 'I IV V I'), [
        ['C3', 'C4', 'E4', 'G4'],
        ['F3', 'C4', 'F4', 'A4'],
        ['G3', 'D4', 'G4', 'B4'],
        // The leading tone B rises to C, D to E; G stays.
        ['C3', 'E4', 'G4', 'C5'],
      ]);
    });

    test('inversions put the right note in the bass', () {
      final v = voiced('C major', 'I V6 I');
      expect(v[1].first, 'B3');
    });

    test('keeps the key\'s spelling', () {
      final v = voiced('F# major', 'I V7 I');
      expect(v[1], containsAll(['C#3', 'E#4']));
      final m = voiced('G# minor', 'i vii°7 i');
      expect(m[1].first, 'F##3');
    });

    test('every chord of every progression fits C3 up to C6', () {
      for (final tonic in ['C', 'C#', 'Db', 'F#', 'Gb', 'B', 'Cb']) {
        for (final mode in ['major', 'minor']) {
          final k = key('$tonic $mode');
          final all = [...k.triads, ...k.sevenths];
          for (final chord in voiceProgression([
            for (final n in all) k.chord(n),
          ])) {
            for (final note in chord) {
              expect(note.midi, inInclusiveRange(48, 83), reason: k.name);
            }
          }
        }
      }
    });
  });

  group('explanations', () {
    test('numerals', () {
      expect(
        explainNumeral(rn('vi'), key('G major')),
        'Em (E G B) is a minor triad on E, the 6th degree of G major. Its '
        'numeral is VI, lower case for a minor 3rd: vi.',
      );
      expect(
        explainNumeral(rn('vii°'), key('C major')),
        'B° (B D F) is a diminished triad on B, the 7th degree of C major. '
        'Its numeral is VII, lower case for a minor 3rd, with ° for '
        'diminished: vii°.',
      );
      expect(
        explainNumeral(rn('V65'), key('C major')),
        contains('In first inversion it gets the figure 65.'),
      );
      expect(
        explainNumeral(rn('V7/V'), key('C major')),
        'D7 (D F♯ A C) is not in C major. It is the dominant (V) of G, which '
        'is V in C major, so it is written V7/V.',
      );
    });

    test('functions name the leading tone of the key', () {
      expect(
        explainFunction(rn('V'), key('A minor')),
        contains('the leading tone, G♯,'),
      );
      expect(
        explainFunction(rn('IV'), key('C major')),
        contains('predominant'),
      );
      expect(explainFunction(rn('vi'), key('C major')), contains('two notes'));
    });

    test('function labels', () {
      expect(functionLabel(rn('I')), 'T');
      expect(functionLabel(rn('ii')), 'PD');
      expect(functionLabel(rn('vii°')), 'D');
      expect(functionLabel(rn('V7/V')), '→ V');
      expect(functionLabel(rn('v')), '');
    });
  });

  group('questions', () {
    test('name the numeral: one right answer, explanation on a wrong one', () {
      final q = NameNumeralQuestion(key('D major'), rn('vii°'));
      expect(q.options, ['I', 'ii', 'iii', 'IV', 'V', 'vi', 'vii°']);
      expect(q.prompt, contains('C♯° (C♯ E G)'));
      expect(q.choose(6).correct, isTrue);
      final wrong = q.choose(4);
      expect(wrong.correct, isFalse);
      expect(wrong.message, startsWith('Not V. C♯° (C♯ E G) is a diminished'));
    });

    test('build the numeral: checked by sound, explained either way', () {
      final q = BuildNumeralQuestion(key('F major'), rn('IV'));
      // B♭ D F, any octave.
      expect(q.check({58, 62, 65}).correct, isTrue);
      expect(q.check({70, 74, 77, 82}).correct, isTrue);
      final wrong = q.check({59, 62, 65}); // B instead of B♭
      expect(wrong.correct, isFalse);
      expect(wrong.message, contains('B♭ (B♭ D F)'));
      expect(wrong.message, contains('Missing: B♭'));
      expect(q.markedKeys, {65});
    });

    test('function: tonic, predominant, dominant', () {
      final q = ChordFunctionQuestion(key('G major'), rn('ii'));
      expect(q.options, ['tonic', 'predominant', 'dominant']);
      expect(q.choose(1).correct, isTrue);
      expect(q.choose(2).message, startsWith('Not dominant.'));
      expect(
        () => ChordFunctionQuestion(key('C major'), rn('V7/V')),
        throwsA(anything),
      );
    });

    test('hear the cadence: plays the voiced phrase', () {
      final q = HearCadenceQuestion(
        Progression.parse(key('C major'), 'I IV V vi'),
      );
      expect(q.answer, Cadence.deceptive);
      expect(q.chordSequence, hasLength(4));
      expect(q.chordSequence.last, [57, 64, 69, 72]); // A3 | E4 A4 C5
      expect(q.hasSound, isTrue);
      expect(q.showKeyboard, isFalse);
      expect(
        q.choose(Cadence.values.indexOf(Cadence.deceptive)).correct,
        isTrue,
      );
      expect(q.choose(0).message, contains('I–IV–V–vi in C major (C–F–G–Am)'));
    });

    test('every default phrase has the cadence it is meant to show', () {
      final cadences = [
        for (final p in HearCadenceExercise.defaultPhrases)
          Progression.parse(key('C major'), p).cadence,
      ];
      for (final c in Cadence.values) {
        expect(cadences.where((x) => x == c), hasLength(2), reason: c.name);
      }
    });

    test('name-the-numeral covers all seven degrees', () {
      const ex = NameNumeralExercise(
        tonics: ['C4'],
        count: 7,
        firstMidi: 60,
        lastMidi: 84,
      );
      final qs = ex.generate(Random(3)).cast<NameNumeralQuestion>();
      expect({for (final q in qs) q.numeral.degree}, {1, 2, 3, 4, 5, 6, 7});
    });
  });

  test('FitsProgression', () {
    const rule = FitsProgression('G4', 'major', 'I V I');
    expect(rule.description, contains('I–V–I (G–D–G)'));
    expect(rule.problemWith([67, 66, 71]), isNull); // G F♯ B
    expect(rule.problemWith([67, 65, 71]), contains('Note 2 (F) is not in D'));
    expect(rule.problemWith([67, 66]), contains('exactly 3'));
  });
}
