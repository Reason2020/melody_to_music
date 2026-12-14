# M4 — Vertical slice: one complete lesson

**Status:** Done in code; awaiting a check on iPhone (2026-12-14).

Lesson 1, "The keyboard and the musical alphabet", runs the full loop:
**Learn** (text, marked keyboard, listening) → **Experiment** (find every C,
every F) → **Practice** (find the key, name the key, knowledge check) →
**Apply** (compose a 4–8 note white-key melody from C to C, checked and played
back). Progress is saved after every step; the lesson resumes where it stopped.

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Lesson has objectives, explanations, visual + audio demos, exercises, a composition challenge, a knowledge check | `curriculum_test`, `lesson_flow_test` |
| 2 | Steps are gated until their activities are done; finished steps can be revisited | `learn_cubits_test` |
| 3 | Mistakes are explained, can be retried, and never block progress | `exercise_test`, `lesson_flow_test` |
| 4 | Every musical claim in the lesson is checked against the theory engine | `lesson1_content_test` |
| 5 | Progress persists, resumes, survives storage errors | `progress_test`, `learn_cubits_test` |
| 6 | Whole lesson can be completed through the UI | `lesson_flow_test` |
| 7 | Keys stay ≥ 36 pt wide on phones (pan with a scroll bar if needed) | `lesson_keyboard_test` |

## Also in this milestone
- Glissando crackle (reported on iPhone): fixed with key-edge hysteresis
  (`KeyboardLayout.stillOn`) and a safety limiter. Clipping was measured first
  and was *not* the cause (peaks 0.77–0.90).

## Open
- iPhone check: lesson readability, keyboard panning, crackle gone.
- Lesson content review by you (wording, pace).
