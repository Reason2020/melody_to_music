---
name: audio-feature-development
description: Develop or plan audio features — playback and scheduling through AudioEngine, metronome, latency and tuning work, and the planned recording, pitch detection, singing-to-notes and MIDI features — with platform, latency, accuracy and testing considerations. Use when adding audio recording, pitch detection, MIDI or any audio processing.
---
# Audio feature development

Background: ADR 0007, `ARCHITECTURE.md` → Audio. Delegate research and
implementation to the `audio-dsp-specialist` agent.

1. **Classify the work.**
   - *Playback/scheduling* (Built area): change `packages/audio_engine`
     behind the `AudioEngine` interface; features never touch SoLoud.
   - *Input/analysis* (recording, pitch detection, audio→notes; **not
     built**): research first, then an ADR via `architecture-decision`,
     then code. State clearly whether the problem is **monophonic** (a sung
     line) or **polyphonic** (full recordings; proposed non-goal).
2. **Evaluate options** in a table: technique, package and version,
   iOS/Android/macOS support, licence, latency, accuracy on real voices,
   CPU/battery, maintenance. Cite sources; mark what was not verified.
3. **Platform checklist**: audio session category (iOS *playback* today; a
   recording session changes it), microphone permission text and denial
   path, Android not yet verified (ADR 0007), sample rate and buffer size.
4. **Latency and accuracy budget**: state targets and measure them
   (`integration_test/` on macOS; `tools/audio_assets/` scripts; device
   checks on iPhone/Android noted as pending if not done).
5. **Theory boundary**: audio produces MIDI numbers or frequencies; spelling
   and key context come from `music_theory`.
6. **Tests**: app tests use `FakeAudioEngine`; real-engine behaviour in
   `integration_test/`; DSP algorithms get deterministic tests on synthetic
   signals (known frequencies, vibrato, silence, noise).
7. **Verify**: `tools/check.sh` and
   `cd apps/melody_to_music && fvm flutter test integration_test -d macos`;
   report real output and which devices were not tested.
