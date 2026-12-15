// Musical claims in lesson 6 ("Chords in a key"), checked against the theory
// engine.
import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

MusicalKey key(String text) => MusicalKey.parse(text);
List<String> symbols(MusicalKey k, Iterable<RomanNumeral> numerals) => [
  for (final n in numerals) k.chord(n).symbol,
];

void main() {
  final blocks = [for (final s in chordsInAKey.sections) ...s.blocks];
  final diatonic = blocks.whereType<DiatonicChordsBlock>().toList();
  final demos = blocks.whereType<ProgressionDemoBlock>().toList();
  final quiz = blocks.whereType<QuizBlock>().single.questions;
  final c = key('C major');

  test('the triads of C major use only white keys: C E G … B D F', () {
    final chords = [for (final n in c.triads) c.chord(n)];
    expect(
      [for (final ch in chords) ch.tones.map((t) => t.displayName).join(' ')],
      ['C E G', 'D F A', 'E G B', 'F A C', 'G B D', 'A C E', 'B D F'],
    );
    expect(
      chords.expand((ch) => ch.notes).every((n) => !n.pitchClass.isBlackKey),
      isTrue,
    );
    expect(diatonic.first.key.key, c);
  });

  test('I ii iii IV V vi vii° = C Dm Em F G Am B°', () {
    expect(
      [for (final n in c.triads) n.symbol],
      ['I', 'ii', 'iii', 'IV', 'V', 'vi', 'vii°'],
    );
    expect(symbols(c, c.triads), ['C', 'Dm', 'Em', 'F', 'G', 'Am', 'B°']);
  });

  test('the numeral is the degree of the root; case shows the quality', () {
    for (final (i, n) in c.triads.indexed) {
      expect(c.scale.degreeOf(c.chord(n).root), i + 1);
      expect(n.degree, i + 1);
      final type = c.chord(n).type;
      expect(n.isUpperCase, type == ChordType.major);
      expect(n.numeral.endsWith('°'), type == ChordType.diminished);
    }
  });

  test('every major key has the pattern major minor minor major major minor '
      'diminished', () {
    const pattern = [
      'major',
      'minor',
      'minor',
      'major',
      'major',
      'minor',
      'diminished',
    ];
    for (final tonic in [
      'C',
      'G',
      'D',
      'A',
      'E',
      'B',
      'F#',
      'C#',
      'F',
      'Bb',
      'Eb',
      'Ab',
      'Db',
      'Gb',
      'Cb',
    ]) {
      final k = key('$tonic major');
      expect([for (final n in k.triads) k.chord(n).type.id], pattern);
    }
  });

  test('G major: I is G, ii is Am, vii° is F♯°', () {
    final g = diatonic[1].key.key;
    expect(g, key('G major'));
    final s = symbols(g, g.triads);
    expect([s[0], s[1], s[6]], ['G', 'Am', 'F♯°']);
    expect(g.scale.notes.map((n) => n.displayName), contains('F♯'));
  });

  test('I–IV–V is C–F–G in C major and G–C–D in G major', () {
    expect(Progression.parse(c, 'I IV V').chordSymbols, 'C–F–G');
    expect(Progression.parse(key('G major'), 'I IV V').chordSymbols, 'G–C–D');
  });

  test('functions: I tonic; vi and iii share two notes with I', () {
    expect(
      HarmonicFunction.of(RomanNumeral.parse('I')),
      HarmonicFunction.tonic,
    );
    final tonic = c.chord(RomanNumeral.parse('I')).pitchClasses;
    for (final n in ['vi', 'iii']) {
      final numeral = RomanNumeral.parse(n);
      expect(HarmonicFunction.of(numeral), HarmonicFunction.tonic);
      expect(c.chord(numeral).pitchClasses.intersection(tonic), hasLength(2));
    }
  });

  test('IV and ii are predominant; V and vii° dominant, with the leading '
      'tone B a half step below C', () {
    for (final n in ['IV', 'ii']) {
      expect(
        HarmonicFunction.of(RomanNumeral.parse(n)),
        HarmonicFunction.predominant,
      );
    }
    final b = Note.parse('B4');
    expect(c.scale.degreeName(7), 'leading tone');
    expect(b.semitonesTo(Note.parse('C5')), 1);
    for (final n in ['V', 'vii°']) {
      final numeral = RomanNumeral.parse(n);
      expect(HarmonicFunction.of(numeral), HarmonicFunction.dominant);
      expect(c.chord(numeral).toneIndexOf(b), isNotNull);
    }
  });

  test('I–IV–V–I goes T → PD → D → T', () {
    expect(
      [
        for (final n in Progression.parse(c, 'I IV V I').numerals)
          HarmonicFunction.of(n),
      ],
      [
        HarmonicFunction.tonic,
        HarmonicFunction.predominant,
        HarmonicFunction.dominant,
        HarmonicFunction.tonic,
      ],
    );
    expect(
      [for (final r in demos.first.progressions) r.progression.symbol],
      ['I–IV–V–I', 'I–vi–IV–V', 'I–V–vi–IV', 'ii7–V7–I'],
    );
  });

  test('V7 is G B D F: F falls a half step to E, B rises a half step to C', () {
    final v7 = c.chord(RomanNumeral.parse('V7'));
    expect(v7.tones.map((n) => n.displayName), ['G', 'B', 'D', 'F']);
    expect(v7.type, ChordType.dominantSeventh);
    expect(Note.parse('E4').semitonesTo(Note.parse('F4')), 1);
    expect(Note.parse('B4').semitonesTo(Note.parse('C5')), 1);
  });

  test('the four cadences in the demo are what the engine finds', () {
    final cadences = demos[1].progressions;
    expect([for (final r in cadences) r.progression.cadence], Cadence.values);
    expect(
      Cadence.of([RomanNumeral.parse('V'), RomanNumeral.parse('I')]),
      Cadence.authentic,
    );
    expect(
      Cadence.of([RomanNumeral.parse('IV'), RomanNumeral.parse('I')]),
      Cadence.plagal,
    );
    expect(
      Cadence.of([RomanNumeral.parse('V'), RomanNumeral.parse('vi')]),
      Cadence.deceptive,
    );
    expect(
      Cadence.of([RomanNumeral.parse('I'), RomanNumeral.parse('V')]),
      Cadence.half,
    );
  });

  test('A minor: i, iv; V is E G♯ B and vii° G♯ B D (harmonic minor)', () {
    final a = diatonic.last.key.key;
    expect(a.mode, KeyMode.minor);
    expect(symbols(a, a.triads), ['Am', 'B°', 'C', 'Dm', 'E', 'F', 'G♯°']);
    final v = a.chord(RomanNumeral.parse('V'));
    expect(v.tones.map((n) => n.displayName), ['E', 'G♯', 'B']);
    final vii = a.chord(RomanNumeral.parse('vii°'));
    expect(vii.tones.map((n) => n.displayName), ['G♯', 'B', 'D']);
    expect(
      Scale(a.tonic, ScaleType.harmonicMinor).contains(Note.parse('G#4')),
      isTrue,
    );
    expect(
      demos.last.progressions.single.progression.cadence,
      Cadence.authentic,
    );
  });

  test('quiz answers agree with the engine', () {
    // I, IV, V are the major triads.
    expect(
      [
        for (final n in c.triads)
          if (c.chord(n).type == ChordType.major) n.symbol,
      ],
      ['I', 'IV', 'V'],
    );
    expect(quiz[0].options[quiz[0].correctIndex], 'I, IV and V');
    // ii in G major is Am (A C E).
    final ii = key('G major').chord(RomanNumeral.parse('ii'));
    expect(
      '${ii.symbol} (${ii.tones.map((n) => n.displayName).join(' ')})',
      quiz[1].options[quiz[1].correctIndex],
    );
    // vii° is diminished: two minor 3rds.
    expect(c.chord(RomanNumeral.parse('vii°')).type, ChordType.diminished);
    // V → vi is deceptive.
    expect(
      quiz[4].options[quiz[4].correctIndex],
      Cadence.deceptive.name.split(' ').first,
    );
    // A natural minor has G, a whole step below A; v (E G B) is also in it.
    final a = key('A minor');
    expect(a.scale.degree(7).displayName, 'G');
    expect(Note.parse('G4').semitonesTo(Note.parse('A4')), 2);
    expect(a.diatonicNumerals, contains(RomanNumeral.parse('v')));
    expect(a.scale.contains(Note.parse('G#4')), isFalse);
  });

  test(
    'the composition can be completed: one chord tone per chord, ends on C',
    () {
      final block = blocks.whereType<CompositionBlock>().single;
      // C (I) A (vi) F (IV) G (V) C (I).
      const melody = [72, 69, 65, 67, 72];
      expect(problemsWith(melody, block.rules), isEmpty);
      expect(block.backing!.progression.cadence, Cadence.authentic);
      // A note outside its chord is explained.
      expect(
        problemsWith([72, 71, 65, 67, 72], block.rules).single,
        contains('Am'),
      );
      expect(
        problemsWith([72, 69, 65], block.rules),
        contains(contains('exactly 5')),
      );
    },
  );

  test('cadence ear training uses each cadence', () {
    final ex = blocks
        .whereType<ExerciseBlock>()
        .firstWhere((b) => b.id == 'hear-cadence')
        .generator;
    final found = {
      for (var seed = 0; seed < 5; seed++)
        for (final q in ex.generate(Random(seed)).cast<HearCadenceQuestion>())
          q.answer,
    };
    expect(found, Cadence.values.toSet());
  });
}
