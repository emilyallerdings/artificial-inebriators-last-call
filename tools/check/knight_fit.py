"""Looks for the pose of the Roaring Knight that covers a sprite best. Start knight_fit.tscn first (it draws), then:
  python tools/check/knight_fit.py sheet.png boxes.json frames.json out.json [idle,point] [rounds] [port]
boxes.json: {"ppm": 31, "frames": {name: [x, y, w, h]}}, the red box of each sprite on the sheet. frames.json: where to begin, as in
knight_frames.gd. It keeps to poses near that one: a silhouette alone doesn't say what is in front."""
import json, math, socket, sys, time
import numpy as np
from PIL import Image

sheet, boxes, begin, out = sys.argv[1:5]
only = sys.argv[5].split(",") if len(sys.argv) > 5 and sys.argv[5] != "all" else None
ROUNDS = int(sys.argv[6]) if len(sys.argv) > 6 else 220
SIDE, TILE = 6, 160
N = SIDE * SIDE
rng = np.random.default_rng(3)
B = json.load(open(boxes))
F = json.load(open(begin))
sh = np.array(Image.open(sheet).convert("RGBA")).astype(int)
io = socket.create_connection(("127.0.0.1", int(sys.argv[7]) if len(sys.argv) > 7 else 7788))
io.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)


def draw(fs):
    io.sendall((json.dumps(fs) + "\n").encode())
    want, got = (SIDE * TILE) ** 2, bytearray()
    while len(got) < want:
        got += io.recv(1 << 20)
    a = np.frombuffer(bytes(got), np.uint8).reshape(SIDE, TILE, SIDE, TILE).transpose(0, 2, 1, 3).reshape(N, TILE, TILE)
    return a[:len(fs)].astype(np.float32)


def soft(m):  # A little blurred: a miss by one pixel is nearly a hit.
    for ax in (-1, -2):
        m = 0.5 * m + 0.25 * (np.roll(m, 1, ax) + np.roll(m, -1, ax))
    return m


def layers(solid, white):
    return np.stack([soft(solid), soft(solid * (1 - white))], -3)


def sprite(n):
    x, y, w, h = B["frames"][n]
    a = sh[y + 1:y + h - 1, x + 1:x + w - 1]
    red = (a[..., 0] > 150) & (a[..., 1] < 60)
    m = (a[..., 3] > 40) & ~red
    ys, xs = np.nonzero(m)
    big, wh = np.zeros((TILE, TILE), np.float32), np.zeros((TILE, TILE), np.float32)
    ys2, xs2 = ys - (ys.min() + ys.max()) // 2 + TILE // 2, xs - (xs.min() + xs.max()) // 2 + TILE // 2
    big[ys2, xs2] = 1
    wh[ys2, xs2] = a[ys, xs, 0] > 128
    return layers(big, wh)


def score(pics, goal_f, goal, weights):
    solid = (np.abs(pics - 128) > 24).astype(np.float32)
    white = np.clip((pics - 128) / 110, 0, 1)
    l = layers(solid, white)
    f = np.fft.rfft2(l)
    both = np.fft.irfft2(f * goal_f[None], (TILE, TILE))  # Wherever it fits best.
    a, g = l.sum((-1, -2)), goal.sum((-1, -2))
    # Shared over all there is, for blurred pictures by their product.
    dot = both
    aa, gg = (l * l).sum((-1, -2)), (goal * goal).sum((-1, -2))
    iou = dot / (aa[..., None, None] + gg[None, :, None, None] - dot)
    s = np.tensordot(iou.transpose(0, 2, 3, 1), weights, 1)
    return s.reshape(len(pics), -1).max(1)


TRUNK = ["hips", "spine", "chest", "head"]
LIMBS = ["arm_l", "fore_l", "blade", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]
BIG = ["arm_l", "arm_r", "leg_l", "leg_r", "head", "blade"]


def pack(f):
    v = [q for j in TRUNK for q in f[j]] + [q for j in LIMBS for q in f.get(j, [0, 0])]
    return np.array(v + [f.get("big", {}).get(b, 1.0) * 100 for b in BIG], float)


def same(v):  # Both sides alike, for frames with "even": the trunk straight, his right the mirror of his left.
    v = v.copy()
    v[[1, 2, 4, 5, 7, 8, 10, 11]] = 0
    v[18:22] = v[12:16] * [1, -1, 1, -1]  # arm and forearm
    v[26:30] = v[22:26] * [1, -1, 1, -1]  # leg and shin
    v[31], v[33] = v[30], v[32]
    return v


def unpack(v, f):
    if f.get("even"):
        v = same(v)
    if f.get("straight"):
        v = v.copy()
        v[[1, 2, 4, 5, 7, 8, 10, 11]] = 0
    out = {k: f[k] for k in f if k not in TRUNK + LIMBS + ["big"]}
    r = [round(float(q), 1) for q in v]
    for i, j in enumerate(TRUNK):
        out[j] = r[i * 3:i * 3 + 3]
    for i, j in enumerate(LIMBS):
        if j != "blade" or f.get("sword", True):
            out[j] = r[12 + i * 2:14 + i * 2]
    out["big"] = {b: round(float(v[30 + i]) / 100, 3) for i, b in enumerate(BIG)}
    return out


# How far each may go before it costs: turns of the trunk, limbs in the picture, limbs out of it, sizes.
ROOM = np.array([22, 22, 14] * 3 + [30, 35, 25] + [38, 26] * 9 + [22, 22, 20, 20, 16, 18], float)
STEP = np.array([6, 6, 5] * 3 + [8, 8, 6] + [12, 7] * 9 + [6] * 6, float)
LOW = np.array([-200.0] * 30 + [75, 75, 75, 75, 90, 60])
HIGH = np.array([400.0] * 30 + [175, 175, 150, 150, 175, 130])

try:
    done = json.load(open(out))
except FileNotFoundError:
    done = {}
for n, f in F.items():
    if n not in B["frames"] or (only and n not in only):
        continue
    t0 = time.time()
    goal = sprite(n)
    goal_f = np.conj(np.fft.rfft2(goal))
    w = np.array([0.7, 0.3])
    f = dict(f, sword=f.get("sword", True))
    v0 = pack(f)
    armed = f["sword"]

    def rate(vs):
        s = score(draw([unpack(v, f) for v in vs]), goal_f, goal, w)
        far = np.array([(np.maximum(np.abs(v - v0) / ROOM - 0.5, 0) ** 2).sum() for v in vs])
        return s - 0.006 * far, s
    best = [(v0, *[q[0] for q in rate([v0])])]
    first = best[0][2]
    for r in range(ROUNDS):
        heat = 1.0 * (1 - r / ROUNDS) ** 1.2 + 0.08
        tries = []
        for k in range(N):
            a = best[rng.integers(len(best))][0].copy()
            if k % 6 == 0 and len(best) > 1:
                b = best[rng.integers(len(best))][0]
                a = np.where(rng.random(len(a)) < 0.5, a, b)
            hit = rng.random(len(a)) < rng.choice([0.05, 0.12, 0.3])
            hit[rng.integers(len(a))] = True
            a = np.clip(a + hit * rng.normal(0, 1, len(a)) * STEP * heat * 1.6, LOW, HIGH)
            tries.append(a)
        total, plain = rate(tries)
        best = sorted(best + list(zip(tries, total, plain)), key=lambda t: -t[1])[:5]
    g = unpack(best[0][0], f)
    if g.pop("sword"):
        pass
    done[n] = g
    print("%-8s %.3f -> %.3f  (%.0f s)" % (n, first, best[0][2], time.time() - t0), flush=True)
    json.dump(done, open(out, "w"), indent=1)
