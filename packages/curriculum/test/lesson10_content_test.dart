// Musical claims in lesson 10 ("Modes"), checked against the theory engine.
import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Scale scale(String tonic, ScaleType t) => Scale(Note.parse(tonic), t);

void main() {
  final blocks = [for (final s in modesLesson.sections) ...s.blocks];
  final demos = blocks.whereType<ScaleDemoBlock>().toList();
  final quiz = blocks.whereType<QuizBlock>().single.questions;
  String answer(int i) => quiz[i].options[quiz[i].correctIndex];

  test('the seven modes are the white keys from C, D, E, F, G, A, B', () {
    final scales = [for (final r in demos.first.scales) r.scale];
    expect(
      [for (final s in scales) s.name],
      [
        'C Ionian',
        'D Dorian',
        'E Phrygian',
        'F Lydian',
        'G Mixolydian',
        'A Aeolian',
        'B Locrian',
      ],
    );
    for (final s in scales) {
      expect(s.notes.every((n) => n.accidental == Accidental.natural), isTrue);
    }
    // The exercise derives the same tonics.
    for (final (i, mode) in ScaleType.modes.indexed) {
      expect(WhiteKeyModeQuestion(mode).scale, scales[i]);
    }
  });

  test('Ionian is major, Aeolian is natural minor', () {
    expect(ScaleType.ionian.degrees, ScaleType.major.degrees);
    expect(ScaleType.aeolian.degrees, ScaleType.naturalMinor.degrees);
  });

  test('C Dorian needs E♭ and B♭', () {
    final black = scale(
      'C4',
      ScaleType.dorian,
    ).notes.where((n) => n.accidental != Accidental.natural);
    expect(black.map((n) => n.displayName), ['E♭', 'B♭']);
  });

  test('the colour of each mode', () {
    expect(
      {for (final m in ScaleType.modes) m.name: modeColour(m)},
      {
        'Ionian': 'no change',
        'Dorian': 'raised 6th',
        'Phrygian': 'lowered 2nd',
        'Lydian': 'raised 4th',
        'Mixolydian': 'lowered 7th',
        'Aeolian': 'no change',
        'Locrian': 'lowered 2nd and 5th',
      },
    );
    for (final m in [
      ScaleType.ionian,
      ScaleType.lydian,
      ScaleType.mixolydian,
    ]) {
      expect(modeReference(m), ScaleType.major);
    }
    // Every alteration is exactly a half step.
    for (final m in ScaleType.modes) {
      expect(modeAlterations(m).every((a) => a.$2.abs() == 1), isTrue);
    }
  });

  test('on C: F♯ in Lydian, B♭ in Mixolydian, A in Dorian, D♭ in Phrygian, D♭ '
      'and G♭ in Locrian', () {
    String explain(ScaleType t) => explainMode(scale('C4', t));
    expect(explain(ScaleType.lydian), contains('F♯ instead of F'));
    expect(explain(ScaleType.mixolydian), contains('B♭ instead of B'));
    expect(explain(ScaleType.dorian), contains('A instead of A♭'));
    expect(explain(ScaleType.phrygian), contains('D♭ instead of D'));
    expect(
      explain(ScaleType.locrian),
      contains('D♭ instead of D and G♭ instead of G'),
    );
    expect(explain(ScaleType.ionian), contains('same notes as C major'));
  });

  test('only Locrian has a diminished tonic triad', () {
    for (final m in ScaleType.modes) {
      final s = scale('C4', m);
      final triad = Chord.identify([s.degree(1), s.degree(3), s.degree(5)])
          .first;
      expect(
        triad.type == ChordType.diminished,
        m == ScaleType.locrian,
        reason: m.name,
      );
    }
  });

  test(
    'from brightest to darkest, each mode lowers one note by a half step',
    () {
      final order = [
        ScaleType.lydian,
        ScaleType.ionian,
        ScaleType.mixolydian,
        ScaleType.dorian,
        ScaleType.aeolian,
        ScaleType.phrygian,
        ScaleType.locrian,
      ];
      for (var i = 1; i < order.length; i++) {
        final changes = [
          for (var d = 0; d < 7; d++)
            order[i].degrees[d].semitones - order[i - 1].degrees[d].semitones,
        ].where((c) => c != 0);
        expect(changes, [-1], reason: order[i].name);
      }
    },
  );

  test('the keyboard task is G Mixolydian', () {
    expect(blocks.whereType<KeyboardTaskBlock>().single.targets, {
      for (final n in scale('G4', ScaleType.mixolydian).ascending()) n.midi,
    });
  });

  test('quiz answers agree with the engine', () {
    expect(answer(0), ScaleType.aeolian.name);
    expect(explainMode(scale('D4', ScaleType.dorian)), contains(answer(1)));
    expect(
      noteNames(scale('C4', ScaleType.lydian)),
      startsWith('C D E F♯ G A B'),
    );
    expect(answer(2), scale('C4', ScaleType.lydian).name);
    expect(answer(3), contains('home'));
  });

  test('hearing a mode: the feedback points to its colour note', () {
    final q = HearScaleQuestion(scale('C4', ScaleType.lydian), [
      ScaleType.lydian,
      ScaleType.dorian,
    ]);
    expect(q.choose(0).message, contains('raised 4th'));
    expect(q.choose(1).message, contains('listen to the 4th note'));
  });

  test('the composition can be completed and needs B', () {
    final block = blocks.whereType<CompositionBlock>().single;
    expect(problemsWith([62, 65, 69, 71, 62], block.rules), isEmpty);
    expect(
      problemsWith([62, 65, 69, 67, 62], block.rules).single,
      contains('B'),
    );
  });
}
