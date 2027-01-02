"""The RX-7's lap: out of its pit box, round the track sideways, back into the box. Worked out here once, so that it is the same on every machine.
  py tools/import/tsukuba/drive.py <folder with ground.npy and occ.npy, see ground.py> "<track folder>"        writes assets/maps/tsukuba/drive.json
The line is the track's own computer drivers' (fast_lane.ai), a little wider in the first hairpin. How fast each part is, and how it is taken, is from
a real drift lap the owner gave: noriyaro, "High-speed drift at Tsukuba Circuit", youtube gCWXbxsvX90, 3:32 to 4:42 (see LAP). On it:
- speed: what the tyres hold sideways, the engine pulls and the brakes stop, whichever is least
- the angle of the slide follows the bend ahead like a weight on a spring, so the tail comes out before the corner, swings past a little and
  flicks over from one side to the other in an S
- the front wheels point where the front axle really goes (countersteer), the rear ones spin faster than the road goes by
- the body leans and dives by what pulls at it; the wheels follow the ground
One row for every 1/RATE s: see ROWS."""
import json, math, sys
import numpy as np
sys.path.insert(0, "tools/import/tsukuba")
import kn5

TMP, SRC = sys.argv[1], sys.argv[2]
G, RATE, DT = 9.81, 30, 1 / 240
BOX = (-22.0, 5.4)                       # Where it is parked (middle of the car), nose along +x.
AXLE, TRACK, WIDE, LONG = 1.21, 0.74, 0.92, 2.14   # Half the wheelbase, half the distance between the wheels, half its width and length.
GRIP, SLIDE_GRIP, BRAKE, TOP = 1.0 * G, 0.86 * G, 7.2, 44.0
PIT = 15.0                               # m/s in the pit lane.
ROWS = ["x", "y", "z", "yaw", "pitch", "roll", "steer", "front", "rear", "smoke", "gas", "speed", "lean", "dive"]

lane = kn5.lane(SRC + "/ai/fast_lane.ai")[:, [0, 2]]
OUTWARD = [BOX, (-19, 5.3), (-15, 4.9), (-9, 3.9), (-2, 2.8), (8, 2.25), (25, 2.2), (45, 1.9), (58, 0.6), (72, -2.4), (87, -6.2), (101, -9.4)]
HOME = [(-205.5, 11.6), (-196, 7.4), (-186, 4.6), (-176, 2.9), (-165, 2.1), (-150, 1.9), (-120, 2.1), (-90, 2.2), (-60, 2.3), (-46, 2.7), (-38, 3.7), (-31, 4.9), (-26, 5.33), BOX]
a = int(np.argmin(np.hypot(*(lane - (117, -12)).T)))
b = int(np.argmin(np.hypot(*(lane - (-228, 32)).T)))


def smooth(p, step, width):
    """Even steps along it, corners rounded with a bell of that width (m); the ends stay."""
    for _ in range(2):
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        s = np.arange(0, d[-1], step)
        p = np.c_[np.interp(s, d, p[:, 0]), np.interp(s, d, p[:, 1])]
    n = int(3 * width / step)
    k = np.exp(-0.5 * (np.arange(-n, n + 1) * step / width) ** 2)
    k /= k.sum()
    pad = np.r_[2 * p[0] - p[n:0:-1], p, 2 * p[-1] - p[-2:-n - 2:-1]]
    return np.c_[np.convolve(pad[:, 0], k, "valid"), np.convolve(pad[:, 1], k, "valid")]


# Through the middle of the gate on the back straight.
lane = lane + np.exp(-0.5 * (np.hypot(*(lane - (135.0, 279.3)).T) / 20.0) ** 2)[:, None] * np.array([-0.75, 1.95])

# The first hairpin is banked: wide and fast.
lane = lane + np.exp(-0.5 * (np.hypot(*(lane - (-191.0, 92.0)).T) / 16.0) ** 2)[:, None] * np.array([-3.0, 0.0])

S = 0.25
path = smooth(np.r_[OUTWARD, lane[a:b:4], HOME], S, 5.0)
d = np.gradient(path, S, axis=0)
course = np.unwrap(np.arctan2(d[:, 1], d[:, 0]))       # 0 is +x, a quarter turn is +z: to the right.
bend = np.gradient(course, S)
bell = np.exp(-0.5 * (np.arange(-24, 25) * S / 2.5) ** 2)
bend = np.convolve(bend, bell / bell.sum(), "same")
n = len(path)
s = np.arange(n) * S
first = int(np.argmin(np.hypot(*(path - (60, 0)).T)))  # Out of the pit lane...
last = int(np.argmin(np.hypot(*(path - (-188, 5)).T))) # ...and back at it.

# ---- the lap in the video: where each part begins, how long it took there (s), how well the tyres hold here (so that it takes about as long), how hard it pulls
LAP = [("out of the pits", (-22, 5), None, 1.0, 1.0), ("turn 1, one long slide", (115, -11), 6.5, 1.06, 1.0), ("third gear, full throttle through the chicane", (115, 60), 9.2, 1.06, 0.85),
       ("hard flick into the banked hairpin", (-150, 64), 6.3, 1.12, 1.0), ("quick drift to the Dunlop bridge", (-160, 113), 7.6, 1.16, 1.0), ("one drift through T6, then flat out to the hairpin", (7, 140), None, 1.16, 1.0),
       ("last hairpin", (238, 291), None, 1.06, 1.0), ("back straight", (216, 337), 12.4, 1.0, 0.35), ("the sweeper, 145 km/h in, sliding on the power", (-160, 186), None, 1.3, 1.0)]
starts = [0]
for _, p, *_ in LAP[1:]:                               # In order: the track comes close to itself.
    far = np.hypot(*(path - p).T)
    far[:starts[-1]] = 1e9
    near = np.nonzero(far < far.min() + 1.0)[0]
    starts.append(int(near[far[near].argmin()]))
which = np.searchsorted(starts, np.arange(n), "right") - 1
ease = np.ones(161) / 161
hold, power = (np.convolve(np.pad(np.array([l[k] for l in LAP])[which], 80, "edge"), ease, "valid") for k in (3, 4))

# ---- speed
most = np.minimum(TOP, np.sqrt(SLIDE_GRIP * hold / np.maximum(np.abs(bend), 1e-4)))
most[starts[8] - 60:] = np.minimum(most[starts[8] - 60:], 145 / 3.6)
most[:first] = np.minimum(most[:first], PIT)
most[last:] = np.minimum(most[last:], PIT)
most[-int(14 / S):] = np.minimum(most[-int(14 / S):], 7.0)
v = most.copy()
v[0] = v[-1] = 0.0
for i in range(1, n):
    side = min(1.0, v[i - 1] ** 2 * abs(bend[i - 1]) / GRIP / hold[i - 1])
    pull = min(5.6 if i >= first else 3.2, 165.0 / max(v[i - 1], 1.0)) * power[i - 1] * math.sqrt(max(0.06, 1 - side ** 2))
    v[i] = min(v[i], math.sqrt(v[i - 1] ** 2 + 2 * pull * S))
for i in range(n - 2, -1, -1):
    side = min(1.0, v[i + 1] ** 2 * abs(bend[i + 1]) / GRIP / hold[i + 1])
    stop = (BRAKE if i < last else 3.0) * math.sqrt(max(0.10, 1 - side ** 2))
    v[i] = min(v[i], math.sqrt(v[i + 1] ** 2 + 2 * stop * S))

# The long last turn, from the back straight to the pits, is one single slide, slower and slower.
corner, done = (int(np.argmin(np.hypot(*(path - p).T))) for p in ((-160, 186), (-197, 7.8)))
turned = corner + int(np.argmin(v[corner:corner + int(120 / S)]))
v[turned:done] = np.minimum.accumulate(v[turned:done])
v[corner:done] = np.convolve(np.pad(v[corner:done], 40, "edge"), np.ones(81) / 81, "valid")

# ---- the slide, in time
t_of = np.r_[0, np.cumsum(2 * S / np.maximum(v[1:] + v[:-1], 0.25))]
T = np.arange(0, t_of[-1], DT)
at = np.interp(T, t_of, s)
vel = np.interp(at, s, v)
pull = np.convolve(np.gradient(vel, DT), np.ones(36) / 36, "same")
side = vel ** 2 * np.interp(at, s, bend)                # Toward the right, m/s2.
ahead = np.interp(T + 0.42, T, side)                    # He throws it in before the corner.
busy = np.clip((np.abs(ahead) - 2.6) / 2.6, 0, 1)
tight = np.clip((np.abs(np.interp(np.interp(T + 0.3, T, at), s, bend)) - 0.008) / 0.025, 0, 1)
want = np.sign(ahead) * busy * np.radians(27 + 15 * tight)
off = np.interp(T, [np.interp(s[first], s, t_of), np.interp(s[first], s, t_of) + 0.8], [0, 1]) * np.interp(T, [np.interp(s[last], s, t_of) - 1.0, np.interp(s[last], s, t_of)], [1, 0])
t0, t1 = np.interp([s[corner], s[done]], s, t_of)
held = (T > t0) & (T < t1)
want = np.where(held, np.radians(np.interp(T, [t0, t0 + 1.2, t1 - 1.5, t1], [22, 30, 34, 22])), np.where((T >= t1) | (np.abs(T - t0) < .6), 0, want))
# No slide without a bend under it: only where the road turns enough within the next moment or did just now (radius 150 m or less).
turns = np.interp(at, s, np.convolve(bend, np.ones(81) / 81, "same"))
near = np.zeros(len(T), bool)
for way in (1, -1):
    real = (turns * way > 1 / 150).astype(float)
    reach = np.convolve(real, np.r_[np.ones(int(.25 / DT)), np.ones(int(.55 / DT)) * 1.0], "same") > 0
    near |= reach & (want * way > 0)
# From T6 to the last hairpin it is as good as straight: flat out, no slide.
t2, t4 = np.interp([s[int(np.argmin(np.hypot(*(path - (22, 234)).T)))], s[starts[6]]], s, t_of)
near &= ~((T > t2) & (T < t4 - .7))
want = np.where(near, want, 0)
# A short pause between two slides the same way is one long slide, if the road goes on turning.
way = np.where(np.abs(want) > math.radians(9), np.sign(want), 0)
on = np.nonzero(way)[0]
for i0, i1 in zip(on[:-1], on[1:]):
    if i1 - i0 > 1 and (i1 - i0) * DT < 1.6 and way[i0] == way[i1] and (turns[i0:i1] * way[i0]).min() > 1 / 250:
        want[i0:i1 + 1] = way[i0] * math.radians(24)
want *= off
# On throttle he never holds it perfectly still.
want *= 1 + 0.07 * np.sin(T * 2.9) + 0.05 * np.sin(T * 4.7 + 1.0)
slide = np.zeros(len(T))
rate = 0.0
SPRING, LOOSE = 4.3, 0.62
for i in range(1, len(T)):
    acc = np.clip(SPRING ** 2 * (want[i] - slide[i - 1]) - 2 * LOOSE * SPRING * rate, -7.0, 7.0)
    rate += acc * DT
    slide[i] = slide[i - 1] + rate * DT
slide *= off

x, z = np.interp(at, s, path[:, 0]), np.interp(at, s, path[:, 1])
head = np.interp(at, s, course) + slide                # Which way the nose points.
turn = np.gradient(head, DT)
# The front axle goes sideways with the car's turning; its wheels point there, less the little slip that steers it.
fx, fz = vel * np.cos(slide), -vel * np.sin(slide) + turn * AXLE
steer = np.where(vel > 0.8, np.arctan2(fz, np.maximum(fx, 0.5)), 0) + np.clip(side / GRIP, -1, 1) * np.radians(5)
steer = np.clip(np.convolve(steer, np.ones(24) / 24, "same"), -np.radians(46), np.radians(46))
rear_side = np.abs(-vel * np.sin(slide) - turn * AXLE)
drifting = np.clip((np.abs(slide) - np.radians(8)) / np.radians(14), 0, 1)
spin = vel * np.cos(slide) + drifting * (6.0 + 0.16 * vel)
smoke = drifting * np.clip(rear_side / 7.0, 0, 1)
gas = np.clip(np.where(pull > 0.3, 0.45 + pull / 7, np.where(pull < -1.5, 0.05, 0.35)) + drifting * 0.4, 0, 1)
along = pull * np.cos(slide) + side * np.sin(slide)
across = side * np.cos(slide) - pull * np.sin(slide)
soft = np.exp(-np.arange(0, 1.2, DT) * 6) * np.sin(np.arange(0, 1.2, DT) * 11)   # How a body on springs answers a push.
soft /= soft.sum()
lean = np.convolve(across, soft)[:len(T)] / G * np.radians(3.6)
dive = -np.convolve(along, soft)[:len(T)] / G * np.radians(2.6)

# ---- the ground under the wheels
ground, occ = np.load(TMP + "/ground.npy"), np.load(TMP + "/occ.npy")
X0, Z0, C = -320, -110, 0.25
for _ in range(8):                                      # The pit's painted lines lie in gaps of the road.
    for way in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ground = np.where(ground < -50, np.roll(ground, way, (0, 1)), ground)


def high(px, pz):
    u, w = (px - X0) / C - .5, (pz - Z0) / C - .5
    i, j = np.floor(u).astype(int), np.floor(w).astype(int)
    u, w = u - i, w - j
    return (ground[j, i] * (1 - u) + ground[j, i + 1] * u) * (1 - w) + (ground[j + 1, i] * (1 - u) + ground[j + 1, i + 1] * u) * w


c, q = np.cos(head), np.sin(head)
f, r = np.c_[c, q], np.c_[-q, c]                        # Ahead and to the right.
h = {}
for name, k, m in (("fl", 1, -1), ("fr", 1, 1), ("rl", -1, -1), ("rr", -1, 1)):
    y = high(x + f[:, 0] * AXLE * k + r[:, 0] * TRACK * m, z + f[:, 1] * AXLE * k + r[:, 1] * TRACK * m)
    assert y.min() > -5, (name, "no ground", x[y.argmin()], z[y.argmin()])
    h[name] = np.convolve(np.r_[[y[0]] * 12, y, [y[-1]] * 12], np.ones(25) / 25, "valid")
y = sum(h.values()) / 4
pitch = np.arctan2((h["fl"] + h["fr"] - h["rl"] - h["rr"]) / 2, 2 * AXLE)   # Nose up.
roll = np.arctan2((h["fl"] + h["rl"] - h["fr"] - h["rr"]) / 2, 2 * TRACK)   # Left side up.

# ---- does it touch anything?
hits = {}
k = np.arange(0, len(T), 8)
for u in np.linspace(-LONG, LONG, 18):
    for w in np.linspace(-WIDE, WIDE, 9):
        px, pz = x[k] + f[k, 0] * u + r[k, 0] * w, z[k] + f[k, 1] * u + r[k, 1] * w
        o = occ[((pz - Z0) / C).astype(int), ((px - X0) / C).astype(int)]
        for m in np.nonzero(o)[0]:
            hits.setdefault(int(o[m]), []).append((round(float(T[k[m]]), 1), round(float(px[m]), 1), round(float(pz[m]), 1)))
for o, l in hits.items():
    print("TOUCHES", o, len(l), l[0], l[-1])

for i, l in enumerate(LAP):
    k0, k1 = starts[i], starts[i + 1] if i + 1 < len(LAP) else n - 1
    print("%-48s %5.1f s%s  %3.0f km/h in, %3.0f at least, %3.0f at most" % (l[0], t_of[k1] - t_of[k0], ", there %.1f" % l[2] if l[2] else "            ", v[k0] * 3.6, v[k0:k1].min() * 3.6, v[k0:k1].max() * 3.6))
g = int(np.argmin(np.hypot(*(path - (-215, 20)).T)))
print("sweeper alone %.1f s, %.0f m, %.0f km/h on average; there 10.3 s for 1.25 times as far" % (t_of[g] - t_of[starts[8]], s[g] - s[starts[8]], (s[g] - s[starts[8]]) / (t_of[g] - t_of[starts[8]]) * 3.6))
loose = (np.abs(slide) > math.radians(10)) & (np.abs(np.interp(at, s, np.convolve(bend, np.ones(81) / 81, "same"))) < 1 / 200)
edge = np.nonzero(np.diff(np.r_[0, loose, 0]))[0].reshape(-1, 2)
print("sliding where the road is straight: " + (", ".join("%.1f s for %.1f" % (T[a0], (a1 - a0) * DT) for a0, a1 in edge if (a1 - a0) * DT > .3) or "nowhere"))
pick = np.arange(0, len(T), int(1 / DT / RATE))
rows = np.c_[x, y, z, head, pitch, roll, steer, np.cumsum(fx) * DT, np.cumsum(spin) * DT, smoke, gas, vel, lean, dive][pick]
rows[-1, [9, 10, 11]] = 0
json.dump({"rate": RATE, "rows": ROWS, "data": [round(float(e), 4) for e in rows.ravel()]}, open("assets/maps/tsukuba/drive.json", "w"), separators=(",", ":"))
print("%.0f m in %.1f s, %.0f km/h at most, %.0f on average; sideways (over 15 degrees) %.0f%% of the time, at most %.0f degrees; steering at most %.0f; touches %d things"
      % (s[-1], T[-1], vel.max() * 3.6, s[-1] / T[-1] * 3.6, 100 * (np.abs(slide) > .26).mean(), np.degrees(np.abs(slide).max()), np.degrees(np.abs(steer).max()), len(hits)))
if len(sys.argv) > 3:
    from PIL import Image, ImageDraw
    im = Image.open(TMP + "/occ.png").convert("RGB")
    dr = ImageDraw.Draw(im)
    for i in range(0, len(T), 120):
        p = [((x[i] + f[i, 0] * u + r[i, 0] * w - X0) / C, (z[i] + f[i, 1] * u + r[i, 1] * w - Z0) / C) for u, w in ((LONG, -WIDE), (LONG, WIDE), (-LONG, WIDE), (-LONG, -WIDE))]
        dr.polygon(p, fill=(255, 220, 0) if smoke[i] < .3 else (120, 220, 255))
        dr.line(p[:2], fill=(255, 0, 255), width=3)
    im.resize((im.width * 3 // 4, im.height * 3 // 4), Image.LANCZOS).save(sys.argv[3])
