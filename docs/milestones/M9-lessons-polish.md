# M9 — Lessons and polish

**Status:** Done in code; awaiting a check on a device (2026-12-15).

## Scope decisions (2026-12-15)
- Four lessons that earlier milestones put off: key signatures, minor keys,
  seventh chords (with applied dominants), modes.
- Polish: learner UX, accessibility, docs and cleanup, saved progressions.
- The new lessons come after lesson 6, so existing lessons keep their numbers.

## What was added
- **Lesson 7, "Key signatures"**: what a signature says, the order of sharps
  and flats, an interactive circle of fifths, relative and parallel minor.
- **Lesson 8, "Minor keys"**: harmonic and melodic minor (up and down), why V
  is major, the triads of a minor key, progressions and the four cadences.
- **Lesson 9, "Seventh chords"**: five qualities, the sevenths of a major key,
  how V7 resolves, ii7–V7–I, applied dominants.
- **Lesson 10, "Modes"**: on the white keys, then compared with major or minor
  on the same tonic; ear training for four modes.
- **Learner UX**: a "start / continue" card on Learn; "Next lesson" after
  finishing one; Progress shows exercise titles instead of ids; Audio Lab is
  hidden in release builds.
- **Quiz options are shuffled.** The right answer was the first option in 20 of
  the 27 existing questions.
- **Accessibility**: piano keys are read from low to high, by name, or by their
  place among the black keys when labels are hidden (so exercises do not give
  the answer away); marks and chord steps are spoken in words; feedback is
  announced; text on coloured keys always has at least 4.5:1 contrast.
- **Saved progressions** (Playground → Progressions → Saved): save under a
  name, open, delete. See ADR 0009.

## Design
- New block `CircleOfFifthsBlock`; `circleOfFifths` and all signature texts come
  from the engine (`key_teaching`). Modes: `modeColour`, `explainMode`.
- The harmony exercises take a `mode`, so they work in minor keys;
  explanations use the minor numerals (i, iv, VI).
- `HearScaleQuestion` points to the degree that tells the choices apart (3rd,
  7th, or the mode's colour note).
- The lesson player reports progress to the catalog, so the list is right
  however the learner leaves a lesson.
- The theory engine did not change.

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Every claim in lessons 7–10 checked against the engine | `lesson7_content_test` … `lesson10_content_test` |
| 2 | Every generated question (50 seeds) fits its keyboard and has exactly one right answer | `curriculum_test` |
| 3 | All ten lessons can be completed through the UI; progress saved | `all_lessons_flow_test` |
| 4 | Circle of fifths: signature, relative minor, both names, tappable on a 320 pt phone | `circle_of_fifths_view_test` |
| 5 | Start, continue, next lesson, all done; titles in Progress | `learn_and_progress_pages_test` |
| 6 | Quiz options shuffled, right answer kept | `learn_cubits_test` |
| 7 | Tabs: labels, 48 px targets, contrast in light and dark. Tabs, tools and every lesson step fit at 2× text | `accessibility_test` |
| 8 | Saving keeps spelling, inversions, applied chords and tempo; storage errors are reported; bad rows skipped | `saved_progression_repository_test` (real SQLite), `saved_progressions_test` |

## Notes
- The 2× text check found two overflows (the lesson's Back/Continue bar and the
  Keyboard tool's toolbar); both are fixed.
- Open Music Theory refuses automated requests, so its chapter links could not
  be checked; lessons link to the book. The musictheory.net links were checked.

## Open
- Device check: the new lessons, saving after an app restart, VoiceOver and
  TalkBack.
- Playground toolbars shrink to fit narrow phones, which also shrinks their
  buttons and large text.
- Review of the new lessons' wording and pace.

## Not in M9 (later)
- Renaming or changing a saved progression in place; saving melodies.
- Staff notation; the blues scale; mode mixture and other chromatic chords;
  rhythm and time.
