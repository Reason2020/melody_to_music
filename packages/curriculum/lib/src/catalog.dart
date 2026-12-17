import 'lessons/chords_in_a_key.dart';
import 'lessons/chords_triads.dart';
import 'lessons/intervals_basics.dart';
import 'lessons/key_signatures.dart';
import 'lessons/keyboard_and_alphabet.dart';
import 'lessons/minor_keys.dart';
import 'lessons/modes.dart';
import 'lessons/rhythm_basics.dart';
import 'lessons/scales_major_minor.dart';
import 'lessons/seventh_chords.dart';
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
    keySignatures,
    minorKeys,
    seventhChords,
    modesLesson,
    rhythmBasics,
  ];

  static Lesson? byId(String id) {
    for (final lesson in lessons) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }

  /// The lesson taught after [lesson], or null for the last one.
  static Lesson? after(Lesson lesson) {
    final index = lessons.indexWhere((l) => l.id == lesson.id);
    return index < 0 || index + 1 >= lessons.length ? null : lessons[index + 1];
  }
}
