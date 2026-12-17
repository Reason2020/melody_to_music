# Product — Melody to Music

> Status labels: **Built** = in the code on `main`. **Planned** = stated
> intent, not designed in detail. **Open** = not yet decided (needs the
> product owner).

## Vision
An educational music composition platform for people who **can sing but don't
yet know music theory**. The learning path is:

**understand → experiment → create melodies → build harmony → compose songs**

The app teaches correct, established theory, lets the learner play with it
immediately, and turns it into their own musical decisions. It is a teacher
and a workshop, not a song generator.

## Target users
- **Primary:** adults and teens who sing (choir, shower, karaoke, songwriting
  ideas) and want to write music down, harmonise it and understand why it
  works. No prior theory or instrument skills assumed.
- **Secondary (Open):** instrumentalists who play by ear and want the theory
  behind it. Not a design target yet.

## Product principles
1. **Correct first.** Every musical claim is checked against the theory engine
   and, where possible, an independent oracle (music21). Conventions that vary
   between sources are recorded in `docs/theory-conventions.md`, and lessons
   mention the alternatives.
2. **Facts, conventions and style are kept apart.** Rules of the system (how an
   interval is named) are taught as facts. Tendencies (T → PD → D → T, "a leap
   is followed by a step") are taught as habits of styles, never as laws.
3. **Learn → Experiment → Practice → Apply.** Every lesson follows this loop
   and ends with something the learner makes.
4. **Ear and hand together.** Everything taught can be heard and played on the
   on-screen keyboard.
5. **Mistakes explain themselves and never block progress.** Scores count
   "right first time"; they reward, never gate.
6. **The learner decides.** Composition tools suggest and explain; they do not
   compose for the learner.
7. **Local-first and private.** Works offline; nothing leaves the device in the
   MVP (ADR 0004).
8. **Accessible.** Screen-reader labels, 2× text, contrast in both themes.

## Core user journeys
| Journey | Status |
|---|---|
| Open the app → Learn → follow the next lesson on the path → finish its steps → see stars/XP → next lesson | Built (M4–M9, gamified UI in ADR 0010) |
| Look up a concept in the Playground (keyboard, intervals, scales, chords, progressions, rhythm) and hear it | Built (M3, M5–M8, M10) |
| Build a chord progression in any key, hear it, save it, reopen it later | Built (M8–M9) |
| Compose a short melody under constraints inside a lesson ("start on C, white keys only"), with note values from lesson 11 on, and hear it | Built (lesson Apply steps; rhythm in M10) |
| See who made the piano sound and the music symbols, and every licence | Built (About & credits, from any tab) |
| Review progress, scores, badges | Built (Progress tab) |
| **Sing a melody → see it as notes → harmonise it → arrange it into a song** | Planned (the product's namesake; no design yet) |

## Learning experience (Built)
- 11 lessons in `packages/curriculum`, in teaching order: keyboard and
  alphabet; sharps, flats, half and whole steps; intervals; major and minor
  scales; triads; chords in a key; key signatures; minor keys; seventh chords;
  modes; rhythm (beat, note values, 2/4 3/4 4/4).
- Each lesson: objectives, explanation, keyboard demos, listening, keyboard
  tasks, generated exercises (seeded, explained answers), a quiz, and a
  composition challenge.
- Progress is saved after every step; rewards (XP, levels, 0–3 stars,
  badges) are derived from it (ADR 0010). Lessons are not locked.

## Music Playground (Built)
Free exploration, no scores: Keyboard (names, steps), Intervals, Scales (14
types), Chords (triads, sus, sevenths, inversions), Progressions (Roman
numerals, function, cadences, presets, tempo, save/load), Rhythm (meter,
tempo, note values and rests on a beat grid, metronome).

## Composition Studio (Planned)
A workspace to capture a melody (sung, played or tapped), give it rhythm,
choose chords under it with explained suggestions, and shape it into sections.
Only the in-lesson composition challenges exist today. The scope, input
methods and data model are **Open**; they need a product decision and an ADR
before implementation.

## MVP scope — "Music Theory Playground"
In: keyboard and notes, intervals, major/minor scales, chords, simple
progressions, each taught as learn → experiment → exercise → apply; iOS and
Android (macOS for development); offline. (README, ADR 0004/0005.)

Out of the MVP: accounts, sync, sharing, backend, web, singing input,
Composition Studio.

## Roadmap
Done: M0 foundation · M1 engine core · M2 audio · M3 keyboard · M4 lesson
slice · M5 intervals · M6 scales · M7 chords · M8 progressions · M9 lessons +
polish · M10 rhythm (engine, lesson 11, Playground → Rhythm). Device checks on iPhone/Android are still pending for several
milestones (see `docs/milestones/`).

Next milestones are **Open**. Candidates already named in the repository:
- Mode mixture, Neapolitan and augmented-sixth chords, cadential 6/4
  (`docs/theory-conventions.md` → "To be decided").
- Ties, triplets and compound meter (6/8) in a later rhythm lesson.
- Daily streaks (needs a stored activity log; ADR 0010 → Consequences).
- Singing input (Proposed ADR 0011: record then analyse, pYIN, `record`),
  then the Composition Studio (product vision).
- Accounts, sync and sharing with a Go/PostgreSQL backend (ADR 0004: only
  when a feature needs it).

## Explicit non-goals
- **Generating finished songs for the learner.** Suggestions must be
  explained and chosen by the learner.
- **Teaching non-standard or invented theory.** Only established
  common-practice conventions, with sources.
- **A backend before a feature needs one** (ADR 0004).
- **Web** in the near term (audio latency; ADR 0005).
- **Polyphonic audio transcription** (turning a full recording into notes).
  Singing input, if built, is monophonic. *(Proposed non-goal: confirm.)*
