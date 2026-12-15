// Musical claims in lesson 9 ("Seventh chords"), checked against the engine.
import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

String tones(Chord c) => c.tones.map((n) => n.displayName).join(' ');

void main() {
  final blocks = [for (final s in seventhChords.sections) ...s.blocks];
  final quiz = blocks.whereType<QuizBlock>().single.questions;
  String answer(int i) => quiz[i].options[quiz[i].correctIndex];
  final c = MusicalKey.parse('C major');
  Chord inC(String n) => c.chord(RomanNumeral.parse(n));

  test('each seventh chord is the triad and 7th the lesson says', () {
    final chords = [
      for (final r in blocks.whereType<ChordDemoBlock>().single.chords) r.chord,
    ];
    final expected = {
      'Cmaj7': (ChordType.major, 'M7'),
      'C7': (ChordType.major, 'm7'),
      'Cm7': (ChordType.minor, 'm7'),
      'Cø7': (ChordType.diminished, 'm7'),
      'C°7': (ChordType.diminished, 'd7'),
    };
    expect([for (final ch in chords) ch.symbol], expected.keys);
    for (final ch in chords) {
      final (triad, seventh) = expected[ch.symbol]!;
      expect(ch.intervals.take(3), triad.intervals);
      expect(ch.intervals[3].name, seventh);
    }
  });

  test('C7 has B♭, Cmaj7 has B, C°7 has B𝄫 (the same key as A)', () {
    final root = Note.parse('C4');
    Note top(ChordType t) => Chord(root, t).tones.last;
    expect(top(ChordType.dominantSeventh).displayName, 'B♭');
    expect(top(ChordType.majorSeventh).displayName, 'B');
    expect(top(ChordType.diminishedSeventh).displayName, 'B𝄫');
    expect(
      top(ChordType.diminishedSeventh).pitchClass,
      Note.parse('A4').pitchClass,
    );
  });

  test('in a major key I and IV are maj7, ii iii vi m7, vii ø7, only V is a '
      'dominant seventh', () {
    expect(
      [for (final n in c.sevenths) c.chord(n).type],
      [
        ChordType.majorSeventh,
        ChordType.minorSeventh,
        ChordType.minorSeventh,
        ChordType.majorSeventh,
        ChordType.dominantSeventh,
        ChordType.minorSeventh,
        ChordType.halfDiminishedSeventh,
      ],
    );
    expect(c.sevenths.first.symbol, 'IM7');
  });

  test(
    'G7 has the tritone B–F; B rises and F falls a half step to C and E',
    () {
      expect(tones(inC('V7')), 'G B D F');
      expect(Interval.between(Note.parse('B4'), Note.parse('F5')).semitones, 6);
      expect(Note.parse('B4').semitonesTo(Note.parse('C5')), 1);
      expect(Note.parse('F5').semitonesTo(Note.parse('E5')), -1);
      expect(inC('I').tones.take(2).map((n) => n.displayName), ['C', 'E']);
    },
  );

  test('in ii7–V7–I the 7ths fall by step: C to B, then F to E', () {
    for (final (from, to) in [('ii7', 'V7'), ('V7', 'I')]) {
      final seventh = inC(from).tones[3];
      final below = seventh.transpose(Interval.parse('m2'), descending: true);
      expect(inC(to).toneIndexOf(below), 1, reason: 'the 3rd of $to');
    }
    expect(tones(inC('ii7')), 'D F A C');
  });

  test('applied dominants: V7/V = D7, V7/IV = C7, V7/vi = E7, each with a '
      'note from outside the key', () {
    expect(inC('V7/V').symbol, 'D7');
    expect(tones(inC('V7/V')), 'D F♯ A C');
    expect(inC('V7/IV').symbol, 'C7');
    expect(inC('V7/vi').symbol, 'E7');
    for (final n in ['V7/V', 'V7/IV', 'V7/vi']) {
      expect(inC(n).tones.every(c.scale.contains), isFalse);
    }
    expect(MusicalKey.parse('G major').scale.degree(7).displayName, 'F♯');
  });

  test('seventh chords by ear: the feedback gives the 3rd and the 7th', () {
    final q = HearChordQuestion(
      Chord(Note.parse('C4'), ChordType.dominantSeventh),
      [ChordType.majorSeventh, ChordType.dominantSeventh],
    );
    expect(q.choose(1).message, contains('its 7th is a minor seventh (10)'));
    expect(q.choose(0).message, contains('the top note'));
  });

  test('quiz answers agree with the engine', () {
    expect(answer(0), 'C7 has B♭, Cmaj7 has B');
    expect(answer(1), 'V');
    expect(answer(2), 'F falls to E');
    expect(answer(3), inC('V7/V').symbol);
  });

  test('the composition can be completed', () {
    final block = blocks.whereType<CompositionBlock>().single;
    expect(problemsWith([72, 69, 65, 71, 72], block.rules), isEmpty);
  });
}
