// Every lesson in the curriculum can be completed through the UI.
import 'package:curriculum/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_theory/music_theory.dart';

import 'lesson_flow_driver.dart';

/// A valid melody for each lesson's composition challenge.
const melodies = {
  // Lesson 11's worked rhythm (values below): E D C | E D C.
  'rhythm.basics': [64, 62, 60, 64, 62, 60],
  'fundamentals.keyboard-alphabet': [60, 64, 67, 72],
  'fundamentals.sharps-flats-steps': [60, 61, 63, 65, 67],
  'intervals.basics': [60, 67, 64, 62, 60],
  // G4 B4 D5 F♯4 G4
  'scales.major-minor': [67, 71, 74, 66, 67],
  // F4 A4 C5 A4 F4
  'chords.triads': [65, 69, 72, 69, 65],
  // C5 A4 F4 G4 C5 over I–vi–IV–V–I
  'harmony.chords-in-a-key': [72, 69, 65, 67, 72],
  // D4 F♯4 A4 C♯5 D5
  'harmony.key-signatures': [62, 66, 69, 73, 74],
  // A4 C5 D5 G♯4 A4 over i–VI–iv–V–i
  'harmony.minor-keys': [69, 72, 74, 68, 69],
  // C5 A4 F4 B4 C5 over I–vi7–ii7–V7–I
  'chords.sevenths': [72, 69, 65, 71, 72],
  // D4 F4 A4 B4 D4
  'scales.modes': [62, 65, 69, 71, 62],
};

/// Note values for compositions with a rhythm, one per note of [melodies].
const Map<String, List<RhythmicValue>> melodyValues = {
  'rhythm.basics': [
    RhythmicValue.quarter,
    RhythmicValue.quarter,
    RhythmicValue.half,
    RhythmicValue.quarter,
    RhythmicValue.quarter,
    RhythmicValue.half,
  ],
};

void main() {
  test('every lesson has a test melody that satisfies its rules', () {
    for (final lesson in Curriculum.lessons) {
      final melody = melodies[lesson.id];
      expect(melody, isNotNull, reason: lesson.id);
      for (final block in [
        for (final s in lesson.sections) ...s.blocks,
      ].whereType<CompositionBlock>()) {
        expect(problemsWith(melody!, block.rules), isEmpty, reason: lesson.id);
      }
    }
  });

  for (final lesson in Curriculum.lessons) {
    testWidgets('complete "${lesson.title}" through the UI', (tester) async {
      await completeLessonThroughUi(
        tester,
        lesson,
        melody: melodies[lesson.id]!,
        melodyValues: melodyValues[lesson.id],
      );
    });
  }
}
