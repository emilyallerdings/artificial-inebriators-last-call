"""LowTierGod's voice and sounds: python tools/import/lowtiergod_sounds.py <folder>   (from the project folder; needs ffmpeg)
<folder>/src has the sound of the YouTube videos as <id>.m4a, <folder>/snd and <folder>/fxs the myinstants files as they are called there.
Writes assets/audio/{voice,sfx}/lowtiergod and their entries in index.json. The lines were picked so that no slur is in them; the ones
for "You Should... NOW" leave out what stands in the middle on purpose: it is said to real people here."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
D, A = sys.argv[1], "assets/audio"
YT = {"PC": "PCjAs0w2FJ8", "VA": "vAahs4UjbgE", "TS": "4tSkuEstgtY", "FJ": "fjFki3ytC2Y", "G5": "g5ZTwznELnk"}
NAMES = {"PC": 'Red Dale "LTG Rage Compilation"', "VA": 'LG "LowTierGod Destroying His Temu Controller Compilation"', "TS": 'Nicholai "LowTierGod Controller Throw Compilation"', "FJ": 'Worstcase "Low Tier God - Love Yourself NOW"', "G5": 'Red Dale "LowTierGod Rage Compilation VI"'}
# event: [(source, from, seconds or 0 for all of it)]
VOICE = {
    "rage": [("liu-kang-shout-lowtiergod", 0, 0), ("strings", 0, 0), ("dudes-doing-strings", 0, 0), ("ltg-wtf-just-happened", 0, 0), ("ltg-w-tf-w-as-t-hat-b-s", 0, 0), ("ltg-match-already-won", 0, 0), ("ltg-every-night", 0, 0),
             ("lowtiergod-bloop-uwaaaaa", 0, 0), ("ltg-f-ake-a-ss-l-agging-s-hit", 0, 0), ("ltg-s-ame-s-hit", 0, 3.0), ("VA", 573.0, 3.6), ("VA", 670.85, 2.1), ("TS", 268.75, 1.2)],
    "sucks": [("PC", 403.4, 2.65), ("PC", 758.4, 1.55), ("VA", 51.0, 1.6), ("VA", 318.8, 1.1), ("G5", 709.1, 1.7)],
    "should": [("FJ", 7.6, .49)], "now": [("low-tier-god", 1.27, 0)], "love": [("FJ", 7.25, 2.2)],
    "leaves": [("VA", 54.4, 1.0)],
    "spawn": [("ltg-here-we-go", 0, 0), ("2nd-game-lost-in-a-row", 0, 0)],
    "kill": [("betbanned", 0, 0), ("this-duu-was-horrible", 0, 0), ("is-garbage", 0, 0), ("ltg-take-the-w", 0, 0)],
    "taunt": [("ltg-wow", 0, 0), ("horrible", 0, 0), ("G5", 350.5, 1.3), ("ltg-l-ook-a-t-t-his", 0, 0)],
    "hurt": [("rage-quit", 0, 0), ("ltg-bloop", 0, 0), ("VA", 145.0, 1.6)],
    "death": [("ltg-see-got-robbed", 0, 0), ("ltg-i-got-robbed", 0, 2.6)],
}
SFX = {"bolt": [("loud-lightning-strike_4Pl07y3", .04, .55), ("loud-lightning-strike_4Pl07y3", 1.24, .55), ("loud-lightning-strike_4Pl07y3", 2.78, .55)], "strike": [("lightning-strike-cool", .04, 1.5)], "thunder": [("magic-thunder-strike", .35, 3.0)],
       "smash": [("controller-smash", 2.3, 1.6)], "baby": [("crying-baby-sound", 0, 2.1)], "door": [("door-slamming-sound-effect-no-repeats-or-silence-2016", .08, .9)], "gavel": [("gavel-slamming", 0, 0)], "party": [("partyblower", 0, .85)], "violin": [("meme-violin-sad-violin", 0, 0)]}
jobs = [("%s/lowtiergod/%s_%d.ogg" % (k, e, i + 1), s, t, n) for k, all_ in (("voice", VOICE), ("sfx", SFX)) for e, l in all_.items() for i, (s, t, n) in enumerate(l)]


def make(job):
    out, s, t, n = job
    src = "%s/src/%s.m4a" % (D, YT[s]) if s in YT else "%s/%s/%s.mp3" % (D, "snd" if out.startswith("voice") else "fxs", s)
    secs = n or float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", src])) - t
    cut = ["-ss", str(t), "-t", "%.3f" % secs, "-i", src]
    # Everybody's lines are about as loud as each other: loudness by the mean of what is loud, then a limiter.
    peak = subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", *cut, "-af", "highpass=f=90,volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    gain = -15.5 - float(peak.split("mean_volume: ")[1].split(" ")[0])
    os.makedirs(os.path.dirname("%s/%s" % (A, out)), exist_ok=True)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", *cut, "-af", "highpass=f=90,volume=%.1fdB,alimiter=limit=0.84:level=0,afade=t=in:d=0.012,afade=t=out:st=%.3f:d=%.3f" % (min(gain, 16), max(secs - .09, 0), min(.09, secs)),
                    "-ac", "1", "-ar", "44100", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", "%s/%s" % (A, out)], check=True, timeout=60)
    return job


with ThreadPoolExecutor(4) as pool:
    made = list(pool.map(make, jobs))
path = A + "/index.json"
index = {k: v for k, v in json.load(open(path, encoding="utf-8")).items() if "/lowtiergod/" not in k}
rows = []
for out, s, t, n in made:
    key = out.rsplit("_", 1)[0]
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "%s/%s" % (A, out)]))
    e = index.setdefault(key, {"files": [], "about": "", "secs": []})
    e["files"].append(out); e["secs"].append(round(secs, 2))
    about = "YouTube %s, https://www.youtube.com/watch?v=%s" % (NAMES[s], YT[s]) if s in YT else 'myinstants, https://www.myinstants.com/media/sounds/%s.mp3' % s
    if about not in e["about"]:
        e["about"] += ("; " if e["about"] else "") + about
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
for k, v in index.items():
    if "/lowtiergod/" in k:
        print("| `%s` | %s | none stated; belongs to its owner |" % (k, v["about"]))
