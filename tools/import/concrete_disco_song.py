"""The song of Concrete Disco: Russian hardbass, 150 beats a minute, eight rounds of ten bars (16 s, as long as the map's), each opening on the drop.
  python tools/import/concrete_disco_song.py <voices> <MuseScore_General.sf2> <SGM-V2.01.sf2> <work folder> [out.ogg]
Needs numpy, and ffmpeg and fluidsynth on the path. The donk is the hook: it answers the kick between the beats, chops at the end of every
second bar, and one tune at a time goes over it. Voices are played like drums: a crowd's hey, and "cheeki breeki" with every syllable moved
onto the beat. Accordion, mandolin (as the balalaika), claps and hats are from the sound fonts, all else is made here. <voices> holds
hey-chant_rWrZfMh.mp3 and cheekibreeki.mp3; docs/CREDITS.md says where they are from."""
import os, struct, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np

VOICE_DIR, MUSE, SGM, WORK = sys.argv[1:5]
OUT = sys.argv[5] if len(sys.argv) > 5 else "assets/audio/music/map_concrete_disco_1.ogg"
R = 44100; STEP = 4410; BAR = 16 * STEP; ROUNDS = 8; BARS = ROUNDS * 10; N = BARS * BAR  # A sixteenth is exactly 0.1 s.
rng = np.random.default_rng(1986)
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)
db = lambda x: 10 ** (x / 20)


def decode(cmd): return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(float)


def bus(): return np.zeros((2, N))


def put(b, x, step, gain=1.0, pan=0.0, late=0):
    """Laid on a ring, so that whatever rings over the end is heard at the start and the loop has no seam."""
    i = (int(step * STEP) + late) % N; x = x if x.ndim == 2 else np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)]) * 1.414
    k = np.arange(i, i + x.shape[1]) % N
    b[:, k] += x * gain


def ring_filter(b, low=0.0, high=0.0, order=2):
    f = np.fft.rfftfreq(b.shape[-1], 1 / R); h = np.ones(len(f))
    if low: h /= np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** (2 * order))
    if high: h /= np.sqrt(1 + (f / high) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(b) * h, b.shape[-1])


# --- What is played ------------------------------------------------------------------------------------------------------------
# F minor. Eight bars of tune in threes, over F F Db Eb F F Db C, then two bars of build-up on C.
HOOK = [
    [(3, 77), (3, 77), (2, 80), (2, 79), (2, 77), (2, 75), (2, 77)], [(3, 72), (3, 72), (2, 75), (4, 77), (4, 0)],
    [(3, 80), (3, 80), (2, 82), (2, 80), (2, 79), (2, 77), (2, 79)], [(3, 75), (3, 79), (2, 82), (4, 80), (4, 79)],
    [(3, 77), (3, 77), (2, 80), (2, 79), (2, 77), (2, 75), (2, 77)], [(3, 72), (3, 72), (2, 75), (4, 77), (4, 0)],
    [(3, 80), (3, 80), (2, 82), (2, 80), (2, 79), (2, 77), (2, 80)], [(3, 84), (3, 82), (2, 80), (2, 79), (2, 76), (4, 72)]]
ROOTS = [41, 41, 37, 39, 41, 41, 37, 36, 36, 36]
CHORDS = {41: (65, 68, 72), 37: (65, 68, 73), 39: (67, 70, 75), 36: (64, 67, 72)}
# The donk, two bars at a time: (sixteenth, half tones over the root). It keeps off the beat, where the kick is.
RIFFS = {
    "A": [[(2, 0), (6, 0), (10, 0), (14, 0)], [(2, 0), (6, 0), (10, 0), (11, 0), (13, 0), (14, 0), (15, 12)]],
    "B": [[(2, 0), (6, 0), (7, 0), (10, 0), (14, 12), (15, 12)], [(2, 0), (3, 0), (6, 0), (9, 0), (10, 0), (11, 12), (13, 0), (14, 12), (15, 0)]],
    "C": [[(2, 0), (3, 0), (6, 12), (10, 0), (11, 0), (14, 7)], [(1, 0), (2, 0), (3, 12), (6, 0), (7, 7), (10, 0), (11, 12), (13, 0), (14, 7), (15, 12)]]}  # The donk on its own.
# For each round: riff, who has the tune in the first four bars, in the second four, whether those are a break.
PLAN = [("A", "", "", 0), ("A", "rave", "rave", 0), ("B", "", "acc", 1), ("A", "acc", "acc", 0),
        ("C", "", "", 0), ("B", "rave", "rave", 0), ("C", "", "bal", 1), ("B", "all", "all", 0)]


def hook(bar):
    s = 0
    for n, m in HOOK[bar]:
        if m: yield s, n, m
        s += n


# --- Sound fonts ---------------------------------------------------------------------------------------------------------------
def midi(path, notes, bank, prog, drums=False):
    """notes: (step, length in steps, note, velocity). Two ticks make a millisecond."""
    ch = 9 if drums else 0; ev = []
    for s, n, m, v in notes:
        a = int(round(s * 200)); ev += [(a, 1, m, max(1, min(127, int(v)))), (a + max(20, int(n * 200)), 0, m, 0)]
    ev.sort(); d = bytes([0, 0xB0 | ch, 0, bank, 0, 0xC0 | ch, prog]); last = 0
    for a, on, m, v in ev:
        x = a - last; last = a; q = [x & 127]; x >>= 7
        while x: q.append(x & 127 | 128); x >>= 7
        d += bytes(reversed(q)) + bytes([(0x90 if on else 0x80) | ch, m, v])
    d += b"\0\xff\x2f\0"; t = b"\0\xff\x51\x03" + (500000).to_bytes(3, "big")
    open(path, "wb").write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, 1000) + b"MTrk" + struct.pack(">I", len(t + d)) + t + d)


def play(job):
    name, font, bank, prog, notes, drums = job; p = os.path.join(WORK, name)
    midi(p + ".mid", notes, bank, prog, drums)
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.5", "-R", "0", "-C", "0", "-r", str(R), "-o", "synth.midi-bank-select=gs", "-o", "synth.polyphony=512", "-F", p + ".wav", font, p + ".mid"], capture_output=True, check=True)
    x = decode(["ffmpeg", "-v", "error", "-i", p + ".wav", "-f", "f32le", "-ac", "2", "-"]).reshape(-1, 2).T
    o = bus()
    for i in range(0, x.shape[1], N): o[:, :min(N, x.shape[1] - i)] += x[:, i:i + N]
    return name, o / max(np.sqrt(np.mean(o[abs(o) > 1e-3] ** 2)), 1e-6) * 0.1  # As loud as each other, to be mixed below.


acc, bal, clap, snare, hat, openhat, crash = [], [], [], [], [], [], []
hum = lambda v, w=6: v + rng.integers(-w, w + 1)
for c, (riff, first, second, rest) in enumerate(PLAN):
    for b in range(10):
        s0 = (c * 10 + b) * 16; still = rest and 4 <= b < 8
        if b < 8:
            who = second if b >= 4 else first
            for s, n, m in hook(b):
                if who in ("acc", "all"): acc += [(s0 + s, n * 0.8, m, hum(112)), (s0 + s, n * 0.8, m - 12, hum(88))]
                if who == "bal": bal += [(s0 + s + k / 2, 0.5, m, hum(116 if k == 0 else 82)) for k in range(2 * n)] + [(s0 + s, n, m - 12, hum(96))]
            if still: [acc.append((s0 + s, 1.2, p - 12, hum(70))) for s in (2, 6, 10, 14) for p in CHORDS[ROOTS[b]]]
            clap += [(s0 + s, 1, 39, hum(116 if s % 8 else 92)) for s in (0, 4, 8, 12)]
            if not still:
                snare += [(s0 + 4, 1, 40, hum(104)), (s0 + 12, 1, 40, hum(104))]
                openhat += [(s0 + s, 1.5, 46, hum(108)) for s in (2, 6, 10, 14)]
                hat += [(s0 + s, 0.5, 42, hum(60 if s % 4 else 44)) for s in range(16) if s % 4 != 2]
            else: hat += [(s0 + s, 0.5, 42, hum(84 if s % 4 == 2 else 52)) for s in range(0, 16, 2)]
        else:
            snare += [(s0 + s, 1, 40, 62 + 3 * s) for s in range(0, 16, 2)] if b == 8 else [(s0 + s, 1, 40, 84 + 3 * s) for s in range(12)]
            clap += [(s0 + s, 1, 39, 100) for s in ((0, 4, 8, 12) if b == 8 else (0, 4, 8))]
    crash += [(c * 160, 12, 49, 118), (c * 160 + 64, 8, 57, 84)]
JOBS = [("acc_a", MUSE, 8, 21, acc, 0), ("acc_b", SGM, 0, 21, acc, 0), ("bal_a", SGM, 16, 25, bal, 0), ("bal_b", MUSE, 16, 25, bal, 0), ("clap", SGM, 0, 30, clap, 1), ("clap_b", MUSE, 0, 24, clap, 1),
        ("snare", SGM, 0, 30, snare, 1), ("hat", SGM, 0, 30, hat, 1), ("openhat", SGM, 0, 30, openhat, 1), ("crash", MUSE, 0, 16, crash, 1)]
with ThreadPoolExecutor(4) as pool: stem = dict(pool.map(play, JOBS))


# --- Made here -----------------------------------------------------------------------------------------------------------------
def t(secs): return np.arange(int(secs * R)) / R
def ends(x, a=0.002, z=0.012):
    i, j = int(a * R), int(z * R); x = x.copy(); x[:i] *= np.linspace(0, 1, i); x[-j:] *= np.linspace(1, 0, j); return x


s = t(0.36); f = hz(29) + 150 * np.exp(-s * 36) + 1100 * np.exp(-s * 280)  # Lands on the F under everything.
KICK = np.sin(2 * np.pi * np.cumsum(f) / R); KICK = np.tanh(KICK * (1.5 + 4.0 * np.exp(-s * 16))) * np.exp(-s * 3.6)
KICK = ends(KICK + 0.22 * ring_filter(rng.standard_normal(len(s)), 2500, 9000) * np.exp(-s * 340), 0.0005, 0.09)


def donk(m, secs):
    """One low tone bent by another four times (the knock) and twice (the hollow) as high, hard for 30 ms and then round."""
    s = t(secs); f = hz(m) * (1 + 0.9 * np.exp(-s * 130)); p = 2 * np.pi * np.cumsum(f) / R
    knock = np.sin(p + (4.0 * np.exp(-s / 0.035) + 1.15 * np.exp(-s / 0.22)) * np.sin(4 * p))
    hollow = np.sin(p + (2.6 * np.exp(-s / 0.05) + 0.9 * np.exp(-s / 0.15)) * np.sin(2 * p))
    click = np.sin(2 * p * 6.5) * np.exp(-s * 90)
    x = np.tanh(1.7 * (0.75 * knock + 0.6 * hollow + 0.3 * click)); up = ring_filter(x, 260, 5200)
    return ends(0.62 * x * np.exp(-s * 3.2) + 0.95 * up * np.exp(-s * 7.5), 0.0008, 0.018)


_saws = {}
def rave(m, n):
    """Seven saws that disagree, with a snap at the front."""
    if (m, n) not in _saws:
        s = t(n * 0.1 * 0.92 + 0.05); o = np.zeros((2, len(s)))
        for i, cents in enumerate((-24, -15, -7, 0, 8, 16, 25)):
            f = hz(m) * 2 ** (cents / 1200); ph = rng.random() * 2 * np.pi; w = 2 * np.pi * f * s + ph + 0.5 * np.exp(-s * 60)
            x = sum(np.sin(k * w) / k * np.exp(-k * f / 9000) for k in range(1, int(min(28, 15000 / f)) + 1)); pan = (i - 3) / 3.6
            o += np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)])
        e = (0.62 + 0.38 * np.exp(-s * 14)) * np.minimum(s / 0.003, 1); z = int(0.05 * R); e[-z:] *= np.linspace(1, 0, z) ** 2
        _saws[m, n] = np.tanh(o * e * 0.5)
    return _saws[m, n]


kick, bass, lead, fxs, sub = bus(), bus(), bus(), bus(), bus(); kicks = []
_donks = {}
for c, (riff, first, second, rest) in enumerate(PLAN):
    hits = []
    for b in range(10):
        s0 = (c * 10 + b) * 16; root = ROOTS[b]; still = rest and 4 <= b < 8
        if b == 8 or b < 8 and not still: kicks += [s0 + k for k in (0, 4, 8, 12)]
        if b < 8: hits += [(s0 + st, root + up, still) for st, up in RIFFS["A" if still else riff][b % 2]]
        else: hits += [(s0 + st, root, 1) for st in ((2, 6, 10, 14) if b == 8 else (2, 6, 10))]
        who = second if b >= 4 else first
        if b < 8 and who in ("rave", "all"):
            for st, n, m in hook(b):
                put(lead, rave(m, n), s0 + st)
                if who == "all": put(lead, rave(m + 12, n), s0 + st, 0.35)
        if b >= 8:  # Stabs that close in.
            for st in (range(0, 16, 2) if b == 8 else range(12)): [put(lead, rave(p, 1), s0 + st, 0.2 + 0.012 * (st + 16 * (b - 8))) for p in CHORDS[root]]
    for (at, m, soft), after in zip(hits, [h[0] for h in hits[1:]] + [hits[-1][0] + 4]):  # Each rings until the next cuts it.
        secs = min(after - at, 4) * 0.1
        if (m, secs) not in _donks: _donks[m, secs] = donk(m, secs)
        put(bass, _donks[m, secs], at, 0.62 if soft else 1.0)
    for b in (2, 4, 6, 8):  # A donk backwards, sucked into the next bar.
        x = donk(ROOTS[b], 0.6)[::-1] * np.linspace(0, 1, int(0.6 * R)) ** 2; put(fxs, ends(ring_filter(x, 300, 6000), 0.01, 0.004), (c * 10 + b) * 16 - 6, 0.5, 0.3 - 0.6 * (b % 4 == 0))
    n = int(2.8 * R); s = np.arange(n) / R; k = s / 2.8; w = np.hanning(2049)[:-1]; fr = np.fft.rfftfreq(2048, 1 / R) + 1; z = rng.standard_normal(n + 4096); y = np.zeros(n + 4096)
    for i in range(0, n + 2048, 512): y[i:i + 2048] += np.fft.irfft(np.fft.rfft(z[i:i + 2048] * w) * np.exp(-(np.log2(fr / (600 * 2 ** (3.7 * min(i / n, 1)))) / 0.7) ** 2)) * w
    x = y[1024:1024 + n]; put(fxs, ends(x / abs(x).max() * k ** 1.5, 0.01, 0.01), c * 160 + 128, 0.6)
    if c % 2:
        f = 480 + 420 * k + 150 * np.sin(2 * np.pi * np.cumsum(1.2 + 2.6 * k) / R); put(fxs, ends(np.tanh(2 * np.sin(2 * np.pi * np.cumsum(f) / R)) * k, 0.05, 0.01), c * 160 + 128, 0.12, 0.3)
    s = t(1.5); put(sub, ends(np.sin(2 * np.pi * np.cumsum(hz(29) * (1 + 2.2 * np.exp(-s * 5))) / R) * np.exp(-s * 2.4), 0.002, 0.2), c * 160 + (64 if rest else 0), 0.8 if rest else 0.4)
for k in kicks: put(kick, KICK, k)


# --- Voices, as drums ----------------------------------------------------------------------------------------------------------
def clip(name, a, z, semis=0.0):
    q = 2 ** (semis / 12); return decode(["ffmpeg", "-v", "error", "-i", os.path.join(VOICE_DIR, name), "-af", "aresample=%d,atrim=%f:%f,asetpts=PTS-STARTPTS,asetrate=%d,aresample=%d,atempo=%f" % (R, a, z, int(R * q), R, 1 / q), "-f", "f32le", "-ac", "1", "-"])


def even(x, to=0.2):
    loud = np.sort(np.convolve(x * x, np.ones(2205) / 2205, "same"))[int(len(x) * 0.8)]; return x / np.sqrt(loud) * to


def bend(x, src, dst):
    """The sound with its moments src (s) moved to dst, pitch kept: short pieces, each taken where it best carries on from the last."""
    size, hop, look = 1024, 256, 300; w = np.hanning(size + 1)[:-1]; n = int((dst[-1] - dst[0]) * R); o = np.zeros(n + size); g = np.zeros(n + size); last = None
    x = np.pad(x, (size + look, 2 * size + look)); off = size + look
    for i in range(0, n, hop):
        c = int(np.interp(dst[0] + i / R, dst, src) * R) + off - size // 2
        if last is not None:
            want = x[last + hop:last + hop + size]; near = x[c - look:c + look + size]
            if len(want) == size and len(near) == 2 * look + size: c += int(np.argmax(np.correlate(near, want, "valid") / np.sqrt(np.convolve(near ** 2, np.ones(size), "valid") + 1e-3))) - look
        last = min(max(c, 0), len(x) - 2 * size); o[i:i + size] += x[last:last + size] * w; g[i:i + size] += w
    return (o / np.maximum(g, 0.1))[size // 2:size // 2 + n - size // 2]


def horn(x):
    """Through a cheap megaphone, and still clear."""
    y = ring_filter(np.pad(x, (0, 2000)), 320, 4800, 3); y = np.tanh(y * 7) * 0.2; return y + 0.45 * ring_filter(np.pad(x, (0, 2000)), 150, 9000)


def choir(x, notes):
    """The same words sung by the rave synth, so that they are in the song's key."""
    n = len(x); s = np.arange(n) / R; car = sum(np.sin(2 * np.pi * hz(m) * k * s * (1 + d) + m * k) / k ** 0.6 for m in notes for d in (-0.004, 0.005) for k in range(1, 30)) + 0.6 * rng.standard_normal(n)
    o = np.zeros(n)
    for lo in 2 ** np.arange(np.log2(180), np.log2(8000), 1 / 3):
        a = ring_filter(x, lo, lo * 1.26, 4); e = np.sqrt(np.maximum(np.convolve(a * a, np.ones(500) / 500, "same"), 0)); y = ring_filter(car, lo, lo * 1.26, 4); o += y / (np.sqrt((y * y).mean()) + 1e-9) * e
    return even(o)


def shout(semis): return even(ends(clip("hey-chant_rWrZfMh.mp3", 0.0, 0.42, semis), 0.003, 0.03))


def crowd(many=9, spread=0.035, low=-5, high=2):
    o = np.zeros((2, int(1.1 * R)))
    for i in range(many):
        x = shout(rng.uniform(low, high)); j = int(rng.uniform(0, spread) * R) if i else 0; n = min(len(x), o.shape[1] - j); p = rng.uniform(-0.9, 0.9)
        o[0, j:j + n] += x[:n] * np.sqrt((1 - p) / 2); o[1, j:j + n] += x[:n] * np.sqrt((1 + p) / 2)
    return o / np.sqrt(many) * 1.2


# Where the vowels of chee-kee-bree-kee begin in the recording; it is they that must be on the beat.
CHEEKI = clip("cheekibreeki.mp3", 0.0, 1.25, 1.0); FROM = [0.035, 0.150, 0.390, 0.592, 0.895, 1.180]; PICKUP = 0.115


def cheeki(*steps):
    to = [-PICKUP] + [k * 0.1 for k in steps]; to.append(to[-1] + 0.29); x = even(ends(bend(CHEEKI, FROM, to), 0.004, 0.04)); return horn(x) + 0.3 * np.pad(choir(x, (53, 60, 65, 68)), (0, 2000))


INTO = cheeki(0, 2, 4, 8)
CHEE = {n: horn(even(ends(CHEEKI[int(0.035 * R):int((0.15 + n * 0.1 * 0.85) * R)], 0.004, 0.015))) for n in (1, 2)}
HEYS = [crowd()[:, int(0.012 * R):] for _ in range(4)]; vox, mob = bus(), bus(); early = -int(PICKUP * R); ahead = -int(0.028 * R)  # A crowd is heard a little after its first voice.
for c, (riff, first, second, rest) in enumerate(PLAN):
    for b in range(8):
        at = (c * 10 + b) * 16
        for i, st in enumerate((4, 12, 14) if b % 4 == 3 else (4, 12)): put(mob, HEYS[(b + i) % 4], at + st, 0.8 if st == 14 else 1.0, 0, ahead)
    b0 = (c * 10 + 8) * 16
    if c % 2:  # Chopped up, and then the word, whose last syllable is the drop.
        for st, n in ((0, 2), (4, 2), (8, 2), (12, 2), (16, 2), (18, 2), (20, 1), (21, 1), (22, 1), (23, 1)): put(vox, CHEE[n], b0 + st, 0.5 + 0.018 * st, 0, early)
        put(vox, INTO, b0 + 24, 1.1, 0, early)
    else: [put(mob, HEYS[i % 4], b0 + st, 0.75 + 0.012 * st, 0, ahead) for i, st in enumerate((0, 4, 8, 12, 16, 20, 24, 26, 28))]

# --- The mix -------------------------------------------------------------------------------------------------------------------
duck = np.ones(N); s = t(0.2); dip = 1 - 0.9 * np.clip(1 - s / 0.19, 0, 1) ** 1.1
for k in kicks: i = k * STEP % N; duck[i:i + len(dip)] = np.minimum(duck[i:i + len(dip)], dip[:N - i])
half = 0.35 + 0.65 * duck
talking = np.convolve(np.pad(np.abs(vox).max(0), 4410, "wrap"), np.ones(8820) / 8820, "same")[4410:-4410]; room = 1 - 0.5 * np.clip(talking / 0.06, 0, 1)
wide = lambda x, ms: np.stack([x[0], np.roll(x[1], int(ms * 44.1))])


def rise(x, top=700.0):
    """In each build-up the bottom is drawn out of it, and at the drop it is all back."""
    o = x.copy(); thin = [ring_filter(x, f, 0, 2) for f in (90, 200, 380, top)]
    for c in range(ROUNDS):
        i = (c * 10 + 8) * BAR; n = 2 * BAR; k = np.linspace(0, 4, n); o[:, i:i + n] = x[:, i:i + n] * np.clip(1 - k, 0, 1)
        for j, y in enumerate(thin): o[:, i:i + n] += y[:, i:i + n] * np.clip(1 - abs(k - j - 1), 0, 1)
    return o


gate = np.ones(N)  # And the last beat before it is left to the voice.
for c in range(ROUNDS): i = (c * 160 + 156) * STEP; gate[i:i + 4 * STEP] = 0; gate[i:i + 400] = np.linspace(1, 0, 400); gate[i + 4 * STEP - 1:i + 4 * STEP] = 0
tune = ring_filter(np.roll(stem["acc_a"], -660, 1), 200, 9000) * 0.8 + wide(ring_filter(stem["acc_b"], 260, 8000), 11) * 0.55
pick = ring_filter(stem["bal_a"], 240) * 0.8 + wide(ring_filter(stem["bal_b"], 280), 14) * 0.6
parts = {
    "kick": rise(kick) * 0.60,
    "sub": sub * 0.62,
    "donk": np.tanh(rise(bass) * 1.15) * 0.40 * (0.12 + 0.88 * duck) * gate,
    "lead": ring_filter(lead, 300, 8500) * 0.215 * half * room * gate,
    "tune": np.tanh(tune * 1.5) / 1.5 * 1.35 * half * room * gate,
    "pick": pick * 1.35 * half * gate,
    "drums": np.tanh((stem["clap"] * 0.8 + stem["clap_b"] * 0.4 + stem["snare"] * 0.55) * 1.4) / 1.4 * 1.5 * gate,
    "hats": (ring_filter(stem["hat"] * 0.45 + stem["openhat"] * 1.0, 4000) * half) * gate + ring_filter(stem["crash"], 500) * 0.36,
    "fx": fxs * 0.42 * (0.4 + 0.6 * duck) * gate,
    "vox": vox * 0.72,
    "mob": np.tanh(ring_filter(mob, 220, 7000) * 1.6) * 0.58}
send = parts["lead"] * 0.3 + parts["tune"] * 0.2 + parts["pick"] * 0.3 + parts["drums"] * 0.16 + parts["fx"] * 0.4 + parts["vox"] * 0.22 + parts["mob"] * 0.45 + ring_filter(parts["donk"], 500) * 0.1
s = t(1.4); tower = np.zeros((2, N)); tail = rng.standard_normal((2, len(s))) * np.exp(-s * 5.5) * np.minimum(s / 0.02, 1)  # A tall concrete pipe.
for ms, g in ((31, 9), (67, 7), (113, 6), (171, 4)): tail[:, int(ms * 44.1)] += g * np.array([1, -0.8])
tower[:, :len(s)] = tail / np.sqrt((tail ** 2).sum(1, keepdims=True)); wet = np.fft.irfft(np.fft.rfft(ring_filter(send, 350, 6500)) * np.fft.rfft(tower), N) * 0.5
mix = sum(parts.values()) + wet * half
low = ring_filter(mix, 0, 140); mix = mix - low + low.mean(0)  # Everything deep sits in the middle.
mix = np.tanh(ring_filter(mix, 28) * 0.95)
win = np.concatenate([[0], np.cumsum((mix ** 2).mean(0))]); loud = 10 * np.log10(((win[3 * R:] - win[:-3 * R]) / (3 * R)).max())
mix *= min(db(-16 - loud), db(-1.4) / abs(mix).max())  # As loud as the other songs.
os.makedirs(os.path.dirname(OUT) or ".", exist_ok=True)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5.5", OUT], input=mix.T.astype(np.float32).tobytes(), check=True)
print("%.3f s, crest %.1f dB" % (N / R, 20 * np.log10(abs(mix).max() / np.sqrt((mix ** 2).mean()))))
r = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
print("level of each part in each round: bars 1-4, 5-8, build-up")
for n, x in parts.items(): print("%-6s" % n, " ".join("%4.0f%4.0f%4.0f |" % tuple(r(x[:, (c * 10 + a) * BAR:(c * 10 + z) * BAR]) for a, z in ((0, 4), (4, 8), (8, 10))) for c in range(ROUNDS)))
if os.environ.get("STEMS"):
    for n, x in parts.items(): subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-", os.path.join(WORK, "part_" + n + ".wav")], input=x.T.astype(np.float32).tobytes(), check=True)
