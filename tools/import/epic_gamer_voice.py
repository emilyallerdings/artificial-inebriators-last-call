"""Epic Gamer's lines, cut out of the owner's own joke clips ("custom audio/Epic Gamer", the sound of the layne_*.ogv from The Amazing Digital
Gangbang 2) and made as loud as everybody else's. Writes assets/audio/voice/epic_gamer and its rows in index.json; needs numpy and ffmpeg.
  python tools/import/epic_gamer_voice.py        (from the project folder; run it again after clean_sounds.py, which drops them)"""
import json
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor

import numpy as np

RATE = 44100
# event: (clip, from second, to second, what he says)
LINES = {
    "spawn": [("frog", .15, 2.85, "Hey guys, what's up?"), ("gamergamer", .5, 1.4, "Hey guys!"), ("steven", 16.8, 21.15, "Hey, I know you from Minecraft!")],
    "kill": [("funnyjoke", 34.4, 36.35, "Hey, I like that joke!"), ("gamecross", 26.45, 29, "To get to the game store!"), ("clown", 15.85, 17.95, "Quit clowning around!")],
    "hurt": [("bunny", 6.7, 7.65, "Oh God!"), ("clown", 8.1, 9.05, "a scream"), ("gamecross", 12.65, 13.55, "a scream"), ("funnyjoke", 11.5, 12.15, "a scream")],
    "death": [("funnyjoke", 43.55, 45.8, "Get out of my head!"), ("gamecross", 21.55, 24.55, "Free me from my hair!")],
    "joke": [("fort", 18.95, 20, "Hey, gamer!"), ("launcher", 11.65, 13.25, "Hey, epic gamer!"), ("bunny", 19.55, 20.95, "Hey, fluffy bunny!"), ("gamecross", 6.45, 7.75, "Hey, road!"), ("spoon", 23.25, 25.65, "Hey, spoon!")],
    "crumbs": [("chickensoup", 34.65, 36.95, "Hey! Chicken soup!")],
    "flop": [("knock", .1, .95, "Knock, knock!")],
    "heart_attack": [("gamecross", 13.9, 24.6, "ten seconds of screaming: God! Free me!"), ("chickensoup", 14.9, 25.7, "ten seconds of screaming: Get out of my head!")],
}


def read(name, a, b):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", "custom audio/Epic Gamer/%s.ogg" % name, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "pipe:1"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).astype(np.float64)[int(a * RATE):int(b * RATE)]


def ready(a, secs=0.3, level=-15):
    """The same as clean_sounds.py does with voices: silence off both ends, loudest 0.3 s at -15 dBFS, peaks held under -1.6."""
    v = abs(a)
    a = a[max(0, np.flatnonzero(v > v.max() * 10 ** (-30 / 20))[0] - 88):np.flatnonzero(v > v.max() * 10 ** (-38 / 20))[-1] + 1].copy()
    a[:220] *= np.linspace(0, 1, 220)
    a[-1323:] *= np.linspace(1, 0, min(1323, len(a)))
    p = np.concatenate([[0], np.cumsum(a ** 2)])
    n = min(int(secs * RATE), len(a))
    a *= 10 ** ((level - 10 * np.log10(((p[n:] - p[:-n]) / n).max())) / 20)
    top, w = 10 ** (-1.6 / 20), 132
    need = np.minimum(1, top / np.maximum(abs(a), 1e-9))
    low = np.lib.stride_tricks.sliding_window_view(np.pad(need, w, constant_values=1), 2 * w + 1).min(1)
    c = np.concatenate([[0], np.cumsum(np.pad(low, w, mode="edge"))])
    return a * (c[2 * w + 1:] - c[:-2 * w - 1]) / (2 * w + 1)


def make(job):
    event, i, (name, a, b, _) = job
    file = "voice/epic_gamer/%s_%d.ogg" % (event, i + 1)
    s = ready(read(name, a, b))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "pipe:0", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", "assets/audio/" + file],
                   input=s.astype(np.float32).tobytes(), check=True)
    return event, file, round(len(s) / RATE, 2)


os.makedirs("assets/audio/voice/epic_gamer", exist_ok=True)
with ThreadPoolExecutor(6) as pool:
    made = list(pool.map(make, [(e, i, l) for e, lines in LINES.items() for i, l in enumerate(lines)]))
path = "assets/audio/index.json"
with open(path, encoding="utf-8", newline="") as f:
    text = f.read()
end = "\r\n" if "\r\n" in text else "\n"
rows = [r for r in text.split(end) if not r.startswith('  "voice/epic_gamer/')]
new = []
for event in sorted(LINES):
    mine = [m for m in made if m[0] == event]
    new.append('  "voice/epic_gamer/%s": {"files": %s, "about": %s, "secs": %s},' % (event, json.dumps([m[1] for m in mine]), json.dumps("Epic Gamer: " + "; ".join(l[3] for l in LINES[event])), json.dumps([m[2] for m in mine])))
at = next(i for i, r in enumerate(rows) if r.startswith('  "voice/') and r > '  "voice/epic_gamer/')
rows[at:at] = new
text = end.join(rows)
json.loads(text)
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text)
print("INFO", len(made), "recordings", [m[2] for m in made])
