# Agents — Melody to Music

Human-readable index of the project's Claude Code subagents. The executable
definitions are in **`.claude/agents/<name>.md`**; this file must list exactly
those. Orchestration rules are in `CLAUDE.md` → Agents and skills.

The main session stays responsible for integration and final verification.
Agents that can edit are scoped to one area; advisors cannot edit at all
(their tool list has no Edit, Write or Bash).

| Agent | Can modify files | Area |
|---|---|---|
| flutter-architect | No (Read, Grep, Glob) | App architecture |
| dart-music-engine-specialist | Yes: `packages/music_theory`, `tools/theory_oracle`, conventions doc | Theory engine |
| music-theory-educator | Yes: `packages/curriculum`, lesson docs | Lessons |
| audio-dsp-specialist | Yes: `packages/audio_engine`, `tools/audio_assets` | Audio |
| music-composition-specialist | No (Read, Grep, Glob) | Composition design |
| go-backend-specialist | Yes, **only after a backend is approved** | Backend (planned) |
| code-reviewer | No (Read, Grep, Glob) | Review |
| test-engineer | Yes: test files only | Tests |

The edit scopes are instructions in each agent's prompt, not enforced
permissions.

---

### flutter-architect
- **Responsibility:** app structure — feature layers, Cubit/Bloc and state
  design, DI, navigation, reusable UI, architecture reviews.
- **Expertise:** Flutter 3.50, flutter_bloc, get_it, go_router, the
  conventions of ADR 0003.
- **Delegate when:** a feature needs new layers, a new route or shared
  widget, a state-management choice, or the structure of a change is in doubt.
- **Deliverables:** affected files and layers, types and responsibilities,
  risks and alternatives, "ADR needed?", tests to write.
- **Works with:** test-engineer, code-reviewer, audio-dsp-specialist.

### dart-music-engine-specialist
- **Responsibility:** the pure Dart engine — notes and spelling, intervals,
  scales, chords and inversions, keys and signatures, Roman numerals,
  harmonic function, cadences, progressions, MIDI conversion.
- **Expertise:** spelled-note arithmetic, Kostka/Payne conventions, music21
  oracle fixtures.
- **Delegate when:** any theoretical calculation or engine change.
- **Deliverables:** code, oracle/hand tests, worked examples, conventions
  that need approval. Never adds dependencies or Flutter.
- **Works with:** music-theory-educator, test-engineer.
- **Preloads skill:** `music-theory-feature-development`.

### music-theory-educator
- **Responsibility:** beginner lessons, explanations, exercises, learning
  progression, examples; validating musical explanations.
- **Expertise:** teaching singers with no theory; separating facts,
  conventions and stylistic tendencies; sourcing claims.
- **Delegate when:** creating or revising lessons, exercises, quiz content,
  or checking any learner-facing musical statement.
- **Deliverables:** lesson changes, content tests, list of claims with
  classification and source.
- **Works with:** dart-music-engine-specialist, music-composition-specialist.
- **Preloads skill:** `music-lesson-authoring`.

### audio-dsp-specialist
- **Responsibility:** playback and scheduling, latency and tuning; research
  and design for recording, pitch detection, vocal melody extraction,
  audio-to-MIDI (all planned, none built).
- **Expertise:** SoLoud, audio sessions, DSP pitch methods; knows that
  monophonic singing and polyphonic transcription are different problems.
- **Delegate when:** any audio change, or evaluating an audio technology.
- **Deliverables:** comparison tables with sources and draft ADRs (research);
  code, tests and measurements (implementation).
- **Works with:** flutter-architect, test-engineer.
- **Preloads skill:** `audio-feature-development`.

### music-composition-specialist
- **Responsibility:** melody, motifs, phrasing, chord choice, harmonisation,
  song form, composition workflows and creative exercises.
- **Expertise:** turning learned theory into small creative tasks while the
  learner makes the decisions.
- **Delegate when:** designing lesson Apply steps, progression-builder
  features, or the planned Composition Studio.
- **Deliverables:** exercise/workflow designs with constraints (as
  `MelodyRule`s where possible), feedback, and a sample solution that is
  marked as one of many.
- **Works with:** music-theory-educator, flutter-architect.

### go-backend-specialist
- **Responsibility:** the planned Go/PostgreSQL backend — APIs, data model,
  auth, validation, errors, API docs, tests.
- **Expertise:** Go services, PostgreSQL, offline-first sync.
- **Delegate when:** planning accounts/sync/sharing; implementing only after
  an approved milestone and an accepted ADR.
- **Deliverables:** design and draft ADR (before approval); code, migrations,
  tests, docs (after).
- **Works with:** flutter-architect, code-reviewer.

### code-reviewer
- **Responsibility:** reviewing changes for bugs, architecture violations,
  theory errors, duplication, unnecessary dependencies, test gaps and
  performance problems.
- **Expertise:** this project's rules, ADRs and conventions.
- **Delegate when:** before declaring a substantial feature done, or when
  preparing a PR (via the `project-code-review` skill, which supplies the diff).
- **Deliverables:** findings by severity (blocker/major/minor/nit) with
  `path:line`, failure scenario and suggested fix.
- **Works with:** everyone (reviews their output); never edits.

### test-engineer
- **Responsibility:** unit, widget, accessibility and integration tests;
  theory edge cases; regression tests; coverage gaps.
- **Expertise:** `dart test`, `flutter test`, `bloc_test`, the project's fakes
  and the oracle fixtures.
- **Delegate when:** planning tests for a feature, reproducing a bug, or
  validating a change.
- **Deliverables:** tests, exact commands with real output, remaining gaps.
- **Works with:** dart-music-engine-specialist, flutter-architect,
  code-reviewer.
- **Preloads skill:** `testing-and-validation`.
