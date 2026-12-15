import 'lessons/chords_in_a_key.dart';
import 'lessons/chords_triads.dart';
import 'lessons/intervals_basics.dart';
import 'lessons/keyboard_and_alphabet.dart';
import 'lessons/scales_major_minor.dart';
import 'lessons/sharps_flats_steps.dart';
import 'model/lesson.dart';

/// All lessons, in teaching order.
abstract final class Curriculum {
  static const List<Lesson> lessons = [
    keyboardAndAlphabet,
    sharpsFlatsSteps,
    intervalsBasics,
    scalesMajorMinor,
    chordsTriads,
    chordsInAKey,
  ];

  static Lesson? byId(String id) {
    for (final lesson in lessons) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }
}
