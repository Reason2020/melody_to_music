# audio_engine

Note playback for Melody to Music: the `AudioEngine` interface and its
implementation, `SoloudAudioEngine` (SoLoud with a sampled piano). App features
depend on the interface only; tests use a fake.

```dart
await engine.initialize();
final voice = engine.noteOn(60);
engine.noteOff(voice);
engine.schedule([
  const ScheduledNote(
    midi: 60,
    offset: Duration.zero,
    duration: Duration(milliseconds: 500),
  ),
]);
```

`schedule` puts a whole phrase on the audio clock at once, so rhythm does not
depend on Dart timers.

Design: ADR 0007. Samples and licences: `assets/CREDITS.md`
(`registerAudioLicenses` adds them to the app's licence page). Scripts that
build and measure the samples: `tools/audio_assets`.

Unit tests: `fvm flutter test`. Tests with real sound run on a device from
`apps/melody_to_music/integration_test`.
