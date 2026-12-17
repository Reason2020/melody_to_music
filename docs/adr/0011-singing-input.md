# 0011 — Singing input: record a sung phrase, then turn it into notes

**Status:** Proposed (2026-12-17). Research spike M10b; capture and analysis built in M11
steps A–B (synthetic signals only). Needs a
1–2 day device check (iPhone + Android) before acceptance.

## Context
The product's namesake journey starts with "sing a melody, see it as notes"
(PRODUCT.md). Today `audio_engine` only plays audio: there is no recording,
no microphone permission and no pitch detection.

A sung melody is **monophonic**: one pitch at a time, with vibrato, scoops,
breath and an imperfect tuning reference. About 10–15 % of untrained singers
are more than a semitone off (Pfordresher & Brown 2007; criteria vary, one
study flags 31 %). So the app must transcribe what was sung (with cents) and
not silently correct it. Transcribing full polyphonic recordings is a
different, much harder problem and a non-goal.

Constraints: offline and private (ADR 0004); iOS + Android, macOS for
development (ADR 0005); iOS audio session is *playback* today (ADR 0007);
avoid copyleft native code (ADR 0007); spelling comes from `music_theory`,
never from audio (ADR 0002).

A quick spike (throwaway pure-Dart YIN and MPM, AOT, Apple M1, synthetic
8-harmonic voice, 46 ms window, 10 ms hop) measured:
- 16 kHz: about 0.2 ms per frame, so about 0.18 s to analyse 10 s of audio. At 44.1 kHz it is about 7× slower, so downsample first.
- Clean tones, weak fundamental, vibrato (±50 cents) and glides: within about 0–9 cents, with no octave errors.
- White noise at about 5 dB SNR:
  - plain YIN with a hard threshold marked every frame unvoiced;
  - with the paper's fallback, YIN made 174 of 194 gross errors;
  - MPM was within 50 cents on 100 % of frames.

These are synthetic signals; phone CPU and real voices are **not measured**.

## Alternatives considered
| Topic | Option | Verdict |
|---|---|---|
| Timing | **Record, then analyse** (phrase ≤ 15 s) | Chosen: allows whole-phrase smoothing and tuning estimate; no latency budget |
| | Real-time transcription | Later: causal smoothing only, more complexity, little gain for "see my notes" |
| f0 method | **pYIN-style** (YIN candidates + HMM/Viterbi; Mauch & Dixon 2014), own pure-Dart code from the papers | Chosen |
| | Plain YIN | Rejected: failed in noise in the spike |
| | MPM (McLeod) | Kept as a fallback if real-voice fixtures favour it |
| | CREPE / SPICE / SwiftF0 (neural) | Later: native ML runtime and app size. SwiftF0 is MIT and 14k params, so it is the first to revisit |
| | PESTO | Rejected: LGPL-3.0 code |
| Dart packages | pitch_detector_dart 0.0.7 | Rejected: YIN only; ported from TarsosDSP (GPL-3.0 today), provenance unclear |
| | flutter_pitch_detection 1.3.1 | Rejected: Android only; wraps TarsosDSP |
| Capture | **`record` 7.2.0** (BSD-3) with its session management turned off | Chosen, pending the device check: mature, raw PCM16 stream, iOS session behaviour read in source |
| | `flutter_recorder` 2.1.0 (Apache-2.0, the flutter_soloud author) | Fallback: echo cancellation and f32, but its README still marks iOS/macOS "under test" |
| | mic_stream | Rejected: GPL-3.0 |
| | flutter_audio_capture | Rejected: no macOS |
| Play while recording | Not in v1 | Piano and clicks leak into the mic (false onsets, wrong pitches); echo cancellation colours the signal |

## Decision
- **New pure-Dart package `packages/pitch_analysis`** (no Flutter, no
  runtime dependencies, like `music_theory`).
  - **Input:** mono PCM samples and a sample rate.
  - **Output:** notes, each with a MIDI number, cents offset, start and end sample, and confidence, plus the f0 track for UI and debugging.
  - **Pipeline:**
    - downsample to 16 kHz;
    - pYIN-style f0 with a 10 ms hop over 70–1000 Hz;
    - voicing;
    - note segmentation: vibrato stays within one note, glides are trimmed, very short notes are dropped;
    - a global tuning offset;
    - rounding to MIDI.
  - **Not in the package:** spelling (from `music_theory` with a key) and ticks (once a tempo exists, M10).
- **Capture behind an `AudioInput` interface in `packages/audio_engine`**
  (permission state, start, stop returning PCM, input level), implemented
  with `record` and registered in DI. App tests use a fake.
- **`audio_engine` is the single owner of the audio session.**
  - Normally: *playback*.
  - While the singing screen is open: *playAndRecord*, with `defaultToSpeaker` and Measurement mode (no Bluetooth: M11 decision 6).
  - `record`'s own session management is turned off.
- **No playback while recording in v1.** A reference note may play before
  recording starts; the count-in is visual.
- **Permissions:**
  - Platform setup: microphone usage text in the iOS and macOS Info.plist, the macOS `audio-input` entitlement, Android `RECORD_AUDIO`.
  - Ask on first use only.
  - If denied: explain, offer an "Open Settings" action, and keep the rest of the app working.
  - Recordings stay on the device.

## Consequences
- **Deterministic tests on synthetic signals:**
  - tones across 70–1000 Hz;
  - vibrato and glides;
  - silence, breath and noise at set SNRs;
  - a weak fundamental;
  - real octave leaps;
  - a detuned phrase;
  - repeated staccato notes.

  Plus annotated recorded fixtures, scored note by note (onset ±50 ms, pitch ±50 cents), with a proposed F-measure ≥ 0.8. An optional `librosa.pyin` cross-check in `tools/` would work like the theory oracle.
- **Device checks needed** because the iOS category changes while recording: speaker routing, the silent switch, Bluetooth (HFP lowers playback quality), and piano volume afterwards. Consider flutter_soloud 5.6.0, which fixes an iOS freeze on route changes.
- **Not yet verified:**
  - `record` and SoLoud working together on an iPhone and an Android phone;
  - phone CPU cost;
  - accuracy on real untrained voices.

## Open questions for the product owner
Answered 2026-12-17 (recommendations accepted). The answers are in
[M11](../milestones/M11-singing-input.md) → Decisions: monophonic only;
proportional lengths in v1; the learner picks the key; cents shown plus
optional "Snap to key"; optional starting note; no Bluetooth microphone in
v1; audio discarded after analysis. The status stays Proposed until the
device check (M11 step A).

1. Monophonic only; polyphonic transcription stays a non-goal?
2. v1 rhythm: notes in order with proportional lengths, or durations in ticks (needs M10 and a tempo/count-in UX)?
3. Key for spelling: learner picks it, or the app estimates it?
4. Correction: show what was sung with cents, plus an optional "snap to key"?
5. Play a starting reference note before recording?
6. Support the AirPods microphone (forces lower-quality Bluetooth playback)?
7. Keep recordings, or analyse and discard?

## Sources (accessed 2026-12-17)
- **Packages:**
  - pub.dev pages for record 7.2.0, flutter_recorder 2.1.0 (and changelog), mic_stream 0.7.2, flutter_audio_capture 1.1.12, pitch_detector_dart 0.0.7, flutter_pitch_detection 1.3.1, flutter_soloud changelog (5.6.0), flutter_litert 4.5.0, permission_handler 13.1.1, fftea 1.5.0+1.
  - `llfbandit/record` source `IosAudioEnvironment.swift`.
  - `alnitak/flutter_recorder` README.
  - Licences from GitHub: TarsosDSP GPL-3.0; CREPE MIT; PESTO LGPL-3.0; basic-pitch Apache-2.0; SwiftF0 MIT.
- **Papers:**
  - de Cheveigné & Kawahara 2002 (YIN)
  - Mauch & Dixon, ICASSP 2014 (pYIN)
  - Mauch et al., TENOR 2015 (Tony)
  - McLeod & Wyvill 2005 (MPM)
  - Kim et al., ICASSP 2018 (CREPE)
  - Gfeller et al. 2020 (SPICE)
  - Riou et al., ISMIR 2023 (PESTO)
  - Nieradzik 2025 (SwiftF0)
  - Molina et al., ISMIR 2014
  - Pfordresher & Brown 2007
  - Dalla Bella et al. 2007
- **Platform docs:**
  - Apple Audio Session Programming Guide (categories), Apple developer forum thread 713197.
  - Android audio latency guide, CDD 5.11 (unprocessed capture).
