"""Sonic.exe's sounds, layered from recordings that are in the game already (their origins: docs/CREDITS.md), and their lines in index.json.
  <python> tools/import/exe_sounds.py      (needs ffmpeg and ffprobe)
A layer: file below assets/audio, pitch, dB, delay in ms, more ffmpeg filters."""
import json
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor

A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
CRUSH = "acrusher=bits=7:samples=7:mix=0.75:mode=log"  # An old sound chip.
S = {}
for i in (1, 2):
    S["cut_%d" % i] = (.4, [("sfx/kled/cut_%d" % i, .95 + .08 * i, 0, 0, CRUSH), ("sfx/flandre/tear_1", 1.5 + .1 * i, -9, 0, "")])
    S["whip_%d" % i] = (.6, [("sfx/rat_chef/swing_%d" % i, .8, -1, 0, ""), ("sfx/jerma/squelch_1", 1.0 + .2 * i, -5, 0, CRUSH)])
    S["step_%d" % i] = (.12, [("sfx/rat_chef/slap_%d" % i, 1.9, -8, 0, CRUSH)])
    S["munch_%d" % i] = (.45, [("sfx/freddy_fazbear/gnaw_1", .85 + .15 * i, 0, 0, ""), ("sfx/rat_chef/splat_%d" % i, .9, -4, 20, ""), ("sfx/epic_gamer/crunch_%d" % i, .7, -3, 0, "")])
    S["break_%d" % i] = (.3, [("sfx/epic_gamer/zap_1", .5 + .3 * i, 0, 0, "acrusher=bits=4:samples=20:mix=1"), ("sfx/koishi/vanish_1", .6 * i, -8, 0, CRUSH)])
S["cut_big_1"] = (.7, [("sfx/kled/rip_big_1", .85, 1, 0, CRUSH), ("sfx/rat_chef/splat_2", .8, -2, 10, "")])
S["jump_1"] = (.35, [("sfx/koishi/jump_1", .8, 0, 0, CRUSH), ("sfx/frank/boing_1", 1.7, -9, 0, CRUSH)])
S["charge_1"] = (.24, [("sfx/rat_chef/swing_2", 1.6, 0, 0, CRUSH), ("sfx/frank/skid_1", 1.5, -8, 0, CRUSH)])
S["release_1"] = (.9, [("sfx/rat_chef/dash_1", 1.1, 2, 0, CRUSH), ("sfx/frank/skid_1", 1.2, -5, 0, "")])
S["stop_1"] = (.35, [("sfx/frank/skid_1", 1.7, 0, 0, "atrim=0:0.4"), ("sfx/rat_chef/giant_step_1", 1.2, -4, 0, "")])
S["spin_hit_1"] = (.6, [("sfx/epic_gamer/smack_1", .75, 1, 0, CRUSH), ("sfx/rat_chef/giant_step_1", .8, 0, 0, "")])
S["slam_1"] = (1.0, [("sfx/rat_chef/giant_step_2", .7, 3, 0, ""), ("sfx/epic_gamer/quake_1", 1.3, -5, 0, CRUSH)])
S["spring_1"] = (.7, [("sfx/frank/boing_big_1", 1.15, 1, 0, CRUSH)])
S["goner_1"] = (1.6, [("sfx/koishi/appear_1", .45, 2, 0, CRUSH), ("sfx/epic_gamer/wheeze_1", .5, -8, 80, "")])
S["goner_hit_1"] = (.8, [("sfx/koishi/vanish_1", .5, 0, 0, CRUSH), ("sfx/epic_gamer/smack_2", .6, 0, 0, "")])
S["screen_1"] = (.5, [("sfx/epic_gamer/zap_1", .35, 0, 0, "acrusher=bits=4:samples=24:mix=1"), ("sfx/harambe/roar_1", 1.7, -4, 0, CRUSH)])
S["open_1"] = (.45, [("sfx/jerma/squelch_1", .7, 0, 0, ""), ("sfx/frank/squeak_1", .5, -8, 0, CRUSH)])
S["chomp_1"] = (.5, [("sfx/freddy_fazbear/jaws_1", .9, 3, 0, CRUSH), ("sfx/epic_gamer/crunch_1", .75, 0, 10, "")])
S["writhe_1"] = (1.2, [("sfx/jerma/squelch_1", .5, 0, 0, ""), ("sfx/zangief/crunch_1", .7, 0, 250, ""), ("sfx/freddy_fazbear/crunch_1", .8, -2, 480, ""), ("sfx/epic_gamer/wheeze_1", .45, -4, 0, CRUSH)])
S["roar_1"] = (2.2, [("sfx/harambe/roar_1", .55, 3, 0, CRUSH), ("sfx/zangief/roar_1", .5, 0, 40, ""), ("sfx/rat_chef/rumble_1", .8, -2, 0, "")])
S["growl_1"] = (.7, [("sfx/harambe/grunt_1", .5, 2, 0, CRUSH), ("sfx/rat_chef/swing_1", .55, -3, 0, "")])
S["back_1"] = (.7, [("sfx/koishi/vanish_1", .7, 0, 0, CRUSH), ("sfx/jerma/squelch_1", 1.2, -6, 0, "")])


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


jobs = [("sfx/rewrite_sonic", n, s) for n, s in S.items()]
with ThreadPoolExecutor(4) as pool:
    made = list(pool.map(make, jobs))
path = os.path.join(A, "index.json")
index = json.load(open(path, encoding="utf-8"))
for k in [k for k in index if k.startswith("sfx/rewrite_sonic/")]:
    del index[k]
for out, sources in made:
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "%s/%s" % (A, out)]))
    e = index.setdefault(out.rsplit("_", 1)[0], {"files": [], "about": "", "secs": []})
    e["files"].append(out)
    e["secs"].append(round(secs, 2))
    e["about"] = "layered from recordings already in the game (tools/import/exe_sounds.py): " + ", ".join(sorted({s.rsplit("_", 1)[0] for s in sources} | set(filter(None, e["about"].partition(": ")[2].split(", ")))))
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
print("made", len(made))
