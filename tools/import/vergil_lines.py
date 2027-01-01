"""Vergil's ult song and his two lines: python tools/import/vergil_lines.py <folder>   (from the project folder; needs numpy and ffmpeg)
<folder> has the YouTube videos as <id>/v.webm. Writes the two files and only their own lines in index.json."""
import glob, json, re, subprocess, sys
import numpy as np
D, A, R = sys.argv[1], "assets/audio", 44100
# event: (video, title, from, seconds, channels, loudness in dB, fade at the end)
CUTS = {
    "music/ult_vergil": ("pvy9km7g6fw", 'Casey Edwards "Bury the Light - Vergil\'s battle theme from Devil May Cry 5 [OFFICIAL AUDIO]"', 121.6, 13.6, 2, -17.5, .3),  # I am the storm that is approaching.
    "voice/vergil/power": ("jfGsP0wnIos", 'ReverendStasis "This is POWER | Vergil Voice-line | Devil May Cry 5"', .06, 2.7, 1, -17., .1),  # This is power.
    "voice/vergil/die": ("DFw-XrU5nvM", 'Kevin Caparas "Devil May Cry 5: Special Edition - Vergil\'s Void Slash and Judgement Cut End"', 23.05, 1.27, 1, -15., .06)}  # You shall die.
HUSH = {"voice/vergil/die": (22.72, .3)}  # Only the whoosh that goes on under the line: from, seconds.


def hush(x, noise):
    """Takes the noise out, pitch by pitch."""
    n, h = 1024, 256
    w = np.hanning(n)
    cut = lambda y: np.array([np.fft.rfft(y[i:i + n] * w) for i in range(0, len(y) - n, h)])
    level = np.sqrt((abs(cut(noise)) ** 2).mean(0))
    f = cut(np.pad(x, (n, 2 * n)))
    g = np.clip(1 - (1.6 * level / (abs(f) + 1e-9)) ** 2, .06, 1)
    for k in (0, 1):  # Smoothed, or it tinkles.
        g = (np.roll(g, 1, k) + 2 * g + np.roll(g, -1, k)) / 4
    out, sum_ = np.zeros(len(x) + 3 * n), np.zeros(len(x) + 3 * n) + 1e-9
    for i, a in enumerate(np.fft.irfft(f * g, n)):
        out[i * h:i * h + n] += a * w
        sum_[i * h:i * h + n] += w * w
    return (out / sum_)[n:n + len(x)]


path = A + "/index.json"
text = open(path, encoding="utf-8", newline="").read()
end = "\r\n" if "\r\n" in text else "\n"
for e, (v, title, a, n, ch, loud, fade) in CUTS.items():
    read = lambda a, n: np.frombuffer(subprocess.check_output(["ffmpeg", "-v", "error", "-ss", str(a), "-t", str(n), "-i", glob.glob("%s/%s/v.*[!t]" % (D, v))[0], "-ac", str(ch), "-ar", str(R), "-f", "f32le", "-"]), np.float32).reshape(-1, ch).astype(float)
    x = read(a, n)
    if e in HUSH:
        x = hush(x[:, 0], read(*HUSH[e])[:, 0])[:, None]
    p = np.sort([(x[i:i + R // 20] ** 2).mean() for i in range(0, len(x), R // 20)])
    p = p if ch == 2 else p[len(p) // 2:]                                                 # The louder half of speech: pauses don't count.
    x = .88 * np.tanh(x * 10 ** ((loud - 10 * np.log10(p.mean() + 1e-9)) / 20) / .88)
    t = np.arange(len(x)) / R
    x *= (np.minimum(1, t / .012) * np.minimum(1, (t[-1] - t) / fade))[:, None]
    out = "%s_1.ogg" % e
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", "%s/%s" % (A, out)], input=x.astype(np.float32).tobytes(), check=True)
    line = '  "%s": %s' % (e, json.dumps({"files": [out], "about": "YouTube %s, https://www.youtube.com/watch?v=%s" % (title, v), "secs": [round(len(x) / R, 2)]}, ensure_ascii=False))
    text, k = re.subn(r'(?m)^  "%s": \{.*\}(?=,?\r?$)' % e, lambda _: line, text)
    if k == 0:
        text = re.sub(r'(?m)^  "sfx/vergil/.*\},(?=\r?$)', lambda m: m.group(0) + end + line + ",", text, count=1)
json.loads(text)
open(path, "w", encoding="utf-8", newline="").write(text)
