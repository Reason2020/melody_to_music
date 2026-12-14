import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

void main() {
  test('alterations run from double flat to double sharp', () {
    expect(Accidental.values.map((a) => a.alteration), [-2, -1, 0, 1, 2]);
  });

  test('fromAlteration rejects triple accidentals', () {
    expect(Accidental.fromAlteration(2), Accidental.doubleSharp);
    expect(
      () => Accidental.fromAlteration(3),
      throwsA(isA<SpellingOutOfRangeException>()),
    );
    expect(
      () => Accidental.fromAlteration(-3),
      throwsA(isA<SpellingOutOfRangeException>()),
    );
  });

  test('NoteLetter.shift wraps around the alphabet', () {
    expect(NoteLetter.b.shift(1), NoteLetter.c);
    expect(NoteLetter.c.shift(-1), NoteLetter.b);
    expect(NoteLetter.c.shift(7), NoteLetter.c);
  });

  test('PitchClass normalises and identifies black keys', () {
    expect(PitchClass(-1), PitchClass(11));
    expect(PitchClass(61).value, 1);
    expect(
      [
        for (var i = 0; i < 12; i++)
          if (PitchClass(i).isBlackKey) i,
      ],
      [1, 3, 6, 8, 10],
    );
  });
}
