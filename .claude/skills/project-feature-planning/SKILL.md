---
name: project-feature-planning
description: Plan a new Melody to Music feature or enhancement before coding — map the requirement onto the existing packages and layers, define acceptance criteria, tasks and tests, and present the plan for approval. Use when starting a feature or milestone, planning an enhancement, or breaking down a complex requirement.
---
# Feature planning

Produce a plan the product owner can approve. **Do not write production code
in this workflow.**

1. **Restate the requirement** in one paragraph: who it is for (see
   `PRODUCT.md` users and principles), what they can do afterwards, and what
   is out of scope. List questions you cannot answer from the repo.
2. **Check the ground truth**: `ARCHITECTURE.md`, relevant ADRs
   (`DECISIONS.md`), `MUSIC_THEORY.md` / `docs/theory-conventions.md` for
   theory, and the closest existing feature or lesson. Note what is Built vs
   Planned.
3. **Affected areas**: which of `music_theory`, `curriculum`, `audio_engine`,
   app features (`domain/application/data/presentation`), persistence
   (shared_preferences / drift schema), routing, accessibility.
4. **Dependencies and decisions**: new packages, schema changes, platform
   permissions, or boundary changes → mark "needs ADR" (skill
   `architecture-decision`). New theory conventions → mark "needs conventions
   entry and approval".
5. **Acceptance criteria**: a numbered table, each with how it is verified
   (test name or device check), in the style of `docs/milestones/*.md`.
6. **Tasks**: ordered, small, each naming files and the agent best suited
   (see `AGENTS.md`). Mark which can run in parallel (no shared files).
7. **Tests**: engine/oracle, curriculum content, cubit, widget,
   accessibility, integration — which ones and what edge cases.
8. **Present** the plan with the open questions and decisions needing
   approval at the end. Wait for approval before implementing.

For substantial Flutter structure, consult the `flutter-architect` agent; for
theory scope, the `dart-music-engine-specialist`.
