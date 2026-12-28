"""Cyborg's plasma beam and Terminal Velocity: recordings already in the game, slowed and piled up, over made bass and hum.
  python tools/import/cyborg_sounds.py        (needs numpy, and ffmpeg on the path; writes assets/audio/sfx/cyborg/ and the index)"""
raise SystemExit("The sounds this made were replaced by real recordings on 2026-12-28 (docs/CREDITS.md); running it would bring the old ones back. Kept to look up how they were made.")
import json, os, subprocess
import numpy as np
R = 44100; A = "assets/audio/"; rng = np.random.default_rng(7)
def rec(name, speed=1.0, gain=0.0, at=0.0):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", A + name + ".ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float); x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    return x / max(abs(x).max(), 1e-6) * 10 ** (gain / 20), at
def t(secs): return np.arange(int(secs * R)) / R
def drop(high, low, secs, gain=0.0, at=0.0, fall=5.0, grit=2.5):
    s = t(secs); f = low + (high - low) * np.exp(-s * 9)
    return np.tanh(np.sin(2 * np.pi * np.cumsum(f) / R) * grit) / np.tanh(grit) * np.exp(-s * fall) * 10 ** (gain / 20), at
def band(n, low, high):
    f = np.fft.rfft(rng.standard_normal(n)); h = np.fft.rfftfreq(n, 1 / R)
    f *= np.exp(-np.clip(low - h, 0, None) / low * 6) * np.exp(-np.clip(h - high, 0, None) / high * 6); x = np.fft.irfft(f, n); return x / abs(x).max()
def save(name, layers, secs, loud=0.95, drive=1.4, fade=0.08):
    o = np.zeros(int(secs * R))
    for x, at in layers:
        i = int(at * R); n = min(len(x), len(o) - i); o[i:i + n] += x[:n]
    o = np.tanh(o / abs(o).max() * drive); o *= loud / abs(o).max()
    if fade: k = int(fade * R); o[-k:] *= np.linspace(1, 0, k)
    os.makedirs(A + "sfx/cyborg", exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", A + "sfx/cyborg/" + name + "_1.ogg"], input=o.astype(np.float32).tobytes(), check=True)
    print("%-10s %.2f s  rms %.2f  under 120 Hz %2.0f%%" % (name, secs, np.sqrt((o * o).mean()), 100 * (abs(np.fft.rfft(o))[:int(120 * secs)] ** 2).sum() / (abs(np.fft.rfft(o)) ** 2).sum()))
    return [round(secs, 2)]
new = {}
# The beam: whole numbers of waves in two seconds and noise that is round by itself, so it loops without a seam.
s = t(2.0); saw = lambda f: sum(np.sin(2 * np.pi * f * k * s) / k for k in range(1, 14))
hum = 0.5 * saw(82) + 0.42 * saw(82.5) + 0.3 * saw(164.5) + 0.16 * np.sin(2 * np.pi * 1320 * s + 3 * np.sin(2 * np.pi * 41 * s)) + 0.1 * np.sin(2 * np.pi * 2637 * s + 2 * np.sin(2 * np.pi * 7 * s))
hiss = band(len(s), 1800, 7000) * (0.6 + 0.4 * np.sin(2 * np.pi * 41 * s)); new["beam_loop"] = save("beam_loop", [(hum / abs(hum).max(), 0), (hiss * 0.45, 0)], 2.0, 0.7, 1.8, 0)
s = t(0.6); up = np.sin(2 * np.pi * np.cumsum(5200 * np.exp(-s * 16) + 110) / R) * np.exp(-s * 6)
new["beam_start"] = save("beam_start", [(up, 0), rec("common/beam_1", 0.55, -2), rec("common/zap_1", 0.6, -4), rec("common/explosion_1", 1.25, -5), drop(150, 46, 0.7, 0, 0, 5)], 0.9)
s = t(1.15); f = 40 + 640 * np.exp(-s * 3.4); wind = np.cumsum(f) / R; end = (np.tanh(2 * np.sin(2 * np.pi * wind)) * 0.6 + 0.3 * np.sin(2 * np.pi * wind * 4.02)) * np.exp(-s * 2.6)
crackle = band(len(s), 2500, 9000) * (rng.random(len(s)) ** 40 * 3 + 0.12) * np.exp(-s * 3)
new["beam_end"] = save("beam_end", [(end, 0), (crackle, 0.03), rec("common/zap_1", 0.45, -5), rec("sfx/yani/hiss_1", 0.8, -13, 0.1), drop(120, 38, 0.5, -3)], 1.2, 0.85, 1.4, 0.3)
# Terminal Velocity
s = t(0.95); whine = np.sin(2 * np.pi * np.cumsum(140 * 2 ** (s * 3.6)) / R + 0.6 * np.sin(2 * np.pi * 33 * s)) * (s / 0.95) ** 1.6
new["ult_spool"] = save("ult_spool", [(whine * 0.55, 0), (band(len(s), 300, 2500) * (s / 0.95) ** 2 * 0.8, 0), rec("sfx/rat_chef/flames_1", 0.8, -6)], 0.97, 0.8, 1.3, 0.02)
new["ult_launch"] = save("ult_launch", [drop(170, 36, 1.0, -3, 0, 4), rec("sfx/master_chief/grenade_boom_1", 0.75, 0), rec("common/launch_1", 0.6, -2), rec("common/explosion_2", 0.6, -2, 0.02), (band(int(1.1 * R), 200, 3500) * np.exp(-t(1.1) * 3) * 0.6, 0.02)], 1.5, 0.95, 1.7, 0.4)
new["ult_grab"] = save("ult_grab", [rec("common/metal_hit_1", 0.6, -1), rec("common/punch_heavy_1", 0.7, 0), drop(130, 48, 0.4, -1, 0, 8), rec("sfx/zangief/punch_1", 0.9, -5)], 0.7)
new["ult_slam"] = save("ult_slam", [drop(210, 30, 1.6, 3, 0, 3.0, 3.5), rec("common/wall_splat_1", 0.55, 0), rec("common/punch_heavy_2", 0.5, 0), rec("sfx/ae86/crash_1", 0.8, -4, 0.0), rec("common/metal_hit_3", 0.45, -3), rec("sfx/steve/creeper_boom_1", 0.7, -5, 0.05)], 1.9, 0.98, 2.0, 0.6)
new["ult_boom"] = save("ult_boom", [drop(140, 30, 2.2, -2, 0.01, 2.6, 3), rec("sfx/master_chief/grenade_boom_3", 0.55, 0), rec("common/explosion_3", 0.45, 0), rec("sfx/steve/creeper_boom_1", 0.55, -3, 0.03), rec("common/zap_1", 0.5, -8)], 2.6, 0.98, 1.9, 0.9)
p = A + "index.json"; lines = open(p, encoding="utf-8").read().split("\n")
lines = [l for l in lines if not any(l.startswith('  "sfx/cyborg/%s"' % k) for k in new)]
i = next(i for i, l in enumerate(lines) if l.startswith('  "sfx/cyborg/fire"'))
lines[i:i] = ['  "sfx/cyborg/%s": {"files": ["sfx/cyborg/%s_1.ogg"], "about": "layered from recordings already in the game and made tones (tools/import/cyborg_sounds.py)", "secs": %s},' % (k, k, v) for k, v in sorted(new.items())]
json.loads("\n".join(lines)); open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
