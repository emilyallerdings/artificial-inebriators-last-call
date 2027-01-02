"""The RX-7's tyres, from real recordings: assets/audio/sfx/rx7/squeal and chirp, and their lines in index.json. The engine: rx7_engine.py.
  py tools/import/tsukuba/rx7_sounds.py <tmp>        from the project folder; needs numpy, ffmpeg and curl"""
import json, os, subprocess, sys, wave
import numpy as np

TMP, OUT, SR = sys.argv[1], "assets/audio/sfx/rx7/", 44100
SQUEAL, CHIRP = "71/71739_995351", "71/71737_995351"


def wav(src, to):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-ac", "1", "-ar", str(SR), to], check=True)
    w = wave.open(to)
    return np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.0


def loop(x, fade, search):
    """Closes it: the end runs into what came before the start, where the two fit best."""
    n, m = int(fade * SR), int(search * SR)
    head = x[:n]
    fits = [np.dot(head, x[len(x) - n - k:len(x) - k]) / (np.linalg.norm(x[len(x) - n - k:len(x) - k]) + 1e-9) for k in range(m)]
    x = x[:len(x) - int(np.argmax(fits))]
    u = np.linspace(0, 1, n)
    same = max(fits) / (np.linalg.norm(head) + 1e-9)
    a, b = (np.sin(u * np.pi / 2), np.cos(u * np.pi / 2)) if same < .5 else (u, 1 - u)
    print("   ends fit %.2f" % same)
    return np.r_[x[:n] * a + x[-n:] * b, x[n:-n]]


def even(x, width=.25):
    """The same loudness all along."""
    k = np.hanning(int(width * SR))
    e = np.sqrt(np.convolve(np.pad(x ** 2, len(k) // 2, "reflect"), k / k.sum(), "same")[len(k) // 2:][:len(x)])
    return x / np.maximum(e, e.max() * .1)


def cut(x, low, high):
    X, f = np.fft.rfft(x), np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / np.sqrt(1 + (low / np.maximum(f, 1)) ** 6) / np.sqrt(1 + (f / high) ** 6), len(x))


def save(name, x, loud=.16):
    x = x * loud / np.sqrt((x ** 2).mean())
    x = np.where(np.abs(x) > .7, np.sign(x) * (.7 + .28 * np.tanh((np.abs(x) - .7) / .28)), x)
    os.makedirs(OUT, exist_ok=True)
    p = TMP + "/out.wav"
    w = wave.open(p, "wb")
    w.setparams((1, 2, SR, 0, "NONE", ""))
    w.writeframes((x * 32767).astype("<i2").tobytes())
    w.close()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-c:a", "libvorbis", "-q:a", "6", OUT + name + "_1.ogg"], check=True)
    print(name, "%.2f s" % (len(x) / SR))
    return round(len(x) / SR, 2)


secs = {}
for part in (SQUEAL, CHIRP):
    p = TMP + "/" + part[3:8] + ".mp3"
    if not os.path.exists(p):
        subprocess.run(["curl", "-s", "-o", p, "https://cdn.freesound.org/previews/%s-hq.mp3" % part], check=True)
x = cut(wav(TMP + "/71739.mp3", TMP + "/s.wav"), 380, 11000)[int(2.9 * SR):int(14.0 * SR)]
secs["squeal"] = save("squeal", loop(even(x, .6), .5, .05), .15)
x = cut(wav(TMP + "/71737.mp3", TMP + "/s.wav"), 350, 11000)[int(5.9 * SR):int(6.5 * SR)]
x[:600] *= np.linspace(0, 1, 600)
x[-9000:] *= np.linspace(1, 0, 9000) ** 2
secs["chirp"] = save("chirp", x, .13)

p = "assets/audio/index.json"
about = {"squeal": "freesound.org (CC0) Chrysler LHS tire squeal 04, freesound.org/s/71739, eleven seconds of it made into a loop", "chirp": "freesound.org (CC0) Chrysler LHS tire squeal 02, freesound.org/s/71737"}
lines = [l for l in open(p, encoding="utf8").read().split("\n") if '"sfx/rx7/squeal"' not in l and '"sfx/rx7/chirp"' not in l]
new = ['  "sfx/rx7/%s": %s,' % (k, json.dumps({"files": ["sfx/rx7/%s_1.ogg" % k], "about": about[k], "secs": [v]}, ensure_ascii=False)) for k, v in secs.items()]
lines[1:1] = new
json.loads("\n".join(lines))
open(p, "w", encoding="utf8", newline="\n").write("\n".join(lines))
