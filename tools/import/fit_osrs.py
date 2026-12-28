"""Turns a dump of a part of RuneScape (tools/import/osrs, see its README) into pieces for osrs_bake.gd.
  blender -b --factory-startup -P tools/import/fit_osrs.py -- <dump folder> <folder for the pieces> [wilderness | lumbridge]
Nothing is redrawn or left out: every tile and object keeps its shape, its colours and the light painted on it. What repeats is stored once,
with the bend that the game gives plants and stones to follow the ground taken out again; the shader (gielinor.gdshader) puts it back.
Only what people bump into is simplified: hulls for things, trunks for trees, and doors stand open."""
import sys, json, collections, zlib
import numpy as np
import bmesh

SRC, OUT, AREA = (sys.argv[sys.argv.index("--") + 1:] + ["wilderness"])[:3]
U = 1.2                         # Metres to a tile.
WILD = AREA == "wilderness"
# at: the tile that lies in the middle. n: tiles along a side of the dump. play: where people can be, x and y from and to; what lies round it is
# only seen.
SET = {
    "wilderness": {"at": (272.0, 214.0), "n": 576, "play": (64, 67, 512, 512)},  # The crossroads by the Graveyard of Shadows.
    # Before the castle's gate. The outline is the line the owner drew on a picture of the world map, corner by corner.
    "lumbridge": {"at": (164.0, 147.0), "n": 320, "play": (58, 115, 197, 246), "outline": [(194.2, 182.0), (194.0, 201.2), (196.8, 209.5),
        (196.9, 216.9), (195.1, 222.1), (190.3, 227.1), (172.2, 227.2), (169.5, 229.2), (167.0, 234.1), (161.3, 235.9), (137.7, 236.9), (126.5, 235.0),
        (105.4, 242.9), (64.7, 245.3), (61.4, 243.2), (58.0, 230.3), (58.1, 212.7), (64.4, 182.0), (71.2, 147.1), (72.5, 142.4), (74.6, 140.3),
        (109.7, 127.3), (152.6, 121.8), (171.3, 115.1), (184.3, 118.4), (194.6, 131.1), (194.0, 139.3), (196.0, 154.1), (194.0, 170.2)]},
}[AREA]
AT = np.array([SET["at"][0], 0.0, -SET["at"][1]])
N, PLAY = SET["n"], SET["play"]
LID = 60.0 if WILD else 45.0
WADE = 0.45 / U * 128  # How deep people stand in water where it isn't the sea.


def inside(x, y, more=0):
    return PLAY[0] - more <= x < PLAY[2] + more and PLAY[1] - more <= y < PLAY[3] + more and (more > 5 or NEAR[more][x, y])


NEAR = {}  # Where people get to, and so many tiles more, see below.
LAVA = set(range(14416, 14436))
# What moves; needs moves_<object>.tsv from osrs/Moves.java in the dump. The runes of the Fountain of Rune and smoke over lava; the windmill's sails, their
# axle, the shaft and the millstones, and the four parts of the watermill's wheel.
MOVING = {26783, 11852} if WILD else {1779, 5626, 1784, 1778, 5589, 5590, 5591, 5594}
AIRY = {26783, 11852, 1779}  # Those of them that nobody bumps into.
TREES = ("Tree", "Dead tree", "Evergreen tree", "Oak tree", "Yew tree", "Magic tree", "Young tree", "Hollow tree")
F = np.dtype([("p", "<i4", (3, 3)), ("c", "<u2", 3), ("t", "<i2"), ("a", "<i4"), ("uv", "<f4", (3, 2)), ("z", "<i4")])
f = np.memmap(SRC + "/faces.bin", F, mode="r")
P, COL, TEX, ALP, UV = (np.array(f[k]) for k in ("p", "c", "t", "a", "uv"))
D = {int(l.split("\t")[0]): l.rstrip("\n").split("\t") for l in open(SRC + "/objects.tsv", encoding="cp1252")}
E = [l.rstrip("\n").split("\t") for l in open(SRC + "/ents.tsv")]
pal = np.array([int(x) for x in open(SRC + "/palette.txt")])
RGB = np.stack([pal >> 16 & 255, pal >> 8 & 255, pal & 255], 1).astype(np.float32) / 255
T = np.loadtxt(SRC + "/tiles.tsv", dtype=np.int64, delimiter="\t")
H = np.zeros((4, N + 1, N + 1), np.int64)
H[T[:, 0], T[:, 1], T[:, 2]] = T[:, 3]
H[:, N] = H[:, N - 1]
H[:, :, N] = H[:, :, N - 1]


def gh(z, x, y):
    i, j, a, b, h = np.clip(x >> 7, 0, N - 1), np.clip(y >> 7, 0, N - 1), x & 127, y & 127, H[z]
    lo = (h[i, j] * (128 - a) + h[i + 1, j] * a) >> 7
    hi = (h[i, j + 1] * (128 - a) + h[i + 1, j + 1] * a) >> 7
    return (lo * (128 - b) + hi * b) >> 7


def world(q):
    """From the game's units (y down, z north) to metres in ours."""
    return (q * np.array([1, -1, -1]) / 128.0 - AT) * U


data = open(OUT + "/pieces.bin", "wb")
index = {"baked": [], "shapes": [], "many": [], "solid": []}
spot = 0


def put(a):
    global spot
    b = a.tobytes()
    data.write(b)
    spot += len(b)
    return [spot - len(b), spot]


def paint(ids):
    c = np.ones((len(ids), 3, 4), np.float32)
    c[:, :, :3] = RGB[COL[ids]]
    c[:, :, 3] = (1 - ALP[ids] / 255.0)[:, None]
    t = TEX[ids] >= 0
    if t.any():  # Textured: how bright, and which texture.
        c[t, :, 0] = np.minimum(COL[ids][t] & 127, 127) / 127.0
        c[t, :, 1] = TEX[ids][t][:, None] / 255.0
        c[t, :, 2] = 0
    return c


def mesh(v, c, uv):
    """Welds corners that are alike; Godot wants triangles the other way round."""
    row = np.concatenate([v.reshape(-1, 3), c.reshape(-1, 4)] + ([uv.reshape(-1, 2)] if uv is not None else []), 1).astype(np.float32)
    u, inv = np.unique(np.round(row * 4096).astype(np.int32), axis=0, return_inverse=True)
    first = np.zeros(len(u), np.int64)
    first[inv.ravel()[::-1]] = np.arange(len(row))[::-1]
    row = row[first]
    m = {"n": len(row), "v": put(row[:, :3]), "c": put(row[:, 3:7]), "i": put(inv.reshape(-1, 3)[:, ::-1].astype(np.int32))}
    if uv is not None:
        m["uv"] = put(row[:, 7:9])
    return m


# The sea: water that reaches the edge. It carries nobody.
water = np.zeros((N, N), bool)
lava_tile = np.zeros((N, N), bool)
for e in E:
    if e[0] == "t" and e[1] == "0" and (TEX[int(e[10]):int(e[10]) + int(e[11])] == 1).any():
        water[int(e[2]), int(e[3])] = True
    if e[0] == "o" and int(e[5]) in (14427, 14432):
        lava_tile[int(e[2]), int(e[3])] = True
sea = np.zeros_like(water)
if WILD:
    sea[:, 511] = water[:, 511]  # Not the lakes and rivers in the south.
    sea[511:, 200:] = water[511:, 200:]
while True:
    g = sea.copy()
    g[1:] |= sea[:-1]; g[:-1] |= sea[1:]; g[:, 1:] |= sea[:, :-1]; g[:, :-1] |= sea[:, 1:]
    g &= water
    if (g == sea).all():
        break
    sea = g
# Where lava is, in half tiles, from the pools themselves and what glows of their rims.
hot = np.zeros((N * 2, N * 2), np.uint8)
for e in E:
    if e[0] != "o" or int(e[5]) not in LAVA:
        continue
    a, n = int(e[10]), int(e[11])
    m = RGB[COL[a:a + n]].mean(1)
    for t in P[a:a + n][(m[:, 0] > 0.7) & (m[:, 1] > 0.35) & (m[:, 2] < 0.45)] / 64.0:
        x0, z0 = np.floor(t[:, [0, 2]].min(0)).astype(int)
        x1, z1 = np.ceil(t[:, [0, 2]].max(0)).astype(int)
        A, B, C = t[:, [0, 2]]
        d = (B[0] - A[0]) * (C[1] - A[1]) - (B[1] - A[1]) * (C[0] - A[0])
        if abs(d) < 1e-6:
            continue
        for x in range(max(x0, 0), min(x1, N * 2)):
            for y in range(max(z0, 0), min(z1, N * 2)):
                u = ((x + .5 - A[0]) * (C[1] - A[1]) - (y + .5 - A[1]) * (C[0] - A[0])) / d
                v = ((y + .5 - A[1]) * (B[0] - A[0]) - (x + .5 - A[0]) * (B[1] - A[1])) / d
                if u > -0.02 and v > -0.02 and u + v < 1.02:
                    hot[x, y] = 1
lava_tile |= hot.reshape(N, 2, N, 2).sum((1, 3)) == 4
if WILD:
    # Where people get to: all land that hangs together with the middle, but for the back of Ice Mountain, which reaches past the ditch. Its
    # cliffs are closed in the original too, and where they have a gap there is a piece of ditch.
    shut = np.zeros((N, N), bool)
    m = (T[:, 0] == 0) & (T[:, 4] & 1 == 1)
    shut[T[m, 1], T[m, 2]] = True
    shut[116:120, 72:79] = True

    def flood(start, free):
        g = np.zeros((N, N), bool)
        g[start] = True
        while True:
            h = g.copy()
            h[1:] |= g[:-1]; h[:-1] |= g[1:]; h[:, 1:] |= g[:, :-1]; h[:, :-1] |= g[:, 1:]
            h &= free
            if (h == g).all():
                return g
            g = h

    part = np.zeros((N, N), bool)
    part[108:170, 64:96] = True
    ice = flood((139, 74), part & ~shut)
    ice |= flood((112, 68), part & (shut | (np.arange(N)[None] < 67)))
    ice |= flood((163, 68), part & (shut | (np.arange(N)[None] < 67)))
    ice[112:166, :67] = True
    ship = np.zeros((N, N), bool)
    for e in E:
        if e[0] == "t" and e[1] == "1" and sea[int(e[2]), int(e[3])]:
            ship[int(e[2]), int(e[3])] = True
    box = np.zeros((N, N), bool)
    box[PLAY[0]:PLAY[2], PLAY[1]:PLAY[3]] = True
    OPEN = flood((272, 214), box & ~ice & (~sea | ship))
    PLAY = (PLAY[0], PLAY[1], PLAY[2] + 1, PLAY[3] + 1)
    print("open tiles", OPEN.sum(), "of Ice Mountain", ice.sum(), "ships", (ship & OPEN).sum(), "of", ship.sum())
else:  # The tiles whose middles lie within the outline.
    OPEN = np.zeros((N, N), bool)
    mx, my = np.mgrid[0:N, 0:N] + 0.5
    for a, b in zip(SET["outline"], SET["outline"][1:] + SET["outline"][:1]):
        if a[1] != b[1]:
            OPEN ^= ((a[1] > my) != (b[1] > my)) & (mx < (b[0] - a[0]) * (my - a[1]) / (b[1] - a[1]) + a[0])
    print("open tiles", OPEN.sum())
for k in range(6):
    NEAR[k] = OPEN.copy()
    for _ in range(k):
        g = NEAR[k].copy()
        g[1:] |= NEAR[k][:-1]; g[:-1] |= NEAR[k][1:]; g[:, 1:] |= g[:, :-1].copy(); g[:, :-1] |= g[:, 1:].copy()
        NEAR[k] = g
print("water", water.sum(), "sea", sea.sum(), "lava", lava_tile.sum())
# Elsewhere water carries people a little below what is seen, and slopes up to the shore.
dry = set()
if not WILD:
    for e in E:
        if e[0] == "t" and e[1] == "0":
            a, n = int(e[10]), int(e[11])
            dry.update(map(tuple, P[a:a + n][TEX[a:a + n] != 1].reshape(-1, 3).tolist()))


def wade(ids):
    q = P[ids].astype(np.float64)
    if not WILD:
        for i in np.nonzero(TEX[ids] == 1)[0]:
            for k in range(3):
                if tuple(int(v) for v in q[i, k]) not in dry:
                    q[i, k, 1] += WADE
    return q



doors = {}
for e in E:
    if e[0] == "o" and e[6] == "0" and any(w in D[int(e[5])][1].lower() for w in ("door", "gate")) and "Open" in D[int(e[5])][10]:
        doors[(e[1], int(e[2]), int(e[3]))] = e


def side(e):
    a, n = int(e[10]), int(e[11])
    c = P[a:a + n].reshape(-1, 3)
    m = (c.max(0) + c.min(0)) / 2 - [int(e[7]), 0, int(e[9])]
    return np.array([np.sign(m[0]), 0]) if abs(m[0]) > abs(m[2]) else np.array([0, np.sign(m[2])])


opened = 0
leaf = {}  # Doors that were opened: across which axis they are thin.
hinge = {}
for k, e in doors.items():
    s = side(e)
    if not s.any():
        continue
    along = np.array([s[1], s[0]])
    mate = lambda d: (k[0], k[1] + int(d[0]), k[2] + int(d[1])) in doors
    away = -along if mate(along) else along
    hinge[k] = (s, away)
for k, (s, away) in hinge.items():  # A quarter turn round the middle of the tile takes the leaf from its wall to the one it hangs on.
    e = doors[k]
    a, n = int(e[10]), int(e[11])
    x, z = P[a:a + n, :, 0] - int(e[7]), P[a:a + n, :, 2] - int(e[9])
    turn = 1 if (np.array([-s[1], s[0]]) == away).all() else -1
    P[a:a + n, :, 0], P[a:a + n, :, 2] = -turn * z + int(e[7]), turn * x + int(e[9])
    for c, o, d in ((0, int(e[7]), away[0]), (2, int(e[9]), away[1])):  # Right up to the side, or it narrows the doorway.
        if d:
            P[a:a + n, :, c] += int(d * 64 + o - (P[a:a + n, :, c].min() + P[a:a + n, :, c].max()) / 2)
    leaf[a] = 0 if away[0] else 2
    opened += 1
print("doors opened", opened, "of", len(doors))

baked = collections.defaultdict(list)
solid = collections.defaultdict(list)
shapes, groups, hulls = {}, collections.defaultdict(list), {}


def chunk(x, z):
    return (int(np.clip(x, 0, N - 1)) >> 6, int(np.clip(z, 0, N - 1)) >> 6)


def hull(q):
    """The hull of some points, with nearly flat corners taken out."""
    bm = bmesh.new()
    for p in np.unique(np.round(q.reshape(-1, 3) / 6.0) * 6.0, axis=0):
        bm.verts.new(p)
    try:
        r = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.dissolve_limit(bm, angle_limit=0.35, verts=bm.verts, edges=bm.edges)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        t = np.array([[v.co[:] for v in g.verts] for g in bm.faces], np.float64).reshape(-1, 3, 3)
    except Exception:
        t = np.zeros((0, 3, 3))
    bm.free()
    return t


def trunk(q, wide):
    """A post with a point, on which nobody can stand."""
    tip = q[:, :, 1].min()
    top = min(tip + 2.2 * wide, -10)
    a = np.arange(6) * np.pi / 3
    ring = np.stack([np.cos(a) * wide, np.zeros(6), np.sin(a) * wide], 1)
    up = ring + [0, top, 0]
    t = []
    for i in range(6):
        j = (i + 1) % 6
        t += [[ring[i], ring[j], up[j]], [ring[i], up[j], up[i]], [up[i], up[j], [0, tip, 0]]]
    return np.array(t)


def foot(q):
    """How thick something with a stem is near the ground, 0 if it has none."""
    v = q.reshape(-1, 3)
    y = -v[:, 1] / 128
    low, all_ = v[(y > 0.15) & (y < 0.8)], v
    if y.max() < 1.3 or len(low) < 3:
        return 0.0
    a, b = np.ptp(low[:, [0, 2]], axis=0), np.ptp(all_[:, [0, 2]], axis=0)
    return float(a.mean() / 2) if a.max() < 0.55 * b.max() and a.max() < 90 else 0.0


def shut(q):
    """Whether a piece of wall or fence has something in the middle, where people would walk through. In an archway or a window there is nothing."""
    s = np.ptp(q.reshape(-1, 3), axis=0)
    u = 0 if s[0] > s[2] else 2
    mid = (q[:, :, u].min() + q[:, :, u].max()) / 2
    y = -q[:, :, 1] / 128
    for lo, hi in ((0.1, 0.5), (0.5, 0.9), (0.9, 1.3)):
        m = (q[:, :, u].min(1) < mid + 18) & (q[:, :, u].max(1) > mid - 18) & (y.min(1) < hi) & (y.max(1) > lo)
        if m.any() or lo > y.max():
            return True
    return False


why, kinds = collections.Counter(), collections.Counter()
for e in E:
    a, n = int(e[10]), int(e[11])
    if not n:
        continue
    z, tx, ty = int(e[1]), int(e[2]), int(e[3])
    ids = np.arange(a, a + n)
    if e[0] == "t":
        key = chunk(tx, ty)
        t = TEX[ids] >= 0
        if t.any():
            baked[(key, 3, "tex")].append(ids[t])
        if (~t).any():
            baked[(key, 3, "plain")].append(ids[~t])
        keep = ids[~((TEX[ids] == 1) & bool(sea[tx, ty]) & (not inside(tx, ty, 1)))]
        if len(keep) and inside(tx, ty, 1):
            solid[("lava" if z == 0 and lava_tile[tx, ty] else "ground",) + key].append(wade(keep) if z == 0 else P[keep].astype(np.float64))
        continue
    i, kind = int(e[5]), int(e[6])
    if i in MOVING and i in AIRY:
        continue
    d = D[i]
    ox, h, oz = int(e[7]), int(e[8]), int(e[9])
    q = P[a:a + n].copy()
    bend = int(d[5]) == 0
    ground = gh(z, q[:, :, 0], q[:, :, 2]) if bend else h
    q[:, :, 1] -= ground
    q[:, :, 0] -= ox
    q[:, :, 2] -= oz
    size = np.ptp(q.reshape(-1, 3), axis=0).max() / 128
    cls = 0 if size < 0.65 else 1 if size < 1.6 else 2 if size < 4 else 3
    if i in LAVA:  # Seen from afar; its rims from nearly as far.
        cls = 3 if i in (14427, 14432) else 2
    if cls == 0 and not inside(tx, ty, 45):  # Too small to be seen from where people get to.
        continue
    cx, cz = int(np.clip(ox >> 7, 0, N - 1)), int(np.clip(oz >> 7, 0, N - 1))
    # What it looks like. Textured faces go into the big pieces, and so does whatever stands on an upper floor.
    t = TEX[ids] >= 0
    rest = ~t
    if i in MOVING:  # Drawn further below.
        t, rest = t & False, rest & False
    if t.any():
        baked[(chunk(cx, cz), cls, "tex")].append(ids[t])
    if rest.any():
        if z and bend:
            for see, name in ((ALP[ids] > 0, "clear"), (ALP[ids] == 0, "plain")):
                if (rest & see).any():
                    baked[(chunk(cx, cz), cls, name)].append(ids[rest & see])
        else:
            k = (bend, cls, zlib.crc32(q[rest].tobytes()), zlib.crc32(COL[ids][rest].tobytes()), int(rest.sum()))
            if k not in shapes:
                shapes[k] = (q[rest], ids[rest])
            groups[(k, cx >> (5 if cls < 2 else 6), cz >> (5 if cls < 2 else 6))].append((ox, 0 if bend else h, oz, ids[rest]))
    # What people bump into.
    if not inside(tx, ty, 2):
        continue
    if i in LAVA:
        if n and (d[2] != "0" or i in (14427, 14432)):
            solid[("lava",) + chunk(cx, cz)].append(P[ids].astype(np.float64))
        continue
    if z and kind in (10, 11, 22) and size > 0.5 and -q[:, :, 1].min() / 128 < 0.35:  # Planks and gratings that make up upper floors.
        solid[("ground",) + chunk(cx, cz)].append(P[ids].astype(np.float64))
        kinds[(i, d[1], kind, "floor")] += 1
        continue
    if d[1] == "Web":  # There people cut their way through.
        continue
    if d[2] == "0" or 4 <= kind <= 8 or (kind == 22 and d[2] != "1"):
        continue
    tall = -q[:, :, 1].min() / 128
    if tall < 0.2:
        continue
    exact = kind in (0, 1, 2, 3, 9) or 12 <= kind <= 21 or (size > 2.5 and d[1] not in TREES) or any(w in d[1].lower() for w in ("stair", "door", "gate", "ditch"))
    if a in leaf:  # A flat board against the side, without its handles.
        c = leaf[a]
        v = q.reshape(-1, 3).astype(np.float64)
        edge = np.sign(v[:, c].mean()) * 62
        lo, hi = v.min(0), v.max(0)
        lo[c], hi[c] = edge - 4, edge + 4
        s = hull(np.array([[x, y, w] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for w in (lo[2], hi[2])]))
        s = s + [ox, 0, oz]
        s[:, :, 1] += gh(z, np.full(1, ox), np.full(1, oz))[0] if bend else h
        solid[("things",) + chunk(cx, cz)].append(s)
        continue
    wide = foot(q)
    if d[1] in TREES or (kind in (0, 9, 10, 11) and wide):
        s, name = trunk(q, max(wide, 20.0 * max(int(d[3]), 1) if d[1] in TREES else 20.0)), "trunk"
    elif kind in (0, 1, 2, 3, 9) and n > 60 and "Open" not in d[10] and shut(q):
        k = zlib.crc32(q.tobytes())
        if k not in hulls:
            hulls[k] = hull(q)
        s, name = hulls[k], "wall"
    elif exact and n < 1500:
        see = ALP[ids] < 200
        s, name = q[see].astype(np.float64), "exact"
    else:
        k = zlib.crc32(q.tobytes())
        if k not in hulls:
            hulls[k] = hull(q)
        s, name = hulls[k], "hull"
    why[name] += len(s)
    kinds[(i, d[1], kind, name)] += 1
    if len(s):
        w = s + [ox, 0, oz]
        w[:, :, 1] += gh(z, w[:, :, 0].round().astype(np.int64), w[:, :, 2].round().astype(np.int64)) if bend else h
        solid[("things",) + chunk(cx, cz)].append(w)
print("bumped into, triangles", why, "hulls", len(hulls))
with open(OUT + "/kinds.txt", "w") as o:  # To see what became of what.
    for k, v in kinds.most_common():
        o.write("%s %d\n" % (k, v))

# Tiles that aren't drawn, because something lies there, still carry people.
drawn = np.zeros((N, N), bool)
for e in E:
    if e[0] == "t" and e[1] == "0":
        drawn[int(e[2]), int(e[3])] = True
for x, y in zip(*np.nonzero(~drawn)):
    if not inside(x, y, 1):
        continue
    c = np.array([[x + u, H[0][x + u, y + v] / 128, y + v] for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))], np.float64) * 128
    solid[("lava" if lava_tile[x, y] else "ground",) + chunk(x, y)].append(np.array([[c[0], c[1], c[2]], [c[0], c[2], c[3]]]))

# The cut edges get a side.
skirt = []
for k in range(N):
    for a, b in (((k, 0), (k + 1, 0)), ((0, k + 1), (0, k))) + (((k + 1, N), (k, N)), ((N, k), (N, k + 1))):
        t0, t1 = [a[0] * 128, H[0][a], a[1] * 128], [b[0] * 128, H[0][b], b[1] * 128]
        l0, l1 = [t0[0], 700, t0[2]], [t1[0], 700, t1[2]]
        skirt += [[t0, l0, t1], [t1, l0, l1]]
skirt = np.array(skirt, np.float64)
c = np.ones((len(skirt), 3, 4), np.float32)
c[:, :, :3] = [0.13, 0.11, 0.10]
index["baked"].append({"cls": 3, "kind": "plain", "mesh": mesh(np.concatenate([world(skirt), world(skirt[:, ::-1])]), np.concatenate([c, c]), None)})

once = 0
for (k, cx, cz), l in groups.items():
    if len(l) == 1 or shapes[k][0].shape[0] * len(l) < (40 if WILD else 900):  # Fewer things to draw against a larger file.
        for ox, h, oz, ids in l:
            for see, name in ((ALP[ids] > 0, "clear"), (ALP[ids] == 0, "plain")):
                if see.any():
                    baked[((cx, cz), k[1], name)].append(ids[see])
        once += len(l)
        continue
    if "at" not in index:
        index["at"] = {}
    n = index["at"].setdefault(str(k), len(index["at"]))
    if n == len(index["shapes"]):
        q, ids = shapes[k]
        m = []
        for see, name in ((ALP[ids] == 0, "plain"), (ALP[ids] > 0, "clear")):
            if see.any():
                m.append(dict(mesh(q[see] * np.array([1, -1, -1]) / 128.0 * U, paint(ids[see]), None), kind=name))
        lo, hi = (q.reshape(-1, 3) * [1, -1, -1] / 128 * U).min(0), (q.reshape(-1, 3) * [1, -1, -1] / 128 * U).max(0)
        index["shapes"].append({"bend": bool(k[0]), "parts": m, "lo": lo.tolist(), "hi": hi.tolist()})
    o = np.array([[x, y, z] for x, y, z, _ in l], np.float64)
    w = world(o)
    if k[0]:
        w[:, 1] = 0.0
        g = -gh(0, o[:, 0].astype(np.int64), o[:, 2].astype(np.int64)) / 128 * U
    else:
        g = w[:, 1]
    b = np.zeros((len(w), 12), np.float32)
    b[:, 0] = b[:, 5] = b[:, 10] = 1
    b[:, [3, 7, 11]] = w
    index["many"].append({"shape": n, "cls": k[1], "n": len(w), "buffer": put(b), "low": float(g.min()), "high": float(g.max()),
        "from": w.min(0).tolist(), "to": w.max(0).tolist()})
index.pop("at", None)
for (key, cls, kind), l in baked.items():
    ids = np.concatenate(l)
    index["baked"].append({"cls": cls, "kind": kind, "mesh": mesh(world(P[ids].astype(np.float64)), paint(ids), UV[ids] if kind == "tex" else None)})
if PLAY:  # Nobody gets past an invisible fence, nor over it.
    x0, y0, x1, y1 = (v * 128 for v in PLAY)
    lid, low = -int(LID / U * 128), 600
    if not WILD:
        c = [(round(x * 128), round(y * 128)) for x, y in SET["outline"]]
        box = list(zip(c, c[1:] + c[:1]))
    if WILD:  # Round the open tiles, with the corners cut, so that people slide along it.
        box, w = [], np.zeros((N + 2, N + 2), bool)
        w[1:-1, 1:-1] = OPEN
        for x, y in zip(*np.nonzero(w[:-1, :-1] | w[1:, :-1] | w[:-1, 1:] | w[1:, 1:])):
            c = [w[x, y], w[x + 1, y], w[x + 1, y + 1], w[x, y + 1]]
            m = [(x * 128, y * 128 - 64), (x * 128 + 64, y * 128), (x * 128, y * 128 + 64), (x * 128 - 64, y * 128)]  # Between the middles.
            cut = [k for k in range(4) if c[k] != c[(k + 1) % 4]]
            if len(cut) == 2:
                box.append((m[cut[0]], m[cut[1]]))
            elif cut:  # Two open ones across from each other: a wall round each closed one leaves them joined.
                k = 0 if not c[0] else 1
                box += [(m[(k + 3) % 4], m[k]), (m[(k + 1) % 4], m[(k + 2) % 4])]
        print("pieces of fence", len(box))
    # For the wall that people see when they come near: the pieces in a row, with how far along they are.
    ends, left, row = collections.defaultdict(list), set(range(len(box))), []
    for k, s in enumerate(box):
        ends[s[0]].append(k)
        ends[s[1]].append(k)
    for first in range(len(box)):
        k, at, far = first, box[first][0], 0.0
        while k in left:
            left.remove(k)
            to = box[k][1] if box[k][0] == at else box[k][0]
            n = float(np.hypot(to[0] - at[0], to[1] - at[1])) / 128 * U
            a, b = world(np.array([[at[0], 0, at[1]], [to[0], 0, to[1]]], np.float64))
            row.append([a[0], a[2], b[0], b[2], far])
            far, at = far + n, to
            k = next((i for i in ends[at] if i in left), -1)
    index["fence"] = put(np.array(row, np.float32))
    t = [[[a[0], low, a[1]], [b[0], low, b[1]], [b[0], lid, b[1]]] for a, b in box] + [[[a[0], low, a[1]], [b[0], lid, b[1]], [a[0], lid, a[1]]] for a, b in box]
    lid_ = [[[x0, lid, y0], [x1, lid, y0], [x1, lid, y1]], [[x0, lid, y0], [x1, lid, y1], [x0, lid, y1]]]
    solid[("fence", 0, 0)].append(np.array(t, np.float64))
    solid[("lid", 0, 0)].append(np.array(lid_, np.float64))
    print("highest thing in there", max(-P[int(e[10]):int(e[10]) + int(e[11]), :, 1].min() * U / 128 for e in E if int(e[11]) and inside(int(e[2]), int(e[3]))), "lid", LID)
for key, l in solid.items():
    v = world(np.concatenate(l))[:, ::-1]
    index["solid"].append({"name": "%s_%d_%d" % key, "v": put(v.reshape(-1, 3).astype(np.float32)), "n": len(v)})

index["hot"] = put(hot.T.copy())
index["high"] = put((-H[0] / 128 * U).T.astype(np.float32).copy())
index["corner"] = [float(-AT[0] * U), float(-AT[2] * U)]  # South-west; z goes down northward.
index["tile"] = U
index["obelisks"] = [[(int(e[7]) / 128 - AT[0]) * U, (-int(e[9]) / 128 - AT[2]) * U, int(e[5])] for e in E if e[0] == "o" and D[int(e[5])][1] == "Obelisk"]
index["ladders"] = [[int(e[1]), int(e[2]), int(e[3]), D[int(e[5])][1], D[int(e[5])][10]] + (np.array([(P[int(e[10]):int(e[10]) + int(e[11])].reshape(-1, 3).min(0) + P[int(e[10]):int(e[10]) + int(e[11])].reshape(-1, 3).max(0)) / 2])[0] - [int(e[7]), int(e[8]), int(e[9])]).tolist()
    for e in E if e[0] == "o" and "adder" in D[int(e[5])][1]]
index["sea"] = float((-H[0][:-1, :-1][sea] * U / 128).mean()) if WILD else 0.0
index["n"] = N
index["moving"] = []


def moves(name):
    """What Moves.java wrote: corners, colours, the model at rest, and a row of places and opacities for every step, all steps equally long."""
    L = [np.array(l.split("\t"), np.int64) for l in open(SRC + "/moves_%s.tsv" % name)]
    corners, step = L[1].reshape(-1, 3), int(np.gcd.reduce(L[0]))
    rows = []
    for k in range(len(L[0])):
        q = L[5 + 2 * k].reshape(-1, 3)[corners][:, ::-1]
        rows += [np.concatenate([q, np.repeat(1 - L[6 + 2 * k][:, None, None] / 255.0, 3, 1)], 2).reshape(-1, 4)] * (int(L[0][k]) // step)
    return corners, L[2], L[3].reshape(-1, 3)[corners], np.array(rows), step


def turned(q, k):
    for _ in range(k):
        q = np.stack([q[..., 2], q[..., 1], -q[..., 0]] + ([q[..., 3]] if q.shape[-1] == 4 else []), -1)
    return q


def add_moving(name, rows, colours, step, at, uv=None):
    rows = (rows * np.array([1, -1, -1, 1]) / np.array([128 / U, 128 / U, 128 / U, 1])).astype(np.float32)
    lo, hi = rows[:, :, :3].min((0, 1)), rows[:, :, :3].max((0, 1))
    index["moving"].append({"name": name, "at": world(np.array(at, np.float64)).tolist() if len(at) else [], "c": put(colours), "m": put(rows), "corners": rows.shape[1],
        "frames": len(rows), "time": step * 0.02, "lo": lo.tolist(), "hi": hi.tolist(), "together": not WILD})
    if uv is not None:  # The second number of the second pair says whether a face has a texture.
        index["moving"][-1].update(uv=put(uv[0].astype(np.float32)), has=put(uv[1].astype(np.float32)))


for i in sorted(MOVING):
    corners, _, rest, rows, step = moves(i)
    alike = collections.defaultdict(list)
    for e in E:
        if e[0] == "o" and int(e[5]) == i:
            a, n, at = int(e[10]), int(e[11]), np.array([int(e[7]), int(e[8]), int(e[9])])
            k = [k for k in range(4) if (np.abs(turned(rest, k) + at - P[a:a + n]) <= 1).all()]
            assert k, ("another model", e)
            alike[(k[0], int(e[2]) >> 6, int(e[3]) >> 6)].append((a, n, at))
    for (k, _, _), l in alike.items():
        a, n, _ = l[0]
        ids = np.arange(a, a + n)
        t = TEX[ids] >= 0
        add_moving(str(i), turned(rows, k), paint(ids)[:, ::-1].reshape(-1, 4).copy(), step, [at for _, _, at in l],
            (UV[ids][:, ::-1].reshape(-1, 2).copy(), np.repeat(t, 6).reshape(-1, 2)) if t.any() else None)
if WILD:  # The fireballs of the volcano (effect 660) and where they come down (659). The map lets them fly.
    for name in ("s660", "s659"):
        corners, colours, _, rows, step = moves(name)
        c = np.ones((len(colours), 3, 4), np.float32)
        c[:, :, :3] = RGB[colours][:, None]
        add_moving(name, rows, c.reshape(-1, 4), step, [])
index["closed"] = put((~OPEN).T.astype(np.uint8).copy())
index["textures"] = sorted(int(t) for t in np.unique(TEX) if t >= 0)
json.dump(index, open(OUT + "/pieces.json", "w"))
print("shapes", len(index["shapes"]), "of", len(shapes), "many", len(index["many"]), "baked", len(index["baked"]), "once", once, "solid tris", sum(s["n"] for s in index["solid"]), "hot", hot.sum(), "MB", spot / 1e6)
print("obelisks", index["obelisks"])
print("baked tris", {c: sum((b["mesh"]["i"][1] - b["mesh"]["i"][0]) // 12 for b in index["baked"] if b["cls"] == c) for c in range(4)})
