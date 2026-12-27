"""Make the two sounds of the app from nothing: no recording is used.

    python3 tools/sounds/build_sounds.py

``coins.wav``  three small bronze coins landing on paper over wood.
``brush.wav``  a wet brush drawn across paper.

Standard library only, and always the same result.
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

TARGET = Path(__file__).resolve().parents[2] / "app" / "sounds"
RATE = 44100

# A flat round plate rings at these ratios to its lowest note. They are not
# harmonic, which is what makes it sound like metal and not like a string.
PLATE = (1.0, 1.73, 2.33, 3.91, 4.11, 6.30, 6.71)


def save(name: str, samples: list[float], peak: float) -> None:
    fade = int(RATE * 0.02)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    loudest = max(abs(s) for s in samples)
    data = b"".join(
        struct.pack("<h", round(s / loudest * peak * 32767)) for s in samples
    )
    with wave.open(str(TARGET / name), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(data)


def strike(out: list[float], at: float, note: float, force: float, rng) -> None:
    """One coin touching the table."""
    start = int(at * RATE)
    parts = []
    for ratio in PLATE:
        pitch = note * ratio * rng.uniform(0.995, 1.005)
        # High partials die sooner; paper under the coin shortens all of them.
        life = 0.16 / (0.5 + ratio * 0.42)
        parts.append((pitch, force / (0.8 + ratio * 0.75), life, rng.uniform(0, 6.28)))
    knock = 0.0
    for i in range(min(len(out) - start, int(RATE * 0.7))):
        t = i / RATE
        value = sum(
            a * math.exp(-t / life) * math.sin(2 * math.pi * p * t + phase)
            for p, a, life, phase in parts
        )
        # The table: a low, dull knock.
        knock += (rng.uniform(-1, 1) - knock) * 0.07
        value += force * 2.6 * knock * math.exp(-t / 0.018)
        value += force * 0.55 * math.sin(2 * math.pi * 170 * t) * math.exp(-t / 0.03)
        out[start + i] += value * min(1.0, i / 24)


def coins() -> list[float]:
    rng = random.Random(64)
    out = [0.0] * int(RATE * 0.95)
    for at, note, force in (
        (0.000, 2350, 1.0), (0.062, 2790, 0.85), (0.118, 2110, 0.95),
        # Each coin settles with smaller and faster touches.
        (0.150, 2350, 0.34), (0.205, 2790, 0.30), (0.262, 2110, 0.32),
        (0.236, 2350, 0.15), (0.281, 2790, 0.13), (0.335, 2110, 0.14),
    ):
        strike(out, at, note, force, rng)
    return out


def brush() -> list[float]:
    rng = random.Random(8)
    length = 0.55
    out = []
    low = band = 0.0
    for i in range(int(RATE * length)):
        t = i / RATE / length
        # Pressed at the start, lifted at the end, drier on the way.
        press = min(1.0, t / 0.08) * (1 - t) ** 0.7
        cutoff = 0.05 + 0.10 * t
        noise = rng.uniform(-1, 1)
        low += cutoff * (noise - low)
        band += 0.012 * (low - band)
        grain = 0.75 + 0.25 * math.sin(t * 90 + 3 * math.sin(t * 23))
        out.append((low - band) * press * grain)
    return out


def main() -> None:
    TARGET.mkdir(exist_ok=True)
    save("coins.wav", coins(), 0.62)
    save("brush.wav", brush(), 0.22)


if __name__ == "__main__":
    main()
