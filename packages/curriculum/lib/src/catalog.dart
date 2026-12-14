import 'lessons/keyboard_and_alphabet.dart';
import 'model/lesson.dart';

/// All lessons, in teaching order.
abstract final class Curriculum {
  static const List<Lesson> lessons = [keyboardAndAlphabet];

  static Lesson? byId(String id) {
    for (final lesson in lessons) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }
}
