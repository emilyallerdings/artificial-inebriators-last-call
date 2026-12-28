"""Jotaro's heavy punch, faster shout, long arm and clock: recordings already in the game, slowed, hurried and piled up.
  python tools/import/jotaro_sounds.py        (needs numpy, and ffmpeg on the path; writes assets/audio/ and the index)"""
raise SystemExit("The sounds this made were replaced by real recordings on 2026-12-28 (docs/CREDITS.md); running it would bring the old ones back. Kept to look up how they were made.")
import json, os, subprocess
import numpy as np
R = 44100; A = "assets/audio/"; rng = np.random.default_rng(3)
def rec(name, speed=1.0, gain=0.0, at=0.0, chain=""):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", A + name + ".ogg"] + (["-af", chain] if chain else []) + ["-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float); x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    return x / max(abs(x).max(), 1e-6) * 10 ** (gain / 20), at
def t(secs): return np.arange(int(secs * R)) / R
def drop(high, low, secs, gain=0.0, at=0.0, fall=5.0, grit=2.5):
    s = t(secs); f = low + (high - low) * np.exp(-s * 9)
    return np.tanh(np.sin(2 * np.pi * np.cumsum(f) / R) * grit) / np.tanh(grit) * np.exp(-s * fall) * 10 ** (gain / 20), at
def save(event, i, layers, secs, loud=0.95, drive=1.4, fade=0.1):
    o = np.zeros(int(secs * R))
    for x, at in layers:
        k = int(at * R); n = min(len(x), len(o) - k); o[k:k + n] += x[:n]
    o = np.tanh(o / abs(o).max() * drive); o *= loud / abs(o).max(); k = int(fade * R); o[-k:] *= np.linspace(1, 0, k)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", A + "%s_%d.ogg" % (event, i)], input=o.astype(np.float32).tobytes(), check=True)
    print("%-22s %d %.2f s  rms %.2f" % (event, i, secs, np.sqrt((o * o).mean())))
    new.setdefault(event, []).append(round(secs, 2))
new = {}
J = "sfx/jotaro/"
# One "ORA" from the chest, with the air it moves.
save(J + "ora_big", 1, [rec(J + "ora_4", 0.93, 0), rec("common/whoosh_1", 0.55, -9, 0.0), drop(120, 45, 0.5, -10, 0.05)], 0.95, 0.9, 1.7, 0.12)
save(J + "ora_big", 2, [rec(J + "ora_final_2", 1.02, 0, 0, "atrim=start=0.1"), rec("common/whoosh_1", 0.6, -9, 0.0), drop(110, 45, 0.5, -10, 0.05)], 0.95, 0.9, 1.7, 0.2)
save(J + "impact", 1, [rec(J + "punch_1", 0.8, 0), rec("common/punch_heavy_1", 0.7, -1), drop(190, 38, 0.8, 0, 0, 6, 3), rec("common/explosion_1", 1.1, -9)], 0.85, 0.96, 1.8, 0.3)
save(J + "impact", 2, [rec(J + "punch_2", 0.7, 0), rec("common/punch_heavy_2", 0.66, -1), drop(170, 36, 0.8, 0, 0, 6, 3), rec("common/explosion_2", 1.15, -9)], 0.85, 0.96, 1.8, 0.3)
save(J + "rush_end", 1, [rec(J + "ora_final_1", 0.97, 1), rec(J + "punch_1", 0.62, 1, 0.05), rec("common/punch_heavy_2", 0.5, 0, 0.05), drop(210, 30, 1.4, 2, 0.05, 3.4, 3.5), rec("common/explosion_3", 0.7, -6, 0.05)], 1.75, 0.98, 1.9, 0.4)
s = t(0.42); whip = np.sin(2 * np.pi * np.cumsum(180 + 900 * (s / 0.42) ** 2 + 60 * np.sin(2 * np.pi * 26 * s)) / R) * np.sin(np.pi * s / 0.42) ** 0.6
save(J + "stretch", 1, [(whip * 0.3, 0), rec("common/whoosh_1", 0.8, 0), rec(J + "stand_1", 1.7, -8)], 0.55, 0.85)
s = t(0.12); tock = (np.sin(2 * np.pi * 1650 * s) * np.exp(-s * 90) + 0.6 * np.sin(2 * np.pi * 520 * s) * np.exp(-s * 45))
save(J + "clock", 1, [(tock, 0), (tock * 0.35, 0.045)], 0.2, 0.6, 1.0, 0.05)
# The same shout, a third quicker and not a bit higher.
save("voice/jotaro/rush", 1, [rec("voice/jotaro/special_1", 1, 0, 0, "atrim=start=0.1:end=3.1,asetpts=PTS-STARTPTS,atempo=1.4")], 2.12, 0.62, 1.1, 0.06)
p = A + "index.json"; lines = open(p, encoding="utf-8").read().split("\n")
lines = [l for l in lines if not any(l.startswith('  "%s"' % k) for k in new)]
for k, v in sorted(new.items()):
    i = next(i for i, l in enumerate(lines) if l.startswith('  "%s/' % k.rsplit("/", 1)[0]) and l > '  "%s"' % k)
    lines.insert(i, '  "%s": {"files": [%s], "about": "layered from recordings already in the game and made tones (tools/import/jotaro_sounds.py)", "secs": %s},' % (k, ", ".join('"%s_%d.ogg"' % (k, n + 1) for n in range(len(v))), v))
json.loads("\n".join(lines)); open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
