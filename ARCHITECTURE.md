# Architecture — Melody to Music

> **Built** = exists in the code. **Planned** = recorded intent (ADR or
> product vision), not implemented. Decisions and their reasons are in
> [`DECISIONS.md`](DECISIONS.md); this file describes the resulting shape.

## Overview
A Dart **pub workspace** monorepo (ADR 0001) with one Flutter app and four
packages. Everything runs on the device; there is no backend (ADR 0004).

```mermaid
graph TD
  app["apps/melody_to_music<br/>(Flutter app)"]
  cur["packages/curriculum<br/>(pure Dart)"]
  mt["packages/music_theory<br/>(pure Dart, no deps)"]
  ae["packages/audio_engine<br/>(Flutter, SoLoud, record)"]
  pa["packages/pitch_analysis<br/>(pure Dart, no deps)"]
  oracle["tools/theory_oracle<br/>(Python, music21)"]
  app --> cur
  app --> mt
  app --> ae
  app --> pa
  cur --> mt
  oracle -. "JSON fixtures (test only)" .-> mt
```

**Dependency rule:** arrows only point down. `music_theory` depends on
nothing; `curriculum` only on `music_theory`; `audio_engine` knows MIDI
numbers, not spelling; `pitch_analysis` depends on nothing and returns MIDI
numbers, never spellings. Only the app wires everything together.

## Flutter app (`apps/melody_to_music`) — Built
Feature-first layout (ADR 0003):

```
lib/
  app/        composition root: di/ (get_it), router/ (go_router), theme/
  core/       error/ (Failure, Result), database/ (drift AppDatabase)
  features/<feature>/{domain,application,data,presentation}   (only layers needed)
    learn/       lesson catalogue, lesson player, block views, progress storage,
                 game rules (domain/game_stats.dart: XP, levels, stars, badges)
    playground/  keyboard, interval, scale, chord, progression, rhythm explorers
    progress/    trophy room (presentation only; depends on learn)
    about/       About & credits (licences page)
    dev/         Audio Lab (debug builds only)
  shared/     music_ui/ (piano keyboard, lesson keyboard, progression player,
              rhythm playback, rhythm grid, note symbols), widgets/ (app logo,
              game widgets)
tool/         render_brand_assets_test.dart: native splash images and app icons
              rendered from the logo painter
assets/fonts/ Bravura music font, unmodified, with its OFL licence (ADR 0012)
```

| Layer | Holds | May depend on |
|---|---|---|
| `domain` | Entities, repository interfaces, pure rules | `music_theory`, `curriculum`, `core` |
| `application` | Cubits/Blocs and immutable `equatable` states | `domain`, engine packages |
| `data` | Repository implementations (shared_preferences, drift) | `domain`, `core` |
| `presentation` | Pages and widgets | `application`, `shared`, theme |

- **Dependency injection:** `get_it`, registered in `lib/app/di/injection.dart`.
  Only the composition root (DI and route builders in `app_router.dart`) reads
  `getIt`; Cubits and widgets get dependencies through constructors.
- **State:** `Cubit` by default, `Bloc` where an event stream helps. The
  theory engine is called directly; it is not wrapped in use cases.
- **Navigation:** `go_router` with a `StatefulShellRoute` (Learn, Playground,
  Progress). Full-screen pages are pushed on the root navigator.
- **UI:** Material 3 from `package:material_ui`. Theme in `lib/app/theme`
  (`AppPalette`, `AppTheme`; ADR 0010). Piano keys use fixed `PianoColors`.

### Data flow: a lesson step
```mermaid
sequenceDiagram
  participant UI as LessonPage
  participant P as LessonPlayerCubit
  participant R as ProgressRepository
  participant C as LessonCatalogCubit
  UI->>P: completeBlock(i) / next()
  P->>R: save(LessonProgress)
  R-->>P: Result (Ok | Err(StorageFailure))
  P->>C: onProgress(progress)
  C-->>UI: Learn/Progress tabs rebuild (XP, stars, path)
```

## Persistence — Built
- **Lesson progress:** one JSON document per lesson in shared_preferences,
  key `progress.v1.<lessonId>` (ADR 0008).
- **Saved progressions:** SQLite through drift, `AppDatabase` (ADR 0009).
  Musical values are stored as engine-parsable text (`Bb4`, `i V7/iv iv`).
- Persisted entities carry UUIDs and `updatedAt` so sync can be added later.

## Music theory engine (`packages/music_theory`) — Built
Pure Dart, no runtime dependencies, deterministic (ADR 0002).

```
src/pitch     NoteLetter, Accidental, Note (spelled; MIDI and frequency derived), PitchClass
src/interval  IntervalQuality, Interval (number + quality; between, transpose, invert)
src/scale     ScaleType (14 types), Scale (spelled degrees, directions, degree names)
src/chord     ChordType, Chord (spelled tones, inversions, symbols, identify)
src/harmony   MusicalKey, RomanNumeral, HarmonicFunction, Cadence, Progression
src/time      NoteValue, RhythmicValue, TimeSignature, Tempo, TimedSequence → BarLayout
              (integer ticks, PPQ 480)
exceptions    MusicTheoryException subtypes (e.g. SpellingOutOfRangeException)
```
- The spelled `Note` is the core value. MIDI number, pitch class and frequency
  are derived, never the other way round (except the documented display
  convenience `Note.fromMidi(prefer: …)`).
- Correctness is checked by hand tests and by **music21 oracle fixtures**
  (`test/fixtures/*.json`, generated by `tools/theory_oracle`; ADR 0006).
- Concept-level reference: [`MUSIC_THEORY.md`](MUSIC_THEORY.md). Conventions:
  [`docs/theory-conventions.md`](docs/theory-conventions.md).

## Curriculum (`packages/curriculum`) — Built
Lessons as typed Dart values (ADR 0008): `Lesson` → `LessonSection`s → sealed
`LessonBlock`s (text, keyboard demo, listen, keyboard task, exercise, quiz,
composition, rhythm demo). Rhythms are declared as const `RhythmRef`s;
compositions may carry a `RhythmSpec` and `RhythmRule`s, kept separate from
pitch `MelodyRule`s. Exercises are seeded generators with pure answer checkers
that explain mistakes. Stylistic helpers (e.g. `voiceProgression`, melody rules)
live here, not in the engine.

## Audio (`packages/audio_engine`) — Built for playback
- `AudioEngine` interface: `noteOn/noteOff`, `playNotes`, `schedule`
  (sample-accurate on the audio clock), `scheduleClicks`, `stopAll`.
  Features use only the interface; tests use `FakeAudioEngine`.
- `SoloudAudioEngine`: flutter_soloud, Salamander Grand Piano samples with
  per-sample tuning corrections, 512-frame buffer (ADR 0007).
- Notes are MIDI numbers: spelling is the theory engine's job.
- Rhythm reaches audio through the app (`shared/music_ui/rhythm_playback.dart`):
  `planRhythm` turns ticks into `ScheduledNote`s from absolute positions;
  `RhythmPlayer` adds metronome clicks. Measured on macOS: two separate
  `schedule` calls share the engine clock exactly; click → piano onset is a
  constant 3.2 ms (attack shape) (`integration_test/rhythm_alignment_test.dart`).

### Audio input — capture Built, analysis Planned (ADR 0011, M11)
- **Built (M11 step A):** `AudioInput` interface (permission, `start`,
  `stop` → `Recording` of mono float samples, `cancel`, `level` stream).
  `RecordAudioInput` implements it on `record` (16-bit PCM in memory, never
  written to disk) with `permission_handler` on iOS/Android. `audio_engine`
  owns the session: *playAndRecord* + measurement mode while recording, back
  to the piano's *playback* configuration afterwards. Callers stop playback
  before recording. Tests use `FakeAudioInput`. Developer check: Audio Lab →
  Mic check.
- **In progress (M11 step B):** `packages/pitch_analysis`, pure Dart:
  `PitchAnalyzer.analyze(samples, sampleRate)` → notes (MIDI, cents,
  timing, confidence), the f0 track, the phrase tuning offset and a verdict.
  pYIN-style tracking (ADR 0011). **Planned:** Playground → Sing (step D).

## Backend — Planned, not started
ADR 0001 reserves `backend/` (Go) and ADR 0004 introduces a Go/PostgreSQL
backend only when a feature needs accounts, sync or sharing. Sync would be a
new data source behind the existing repository interfaces. No API, schema or
auth design exists.

## Error handling
| Kind | Mechanism |
|---|---|
| Expected I/O failure (storage, audio, content) | Repositories return `Result<T>` = `Ok` / `Err(Failure)` (`lib/core/error`). UI shows a message; the lesson keeps working. |
| Invalid musical input | Typed `MusicTheoryException`s from the engine (e.g. triple accidentals). Never silently re-spelled. |
| Programmer errors | May throw; caught by tests. |
| Unreadable stored row | Skipped and left in place so it cannot hide others (ADR 0009). |

## Testing strategy
| Level | Where | Notes |
|---|---|---|
| Engine unit + oracle | `packages/music_theory/test` | Hand tests explain the convention; oracle fixtures from music21 |
| Curriculum | `packages/curriculum/test` | Lesson integrity; every musical claim tested against the engine |
| App unit/widget | `apps/melody_to_music/test` | Cubits (`bloc_test`), pages with fakes (`test/helpers`), accessibility (`test/accessibility_test.dart`), theme contrast |
| Device | `apps/melody_to_music/integration_test` | Real audio engine on macOS (timing, tuning, click/note alignment) |

Gate: `tools/check.sh` (format, analyze `--fatal-infos`, all tests). No CI yet.

## Extensibility
- New lesson → one Dart file + entry in `Curriculum.lessons`; integrity tests
  run automatically.
- New Playground tool → a feature folder + route + `PlaygroundPage` tile.
- New theory concept → engine module + oracle fixtures or explained hand tests
  + a section in `docs/theory-conventions.md` if sources differ.
- Sync → remote data source behind existing repositories (UUIDs and
  timestamps already stored).
- Musical time → integer ticks at PPQ 480 (ADR 0002), when rhythm is needed.
