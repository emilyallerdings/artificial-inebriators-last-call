"""Vergil's sword moves: python tools/import/vergil_moves.py   (from the project folder; needs numpy)
Every key says where the sword points, where his hands and feet are and how the body leans; this finds the joint angles for that (see Poser)
and writes them to src/roster/parts/vergil_moves.gd, together with the way the blade really takes, which is what the slash effects are made from.
Model axes: x left, y up, z ahead, in metres."""
import numpy as np

REST = {k: np.array(v, float) for k, v in {
    "hips": (0, .93, 0), "sp1": (0, 1.0, .002), "sp2": (0, 1.127, .008), "chest": (0, 1.261, .014), "neck": (0, 1.43, -.03), "head": (0, 1.554, -.009),
    "arm": (.179, 1.373, -.034), "fore": (.401432, 1.373, -.034), "hand": (.640693, 1.373, -.034),
    "leg": (.097, .892, .006), "shin": (.097, .523, -.001), "foot": (.115, .098, -.018), "toe": (.112, .028, .075)}.items()}
SCALE, TALL = .9722, 1.75
OUT = np.array([.085 * TALL / 1.8, -.02, 0])


def rx(a): c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def full(v): return tuple(v) + (0,) * (3 - len(v))


def turn(j, v):
    x, y, z = np.radians(full(v))
    return {"arm_l": lambda: rx(-x) @ rz(y - np.pi / 2) @ rx(z), "arm_r": lambda: rx(-x) @ rz(np.pi / 2 - y) @ rx(z),
            "fore_l": lambda: rx(y) @ ry(-x) @ rz(z), "fore_r": lambda: rx(y) @ ry(x) @ rz(-z),
            "hand_l": lambda: rx(y) @ rz(-x) @ ry(z), "hand_r": lambda: rx(y) @ rz(x) @ ry(-z),
            "leg_l": lambda: rx(-x) @ rz(y) @ ry(z), "leg_r": lambda: rx(-x) @ rz(-y) @ ry(-z),
            "shin": lambda: rx(x), "foot": lambda: rx(x)}.get(j, lambda: ry(y) @ rx(x) @ rz(z))()


def side(p, s): return p * np.array([1 if s == "l" else -1, 1, 1])


def trunk(b):
    """Turns and places of hips and chest."""
    H = turn("hips", b["hips"])
    at = REST["hips"] + np.array(b["hips_at"]) * SCALE
    half = turn("spine", np.array(full(b["spine"])) / 2)
    S1 = H @ half; S2 = S1 @ half; C = S2 @ turn("chest", b["chest"])
    p = at + H @ (REST["sp1"] - REST["hips"]); p = p + S1 @ (REST["sp2"] - REST["sp1"]); p = p + S2 @ (REST["chest"] - REST["sp2"])
    return H, at, C, p


def arm(b, s, q):
    _, _, C, c = trunk(b)
    a = c + C @ (side(REST["arm"], s) - REST["chest"])
    A = C @ turn("arm_" + s, q[:3]); f = a + A @ side(REST["fore"] - REST["arm"], s)
    F = A @ turn("fore_" + s, q[3:6]); h = f + F @ side(REST["hand"] - REST["fore"], s)
    W = F @ turn("hand_" + s, q[6:9])
    return W, h + W @ side(OUT, s), f


def leg(b, s, q):
    H, at, _, _ = trunk(b)
    a = at + H @ (side(REST["leg"], s) - REST["hips"])
    L = H @ turn("leg_" + s, q[:3]); k = a + L @ side(REST["shin"] - REST["leg"], s)
    N = L @ turn("shin", (q[3], 0, 0)); f = k + N @ side(REST["foot"] - REST["shin"], s)
    return N @ turn("foot", (q[4], 0, 0)), f, k


def solve(fun, q, steps=60):
    """Levenberg-Marquardt with a measured slope."""
    lam, r = 1e-2, fun(q)
    for _ in range(steps):
        J = np.array([(fun(q + .05 * e) - r) / .05 for e in np.eye(len(q))]).T
        d = np.linalg.solve(J.T @ J + lam * np.diag(np.diag(J.T @ J) + 1e-6), -J.T @ r)
        n = fun(q + d)
        if n @ n < r @ r: q, r, lam = q + d, n, lam * .4
        else: lam *= 4
        if lam > 1e7 or np.abs(d).max() < .004: break
    return q, r @ r


unit = lambda v: np.array(v, float) / np.linalg.norm(v)
over = lambda q, lo, hi: np.maximum(0, q - hi) + np.minimum(0, q - lo)
ARM_LO, ARM_HI = np.array([-70, -35, -95, 0, -88, -6, -45, -25, -62.]), np.array([195, 105, 95, 138, 88, 6, 45, 25, 62.])
REACH = .5
EASY = np.array([45, 25, 0, 50, 0, 0, 0, 0, 0.])
SHEATH = ry(np.pi) @ rx(np.radians(32))  # How the scabbard sits in his left hand.


def solve_arm(b, s, at, way, edge, near):
    """Hand at `at`, sword (or scabbard) along `way`, its cutting edge toward `edge`, as close to the pose before as that allows."""
    way, held = unit(way), SHEATH if s == "l" else np.eye(3)
    _, _, C, c0 = trunk(b)
    a = c0 + C @ (side(REST["arm"], s) - REST["chest"])
    d = at - a
    at = a + d * min(1, REACH / np.linalg.norm(d))  # No farther than the arm goes.
    def f(q):
        W, h, e = arm(b, s, q)
        B = W @ held
        r = [(h - at) * 14, (B[:, 2] - way) * 3, (q - near) * (.0035 if near is not EASY else .002), over(q, ARM_LO, ARM_HI) * .12]
        if edge is not None:
            r.append((-B[:, 1] - unit(edge)) * .3)
        return np.concatenate(r)
    best = None
    for start in ([near] if near is not EASY else []) + [EASY, np.array([90, 20, 0, 40, 0, 0, 0, 0, 0.]), np.array([20, 60, 40, 80, 40, 0, 0, 0, 20.]), np.array([150, 10, 0, 50, 0, 0, 0, 0, 0.]), np.array([60, -20, -40, 60, -40, 0, 0, 0, -20.])]:
        q, c = solve(f, start.copy())
        c += .9 * max(0, np.abs(q - near)[:5].max() - 110) / 100 if near is not EASY else 0
        if best is None or c < best[1] - 1e-3: best = q, c
    W, h, _ = arm(b, s, best[0])
    return best[0], np.linalg.norm(h - at), np.degrees(np.arccos(np.clip((W @ held)[:, 2] @ way, -1, 1)))


def solve_leg(b, s, at, pitch, out):
    """Ankle at `at`, the foot tipped by `pitch` (toes down +) and turned out by `out`."""
    o = np.radians(out) * (1 if s == "l" else -1)
    F = ry(o) @ rx(np.radians(pitch))
    def f(q):
        N, p, k = leg(b, s, q)
        return np.concatenate([(p - at) * 14, (N[:, 2] - F[:, 2]) * 1.2, over(q, np.array([-65, -12, -20, 2, -35.]), np.array([115, 45, 45, 140, 60.])) * .1, (q - np.array([20, 6, 8, 30, 0.])) * .0015])
    return min((solve(f, np.array(g, float)) for g in ([20, 6, 8, 30, 0], [70, 8, 8, 80, 0], [-20, 6, 8, 40, 10])), key=lambda x: x[1])[0]


def key(t, ease, at=(0, 0, 0), hips=(0, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), look=(0, 0), hand=None, blade=None, edge=None, sheath=None, off=None, l=None, r=None, grip=1.0):
    """l, r: (x, z, height of the heel, pitch, turned out). sheath: (hand, way of the scabbard) seen from the hips, off: the left arm in plain angles."""
    return dict(locals())


NEAR = {}


def bake(keys, fresh=True):
    out = []
    if fresh: NEAR.clear()
    for k in keys:
        if k.get("rest"): out.append((k["t"], {}, k["ease"])); continue
        b = dict(hips_at=k["at"], hips=k["hips"], spine=k["spine"], chest=k["chest"])
        p = {n: full(tuple(v)) for n, v in b.items()}
        yaw, lean = k["hips"][1] + k["spine"][1] + k["chest"][1], k["hips"][0] + k["spine"][0] + k["chest"][0]
        p["head"] = (np.clip(-lean * .8 + k["look"][0], -45, 35), np.clip(-yaw * .85 + k["look"][1], -62, 62), 0)
        q, e, w = solve_arm(b, "r", np.array(k["hand"]), k["blade"], k["edge"], NEAR.get("r", EASY)); NEAR["r"] = q
        if e > .05 or w > 14: print("   %.2f right hand off by %.0f mm and %.0f degrees" % (k["t"], e * 1000, w))
        p["arm_r"], p["fore_r"], p["hand_r"], p["fist_r"] = q[:3], q[3:6], q[6:9], (k["grip"], 0, 0)
        if k["off"]:
            p["arm_l"], p["fore_l"] = k["off"]
        else:
            H, at, _, _ = trunk(b)
            g, way = k["sheath"] or ((.27, .03, .13), (.12, -.42, -.9))
            q, e, w = solve_arm(b, "l", at + H @ np.array(g), H @ np.array(way, float), None, NEAR.get("l", EASY)); NEAR["l"] = q
            if e > .06 or w > 18: print("   %.2f left hand off by %.0f mm and %.0f degrees" % (k["t"], e * 1000, w))
            p["arm_l"], p["fore_l"], p["hand_l"], p["fist_l"] = q[:3], q[3:6], q[6:9], (1, 0, 0)
        for s in "lr":
            x, z, up, pitch, turned = k[s]
            q = solve_leg(b, s, np.array([x, .1 + up, z]), pitch, turned)
            p["leg_" + s], p["shin_" + s], p["foot_" + s] = q[:3], (q[3], 0, 0), (q[4], 0, 0)
        out.append((k["t"], p, k["ease"]))
    return out


def sweep(clip, t0, t1, far=1.0, widest=200, n=40):
    """Where the blade goes between two moments, as one clean arc: the plane it really moves in, round the middle of its way, from where it
    really begins to where it really ends. Root, point, root, point ..."""
    tips, roots = [], []
    for t in np.linspace(t0, t1, 80):
        i = max(j for j in range(len(clip)) if clip[j][0] <= t + 1e-9); j = min(i + 1, len(clip) - 1)
        x = 0 if i == j else (t - clip[i][0]) / (clip[j][0] - clip[i][0])
        x = {"line": x, "in": x ** 3}.get(clip[j][2], 1 - (1 - x) ** 3)
        p = {k: np.array(full(tuple(clip[i][1][k]))) * (1 - x) + np.array(full(tuple(clip[j][1][k]))) * x for k in ("hips_at", "hips", "spine", "chest", "arm_r", "fore_r", "hand_r")}
        W, h, _ = arm(p, "r", np.concatenate([p["arm_r"], p["fore_r"], p["hand_r"]]))
        roots.append(h); tips.append(h + W[:, 2])
    tips, mid = np.array(tips), np.array([0, 1.2, .1])
    ahead = np.maximum(tips[:, 2], .05)[:, None]  # What is in front of him counts.
    _, _, V = np.linalg.svd((tips - mid) * ahead, full_matrices=False)
    normal = V[2]
    side = unit(np.cross(normal, [0, 0, 1])); fore = np.cross(side, normal)
    if fore[2] < 0: fore = -fore
    a = np.unwrap(np.arctan2((tips - mid) @ side, (tips - mid) @ fore))
    a -= 2 * np.pi * np.round(a[np.argmax(tips[:, 2])] / (2 * np.pi))
    lo, hi = a[0], a[-1]
    most = np.radians(widest) / 2
    lo, hi = np.clip([lo, hi], -most, most)
    print("   arc from %.0f to %.0f degrees, tilted %.0f" % (np.degrees(lo), np.degrees(hi), np.degrees(np.arctan2(side[1], side[0]))))
    # An upright arc would be no more than a line for whoever plays him, from behind: its inner edge stands out to his left.
    flat = np.array([1, 0, 0]) - fore * fore[0] - side * side[0]
    lean = flat * .75 * abs(normal[0])
    way = []
    for x in np.linspace(0, 1, n):
        w = lo + (hi - lo) * x
        d = side * np.sin(w) + fore * np.cos(w)
        way += [mid + d * .4 + lean, mid + d * 1.62 * far]
    return way


REL = lambda t: {"t": t, "ease": "snap", "rest": True}
WIDE_R = dict(l=(.16, -.42, .05, 28, 35), r=(-.14, .42, 0, 0, 5))      # Right foot ahead.
WIDE_L = dict(r=(-.16, -.42, .05, 28, 35), l=(.14, .42, 0, 0, 5))
CLIPS, WAYS = {}, {}

LOW = dict(r=(-.15, .44, 0, 0, 5), l=(.2, -.5, .07, 32, 45))
HILT = ((.25, -.06, .2), (.18, -.2, -.96))  # Where he holds the scabbard for the draw, seen from his hips.


def drawn(t, ease, at, hips, spine, chest, look=(0, 0), ahead=.0, **feet):
    """A pose with the right hand on the hilt in the scabbard. ahead: how far the blade is out already."""
    b = dict(hips_at=at, hips=hips, spine=spine, chest=chest)
    H, p, _, _ = trunk(b)
    q, _, _ = solve_arm(b, "l", p + H @ np.array(HILT[0]), H @ np.array(HILT[1], float), None, EASY)
    W, h, _ = arm(b, "l", q)
    B = W @ SHEATH
    mouth = h + W @ np.array([0, .02, .1])
    return key(t, ease, at, hips, spine, chest, look, hand=mouth + B @ np.array([0, 0, -.09 - ahead]), blade=B[:, 2], sheath=HILT, **feet)


# 1: out of the scabbard, level, from his left to his right.
CLIPS["cut0"] = bake([
    drawn(0, "snap", (0, -.14, 0), (6, 24, 0), (6, 10), (8, 20), **WIDE_L),
    drawn(.05, "snap", (0, -.19, 0), (8, 30, 0), (8, 12), (10, 22), (0, 0), .04, **WIDE_L),
    key(.07, "line", (0, -.19, .09), (8, 8, 0), (8, 2), (8, 4), hand=(.12, 1.18, .5), blade=(.85, .02, .5), edge=(-.5, 0, .85), **WIDE_R),
    key(.088, "line", (0, -.2, .14), (8, -8, 0), (8, -6), (6, -14), hand=(-.2, 1.24, .62), blade=(-.15, .06, 1), edge=(-1, 0, 0), **WIDE_R),
    key(.108, "line", (0, -.2, .15), (8, -18, 0), (8, -12), (4, -30), hand=(-.56, 1.3, .36), blade=(-.95, .12, .2), edge=(-.3, 0, -1), **WIDE_R),
    key(.17, "snap", (0, -.18, .15), (8, -24, 0), (8, -14), (4, -38), hand=(-.62, 1.34, .12), blade=(-.72, .2, -.66), edge=(.6, 0, -.8), **WIDE_R),
    key(.32, "snap", (0, -.1, .06), (5, -16, 0), (5, -8), (4, -20), hand=(-.5, 1.1, .2), blade=(-.55, -.35, .5), **WIDE_R), REL(.6)])
# 2: back again, rising from low on his right to high on his left.
CLIPS["cut1"] = bake([
    key(0, "snap", (0, -.17, .1), (8, -26, 0), (6, -12), (4, -36), hand=(-.58, 1.16, .06), blade=(-.7, -.2, -.7), **WIDE_R),
    key(.05, "snap", (0, -.21, .05), (10, -30, 0), (8, -14), (6, -38), hand=(-.56, 1.0, .02), blade=(-.6, -.42, -.7), **WIDE_R),
    key(.07, "line", (0, -.19, .12), (8, -8, 0), (6, -4), (4, -10), hand=(-.42, 1.02, .46), blade=(-.7, -.3, .65), edge=(.6, .2, .75), **WIDE_L),
    key(.088, "line", (0, -.15, .16), (4, 8, 0), (2, 4), (0, 10), hand=(-.05, 1.24, .62), blade=(.1, .12, 1), edge=(.95, .3, 0), **WIDE_L),
    key(.108, "line", (0, -.12, .17), (2, 18, 0), (-2, 8), (-4, 26), hand=(.3, 1.5, .44), blade=(.82, .5, .3), edge=(.4, .3, -.85), **WIDE_L),
    key(.17, "snap", (0, -.1, .17), (0, 24, 0), (-4, 12), (-6, 34), hand=(.32, 1.62, .3), blade=(.72, .55, -.42), **WIDE_L),
    key(.32, "snap", (0, -.08, .08), (3, 12, 0), (2, 6), (2, 14), hand=(-.05, 1.3, .42), blade=(.4, .6, .5), **WIDE_L), REL(.6)])
# 3: from over his head straight down.
CLIPS["cut2"] = bake([
    key(0, "snap", (0, -.06, .06), (-2, 8, 0), (-6, 2), (-8, 6), hand=(.06, 1.72, .22), blade=(.4, .6, -.7), **WIDE_L),
    key(.05, "snap", (0, 0, .0), (-6, -4, 0), (-10, -4), (-14, -8), (6, 0), hand=(-.14, 1.9, .06), blade=(.1, .2, -1), r=(-.12, .12, .16, 20, 5), l=(.13, -.12, .02, 12, 20)),
    key(.07, "line", (0, -.08, .12), (4, -4, 0), (4, -2), (2, -6), hand=(-.12, 1.76, .46), blade=(0, .85, .5), edge=(0, -.4, 1), **WIDE_R),
    key(.088, "line", (0, -.22, .2), (14, -2, 0), (14, 0), (12, 0), hand=(-.06, 1.3, .68), blade=(.02, .05, 1), edge=(0, -1, 0), **WIDE_R),
    key(.108, "line", (0, -.3, .22), (20, 2, 0), (20, 4), (16, 6), (4, 0), hand=(.02, .86, .52), blade=(.12, -.62, .78), edge=(0, -.8, -.6), **WIDE_R),
    key(.17, "snap", (0, -.32, .22), (22, 6, 0), (22, 6), (18, 10), (4, 0), hand=(.1, .74, .4), blade=(.3, -.6, .55), **WIDE_R),
    key(.34, "snap", (0, -.15, .1), (10, 2, 0), (8, 2), (8, 2), hand=(-.15, .95, .42), blade=(.2, -.25, .9), **WIDE_R), REL(.62)])
# 4: up again, from low on his left across to high on his right.
CLIPS["cut3"] = bake([
    key(0, "snap", (0, -.29, .15), (20, 16, 0), (14, 8), (14, 20), hand=(.18, .76, .32), blade=(.6, -.5, .1), **WIDE_R),
    key(.05, "snap", (0, -.27, .08), (16, 26, 0), (12, 10), (12, 30), hand=(.22, .84, .2), blade=(.62, -.42, -.62), **WIDE_R),
    key(.07, "line", (0, -.18, .12), (8, 6, 0), (4, 2), (4, 4), hand=(.12, .98, .5), blade=(.62, -.3, .72), edge=(-.6, .5, .6), **WIDE_L),
    key(.088, "line", (0, -.1, .16), (0, -10, 0), (-4, -4), (-4, -12), hand=(-.2, 1.34, .6), blade=(-.2, .3, .93), edge=(-.7, .7, 0), **WIDE_L),
    key(.108, "line", (0, -.04, .16), (-4, -20, 0), (-8, -8), (-8, -28), hand=(-.5, 1.7, .32), blade=(-.68, .72, .1), edge=(-.5, .2, -.8), **WIDE_L),
    key(.17, "snap", (0, -.02, .15), (-6, -24, 0), (-10, -10), (-10, -34), hand=(-.52, 1.8, .14), blade=(-.5, .6, -.62), **WIDE_L),
    key(.32, "snap", (0, -.07, .08), (2, -12, 0), (0, -6), (0, -16), hand=(-.42, 1.36, .24), blade=(-.5, .6, .4), **WIDE_L), REL(.6)])
# 5: very low and wide, level, from his right to his left.
CLIPS["cut4"] = bake([
    key(0, "snap", (0, -.1, .1), (0, -24, 0), (0, -10), (0, -34), hand=(-.58, 1.5, .08), blade=(-.55, .3, -.78), **WIDE_L),
    key(.05, "snap", (0, -.26, .04), (14, -32, 0), (10, -14), (8, -42), hand=(-.58, 1.18, -.04), blade=(-.4, .05, -.92), **WIDE_L),
    key(.07, "line", (0, -.31, .16), (18, -8, 0), (12, -4), (8, -10), hand=(-.46, 1.02, .5), blade=(-.84, 0, .54), edge=(.5, 0, .85), l=(.2, -.5, .06, 30, 40), r=(-.18, .5, 0, 0, 10)),
    key(.088, "line", (0, -.33, .2), (18, 10, 0), (12, 6), (8, 12), hand=(-.02, 1.0, .72), blade=(.12, 0, 1), edge=(1, 0, 0), l=(.2, -.5, .06, 30, 40), r=(-.18, .5, 0, 0, 10)),
    key(.108, "line", (0, -.33, .2), (16, 24, 0), (10, 12), (6, 30), hand=(.36, 1.04, .46), blade=(.95, .02, .2), edge=(.2, 0, -1), l=(.2, -.5, .06, 30, 40), r=(-.18, .5, 0, 0, 10)),
    key(.17, "snap", (0, -.31, .2), (16, 30, 0), (10, 14), (6, 38), hand=(.36, 1.1, .3), blade=(.76, .1, -.62), l=(.2, -.5, .06, 30, 40), r=(-.18, .5, 0, 0, 10)),
    key(.34, "snap", (0, -.14, .1), (8, 10, 0), (6, 4), (4, 10), hand=(-.1, 1.12, .42), blade=(.5, 0, .8), **WIDE_R), REL(.62)])
# 6: the thrust: drawn back beside his cheek, then everything in one line.
CLIPS["cut5"] = bake([
    key(0, "snap", (0, -.24, .05), (8, 6, 0), (4, 0), (4, 0), hand=(-.12, 1.25, .3), blade=(.3, .05, .95), **WIDE_R),
    key(.05, "snap", (0, -.24, -.1), (4, -34, 0), (0, -16), (-2, -42), hand=(-.34, 1.42, -.14), blade=(.1, -.04, 1), edge=(0, -1, 0), r=(-.17, -.45, .02, 10, 50), l=(.13, .34, 0, 0, 0)),
    key(.066, "line", (0, -.25, .1), (10, -10, 0), (6, -4), (4, -10), hand=(-.25, 1.35, .42), blade=(.04, -.02, 1), edge=(0, -1, 0), l=(.16, -.46, .06, 30, 35), r=(-.13, .46, .03, -10, 5)),
    key(.084, "line", (0, -.27, .28), (16, 26, 0), (10, 12), (6, 34), hand=(-.06, 1.27, .96), blade=(0, 0, 1), edge=(0, -1, 0), off=((-30, 24, 0), (26, 0, 0)), l=(.17, -.52, .1, 38, 35), r=(-.1, .62, 0, 0, 5)),
    key(.15, "snap", (0, -.28, .3), (17, 29, 0), (10, 13), (6, 37), hand=(-.05, 1.26, .99), blade=(0, .01, 1), edge=(0, -1, 0), off=((-34, 26, 0), (24, 0, 0)), l=(.17, -.54, .1, 38, 35), r=(-.1, .62, 0, 0, 5)),
    key(.34, "snap", (0, -.14, .1), (8, 4, 0), (4, 2), (4, 4), hand=(-.2, 1.15, .42), blade=(.1, .1, 1), **WIDE_R), REL(.62)])
# 7: he rises for it, and brings it down with all his weight; then the blade is flicked clean to the side.
FINE = dict(l=(.2, -.56, .08, 34, 40), r=(-.14, .52, 0, 0, 8))
CLIPS["cut6"] = bake([
    key(0, "snap", (0, -.1, .06), (-2, -10, 0), (-4, -4), (-6, -14), hand=(-.3, 1.62, .2), blade=(-.3, .8, -.3), **WIDE_R),
    key(.05, "snap", (0, .05, .0), (-10, -20, 0), (-14, -8), (-16, -26), (10, 0), hand=(-.34, 1.95, -.04), blade=(-.15, .1, -1), l=(.1, -.06, .1, 40, 10), r=(-.12, .2, .32, 30, 5), off=((-20, 40, 0), (30, 0, 0))),
    key(.095, "line", (0, .09, .06), (-12, -24, 0), (-16, -10), (-18, -30), (10, 0), hand=(-.34, 1.98, -.08), blade=(-.1, -.1, -1), l=(.1, 0, .14, 45, 10), r=(-.12, .26, .36, 30, 5), off=((-28, 44, 0), (30, 0, 0))),
    key(.115, "line", (0, -.06, .18), (4, -10, 0), (2, -4), (0, -12), hand=(-.3, 1.82, .44), blade=(-.25, .8, .55), edge=(.3, -.4, .9), **FINE),
    key(.13, "line", (0, -.24, .26), (18, 4, 0), (16, 4), (12, 6), hand=(-.12, 1.28, .74), blade=(-.02, .0, 1), edge=(.3, -1, 0), **FINE),
    key(.15, "line", (0, -.38, .28), (26, 16, 0), (24, 10), (18, 20), (6, 0), hand=(.16, .78, .52), blade=(.4, -.55, .7), edge=(.3, -.7, -.6), **FINE),
    key(.24, "snap", (0, -.42, .28), (28, 24, 0), (26, 12), (20, 28), (6, 0), hand=(.28, .68, .3), blade=(.72, -.36, -.3), **FINE),
    key(.36, "line", (0, -.4, .27), (26, 24, 0), (24, 12), (18, 27), (4, 0), hand=(.28, .7, .28), blade=(.7, -.34, -.36), **FINE),
    key(.46, "in", (0, -.2, .16), (8, -14, 0), (6, -8), (4, -20), hand=(-.56, 1.02, .26), blade=(-.7, -.5, .35), edge=(-.5, -.4, -.5), **WIDE_R),
    key(.6, "snap", (0, -.15, .1), (6, -18, 0), (4, -10), (2, -24), hand=(-.58, 1.0, .18), blade=(-.68, -.58, .1), **WIDE_R), REL(.95)])
# The button held: blade in the scabbard, lower and lower, and everything in him trembles.
CLIPS["charge"] = bake([
    drawn(0, "snap", (0, -.16, 0), (10, 16, 0), (8, 8), (8, 16), **LOW),
    drawn(.14, "snap", (0, -.3, .0), (20, 30, 0), (14, 10), (12, 20), (4, 0), **LOW),
    drawn(.5, "line", (0, -.37, -.05), (24, 36, 0), (17, 12), (14, 24), (6, 0), .03, **LOW)])
_still = CLIPS["charge"][-1]
for _n in range(1, 24):
    _p = {j: np.array(v, float) for j, v in _still[1].items()}
    _s = 1 if _n % 2 else -1
    for _j, _v in {"spine": (.5, .3, .5), "chest": (.5, -.5, -.4), "head": (-.6, .3, .2), "arm_r": (.9, .4, 0), "arm_l": (-.5, .4, 0)}.items(): _p[_j] += np.array(_v) * _s * (1 + .3 * np.sin(_n * 2.1))
    CLIPS["charge"].append((.5 + _n * .034, _p, "line"))
# And home with it, when he is done: back along the scabbard, in, and a push at the end. Only the upper body, so he can walk meanwhile.
EASE = dict(l=(.13, .08, 0, 0, 15), r=(-.13, -.06, 0, 0, 20))
NEAR.clear()
HOME = bake([
    key(0, "snap", (0, -.015, 0), (0, -8, 0), (2, -3), (0, -4), hand=(-.34, 1.0, .3), blade=(-.3, -.5, .8), **EASE),
    key(.1, "snap", (0, -.015, 0), (0, -8, 0), (3, 2), (4, 8), (10, 10), hand=(-.02, 1.24, .46), blade=(.55, .5, .6), **EASE),
    drawn(.24, "line", (0, -.015, 0), (0, -8, 0), (4, 6), (6, 14), (14, 16), .32, **EASE),
    drawn(.48, "line", (0, -.015, 0), (0, -8, 0), (4, 4), (4, 8), (12, 10), .03, **EASE), drawn(.52, "line", (0, -.015, 0), (0, -8, 0), (3, 3), (2, 5), (4, 4), 0, **EASE), REL(.8)])
CLIPS["home"] = [(t, {j: v for j, v in p.items() if j[:3] not in ("hip", "leg", "shi", "foo")}, e) for t, p, e in HOME]
# The upward cut: shoots forward in that pose, draws from the hip, and goes up after the blade.
UP = dict(r=(-.12, .3, .42, 35, 5), l=(.1, -.16, .0, 58, 10))
CLIPS["rise"] = bake([
    drawn(0, "snap", (0, -.37, .0), (24, 36, 0), (17, 12), (14, 24), (6, 0), .02, **LOW),
    drawn(.11, "line", (0, -.39, .16), (30, 34, 0), (20, 12), (14, 22), (8, 0), .1, r=(-.14, .62, 0, 0, 5), l=(.2, -.52, .12, 42, 40)),
    key(.145, "line", (0, -.34, .2), (22, 12, 0), (14, 4), (10, 8), hand=(.1, .8, .52), blade=(.6, -.52, .6), edge=(-.5, .3, .8), r=(-.14, .6, 0, 0, 5), l=(.2, -.5, .1, 40, 40)),
    key(.168, "line", (0, -.18, .22), (8, -6, 0), (4, -2), (2, -8), hand=(-.12, 1.1, .68), blade=(.06, -.05, 1), edge=(0, 1, 0), r=(-.13, .5, .04, 10, 5), l=(.18, -.36, .1, 45, 30)),
    key(.19, "line", (0, 0, .16), (-8, -16, 0), (-10, -6), (-10, -18), (-6, 0), hand=(-.3, 1.72, .5), blade=(-.14, .9, .42), edge=(0, .3, -1), r=(-.12, .36, .24, 25, 5), l=(.14, -.26, .06, 55, 15)),
    key(.215, "line", (0, .06, .08), (-14, -24, 0), (-14, -8), (-16, -26), (-10, 0), hand=(-.34, 2.02, .12), blade=(-.2, .72, -.66), edge=(0, -.6, -.8), **UP),
    key(.3, "snap", (0, .07, .05), (-16, -30, 0), (-16, -10), (-18, -32), (-12, 0), hand=(-.38, 2.02, -.02), blade=(-.26, .5, -.82), r=(-.12, .28, .5, 30, 5), l=(.1, -.24, .0, 60, 10)),
    key(.56, "line", (0, .05, .03), (-8, -22, 0), (-10, -8), (-12, -26), (-4, 0), hand=(-.44, 1.9, .0), blade=(-.36, .55, -.75), r=(-.13, .2, .44, 32, 5), l=(.1, -.2, .03, 55, 10)),
    key(.8, "snap", (0, 0, .02), (2, -8, 0), (0, -4), (0, -12), hand=(-.48, 1.2, .16), blade=(-.5, -.3, .5), r=(-.13, .1, .2, 25, 5), l=(.11, -.14, .04, 40, 10)), REL(1.05)])

for n, (a, b) in {"cut0": (.05, .135), "cut1": (.05, .13), "cut2": (.05, .125), "cut3": (.05, .13), "cut4": (.05, .135), "cut6": (.095, .18), "rise": (.115, .24)}.items():
    WAYS[n] = sweep(CLIPS[n], a, b)

num = lambda x: ("%.3f" % x).rstrip("0").rstrip(".").replace("-0.", "-0.") or "0"
vec = lambda v, f=num: "[" + ", ".join(f(x) for x in v) + "]"
lines = ["extends RefCounted", "## Vergil's sword moves and the ways his blade takes in them (root, point, root, point ..., model axes). Written by tools/import/vergil_moves.py: change them there.", "", "const CLIPS := {"]
deg = lambda x: ("%.1f" % x).replace("-0.0", "0.0")
for n, c in CLIPS.items():
    lines.append('\t"%s": [' % n)
    for t, p, e in c:
        lines.append("\t\t[%s, {%s}, \"%s\"]," % (num(t), ", ".join('"%s": %s' % (j, vec(v, num if j in ("hips_at", "fist_l", "fist_r") else deg)) for j, v in p.items()), e))
    lines.append("\t],")
lines += ["}", "", "const WAYS := {"]
for n, w in WAYS.items():
    lines.append('\t"%s": [%s],' % (n, ", ".join(num(x) for p in w for x in p)))
lines += ["}", ""]
open("src/roster/parts/vergil_moves.gd", "w", encoding="utf-8", newline="\r\n").write("\n".join(lines))
print("written", {n: len(c) for n, c in CLIPS.items()})
