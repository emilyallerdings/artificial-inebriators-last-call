"""The shared dash, four versions: a push off the ground, then a gust that is loudest at once and falls away behind the fighter.
  python tools/import/dash_sounds.py [folder]        (needs numpy, and ffmpeg on the path; run it after clean_sounds.py)
Without a folder it writes assets/audio/common/dash_*.ogg and the row in the index; with one it only writes the clips there."""
import json, os, subprocess, sys
import numpy as np
R = 44100; A = "assets/audio/"; OUT = sys.argv[1] if len(sys.argv) > 1 else A + "common"; SECS = 0.46; N = int(SECS * R); T = np.arange(N) / R
rng = np.random.default_rng(11)


def rec(name, speed, peak_at):
    """A recording at another speed, moved so that it is loudest at peak_at seconds. What came before that is cut off."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", A + name + ".ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    loud = np.convolve(x * x, np.ones(1300) / 1300, "same")
    cut = int(np.argmax(loud)) - int(peak_at * R)
    x = x[cut:] if cut > 0 else np.pad(x, (-cut, 0))
    x = np.pad(x, (0, max(0, N - len(x))))[:N]
    k = int(0.008 * R); x[:k] *= np.linspace(0, 1, k)
    return x / abs(x).max()


def gust(middle, width):
    """Noise through a filter that moves: middle(t) in Hz, width in octaves."""
    size, hop = 1024, 128
    x = rng.standard_normal(N + 2 * size); o = np.zeros(len(x)); w = np.hanning(size + 1)[:-1]; h = np.fft.rfftfreq(size, 1 / R); h[0] = 1
    for i in range(0, len(x) - size, hop):
        m = middle(np.clip((i - size / 2) / R, 0, SECS)); d = np.log2(h / m) / width
        o[i:i + size] += np.fft.irfft(np.fft.rfft(x[i:i + size] * w) * np.exp(-d * d) / np.sqrt(m), size) * w
    o = o[size:size + N]
    return o / abs(o).max()


def swell(up, fall): return np.minimum(T / up, 1) ** 0.7 * np.exp(-np.clip(T - up, 0, None) * fall)


ROWS = [("common/whoosh_1", 1.0, 1.0), ("common/whoosh_2", 0.94, 1.1), ("common/whoosh_1", 1.1, 0.92), ("common/whoosh_2", 1.05, 1.04)]
secs = []; files = []
for i, (name, speed, tone) in enumerate(ROWS):
    push = np.sin(2 * np.pi * np.cumsum(tone * (62 + 130 * np.exp(-T * 38))) / R) * np.minimum(T / 0.003, 1) * np.exp(-T * 24)
    body = gust(lambda t: tone * (330 + 1500 * np.exp(-((t - 0.035) / (0.03 if t < 0.035 else 0.13)) ** 2)), 0.75) * swell(0.03, 9.5)
    air = gust(lambda t: tone * (3000 + 4200 * np.exp(-t * 9)), 0.6) * swell(0.018, 17)
    o = 0.27 * push + 0.95 * body + 0.3 * air + 0.55 * rec(name, speed, 0.045) * np.exp(-T * 5)
    o = np.tanh(o / abs(o).max() * 1.5)
    k = int(0.14 * R); o[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    o *= 0.56 / abs(o).max() # Heard all the time, so under a punch.
    os.makedirs(OUT, exist_ok=True); f = "dash_%d.ogg" % (i + 1)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", os.path.join(OUT, f)], input=o.astype(np.float32).tobytes(), check=True)
    files.append("common/" + f); secs.append(SECS)
if len(sys.argv) < 2:
    p = A + "index.json"; lines = open(p, encoding="utf-8").read().split("\n")
    i = next(i for i, l in enumerate(lines) if l.startswith('  "common/dash"'))
    lines[i] = '  "common/dash": ' + json.dumps({"files": files, "about": "layered from Kenney's whooshes and made air and bass (tools/import/dash_sounds.py)", "secs": secs}) + ","
    json.loads("\n".join(lines)); open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
