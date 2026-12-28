"""Koishi's sounds from Antinomy of Common Flowers, for the moveset made after it (src/roster/koishi_heart.gd), cut to its timing.
  python tools/import/aocf_sounds.py "<the game's folder>/th155.pak"        (needs numpy, and ffmpeg on the path; run it after clean_sounds.py)
Only reads the archive. Which sound belongs to which attack is what her script there plays (data/actor/koishi.nut, PlaySE); the numbers are its."""
import json, os, struct, subprocess, sys
import numpy as np
KEY = int("C44D6A2F05782C0FD75C8297176091DD6F836181D14E069B9437D2984DE47BBF4260A78F88D6FDFEE1F56A0B29CF0BED66F0AC4ED7EF96068BFA8E3348A3027D", 16)
OUT = "assets/audio/"
ABOUT = "Touhou 15.5, Antinomy of Common Flowers (Twilight Frontier), data/se/%s.wav"
# our name: (theirs, from, to in seconds (None: all of it), seconds it fades in, and out, loudest 0.1 s in dB)
CLIPS = {
    "aocf_heart": ("koishi/2433", 0.03, 0.62, 0.004, 0.3, -13.5),      # Catch and Rose: the first two halves...
    "aocf_heart_big": ("koishi/2433", 0.03, None, 0.004, 0.2, -12.5),  # ...and the last two blows.
    "aocf_heart_hit": ("common/h030", 0.0, None, 0, 0.1, -12.0),
    "aocf_cord": ("koishi/2413", 0.03, None, 0.004, 0.2, -13.5),       # The cords, whom they hit, the grab, the rose that shuts, the kick.
    "aocf_cord_hit": ("koishi/2414", 0.0, None, 0, 0.2, -12.0),
    "aocf_grab": ("common/806", 0.0, None, 0, 0.1, -12.0),
    "aocf_bud": ("koishi/2440", 0.42, 0.8, 0.01, 0.08, -13.5),
    "aocf_bloom": ("koishi/2441", 0.0, None, 0, 0.2, -11.0),
    "aocf_vine": ("koishi/2435", 0.0, None, 0, 0.3, -13.0),            # The vine, its roses, and those they burst on.
    "aocf_roses": ("koishi/2436", 0.0, None, 0, 0.3, -14.0),
    "aocf_rose_pop": ("koishi/2447", 0.0, 0.5, 0, 0.35, -14.5),
    "aocf_rose_hit": ("koishi/2447", 0.0, 1.0, 0, 0.6, -12.0),
    "aocf_string": ("koishi/2442", 0.0, None, 0, 0.3, -13.0),          # The string, each time round, and the strike.
    "aocf_string_round": ("koishi/2443", 0.0, None, 0.01, 0.5, -15.5),
    "aocf_string_hit": ("common/s005_2", 0.0, None, 0, 0.2, -11.0),
    "aocf_call": ("koishi/2457", 0.0, None, 0, 0.4, -12.0),             # The Last Word: the circle, the dark, each line, the knife shown, the cut.
    "aocf_dark": ("koishi/2459", 0.0, 3.8, 0.02, 0.3, -13.5),
    "aocf_line": ("koishi/2460", 0.0, None, 0, 0.08, -13.0),
    "aocf_blade": ("koishi/2461", 0.0, None, 0, 0.2, -13.5),
    "aocf_cut": ("koishi/2463", 0.0, None, 0, 0.5, -10.5),
}


def hashed(name):
    h = 0x811C9DC5
    for c in name.replace("/", "\\").lower().encode():
        h = (h ^ c) * 0x1000193 & 0xFFFFFFFF
    return -h & 0xFFFFFFFF


def block(f, n):
    """The list of files is in blocks of 64 bytes, signed with the game's key."""
    p = pow(int.from_bytes(f.read(64), "big"), 65537, KEY).to_bytes(64, "big")
    if p[:2] != b"\0\1":
        raise SystemExit("not the archive of Touhou 15.5")
    i = p.index(0, 2) + 1
    return p[i:i + n]


def take(pak, names):
    """name -> samples from -1 to 1, and their rate."""
    want = {hashed("data/se/%s.wav" % n): n for n in names}
    out = {}
    with open(pak, "rb") as f:
        if f.read(5) != b"TFPK\1":
            raise SystemExit("not an archive: " + pak)
        folders = struct.unpack("<I", block(f, 4))[0]
        f.seek(64 * folders, 1)
        if folders:
            f.seek(64 * struct.unpack("<3I", block(f, 12))[2], 1)
        found = []
        for _ in range(struct.unpack("<I", block(f, 4))[0]):
            size, at = struct.unpack("<2I", block(f, 8))
            name = struct.unpack("<I", block(f, 4))[0]
            k = struct.unpack("<4I", block(f, 16))
            if name ^ k[2] in want:
                found.append((want[name ^ k[2]], size ^ k[0], at ^ k[1], np.frombuffer(struct.pack("<4I", *[-x & 0xFFFFFFFF for x in k]), np.uint8)))
        start = f.tell()
        for name, size, at, k in found:
            f.seek(start + at)
            c = np.frombuffer(f.read(size), np.uint8)
            d = (c ^ np.concatenate([k[:4], c])[:size] ^ np.resize(k, size)).tobytes()
            channels, rate = struct.unpack_from("<HI", d, 7)
            out[name] = np.frombuffer(d[27:27 + struct.unpack_from("<I", d, 23)[0]], np.int16).reshape(-1, channels).mean(1) / 32768, rate
    return out


sounds = take(sys.argv[1], {c[0] for c in CLIPS.values()})
rows = {}
for name, (theirs, a, b, rise, fall, level) in CLIPS.items():
    x, rate = sounds[theirs]
    x = x[int(a * rate):None if b is None else int(b * rate)].copy()
    heard = np.flatnonzero(abs(x) > abs(x).max() * 0.0126)
    x = x[max(heard[0] - rate // 1000, 0):]
    if rise:
        k = int(rise * rate); x[:k] *= np.linspace(0, 1, k)
    k = min(int(fall * rate), len(x)); x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    end = np.flatnonzero(abs(x) > abs(x).max() * 0.002)[-1]
    x = x[:end + 1]
    n = rate // 10; s = np.concatenate([[0], np.cumsum(x * x)])
    x *= 10 ** ((level - 10 * np.log10(((s[n:] - s[:-n]) / n).max())) / 20)
    top = 0.82 # Only what sticks out above this is bent back under it.
    x = np.where(abs(x) > 0.6, np.sign(x) * (0.6 + (top - 0.6) * np.tanh((abs(x) - 0.6) / (top - 0.6))), x)
    path = "sfx/koishi/%s_1.ogg" % name
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(rate), "-ac", "1", "-i", "-", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "6", OUT + path], input=x.astype(np.float32).tobytes(), check=True)
    rows["sfx/koishi/" + name] = {"files": [path], "about": ABOUT % theirs, "secs": [round(len(x) / rate, 2)]}
lines = [l for l in open(OUT + "index.json", encoding="utf-8").read().split("\n") if not l.startswith('  "sfx/koishi/aocf_')]
i = next(i for i, l in enumerate(lines) if l.startswith('  "sfx/koishi/appear"'))
lines[i:i] = ["  %s: %s," % (json.dumps(k), json.dumps(rows[k])) for k in sorted(rows)]
json.loads("\n".join(lines)); open(OUT + "index.json", "w", encoding="utf-8", newline="\n").write("\n".join(lines))
print(len(rows), "sounds")
