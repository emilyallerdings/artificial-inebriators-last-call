"""Converts the recordings in sound_list.py to assets/audio: silence cut off, even loudness, ogg, index.json and the credits table.
python clean_sounds.py <old project> <new project> [credits file]"""
import glob
import json
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sound_list import ANNOUNCER, BOSS, COMMON, FIGHTERS, MUSIC, ULT, ULT_BORROW, ULT_SHARED  # noqa: E402

OLD, NEW = sys.argv[1], sys.argv[2]
OUT = os.path.join(NEW, "assets/audio")
RATE = 44100
PEAK = 10 ** (-1.6 / 20)  # a little under -1 dBFS, because the ogg coder overshoots
# Loudest stretch of each kind: (length in seconds, dBFS), and how long a clip may be.
LEVEL = {"voice": (0.3, -15), "sfx": (0.1, -13), "common": (0.1, -13), "announcer": (0.3, -14), "music": (3.0, -16)}
LONGEST = {"voice": {"spawn": 4, "kill": 4, "hurt": 1.5, "death": 4, "special": 4, "trick": 4, "ult": 6, "taunt": 4.5}}
QUIET = {"common/step": -6, "common/land": -3, "common/jump": -6, "common/dash": -3, "common/whoosh": -3, "common/ui_move": -6, "common/ui_back": -3, "common/countdown": -3}


def find(src, who):
    """Full path and the path below the old project of a source."""
    if ":" in src:
        k, rest = src.split(":", 1)
        base = {"C": "content/", "P": "art_src/personal/", "A": "assets/audio/"}[k] + rest
    else:
        base = "content/characters/%s/%s" % (who, src)
    hits = [f for f in glob.glob(glob.escape(os.path.join(OLD, base)) + ".*") if f.rsplit(".", 1)[-1] in ("ogg", "mp3", "wav", "m4a")]
    if len(hits) != 1:
        raise SystemExit("%s: %d files" % (base, len(hits)))
    return hits[0], os.path.relpath(hits[0], OLD).replace("\\", "/")


def read(path, channels):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", str(channels), "-ar", str(RATE), "pipe:1"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).reshape(-1, channels).astype(np.float64)


def loudest(a, secs):
    """(RMS in dBFS, start) of the loudest stretch."""
    p = np.concatenate([[0], np.cumsum((a ** 2).mean(1))])
    n = min(int(secs * RATE), len(a))
    e = (p[n:] - p[:-n]) / n
    return 10 * np.log10(e.max() + 1e-12), int(e.argmax())


def trim(a):
    """Cuts what can't be heard off both ends: 38 dB below the loudest point at the start, 55 dB at the end."""
    v = abs(a).max(1)
    on = np.flatnonzero(v > v.max() * 10 ** (-38 / 20))
    off = np.flatnonzero(v > v.max() * 10 ** (-55 / 20))
    return a[max(0, on[0] - int(0.002 * RATE)):off[-1] + 1].copy()


def fade(a, start, end):
    n, m = min(int(start * RATE), len(a)), min(int(end * RATE), len(a))
    if n:
        a[:n] *= np.linspace(0, 1, n)[:, None]
    if m:
        a[-m:] *= np.linspace(1, 0, m)[:, None] ** 1.5
    return a


def limit(a):
    """Pulls peaks under the ceiling with a gain that moves slowly enough not to be heard as distortion."""
    need = np.minimum(1, PEAK / np.maximum(abs(a).max(1), 1e-9))
    if need.min() >= 1:
        return a
    w = int(0.003 * RATE)
    pad = np.concatenate([np.ones(w), need, np.ones(w)])
    low = np.lib.stride_tricks.sliding_window_view(pad, 2 * w + 1).min(1)
    pad = np.concatenate([np.full(w, low[0]), low, np.full(w, low[-1])])
    c = np.concatenate([[0], np.cumsum(pad)])
    return a * ((c[2 * w + 1:] - c[:-2 * w - 1]) / (2 * w + 1))[:, None]


def load(src, who, channels, opt):
    a = trim(read(find(src, who)[0], channels))
    if "at" in opt or "to" in opt:
        a = a[int(opt.get("at", 0) * RATE):int(opt["to"] * RATE) if "to" in opt else None]
    if opt.get("speed", 1) != 1:
        t = np.arange(0, len(a) - 1, opt["speed"])
        a = np.column_stack([np.interp(t, np.arange(len(a)), a[:, c]) for c in range(channels)])
    return a


def write(a, path, args):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    g = 1.0
    for _ in range(5):
        cmd = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", str(a.shape[1]), "-ar", str(RATE), "-i", "pipe:0", "-map_metadata", "-1", "-c:a", "libvorbis"] + args + [path]
        subprocess.run(cmd, input=(a * g).astype(np.float32).tobytes(), check=True)
        top = abs(read(path, a.shape[1])).max()
        if top <= 10 ** (-1 / 20):
            return
        g *= 10 ** (-1.1 / 20) / top
    raise SystemExit("too loud: " + path)


def make(job):
    key, who, src, opt, path = job
    kind = key.split("/")[0]
    if kind == "music":
        a = load(src, who, 2, opt)
        if opt.get("ult") and len(a) > 22 * RATE:
            at = 0
            db, where = loudest(a, 6)
            if loudest(a[:8 * RATE], 6)[0] < db - 4:  # starts softly: go to where it gets loud
                at = max(0, where - int(0.05 * RATE))
                at = min(at, len(a) - 20 * RATE)
            a = fade(a[at:at + 20 * RATE].copy(), 0.02 if at else 0, 1.5)
        a *= 10 ** ((LEVEL["music"][1] - loudest(a, LEVEL["music"][0])[0]) / 20)
        write(limit(a), path, ["-b:a", "128k"])
        return
    a = load(src, who, 1, opt)
    for other in opt.get("mix", []):
        b = load(other, who, 1, {})
        n = max(len(a), len(b))
        a, b = (np.pad(x / abs(x).max(), ((0, n - len(x)), (0, 0))) for x in (a, b))
        a = a + b * 0.7
    longest = min(opt.get("max", 99), LONGEST.get(kind, {}).get(key.split("/")[-1], 6) if "max" not in opt or kind == "voice" and key.endswith("hurt") else 99)
    cut = len(a) > longest * RATE
    a = a[:int(longest * RATE)].copy()
    if opt.get("back"):
        a = trim(a[::-1])
    a = fade(a, 0.001, min(0.25, len(a) / RATE / 4) if cut else 0.008)
    secs, target = LEVEL[kind]
    gain = target + QUIET.get(key, 0) - loudest(a, secs)[0]
    gain = min(gain, 20 * np.log10(PEAK / abs(a).max()) + 5)  # at most 5 dB is squeezed off the peaks
    a = limit(a * 10 ** (gain / 20))
    if len(a) < 0.06 * RATE:  # some sound cards swallow anything shorter
        a = np.pad(a, ((0, int(0.06 * RATE) - len(a)), (0, 0)))
    write(a, path, ["-q:a", "5"])


# --- where everything comes from ---------------------------------------------------------------------------------------------------

SOUNDS = {e["dest"]: e for e in json.load(open(os.path.join(OLD, "art_src/personal/sounds.json"), encoding="utf8"))}
SOUNDS = {k.rsplit(".", 1)[0]: v for k, v in SOUNDS.items()}
KENNEY = ("CC0", "Kenney (kenney.nl): Sci-fi Sounds, Impact Sounds, RPG Audio, Interface Sounds")
MUGEN = "Touhou fighting games (Twilight Frontier), from the M.U.G.E.N character 'Koishi Komeiji (Chiguma Ver.)' by Ezequiel-TM, https://gamebanana.com/mods/243740"
CHIPTUNES = ("CC0", "Juhani Junkala (SubspaceAudio): 5 Action Chiptunes, https://opengameart.org/content/5-chiptunes-action")
ADVENTURE = ("CC0", "Juhani Junkala (SubspaceAudio): Chiptune Adventures, https://opengameart.org/content/4-chiptunes-adventure")
YT = "YouTube %s, \"%s\""
RULES = [  # first match wins; written down in the old project's docs/PERSONAL_AUDIO.md and assets/audio/CREDITS.md
    (r"assets/audio/(sfx|ui)/", KENNEY),
    (r"assets/audio/voice/", ("CC0", "Kenney (kenney.nl): Voiceover Pack: Fighter")),
    (r"music/(match_level|results)", CHIPTUNES), (r"music/(match_stage|select)", ADVENTURE),
    (r"overtime_epic", ("CC0", "Juhani Junkala (SubspaceAudio): Epic Boss Battle, https://opengameart.org/content/boss-battle-music")),
    (r"match_battle_theme_a", ("CC0", "cynicmusic: Battle Theme A, https://opengameart.org/content/battle-theme-a")),
    (r"menu_awesomeness", ("CC0", "mrpoly: Menu Music \"awesomeness\", https://opengameart.org/content/menu-music")),
    (r"personal/halo/|master_chief/sfx/(?!spawn|death__)", "Halo 3 (Bungie), sound rip supplied by the owner"),
    (r"audio_src/cruelty|cruelty/sfx/", "Cruelty Squad (Consumer Softproducts), the game's sound files, from the owner's folder"),
    (r"koishi/sfx/(spawn|embers_of_love|subterranean_rose|super_ego|unconscious|land|knife_\d|mary_call)__", MUGEN),
    (r"koishi/sfx/(kill|hit)__", "Touhou LostWord, through TF2 sound mods by Mary., https://gamebanana.com/sounds/59302 and 63379"),
    (r"jotaro/sfx/(ora_barrage__|jotaro_punches__[123]|jotaro_punches_3)", YT % ("bz5Z1yxs8cY", "ORA ORA ORA - Sound effect")),
    (r"jotaro/sfx/jotaro_punches__4", "myinstants \"Star Platinum Single ORA\", https://www.myinstants.com/en/instant/star-platinum-single-ora-14465/"),
    (r"jotaro/sfx/hit__3", "myinstants \"Jotaro's Punching sound effects\", https://www.myinstants.com/en/instant/jotaros-punching-sound-effects-13896/"),
    (r"jotaro/voice/(spawn|kill)", "myinstants, \"Yare Yare Daze\" clips"), (r"jotaro/voice/summon", "myinstants \"Star Platinum! - Jotaro\""),
    (r"jotaro/voice/za_warudo", "myinstants \"Star Platinum: The World!\" and \"STAR PLATINUM ZA WARUDO\""), (r"jotaro/voice/death", "myinstants \"Jotaro Death OVA\""),
    (r"jotaro/audio/za_warudo", "myinstants \"Jotaro Time Stop Sound Effect\""),
    (r"jotaro/audio/ultimate", YT % ("_VUx9Ke70vw", "Jotaro's theme best part looped")),
    (r"ae86/audio/ultimate", "Supplied by the owner: the \"driving in my car right after a beer\" song"),
    (r"zangief/voice/spawn__r1", "myinstants \"Zangief - My Loyal Fans\""), (r"zangief/voice/kill", "myinstants \"ZANGIEF LAUGH\", \"Zangief - Too Late 2\", \"Zangief - Too Late\""),
    (r"zangief/voice/spinning", "myinstants \"Zangief - Ringua\""), (r"zangief/voice/double", "myinstants \"Zangief Hooyah\""),
    (r"zangief/voice/bolshoi", "myinstants \"Zangief - Witness my full might\""), (r"zangief/audio", YT % ("996iN_PtaZo", "Street Fighter II OST Zangief Theme")),
    (r"marisa_bot/voice/", YT % ("02iDPLCZqXg", "Touhou Lost Word voice lines - Marisa Kirisame")), (r"marisa_bot/audio/master_spark", "Supplied by the owner"),
    (r"marisa_bot/audio/ultimate_start", "myinstants \"touhou master spark sfx\""), (r"marisa_bot/audio/ultimate_music", YT % ("_6L6E7TLy10", "Love-colored Master Spark")),
    (r"npcs/freddy/voice/jumpscare", "myinstants \"FNAF Jumpscare Scream\""), (r"npcs/freddy/voice/spawn", "myinstants \"Freddy's Toreador March Music\""),
    (r"npcs/freddy/voice/kill", "myinstants \"Fnaf Freddy's laugh\", \"Freddy's Laughter FNAF\""), (r"npcs/freddy/voice/death", "myinstants \"[FNAF] 6 AM\""),
    (r"trickshot/audio/airhorn", "myinstants \"MLG Airhorn\""), (r"trickshot/voice/kill", "myinstants \"Oh Baby A Triple\""),
    (r"trickshot/audio/ultimate_music", YT % ("y6120QOlsfU", "Darude - Sandstorm")),
    (r"surfer/voice/c4", "Counter-Strike: Global Offensive (Valve), \"bomb has been planted\", myinstants"),
    (r"surfer/voice/(spawn|kill)", "Counter-Strike (Valve), \"Sneaky Beaky\", \"Counter Terrorists Win\", myinstants"),
    (r"miku/audio/ultimate", YT % ("jhl5afLEKdo", "World is Mine")), (r"dedede/voice/kill", "myinstants \"King dedede laugh\""),
    (r"dedede/audio/ultimate", YT % ("1267sFz1DYk", "King Dedede's Theme (Brawl)")), (r"suika/audio/ultimate", YT % ("2gP3J--2-HA", "Onigashima in the Fairyland ~ Missing Power")),
    (r"cruelty/voice/", "Cruelty Squad (Consumer Softproducts), \"Cruelty Squad eating sound\", \"Divine Link Established\", myinstants"),
    (r"cruelty/audio/", YT % ("imxSXI1IYVs", "Toxic Crisis (Cruelty Squad OST)")), (r"freddy_fazbear/audio/", "myinstants \"fnaf toreador march\""),
    (r"maps/rave/audio/music", "YouTube, \"XS Project - Bochka, Bass, Kolbaser\""), (r"maps/pizzeria", "YouTube, \"Freddy Fazbear Toreador March\""),
    (r"maps/hakurei", "YouTube, \"IN Stage 4 (uncanny) Boss - Reimu Hakurei's Theme - Maiden's Capriccio ~ Dream Battle\""),
    (r"maps/cruelty_hq", YT % ("S8xpuNWyO1g", "Cruelty Squad OST 14 ~ Divinity of the Office")), (r"maps/skibidi", YT % ("jbCpbBnxWsU", "Skibidi Toilet Song / Official Music Video")),
]
MOVED = {  # renamed or cut in the old project: its own entry in sounds.json is under the first name
    "wise_old_man/sfx/deposit_box__1": "wise_old_man/sfx/bank_heist__1", "wise_old_man/sfx/drop_party__1": "wise_old_man/sfx/snare__1",
    "wise_old_man/sfx/rambling__1": "wise_old_man/sfx/lecture_of_ages__1", "wise_old_man/sfx/rambling__2": "wise_old_man/sfx/wise_words__1",
    "tyler1/sfx/keyboard_toss__1": "tyler1/sfx/keyboard_smash__1", "tyler1/sfx/run_it_down__1": "tyler1/sfx/flash__1", "verity/sfx/knock__1": "verity/sfx/knock_knock__1",
    "verity/sfx/stare_1__1": "verity/sfx/rend__1", "verity/sfx/stare_2__1": "verity/sfx/rend__1", "verity/sfx/stare_3__1": "verity/sfx/rend__1"}


def origin(rel):
    """(licence, where from), or None when nobody wrote it down."""
    for pattern, o in RULES:
        if re.search(pattern, rel):
            return o if isinstance(o, tuple) else ("not licensed", o)
    k = re.sub(r"^content/", "", rel.rsplit(".", 1)[0])
    k = re.sub(r"^art_src/personal/(sfx_src|sfx_originals|retired_sfx)/([^/]+)/(old_kit/|sfx/)?", r"characters/\2/sfx/", k)
    for a, b in MOVED.items():
        k = k.replace(a, b)
    e = SOUNDS.get(k)
    if not e:
        return None
    site = "myinstants" if "myinstants" in e["page"] else "Old School RuneScape Wiki" if "runescape" in e["page"] else "Deadlock Wiki" if "deadlock" in e["page"] else "web"
    return "not licensed", '%s "%s", %s' % (site, e["title"].replace("|", "/"), e["page"])


def main():
    jobs, index, credit, unknown = [], {}, {}, []

    def add(key, who, sources, shared=None, **more):
        entry = {"files": [], "about": "", "secs": []}
        about = []
        for i, s in enumerate(sources):
            src, opt = s if isinstance(s, tuple) else (s, {})
            opt = {**opt, **more}
            for part in [src] + opt.get("mix", []):
                rel = find(part, who)[1]
                o = origin(rel)
                if o is None:
                    unknown.append((key, rel))
                    continue
                credit.setdefault(o, []).append(key)
                name = re.sub(r",? *https?://\S+( and \d+)?", "", o[1])
                if name not in about:
                    about.append(name)
            if key.startswith("announcer/"):
                f = key + ".ogg"
            else:
                f = "%s_%d.ogg" % (shared or key, i + 1)
            if f not in [j[4] for j in jobs]:
                jobs.append((key, who, src, opt, f))
            entry["files"].append(f)
        entry["about"] = "; ".join(about)
        index[key] = entry

    for who, sets in FIGHTERS.items():
        for event, sources in sets.items():
            if event != "sfx":
                add("voice/%s/%s" % (who, event), who, sources)
        for name, sources in sets["sfx"].items():
            add("sfx/%s/%s" % (who, name), who, sources)
    for name, sources in COMMON.items():
        add("common/" + name, "", sources)
    for name, src in ANNOUNCER.items():
        add("announcer/" + name, "", [src])
    for name, sources in MUSIC.items():
        add("music/" + name, "", sources)
    for who in sorted(ULT):
        add("music/ult_" + who, who, [ULT[who]], ult=True)
    for who in ULT_BORROW:
        add("music/ult_" + who, "", ULT_SHARED, shared="music/ult_shared", ult=True)
    if unknown:
        raise SystemExit("NOBODY WROTE DOWN WHERE THESE COME FROM:\n" + "\n".join(map(str, unknown)))

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda j: make(j[:4] + (os.path.join(OUT, j[4]),)), jobs))
    keep = {os.path.normpath(os.path.join(OUT, j[4])) for j in jobs}
    for f in glob.glob(OUT + "/**/*.ogg", recursive=True):
        if os.path.normpath(f) not in keep:
            os.remove(f)
    secs = {}
    for j in jobs:
        r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", os.path.join(OUT, j[4])], capture_output=True, text=True, check=True)
        secs[j[4]] = round(float(r.stdout), 2)
    for e in index.values():
        e["secs"] = [secs[f] for f in e["files"]]
    with open(os.path.join(OUT, "index.json"), "w", encoding="utf8", newline="\n") as f:
        f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(index[k], ensure_ascii=False)) for k in sorted(index)) + "\n}\n")
    if len(sys.argv) > 3:
        with open(sys.argv[3], "w", encoding="utf8", newline="\n") as f:
            f.write("| Sounds (keys in `assets/audio/index.json`) | From | Licence |\n|---|---|---|\n")
            for (lic, src), keys in sorted(credit.items(), key=lambda x: (x[0][0] != "CC0", x[1][0])):
                keys = sorted(set(keys))
                f.write("| %s | %s | %s |\n" % (", ".join("`%s`" % k for k in keys), src, "CC0 (public domain)" if lic == "CC0" else "none stated; belongs to its owner"))
    size = sum(os.path.getsize(os.path.join(OUT, j[4])) for j in jobs)
    print(len(index), "events,", len(jobs), "files, %.1f MB" % (size / 1e6))


main()
