# M10 — Rhythm and musical time (M10a) · singing-input research (M10b)

**Status:** Done in code (2026-12-17); reviewed and review findings fixed; listening check on a device pending.

## Why now
Every later step of the vision needs durations: a sung melody has rhythm,
and the Composition Studio arranges notes in time. Today melodies are
pitch-only and played at a fixed 450 ms per note. ADR 0002 already fixes the
model (integer ticks, PPQ 480); nothing implements it.

M10b ran in parallel and produced only a Proposed ADR for singing input,
[ADR 0011](../adr/0011-singing-input.md) (no app code): record then analyse,
own pYIN-style pitch tracking in a new pure-Dart package, `record` for
capture, no playback while recording. It needs a device check and answers to
its open questions before M11.

## M10a scope
1. **Engine** (`music_theory`, new `src/time/`):
   - Note values whole … sixteenth, single dots, rests; lengths in ticks at
     PPQ 480 (whole 1920, half 960, quarter 480, eighth 240, sixteenth 120;
     dotted = ×1.5).
   - `TimeSignature` (2/4, 3/4, 4/4 taught; 6/8 and other simple/compound
     meters modelled): ticks per bar, beat count, beat length, simple vs
     compound, downbeats. (Strong/weak beats are a tendency: lesson text,
     not engine.)
   - `Tempo` (BPM) converting ticks ↔ time with integer arithmetic.
   - A timed melody value (note or rest + length) with bar checks: full,
     under, over; where each note falls in the bar.
   - Ties and triplets are **out** of M10 (later).
   - Names avoid Dart's `Duration` (e.g. `NoteValue`, `RhythmicValue`).
2. **Proof:** music21 oracle fixtures (`duration.Duration.quarterLength`,
   `meter.TimeSignature` bar length, beat count/duration, classification)
   plus hand tests for conventions.
3. **Lesson 11, "Rhythm: beat, note values and meter"** (after lesson 10,
   so existing lessons keep their numbers): steady beat; note values as
   halves of each other; rests; dots; 2/4, 3/4, 4/4 and how they feel;
   tempo. Experiment: hear note values over the metronome. Practice: which
   rhythm did you hear (choice), how many beats (choice), complete the bar
   (build). Apply: compose a melody whose rhythm fills two bars of 4/4.
4. **Rhythm in composition challenges:** the learner picks a note value for
   each note; playback uses the rhythm at a tempo. New rhythm rules (fills
   N bars, ends on a long note, …); existing pitch rules unchanged.
5. **Playground → Rhythm** (proposed): choose a meter and tempo, build a bar
   from note values, play it with the metronome.
6. **Display:** a beat grid plus note symbols from the Bravura font
   ([ADR 0012](../adr/0012-rhythm-display-and-music-font.md), Proposed).

## Decisions made (product owner, 2026-12-17)
1. **American** note-value names (whole, half, quarter, eighth, sixteenth);
   British names mentioned once as the alternative.
2. Rhythm is shown as **both** a grid and note symbols (ADR 0012).
3. Lesson 11 teaches **2/4, 3/4, 4/4**; 6/8 and compound meter come in a later
   lesson (the engine models them already).
4. "Tap the rhythm" exercise: **later**, after device timing checks.
5. Rhythm conventions accepted (2026-12-17): tempo in compound meter counts
   the dotted beat (6/8 at ♩. = 60); 3/8 is simple triple.
6. ADR 0012 accepted: the unmodified Bravura font ships with the app.
7. Lesson 11's permanent id is `rhythm.basics`.

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Note values, dots, rests and meters give the right tick lengths | music21 fixtures `rhythmic_values.json`, `time_signatures.json` + `test/time/time_test.dart` |
| 2 | Bar fill and beat position are computed exactly (integers only) | `time_test.dart` (bar boundaries, crossings, 6/8 vs 3/4) |
| 3 | Tempo converts ticks to time exactly, no drift | `tempi.json` (312 cases, ≤ 0.5 µs of music21); `rhythm_playback_test.dart` (70 BPM over 64 bars) |
| 4 | Lesson 11 runs the full loop; every claim tested against the engine | `lesson11_content_test.dart`, `all_lessons_flow_test.dart` |
| 5 | Compositions with rhythm play back in time; pitch-only ones unchanged | `rhythm_block_views_test.dart`, `learn_cubits_test.dart` (fake engine); `rhythm_alignment_test.dart` (macOS) |
| 6 | New screens pass the accessibility suite (lesson 11, Rhythm tool, About) | `accessibility_test.dart` |
| 7 | `tools/check.sh` passes | 13,590 theory · 411 curriculum · 10 audio · 245 app tests |

## What was added
- **Engine** `music_theory/src/time/`: `NoteValue`, `RhythmicValue`,
  `TimeSignature`, `Tempo`, `TimedSequence` → `BarLayout`; conventions in
  `docs/theory-conventions.md` → Rhythm and meter; music21 limits for 3/8 and
  1/x recorded in ADR 0006.
- **Curriculum:** `RhythmRef`, `RhythmSpec`, `RhythmDemoBlock`, rhythm
  questions (hear, count beats, complete the bar), `RhythmRule`s, teaching
  text from the engine; **lesson 11 `rhythm.basics`**.
- **App:** rhythm playback with metronome and count-in, the beat grid, note
  symbols in the Bravura font next to their names, rhythm in lesson blocks
  and compositions, **Playground → Rhythm**, and **About & credits** (piano
  and font credits, all licences).

## Measurements (macOS, 2026-12-17)
- Two separate `schedule` calls: 300.00 ms apart in 6 of 6 trials (shared
  engine clock).
- Click → piano note due 300 ms later: constant 303.22 ms (the piano's attack
  reaches the detection threshold ~3 ms later than the click); no interface
  change needed.

## Notes and follow-ups
- Without a staff line the whole and half rest symbols look alike; their
  names are always shown beside them. A later lesson can show them on a line.
- Lesson 11 cites Open Music Theory pages confirmed via search (the site
  blocks automated fetching) and Kostka/Payne's rhythm chapter from memory:
  check the references by hand.
- Lesson 11 includes the opening of "Ode to Joy" (public domain) as a dotted
  rhythm in a real tune.
- Not yet heard on iPhone/Android: metronome accent audibility, overall feel.

## Review (2026-12-17)
The code-reviewer's findings and what was done:
- **Blocker — bar-fill suggestions.** "For example …" was greedy over every
  value, ignoring the palette and barlines (it suggested a dotted whole note
  in lesson 11, a whole note in 3/4). `explainBarFill` now takes the palette
  the learner can use and suggests bar by bar (rest of the current bar,
  then whole bars), so no suggested value crosses a barline; without a
  palette, or if the palette cannot make it, no example is given.
- **Major — playback tail.** After the last event, clicks to the end of the
  bar and the ringing last note could no longer be stopped, and Play
  re-enabled while clicks still sounded. Handles are now kept until the next
  play/stop/dispose, and playback ends at the later of the last event and
  the last click.
- **Accepted — highlight vs lead-in.** The highlight starts when Play is
  pressed; the real engine starts sound after its 50 ms scheduling lead-in,
  so the highlight leads by about 50 ms. The lead-in is not on the
  `AudioEngine` interface; the highlight is cosmetic.
- **Minor/nits fixed:** `TimeSignature.parse` throws the typed exception for
  over-long numbers; "often sounds more finished" (a tendency); lesson 11
  scopes "the top number counts beats" to simple meters; beat-count options
  are shuffled so the answer moves; explorer tests close their cubits;
  Play/Stop buttons and composition chips have spoken labels; the grid
  reuses the curriculum's `beatsText`; a built bar plays at the question's
  own tempo and pitch.
- **Not a bug:** driving the explorer cubit directly in a test needs two
  pumps (async state delivery); there is one cubit per route.

## Design (flutter-architect, 2026-12-17)
- **Curriculum:** lessons stay `const`, so rhythms are declared as a const
  `RhythmRef` (events + meter + bpm) whose getters build the engine values,
  like `ScaleRef`/`ProgressionRef`. New `RhythmDemoBlock` (hear rhythms over
  the metronome). `CompositionBlock` gains optional `rhythm` (`RhythmSpec`:
  meter, bpm, bars, value palette) and `rhythmRules`; null = today's
  behaviour. Exercise questions may carry a rhythm to play; a new
  `RhythmBuildQuestion` checks "complete the bar" by `fillOf`, accepting any
  exact fill.
- **Rhythm rules are separate from pitch rules.** `MelodyRule` keeps
  `problemWith(List<int>)`; new sealed `RhythmRule.problemWith(BarLayout)`
  (fills N bars, ends on a long note, uses a value, includes a rest). A note
  crossing a barline is always reported (no ties yet). The 10 existing
  lessons are untouched.
- **Backing chords are out of scope for compositions with rhythm** in M10
  (backing means one chord per note); an integrity test enforces it.
- **Playback** lives in the app (`shared/music_ui/rhythm_playback.dart`):
  `planRhythm` turns a sequence + tempo into `ScheduledNote`s from absolute
  ticks; `RhythmPlayer` adds metronome clicks and a highlight that follows
  uneven note starts.
- **Display:** `RhythmGrid` is display-only (eighth notes would be smaller
  than the 48 px tap target); editing uses chips and a value palette.
  `NoteSymbol` showed words until the Bravura asset was approved; since
  ADR 0012 was accepted it shows the Bravura symbol next to the name.
- **Risk to check on device:** `schedule` and `scheduleClicks` read the engine
  clock separately; if clicks and notes drift apart, the `AudioEngine`
  interface changes (ADR needed).

## Tasks
| Step | What | Who | After |
|---|---|---|---|
| A | Curriculum types: `RhythmRef`, `RhythmDemoBlock`, `RhythmSpec`, `RhythmRule`, rhythm questions and generators, teaching text; app switch stub | agent | — |
| B | Shared app pieces: `planRhythm`, `RhythmPlayer`, `RhythmGrid`, `NoteSymbol`, spoken labels, fake engine records clicks | agent | — (parallel with A) |
| E | Lesson 11 content + content test (not yet in `Curriculum.lessons`) | music-theory-educator | A; lesson id confirmed |
| C | Playground → Rhythm | main session | B |
| D | Learn feature: rhythm demo view, exercise and composition cubits, flow tests | main session | A, B |
| — | Register lesson 11, `tools/check.sh`, macOS click-alignment test, docs, review | main session, code-reviewer | all |
