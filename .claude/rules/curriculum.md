---
paths:
  - "packages/curriculum/**"
---
# Lessons and exercises (`packages/curriculum`)

Decision: ADR 0008. Authoring workflow: the `music-lesson-authoring` skill.

- Pure Dart; depends only on `music_theory`.
- Lessons are typed Dart values; add new ones to `Curriculum.lessons`.
  **Lesson ids are permanent** (progress is stored under them); never
  rename or reuse one. Exercise ids within a lesson are permanent too.
- Every lesson follows Learn → Experiment → Practice → Apply, has objectives
  and references, and ends with a composition challenge.
- **Every musical claim gets a test against `music_theory`** (see
  `test/lesson*_content_test.dart`). Prefer computing text from the engine
  (e.g. `explainInterval`) over hand-writing it.
- Exercises are seeded generators; answer checkers are pure and always
  explain a wrong answer. Scores never block progress.
- Present conventions as conventions (mention the alternative) and stylistic
  tendencies as "often / in many styles", never as rules.
- Quiz options are shuffled; the right answer must not sit in a fixed place.
