import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/keyboard_layout.dart';

void main() {
  // One octave C4–C5 on a 800×200 area: 8 white keys of 100 px.
  final layout = KeyboardLayout(
    firstMidi: 60,
    lastMidi: 72,
    size: const Size(800, 200),
  );

  test('one octave has 8 white and 5 black keys', () {
    expect(layout.whiteKeys.map((k) => k.midi), [
      60,
      62,
      64,
      65,
      67,
      69,
      71,
      72,
    ]);
    expect(layout.blackKeys.map((k) => k.midi), [61, 63, 66, 68, 70]);
  });

  test('black keys sit on the boundary between their white neighbours', () {
    // C#4 between C (0–100) and D (100–200); F#4 between F and G (400).
    expect(layout.geometryOf(61).rect.center.dx, 100);
    expect(layout.geometryOf(66).rect.center.dx, 400);
    // There is no black key at the E–F boundary (300) or B–C (700).
    for (final black in layout.blackKeys) {
      expect(black.rect.contains(const Offset(300, 10)), isFalse);
      expect(black.rect.contains(const Offset(700, 10)), isFalse);
    }
  });

  test('black keys are narrower and shorter than white keys', () {
    final black = layout.geometryOf(61).rect;
    expect(black.width, lessThan(100));
    expect(black.height, lessThan(200));
  });

  test('hit-testing: black keys win where they overlap white keys', () {
    expect(layout.keyAt(const Offset(100, 20)), 61); // on C#
    expect(layout.keyAt(const Offset(99, 190)), 60); // below C#, left half: C
    expect(
      layout.keyAt(const Offset(100, 190)),
      62,
    ); // a boundary belongs to the right key
    expect(layout.keyAt(const Offset(150, 190)), 62); // D
    expect(
      layout.keyAt(const Offset(290, 20)),
      64,
    ); // top of E: no black key there
    expect(layout.keyAt(const Offset(310, 20)), 65); // top of F
    expect(layout.keyAt(const Offset(799, 20)), 72); // last C
  });

  test('points outside the keyboard hit nothing', () {
    expect(layout.keyAt(const Offset(-1, 10)), isNull);
    expect(layout.keyAt(const Offset(10, 201)), isNull);
  });

  test('rejects ranges that start or end on a black key', () {
    expect(
      () => KeyboardLayout(firstMidi: 61, lastMidi: 72, size: const Size(1, 1)),
      throwsArgumentError,
    );
    expect(
      () => KeyboardLayout(firstMidi: 60, lastMidi: 70, size: const Size(1, 1)),
      throwsArgumentError,
    );
  });

  group('slide hysteresis', () {
    test('margin is 15% of a white key', () {
      expect(layout.slideHysteresis, 15);
    });

    test('a finger on D stays on D just past the D–E edge', () {
      // D is 100–200, E is 200–300 (no black key between them low down).
      expect(layout.stillOn(62, const Offset(210, 190)), isTrue);
      expect(layout.stillOn(62, const Offset(216, 190)), isFalse);
    });

    test('a finger on a black key stays on it just below its bottom edge', () {
      final bottom = layout.geometryOf(61).rect.bottom;
      expect(layout.stillOn(61, Offset(100, bottom + 10)), isTrue);
      expect(layout.stillOn(61, Offset(100, bottom + 20)), isFalse);
    });
  });
}
