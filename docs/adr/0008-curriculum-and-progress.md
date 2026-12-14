# 0008 — Lesson content as typed Dart; progress in shared_preferences

**Status:** Accepted (2026-12-14)

## Context
M4 needs a lesson format and a place to store progress. Content must be correct
(ADR 0002) and lessons must follow Learn → Experiment → Practice → Apply.

## Decision
**Content:** `packages/curriculum` (pure Dart, depends only on `music_theory`).
- A lesson is a typed value: sections → sealed `LessonBlock`s (text, keyboard
  demo, listen, keyboard task, exercise, quiz, composition). The app decides
  how to show each block.
- Lessons are written in Dart, not JSON. The compiler checks them, they can
  use the theory engine directly, and tests check every lesson's integrity
  (ranges, quiz answers, section order) and its musical claims.
  JSON (for remote updates or non-developer authoring) can be added later as
  another source of the same types.
- Exercises are *generators* (seeded `Random`), so questions vary but are
  reproducible in tests. Answers are checked by pure functions that always
  explain mistakes. Scores count "right first time" and never block progress.

**Progress:** a `ProgressRepository` interface. The M4 implementation stores
one JSON document per lesson (`progress.v1.<lessonId>`) through a
`KeyValueStore` backed by `shared_preferences` (`SharedPreferencesAsync`).
- This replaces the plan in ADR 0004 to use drift in M4. Progress is a small
  document per lesson and needs no queries. drift (still maintained,
  2.36.0) is the plan for saved experiments and compositions, when queries are
  needed.
- Read and write failures return `Err(StorageFailure)` instead of throwing; the
  lesson keeps working and shows a message.

## Consequences
- Adding a lesson = adding a Dart file and listing it in `Curriculum.lessons`;
  the integrity tests then run for it automatically.
- Lesson ids are permanent (progress is stored under them).
