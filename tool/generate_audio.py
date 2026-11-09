#!/usr/bin/env python3
"""Generate the game's original offline PCM assets using only Python's stdlib."""
import math
import pathlib
import struct
import wave

ROOT = pathlib.Path(__file__).resolve().parents[1] / "assets" / "audio"
RATE = 22050


def write(name, seconds, sample):
    ROOT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(ROOT / name), "wb") as output:
        output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(b"".join(
            struct.pack("<h", round(max(-1, min(1, sample(i / RATE))) * 32767))
            for i in range(round(seconds * RATE))
        ))


def chime(t):
    note = min(2, int(t / 0.14))
    local = t - note * 0.14
    envelope = math.sin(math.pi * local / 0.14) ** 2
    return 0.35 * envelope * math.sin(2 * math.pi * [440, 550, 660][note] * local)


write("ambient.wav", 8, lambda t: (
    0.18 * math.sin(2 * math.pi * 110 * t)
    + 0.10 * math.sin(2 * math.pi * 165 * t)
    + 0.06 * math.sin(2 * math.pi * 220 * t)
) * (0.7 + 0.3 * math.sin(math.pi * t / 8) ** 2))
write("tool.wav", 0.08, lambda t:
      0.3 * math.sin(math.pi * t / 0.08) ** 2 * math.sin(2 * math.pi * 660 * t))
write("success.wav", 0.42, chime)
write("collision.wav", 0.2, lambda t:
      0.35 * math.sin(math.pi * t / 0.2) ** 2 * math.sin(2 * math.pi * (180 * t - 250 * t * t)))
write("rewind.wav", 0.28, lambda t:
      0.28 * math.sin(math.pi * t / 0.28) ** 2 * math.sin(2 * math.pi * (880 * t - 900 * t * t)))
write("reset.wav", 0.18, lambda t:
      0.25 * math.sin(math.pi * t / 0.18) ** 2 * math.sin(2 * math.pi * (220 * t + 1100 * t * t)))
print("Generated 6 original, local WAV assets.")
