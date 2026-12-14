"""Measures pitch of engine output captured by
apps/melody_to_music/integration_test/tuning_capture_test.dart.

Usage: <venv python> -I tools/audio_assets/measure_output_pitch.py <CAPTURE_DIR>
Each <midi>.f32 file is raw mono float32 at 44.1 kHz.
"""
import math
import sys
from pathlib import Path

import numpy as np

SR = 44100


def cents_off(data: np.ndarray, midi: int) -> float:
    start = int(np.argmax(np.abs(data) > np.abs(data).max() * 0.05))
    seg = data[start + int(0.15 * SR): start + int(1.65 * SR)]
    seg = seg * np.hanning(len(seg))
    n = 1 << 21
    spec = np.abs(np.fft.rfft(seg, n))
    freqs = np.fft.rfftfreq(n, 1 / SR)
    f0 = 440 * 2 ** ((midi - 69) / 12)
    w = np.where((freqs >= f0 * 2 ** (-80 / 1200)) & (freqs <= f0 * 2 ** (80 / 1200)))[0]
    k = w[np.argmax(spec[w])]
    a, b, c = np.log(spec[k - 1:k + 2] + 1e-12)
    peak = k + 0.5 * (a - c) / (a - 2 * b + c)
    return 1200 * math.log2(peak * SR / n / f0)


for path in sorted(Path(sys.argv[1]).glob("*.f32"), key=lambda p: int(p.stem)):
    midi = int(path.stem)
    data = np.fromfile(path, dtype="<f4").astype(float)
    print(f"{midi:4d}: {cents_off(data, midi):+6.2f} cents from 12-TET")
