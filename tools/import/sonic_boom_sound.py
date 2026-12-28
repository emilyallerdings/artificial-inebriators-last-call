"""The sonic boom of Concrete Disco's speakers: a crack, a bass that falls through the floor and the tower ringing after it, over two explosions already in the game.
  python tools/import/sonic_boom_sound.py        (needs numpy, and ffmpeg on the path; writes assets/audio/common/sonic_boom_1.ogg and its row in the index)"""
import json, subprocess
import numpy as np
R = 44100; A = "assets/audio/"; N = int(2.2 * R); T = np.arange(N) / R; rng = np.random.default_rng(3)


def rec(name, speed):
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", A + name + ".ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
    x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)[:N]; return np.pad(x, (0, N - len(x))) / abs(x).max()


def band(lo, hi):
    f = np.fft.rfftfreq(N, 1 / R); x = np.fft.irfft(np.fft.rfft(rng.standard_normal(N)) / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4), N); return x / abs(x).max()


bass = np.tanh(2.5 * np.sin(2 * np.pi * np.cumsum(34 + 150 * np.exp(-T * 9)) / R)) * np.exp(-T * 2.6)
crack = band(900, 9000) * (np.exp(-T * 60) + 0.6 * np.exp(-np.clip(T - 0.055, 0, None) * 70) * (T > 0.055))  # Two, as real ones have.
rush = band(180, 1500) * np.minimum(T / 0.05, 1) * np.exp(-T * 4.5)
o = 0.9 * bass + 0.8 * crack + 0.55 * rush + 0.6 * rec("common/explosion_2", 0.62) + 0.4 * rec("common/explosion_3", 0.8)
ring = rng.standard_normal(N) * np.exp(-T * 3.2) * (T > 0.03); o = o + 0.3 * np.fft.irfft(np.fft.rfft(o, 2 * N) * np.fft.rfft(ring / np.sqrt((ring ** 2).sum()), 2 * N), 2 * N)[:N]
o = np.tanh(o / abs(o).max() * 2.2); k = int(0.7 * R); o[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2; o *= 0.8 / abs(o).max()
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", A + "common/sonic_boom_1.ogg"], input=o.astype(np.float32).tobytes(), check=True)
p = A + "index.json"; L = [l for l in open(p, encoding="utf-8").read().split("\n") if not l.startswith('  "common/sonic_boom"')]
i = next(i for i, l in enumerate(L) if l.startswith('  "common/star"')); L.insert(i, '  "common/sonic_boom": {"files": ["common/sonic_boom_1.ogg"], "about": "layered from explosions already in the game and made bass and noise (tools/import/sonic_boom_sound.py)", "secs": [2.2]},')
json.loads("\n".join(L)); open(p, "w", encoding="utf-8", newline="\n").write("\n".join(L))
