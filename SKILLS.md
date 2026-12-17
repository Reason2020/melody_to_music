# Skills — Melody to Music

Human-readable index of the project's Claude Code skills. The executable
skills are **`.claude/skills/<name>/SKILL.md`**; this file must list exactly
those. Claude loads a skill when a task matches its description. You can also
run one by name, e.g. `/project-feature-planning`.

Skills are **workflows** (steps to follow). Agents (see [AGENTS.md](AGENTS.md))
are **specialists** a skill may delegate to. Coding rules live in
`.claude/rules/` and are not repeated in skills.

| Skill | Use when | Main agent(s) |
|---|---|---|
| project-feature-planning | Starting or breaking down a feature | flutter-architect, dart-music-engine-specialist |
| flutter-feature-development | Building app screens, Cubits, repositories, routes | flutter-architect, test-engineer |
| music-theory-feature-development | Adding or changing engine theory | dart-music-engine-specialist |
| music-lesson-authoring | Writing lessons or exercises | music-theory-educator |
| composition-workflow | Designing composition features or exercises | music-composition-specialist |
| audio-feature-development | Playback, recording, pitch detection, MIDI | audio-dsp-specialist |
| project-code-review | Reviewing a change, before "done", before a PR | code-reviewer |
| testing-and-validation | Logic changes, bug fixes, releases, theory checks | test-engineer |
| architecture-decision | New technology, dependency or boundary | flutter-architect, audio-dsp-specialist |
| project-documentation | Keeping docs in step with changes | — |

---

### project-feature-planning
- **Purpose:** turn a requirement into an approved plan before any code.
- **Inputs:** the requirement; any constraints from the user.
- **Outputs:** scope, affected areas, acceptance criteria table, ordered
  tasks with agents, test plan, open questions and decisions needing approval.
- **Docs:** PRODUCT.md, ARCHITECTURE.md, DECISIONS.md, docs/milestones/.

### flutter-feature-development
- **Purpose:** implement app features in the project's layer order (domain →
  data → application → wiring → presentation → tests → check).
- **Inputs:** an approved plan or a clear, small app change.
- **Outputs:** code, Cubit/widget/accessibility tests, `tools/check.sh` result.
- **Docs:** ARCHITECTURE.md, ADR 0003, `.claude/rules/flutter.md`.

### music-theory-feature-development
- **Purpose:** add engine theory with proven correctness (source → rule →
  edge cases → code → oracle/hand tests → examples → docs).
- **Inputs:** the concept and its intended use.
- **Outputs:** engine code, fixtures/tests, worked examples, MUSIC_THEORY.md
  and conventions updates, conventions needing approval.
- **Docs:** MUSIC_THEORY.md, docs/theory-conventions.md, ADR 0002, ADR 0006.

### music-lesson-authoring
- **Purpose:** write a complete lesson that covers objectives, prerequisites,
  explanations, visual and audio examples, exercises, misconceptions, a
  composition challenge and an assessment.
- **Inputs:** topic and position in the lesson sequence.
- **Outputs:** lesson Dart file, content tests, updated catalogue and docs.
- **Docs:** ADR 0008, `.claude/rules/curriculum.md`, PRODUCT.md.

### composition-workflow
- **Purpose:** design creative tasks and composition features linked to
  what the learner just learned, with the learner deciding.
- **Inputs:** the concept(s) to apply, or the composition feature idea.
- **Outputs:** goal, constraints, flow, feedback, data, tests, sample
  solution.
- **Docs:** PRODUCT.md (Composition Studio), MUSIC_THEORY.md (Melody).

### audio-feature-development
- **Purpose:** audio work with platform, latency, accuracy and testing
  covered; research and an ADR before any audio-input code.
- **Inputs:** the audio capability wanted.
- **Outputs:** options table or implementation, tests, measurements, device
  checks done or pending.
- **Docs:** ADR 0007, ARCHITECTURE.md → Audio.

### project-code-review
- **Purpose:** a read-only review against project rules, by severity.
  (Not the built-in `/code-review`, which is a general bug review.)
- **Inputs:** the diff/branch and the change's intent.
- **Outputs:** findings with `path:line`, the `tools/check.sh` result.
  Makes no code changes.
- **Docs:** CLAUDE.md, `.claude/rules/`, DECISIONS.md.

### testing-and-validation
- **Purpose:** choose and run the right suites, regression-first for bugs,
  report real results.
- **Inputs:** what changed.
- **Outputs:** tests and the exact command output.
- **Docs:** `.claude/rules/testing.md`, DEVELOPMENT.md.

### architecture-decision
- **Purpose:** compare alternatives and record a Proposed ADR for approval.
- **Inputs:** the decision to make and its constraints.
- **Outputs:** `docs/adr/NNNN-*.md`, DECISIONS.md index entry.
- **Docs:** DECISIONS.md (rules and template).

### project-documentation
- **Purpose:** keep the docs accurate and non-duplicated after changes.
- **Inputs:** the change made.
- **Outputs:** updated docs with verified paths, commands and links.
- **Docs:** `.claude/rules/documentation.md` (file ownership table).
