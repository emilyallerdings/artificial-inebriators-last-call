"""Kled's sounds: python tools/import/kled_sounds.py <folder with "Kled Original *.ogg"> <voice.wav>   (needs ffmpeg)
The folder: his sound effects from the League of Legends wiki. voice.wav: YouTube QsCTnM9m5eM, "Voice - Kled, The Cantankerous Cavalier -
English" (SkinSpotlights); the lines were found by its captions. Writes assets/audio/{sfx,voice}/kled and their entries in index.json."""
import json, os, re, subprocess, sys

A = "assets/audio/"
WIKI = "League of Legends, Kled (Riot Games), from the wiki: https://wiki.leagueoflegends.com/en-us/Category:Kled_sound_effects"
TUBE = 'League of Legends, Kled (Riot Games): SkinSpotlights "Voice - Kled, The Cantankerous Cavalier - English", https://www.youtube.com/watch?v=QsCTnM9m5eM'
# event: (files without "Kled Original ", loudness in dB, longest in s)
SFX = {
    "hack": ("SFX BasicAttack OnCast *", -3, 1), "cut": ("SFX BasicAttack OnHit Flesh *", -2, 1), "kick": ("SFX CritAttack OnCast", -2, 1.1), "kicked": ("SFX CritAttack OnHit Flesh *", -1, 1.2),
    "foot_hack": ("SFX Rider BasicAttack OnCast *", -3, 1), "foot_cut": ("SFX Rider BasicAttack OnHit Flesh *", -2, 1),
    "frenzy": ("W activate SFX *", -4, 2), "wild1": ("SFX WAttack1 OnCast", -2, 1), "wild2": ("SFX WAttack2 OnCast", -2, 1), "wild3": ("SFX WAttack3 OnCast", -2, 1), "wild4": ("SFX WAttack4 OnCast", -1, 1),
    "rip": ("SFX WAttack[123] OnHit", -2, 1), "rip_big": ("SFX WAttack4 OnHit *", 0, 2),
    "throw": ("SFX Q OnCast *", -2, 1.6), "trap_flies": ("SFX QMissile OnMissileLaunch *", -5, 1.2), "snap": ("SFX QMissile champ hit *", -1, 1.6), "rope": ("SFX QMark OnBuffActivate", -5, 1.4), "yank": ("SFX QSlow buffactivate *", -1, 1.8),
    "rope_off": ("SFX QMark buffdeactivate", -4, 1.4), "pistol": ("SFX Rider QMissile OnMissileCast *", 0, 1.9), "pellet": ("SFX Rider QMissile OnHit *", -4, 1.2),
    "joust": ("SFX EDash OnCast *", -1, 1.1), "jousted": ("SFX EDash hit *", -1, 1.1),
    "charge": ("R SFX [0-3]", -2, 3.8), "charge_run": ("R loop SFX", -4, 3.2), "ram": ("RDash hit SFX", 1, 2.6),
    "bolt": ("SFX DismountDash OnBuffCast 1 *", 0, 2.6), "coming": ("MountReturn activate SFX *", -2, 3), "mount": ("RemountDash explosion SFX", -1, 2.6),
    "step": ("SFX movement skaarlfootstep Dry *", -4, 1), "gallop": ("SFX movement skaarlFShaste Dry *", -3, 1), "land": ("SFX movement skaarlFSland Dry *", -2, 1), "saddle": ("SFX movement saddleland *", -4, 1.3),
    "foot_step": ("SFX Rider movement footstep Dry *", -4, 1), "leather": ("SFX Rider movement leather *", -4, 1),
}
VOICE = {  # from, to
    "spawn": [(781.12, 783.12)], "kill": [(75.38, 76.32), (85.92, 90.3)], "taunt": [(326.88, 328.7), (1165.58, 1167.84)],
    "hurt": [(1300.42, 1301.16), (1301.3, 1301.92), (1302.08, 1302.76), (1302.98, 1303.76)],
    "flee": [(1181.44, 1184.16), (1189.74, 1192.44)], "alone": [(1236.26, 1237.55)], "back": [(991.24, 994.68), (1000.1, 1002.75)],
    "trap": [(1015.66, 1016.76), (1017.18, 1018.66), (1018.86, 1019.38)], "frenzy": [(1041.9, 1044.14), (1044.3, 1046.06)], "juice": [(825.1, 828.26), (915.1, 918.9)], "charge": [(1160.06, 1161.66), (1161.86, 1163.06)],
}


def ff(src, to, before, chain):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *before, "-i", src, "-ac", "1", "-ar", "44100", "-af", chain, "-c:a", "libvorbis", "-q:a", "5", to], check=True)


def length(f):
    return round(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f], capture_output=True, text=True, check=True).stdout), 2)


folder, voice = sys.argv[1:3]
have = sorted(f for f in os.listdir(folder) if f.endswith(".ogg"))
new = {}
for kind in ("sfx", "voice"):
    os.makedirs(A + kind + "/kled", exist_ok=True)
for name, (want, db, most) in SFX.items():
    rx = re.compile("Kled Original " + want.replace("*", r"\d+") + r"\.ogg$")
    files = [f for f in have if rx.match(f)][:6]
    assert files, want
    out = []
    for i, f in enumerate(files):
        to = "sfx/kled/%s_%d.ogg" % (name, i + 1)
        secs = min(length(os.path.join(folder, f)), most)
        ff(os.path.join(folder, f), A + to, [], "volume=%ddB,atrim=0:%.3f,afade=t=out:st=%.3f:d=0.06,alimiter=limit=0.9:level=0" % (db, secs, max(secs - 0.06, 0)))
        out.append(to)
    new["sfx/kled/" + name] = (out, "%s (%s)" % (WIKI, ", ".join('"%s"' % f[:-4] for f in files)))
for name, cuts in VOICE.items():
    out = []
    for i, (a, b) in enumerate(cuts):
        to = "voice/kled/%s_%d.ogg" % (name, i + 1)
        ff(voice, A + to, ["-ss", str(a), "-t", str(b - a)], "volume=-2dB,afade=t=in:d=0.015,afade=t=out:st=%.3f:d=0.05,alimiter=limit=0.85:level=0" % (b - a - 0.05))
        out.append(to)
    new["voice/kled/" + name] = (out, "%s (%s)" % (TUBE, ", ".join("%.1f s" % a for a, _ in cuts)))
ff(os.path.join(folder, "Kled Original SFX Rider Death cast.ogg"), A + "voice/kled/death_1.ogg", [], "volume=-1dB")
new["voice/kled/death"] = (["voice/kled/death_1.ogg"], WIKI + ' ("SFX Rider Death cast")')
new = {k: {"files": f, "about": about, "secs": [length(A + x) for x in f]} for k, (f, about) in new.items()}

# Other people work on this file as well: read it at the last moment, leave everything else exactly as it is.
raw = open(A + "index.json", encoding="utf8").read()
index = json.loads(raw)
if any(k.startswith(("sfx/kled/", "voice/kled/")) for k in index):
    index = {k: v for k, v in index.items() if not k.startswith(("sfx/kled/", "voice/kled/"))}
index.update(new)
text = "{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n"
open(A + "index.json", "w", encoding="utf8", newline="\n").write(text)
print(len(new), "events,", sum(len(v["files"]) for v in new.values()), "files")
