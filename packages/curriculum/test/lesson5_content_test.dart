// Musical claims in lesson 5 ("Chords: triads"), checked against the theory
// engine.
import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Chord chord(String root, ChordType type, {int inversion = 0}) =>
    Chord(Note.parse(root), type, inversion: inversion);

List<String> names(Chord c) => [for (final n in c.notes) n.displayName];

Interval between(Note a, Note b) => Interval.between(a, b);

void main() {
  final blocks = [for (final s in chordsTriads.sections) ...s.blocks];
  final demos = blocks.whereType<ChordDemoBlock>().toList();
  final quiz = blocks.whereType<QuizBlock>().single.questions;

  test('C major is C E G: root, 3rd, 5th, skipping a letter each time', () {
    final c = chord('C4', ChordType.major);
    expect(names(c), ['C', 'E', 'G']);
    expect(
      [for (var i = 0; i < 3; i++) c.type.toneName(i)],
      ['root', 'third', 'fifth'],
    );
    expect(c.notes.every((n) => !n.pitchClass.isBlackKey), isTrue);
    expect(demos.first.chords.single.chord, c);
  });

  test(
    'C–E is a major 3rd (4), E–G a minor 3rd (3), C–G a perfect 5th (7)',
    () {
      final [root, third, fifth] = chord('C4', ChordType.major).tones;
      expect(between(root, third), Interval.majorThird);
      expect(between(root, third).semitones, 4);
      expect(between(third, fifth), Interval.minorThird);
      expect(between(third, fifth).semitones, 3);
      expect(between(root, fifth), Interval.perfectFifth);
      expect(between(root, fifth).semitones, 7);
    },
  );

  test('the four triads as stacked thirds', () {
    List<Interval> stack(ChordType t) {
      final tones = chord('C4', t).tones;
      return [between(tones[0], tones[1]), between(tones[1], tones[2])];
    }

    const m3 = Interval.minorThird, maj3 = Interval.majorThird;
    expect(stack(ChordType.major), [maj3, m3]);
    expect(stack(ChordType.minor), [m3, maj3]);
    expect(stack(ChordType.diminished), [m3, m3]);
    expect(stack(ChordType.augmented), [maj3, maj3]);
    expect(
      [for (final r in demos[1].chords) r.chord.symbol],
      ['C', 'Cm', 'C°', 'C+'],
    );
  });

  test('C minor lowers only the 3rd (E♭); C° lowers the 5th, C+ raises it', () {
    final maj = chord('C4', ChordType.major);
    final min = chord('C4', ChordType.minor);
    expect(min.tones[1].displayName, 'E♭');
    expect(min.tones[1].semitonesTo(maj.tones[1]), 1);
    expect(min.tones[0], maj.tones[0]);
    expect(min.tones[2], maj.tones[2]);
    expect(chord('C4', ChordType.diminished).tones[2].displayName, 'G♭');
    expect(chord('C4', ChordType.augmented).tones[2].displayName, 'G♯');
  });

  test('E major: letters E G B; the 3rd is G♯ (a major 3rd, 4 semitones)', () {
    final e = chord('E4', ChordType.major);
    expect([for (final n in e.tones) n.letter.symbol], ['E', 'G', 'B']);
    expect(e.tones[1].displayName, 'G♯');
    expect(e.intervals[1].semitones, 4);
    // A♭ is the same key but is not the 3rd.
    expect(e.toneIndexOf(Note.parse('Ab4')), isNull);
    expect(
      e.soundsLike([Note.parse('E4'), Note.parse('Ab4'), Note.parse('B4')]),
      isTrue,
    );
  });

  test('D major has F♯, E major G♯; B♭ major is B♭ D F', () {
    expect(names(chord('D4', ChordType.major)), ['D', 'F♯', 'A']);
    expect(names(chord('E4', ChordType.major)), ['E', 'G♯', 'B']);
    expect(names(chord('Bb4', ChordType.major)), ['B♭', 'D', 'F']);
    expect(
      [for (final r in demos[2].chords) r.chord.symbol],
      ['D', 'E', 'A', 'B♭'],
    );
    // "Every major triad has the same thirds."
    for (final r in demos[2].chords) {
      final t = r.chord.tones;
      expect(between(t[0], t[1]), Interval.majorThird);
      expect(between(t[1], t[2]), Interval.minorThird);
    }
  });

  test('white keys only: C F G major, D E A minor, B diminished, no '
      'augmented', () {
    final found = <String, List<String>>{};
    for (final letter in NoteLetter.values) {
      for (final type in ChordType.triads) {
        final c = Chord(Note.natural(letter, 4), type);
        if (c.tones.every((n) => n.accidental == Accidental.natural)) {
          (found[type.id] ??= []).add(c.symbol);
        }
      }
    }
    expect(found, {
      'major': ['C', 'F', 'G'],
      'minor': ['Dm', 'Em', 'Am'],
      'diminished': ['B°'],
    });
  });

  test('symbols: C, Cm, C°, C+, and C/E for C with E in the bass', () {
    expect(
      [for (final t in ChordType.triads) chord('C4', t).symbol],
      ['C', 'Cm', 'C°', 'C+'],
    );
    expect(chord('C4', ChordType.major, inversion: 1).symbol, 'C/E');
  });

  test('inversions of C major: same notes, different bass', () {
    final inversions = [for (final r in demos[3].chords) r.chord];
    expect(
      [for (final c in inversions) names(c)],
      [
        ['C', 'E', 'G'],
        ['E', 'G', 'C'],
        ['G', 'C', 'E'],
      ],
    );
    expect(
      [for (final c in inversions) c.inversionName],
      ['root position', 'first inversion', 'second inversion'],
    );
    expect([for (final c in inversions) c.bass.displayName], ['C', 'E', 'G']);
  });

  test('first inversion E G C: G–C is a 4th; stacked in thirds, C is the '
      'root', () {
    final first = chord('C4', ChordType.major, inversion: 1);
    expect(between(first.notes[1], first.notes[2]), Interval.perfectFourth);
    expect(Chord.identify(first.notes).single.root.displayName, 'C');
  });

  test('G7 is G B D F; F is a minor 7th above G', () {
    final g7 = chord('G4', ChordType.dominantSeventh);
    expect(names(g7), ['G', 'B', 'D', 'F']);
    expect(g7.symbol, 'G7');
    expect(between(g7.root, g7.tones[3]), Interval.minorSeventh);
    expect(g7.tones.take(3), chord('G4', ChordType.major).tones);
    expect([for (final r in demos[4].chords) r.chord.symbol], ['G', 'G7']);
  });

  group('quiz answers', () {
    test('C major triad is C E G', () {
      expect(
        quiz[0].options[quiz[0].correctIndex],
        names(chord('C4', ChordType.major)).join(' '),
      );
    });

    test('minor = minor 3rd + major 3rd', () {
      final t = chord('A4', ChordType.minor).tones;
      expect(between(t[0], t[1]).fullName, 'minor third');
      expect(between(t[1], t[2]).fullName, 'major third');
      expect(quiz[1].options[quiz[1].correctIndex], 'minor 3rd + major 3rd');
    });

    test('the 3rd of E major is G♯', () {
      expect(
        quiz[2].options[quiz[2].correctIndex],
        chord('E4', ChordType.major).tones[1].displayName,
      );
    });

    test('E G C is C major in first inversion', () {
      final found = Chord.identify([
        for (final n in ['E4', 'G4', 'C5']) Note.parse(n),
      ]).single;
      expect(found.name, 'C major triad');
      expect(quiz[3].options[quiz[3].correctIndex], found.inversionName);
    });

    test('Am is A minor: A C E', () {
      final am = chord('A4', ChordType.minor);
      expect(am.symbol, 'Am');
      expect(names(am), ['A', 'C', 'E']);
      expect(quiz[4].options[quiz[4].correctIndex], 'A minor triad');
    });
  });

  test('composition: F major is F A C', () {
    final rules = blocks.whereType<CompositionBlock>().single.rules;
    final inChord = rules.whereType<StaysInChord>().single;
    expect(names(inChord.chord), ['F', 'A', 'C']);
    // A melody that meets every rule exists in the keyboard range.
    expect(problemsWith([65, 69, 72, 69, 65], rules), isEmpty);
  });
}
