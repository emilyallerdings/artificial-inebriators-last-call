"""The voice of Dedede's Waddle Dee: python tools/import/waddle_dee_sounds.py  (needs numpy and ffmpeg)
Made from nothing: a buzz through two formants, the way a mouth makes "wa", very high and small."""
import json, os, subprocess, tempfile, wave
import numpy as np
A = "assets/audio/"
R = 44100
rng = np.random.default_rng(12)


def line(points, n):
    x = np.linspace(0, 1, n)
    return np.interp(x, [p[0] for p in points], [p[1] for p in points])


def say(secs, pitch, first, second, breath=.03):
    """pitch, first, second: (0-1, Hz) points. Adds up the overtones, each as loud as the two formants make it."""
    n = int(secs * R)
    f = line(pitch, n) * (1 + .012 * np.sin(2 * np.pi * 7 * np.arange(n) / R))
    a, b = line(first, n), line(second, n)
    phase = 2 * np.pi * np.cumsum(f) / R
    o = np.zeros(n)
    for k in range(1, 16):
        h = f * k
        loud = np.exp(-((h - a) / 260) ** 2) + .55 * np.exp(-((h - b) / 380) ** 2) + .05
        o += np.sin(phase * k) * loud / k ** .35 * (h < 15000)
    o += rng.standard_normal(n) * breath
    env = np.minimum(np.arange(n) / (.012 * R), 1) * np.minimum((n - np.arange(n)) / (.05 * R), 1)
    return o * env


def mix(*parts):
    o = np.zeros(max(len(x) + int(at * R) for x, at in parts))
    for x, at in parts:
        o[int(at * R):int(at * R) + len(x)] += x
    return o


def pop(lo, hi, secs):
    n = int(secs * R)
    return np.sin(2 * np.pi * np.cumsum(np.linspace(hi, lo, n)) / R) * np.exp(-np.arange(n) / R * 24) * 2.0


WA, WI = [(0, 420), (.35, 1050), (1, 900)], [(0, 900), (.35, 1700), (1, 1500)]
L = {
    "dee_hi": lambda: mix((say(.15, [(0, 520), (.5, 700), (1, 660)], WA, WI), 0), (say(.26, [(0, 640), (.4, 930), (1, 820)], WA, [(0, 1000), (.4, 2300), (1, 2100)]), .17)),
    "dee_poke": lambda: mix((say(.17, [(0, 700), (.3, 960), (1, 760)], WA, WI), 0), (pop(260, 900, .09), .03)),
    "dee_ouch": lambda: mix((pop(120, 420, .1), 0), (say(.24, [(0, 1050), (.25, 1150), (1, 620)], [(0, 1000), (1, 600)], [(0, 1900), (1, 1100)]), .01)),
    "dee_out": lambda: mix((say(.62, [(0, 980), (.15, 1120), (1, 330)], [(0, 1000), (1, 450)], [(0, 1900), (1, 900)]), 0), (pop(140, 700, .16), .6)),
}
QUIET = {"dee_hi": -20, "dee_poke": -21, "dee_ouch": -19, "dee_out": -19}
I = json.load(open(A + "index.json", encoding="utf8"))
T = tempfile.mkdtemp()
for ev, make in L.items():
    x = make()
    x = x / np.abs(x).max()
    env = np.sqrt(np.convolve(x * x, np.ones(2205) / 2205, "same"))
    x *= 10 ** (QUIET[ev] / 20) / np.sqrt((env[env > env.max() * .25] ** 2).mean())
    x = np.tanh(x / .95) * .95
    f = "sfx/dedede/%s_1.ogg" % ev
    with wave.open(T + "/a.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", T + "/a.wav", "-c:a", "libvorbis", "-q:a", "5", A + f], check=True)
    I["sfx/dedede/" + ev] = {"files": [f], "about": "made in tools/import/waddle_dee_sounds.py", "secs": [round(len(x) / R, 2)]}
    print(ev, round(len(x) / R, 2), "peak %.2f" % np.abs(x).max())
open(A + "index.json", "w", encoding="utf8", newline="\n").write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in I.items()) + "\n}\n")
