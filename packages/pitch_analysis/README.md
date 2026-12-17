# pitch_analysis

Pure Dart analysis of a recorded, **monophonic** sung phrase (ADR 0011,
M11 step B). No Flutter, no runtime dependencies.

```dart
final result = const PitchAnalyzer().analyze(samples, sampleRate);
for (final note in result.notes) {
  print('${note.midi} ${note.cents.toStringAsFixed(0)} cents '
      '${note.start}–${note.end}');
}
```

Pipeline: downsample to 16 kHz → low-pass at 2.5 kHz (steadies YIN on bright
voices; de Cheveigné & Kawahara 2002) → pYIN-style pitch tracking (YIN candidates
+ HMM/Viterbi; Mauch & Dixon 2014) with a 10 ms hop over 70–1000 Hz →
voicing → note segmentation → phrase tuning offset → MIDI numbers.

Not here: spelling (`music_theory`, `MusicalKey.spellMidi`) and rhythm in
ticks (later milestone).
