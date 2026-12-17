---
name: music-lesson-authoring
description: Write or revise a Melody to Music lesson or exercise in packages/curriculum — objectives, prerequisites, explanations, keyboard and audio examples, interactive exercises, misconceptions, a composition challenge, and content tests. Use when creating lessons, writing exercises or adding learning content.
---
# Lesson authoring

Rules: `.claude/rules/curriculum.md`. Delegate drafting and validation to the
`music-theory-educator` agent; creative Apply tasks can be designed with the
`music-composition-specialist`.

## Before writing
1. Read the lessons before and after the new one in `Curriculum.lessons` and
   their content tests. A new lesson goes at the end unless the product
   owner agrees otherwise (existing lessons keep their numbers).
2. Fix a **permanent lesson id** and exercise ids.

## Checklist for the lesson
| Part | Where it lives in the format |
|---|---|
| Learning objectives | `Lesson.objectives` |
| Prerequisites | Stated in the first Learn text; earlier lessons only |
| Beginner explanation (one new idea at a time) | Learn section text blocks |
| Visual examples | Keyboard demo blocks (marked keys) |
| Audio examples | Listen blocks |
| Experiment | Keyboard task blocks |
| Interactive exercises | Exercise blocks (seeded generators, explained answers) |
| Common misconceptions | Learn text + wrong-answer explanations (e.g. G♭ vs F♯) |
| Practical composition | Apply section composition block with `MelodyRule`s |
| Assessment | Quiz block + exercise scores (first-try counts; never blocks) |
| Sources | `Lesson.references` |

## Correctness
- Classify each claim: fact, convention (name the alternative), or stylistic
  tendency ("often"). Never invent theory.
- Generate musical text from the engine where possible.
- Add `packages/curriculum/test/lessonN_content_test.dart` asserting every
  musical claim against `music_theory`.

## Verify
`tools/check.sh` (includes curriculum integrity tests, the app's
`all_lessons_flow_test.dart` and the 2× text accessibility test for every
lesson). Report real output. Update `PRODUCT.md` lesson list and the
milestone notes.
