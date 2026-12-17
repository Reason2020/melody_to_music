# M11 — Singing input: sing a phrase, see it as notes

**Status:** Plan approved (2026-12-17). Step A built, device check on phones
pending; step B (pitch_analysis) built on synthetic signals
(259 tests), real-voice scoring (B5) waits for recordings; D1 (`spellMidi`) built.
Builds on [ADR 0011](../adr/0011-singing-input.md) (Proposed until step A).

## Why now
"Sing a melody, see it as notes" is where the product's name comes from
(PRODUCT.md). The rest of the path is built:
- theory engine;
- lessons 1–11;
- Playground;
- rhythm (M10).

The one missing link is getting the learner's own voice into the app.
Everything after this, such as the Composition Studio and harmonising your
own tune, starts from a melody the learner has sung.

## Who it is for and what changes
For a learner who can sing but can't read or name notes.

**After M11 they can:**
1. Open **Playground → Sing**.
2. Hear an optional starting note.
3. Sing a short phrase (up to 15 s) after a visual count-in.
4. See it as named notes on the keyboard, with how sharp or flat each one was.
5. Play it back as piano.

The app shows what was sung. It never silently "fixes" it: snapping notes to
the key is the learner's choice.

**Out of scope for M11:**
- polyphonic transcription (whole songs, chords);
- live, real-time transcription while singing;
- playing piano or clicks while recording;
- notes in exact rhythm (bars and note values);
- a singing lesson;
- saving sung melodies;
- AirPods/Bluetooth microphones.

These are proposed below as decisions or later milestones.

## Ground truth (Built vs Planned)
| Area | Today | M11 |
|---|---|---|
| `audio_engine` | Playback only (`AudioEngine`, SoLoud). Audio session: `AudioSessionConfiguration.music()` (playback) | Adds `AudioInput` (capture) and owns switching the session to play-and-record |
| Pitch detection | None | New pure-Dart package `packages/pitch_analysis` |
| Permissions | None (no microphone entries in iOS, Android or macOS) | Microphone on all three platforms |
| `music_theory` | Spells notes by interval and scale degree. **No "name this MIDI note in a key" function** | Adds one, with a convention for notes outside the key |
| Persistence | drift saves progressions only. Melodies aren't stored anywhere | Unchanged (saving is proposed for later) |
| Rhythm | Ticks, meters, tempo (M10) | Not used in v1. Note lengths are shown proportionally |

## Plan in four steps
Each step ends with something checkable. **Step A is a gate:** if the device
check fails, we revise ADR 0011 before writing the rest.

### Step A — device check (1–2 days)
**Built:** Audio Lab → **Mic check** (`features/dev/audio_lab/mic_check_section.dart`)
on top of the real `AudioInput` (`record` + `permission_handler`) and the
platform permissions. Builds for iOS (simulator), Android (debug APK; needs
`compileSdk = 37` for permission_handler) and macOS (2026-12-17). Run it on a
**real iPhone and a real Android phone**. It answers the open questions in ADR 0011:
1. **Recording with `record` 7.2.0** (with its own session handling turned
   off) gives clean 16-bit mono audio. Check the sample rate it actually
   records at.
2. **Switching the audio session** (playback → play-and-record → playback):
   - the piano still plays at full volume afterwards, through the speaker, not
     the earpiece;
   - the silent switch behaves as before;
   - nothing freezes. Try flutter_soloud 5.6.0, which fixes an iOS freeze when
     the audio route changes.
3. **CPU cost:** moved to after step B, so it times the real analysis code
   instead of a throwaway copy (criterion 10).
4. **Real voices:** record about 20 short phrases (your voice and at least one
   other, with consent) as test material for Step B. These are annotated by
   hand: when each note starts, and its pitch.

**Outcome:** ADR 0011 is either accepted as it stands, or revised (e.g.
`flutter_recorder` instead of `record`, or MPM instead of pYIN). Results are
recorded in this file.

### Step B — `packages/pitch_analysis` (pure Dart, no runtime dependencies)
**Built (2026-12-17), synthetic signals only.** Measured on an Apple M1:
- **Accuracy:** 70–1000 Hz in 23-cent steps, worst note error 1.6 cents, no
  octave errors (pure, harmonic, weak and missing fundamental).
- **Noise, 60 seeds each:**
  - white 10 dB and breath 10 dB → always correct;
  - white 5 dB and breath 7 dB → always "too noisy";
  - never wrong notes.
- **Speed:** 15 s at 44.1 kHz in 281 ms (AOT).

Additions to the plan: a 2.5 kHz low-pass before YIN, against octave errors on
bright voices. Known limits: the same pitch sung twice legato with no gap is
one note. Notes under 80 ms are dropped (70 ms dropped, 80 ms kept, clean); pitches above 1000 Hz (C6) give no note, never one an octave down. Review fixes applied (2026-12-17).
This can run alongside Step C.
- **Input:** `Float32List` samples (−1…1) and a sample rate.
- **Output:** `SungNote`s, each with a MIDI number, how many cents sharp or
  flat it was, start and end time, and how confident the detection is. Plus
  the pitch curve (`F0Track`) for drawing and debugging.
- **Pipeline:**
  1. downsample to 16 kHz;
  2. pYIN-style pitch tracking (YIN candidates + HMM/Viterbi) with a 10 ms hop
     over 70–1000 Hz;
  3. decide which frames are sung and which are silence;
  4. split into notes: vibrato stays one note, slides into a note are trimmed,
     notes < 80 ms are dropped;
  5. estimate how far out of tune the whole phrase is;
  6. round each note to the nearest semitone.
- **No spelling and no rhythm in this package.** Spelling comes from
  `music_theory` (ADR 0002). Ticks come later.

### Step C — capture, session and permissions (`audio_engine` and platform files)
This can run alongside Step B.
- **`AudioInput` interface:**
  - `permission` (`granted` / `denied` / `permanentlyDenied` / `undetermined`);
  - `requestPermission()`;
  - `start()`;
  - `stop()` → PCM and sample rate;
  - a `level` stream for the level meter.

  The `record`-based implementation lives in `src/record/`.
- **One owner of the session:** `audio_engine` switches to play-and-record
  (iOS: `defaultToSpeaker`, measurement mode, no Bluetooth) only while the Sing screen
  is recording, and back to playback afterwards. Piano playback is stopped
  first.
- **Platform files:**
  - iOS and macOS `Info.plist`: `NSMicrophoneUsageDescription` (the reason
    text is below);
  - macOS entitlements: `com.apple.security.device.audio-input`;
  - Android: `RECORD_AUDIO`.
- **Permission:** asked only when the learner first taps **Record**.

  **If denied:**
  - a friendly explanation;
  - an "Open Settings" action, which needs a decision (question 9);
  - the rest of the app keeps working.
- **DI:** registered in `lib/app/di/injection.dart`. Tests use a
  `FakeAudioInput` that plays back prepared samples.

### Step D — Playground → Sing (app feature) and spelling in `music_theory`
- **Engine:** `MusicalKey.spellMidi(int midi)` (**Built**):
  - notes in the key take the key's scale spelling;
  - notes outside the key follow a convention to approve (question 3b);
  - tested against music21 fixtures.
- **App:** `lib/features/playground/sing/` with `domain`, `application`
  (`SingCubit`) and `presentation`. The states:
  1. idle;
  2. permission needed;
  3. reference note (optional);
  4. count-in (visual: 3-2-1);
  5. recording, with the level meter and time left;
  6. analysing;
  7. result: notes on the keyboard and as a list of names with a sharp/flat
     indicator such as "+20 cents", plus Play, Sing again and "Snap to key";
  8. error: nothing heard / too quiet / too noisy, each with a tip.
- **Accessibility:**
  - results are readable as text ("E4, 15 cents flat");
  - the level meter has a label;
  - the result doesn't rely on colour alone;
  - passes `accessibility_test.dart` at 2× text, in light and dark.
- **Note lengths:** drawn in proportion to how long they were sung, with no
  note values yet (question 2).

## Dependencies and decisions (approval needed)
| Item | Kind | Status |
|---|---|---|
| `record` 7.2.0 (BSD-3-Clause) | New dependency in `audio_engine` | In ADR 0011. Final after Step A |
| `packages/pitch_analysis` | New package (package boundary) | In ADR 0011 |
| flutter_soloud 5.5.2 → 5.6.0 | Version bump | If Step A needs it |
| `permission_handler` 13.x (MIT) **or** a smaller "open settings" package | New dependency | **Question 9** |
| `MusicalKey.spellMidi(midi)` and how notes outside the key are named | New theory convention | **Question 3b**: needs a conventions entry and approval |
| Microphone permission | Platform permission | Covered by ADR 0011. Reason text to approve (below) |
| librosa cross-check in `tools/pitch_oracle/` (Python, dev only, like the theory oracle) | Dev tool | **Question 10** |
| Saving sung melodies | drift schema change | Proposed **later** (question 7) |

**Proposed microphone reason text** (iOS and macOS):
"Melody to Music listens while you sing so it can show your melody as notes.
Recordings stay on this device."

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Pure tones and synthetic voices from 70–1000 Hz are detected within ±10 cents, with no octave errors | `pitch_analysis` tests: `f0_tracker_test.dart` |
| 2 | Vibrato (±50 cents) stays one note; slides into notes are trimmed; repeated same-pitch notes split at breaks; notes < 80 ms are dropped | `segmenter_test.dart` (synthetic signals) |
| 3 | Silence, breath and noise (10 dB SNR) give no false notes. At 5 dB SNR it says "too noisy" rather than guessing | `voicing_test.dart` |
| 4 | A phrase sung 30 cents flat throughout is still read as the right notes, and the tuning offset is reported | `tuning_test.dart` |
| 5 | On the recorded test phrases: F-measure ≥ 0.8 (onset ±50 ms, pitch ±50 cents) | `recorded_fixtures_test.dart` + annotations in `test/fixtures/` |
| 6 | Notes of the key match music21 for all 42 keys and every MIDI note 21–108; notes outside the key follow the convention (property tests over every key) | `key_spell.json` (2,463 cases) + `key_spell_test.dart` — **Built** |
| 7 | The Sing screen goes from permission to result, and handles "denied", "too quiet" and "nothing heard" | `sing_cubit_test.dart` (bloc_test, `FakeAudioInput`), `sing_page_test.dart` |
| 8 | The Sing screen passes the accessibility suite | `accessibility_test.dart` |
| 9 | After a recording, the piano plays at normal volume through the speaker; the silent switch behaves as before | **Device check** (iPhone + Android) |
| 10 | Analysing 15 s takes < 1 s on a mid-range phone | **Device check** (timed in the app's debug log) |
| 11 | `tools/check.sh` passes (includes the new package) | Gate output |

## Tasks
| # | Task | Files | Agent | Parallel |
|---|---|---|---|---|
| A1 | Device-check screen: `record` + session switching + throwaway pYIN timing | `features/dev/mic_check/` (removed after), `audio_engine` (draft) | audio-dsp-specialist | — (gate) |
| A2 | Record and annotate about 20 sung phrases | `packages/pitch_analysis/test/fixtures/` | you + audio-dsp-specialist | after A1 |
| A3 | Update ADR 0011 with the results → Accepted or revised | `docs/adr/0011-…`, `DECISIONS.md` | main session | after A1 |
| B1 | Create the package: pubspec, analysis options, add to the workspace, add to `tools/check.sh` | `packages/pitch_analysis/`, root `pubspec.yaml`, `tools/check.sh` | main session | first in B |
| B2 | Synthetic signal generator for tests (tones, vibrato, slides, noise, weak fundamental) | `pitch_analysis/test/support/` | test-engineer | ✓ with B3 |
| B3 | Downsampler, YIN candidates, HMM/Viterbi pitch tracking, voicing | `pitch_analysis/lib/src/f0/` | audio-dsp-specialist | ✓ with B2 |
| B4 | Note splitting, tuning offset, rounding to MIDI | `pitch_analysis/lib/src/notes/` | audio-dsp-specialist | after B3 |
| B5 | Scoring on the recorded test phrases (F-measure) | `pitch_analysis/test/` | test-engineer | after A2, B4 |
| C1 | `AudioInput` interface, `record` implementation, session ownership | `packages/audio_engine/lib/src/` | audio-dsp-specialist | ✓ with B (different package) |
| C2 | Platform permissions and reason text | `ios/`, `macos/`, `android/` manifests, plists, entitlements | main session | ✓ with C1 |
| C3 | DI registration, `FakeAudioInput` | `lib/app/di/injection.dart`, `test/helpers/` | main session | after C1 |
| D1 | Convention for naming notes in a key: proposal → approval → `MusicalKey.spellMidi` + music21 fixtures (**Built**) | `docs/theory-conventions.md`, `music_theory`, `tools/theory_oracle` | dart-music-engine-specialist | ✓ with B and C |
| D2 | Structure review of the Sing feature (cubit states, where the session switch happens) | — (advice) | flutter-architect | before D3 |
| D3 | `SingCubit`, Sing page, result view, Playground tile, route | `features/playground/sing/`, `app_router.dart` | main session | after B4, C3, D1 |
| D4 | Learner-facing wording: tips, error messages, cents explained simply | `sing/presentation/` | music-theory-educator | ✓ with D3 (strings file) |
| D5 | Code review and fixes | — | code-reviewer | last |
| D6 | Docs: ARCHITECTURE, DEVELOPMENT (record fixtures), PRODUCT roadmap, CLAUDE.md roadmap, this file | docs | main session | last |

## Tests
- **`pitch_analysis` (deterministic, pure Dart):**
  - pure and harmonic tones across the range;
  - weak fundamental;
  - vibrato at 5–7 Hz ±50 cents;
  - slides;
  - real octave jumps (must stay octaves, not errors);
  - repeated staccato notes;
  - silence;
  - breath noise;
  - white noise at 20 / 10 / 5 dB SNR;
  - clipping;
  - very low (bass E2) and very high (soprano B5) voices; the range ends at 1000 Hz, just below C6, and a
    C6 must give no note rather than C5;
  - an empty or < 100 ms recording;
  - a sample rate other than 16 kHz.
- **Recorded fixtures:** about 20 annotated phrases, scored note by note.
- **Optional librosa cross-check:** like the theory oracle.
- **Engine:** `MusicalKey.spellMidi` music21 fixtures for every key and every MIDI note,
  plus hand tests for the notes-outside-the-key convention.
- **audio_engine:** an `AudioInput` contract test against a fake. The real
  implementation is tested on devices only.
- **App:**
  - `SingCubit` with bloc_test, covering every state and error;
  - widget tests for the page and result;
  - the accessibility suite;
  - a macOS integration test that records from the Mac microphone and shows
    the result screen (no accuracy claim).
- **Device checks:** criteria 9 and 10, plus listening to and reading the
  results on an iPhone and an Android phone.

## Decisions (product owner, 2026-12-17)
All recommendations below were accepted ("accept all"). ADR 0011's seven
questions are 1–7.
1. **Monophonic only; polyphonic transcription stays a non-goal?** *Recommend: yes.*
2. **Rhythm in v1:** notes in order with proportional lengths, or real note
   values in bars (needs a tempo and a count-in click, and quantising)?
   *Recommend: proportional lengths in M11; note values in a later
   milestone.*
3. **Key for naming the notes:**
   a. Does the learner pick it, or does the app guess it? *Recommend: the
   learner picks, defaulting to C major, with a hint "your melody fits
   G major well" as a later idea.*
   b. How are notes outside the key named? *Recommend: by the key signature's
   direction, with sharps in sharp keys and flats in flat keys. Sharps in
   C major/A minor. This is a convention (not a fact) and goes into
   `docs/theory-conventions.md`.*
4. **Correction:** show what was sung with cents, plus an optional "Snap to
   key" button? *Recommend: yes. Snapping is the learner's choice and can be
   undone.*
5. **Play a starting note before recording?** *Recommend: yes, optional,
   default on (helps people find a comfortable pitch).*
6. **Support the AirPods microphone?** It makes Bluetooth playback quality
   drop. *Recommend: not in v1. The phone's own microphone only.*
7. **Keep recordings, or analyse and throw away?** *Recommend: throw the audio
   away after analysis. Keep only the notes on screen until you leave (saving
   melodies is a later milestone with a drift table).*
8. **Where does Sing live?** *Recommend: Playground → Sing in M11. A lesson
   12 "Sing it, see it" comes once accuracy has been checked on real voices.*
9. **"Open Settings" when the microphone is denied:** add `permission_handler`
   (MIT, widely used, also checks permission status), or only explain in
   text? *Recommend: `permission_handler`.*
10. **librosa cross-check tool** (Python, dev machine only)? *Recommend: yes,
    as an extra check, not as the main proof (synthetic tests and your
    annotated recordings are).*
11. **Test recordings:** can your voice (and maybe one or two others, with
    consent) be committed to the repo as test fixtures? *Recommend: yes, short
    clips, 16 kHz mono, a few MB in total.*
