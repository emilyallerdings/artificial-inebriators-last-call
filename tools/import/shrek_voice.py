"""Shrek's lines, cut from five clips the owner picked on myinstants.com (2026-12-29), and their lines in index.json.
  <python> tools/import/shrek_voice.py <folder>     (needs ffmpeg and ffprobe)
The folder holds the downloads as onion.mp3, roar.mp3, swamp.mp3, theme.mp3 and bye.mp3. His other sounds: ogreman_sounds.py."""
import json
import os
import re
import subprocess
import sys

A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
SITE = "https://www.myinstants.com/en/instant/"
LOUD = -15.0  # LUFS, about as loud as the other fighters' lines.
# line: (clip, page, what is kept)
LINES = {
    "onion": ("onion", "shrek-ogres-are-like-onions-50918/", "atrim=0:2.02,afade=t=out:st=1.92:d=0.1"),  # "Ogres are like onions!" of a 29 s talk.
    # One long even note of 8 s: its beginning and its end.
    "roar": ("roar", "shrek-roar-83650/", "asplit[a][b];[a]atrim=0:2.2[x];[b]atrim=7.2:8.35,asetpts=PTS-STARTPTS[y];[x][y]acrossfade=d=0.25:c1=qsin:c2=qsin,afade=t=out:st=2.8:d=0.3"),
    "swamp": ("swamp", "what-are-you-doing-in-my-swamp-shrek-70339/", "atrim=0:2.95,afade=t=out:st=2.8:d=0.15"),
    # Only "Somebody once told me the world is gonna roll me".
    "spawn": ("theme", "shrek-theme-song-hd/", "atrim=0.12:5.02,asetpts=PTS-STARTPTS,afade=t=out:st=4.72:d=0.18"),
    "death": ("bye", "shrek-bye-bye-81289/", "atrim=0.18:1.1,asetpts=PTS-STARTPTS,afade=t=out:st=0.8:d=0.12"),
}


def run(*args):
    return subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-y", *args], check=True, timeout=30, capture_output=True, text=True).stderr


path = os.path.join(A, "index.json")
index = json.load(open(path, encoding="utf-8"))
for name, (clip, page, cut) in LINES.items():
    src = os.path.join(sys.argv[1], clip + ".mp3")
    cut = "aresample=44100,aformat=channel_layouts=mono," + cut
    is_now = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", run("-i", src, "-filter_complex", cut + ",ebur128", "-f", "null", "-"))[-1])
    out = "voice/ogreman/%s_1.ogg" % name
    run("-i", src, "-filter_complex", cut + ",volume=%.1fdB,alimiter=limit=0.85:level=0" % (LOUD - is_now), "-map_metadata", "-1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", os.path.join(A, out))
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", os.path.join(A, out)]))
    index["voice/ogreman/" + name] = {"files": [out], "about": "Shrek (DreamWorks), from myinstants: " + SITE + page, "secs": [round(secs, 2)]}
    print("%-6s %.2f s, was %.1f LUFS" % (name, secs, is_now))
index.pop("sfx/ogreman/roar", None)
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
