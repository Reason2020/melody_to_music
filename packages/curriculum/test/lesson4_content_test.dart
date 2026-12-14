// Musical claims in lesson 4 ("Scales: major and minor"), checked against the
// theory engine.
import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Scale major(String tonic) => Scale(Note.parse(tonic), ScaleType.major);
Scale minor(String tonic) => Scale(Note.parse(tonic), ScaleType.naturalMinor);

List<String> names(Scale s) => [for (final n in s.notes) n.displayName];

void main() {
  final blocks = [for (final s in scalesMajorMinor.sections) ...s.blocks];
  final demos = blocks.whereType<ScaleDemoBlock>().toList();

  test('C major uses only white keys', () {
    expect(demos.first.scales.single.scale, major('C4'));
    expect(major('C4').notes.every((n) => !n.pitchClass.isBlackKey), isTrue);
  });

  test(
    'C major: half steps E–F (3–4) and B–C (7–8); pattern W W H W W W H',
    () {
      final c = major('C4');
      expect(stepPattern(c), 'W W H W W W H');
      expect([c.degree(3), c.degree(4)].map((n) => n.displayName), ['E', 'F']);
      expect([c.degree(7), c.degree(8)].map((n) => n.displayName), ['B', 'C']);
    },
  );

  test('every major scale has the same pattern', () {
    for (final t in ['G4', 'D4', 'F4', 'Bb4', 'Eb4', 'A4']) {
      expect(stepPattern(major(t)), 'W W H W W W H', reason: t);
    }
  });

  test('G major: the 7th note is F♯, one half step below G', () {
    final g = major('G4');
    expect(g.degree(7).displayName, 'F♯');
    expect(g.degree(7).semitonesTo(g.degree(8)), 1);
    expect(names(g).take(6), ['G', 'A', 'B', 'C', 'D', 'E']);
  });

  test('accidentals: G has F♯; D has F♯ and C♯; F has B♭', () {
    List<String> altered(Scale s) => [
      for (final n in s.notes)
        if (n.accidental != Accidental.natural) n.displayName,
    ];
    expect(altered(major('G4')), ['F♯']);
    expect(altered(major('D4')), ['F♯', 'C♯']);
    expect(altered(major('F4')), ['B♭']);
    expect(demos[1].scales.map((r) => r.scale.name), [
      'G major',
      'D major',
      'F major',
    ]);
  });

  test('F major: 3rd note A, 4th note B♭', () {
    expect(major('F4').degree(3).displayName, 'A');
    expect(major('F4').degree(4).displayName, 'B♭');
  });

  test('natural minor pattern is W H W W H W W', () {
    expect(stepPattern(minor('C4')), 'W H W W H W W');
  });

  test('C major vs C minor: same 1, 2, 4, 5; lower 3, 6, 7; minor 3rd', () {
    final maj = major('C4'), min = minor('C4');
    for (final n in [1, 2, 4, 5]) {
      expect(min.degree(n), maj.degree(n));
    }
    for (final n in [3, 6, 7]) {
      expect(min.degree(n).semitonesTo(maj.degree(n)), 1);
      expect(min.degree(n).letter, maj.degree(n).letter);
    }
    expect(ScaleType.naturalMinor.degrees[2], Interval.minorThird);
    expect(ScaleType.major.degrees[2], Interval.majorThird);
  });

  test('A minor is all white keys and the relative minor of C major', () {
    final a = minor('A4');
    expect(names(a), ['A', 'B', 'C', 'D', 'E', 'F', 'G']);
    expect(a.notes.every(major('C4').contains), isTrue);
    expect(demos.last.scales.map((r) => r.scale.name), [
      'C major',
      'A natural minor',
    ]);
  });

  test('the keyboard task targets G major from G4 to G5', () {
    final task = blocks.whereType<KeyboardTaskBlock>().single;
    expect(task.targets, {for (final n in major('G4').ascending()) n.midi});
    expect(noteNames(major('G4')), 'G A B C D E F♯ G');
  });

  test('quiz answers agree with the engine', () {
    final quiz = blocks.whereType<QuizBlock>().single.questions;
    String answer(int i) => quiz[i].options[quiz[i].correctIndex];
    expect(answer(0), stepPattern(major('C4')));
    expect(quiz[0].options[1], stepPattern(minor('C4')));
    expect(answer(1), major('D4').degree(3).displayName);
    expect(Note.parse('F#4').isEnharmonicWith(Note.parse('Gb4')), isTrue);
    expect(major('D4').contains(Note.parse('Gb4')), isFalse);
    expect(major('F4').degree(4).displayName, 'B♭');
    expect(answer(3), 'A minor');
    // Only A minor of the options shares C major's notes.
    for (final t in ['A4', 'C4', 'E4', 'G4']) {
      expect(minor(t).notes.every(major('C4').contains), t == 'A4', reason: t);
    }
  });

  test('the composition uses G major and asks for its one sharp', () {
    final comp = blocks.whereType<CompositionBlock>().single;
    final inScale = comp.rules.whereType<StaysInScale>().single;
    expect(inScale.scale, major('G4'));
    expect(comp.rules.whereType<IncludesNote>().single.noteName, 'F#');
  });
}
