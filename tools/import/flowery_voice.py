"""Flowery's own lines, sounds and song from Deltarune, as loud as everybody else's. The recordings are in "custom audio/Flowery", named as on
https://deltarune.wiki/w/Flowery/Voice_Clips; the song is the game's own mus/Flowerman_Arrangement.ogg, and "sfx" holds sounds
out of its chapter 5 data, under their names there. Writes assets/audio/voice/flowery, sfx/flowery, music/ult_flowery_1.ogg and his rows in index.json; needs numpy and ffmpeg.
  python tools/import/flowery_voice.py        (from the project folder; run it again after clean_sounds.py, which drops them)"""
import json
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor

import numpy as np

RATE = 44100


def read(path):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "pipe:1"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).astype(np.float64)


def ready(a, secs=0.3, level=-15):
    """The same as clean_sounds.py does with voices: silence off both ends, loudest 0.3 s at -15 dBFS (other sounds: 0.1 s, -13), peaks held under -1.6."""
    v = abs(a)
    a = a[max(0, np.flatnonzero(v > v.max() * 10 ** (-38 / 20))[0] - 88):np.flatnonzero(v > v.max() * 10 ** (-55 / 20))[-1] + 1].copy()
    a[-1323:] *= np.linspace(1, 0, min(1323, len(a)))
    p = np.concatenate([[0], np.cumsum(a ** 2)])
    n = min(int(secs * RATE), len(a))
    a *= 10 ** ((level - 10 * np.log10(((p[n:] - p[:-n]) / n).max())) / 20)
    top, w = 10 ** (-1.6 / 20), 132
    need = np.minimum(1, top / np.maximum(abs(a), 1e-9))
    low = np.lib.stride_tricks.sliding_window_view(np.pad(need, w, constant_values=1), 2 * w + 1).min(1)
    c = np.concatenate([[0], np.cumsum(np.pad(low, w, mode="edge"))])
    return a * (c[2 * w + 1:] - c[:-2 * w - 1]) / (2 * w + 1)

LINES = {
    "spawn": ["here I come San Frandisco", "sorry to keep you waiting 1", "it's me, Flowery", "leaf it to me", "hey guys", "hey there little guy"],
    "kill": ["great style", "what a predictable creature", "goodbye", "go home", "smile again", "one more for the fans", "forget it", "it's so human", "don't you like serving humans", "sorry about that little guy"],
    "hurt": ["huh", "wow", "no, no, no", "stingus"],
    "death": ["they're eating my flesh"],
    "jarona": ["Jarona 1", "Jarona 2", "Jarona 3", "Jarona 4"],
    "jarona_strong": ["Jarona 1", "Jarona 2", "Jarona 3", "Jarona 4", "last Jarona"],
    "orange": ["Ja-Orange 1", "Ja-Orange 2"],
    "kidding": ["Ja-st kidding"],
    # On the side, see parts/chatter.gd.
    "swing": ["hoo", "hah", "hey", "huh", "yes"],
    "heel": ["take that", "huh, I'll show you", "spiral dance", "try my flavor", "prism blow", "hah", "hoo"],
    "hit": ["wow", "that's great", "great style", "say that again", "suckle it up", "grown like a turnip", "it's all in a name", "what a predictable creature", "you're a hero"],
    "kick_hit": ["heh, it's my Jarona", "you're a hero", "great style", "one more for the fans"],
    "mouse_hit": ["this guy's your best friend", "sorry about the guy", "sorry about that guys", "the boys", "that's great"],
    "roots_hit": ["I'm only trying to help you", "get a chance 1", "get a chance 2", "it's all yours", "give to you"],
    "dash": ["hoo", "hah", "here i come", "mysterious wind"],
    "roots": ["flowers blooms in your heart"],
    "ult": ["lend me your power"],
}

SOUNDS = {
    "petal_swing": ["snd_smallswing", "snd_swing"], "heel_swing": ["snd_heavyswing"], "slap": ["punch_ish_1", "snd_punchweak", "snd_whip_hard"], "heel": ["snd_punchmed", "snd_impact"],
    "kick_go": ["snd_rudebuster_swing", "snd_ultraswing"], "kick_hit": ["snd_rudebuster_hit", "snd_punchheavythunder"], "glove_go": ["snd_glove_launch"], "glove_hit": ["snd_punchheavythunder", "snd_impact"],
    "squeak": ["snd_squeaky", "snd_squeaky_start"], "root_grow": ["snd_flowerspwn1", "snd_flowerspwn2"], "dash_go": ["snd_bounceflower", "snd_bounceflower_quick"],
    "soul": ["snd_flowery_coin"], "powered": ["snd_flowery_power_up"],
}


def make(job):
    kind, event, i, name = job
    file = "%s/flowery/%s_%d.ogg" % (kind, event, i + 1)
    a = ready(read("custom audio/Flowery/%s.wav" % name)) if kind == "voice" else ready(read("custom audio/Flowery/sfx/%s.wav" % name), 0.1, -13)
    if kind == "sfx" and len(a) > 3 * RATE: # Nothing rings on for longer than 3 s.
        a = a[:3 * RATE] * np.minimum(1, np.linspace(6, 0, 3 * RATE))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "pipe:0", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", "assets/audio/" + file],
                   input=a.astype(np.float32).tobytes(), check=True)
    return kind, event, file, round(len(a) / RATE, 2)


for kind in ("voice", "sfx"):
    os.makedirs("assets/audio/%s/flowery" % kind, exist_ok=True)
ALL = {"voice": LINES, "sfx": SOUNDS}
with ThreadPoolExecutor(6) as pool:
    made = list(pool.map(make, [(k, e, i, n) for k, events in ALL.items() for e, names in events.items() for i, n in enumerate(names)]))
# His song: the first 20 s, as loud as the other ultimates' music, the end faded.
subprocess.run(["ffmpeg", "-v", "error", "-y", "-t", "20", "-i", "custom audio/Flowery/Flowerman_Arrangement.ogg", "-af", "volume=-2.4dB,afade=t=out:st=18.5:d=1.5",
                "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", "assets/audio/music/ult_flowery_1.ogg"], check=True)
path = "assets/audio/index.json"
with open(path, encoding="utf-8", newline="") as f:
    text = f.read()
end = "\r\n" if "\r\n" in text else "\n"
rows = [r for r in text.split(end) if not r.startswith(('  "voice/flowery/', '  "sfx/flowery/', '  "music/ult_flowery"'))]
for kind, before in (("voice", '  "voice/freddy_fazbear/'), ("sfx", '  "sfx/freddy_fazbear/')):
    new = []
    for event in sorted(ALL[kind]):
        mine = [m for m in made if m[:2] == (kind, event)]
        about = "; ".join(("Deltarune, Flowery: \\\"%s\\\"" if kind == "voice" else "Deltarune: %s") % n for n in ALL[kind][event])
        new.append('  "%s/flowery/%s": {"files": %s, "about": "%s", "secs": %s},' % (kind, event, json.dumps([m[2] for m in mine]), about, json.dumps([m[3] for m in mine])))
    at = next(i for i, r in enumerate(rows) if r.startswith(before))
    rows[at:at] = new
at = next(i for i, r in enumerate(rows) if r.startswith('  "music/ult_freddy_fazbear"'))
rows.insert(at, '  "music/ult_flowery": {"files": ["music/ult_flowery_1.ogg"], "about": "Deltarune: Flower Man (Toby Fox, Camellia)", "secs": [20.0]},')
text = end.join(rows)
json.loads(text)
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text)
print("INFO", len(made), "recordings")
