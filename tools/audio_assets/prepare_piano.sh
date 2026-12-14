#!/usr/bin/env bash
# Builds the bundled piano samples from Salamander Grand Piano V3
# (Alexander Holm, CC BY 3.0, https://freepats.zenvoid.org/Piano/).
#
# Usage: tools/audio_assets/prepare_piano.sh <path to SalamanderGrandPianoV3_44.1khz16bit/44.1khz16bit>
#
# For each recorded note (every minor third, A0–C8) it takes velocity layer 10
# (medium-loud), removes the silence before the attack, mixes to mono, cuts it
# to a register-dependent length with a fade-out, and encodes Ogg Vorbis.
# Output: packages/audio_engine/assets/piano/<midi>.ogg
#
# Tuning is NOT changed here: per-sample corrections live in
# packages/audio_engine/lib/src/piano_samples.dart (see measure_pitch.py).
set -euo pipefail
SRC="${1:?path to the Salamander 44.1khz16bit folder}"
cd "$(dirname "$0")/../.."
OUT=packages/audio_engine/assets/piano
mkdir -p "$OUT"

NAMES=(C C# D D# E F F# G G# A A# B)
for midi in $(seq 21 3 108); do
  name="${NAMES[$((midi % 12))]}$((midi / 12 - 1))"
  if (( midi < 48 )); then len=6; elif (( midi < 72 )); then len=4.5; else len=3; fi
  fade_start=$(echo "$len - 1.5" | bc)
  ffmpeg -loglevel error -y -i "$SRC/${name}v10.wav" \
    -af "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.002,atrim=duration=$len,afade=t=out:st=$fade_start:d=1.5:curve=exp" \
    -ac 1 -ar 44100 -c:a libvorbis -q:a 5 "$OUT/$midi.ogg"
done
ls "$OUT" | wc -l
du -sh "$OUT"
