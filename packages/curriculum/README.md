# curriculum

Lessons, exercise generators and answer checking for Melody to Music. Pure
Dart; depends only on `music_theory`. The app decides how each block looks.

```dart
final lesson = Curriculum.byId('harmony.minor-keys')!;
Curriculum.after(lesson);                          // the next lesson
final questions = lesson.exercises.first.generator.generate(Random(1));
```

| Lesson | Id |
|---|---|
| 1 The keyboard and the musical alphabet | `fundamentals.keyboard-alphabet` |
| 2 Sharps, flats, half and whole steps | `fundamentals.sharps-flats-steps` |
| 3 Intervals | `intervals.basics` |
| 4 Scales: major and minor | `scales.major-minor` |
| 5 Chords: triads | `chords.triads` |
| 6 Chords in a key | `harmony.chords-in-a-key` |
| 7 Key signatures | `harmony.key-signatures` |
| 8 Minor keys | `harmony.minor-keys` |
| 9 Seventh chords | `chords.sevenths` |
| 10 Modes | `scales.modes` |

## Adding a lesson
1. Write it in `lib/src/lessons/` and add it to `Curriculum.lessons`. Ids are
   permanent: progress is stored under them.
2. The integrity tests (`test/curriculum_test.dart`) then cover it. Add a
   `lessonN_content_test.dart` that checks every musical claim against the
   engine.
3. Add a melody for its composition task to the app's
   `all_lessons_flow_test.dart`.

Explanations are generated from the engine (`*_teaching.dart`), never written
by hand. See ADR 0008 and `docs/theory-conventions.md`.

Tests: `fvm dart test`.
