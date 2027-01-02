"""Josuke's sounds, layered from recordings that are in the game already (their origins: docs/CREDITS.md), and their lines in index.json. He has no spoken lines.
  <python> tools/import/josuke_sounds.py      (needs ffmpeg and ffprobe)
A layer: file below assets/audio, pitch, dB, delay in ms, more ffmpeg filters."""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

if len(sys.argv) > 1:
    sys.exit(__doc__)
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
LOW, BACK = "lowpass=f=300,volume=5dB", "areverse"
J, K, R = "sfx/jotaro/", "sfx/kira/", "sfx/suika/"
S = {}
for i in (1, 2, 3):
    S["punch_%d" % i] = (.5, [(J + "punch_%d" % i, 1.12, 0, 0, ""), (R + "rock_%d" % i, 1.5, -9, 0, "")])
    S["impact_%d" % i] = (.9, [(J + "impact_%d" % i, 1.1, 0, 0, ""), (R + "rock_%d" % i, .9, -5, 10, "")])
    S["mend_%d" % i] = (.45, [(R + "rock_%d" % i, 1.5, -3, 0, "atrim=0:0.5," + BACK), ("sfx/miku/sparkle_1", 1.25, -12, 180, "")])
    S["barrage_%d" % i] = (.6, [(J + "barrage_%d" % i, 1.14, 0, 0, "")])
for i in (1, 2):
    S["swing_%d" % i] = (.5, [(J + "swing_%d" % i, 1.15, 0, 0, "")])
    S["glass_%d" % i] = (.5, [(R + "rock_%d" % i, 2.2, -4, 0, "highpass=f=1500"), ("sfx/miku/sparkle_1", 1.7, -8, 0, "")])
S["stand_1"] = (1.0, [(K + "stand_1", 1.15, 0, 0, "")])
S["dash_1"] = (.55, [(J + "dash_1", 1.14, 0, 0, "")])
S["jump_1"] = (.4, [(J + "jump_1", 1.14, 0, 0, "")])
S["break_1"] = (1.1, [(R + "slam_1", 1.1, 0, 0, ""), (R + "boulder_1", 1.1, -2, 0, "")])
S["rock_1"] = (1.3, [(J + "impact_2", .8, 0, 0, ""), (R + "boulder_1", .8, 0, 30, ""), ("sfx/miku/sparkle_1", .9, -9, 250, "")])
S["burst_1"] = (1.0, [(R + "rock_2", .8, 2, 0, ""), (R + "slam_2", 1.3, -4, 0, "")])
S["rage_1"] = (2.2, [(R + "quake_1", 1.1, 2, 0, ""), (K + "stand_1", .75, 2, 0, ""), (J + "menacing_1", .9, 0, 300, ""), (J + "rush_blow_1", .9, 0, 0, "")])


def make(job):
    name, (secs, layers) = job
    parts, graph, mix = [], "", ""
    for i, (f, pitch, db, wait, more) in enumerate(layers):
        parts += ["-i", "%s/%s.ogg" % (A, f)]
        graph += "[%d:a]aresample=44100,aformat=channel_layouts=mono,%sasetrate=%d,aresample=44100,volume=%gdB,adelay=%d[a%d];" % (i, more + "," if more else "", 44100 * pitch, db, wait, i)
        mix += "[a%d]" % i
    os.makedirs(A + "/sfx/josuke", exist_ok=True)
    out = "sfx/josuke/%s.ogg" % name
    graph += "%samix=inputs=%d:normalize=0:duration=longest,alimiter=limit=0.8:level=0,apad=whole_dur=%g,atrim=0:%g,afade=t=out:st=%g:d=%g[o]" % (mix, len(layers), secs, secs, secs * .75, secs * .25)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", *parts, "-filter_complex", graph, "-map", "[o]", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", "%s/%s" % (A, out)], check=True, timeout=20)
    return out, secs, sorted({f.rsplit("_", 1)[0] for f, *_ in layers})


with ThreadPoolExecutor(4) as pool:
    made = list(pool.map(make, S.items()))
new = {}
for out, secs, sources in made:
    e = new.setdefault(out.rsplit("_", 1)[0], {"files": [], "about": "layered from recordings already in the game (tools/import/josuke_sounds.py): " + ", ".join(sources), "secs": []})
    e["files"].append(out)
    e["secs"].append(secs)
path = os.path.join(A, "index.json")
index = json.load(open(path, encoding="utf-8"))
index = {k: v for k, v in index.items() if not k.startswith("sfx/josuke/")} | new
index["music/ult_josuke"] = dict(index["music/ult_kira"])
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
print("made", len(made))
