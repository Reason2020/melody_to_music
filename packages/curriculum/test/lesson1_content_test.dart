// Musical facts stated in lesson 1, checked against the theory engine rather
// than trusted.
import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

void main() {
  final blocks = [for (final s in keyboardAndAlphabet.sections) ...s.blocks];

  test('the Cs marked in the demo are really Cs', () {
    final demo = blocks.whereType<KeyboardDemoBlock>().single;
    for (final midi in demo.highlighted) {
      expect(Note.fromMidi(midi).letter, NoteLetter.c);
    }
  });

  test('the listening example is the white keys from C4 to C5', () {
    final listen = blocks.whereType<ListenBlock>().single;
    expect(listen.notes.map((m) => Note.fromMidi(m).toString()), [
      'C4',
      'D4',
      'E4',
      'F4',
      'G4',
      'A4',
      'B4',
      'C5',
    ]);
  });

  test('task targets are every C and every F of the keyboard shown', () {
    final tasks = blocks.whereType<KeyboardTaskBlock>().toList();
    Set<int> all(NoteLetter letter, KeyboardTaskBlock t) => {
      for (var m = t.firstMidi; m <= t.lastMidi; m++)
        if (Note.fromMidi(m) == Note.natural(letter, Note.fromMidi(m).octave))
          m,
    };
    expect(tasks[0].targets, all(NoteLetter.c, tasks[0]));
    expect(tasks[1].targets, all(NoteLetter.f, tasks[1]));
  });

  test('"C is just left of a group of two black keys" holds on every C', () {
    for (var c = 24; c <= 96; c += 12) {
      // C, then black, white, black, then E–F with no black key.
      expect(PitchClass(c + 1).isBlackKey, isTrue);
      expect(PitchClass(c + 3).isBlackKey, isTrue);
      expect(PitchClass(c + 5).isBlackKey, isFalse); // F, not a third black key
      expect(PitchClass(c - 1).isBlackKey, isFalse); // B before C
    }
  });

  test('"F is just left of a group of three black keys" holds on every F', () {
    for (var f = 29; f <= 101; f += 12) {
      expect(
        [f + 1, f + 3, f + 5].every((m) => PitchClass(m).isBlackKey),
        isTrue,
      );
      expect(PitchClass(f + 7).isBlackKey, isFalse); // B
    }
  });

  test('every landmark hint matches the keyboard', () {
    // Black-key neighbours of each white key's pitch class within an octave.
    bool blackLeft(int pc) => PitchClass(pc - 1).isBlackKey;
    bool blackRight(int pc) => PitchClass(pc + 1).isBlackKey;
    // C/F: no black key on the left; E/B: none on the right; D/G/A: both.
    expect([blackLeft(0), blackRight(0)], [false, true]); // C
    expect([blackLeft(2), blackRight(2)], [true, true]); // D
    expect([blackLeft(4), blackRight(4)], [true, false]); // E
    expect([blackLeft(5), blackRight(5)], [false, true]); // F
    expect([blackLeft(7), blackRight(7)], [true, true]); // G
    expect([blackLeft(9), blackRight(9)], [true, true]); // A
    expect([blackLeft(11), blackRight(11)], [true, false]); // B
    for (final letter in NoteLetter.values) {
      expect(landmarkFor(letter), startsWith(letter.symbol));
    }
  });

  test('quiz answers agree with the engine', () {
    final quiz = blocks.whereType<QuizBlock>().single.questions;
    expect(
      quiz[0].options[quiz[0].correctIndex],
      '${NoteLetter.values.length}',
    );
    expect(NoteLetter.g.shift(1), NoteLetter.a);
    expect(quiz[1].options[quiz[1].correctIndex], NoteLetter.a.symbol);
    // E–F: adjacent white keys, one semitone apart.
    expect(Note.parse('E4').semitonesTo(Note.parse('F4')), 1);
    expect(quiz[3].options[quiz[3].correctIndex], 'E and F');
  });
}
