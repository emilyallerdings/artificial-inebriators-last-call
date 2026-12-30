"""The Spy's sounds: python -I tools/import/spy_sounds.py <folder with the wav files> <theme>   (needs ffmpeg)
The folder: Spy_*.wav from the Team Fortress 2 wiki. theme: YouTube ciL7OKWSu10, "Right Behind You".
Writes assets/audio/{sfx,voice}/spy and music/ult_spy and their entries in index.json."""
import json, os, re, subprocess, sys

A = "assets/audio/"
WIKI = "Team Fortress 2, the Spy (Valve), from the wiki: https://wiki.teamfortress.com/wiki/Spy_responses"
TUBE = 'Team Fortress 2 Soundtrack, "Right Behind You" (Valve), https://www.youtube.com/watch?v=ciL7OKWSu10'
LOUD = -15.0  # LUFS, about as loud as the other fighters' lines.
VOICE = {
    "spawn": ["battlecry01", "battlecry04", "taunts16"], "kill": ["specialcompleted01", "specialcompleted02", "specialcompleted03", "specialcompleted05", "specialcompleted07", "specialcompleted11", "laughevil01", "goodjob01"],
    "stab": ["specialcompleted12", "taunts06", "laughshort06", "laughevil02", "positivevocalization01", "specialcompleted06"],
    "hurt": ["painsharp01", "painsharp02", "painsharp03", "painsharp04"], "death": ["paincrticialdeath01", "paincrticialdeath02", "paincrticialdeath03"],
    "ult": ["taunts10"], "mother": ["DominationScout01"],
    "taunt": ["laughhappy01", "cheers01", "taunts04"],
}
SFX = {"cloak": ("Spy_cloak", -3, 2.2), "uncloak": ("Spy_uncloak", -2, 2.4), "disguise": ("Spy_disguise_standard", -3, 2.2)}
folder, theme = sys.argv[1:3]


def ff(src, to, before, chain):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *before, "-i", src, "-map_metadata", "-1", "-ac", "1", "-ar", "44100", "-af", chain, "-c:a", "libvorbis", "-q:a", "5", to], check=True)


def length(f):
    return round(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f], capture_output=True, text=True, check=True).stdout), 2)


def loud(f):
    out = subprocess.run(["ffmpeg", "-hide_banner", "-stream_loop", "4", "-i", f, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr  # Several times over, or it is too short to measure.
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", out)[-1])


new = {}
for kind in ("sfx", "voice"):
    os.makedirs(A + kind + "/spy", exist_ok=True)
for name, files in VOICE.items():
    out = []
    for i, f in enumerate(files):
        src, to = os.path.join(folder, "Spy_%s.wav" % f), "voice/spy/%s_%d.ogg" % (name, i + 1)
        ff(src, A + to, [], "volume=%.1fdB,alimiter=limit=0.85:level=0" % (LOUD - loud(src)))
        out.append(to)
    new["voice/spy/" + name] = (out, "%s (%s)" % (WIKI, ", ".join("Spy_" + f for f in files)))
for name, (f, db, most) in SFX.items():
    src, to = os.path.join(folder, f + ".wav"), "sfx/spy/%s_1.ogg" % name
    secs = min(length(src), most)
    ff(src, A + to, [], "volume=%ddB,atrim=0:%.3f,afade=t=out:st=%.3f:d=0.25,alimiter=limit=0.9:level=0" % (db + 3, secs, secs - 0.25))
    new["sfx/spy/" + name] = ([to], "%s (%s)" % (WIKI.replace("the Spy (Valve)", "the Spy's tools (Valve)"), f))
ff(theme, A + "music/ult_spy_1.ogg", ["-ss", "22.36", "-t", "9"], "afade=t=in:d=0.02,afade=t=out:st=8.5:d=0.5,alimiter=limit=0.9:level=0")
new["music/ult_spy"] = (["music/ult_spy_1.ogg"], TUBE + ", from 0:22.4")
new = {k: {"files": f, "about": about, "secs": [length(A + x) for x in f]} for k, (f, about) in new.items()}

# Other people work on this file as well: read it at the last moment, leave everything else exactly as it is.
index = json.loads(open(A + "index.json", encoding="utf8").read())
index = {k: v for k, v in index.items() if not k.startswith(("sfx/spy/", "voice/spy/")) and k != "music/ult_spy"}
index.update(new)
text = "{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n"
open(A + "index.json", "w", encoding="utf8", newline="\n").write(text)
print(len(new), "events,", sum(len(v["files"]) for v in new.values()), "files")
