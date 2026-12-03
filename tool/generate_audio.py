"""Render RareRoll's original PCM assets offline. Requires NumPy."""

import json
import wave
from pathlib import Path

import numpy as np

RATE = 24000
ROOT = Path(__file__).resolve().parents[1] / "assets" / "audio"
RNG = np.random.default_rng(8043)
REPORT = {}


def tone(note, seconds, voice="pluck"):
    t = np.arange(round(seconds * RATE)) / RATE
    p = 2 * np.pi * (440 * 2 ** ((note - 69) / 12)) * t
    harmonics = {
        "pluck": (1, .21, .19, .04, .05),
        "bass": (1, .12, .07),
        "bell": (1, .19, .08, .02, .07),
        "pad": (1, .22, .07),
    }[voice]
    wavelet = sum(gain * np.sin((i + 1) * p) for i, gain in enumerate(harmonics))
    attack = .065 if voice == "pad" else .006
    decay = 1 if voice == "pad" else np.exp(-t * (3 if voice == "bell" else 6))
    return wavelet * np.minimum(t / attack, 1) * np.minimum((seconds - t) / .050, 1) * decay


def texture(seconds, start, end, noise=.4):
    t = np.arange(round(seconds * RATE)) / RATE
    phase = 2 * np.pi * (start * t + (end - start) * t * t / (2 * seconds))
    grit = np.convolve(RNG.uniform(-1, 1, t.size), [.15, .35, .35, .15], "same")
    return ((1 - noise) * np.sin(phase) + noise * grit) * np.minimum(t / .005, 1) * (1 - t / seconds) ** 2.4


def mix(buf, sample, seconds, gain=1, pan=0):
    start = round(seconds * RATE) % len(buf)
    if buf.ndim == 2:
        sample = sample[:, None] * np.sqrt([(1 - pan) / 2, (1 + pan) / 2])
    count = min(len(sample), len(buf) - start)
    buf[start:start + count] += gain * sample[:count]
    buf[:len(sample) - count] += gain * sample[count:]


def export(path, buf, peak):
    assert np.isfinite(buf).all()
    buf *= peak / np.max(np.abs(buf))
    pcm = np.round(buf * 32767).astype("<i2")
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(target), "wb") as file:
        file.setparams((1 if buf.ndim == 1 else 2, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(pcm.tobytes())
    with wave.open(str(target), "rb") as file:
        assert file.getnframes() == len(buf)
    seam = float(np.max(np.abs(buf[0] - buf[-1])))
    assert seam < .015, (path, seam)
    REPORT[path] = {
        "seconds": round(len(buf) / RATE, 3),
        "peak_dbfs": round(20 * np.log10(np.max(np.abs(buf))), 2),
        "rms_dbfs": round(20 * np.log10(np.sqrt(np.mean(buf ** 2))), 2),
        "boundary_delta": round(seam, 6),
    }


def effect(name, seconds, peak, notes=(), transients=()):
    buf = np.zeros(round(seconds * RATE))
    for at, midi, length, gain in notes:
        assert at + length <= seconds + 1e-9
        mix(buf, tone(midi, length, "bell"), at, gain)
    for at, length, start, end, noise, gain in transients:
        assert at + length <= seconds + 1e-9
        mix(buf, texture(length, start, end, noise), at, gain)
    export(f"sfx/{name}.wav", buf, peak)


def effects():
    for i, pitch in enumerate((225, 242, 205, 232), 1):
        effect(f"tap_{i}", .075, .24, transients=[(0, .072, pitch * 1.8, pitch, .32, 1)])
    effect("open", .34, .44, [( .10, 67, .24, .25)],
           [(0, .13, 280, 100, .78, 1), (.075, .18, 550, 125, .85, .65)])
    effect("flip", .15, .32, transients=[(0, .145, 760, 245, .82, 1)])
    effect("stack", .12, .30, transients=[(0, .08, 260, 105, .30, 1), (.028, .09, 420, 194, .6, .35)])
    effect("button", .08, .22, transients=[(0, .075, 490, 290, .23, 1)])
    effect("coin", .30, .32, [(0, 83, .19, .67), (.055, 88, .24, .55)])
    effect("sell", .30, .39, [(0, 67, .13, .8), (.062, 64, .21, .60)])
    phrases = {
        "upgrade": ([60, 64, 69, 72], .065, .48, .49),
        "discovery": ([72, 76, 79], .071, .43, .43),
        "epic": ([60, 63, 67, 74, 75], .085, .76, .53),
        "legendary": ([55, 62, 67, 71, 76, 79, 83], .093, 1.24, .57),
        "special": ([78, 73, 81, 85, 90], .11, .94, .51),
        "stage_complete": ([65, 67, 72, 69, 72, 77], .13, 1.34, .54),
    }
    for name, (notes, step, length, peak) in phrases.items():
        sequence = [(i * step, note, length - i * step, .7 if i else .5)
                    for i, note in enumerate(notes)]
        if name in ("legendary", "stage_complete"):
            sequence += [(step * 3, note, length - step * 3, .22) for note in (43, 55, 59)]
        effect(name, length, peak, sequence)


# Each chord names its bass root and chord tones. Melodies index the current
# chord, with octave offsets and rests chosen in four eight-bar sections.
MENU = [(48, 64, 67, 71, 74), (45, 60, 64, 67, 71), (41, 60, 64, 65, 69), (43, 59, 62, 67, 69)]
GAME = [(50, 62, 65, 69, 72), (46, 62, 65, 69, 70), (53, 60, 65, 67, 69), (48, 60, 64, 67, 74)]
PHRASES = [
    [(0, 1), (.75, 2), (1.5, 3), (2.75, 2), (3.5, 1)],
    [(.25, 2), (1, 4), (1.75, 3), (2.5, 1), (3.25, 2)],
    [(0, 3), (1.5, 2), (2.25, 1), (3.25, 4)],
    [(0, 4), (.5, 3), (1.25, 2), (2, 1), (3, 2)],
]


def music(name, bpm, chords, gameplay):
    beat = 60 / bpm
    buf = np.zeros((round(32 * 4 * beat * RATE), 2))
    for bar in range(32):
        section = bar // 8
        chord = chords[(bar + (section == 2) * 2) % len(chords)]
        base = 4 * bar
        for i in (1, 2, 3):
            mix(buf, tone(chord[i] - 12, 4.28 * beat, "pad"), base * beat,
                .090, (i - 2) * .65)
        bass = [(0, 0), (1.5, 12), (2, 0), (3.25, 7)] if gameplay else [(0, 0), (2, 0), (3.25, 7)]
        for at, interval in bass:
            mix(buf, tone(chord[0] + interval, .61 * beat, "bass"), (base + at) * beat, .25)
        phrase = PHRASES[(bar % 2 + section + int(gameplay)) % len(PHRASES)]
        for pos, (at, degree) in enumerate(phrase):
            if section == 2 and pos % 2:
                continue
            note = chord[degree] + (12 if (pos == 2 and section in (1, 3)) else 0)
            hit = tone(note, (.8 if section == 2 else .54) * beat, "pluck")
            mix(buf, hit, (base + at) * beat, .22, -.24)
            mix(buf, hit, (base + at + .75) * beat, .055, .52)
        for i, at in enumerate((0, 1, 2, 3) if gameplay else (0, 2)):
            mix(buf, texture(.112, 118, 47, .04), (base + at) * beat, .23 if i % 2 == 0 else .14)
        for at in (1, 3):
            mix(buf, texture(.079, 195, 109, .9), (base + at) * beat, .095, .22)
        for at in (.5, 1.5, 2.5, 3.5):
            mix(buf, texture(.033, 1350, 545, .97), (base + at) * beat, .052, -.22)
    # Tails are mixed circularly, including pad and echo into bar one.
    buf *= .105 / np.sqrt(np.mean(buf ** 2))
    buf = .67 * np.tanh(buf / .67)
    export(f"music/{name}.wav", buf, .51)


if __name__ == "__main__":
    effects()
    music("main_menu", 108, MENU, False)
    music("gameplay", 122, GAME, True)
    (ROOT / "manifest.json").write_text(json.dumps(REPORT, indent=2) + "\n")
    print(json.dumps(REPORT, indent=2))
