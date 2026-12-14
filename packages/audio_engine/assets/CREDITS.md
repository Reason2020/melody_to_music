# Audio asset credits

## piano/

Salamander Grand Piano V3 (Yamaha C5) by **Alexander Holm**,
licensed under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
Source: https://freepats.zenvoid.org/Piano/acoustic-grand-piano.html
(`SalamanderGrandPianoV3+20161209_44khz16bit.tar.xz`).

Changes: velocity layer 10 only; leading silence removed; mixed to mono;
trimmed to 3–6 s with a fade-out; encoded as Ogg Vorbis
(`tools/audio_assets/prepare_piano.sh`). Pitch is corrected at playback time,
not in the files (`lib/src/piano_samples.dart`).

The credit is shown in the app through `registerAudioLicenses()`.

## metronome/

Synthesised by `tools/audio_assets/make_metronome.sh`. No third-party material.
