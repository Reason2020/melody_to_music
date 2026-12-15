// Musical claims in lesson 8 ("Minor keys"), checked against the theory engine.
import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

String up(String tonic, ScaleType t) => noteNames(Scale(Note.parse(tonic), t));
String tones(Chord c) => c.tones.map((n) => n.displayName).join(' ');

void main() {
  final blocks = [for (final s in minorKeys.sections) ...s.blocks];
  final diatonic = blocks.whereType<DiatonicChordsBlock>().toList();
  final demos = blocks.whereType<ProgressionDemoBlock>().toList();
  final quiz = blocks.whereType<QuizBlock>().single.questions;
  String answer(int i) => quiz[i].options[quiz[i].correctIndex];
  final a = diatonic.first.key.key;
  RomanNumeral rn(String s) => RomanNumeral.parse(s);

  test('7th to tonic: whole step in natural minor, half step in major and '
      'harmonic minor', () {
    int last(ScaleType t) => t.degrees[6].semitones;
    expect(12 - last(ScaleType.naturalMinor), 2);
    expect(12 - last(ScaleType.major), 1);
    expect(12 - last(ScaleType.harmonicMinor), 1);
  });

  test('harmonic minor only raises the 7th: G → G♯ in A minor', () {
    expect(up('A3', ScaleType.naturalMinor), 'A B C D E F G A');
    expect(up('A3', ScaleType.harmonicMinor), 'A B C D E F G♯ A');
  });

  test('F to G♯ is an augmented 2nd, 3 semitones; F♯ to G♯ a whole step', () {
    final i = Interval.between(Note.parse('F4'), Note.parse('G#4'));
    expect((i.name, i.semitones), ('A2', 3));
    expect(Note.parse('F#4').semitonesTo(Note.parse('G#4')), 2);
  });

  test('melodic minor: E F♯ G♯ A going up, A G F E coming down', () {
    final s = Scale(Note.parse('A3'), ScaleType.melodicMinor);
    expect(noteNames(s), 'A B C D E F♯ G♯ A');
    expect(
      s.descending().take(4).map((n) => n.displayName).join(' '),
      'A G F E',
    );
    expect(ScaleType.jazzMinor.differsDescending, isFalse);
  });

  test('the triads are i ii° III iv V VI vii°; i ii° III iv VI come from '
      'natural minor, V and vii° from the raised 7th', () {
    expect(
      [for (final n in a.triads) n.symbol],
      ['i', 'ii°', 'III', 'iv', 'V', 'VI', 'vii°'],
    );
    for (final n in a.triads) {
      expect(
        a.chord(n).tones.every(a.scale.contains),
        n.degree != 5 && n.degree != 7,
        reason: n.symbol,
      );
    }
    expect(tones(a.chord(rn('V'))), 'E G♯ B');
    expect(tones(a.chord(rn('vii°'))), 'G♯ B D');
    expect(a.chord(rn('VII')).symbol, 'G');
  });

  test('V of C minor is G major with B natural', () {
    final c = diatonic[1].key.key;
    expect(tones(c.chord(rn('V'))), 'G B D');
  });

  test('i–VII–VI–V has the bass A G F E', () {
    final p = demos.first.progressions[2].progression;
    expect(p.symbol, 'i–VII–VI–V');
    expect(p.chords.map((c) => c.bass.displayName), ['A', 'G', 'F', 'E']);
  });

  test('the four cadences in the demo are what the engine finds', () {
    expect([
      for (final r in demos[1].progressions) r.progression.cadence,
    ], Cadence.values);
  });

  test('cadences and functions are explained with minor numerals', () {
    expect(explainCadence(Cadence.plagal, mode: KeyMode.minor), contains('iv'));
    expect(
      explainCadence(Cadence.deceptive, mode: KeyMode.minor),
      contains('VI instead of i:'),
    );
    expect(explainFunction(rn('V'), a), contains('resolve to i '));
  });

  test('vii° is explained as standing on the raised 7th degree', () {
    expect(explainNumeral(rn('vii°'), a), contains('the raised 7th degree'));
    expect(explainNumeral(rn('VI'), a), isNot(contains('raised')));
    expect(
      explainNumeral(rn('vii°'), MusicalKey.parse('C major')),
      isNot(contains('raised')),
    );
  });

  test('the keyboard task is A harmonic minor', () {
    expect(blocks.whereType<KeyboardTaskBlock>().single.targets, {
      for (final n in Scale(
        Note.parse('A4'),
        ScaleType.harmonicMinor,
      ).ascending())
        n.midi,
    });
  });

  test('natural or harmonic by ear: the feedback points to the 7th', () {
    final q = HearScaleQuestion(
      Scale(Note.parse('A3'), ScaleType.harmonicMinor),
      [ScaleType.naturalMinor, ScaleType.harmonicMinor],
    );
    expect(q.choose(1).message, contains('Its 7th note is a major seventh'));
    expect(q.choose(0).message, contains('listen to the 7th note'));
  });

  test('cadence ear training in minor covers every cadence, twice', () {
    final found = [
      for (final p in HearCadenceExercise.minorPhrases)
        Progression.parse(a, p).cadence,
    ];
    for (final c in Cadence.values) {
      expect(found.where((f) => f == c), hasLength(2), reason: c.name);
    }
    final generator = blocks
        .whereType<ExerciseBlock>()
        .firstWhere((b) => b.id == 'hear-minor-cadence')
        .generator;
    for (final q in generator.generate(Random(1)).cast<HearCadenceQuestion>()) {
      expect(q.progression.key.mode, KeyMode.minor);
    }
  });

  test('quiz answers agree with the engine', () {
    expect(answer(0), contains('7th is raised'));
    expect(answer(1), contains('wide step'));
    final v = MusicalKey.parse('D minor').chord(rn('V'));
    expect(answer(2), '${v.symbol} (${tones(v)})');
    expect(answer(3), a.chord(rn('VI')).symbol);
  });

  test('the composition can be completed and needs G♯', () {
    final block = blocks.whereType<CompositionBlock>().single;
    expect(problemsWith([69, 72, 74, 68, 69], block.rules), isEmpty);
    expect(
      problemsWith([69, 72, 74, 71, 69], block.rules).single,
      contains('G♯'),
    );
  });
}
