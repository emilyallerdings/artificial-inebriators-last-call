"""Checks assets/audio: every event the game asks for is there, files exist, peaks, silence at the start, loudness per kind.
python check_sounds.py <project>"""
import json
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

ROOT = sys.argv[1]
OUT = os.path.join(ROOT, "assets/audio")
index = json.load(open(os.path.join(OUT, "index.json"), encoding="utf8"))
design = open(os.path.join(ROOT, "docs/DESIGN.md"), encoding="utf8").read()
fighters, maps = (re.findall(r"^\| ([a-z_0-9]+) \|", part, re.M) for part in design.split("## Fighters")[1].split("## Maps"))
fighters, maps = [f for f in fighters if f != "id"], [m for m in maps if m != "id"]
need = ["common/" + n for n in "punch punch_heavy whoosh explosion step land jump dash metal_hit smash wall_splat launch ko perfect bell time_stop jump_pad pickup drink_appears "
        "ult_ready ult_start ui_move ui_click ui_back ui_confirm ui_error countdown".split()]
need += ["announcer/" + n for n in "fight game_over winner three two one sudden_death".split()] + ["music/menu", "music/match"]
need += ["music/map_" + m for m in maps] + ["music/ult_" + f for f in fighters] + ["sfx/jotaro/time_stop", "sfx/jotaro/time_resume"]
missing = [n for n in need if n not in index]
print("events", len(index), " asked for", len(need), " missing", missing or "none")
for f in fighters:
    gone = [e for e in ("spawn", "kill", "hurt", "death", "special", "trick", "ult", "taunt") if "voice/%s/%s" % (f, e) not in index]
    if gone:
        print("  no recording:", f, ", ".join(gone))


def measure(f):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(OUT, f), "-f", "f32le", "-ac", "1" if not f.startswith("music") else "2", "-ar", "44100", "pipe:1"], capture_output=True, check=True)
    a = np.frombuffer(r.stdout, np.float32).reshape(-1, 2 if f.startswith("music") else 1)
    v = abs(a).max(1)
    n = min(len(a), int(44100 * (3 if f.startswith("music") else 0.1 if f[0] in "sc" else 0.3)))
    c = np.concatenate([[0], np.cumsum((a.astype(float) ** 2).mean(1))])
    return f, 20 * np.log10(v.max()), np.flatnonzero(v > v.max() * 0.0126)[0] / 44.1, 10 * np.log10(((c[n:] - c[:-n]) / n).max()), len(a) / 44100


files = sorted({f for e in index.values() for f in e["files"]})
lost = [f for f in files if not os.path.exists(os.path.join(OUT, f))]
with ThreadPoolExecutor(4) as pool:
    rows = list(pool.map(measure, [f for f in files if f not in lost]))
bad = [r for r in rows if r[1] > -0.99 or r[2] > 11 and not r[0].startswith("music")]
print("files", len(files), " gone", lost or "none", " peak over -1 dBFS or over 11 ms of silence (effects and speech):", bad or "none")
for kind in ("voice", "sfx", "common", "announcer", "music"):
    k = np.array([r[1:] for r in rows if r[0].startswith(kind)])
    print("%-10s %3d files  loudness %.1f (from %.1f to %.1f)  peak %.1f  longest silence %.1f ms  %.1f to %.1f s" % (
        kind, len(k), np.median(k[:, 2]), k[:, 2].min(), k[:, 2].max(), k[:, 0].max(), k[:, 1].max(), k[:, 3].min(), k[:, 3].max()))
    for r in sorted((r for r in rows if r[0].startswith(kind)), key=lambda r: r[3])[:4]:
        print("     quietest: %-36s %.1f dB" % (r[0], r[3]))
sys.exit(bool(missing or lost or bad))
