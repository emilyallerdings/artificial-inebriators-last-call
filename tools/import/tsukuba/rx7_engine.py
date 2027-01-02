"""The RX-7's engine for its whole lap, in one piece: it always drives the same lap, so nothing has to be looped.
  py tools/import/tsukuba/rx7_engine.py <tmp>        from the project folder, after drive.py (again whenever drive.json changes); needs numpy and ffmpeg
Writes assets/audio/sfx/rx7/lap_1.ogg (begins BEFORE s before the lap, parts/rx7.gd plays it along) and its line in index.json.
Nothing in it is recorded. Every combustion of a two-rotor 13B is put where it happens: two a turn, the two rotors not quite alike, each of a rotor's
three faces a little different, and sent through an exhaust. How strong which tones are, with the foot down and off it, was measured on
a video the owner gave as the example (an FD RX-7 in a hill climb, youtube wJoYbdnDW3w); no sound of it is used."""
import json, os, subprocess, sys, wave
import numpy as np

SR, BEFORE, AFTER = 44100, 3.0, 2.5
R = np.random.default_rng(13)
d = json.load(open("assets/maps/tsukuba/drive.json"))
k = {n: i for i, n in enumerate(d["rows"])}
D = np.array(d["data"]).reshape(-1, len(k))
LONG = (len(D) - 1) / d["rate"]

# ---- what the driver and the gearbox do, 400 times a second
HZ = 400
t = np.arange(-BEFORE, LONG + AFTER, 1 / HZ)
col = lambda n: np.interp(t, np.arange(len(D)) / d["rate"], D[:, k[n]])
go = (t > 0) & (t < LONG)
wheel = np.interp(t, (np.arange(len(D) - 1) + .5) / d["rate"], np.diff(D[:, k["rear"]]) * d["rate"]) * go       # m/s at the rear tyres, which spin.
wheel = np.convolve(np.pad(wheel, 20, "edge"), np.ones(41) / 41, "valid")
slide, want = col("smoke") * go, col("gas") * go
GEARS = np.array([3.483, 2.015, 1.391, 1.0, 0.719]) * 4.1     # The FD's own.
turning = lambda v, g: v / (2 * np.pi * .318) * GEARS[g] * 60
wob = lambda hz, seed: np.interp(t, np.arange(t[0], t[-1] + 2, 1 / hz), np.random.default_rng(seed).normal(size=int((t[-1] + 2 - t[0]) * hz) + 2)[:len(np.arange(t[0], t[-1] + 2, 1 / hz))])

IDLE = 950.0
rpm, gas, gear = np.zeros(len(t)), np.zeros(len(t)), 0
now, shift, kick, was, held, lifts, ups = IDLE, 0.0, 0.0, 0.0, 0.0, [], []
feather, hunt = wob(3.2, 1), wob(7.0, 2)
for i, at in enumerate(t):
    if not go[i]:
        foot = 1.0 if at < 0 and any(a < at + BEFORE < a + .16 for a in (.5, 1.25, 1.55)) else 0.0      # Three stabs before he goes.
        off = at > LONG + .7                                                                          # The key.
        goal = 6200.0 if foot else IDLE * (1 + .05 * hunt[i])
        now += (goal - now) * (1 - np.exp(-(9.0 if foot else 3.6) / HZ)) if not off else -now * (1 - np.exp(-5.0 / HZ))
        rpm[i], gas[i] = now, foot
        continue
    road = turning(wheel[i], gear)
    shift -= 1 / HZ
    if shift <= 0:
        sliding = slide[i] > .3
        if sliding:
            pass                                             # Never in the middle of a slide.
        elif gear < 4 and road > (7700 if want[i] > .6 or wheel[i] > 18 else 4300) and wheel[i] > 4:
            gear, shift = gear + 1, .24
            ups.append(at)
        elif gear > 1 and turning(wheel[i], gear - 1) < (6600 if want[i] > .6 else 5600 if wheel[i] > 18 else 2900):
            gear, shift = gear - 1, .22
    if slide[i] > .3 and was <= .3:
        kick = .30                                           # A kick at the clutch throws the tail out.
    was = slide[i]
    kick -= 1 / HZ
    down = shift > 0 and not (ups and at - ups[-1] < .3)
    foot = np.clip(want[i], 0, 1)
    if slide[i] > .3:                                        # He plays with the pedal all the time to hold it there.
        foot = np.clip(.80 + .22 * feather[i], .30, 1.0)
    elif foot > .5:
        foot = 1.0
    elif foot < .2:
        foot = 0.0
    else:
        foot = np.clip(foot + .22 * feather[i], .08, 1)          # Rolling along: never quite still either.
    if shift > 0:
        foot = .9 if down and shift < .15 else 0.0           # Off it to change up, a blip to change down.
    if kick > .12:
        foot = 1.0
    goal = turning(wheel[i], gear) + (700 * np.sin(np.pi * np.clip((.30 - kick) / .30, 0, 1)) if kick > 0 else 0) + (30 + 130 * slide[i]) * feather[i] + (18 + 42 * slide[i]) * hunt[i]
    # Sideways the rear tyres spin and the engine screams: up at once, and on toward the limiter the longer and faster the slide.
    held = held + 1 / HZ if slide[i] > .3 else max(held - 4 / HZ, 0)
    if slide[i] > .3 and shift <= 0:
        v = np.interp(at, np.arange(len(D)) / d["rate"], D[:, k["speed"]])
        scream = np.interp(v, [12, 20, 32], [6700, 7200, 7600]) + 550 * (1 - np.exp(-held / 2.0)) + 220 * feather[i] + 70 * hunt[i]
        goal = max(goal, goal + (scream - goal) * np.clip(slide[i] * 1.4, 0, 1))
    slip = np.clip(1 - wheel[i] / 7.0, 0, 1) if gear == 0 else 0
    goal = np.clip(max(goal, (IDLE + 2300 * foot) * slip + IDLE * (1 - slip)), IDLE, 8300)
    now += (goal - now) * (1 - np.exp(-(14.0 if shift > 0 else 26.0) / HZ))
    rpm[i], gas[i] = now, foot
gas = np.convolve(np.pad(gas, 8, "edge"), np.ones(17) / 17, "valid")
for i in range(40, len(t)):
    if gas[i] < .25 <= gas[i - 1] and rpm[i] > 5000 and (not lifts or t[i] - lifts[-1][0] > .5):
        lifts.append((t[i], rpm[i]))

# ---- the combustions
N = int((t[-1] - t[0]) * SR)
T = np.arange(N) / SR + t[0]
f = np.interp(T, t, rpm) / 30.0                              # Two a turn.
load = np.interp(T, t, gas)
turned = np.cumsum(f) / SR
count = int(turned[-1])
n = np.arange(1, count)
slow = np.clip((1700 - 30 * np.interp(n, turned, f)) / 800, 0, 1)            # At idle it lopes: brap, brap, brap.
when = np.interp(n + R.normal(0, .006 + .020 * slow) + .030 * (n % 2), turned, T)
pulls = np.interp(when, T, load)
faces = np.array([0, .05, -.04, .02, -.05, .03])
size = (1 + (.20 + .10 * pulls) * np.where(n % 2, 1, -1) + faces[n % 6]) * np.exp(R.normal(0, .05 + .16 * slow))
size *= 1 - slow * (.55 * (np.sin(n * 2 * np.pi / 7.0) > .35) + .6 * (R.random(len(n)) < .10))
alive = np.interp(when, [LONG + .68, LONG + .9], [1, 0])     # Key off: it turns over a few times more without firing.
size *= .06 + .94 * alive


def put(where, much):
    x = np.zeros(N + 2)
    p = (where - t[0]) * SR
    j = np.clip(p.astype(int), 0, N - 1)
    np.add.at(x, j, much * (1 - (p - j)))
    np.add.at(x, j + 1, much * (p - j))
    return x[:N]


def through(x, h):
    m = 1 << int(np.ceil(np.log2(len(x) + len(h))))
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x)]


def pipe(curve, ripple=2.0, size=8192):
    """An answer to a push that has these strengths (dB) at these tones, and the small ups and downs of a three metre pipe; everything comes as early as it can."""
    hz, db = zip(*curve)
    fr = np.fft.rfftfreq(size, 1 / SR)
    db = np.interp(np.log(np.maximum(fr, 5)), np.log(hz), db) + ripple * np.cos(2 * np.pi * fr / 88.0) * (fr < 2500) + ripple * .6 * np.cos(2 * np.pi * fr / 231.0 + 1)
    c = np.fft.irfft(db / 8.686, size)
    c[1:size // 2] *= 2
    c[size // 2 + 1:] = 0
    return np.fft.irfft(np.exp(np.fft.rfft(c)), size)


# Measured with the foot down, and off it; above 1400 Hz a few dB more, as it is heard from outside and not through a microphone in the cabin.
ON = [(20, -30), (45, 22), (90, 31), (130, 38), (180, 42), (250, 41), (350, 41), (500, 39), (700, 40), (1000, 34), (1400, 29), (2000, 24), (2800, 19), (4000, 14), (5600, 11), (8000, 4), (16000, -20)]
OFF = [(20, -30), (45, 26), (90, 35), (130, 36), (180, 34), (250, 33), (350, 27), (500, 29), (700, 26), (1000, 20), (1400, 14), (2000, 9), (2800, 5), (4000, 0), (5600, -3), (8000, -12), (16000, -35)]
RASP = [(20, -40), (90, 6), (180, 12), (250, 20), (350, 22), (500, 24), (700, 29), (1000, 27), (1400, 23), (2000, 19), (2800, 15), (4000, 11), (5600, 9), (8000, 4), (16000, -16)]
firing = put(when, size)
# The shorter a turn, the more often it fires, and the louder it would get by itself: only half of that.
even = np.sqrt(110.0 / np.maximum(f, 20))
strong = .25 + .75 * load
sound = through(firing * even * load, pipe(ON)) + through(firing * even * (1 - load) * 1.0, pipe(OFF))
breath = through(firing, np.exp(-np.arange(int(.03 * SR)) / (.0022 * SR))) * even
hiss = through(R.normal(size=N) * (breath + .10 * np.sqrt(f / 110)) * strong, pipe(RASP, 1.0))
level = lambda x: np.sqrt((x ** 2).mean())
hiss *= level(sound) / level(hiss) * 10 ** (-9 / 20)         # As far under the tones as in the video.
x = sound + hiss
x /= level(x)

# ---- what a rotary with a turbo does when he lifts: it spits flames, and the turbo blows off
soft = lambda lo, hi: pipe([(20, -60), (lo * .6, -25), (lo, 0), (hi, 0), (hi * 1.8, -25), (20000, -60)], 0.0)
bangs = np.zeros(N)
puff = np.zeros(N)
for at, r in lifts:
    for b in range(R.integers(1, 5)):
        p = int((at - t[0] + .07 + .5 * R.random() ** 1.5) * SR)
        m = min(int(.06 * SR), N - p)
        bangs[p:p + m] += R.normal(size=m) * np.exp(-np.arange(m) / (R.uniform(.004, .011) * SR)) * R.uniform(.5, 1.0) * r / 8000
    p, m = int((at - t[0] + .03) * SR), int(.38 * SR)
    m = min(m, N - p)
    u = np.arange(m) / SR
    puff[p:p + m] += R.normal(size=m) * np.minimum(u / .015, 1) * np.exp(-u / .13) * (.65 + .35 * np.sin(2 * np.pi * 21 * u))
bangs, puff = through(bangs, soft(140, 1500)), through(puff, soft(2200, 6000))
x += bangs / np.abs(bangs).max() * 3.0 + puff / np.abs(puff).max() * .55
boost = np.convolve(np.interp(T[::100], t, gas * np.clip((rpm - 2500) / 4000, 0, 1)), np.r_[np.zeros(300), np.exp(-np.arange(300) / 110.0)] / 110.0, "same")
boost = np.interp(T, T[::100], np.clip(boost, 0, 1))
x += .035 * boost ** 2 * np.sin(2 * np.pi * np.cumsum(3000 + 5200 * boost) / SR)

# ---- louder with the foot down and the faster it turns; a little overdriven, as it is at the end of a pipe
x *= (.34 + .66 * load) * np.interp(f * 30, [0, 900, 3000, 8000], [.1, .55, .8, 1.1])
x = np.tanh(x * .55) / .55
x *= np.interp(T, [t[0], t[0] + .15, t[-1] - .3, t[-1]], [0, 1, 1, 0])
x *= .92 / np.abs(x).max()
p = sys.argv[1] + "/lap.wav"
w = wave.open(p, "wb")
w.setparams((1, 2, SR, 0, "NONE", ""))
w.writeframes((x * 32767).astype("<i2").tobytes())
w.close()
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-c:a", "libvorbis", "-q:a", "6", "assets/audio/sfx/rx7/lap_1.ogg"], check=True)
i = "assets/audio/index.json"
lines = [l for l in open(i, encoding="utf8").read().split("\n") if not any('"sfx/rx7/%s"' % n in l for n in ("lap", "idle", "low", "mid", "high"))]
lines[1:1] = ['  "sfx/rx7/lap": %s,' % json.dumps({"files": ["sfx/rx7/lap_1.ogg"], "about": "made by tools/import/tsukuba/rx7_engine.py, nothing recorded", "secs": [round(len(x) / SR, 2)]})]
json.loads("\n".join(lines))
open(i, "w", encoding="utf8", newline="\n").write("\n".join(lines))
m = go & (slide > .5)
print("%.1f s; %d changes up, %d lifts; sliding %.0f rpm on average (%.0f to %.0f); %.0f at most; level %.1f dB" % (len(x) / SR, len(ups), len(lifts), rpm[m].mean(), *np.percentile(rpm[m], [5, 95]), rpm.max(), 20 * np.log10(level(x))))
print(" ".join("%d:%d" % (a, b) for a, b in zip(t[::HZ * 2], rpm[::HZ * 2])))
