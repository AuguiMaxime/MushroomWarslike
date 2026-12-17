"""Generates the game's original sound effects and ambient music loop.

Run from the repository root:  python3 tools/gen_audio.py
Requires numpy. Output: assets/sfx/*.wav and assets/music/ambient.wav
"""
import wave
import numpy as np

SR = 22050
rng = np.random.default_rng(7)


def write(path, data, volume=0.8):
    data = np.asarray(data, dtype=np.float64)
    peak = np.max(np.abs(data)) or 1.0
    pcm = (data / peak * volume * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, attack=0.005, release=None):
    e = np.ones(n)
    a = max(1, int(SR * attack))
    e[:a] = np.linspace(0, 1, a)
    if release is not None:
        r = min(n, int(SR * release))
        e[-r:] *= np.linspace(1, 0, r)
    return e


def bell(freq, dur, decay=6.0):
    t = t_axis(dur)
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2.01 * t) + 0.12 * np.sin(2 * np.pi * freq * 3.02 * t)
    return s * np.exp(-decay * t) * env(len(t), 0.004, 0.02)


def chirp(f0, f1, dur, decay=10.0):
    t = t_axis(dur)
    f = np.linspace(f0, f1, len(t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) * np.exp(-decay * t) * env(len(t), 0.003, 0.01)


def seq(parts, gap):
    """Overlaps sounds starting every `gap` seconds."""
    total = int(SR * gap * (len(parts) - 1)) + max(len(p) for p in parts)
    out = np.zeros(total)
    for i, p in enumerate(parts):
        s = int(SR * gap * i)
        out[s:s + len(p)] += p
    return out


def note(n):
    """MIDI note number to Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


write("assets/sfx/click.wav", bell(1320, 0.06, 40), 0.5)
write("assets/sfx/send.wav", chirp(380, 980, 0.14, 14) * 0.7 + 0.15 * rng.standard_normal(int(SR * 0.14)) * np.exp(-30 * t_axis(0.14)), 0.45)
write("assets/sfx/shot.wav", chirp(2400, 700, 0.07, 30), 0.35)
write("assets/sfx/capture.wav", seq([bell(note(76), 0.45), bell(note(83), 0.5)], 0.07), 0.7)
write("assets/sfx/lost.wav", seq([bell(note(69), 0.4, 5), bell(note(64), 0.5, 5)], 0.11), 0.6)
write("assets/sfx/upgrade.wav", seq([bell(note(n), 0.35, 8) for n in (72, 76, 79, 84)], 0.06), 0.7)
write("assets/sfx/victory.wav", seq([bell(note(n), 1.2, 2.5) for n in (72, 76, 79, 84, 88)], 0.12), 0.8)
write("assets/sfx/defeat.wav", seq([bell(note(n), 1.2, 2.5) for n in (69, 65, 62, 57)], 0.22), 0.8)

# Ambient music: slow pads over Am - F - C - G, with sparse pentatonic plucks.
BAR = 8.0
chords = [(57, 60, 64, 69), (53, 57, 60, 65), (48, 55, 60, 64), (55, 59, 62, 67)]
length = int(SR * BAR * len(chords))
tail = int(SR * 4.0)
music = np.zeros(length + tail)
for i, chord in enumerate(chords):
    dur = BAR + 4.0
    t = t_axis(dur)
    pad = np.zeros(len(t))
    for n in chord:
        for detune in (-0.15, 0.0, 0.15):
            pad += np.sin(2 * np.pi * note(n - 12) * (1 + detune / 100) * t + rng.uniform(0, 6.28))
    shape = np.minimum(1, t / 2.5) * np.clip((dur - t) / 4.0, 0, 1)
    s = int(SR * BAR * i)
    music[s:s + len(t)] += pad * shape * 0.12
penta = [69, 72, 74, 76, 79, 81, 84]
for k in range(22):
    start = rng.uniform(0, BAR * len(chords) - 0.1)
    p = bell(note(int(rng.choice(penta))), 2.0, 2.2) * rng.uniform(0.15, 0.3)
    s = int(SR * start)
    music[s:s + len(p)] += p
# Wrap the tail onto the start so the loop is seamless.
music[:tail] += music[length:]
write("assets/music/ambient.wav", music[:length], 0.5)
print("ok")
