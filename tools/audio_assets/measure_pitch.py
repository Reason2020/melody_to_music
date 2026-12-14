"""Measures the tuning of the bundled piano samples.

For each packages/audio_engine/assets/piano/<midi>.ogg it decodes the audio
(ffmpeg), takes 1.5 s after the attack, and finds the fundamental with a
zero-padded FFT + parabolic peak interpolation. Prints the deviation from
12-TET (A4 = 440 Hz) in cents.

Below A2 (MIDI 45) the piano's fundamental is weak and its overtones are
strongly inharmonic, so a fundamental measurement does not reflect perceived
pitch; those notes are reported but not used for correction.

Usage: tools/theory_oracle/.venv/bin/python -I tools/audio_assets/measure_pitch.py
(needs numpy, which the theory_oracle venv has through music21)
"""
import math
import subprocess
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
PIANO = ROOT / "packages" / "audio_engine" / "assets" / "piano"
SR = 44100
RELIABLE_FROM = 45
# Search ±SEARCH_CENTS around the nominal pitch. Must be wide: the recording
# labelled C8 actually sounds ~a semitone sharp (+99.6 cents).
SEARCH_CENTS = 120


def decode(path: Path) -> np.ndarray:
    raw = subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "s16le",
         "-ac", "1", "-ar", str(SR), "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(float)


def cents_off(data: np.ndarray, midi: int) -> float:
    seg = data[int(0.15 * SR): int(1.65 * SR)]
    seg = seg * np.hanning(len(seg))
    n = 1 << 21
    spec = np.abs(np.fft.rfft(seg, n))
    freqs = np.fft.rfftfreq(n, 1 / SR)
    f0 = 440 * 2 ** ((midi - 69) / 12)
    window = np.where(
        (freqs >= f0 * 2 ** (-SEARCH_CENTS / 1200))
        & (freqs <= f0 * 2 ** (SEARCH_CENTS / 1200))
    )[0]
    k = window[np.argmax(spec[window])]
    a, b, c = np.log(spec[k - 1:k + 2] + 1e-12)
    peak = k + 0.5 * (a - c) / (a - 2 * b + c)
    return 1200 * math.log2(peak * SR / n / f0)


def main() -> None:
    print("// midi: cents (measured)  — paste corrections into piano_samples.dart")
    for path in sorted(PIANO.glob("*.ogg"), key=lambda p: int(p.stem)):
        midi = int(path.stem)
        data = decode(path)
        onset_ms = np.argmax(np.abs(data) > np.abs(data).max() * 0.01) / SR * 1000
        cents = cents_off(data, midi)
        note = "" if midi >= RELIABLE_FROM else "  (unreliable: not corrected)"
        if abs(cents) > 50:
            note += "  ** more than 50 cents off: check by ear **"
        print(f"{midi:4d}: {cents:+6.1f} cents, onset {onset_ms:4.1f} ms{note}")


if __name__ == "__main__":
    main()
