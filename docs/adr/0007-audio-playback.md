# 0007 — Audio playback: SoLoud with a sampled piano

**Status:** Accepted (2026-12-14). On iPhone the latency felt minimal (user test, 2026-12-14). Android: plays without errors on an Android 16 emulator (Pixel 8 Pro, 2026-12-17); latency on a real Android phone is not yet tested.

## Context
Learning by ear needs instant, polyphonic, in-tune playback, and progressions
and the metronome need steady timing.

## Options considered
| | flutter_soloud 5.5.2 | flutter_midi_pro 4.0.17 |
|---|---|---|
| Engine | SoLoud + miniaudio on every platform (zlib/MIT) | Apple AVAudioUnitSampler on iOS/macOS, **FluidSynth (LGPL-2.1)** on Android, downloaded at build time |
| Same sound on all platforms | Yes | No |
| Sample-accurate scheduling | Yes (`playScheduled` on the engine clock) | Android only; none on iOS/macOS |
| Instrument | Our own samples, pitch via playback speed | SoundFont (SF2) |

`just_audio`/`audioplayers` are media players and were not considered for note playback.

## Decision
- `packages/audio_engine` exposes a small `AudioEngine` interface. Features
  depend only on it; `SoloudAudioEngine` is registered in the app's DI.
- Live notes use `play()` (next buffer); chords, sequences and clicks use
  `playScheduled()` against `getEngineTime()`.
- Output buffer: 512 frames (11.6 ms at 44.1 kHz). 64 voices.
- Instrument: **Salamander Grand Piano V3** (CC BY 3.0, credited in-app and in
  `assets/CREDITS.md`): 30 recordings (every minor third, A0–C8), one velocity
  layer, mono Ogg, 884 KB in total. Notes in between are pitch-shifted by at most ±1 semitone.
- **Tuning**: the recordings are stretch-tuned like a real piano; one is a
  near-semitone off (the "C8" file sounds at C♯8). Per-recording corrections,
  measured by FFT (`tools/audio_assets/measure_pitch.py`), make the playback
  12-TET at A4 = 440 Hz from A2 up. Below A2 the recordings are left as they are,
  because a fundamental measurement is unreliable there.
- The iOS audio session is set to *playback* (`audio_session`, "music"
  preset), so the piano still sounds when the silent switch is on.

## Measurements (macOS, MacBook built-in output, 2026-12-14)
Measured by capturing the engine's mixed output (`integration_test/`):
- Loading all samples: 333–483 ms; `noteOn` call: median 8–9 µs.
- Scheduled timing: repeated notes and clicks land at exactly the nominal spacing
  (500.00 / 250.00 ms; error < 0.01 ms). A `Dart Timer` playing the same clicks
  was off by ±6.2 ms (buffer quantisation).
- Different piano notes vary by ≤ 1.2 ms in perceived onset (attack shape),
  well below what anyone can hear.
- Output pitch after correction: within ±0.15 cents of 12-TET for every
  note checked (C3–C8).
- Software buffer 11.6 ms + reported hardware output latency 4.1 ms.

## Not yet verified
- Touch-to-sound latency and sound quality on an Android phone (iPhone: latency felt minimal).
- Android build/runtime (Android SDK licences not yet accepted on the dev machine).
- Memory on low-end Android devices (samples are decoded into RAM).

## Notes
- 2026-12-17: the piano credit is now visible in the app on **About &
  credits** (opened from every tab), which also links to the full licence
  list. Before that it was only registered with Flutter's licence registry,
  with no screen showing it.
- 2026-12-17 (M10): two separate `schedule` calls, and `schedule` plus
  `scheduleClicks`, share the engine clock (measured on macOS,
  `integration_test/rhythm_alignment_test.dart`); no interface change needed.
