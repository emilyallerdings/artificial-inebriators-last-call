"""The sounds of Dedede's jet hammer: python tools/import/jet_hammer_sounds.py  (needs numpy and ffmpeg)
Layered out of recordings the game has already, plus tones and noise made here."""
import json, os, subprocess, tempfile, wave
import numpy as np
A = "assets/audio/"
R = 44100
rng = np.random.default_rng(64)
used, now = {}, [""]


def t(s): return np.arange(int(s * R)) / R


def cut(x, lo=0, hi=0):
    F, f = np.fft.rfft(x), np.fft.rfftfreq(len(x), 1 / R)
    if lo: F *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi: F *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(F, len(x))


def edge(x, into, out):
    x, n, m = x.copy(), int(into * R), min(int(out * R), len(x))
    if n: x[:n] *= np.linspace(0, 1, n)
    if m: x[-m:] *= np.linspace(1, 0, m) ** 1.6
    return x


def get(f, a=0, b=9, pitch=1.0, lo=0, hi=0, out=.03, into=.001):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", A + "sfx/" + f + ".ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], stdout=subprocess.PIPE, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)[int(a * R):int(b * R)]
    if pitch != 1: x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    used.setdefault(now[0], set()).add("sfx/" + f)
    return edge(cut(x / np.abs(x).max(), lo, hi), into, out)


def noise(s, lo=0, hi=0):
    x = cut(rng.standard_normal(int(s * R)), lo, hi)
    return x / np.abs(x).max()


def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / R)


def mix(*parts):
    parts = [(x * 10 ** (db / 20), int(at * R)) for x, db, at in parts]
    o = np.zeros(max(len(x) + s for x, s in parts))
    for x, s in parts: o[s:s + len(x)] += x
    return o


def loop(x, s):
    """Seamless: the tail is faded into the head."""
    n = int(s * R)
    m, o = len(x) - n, x[:n].copy()
    k = np.linspace(0, 1, m)
    o[:m] = o[:m] * np.sqrt(k) + x[n:n + m] * np.sqrt(1 - k)
    return o


def burning():
    """The engine: a rumbling flame, and the whine of the turbine over it. Its pitch goes up in the game."""
    n = len(t(2.4))
    # Whole numbers of turns in 2 seconds, so the whine meets itself again.
    whine = (np.sin(2 * np.pi * 620 * t(2.4)) + .5 * np.sin(2 * np.pi * 1243 * t(2.4)) + .3 * np.sin(2 * np.pi * 1866.5 * t(2.4))) * (1 + .15 * np.sin(2 * np.pi * 14 * t(2.4)))
    return loop(mix((get("cyborg/jet_loop_1", .2, 2.8, 1.0, 0, 0, 0, 0)[:n], 0, 0), (noise(2.4, 40, 160), -5, 0), (whine, -25, 0)), 2.0)


def pop(k):
    """One stage hotter: a thump, a tongue of fire, and a rising note, higher each time."""
    f = [300, 420][k]
    return mix((sweep(np.linspace(150, 45, int(.22 * R))) * np.exp(-t(.22) * 14), 0, 0), (get("dedede/jet_1", 0, .5, 1.25 + .25 * k, 0, 0, .3), -2, 0),
               (sweep(np.linspace(f, f * 2.2, int(.3 * R))) * edge(np.ones(int(.3 * R)), .02, .2), -17, .02), (get("ae86/latch_1", pitch=1.2 + .2 * k), -6, 0))


L = {
    "jet_open": [lambda: mix((get("ae86/latch_1", pitch=.75), 0, 0), (get("cyborg/servo_1", 0, .35, 1.2, 0, 0, .1), -5, .02), (get("ae86/latch_1", pitch=1.05), -3, .13), (get("dedede/jet_1", 0, .6, 1.1, 0, 0, .35), -3, .12))],
    "jet_burn": [burning],
    "jet_up_1": [lambda: pop(0)],
    "jet_up_2": [lambda: pop(1)],
    "jet_blast": [lambda: mix((sweep(np.linspace(120, 32, int(.6 * R))) * np.exp(-t(.6) * 6), 0, 0), (get("cyborg/jet_start_1", 0, .75, .8, 0, 0, .4), 0, 0), (get("dedede/jet_swing_1", 0, .69, .85, 0, 0, .3), 0, 0), (noise(.5, 700, 7000) * np.exp(-t(.5) * 7), -9, 0))],
    "jet_close": [lambda: mix((get("cyborg/jet_stop_1", 0, .59, 1.0, 0, 0, .3), -4, 0), (get("ae86/latch_1", pitch=.8), 0, .3))],
}
QUIET = {"jet_burn": -17, "jet_open": -17, "jet_close": -21, "jet_up_1": -16, "jet_up_2": -15, "jet_blast": -13}
I = json.load(open(A + "index.json", encoding="utf8"))
T = tempfile.mkdtemp()
for ev, versions in L.items():
    now[0], key, e = ev, "sfx/dedede/" + ev, {"files": [], "about": "", "secs": []}
    for i, make in enumerate(versions):
        x = make()
        x = x / np.abs(x).max()
        env = np.sqrt(np.convolve(x * x, np.ones(2205) / 2205, "same"))
        x *= 10 ** (QUIET[ev] / 20) / np.sqrt((env[env > env.max() * .25] ** 2).mean())
        x = np.tanh(x / .95) * .95
        f = "%s_%d.ogg" % (key, i + 1)
        with wave.open(T + "/a.wav", "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(R)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", T + "/a.wav", "-c:a", "libvorbis", "-q:a", "5", A + f], check=True)
        e["files"].append(f)
        e["secs"].append(round(len(x) / R, 2))
    e["about"] = "made in tools/import/jet_hammer_sounds.py, layered out of " + ", ".join(sorted(used[ev]))
    I[key] = e
    print(key, e["secs"], "peak %.2f" % np.abs(x).max())
open(A + "index.json", "w", encoding="utf8", newline="\n").write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in I.items()) + "\n}\n")
