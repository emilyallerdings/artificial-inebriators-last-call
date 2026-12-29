"""Ogreman's sounds, layered from recordings that are in the game already (their origins: docs/CREDITS.md), and their lines in index.json.
  <python> tools/import/ogreman_sounds.py      (needs ffmpeg and ffprobe)
A layer: file below assets/audio, pitch, dB, delay in ms, more ffmpeg filters."""
import json
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor

A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
LOW, DULL = "lowpass=f=300,volume=5dB", "lowpass=f=1800"
S = {}
for i in (1, 2, 3):
    S["fist_%d" % i] = (.45, [("sfx/epic_gamer/smack_%d" % (i % 2 + 1), .8 + .04 * i, 0, 0, ""), ("sfx/rat_chef/slap_%d" % i, .7, -4, 0, ""), ("sfx/rat_chef/giant_step_%d" % i, .8, -5, 4, LOW)])
    S["step_%d" % i] = (.4, [("sfx/rat_chef/giant_step_%d" % i, .75, -9, 0, LOW), ("sfx/rat_chef/splat_%d" % i, 1.2, -15, 10, DULL)])
    S["swing_%d" % i] = (.6, [("sfx/rat_chef/swing_%d" % i, .62, 0, 0, "")])
    S["squelch_%d" % i] = (.5, [("sfx/rat_chef/splat_%d" % i, .85 + .1 * i, -6, 0, DULL)])
    S["bubble_%d" % i] = (.6, [("sfx/epic_gamer/gulp_%d" % (i % 2 + 1), .55 + .1 * i, -4, 0, DULL), ("sfx/rat_chef/splat_%d" % i, .6, -14, 60, DULL)])
    S["layer_%d" % i] = (.4, [("sfx/epic_gamer/crunch_%d" % i, 1.05, 0, 0, ""), ("sfx/rat_chef/splat_%d" % i, 1.5, -5, 0, "")])
    S["grunt_%d" % i] = (.6, [("sfx/harambe/grunt_%d" % i, .86, 0, 0, "")])
for i in (1, 2):
    S["belly_%d" % i] = (.8, [("sfx/epic_gamer/flop_%d" % i, .82, 2, 0, ""), ("sfx/epic_gamer/boing_%d" % i, .6, -12, 0, ""), ("sfx/rat_chef/giant_step_%d" % i, .6, -2, 0, LOW)])
    S["onion_%d" % i] = (.8, [("sfx/epic_gamer/crunch_%d" % (i + 3), .8, 2, 0, ""), ("sfx/rat_chef/splat_%d" % i, .8, 0, 8, ""), ("sfx/rat_chef/burst_%d" % i, .7, -4, 0, "")])
    S["land_%d" % i] = (.6, [("sfx/epic_gamer/flop_%d" % (i + 1), .8, -5, 0, DULL), ("sfx/rat_chef/giant_step_%d" % i, .65, -5, 0, LOW)])
    S["leap_%d" % i] = (.6, [("sfx/rat_chef/swing_%d" % (i + 1), .55, -2, 30, ""), ("sfx/harambe/grunt_%d" % i, .92, -7, 0, "")])
    S["dash_%d" % i] = (.7, [("sfx/rat_chef/swing_%d" % (i + 2), .5, 0, 0, ""), ("sfx/rat_chef/splat_%d" % i, .8, -8, 0, DULL)])
S["stomp_1"] = (1.1, [("sfx/rat_chef/giant_step_1", .5, 3, 0, ""), ("sfx/rat_chef/splat_1", .6, 3, 15, ""), ("sfx/rat_chef/splat_3", .8, 0, 130, "")])
S["roar_1"] = (2.0, [("sfx/harambe/roar_1", .74, 2, 0, "highpass=f=70"), ("sfx/harambe/roar_1", .62, -4, 25, DULL), ("sfx/rat_chef/rumble_1", 1.0, -6, 0, LOW)])
S["inhale_1"] = (.5, [("sfx/epic_gamer/wheeze_1", .7, 0, 0, "atrim=0:0.34")])
S["start_1"] = (1.4, [("sfx/rat_chef/rumble_1", 1.1, 0, 0, ""), ("sfx/epic_gamer/burp_1", .62, -3, 60, "")])
S["crash_1"] = (1.9, [("sfx/epic_gamer/quake_1", .8, 2, 0, ""), ("sfx/epic_gamer/flop_1", .6, 2, 0, ""), ("sfx/rat_chef/splat_2", .5, 3, 20, ""), ("sfx/rat_chef/splat_1", .65, 0, 180, "")])
VOICE = {"hurt_%d" % i: (.7, [("sfx/harambe/grunt_%d" % i, .8, 0, 0, "")]) for i in (1, 2, 3)}
VOICE["spawn_1"] = (1.2, [("sfx/epic_gamer/burp_1", .55, 2, 0, "")])
VOICE["death_1"] = (2.6, [("sfx/harambe/roar_1", .56, 0, 0, "highpass=f=60")])


def make(job):
    folder, name, (secs, layers) = job
    parts, graph, mix = [], "", ""
    for i, (f, pitch, db, wait, more) in enumerate(layers):
        parts += ["-i", "%s/%s.ogg" % (A, f)]
        graph += "[%d:a]aresample=44100,aformat=channel_layouts=mono,%sasetrate=%d,aresample=44100,volume=%gdB,adelay=%d[a%d];" % (i, more + "," if more else "", 44100 * pitch, db, wait, i)
        mix += "[a%d]" % i
    os.makedirs("%s/%s" % (A, folder), exist_ok=True)
    out = "%s/%s.ogg" % (folder, name)
    graph += "%samix=inputs=%d:normalize=0:duration=longest,alimiter=limit=0.8:level=0,apad=whole_dur=%g,atrim=0:%g,afade=t=out:st=%g:d=%g[o]" % (mix, len(layers), secs, secs, secs * .75, secs * .25)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", *parts, "-filter_complex", graph, "-map", "[o]", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", "%s/%s" % (A, out)], check=True, timeout=20)  # Without a length apad never ends here.
    return out, [f for f, *_ in layers]


jobs = [("sfx/ogreman", n, s) for n, s in S.items()] + [("voice/ogreman", n, s) for n, s in VOICE.items()]
with ThreadPoolExecutor(4) as pool:
    made = list(pool.map(make, jobs))
path = os.path.join(A, "index.json")
index = json.load(open(path, encoding="utf-8"))
for k in [k for k in index if k.startswith(("sfx/ogreman/", "voice/ogreman/"))]:
    del index[k]
for out, sources in made:
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "%s/%s" % (A, out)]))
    e = index.setdefault(out.rsplit("_", 1)[0], {"files": [], "about": "", "secs": []})
    e["files"].append(out)
    e["secs"].append(round(secs, 2))
    e["about"] = "layered from recordings already in the game (tools/import/ogreman_sounds.py): " + ", ".join(sorted({s.rsplit("_", 1)[0] for s in sources} | set(filter(None, e["about"].partition(": ")[2].split(", ")))))
index["music/ult_ogreman"] = dict(index["music/ult_yani"])
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
print("made", len(made))
