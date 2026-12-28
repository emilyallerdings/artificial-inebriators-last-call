"""Gorilla World in the Cincinnati Zoo from public data, for src/maps/gorilla_world.gd. One metre is one metre; x east, z south, 0/0 is 39.1447862 N 84.5102258 W; height 0 is the bottom of the moat.
  blender -b --factory-startup -P fit_gorilla_world.py -- <folder with the downloads> <game>/assets/maps/gorilla_world [debug.png]
The folder holds (README.md says from where): dem.tif (heights) and osm.json (OpenStreetMap).
Out: ground.png (red mulch and bare earth, green worn rock, blue paths, alpha: 255 minus asphalt), park.json (heights, trees, shrubs, buildings)."""
import bpy, sys, json, math, random
import numpy as np

args = sys.argv[sys.argv.index('--') + 1:]
src, out = args[0], args[1]
LA, LO = 39.1447862, -84.5102258
MX, MZ = 111320 * math.cos(math.radians(LA)), 111030
rnd = random.Random(4)
def seg(p, a, b):
    d = (b[0] - a[0], b[1] - a[1]); l = d[0] ** 2 + d[1] ** 2
    t = max(0, min(1, ((p[0] - a[0]) * d[0] + (p[1] - a[1]) * d[1]) / l)) if l else 0
    return math.hypot(p[0] - a[0] - d[0] * t, p[1] - a[1] - d[1] * t), t
def along(p, line):
    """How far from a line, and the way across it."""
    best = min((seg(p, a, b) + (i,) for i, (a, b) in enumerate(zip(line, line[1:]))), key=lambda e: e[0])
    a, b = line[best[2]], line[best[2] + 1]
    return best[0], best[2] + best[1], (a[0] + (b[0] - a[0]) * best[1], a[1] + (b[1] - a[1]) * best[1])
def inside(p, poly):
    r = False
    for i in range(len(poly)):
        (a, b), (c, d) = poly[i], poly[i - 1]
        if (b > p[1]) != (d > p[1]) and p[0] < (c - a) * (p[1] - b) / (d - b) + a: r = not r
    return r

# --- Heights -----------------------------------------------------------------------------------------------------------
im = bpy.data.images.load(src + '/dem.tif'); im.colorspace_settings.name = 'Non-Color'
w, h = im.size; dem = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, 0]
BW, BN, BE, BS = -84.5118, 39.1460, -84.5086, 39.1436  # The box it was asked for in.
BASE = 209.65
def high(x, z):
    u = (LO + x / MX - BW) / (BE - BW) * w - .5; v = (BN - (LA - z / MZ)) / (BN - BS) * h - .5
    u, v = min(max(u, 0), w - 2), min(max(v, 0), h - 2); i, j = int(u), int(v); a, b = u - i, v - j
    return float((dem[j, i] * (1 - a) + dem[j, i + 1] * a) * (1 - b) + (dem[j + 1, i] * (1 - a) + dem[j + 1, i + 1] * a) * b) - BASE
# The moat, as the heights have it, but with a level bottom and steep sides.
MOAT = [(10.4, .8), (10.8, 3.5), (12, 7), (14, 10.2), (16.6, 13), (19.6, 15.9), (22.6, 18.9), (25.6, 21.9), (28.5, 24.9), (31, 28), (31.8, 30.2)]
# Ways up out of it to the hill, one at either end: x, z, height.
RAMPS = [[(12.4, 8.2, 0), (9, 9.6, 1.9), (5.2, 11.6, 4.1), (2.6, 11.6, 4.75)], [(29.6, 28, 0), (26.6, 30.6, 1.9), (22.6, 30.3, 4.1), (19.6, 28.4, 4.75)]]
STREAM = [(7.2, 18.2), (10.4, 16.8), (12.7, 14.6), (14.2, 12.6)]
U, V = (.713, -.701), (.701, .713); A = (-17.7, -7.9)  # The house: a corner, along it, across it.
def house(x, z): d = (x - A[0], z - A[1]); return d[0] * U[0] + d[1] * U[1], d[0] * V[0] + d[1] * V[1]
def step(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def ground(x, z):
    y = high(x, z)
    d, t, at = along((x, z), MOAT)
    if d < 6:
        # What the land beside the moat would be without it.
        k = 5.0 / max(d, .01); px, pz = at[0] + (x - at[0]) * max(k, 1), at[1] + (z - at[1]) * max(k, 1)
        top = min(max(high(px, pz), 4.4), 5.2)
        y = top + (y - top) * step((d - 4) / 2) if d > 3.1 else top * step((d - 2.1) / 1.0)
    for r in RAMPS:
        best = min((seg((x, z), a, b) + (a, b) for a, b in zip(r, r[1:])), key=lambda e: e[0])
        if best[0] < 3.2:
            want = best[2][2] + (best[3][2] - best[2][2]) * best[1]
            if d < 2.1: want = min(want, y if d < 1.6 else want)
            y += (want - y) * step((3.2 - best[0]) / 1.5)
    if d < 1.7: y = 0
    d, t, at = along((x, z), STREAM)
    if d < 1.6: y -= .4 * step((1.6 - d) / .9)
    u, v = house(x, z)
    o = max(-u - 1, u - 29, -v - 1, v - 15.5, 0)
    if o < 3: y += (4.4 - y) * step((3 - o) / 2.4)
    o = math.hypot(x - 7, z + 1.5) - 4  # The yard before the way in.
    if o < 2.5 and along((x, z), MOAT)[0] > 3: y += (4.4 - y) * step((2.5 - o) / 2.5)
    return y
STEP = 1.0; X0, Z0, X1, Z1 = -70, -80, 105, 85
NX, NZ = int(X1 - X0) + 1, int(Z1 - Z0) + 1
heights = [round(ground(X0 + i, Z0 + k), 2) for k in range(NZ) for i in range(NX)]

# --- What the map says --------------------------------------------------------------------------------------------------
osm = json.load(open(src + '/osm.json', encoding='utf-8'))['elements']
ways = {e['id']: (e.get('tags') or {}, [((p['lon'] - LO) * MX, -(p['lat'] - LA) * MZ) for p in e['geometry'] if p]) for e in osm if e['type'] == 'way'}
Q = .2; GX0, GZ0, GX1, GZ1 = X0, Z0, X1, Z1
W, H = int((GX1 - GX0) / Q), int((GZ1 - GZ0) / Q)
PX, PZ = np.meshgrid(GX0 + (np.arange(W) + .5) * Q, GZ0 + (np.arange(H) + .5) * Q)
def stroke(line, wide, soft=.4):
    m = np.zeros((H, W), np.float32)
    for a, b in zip(line, line[1:]):
        dx, dz = b[0] - a[0], b[1] - a[1]; l = dx * dx + dz * dz or 1
        t = np.clip(((PX - a[0]) * dx + (PZ - a[1]) * dz) / l, 0, 1)
        m = np.maximum(m, np.clip((wide / 2 - np.hypot(PX - a[0] - dx * t, PZ - a[1] - dz * t)) / soft + .5, 0, 1))
    return m
def fill(poly):
    r = np.zeros((H, W), bool)
    for i in range(len(poly)):
        (a, b), (c, d) = poly[i], poly[i - 1]
        if b != d: r ^= ((b > PZ) != (d > PZ)) & (PX < (c - a) * (PZ - b) / (d - b) + a)
    return r.astype(np.float32)
def disc(x, z, r): return np.clip((r - np.hypot(PX - x, PZ - z)) / .4 + .5, 0, 1).astype(np.float32)
def shifted(line, by):
    o = []
    for i, p in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]; l = math.dist(a, b) or 1
        o.append((p[0] - (b[1] - a[1]) / l * by, p[1] + (b[0] - a[0]) / l * by))
    return o
kerb = [p for p in ways[954111371][1]][:28]
WIDE = shifted(kerb, 2.8)  # The zoo's main way, on the far side of the kerb.
if WIDE[10][1] > kerb[10][1]: WIDE = shifted(kerb, -2.8)
LOOP, BY_MOAT, DOOR = ways[890853530][1], ways[954728062][1], ways[954111373][1]
pave = np.maximum.reduce([stroke(WIDE, 6.2), stroke(LOOP, 3.6), stroke(BY_MOAT, 3.0), stroke(DOOR, 3.0), disc(7.6, -3.0, 4.6), disc(26.8, 12.6, 3.6), stroke([(24, 9.8), (28.5, 14.4)], 5.0)])
tar = np.maximum.reduce([stroke(ways[i][1], 9.0 if i == 96687785 else 6.0) for i in (96687785, 747170882, 618252871)] + [stroke([(-52, -22), (-30, 8), (-18, 26)], 17)])
HILL = ways[890853532][1]
hill = fill(HILL)
wet = stroke(MOAT, 4.4)
rock = np.maximum(wet, stroke(STREAM, 2.4))
for x, z, r in ((8.5, 21.5, 2.6), (13.2, 19, 1.8), (19.5, 24.5, 2.4), (4, 14.5, 1.7), (23, 27, 1.6)): rock = np.maximum(rock, disc(x, z, r))
noise = np.random.default_rng(2)
coarse = noise.random((H // 14 + 2, W // 14 + 2)).astype(np.float32)
gx, gz = np.arange(W) / 14, np.arange(H) / 14; i, k = gx.astype(int), gz.astype(int); fx, fz = gx - i, (gz - k)[:, None]
lump = (coarse[k][:, i] * (1 - fx) + coarse[k][:, i + 1] * fx) * (1 - fz) + (coarse[k + 1][:, i] * (1 - fx) + coarse[k + 1][:, i + 1] * fx) * fz
earth = hill * np.clip((lump - .5) * 3, 0, .85)
for r in RAMPS: earth = np.maximum(earth, stroke([p[:2] for p in r], 2.4, 1.2) * .9)
pave *= 1 - np.minimum(np.maximum(tar, wet), 1); earth *= 1 - pave; rock *= 1 - pave
img = np.stack([earth, rock, pave, 1 - tar], 2)
im = bpy.data.images.new('g', W, H, alpha=True); im.colorspace_settings.name = 'Non-Color'; im.alpha_mode = 'CHANNEL_PACKED'
im.pixels = np.clip(img, 0, 1).astype(np.float32)[::-1].ravel(); im.filepath_raw = out + '/ground.png'; im.file_format = 'PNG'; im.save()

# --- Plants: the zoo is a wood, everywhere but on ways, houses and the hill -------------------------------------------------
PLAY = [(-19.5, -8), (.8, -28.8), (14, -31), (61, .5), (62.5, 22), (54, 34), (40, 38.5), (20, 38.5), (-6.5, 9.6), (-10, 4)]
blocks = [l for i, (t, l) in ways.items() if ('building' in t or i == 328683078) and len(l) > 3 and i != 890853529]
at = lambda m, x, z: float(m[min(H - 1, max(0, int((z - GZ0) / Q))), min(W - 1, max(0, int((x - GX0) / Q)))])
def free(x, z, room):
    if at(tar, x, z) > .1 or any(at(pave, x + a * room, z + b * room) > .2 for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))): return False
    if along((x, z), MOAT)[0] < 2.6 + room or along((x, z), STREAM)[0] < 1 + room: return False
    if any(min(seg((x, z), a, b)[0] for a, b in zip(r, r[1:])) < 1 + room for r in RAMPS): return False
    u, v = house(x, z)
    if -room - .8 < u < 28.8 + room and -room - .8 < v < 15.5 + room: return False
    if math.hypot(x - 3.2, z + 4.4) < 5 + room or math.hypot(x - 16.8, z + 6.4) < 1.6 + room or seg((x, z), (6.8, -7.4), (12, -8.6))[0] < room or seg((x, z), (25.5, 12), (16, 21.3))[0] < .8 + room: return False
    return not any(inside((x, z), b) or min(seg((x, z), p, q)[0] for p, q in zip(b, b[1:])) < room for b in blocks if abs(b[0][0] - x) < 80 and abs(b[0][1] - z) < 80)
trees = []
def tree(x, z, tall, mine):
    trees.append([round(x, 1), round(z, 1), round(tall, 1), round(rnd.random() * .5, 2), mine])
for x, z, tall in ((-1.2, 9.4, 9), (6.2, 15, 10.5), (14.2, 23.4, 9.5), (17.8, 32.6, 11), (24.6, 26, 8.5), (12, 11.8, 7.5) if False else (1.6, 14.4, 8)): tree(x, z, tall, 1)
for _ in range(9000):
    x, z = rnd.uniform(X0 + 3, X1 - 3), rnd.uniform(Z0 + 3, Z1 - 3)
    mine = inside((x, z), PLAY)
    if inside((x, z), HILL) or not free(x, z, 1.1 if mine else 1.6): continue
    if any(math.hypot(x - t[0], z - t[1]) < (4.9 if mine else 5.6) for t in trees): continue
    tree(x, z, rnd.uniform(8.5, 13.5), 1 if mine else 0)
shrubs = []
def shrub(x, z, r):
    if all(math.hypot(x - s[0], z - s[1]) > (r + s[2]) * .62 for s in shrubs): shrubs.append([round(x, 1), round(z, 1), round(r, 2)])
for _ in range(5200):
    x, z = rnd.uniform(-24, 66), rnd.uniform(-36, 44)
    if not free(x, z, .7): continue
    if inside((x, z), HILL):
        if rnd.random() < .035: shrub(x, z, rnd.uniform(.5, .9))
    elif rnd.random() < .5: shrub(x, z, rnd.uniform(.6, 1.35))
buildings = []
for i, (t, l) in ways.items():
    if l and l[0] == l[-1] and ('building' in t or i == 328683078) and i not in (890853529, 890853533, 1047003705):
        x, z = np.mean(l[:-1], 0)
        if not (-60 < x < 95 and -78 < z < 80): continue
        l = l[:-1]
        if sum(l[k - 1][0] * l[k][1] - l[k][0] * l[k - 1][1] for k in range(len(l))) < 0: l.reverse()
        buildings.append({'line': [[round(a, 1), round(b, 1)] for a, b in l], 'tall': 7.5 if i == 24314014 else 5.2 if i == 328683078 else 3.2 if i in (83587970, 432515589) else 4.6, 'tone': rnd.random()})
json.dump({'step': STEP, 'corner': [X0, Z0], 'count': [NX, NZ], 'heights': heights, 'picture': [GX0, GZ0, GX1, GZ1], 'trees': trees, 'shrubs': shrubs, 'buildings': buildings, 'moat': MOAT, 'stream': STREAM,
    'hill': [[round(a, 1), round(b, 1)] for a, b in HILL]}, open(out + '/park.json', 'w'), separators=(',', ':'))
print('OUT', len(trees), 'trees,', sum(t[4] for t in trees), 'inside,', len(shrubs), 'shrubs,', len(buildings), 'buildings, heights', min(heights), max(heights), W, H)

if len(args) > 2:
    hh = np.array(heights).reshape(NZ, NX); d = np.zeros((H, W, 4), np.float32); d[..., 3] = 1
    s = hh[np.clip(((PZ - Z0)).astype(int), 0, NZ - 1), np.clip((PX - X0).astype(int), 0, NX - 1)]
    d[..., :3] = (np.array([.35, .5, .25]) * np.clip(.35 + s / 8, .2, 1.3)[..., None])
    for m, c in ((earth, (.55, .4, .28)), (rock, (.5, .5, .55)), (pave, (.85, .8, .7)), (tar, (.25, .25, .27))): d[..., :3] = d[..., :3] * (1 - m[..., None] * .8) + np.array(c) * m[..., None] * .8 * np.clip(.4 + s / 8, .3, 1.2)[..., None]
    for b in buildings: d[fill(b['line']) > 0, :3] = (.8, .5, .4)
    for l, c in ((PLAY + PLAY[:1], (1, 0, 0)), (HILL, (1, 1, 0)), ([(A[0] + U[0] * u + V[0] * v, A[1] + U[1] * u + V[1] * v) for u, v in ((0, 0), (28, 0), (28, 14), (0, 14), (0, 0))], (0, 1, 1))): m = stroke(l, .5); d[m > .3, :3] = c
    for t in trees: d[np.hypot(PX - t[0], PZ - t[1]) < .7, :3] = (0, .2, 0)
    for t in shrubs: d[np.hypot(PX - t[0], PZ - t[1]) < t[2] * .5, :3] = (.6, .9, .2)
    k0, k1, i0, i1 = int((-45 - GZ0) / Q), int((50 - GZ0) / Q), int((-35 - GX0) / Q), int((75 - GX0) / Q)
    o = d[k0:k1, i0:i1].repeat(2, 0).repeat(2, 1); im = bpy.data.images.new('d', o.shape[1], o.shape[0]); im.pixels = o[::-1].ravel(); im.filepath_raw = args[2]; im.file_format = 'PNG'; im.save()
