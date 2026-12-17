"""Render original plucked-string and bamboo breeze loops, without external samples."""
import array
import math
from pathlib import Path
import random
import sys
import wave

RATE = 22050
ROOT = Path(__file__).resolve().parents[1] / "GodotProject/assets/audio"
BEAT = 0.75


def render(name, signal):
    peak = max(map(abs, signal))
    pcm = array.array("h", (round(26000 * value / peak) for value in signal))
    if sys.byteorder != "little":
        pcm.byteswap()
    with wave.open(str(ROOT / name), "wb") as stream:
        stream.setparams((1, 2, RATE, len(pcm), "NONE", "PCM"))
        stream.writeframes(pcm.tobytes())


def pluck(output, beat, midi, strength):
    offset = round(beat * BEAT * RATE)
    frequency = 440 * 2 ** ((midi - 69) / 12)
    for i in range(RATE * 3):
        t = i / RATE
        phase = math.tau * frequency * t
        envelope = min(t * 140, 1) * math.exp(-2.3 * t) * min((3 - t) * 8, 1)
        tone = math.sin(phase) + 0.21 * math.sin(phase * 1.003)
        tone += (0.45 * math.sin(2 * phase) + 0.2 * math.sin(3.007 * phase)) * math.exp(-4 * t)
        output[(offset + i) % len(output)] += strength * envelope * tone


def music():
    output = [0.] * round(32 * BEAT * RATE)
    for bar, bass in enumerate([50, 45, 47, 50, 55, 52, 45, 50]):
        pluck(output, bar * 4, bass, 0.46)
        pluck(output, bar * 4 + 1.5, bass + 7, 0.18)
    phrase = [
        (0.5, 69), (1, 71), (2, 74), (3.5, 76), (4, 74), (6, 69),
        (8, 66), (9, 69), (10.5, 71), (11, 69), (12, 62),
        (16, 71), (17.5, 74), (18, 78), (19.5, 76), (20, 74), (21, 71),
        (22, 69), (24, 66), (24.5, 64), (25, 62), (26, 64), (28, 62),
    ]
    for beat, midi in phrase:
        pluck(output, beat, midi, 0.7 if beat % 1 == 0 else 0.43)
        pluck(output, beat + 0.375, midi, 0.095)
    return output


def wind():
    rng = random.Random(67)
    output = []
    low = high = 0.
    for i in range(11 * RATE):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        low += 0.035 * (noise - low)
        high += 0.20 * (noise - high)
        swell = 0.54 + 0.27 * math.sin(t * 1.16) + 0.15 * math.sin(t * 2.8)
        output.append((low + 0.16 * high) * swell * min(1, t * 3, (11 - t) * 3))
    return output


if __name__ == "__main__":
    ROOT.mkdir(parents=True, exist_ok=True)
    render("hill_path.wav", music())
    render("breeze.wav", wind())
