"""Generate the original Sarva floor-entry chime (requires numpy and scipy)."""
from pathlib import Path

import numpy as np
from scipy.signal import fftconvolve
from scipy.io import wavfile

rate = 44100
duration = 3.35
t = np.arange(int(rate * duration)) / rate
rng = np.random.default_rng(29)
dry = np.zeros((len(t), 2))


def add_bell(start, frequency, gain, pan):
    elapsed = np.maximum(t - start, 0)
    attack = (1 - np.exp(-elapsed * 85)) * (t >= start)
    tone = np.zeros_like(t)
    for ratio, amplitude, decay in [
        (1.0, 1.0, 2.1), (2.01, 0.34, 1.5), (2.83, 0.22, 1.1),
        (4.16, 0.12, 0.65), (5.43, 0.06, 0.38),
    ]:
        tone += amplitude * np.sin(2 * np.pi * frequency * ratio * elapsed) * np.exp(-elapsed / decay)
    tone *= attack * gain
    dry[:, 0] += tone * np.sqrt((1 - pan) / 2)
    dry[:, 1] += tone * np.sqrt((1 + pan) / 2)


add_bell(0.0, 220.0, 0.35, -0.12)
add_bell(0.17, 329.63, 0.25, 0.2)
add_bell(0.38, 440.0, 0.18, -0.05)

wet = dry.copy()
for channel in range(2):
    rt = np.arange(int(rate * 1.1)) / rate
    impulse = rng.normal(0, 1, len(rt)) * np.exp(-rt * 6.5) * 0.012
    impulse[:int(rate * 0.025)] = 0
    impulse[int(rate * 0.045)] += 0.28
    impulse[int(rate * 0.079)] += 0.18
    wet[:, channel] += fftconvolve(dry[:, channel], impulse)[:len(t)]
wet *= np.minimum(1, np.maximum(0, (duration - t) / 0.35))[:, None]
wet *= 0.62 / max(1e-9, np.max(np.abs(wet)))
out = Path(__file__).resolve().parents[2] / "assets/audio/sfx/ui/floor_chime.wav"
wavfile.write(out, rate, (wet * 32767).astype(np.int16))
