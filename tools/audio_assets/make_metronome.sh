#!/usr/bin/env bash
# Generates the metronome click sounds (synthesised; no third-party audio).
# Requires ffmpeg. Usage: tools/audio_assets/make_metronome.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=packages/audio_engine/assets/metronome
mkdir -p "$OUT"

click() { # name frequency
  ffmpeg -loglevel error -y -f lavfi -i "sine=frequency=$2:sample_rate=44100:duration=0.04" \
    -af "afade=t=in:d=0.001,afade=t=out:st=0.004:d=0.036:curve=exp,volume=0.7" \
    -ac 1 -c:a pcm_s16le "$OUT/$1.wav"
}

click click 1000
click click_accent 1600
ls -l "$OUT"
