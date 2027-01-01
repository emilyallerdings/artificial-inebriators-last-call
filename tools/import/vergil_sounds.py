"""Vergil's sounds, out of CC0 recordings: python tools/import/vergil_sounds.py  (needs numpy and ffmpeg; fetches the previews from freesound.org)
L: event: versions, each a list of (recording, from, to, pitch, starts at, dB)."""
import json, os, subprocess, tempfile, urllib.request, wave
import numpy as np
A, R = "assets/audio/", 44100
CACHE = os.path.join(tempfile.gettempdir(), "vergil_sounds")
FS = {  # name: (preview, title)
    "resheathe": ("467/467292_9895957", "Sword re-sheathed.wav"), "draw": ("417/417035_6456158", "Quick Sword Draw.mp3"), "block": ("616/616493_702542", "block3.wav"), "clash": ("326/326868_4077311", "Sword_Clash (7).wav"),
    "body": ("411/411122_1424100", "Sword hits the body.wav"), "can": ("612/612089_9204068", "Opening soda can (close)"), "sip": ("320/320139_140737", "Drink Sip and Swallow"), "chair": ("161/161225_544580", "Plastic chair dragged on stone outside.wav"),
    "storm": ("341/341941_6094319", "wind rain thunder 01 49sec.mp3"), "dark": ("657/657795_685248", "Dark Whoosh"), "ghost": ("850/850767_18681946", "Ghostly Whoosh - Horror Game UI")}
D1, D2, D3 = "sfx/dedede/swing_1", "sfx/dedede/swing_2", "sfx/dedede/swing_3"
L = {
    "swing": [[(D3, 0, .34, 1.7, 0, 0), ("draw", .1, .4, 1.5, 0, -13)], [(D1, 0, .47, 1.9, 0, 0), ("draw", .15, .45, 1.7, 0, -14)], [(D2, 0, .46, 1.8, 0, 0), ("draw", .1, .4, 1.35, 0, -14)]],
    "cut": [[("body", 0, .5, 1.25, 0, 0)], [("body", 0, .5, 1.45, 0, 0)], [("body", 0, .5, 1.1, 0, 0)]],
    "cut_deep": [[("body", 0, .7, .85, 0, 0), ("clash", 0, .25, 1.1, 0, -12)]],
    "parry": [[("clash", 0, .5, 1.0, 0, 0), ("block", 0, .5, 1.0, 0, -3)], [("clash", 0, .5, 1.15, 0, 0), ("block", 0, .5, 1.1, 0, -5)], [("clash", 0, .5, .9, 0, -2), ("block", 0, .5, .92, 0, 0)]],
    "draw": [[("draw", 0, .7, 1, 0, 0)]],
    "distant": [[("dark", .5, 1.4, 1.7, 0, 0), (D3, 0, .34, 1.2, 0, 0), ("draw", .1, .6, 1.2, .02, -6)]],
    "sheathe": [[("resheathe", .1, .95, 1, 0, 0)]],
    "click": [[("block", 0, .3, 1.5, 0, 0), ("clash", 0, .12, 1.7, 0, -8)]],
    "gather": [[("ghost", .05, 1.0, 1.9, 0, -2), ("dark", .4, 1.2, 1.5, .05, -7), ("resheathe", .6, .95, 1.6, 0, -8)]],
    "shadow": [[("dark", .45, 1.3, 2.0, 0, 0)], [("dark", .45, 1.3, 2.25, 0, 0)]],
    "time_stop": [[("ghost", .05, 1.6, .8, 0, 0), ("dark", .4, 1.5, .7, 0, -2)]],
    "can_open": [[("can", 1.0, 1.35, 1, 0, 0), ("can", 2.35, 2.75, 1, .2, 0)]],
    "sip": [[("sip", 1.35, 2.1, 1, 0, 0)]],
    "chair": [[("chair", .25, 1.5, 1, 0, 0)]],
    "storm": [[("storm", 14, 25.5, 1, 0, 0)]],
    "thunder": [[("sfx/child/thunder_1", 0, 4, .9, 0, 0)], [("sfx/child/thunder_2", 0, 4, .95, 0, 0)]]}
LOUD = {"swing": -19, "cut": -15, "cut_deep": -14, "click": -14, "gather": -18, "sheathe": -17, "sip": -18, "shadow": -17, "storm": -18}


def get(name, a, b, pitch):
    f = A + name + ".ogg"
    if name in FS:
        os.makedirs(CACHE, exist_ok=True)
        f = os.path.join(CACHE, name + ".mp3")
        if not os.path.exists(f):
            q = urllib.request.Request("https://cdn.freesound.org/previews/%s-hq.mp3" % FS[name][0], headers={"User-Agent": "Mozilla/5.0"})
            open(f, "wb").write(urllib.request.urlopen(q, timeout=30).read())
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "fatal", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], stdout=subprocess.PIPE, check=True).stdout, np.float32).astype(float)[int(a * R):int(b * R)]
    if pitch != 1:
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    x = x / np.abs(x).max()
    n, m = min(90, len(x) // 4), min(int(.09 * R), len(x) // 3)
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m) ** 1.5
    return x


made = {}
T = tempfile.mkdtemp()
os.makedirs(A + "sfx/vergil", exist_ok=True)
for ev, versions in L.items():
    key = "sfx/vergil/" + ev
    e = made[key] = {"files": [], "about": "", "secs": []}
    for i, parts in enumerate(versions):
        got = [(int(at * R), get(n, a, b, p) * 10 ** (db / 20)) for n, a, b, p, at, db in parts]
        x = np.zeros(max(s + len(y) for s, y in got))
        for s, y in got:
            x[s:s + len(y)] += y
        if ev == "storm":  # Runs on and on: the tail is faded into the head.
            k = int(1.5 * R); w = np.linspace(0, 1, k); x[:k] = x[:k] * np.sqrt(w) + x[-k:] * np.sqrt(1 - w); x = x[:-k]
        env = np.sqrt(np.convolve(x * x, np.ones(2205) / 2205, "same"))
        x *= 10 ** (LOUD.get(ev, -15) / 20) / np.sqrt((env[env > env.max() * .25] ** 2).mean())
        x = np.tanh(x / .95) * .95
        f = "%s_%d.ogg" % (key, i + 1)
        with wave.open(T + "/a.wav", "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", T + "/a.wav", "-c:a", "libvorbis", "-q:a", "5", A + f], check=True)
        e["files"].append(f); e["secs"].append(round(len(x) / R, 2))
    names = sorted({p[0] for v in versions for p in v})
    e["about"] = "freesound.org CC0, layered: " + ", ".join('"%s" s/%s' % (FS[n][1], FS[n][0].split("/")[1].split("_")[0]) if n in FS else n[4:] for n in names)
    print(key, e["secs"])
I = json.load(open(A + "index.json", encoding="utf8"))
I.update(made)
open(A + "index.json", "w", encoding="utf8", newline="\n").write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in I.items()) + "\n}\n")
