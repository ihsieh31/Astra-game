#!/usr/bin/env python3
"""Regenerate the original seamless harbor rain loop (numpy + ffmpeg; game needs neither)."""
from pathlib import Path
import subprocess
import tempfile
import wave
import numpy as np

RATE = 32_000
SECONDS = 16
N = RATE * SECONDS
rng = np.random.default_rng(94323)
freq = np.fft.rfftfreq(N, 1 / RATE)
t = np.arange(N) / RATE

def band(lo, hi, slope=0.0):
    z = rng.normal(size=freq.size) + 1j * rng.normal(size=freq.size)
    z *= (freq / np.hypot(lo, freq)) ** 2 / (1 + (freq / hi) ** 4)
    z *= (np.maximum(freq, lo) / lo) ** slope
    z[0] = 0
    x = np.fft.irfft(z, N)
    return x / np.std(x)

def beam(f, phase=0):
    return np.sin(2 * np.pi * f * t + phase)

gust = 0.83 + 0.18 * beam(3 / SECONDS, 0.7) + 0.11 * beam(5 / SECONDS, 1.3)
ground = band(120, 3450, -0.27) * gust * 0.048
rooftop = band(2250, 9500) * (0.69 + 0.31 * gust) * 0.022
wind = (band(54, 285, -0.35) * 0.022 + band(13, 79) * 0.009) * gust ** 1.2
sea = band(170, 1070, -0.4) * (0.18 + 0.82 * (0.5 + 0.5 * beam(4 / SECONDS, 1.87)) ** 3) * 0.025
engine = (beam(48.375, 0.2) * 0.004 + beam(72.625) * 0.0024 + beam(121.625, 0.8) * 0.0013) * (0.7 + 0.3 * beam(15 / SECONDS, 0.7))
common = ground + rooftop + wind + sea + engine
channels = np.array([
    common + band(950, 6400, -0.25) * 0.015,
    common + band(970, 6500, -0.25) * 0.015,
])
# Distant drips under the sheet-metal canopy. Circular indexing keeps the loop sample-continuous.
for _ in range(145):
    start = rng.integers(N)
    pan = rng.uniform(0.09, 0.91)
    length = int(RATE * rng.uniform(0.019, 0.096))
    dt = np.arange(length) / RATE
    hz = rng.uniform(600, 2490)
    strike = np.sin(2 * np.pi * (hz * dt - hz * np.minimum(dt, 0.11) ** 2)) * np.exp(-dt * rng.uniform(65.0, 130.0))
    strike *= np.minimum(1.0, dt * 1400) * rng.uniform(0.004, 0.031)
    idx = (start + np.arange(length)) % N
    channels[0, idx] += np.sqrt(1 - pan) * strike
    channels[1, idx] += np.sqrt(pan) * strike

pcm = np.round(np.clip(channels.T, -0.95, 0.95) * 32767).astype("<i2")
out = Path(__file__).resolve().with_name("harbor_rain.ogg")
with tempfile.TemporaryDirectory() as td:
    tmp = Path(td) / "rain.wav"
    with wave.open(str(tmp), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(RATE)
        wf.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(tmp), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", str(out)], check=True)
