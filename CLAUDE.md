# Melody to Music — instructions for Claude

An educational music composition app for people who **can sing but don't yet
know music theory**: understand → experiment → create melodies → build
harmony → compose songs. Correct theory, taught by ear and by hand, turned
into the learner's own music. Details: [PRODUCT.md](PRODUCT.md).

## Principles
1. **Correct theory first.** Spelled notes, conventions from
   `docs/theory-conventions.md`, every claim tested against `music_theory`.
2. **Facts, conventions and style are different things**; teach them
   differently ([MUSIC_THEORY.md](MUSIC_THEORY.md) → Classifying a claim).
3. **The learner decides**: suggest and explain, never compose for them.
4. **Local-first, offline, private** (ADR 0004). No backend yet.
5. **Follow existing patterns**; inspect before changing; never invent
   commands, paths or decisions. Label work Built / Planned / Open.
6. **Small milestones, real evidence**: run `tools/check.sh` and report the
   actual result before calling anything done.

## Stack (Built)
Flutter **3.50.3** / Dart 3.14.3 pinned with FVM · pub workspace monorepo ·
flutter_bloc (Cubit) · get_it · go_router · `material_ui` · drift +
shared_preferences · flutter_soloud (sampled piano) · music21 as test oracle.
iOS and Android targets; macOS for development. **Not present:** Go backend,
CI, audio input. Versions: `pubspec.yaml` files and `.fvmrc`.

## Repository
| Path | What |
|---|---|
| `apps/melody_to_music` | Flutter app: `lib/{app,core,features,shared}` |
| `packages/music_theory` | Pure Dart theory engine, **no runtime deps** |
| `packages/curriculum` | Lessons (typed Dart), exercise generators, checkers |
| `packages/audio_engine` | `AudioEngine` (SoLoud playback) + `AudioInput` (`record` capture) |
| `packages/pitch_analysis` | Pure Dart: sung phrase → notes (pYIN-style, ADR 0011), **no runtime deps** |
| `tools/` | `check.sh` (quality gate), `theory_oracle/` (music21), `audio_assets/` |
| `docs/adr/`, `docs/milestones/`, `docs/theory-conventions.md` | Decisions, milestone records, theory conventions |

Architecture and data flow: [ARCHITECTURE.md](ARCHITECTURE.md). Decisions:
[DECISIONS.md](DECISIONS.md). Read the relevant ADRs and
`docs/theory-conventions.md` before changing architecture or theory code.

## Conventions (short; full rules load from `.claude/rules/` by path)
- **Always the FVM SDK**: `fvm flutter` / `fvm dart`, or `.fvm/flutter_sdk/bin/…`.
- **Material** from `package:material_ui/material_ui.dart`, never
  `package:flutter/material.dart`; with `music_theory` imported add
  `hide Interval`.
- **Layout**: feature-first `lib/features/<f>/{domain,application,data,presentation}`,
  only the layers needed (ADR 0003).
- **DI**: register in `lib/app/di/injection.dart`; only the composition root
  reads `getIt`; everything else gets dependencies by constructor.
- **State**: Cubit by default, Bloc when an event stream helps; immutable
  `equatable` states; call the theory engine directly.
- **Errors**: repositories return `Result` (`Ok`/`Err(Failure)`); the engine
  throws typed `MusicTheoryException`s; never re-spell silently.
- **Audio**: features use the `AudioEngine` interface only.
- **Colours**: theme / `AppPalette`; piano keys always fixed `PianoColors`
  (dark mode once inverted them).
- **Lessons** live in `packages/curriculum` (ADR 0008); every musical claim
  gets a test; lesson ids are permanent.
- **Theory changes** need oracle fixtures (`tools/theory_oracle`) or hand
  tests that explain the convention or source.
- **drift** (ADR 0009): after changing a table raise `schemaVersion`, add a
  migration, run `fvm dart run build_runner build` in `apps/melody_to_music`,
  commit the `.g.dart`.
- **Accessibility**: new screens and lessons must pass
  `test/accessibility_test.dart` (labels, 2× text, contrast).

## Testing expectations
- Theory: oracle + hand tests with edge cases (enharmonics, 𝄪/𝄫, octave
  boundaries, minor forms). Bug fixes start with a failing test.
- App: Cubit tests (`bloc_test`), widget tests with fakes from
  `test/helpers/`, accessibility suite.
- Device audio: `cd apps/melody_to_music && fvm flutter test integration_test -d macos`.
  Say when device checks (iPhone/Android) were not done.

## Commands
```sh
fvm flutter pub get                                   # whole workspace
tools/check.sh                                        # format + analyze --fatal-infos + all tests
cd apps/melody_to_music && fvm flutter run -d macos   # run the app
cd packages/music_theory && fvm dart test             # one package
```
More (oracle fixtures, builds, troubleshooting): [DEVELOPMENT.md](DEVELOPMENT.md).

## Git
Work on a branch for each milestone or feature; `main` is the integration
branch. Commit messages are short, lower-case, with a type prefix (`add: …`).
Commit, push or branch only when asked. Never commit `.fvm/`, `build/`, the
oracle `.venv/` or `.claude/settings.local.json`.

## Agents and skills
Agents: [AGENTS.md](AGENTS.md) (`.claude/agents/`). Skills:
[SKILLS.md](SKILLS.md) (`.claude/skills/`).
- Significant Flutter structure → **flutter-architect** (read-only advice).
- Theory calculations and engine changes → **dart-music-engine-specialist**.
- Lesson content → **music-theory-educator**.
- Creative workflows and exercises → **music-composition-specialist**.
- Audio playback, recording, pitch detection → **audio-dsp-specialist**.
- Backend (only once approved) → **go-backend-specialist**.
- Test planning and validation → **test-engineer**.
- Before declaring a substantial feature done → **code-reviewer** (via the
  `project-code-review` skill).

Orchestration:
- Run agents in parallel only for independent tasks that touch different
  files. Never let two agents edit the same file at once.
- Advisors propose; they do not settle architecture on their own. Conflicting
  advice goes to the user, and new commitments go through an ADR.
- The main session owns integration and final verification (`tools/check.sh`).
- Ask before major architectural commitments, new dependencies, schema
  changes, or changes to what is taught.

## Roadmap
M0 foundation ✅ · M1 engine core ✅ · M2 audio ✅ (Android: emulator only) ·
M3 keyboard ✅ · M4 lesson slice ✅ · M5 intervals ✅ · M6 scales ✅ ·
M7 chords ✅ · M8 progressions ✅ · M9 lessons + polish ✅ · gamified UI
(ADR 0010, proposed) · M10 rhythm ✅ (docs/milestones/M10-rhythm.md).
M11 singing input in progress (docs/milestones/M11-singing-input.md).
