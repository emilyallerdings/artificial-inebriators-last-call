"""The full songs for the jukebox: python tools/import/jukebox_songs.py <folder>   (from the project folder; needs ffmpeg)
<folder> has the owner's files ("YouTube songs/ogg", 2026-12-31), found by a piece of their name. Each gets the loudness of the game's other
songs, loses the silence at its ends and is written as assets/audio/music/full_<id>_1.ogg, with its line in index.json. Titles: src/core/tunes.gd."""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
D, A, LOUD = sys.argv[1], "assets/audio", -15.0
SONGS = {"sans": "015. sans.", "black_knife": "Black Knife", "sandstorm": "Sandstorm", "toreador": "Toreador March", "flower_man": "Flower Man", "halo": "Halo",
         "world_is_mine": "World Is Mine", "jotaro": "Jotaro's Theme", "lava_chicken": "Lava Chicken", "dedede": "King Dedede's Theme", "sea_shanty": "Sea Shanty 2",
         "slider": "Slider", "koishi": "Koishi Komeiji", "subway_surfers": "Subway Surfers", "owen": "U.N. Owen", "toxic_crisis": "Toxic Crisis",
         "zangief": "Zangief Theme", "master_spark": "Master Spark"}
TRIM = "silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.02,areverse,silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.3,areverse"


def ff(*a):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", *a], capture_output=True, text=True, encoding="utf-8", errors="replace", check=True, timeout=100).stderr


def loud(f):
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", ff("-i", f, "-vn", "-af", "ebur128", "-f", "null", "-"))[-1])


def one(id_):
    found = [f for f in os.listdir(D) if SONGS[id_] in f]
    assert len(found) == 1, (id_, found)
    src, out = os.path.join(D, found[0]), "music/full_%s_1.ogg" % id_
    was = loud(src)
    ff("-v", "error", "-y", "-i", src, "-vn", "-map_metadata", "-1", "-af", "%s,volume=%.2fdB,alimiter=limit=0.89:level=false" % (TRIM, LOUD - was), "-ar", "44100", "-ac", "2", "-c:a", "libvorbis", "-q:a", "5", "%s/%s" % (A, out))
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "%s/%s" % (A, out)]))
    print("%-15s %6.1f LUFS -> %.1f, %.1f s" % (id_, was, loud("%s/%s" % (A, out)), secs), flush=True)
    return '  "music/full_%s": %s' % (id_, json.dumps({"files": [out], "about": "Supplied by the owner: \"%s\"" % " ".join(found[0][:-4].replace("\u200b", "").split()), "secs": [round(secs, 2)]}, ensure_ascii=False))


with ThreadPoolExecutor(5) as pool:
    lines = list(pool.map(one, SONGS))
path = A + "/index.json"
text = open(path, encoding="utf-8", newline="").read()
text = re.sub(r'(?m)^  "music/full_.*\n', "", text)
text, n = re.subn(r'(?m)^  "music/menu": .*\n', lambda m: m.group(0) + "".join(l + ",\n" for l in lines), text)
assert n == 1
json.loads(text)
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text)
