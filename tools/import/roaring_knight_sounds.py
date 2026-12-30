"""The Roaring Knight's sounds, and their lines in index.json.
  <python> tools/import/roaring_knight_sounds.py [folder with the clips] [only what has this in its name]      (needs ffmpeg and ffprobe)
The ultimate's music is "Black Knife" from 1:18 on, black_knife.webm: youtube.com/watch?v=B8Us0DZgexw, which the owner picked.
The charge, the roar and part of the sword and slash sounds are Deltarune's own (Toby Fox), cut out of the recording the owner
picked: youtube.com/watch?v=Sx1e-KDy500, fight.mp4 is 0:45-2:40 of it, ult.mp4 is 4:22-4:55; and the roar, cut, hurt and jump from
myinstants.com/en/search/?name=roaring (roaring-knight-*.mp3), which the owner picked as well. Without the folder only the layered ones are made.
A layer: file below assets/audio (or a clip), pitch, dB, delay in ms, more ffmpeg filters."""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
CLIPS = sys.argv[1] if len(sys.argv) > 1 else None
ONLY = sys.argv[2] if len(sys.argv) > 2 else ""
CLIP = (".mp4", ".mp3", ".webm")
LOW = "lowpass=f=300,volume=5dB"


def cut(a, b, more=""):
    return "atrim=%g:%g,asetpts=PTS-STARTPTS,afade=t=in:d=0.01%s" % (a, b, more)


S = {}
for i in (1, 2, 3):
    S["swing_%d" % i] = (.5, [("sfx/flowery/petal_swing_%d" % (i % 2 + 1), .82 + .06 * i, 0, 0, ""), ("sfx/koishi/knife_%d" % i, .8, -8, 0, "")])
    S["hit_%d" % i] = (.6, [("sfx/koishi/cut_hit_1", .9 + .08 * i, 0, 0, ""), ("sfx/flandre/tear_1", 1.0 + .06 * i, -6, 0, "")])
    S["echo_%d" % i] = (.4, [("sfx/koishi/cut_hit_1", 1.45 + .1 * i, -6, 0, "highpass=f=700")])
for i in (1, 2):
    S["hit_big_%d" % i] = (.9, [("sfx/koishi/cut_hit_1", .7 + .05 * i, 2, 0, ""), ("sfx/flowery/kick_hit_%d" % i, .8, -2, 0, ""), ("sfx/flandre/tear_1", .8, -2, 10, "")])
    S["orb_%d" % i] = (.5, [("sfx/flowery/dash_go_%d" % i, 1.1, -2, 0, ""), ("sfx/flandre/dash_1", .7, -4, 0, "")])
    S["jump_%d" % i] = (.3, [("sfx/flandre/dash_1", .8 + .08 * i, -7, 0, "")])
S["appear_1"] = (.6, [("sfx/koishi/aocf_line_1", 1.25, -4, 0, ""), ("sfx/flandre/shard_1", .7, -8, 0, "")])
S["lines_1"] = (.7, [("sfx/koishi/aocf_line_1", .75, 0, 0, ""), ("sfx/flowery/creep_1", .7, -4, 0, "")])
S["star_1"] = (1.2, [("sfx/koishi/aocf_heart_big_1", .8, -2, 0, "")])
if CLIPS:
    CUT, JUMP = "roaring-knight-cut.mp3", "roaring-knight-jump.mp3"
    S["charge_1"] = (.75, [("roaring-knight-roar-full.mp3", 1, 5, 0, cut(1.65, 2.32, ",afade=t=in:d=0.12"))])
    S["roar_long_1"] = (4.6, [("roaring-knight-roar.mp3", 1, 2, 0, "")])
    for i in (1, 2, 3):
        S["swing_%d" % i] = (.7, [(CUT, 1.12 + .08 * i, 6, 0, "")])
    for i in (1, 2):
        S["orb_%d" % i] = (.6, [(JUMP, .95 + .1 * i, 8, 0, "")])
        S["jump_%d" % i] = (.45, [(JUMP, 1.35 + .1 * i, 0, 0, "")])
    S["hit_big_1"] = (1.0, [(CUT, .85, 8, 0, ""), ("sfx/koishi/cut_hit_1", .75, 0, 0, "")])
    S["hit_big_2"] = (1.0, [(CUT, .92, 8, 0, ""), ("sfx/koishi/cut_hit_1", .8, 0, 0, "")])
    S["sword_go_1"] = (.7, [("fight.mp4", 1, 7, 0, cut(52.12, 52.6, ",highpass=f=1500,highpass=f=1500")), (CUT, 1.05, 6, 0, "")])
    S["burst_1"] = (1.1, [("ult.mp4", 1, 5, 0, cut(23.35, 24.4, ",highpass=f=900,highpass=f=900")), ("sfx/flandre/destroyed_1", .9, -5, 0, "")])
    S["slash_1"] = (.95, [("ult.mp4", 1, 7, 0, cut(25.82, 26.4, ",highpass=f=1100,highpass=f=1100")), (CUT, .8, 9, 0, ""), ("sfx/koishi/cut_hit_1", .6, -4, 0, "")])
# In at once, and out slowly once the last cut has landed (5.45 s, see CUT in roaring_knight.gd).
MUSIC = (10.0, [("black_knife.webm", 1, -4.5, 0, cut(78, 88, ",afade=t=in:d=0.15,afade=t=out:st=5.5:d=4.5"))])


def make(job):
    out, (secs, layers) = job
    parts, graph, mix = [], "", ""
    for i, (f, pitch, db, wait, more) in enumerate(layers):
        parts += ["-i", os.path.join(CLIPS, f) if f.endswith(CLIP) else "%s/%s.ogg" % (A, f)]
        graph += "[%d:a]aresample=44100,aformat=channel_layouts=mono,%sasetrate=%d,aresample=44100,volume=%gdB,adelay=%d[a%d];" % (i, more + "," if more else "", 44100 * pitch, db, wait, i)
        mix += "[a%d]" % i
    os.makedirs(os.path.dirname("%s/%s" % (A, out)), exist_ok=True)
    graph += "%samix=inputs=%d:normalize=0:duration=longest,alimiter=limit=0.85:level=0,apad=whole_dur=%g,atrim=0:%g,afade=t=out:st=%g:d=%g[o]" % (mix, len(layers), secs, secs, secs * .75, secs * .25)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", *parts, "-filter_complex", graph, "-map", "[o]", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", "%s/%s" % (A, out)], check=True, timeout=30)
    return out, [f for f, *_ in layers]


jobs = [("sfx/roaring_knight/%s.ogg" % n, s) for n, s in S.items()]
if CLIPS:
    jobs += [("voice/roaring_knight/hurt_%d.ogg" % i, (.72, [("roaring-knight-hurt.mp3", .92 + .06 * i, 6, 0, "")])) for i in (1, 2, 3)]
    jobs.append(("music/ult_roaring_knight_1.ogg", MUSIC))
jobs = [j for j in jobs if ONLY in j[0]]
with ThreadPoolExecutor(4) as pool:
    made = list(pool.map(make, jobs))
path = os.path.join(A, "index.json")
index = json.load(open(path, encoding="utf-8"))
fresh = {out.rsplit("_", 1)[0] for out, _ in made}
for k in fresh:
    index.pop(k, None)
for out, sources in made:
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "%s/%s" % (A, out)]))
    e = index.setdefault(out.rsplit("_", 1)[0], {"files": [], "about": "", "secs": []})
    e["files"].append(out)
    e["secs"].append(round(secs, 2))
    e["about"] = "tools/import/roaring_knight_sounds.py: " + ", ".join(sorted({"Deltarune (Toby Fox)" if s.endswith(CLIP) else s.rsplit("_", 1)[0] for s in sources} | set(filter(None, e["about"].partition(": ")[2].split(", ")))))
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
print("made", len(made))
