---
name: composition-workflow
description: Design composition features and creative exercises that turn theory into the learner's own music — melody and chord work, harmonisation, phrasing, lesson Apply steps, the Playground progression builder, and the planned Composition Studio. Use when designing composition features or musical exercises.
---
# Composition workflow design

Consult the `music-composition-specialist` agent for the musical design.

1. **Anchor in learning**: which concept(s) the learner has just learned
   (lesson number) and how the task makes them *use* it. Composition without
   a theory link does not belong here; theory without making something is
   incomplete.
2. **Check what exists**: composition blocks and `MelodyRule`s
   (`packages/curriculum/lib/src/exercises/melody_rule.dart`), the
   progression builder and saved progressions (ADR 0009). Prefer extending
   these over new mechanisms.
3. **Keep the learner in charge**: constraints and explained choices, play
   back and compare, never auto-generated results. Suggestions, if any, say
   *why* and offer alternatives; heuristics live outside the theory engine
   (ADR 0002).
4. **Specify feedback**: what is checked (by spelling or by sound), and the
   friendly explanation for each failed rule.
5. **Mind what is not built**: rhythm/time (PPQ 480 planned), singing input,
   Composition Studio. Designs touching these are proposals and need
   `project-feature-planning` plus an ADR.
6. **Output**: goal, prerequisites, constraints, interaction flow, feedback
   messages, data stored (if any), tests, and one example solution marked as
   one of many.
