"""LowTierGod's voice and sounds: python tools/import/lowtiergod_sounds.py <folder>   (from the project folder; needs ffmpeg)
<folder>/src has the sound of the YouTube videos as <id>.m4a, <folder>/snd and <folder>/fxs the myinstants files as they are called there.
Everything stays raw (the owner's wish, 2026-12-30): the myinstants files are copied byte for byte, and out of the long videos the line
is cut and nothing else is done to it. Where only a moment of an effect is needed, the entry says from where the game plays it.
<folder>/meme/raw.mp3 is the animation meme, the owner's own file.
Writes assets/audio/{voice,sfx}/lowtiergod, music/lowtiergod_meme_1.mp3 and their entries in index.json. The lines were picked so that no slur is in them."""
import json, os, shutil, subprocess, sys
D, A = sys.argv[1], "assets/audio"
YT = {"PC": "PCjAs0w2FJ8", "VA": "vAahs4UjbgE", "TS": "4tSkuEstgtY", "FJ": "fjFki3ytC2Y", "G5": "g5ZTwznELnk", "DK": "zpsGrKgh60M", "MF": "LsvfioOOukY"}
NAMES = {"PC": 'Red Dale "LTG Rage Compilation"', "VA": 'LG "LowTierGod Destroying His Temu Controller Compilation"', "TS": 'Nicholai "LowTierGod Controller Throw Compilation"', "FJ": 'Worstcase "Low Tier God - Love Yourself NOW"', "G5": 'Red Dale "LowTierGod Rage Compilation VI"', "DK": 'Yickadee Yuks "LowTierGod DENYING Having a Kid (FULL Compilation) + Child Support Rants"', "MF": '"LowTierGod On Men Being Forced To Pay Child Support"'}
# event: [a myinstants file, or (video, from, seconds)]
VOICE = {
    "rage": ["liu-kang-shout-lowtiergod", "strings", "dudes-doing-strings", "ltg-wtf-just-happened", "ltg-w-tf-w-as-t-hat-b-s", "ltg-match-already-won", "ltg-every-night",
             "lowtiergod-bloop-uwaaaaa", "ltg-f-ake-a-ss-l-agging-s-hit", "ltg-s-ame-s-hit", ("VA", 573.0, 3.6), ("VA", 670.85, 2.1), ("TS", 268.75, 1.2)],
    "sucks": [("PC", 403.4, 2.65), ("PC", 758.4, 1.55), ("VA", 51.0, 1.6), ("VA", 318.8, 1.1), ("G5", 709.1, 1.7),
              ("PC", 316.7, 2.5), ("PC", 503.0, 3.8), ("PC", 1035.95, 2.95), ("PC", 1205.25, 2.75), ("PC", 1243.4, 3.1), ("PC", 1832.9, 2.75), ("VA", 213.1, 1.95),
              ("G5", 98.75, 4.6), ("G5", 443.0, 3.9), ("G5", 821.9, 2.15), ("G5", 1366.7, 3.4), ("G5", 1956.75, 2.3), ("G5", 2035.4, 1.95)],
    "should": ["low-tier-god"], "love": [("FJ", 7.25, 2.2)], "leaves": [("VA", 54.4, 1.0)],
    # About child support in general: nothing about a certain child or its mother, and nothing out of the videos he only listens to.
    "support": [("DK", 81.1, 1.95), ("DK", 263.45, 5.2), ("DK", 272.15, 3.0), ("DK", 540.1, 3.2), ("DK", 546.45, 2.4), ("DK", 548.85, 3.1), ("DK", 696.05, 3.35),
                ("DK", 1335.4, 3.0), ("DK", 1386.85, 5.85), ("DK", 1459.3, 3.1), ("MF", 64.15, 4.5)],
    "spawn": ["ltg-here-we-go", "2nd-game-lost-in-a-row"],
    "kill": ["betbanned", "this-duu-was-horrible", "is-garbage", "ltg-take-the-w"],
    "taunt": ["ltg-wow", "horrible", ("G5", 350.5, 1.3), "ltg-l-ook-a-t-t-his"],
    "hurt": ["rage-quit", "ltg-bloop", ("VA", 145.0, 1.6)],
    "death": ["ltg-see-got-robbed", "ltg-i-got-robbed"],
}
# event: (file, [(from, seconds)] or nothing for all of it)
SFX = {"bolt": ("loud-lightning-strike_4Pl07y3", [(.04, .55), (1.24, .55), (2.78, .55)]), "strike": ("lightning-strike-cool", [(.04, 1.5)]), "thunder": ("magic-thunder-strike", [(.35, 3.0)]), "smash": ("controller-smash", [(2.3, 1.6)]),
       "baby": ("crying-baby-sound", [(0, 2.1)]), "door": ("door-slamming-sound-effect-no-repeats-or-silence-2016", []), "gavel": ("gavel-slamming", []), "party": ("partyblower", []), "violin": ("meme-violin-sad-violin", [])}


def length(p):
    return round(float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p])), 2)


for k in ("voice", "sfx"):
    os.makedirs("%s/%s/lowtiergod" % (A, k), exist_ok=True)
path = A + "/index.json"
index = {k: v for k, v in json.load(open(path, encoding="utf-8")).items() if "/lowtiergod/" not in k and k != "music/lowtiergod_meme"}
for e, l in VOICE.items():
    row = index["voice/lowtiergod/" + e] = {"files": [], "about": "", "secs": []}
    abouts = []
    for i, s in enumerate(l):
        out = "voice/lowtiergod/%s_%d.%s" % (e, i + 1, "mp3" if isinstance(s, str) else "wav")
        if isinstance(s, str):
            shutil.copyfile("%s/snd/%s.mp3" % (D, s), "%s/%s" % (A, out))
            about = "myinstants, https://www.myinstants.com/media/sounds/%s.mp3" % s
        else:
            subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", str(s[1]), "-t", str(s[2]), "-i", "%s/src/%s.m4a" % (D, YT[s[0]]), "-map_metadata", "-1", "-c:a", "pcm_s16le", "%s/%s" % (A, out)], check=True, timeout=60)
            about = "YouTube %s, https://www.youtube.com/watch?v=%s" % (NAMES[s[0]], YT[s[0]])
        row["files"].append(out); row["secs"].append(length("%s/%s" % (A, out)))
        if about not in abouts:
            abouts.append(about)
    row["about"] = "; ".join(abouts)
for e, (s, parts) in SFX.items():
    out = "sfx/lowtiergod/%s_1.mp3" % e
    shutil.copyfile("%s/fxs/%s.mp3" % (D, s), "%s/%s" % (A, out))
    index["sfx/lowtiergod/" + e] = {"files": [{"file": out, "from": a, "secs": n} for a, n in parts or [(0, 0)]], "about": "myinstants, https://www.myinstants.com/media/sounds/%s.mp3" % s,
        "secs": [n or length("%s/%s" % (A, out)) for a, n in parts or [(0, 0)]]}
shutil.copyfile(D + "/meme/raw.mp3", A + "/music/lowtiergod_meme_1.mp3")
index["music/lowtiergod_meme"] = {"files": ["music/lowtiergod_meme_1.mp3"], "about": 'the owner\'s file; SerenityInHell "Low Tier God - Kill Yourself Now animation meme", https://www.youtube.com/watch?v=sWPpZNxB-9U', "secs": [length(A + "/music/lowtiergod_meme_1.mp3")]}
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
for k, v in index.items():
    if "/lowtiergod" in k:
        print("| `%s` | %s | none stated; belongs to its owner |" % (k, v["about"]))
