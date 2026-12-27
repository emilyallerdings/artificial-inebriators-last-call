"""Gives the OSRS PK'er a Helm of Neitiznot and a black d'hide body and legs, after references/OSRS PK'er/helm.png, body.png
bottom.png, the plain face of the game's own player model,
and the mystic robes he puts on for Ice Barrage (mystic.png): pker.gd shows either DhideBody, DhideLegs, UnderVest, OwnBoots and BareArms or the Mystic* parts.
Works on the file itself, so his skeleton and animations stay exactly as they were. Needs only numpy:
python tools/import/fix_pker.py <the pker.glb from before> assets/fighters/pker.glb"""
import os
import struct
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Glb, Writer

src, dest = sys.argv[1:]
G = Glb(src)
g = G.g
nodes = {n.get("name"): n for n in g["nodes"]}
assert "HelmFin" in nodes, "this one is already done: start from the file from before"
W = Writer()
W.g, W.bin = g, bytearray(G.bin)
JOINT = {g["nodes"][j]["name"]: i for i, j in enumerate(g["skins"][0]["joints"])}
HEAD = {"DEF-head": 1.0}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def step(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- the picture: the vest unrolled, and a strip of plain colours on the right
N = 1024
VEST = 960  # pixels wide
Y0, Y1 = 0.98, 1.58  # metres up at the bottom and top of the picture
SWATCH = ["silver", "gold", "dark", "red", "steel", "black", "skin", "slate", "blue", "white", "fur"]
COLORS = {"silver": "a39a9c", "gold": "c3ae5c", "dark": "3d3630", "red": "9c4532", "steel": "777985", "black": "1d1a19", "slate": "6c86bd", "blue": "2a80f8", "white": "c9cacd", "fur": "eee6e6", "skin": "%02x%02x%02x" % tuple(np.median(G.px(1)[..., :3].reshape(-1, 3), axis=0).astype(int))}
pic = np.zeros((N, N, 3)) + rgb("1d1a19")
gx, gy = np.meshgrid(((np.arange(N) + .5) / VEST - .5) * 2, Y1 - (np.arange(N) + .5) / N * (Y1 - Y0))  # gx: 0 front, -1 and 1 the middle of the back


def scale(at, top, half, tall, tint):
    """One hanging scale: wide shoulders near the top and a long point down."""
    x, t = np.abs(gx - at) / half, (top - gy) / tall
    wide = np.where(t < .32, .35 + .65 * t / .32, 1 - (t - .32) / .68)
    pic[(t > 0) & (t < 1) & (x < wide) & (gx < 1)] = 0
    m = (t > 0) & (t < 1) & (x < wide)
    pic[m] = (rgb(tint) * (1.12 - .34 * t)[..., None])[m]


for middle in (0.0, 1.0, -1.0):
    for top, tall, half in ((1.492, .135, .088), (1.350, .125, .084), (1.222, .105, .076), (1.115, .078, .066)):
        for s in (-.205, .205):
            scale(middle + s, top, half, tall, "6b6561")
    for top, tall, half in ((1.422, .150, .092), (1.268, .120, .080), (1.150, .100, .070)):
        scale(middle, top, half, tall, "756e69")
for s in (-.5, .5):
    for at, top in ((-.055, 1.30), (.055, 1.235), (-.03, 1.165)):
        scale(s + at, top, .048, .085, "4a4542")
pic[(gy < 1.040)] = rgb("5e1712")
pic[(gy < 1.043) & (gy > 1.037)] = rgb("35100c")
vest_pic = pic

# The robe: the top in the upper half of the picture, the skirt in the lower one, both unrolled.
pic = np.zeros((N, N, 3)) + rgb("6c86bd")
v = (np.arange(N)[:, None] + .5) / N * np.ones((1, N))
off = np.minimum(np.abs(gx), 1 - np.abs(gx))  # from the middle of the front or the back
up = Y1 - v * 2 * (Y1 - Y0)
top_half = v < .5
pic[top_half & (np.abs(gx) < .235) & (np.abs(gx) > .085 * np.clip((1.45 - up) / .42, 0, 1))] = rgb("c9cacd")
pic[top_half & (up < 1.014)] = rgb("c9cacd")
t = (v - .5) * 2
bright = ~top_half & ((off < .29 * (t - .05)) | (t > .93))
pic[bright] = (rgb("4a92ff") + (rgb("1c78f2") - rgb("4a92ff")) * t[..., None])[bright]
dim = ~top_half & ~bright
pic[dim] = (rgb("6c86bd") * (1.04 - .2 * t[..., None]))[dim]

# The trousers: one leg unrolled, its front in the middle. The other leg uses the same picture the other way round.
robe_pic, pic = pic, np.zeros((N, N, 3)) + rgb("1d1a19")
L0, L1 = .08, 1.04
gy = L1 - (np.arange(N)[:, None] + .5) / N * (L1 - L0) * np.ones((1, N))
for row, top in enumerate((.965, .865, .765, .665, .570, .480, .395, .312, .235)):
    for at in ((-1.0, -.52, 0, .52, 1.0) if row % 2 else (-.74, -.25, .25, .74)):
        scale(at, top, .165 if top > .5 else .150, .128 if top > .5 else .098, "6b6561" if abs(at) < .6 else "4a4542")
pic[gy < .138] = rgb("a5a3a8")
pic[(gy < .143) & (gy > .134)] = rgb("5a585c")
legs_pic = pic

chunk = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))


def look(picture, name, stuff):
    """Adds a picture and the materials that use it."""
    for i, n in enumerate(SWATCH):
        picture[i * 64:(i + 1) * 64, VEST:] = rgb(COLORS[n])
    raw = b"".join(b"\0" + r.tobytes() for r in np.clip(picture, 0, 255).astype(np.uint8))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    g["images"].append({"name": name, "mimeType": "image/png", "bufferView": W.view(png)})
    g["samplers"].append({"magFilter": 9729, "minFilter": 9987})
    g["textures"].append({"source": len(g["images"]) - 1, "sampler": len(g["samplers"]) - 1})
    for n, rough in stuff:
        g["materials"].append({"doubleSided": True, "name": n, "pbrMetallicRoughness": {"baseColorTexture": {"index": len(g["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": rough}})
    return range(len(g["materials"]) - len(stuff), len(g["materials"]))


HELM, BODY = look(vest_pic, "osrs_pk_armour", [("NeitiznotHelm", .6), ("DhideBody", .85)])
ROBE, = look(robe_pic, "osrs_pk_mystic", [("MysticRobe", .85)])
CHAPS, = look(legs_pic, "osrs_pk_chaps", [("DhideLegs", .85)])


def plain(name, color):
    g["materials"].append({"doubleSided": True, "name": name, "pbrMetallicRoughness": {"baseColorFactor": [*((rgb(color) / 255) ** 2.2).tolist(), 1], "metallicFactor": 0, "roughnessFactor": .85}})
    return len(g["materials"]) - 1


def part(name, primitives):
    """A new piece of clothing on the same skeleton."""
    g["meshes"].append({"name": name, "primitives": primitives})
    g["nodes"].append({"name": name, "mesh": len(g["meshes"]) - 1, "skin": 0})
    nodes["Rig"].setdefault("children", []).append(len(g["nodes"]) - 1)


class Piece:
    """Flat-shaded faces, in the file's space: x to his left, y up, z forward."""

    def __init__(self):
        self.p, self.n, self.uv, self.w = [], [], [], []

    def face(self, pts, color, weigh, out=None, uv=None):
        pts = [np.array(p, float) for p in pts]
        for tri in ([0, i, i + 1] for i in range(1, len(pts) - 1)):
            a, b, c = (pts[i] for i in tri)
            n = np.cross(b - a, c - a)
            if np.linalg.norm(n) < 1e-9:
                continue
            n /= np.linalg.norm(n)
            if out is not None and n @ np.array(out) < 0:
                tri, n = tri[::-1], -n
            for i in tri:
                self.p.append(pts[i])
                self.n.append(n)
                self.uv.append(uv[i] if uv else ((VEST + 32) / N, (SWATCH.index(color) * 64 + 32) / N))
                self.w.append(weigh(pts[i]) if callable(weigh) else weigh)

    def plate(self, line, at, thick, color, weigh, rim=None):
        """A flat shape cut out of sheet: line is (z, y) points, at(z, y) says how far out to the side it stands."""
        side = 1 if at(*line[0]) > 0 else -1
        for s in (1, -1):
            for t in ears(line):
                self.face([(at(z, y) + side * s * thick / 2, y, z) for z, y in t], color, weigh, (side * s, 0, 0))
        mid = np.mean(line, 0)
        for (z0, y0), (z1, y1) in zip(line, line[1:] + line[:1]):
            o = np.array([0, -(z1 - z0), y1 - y0])
            area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(line, line[1:] + line[:1]))
            o = o if area > 0 else -o
            self.face([(at(z0, y0) + thick / 2, y0, z0), (at(z1, y1) + thick / 2, y1, z1), (at(z1, y1) - thick / 2, y1, z1), (at(z0, y0) - thick / 2, y0, z0)], rim or color, weigh, o)

    def strip(self, line, wide, at, thick, color, weigh):
        """A band along a line of (z, y) points."""
        q = np.array(line, float)
        d = np.gradient(q, axis=0)
        d /= np.linalg.norm(d, axis=1)[:, None]
        o = np.c_[-d[:, 1], d[:, 0]] * (np.array(wide) / 2)[:, None]
        for i in range(len(q) - 1):
            self.plate([tuple(q[i] + o[i]), tuple(q[i + 1] + o[i + 1]), tuple(q[i + 1] - o[i + 1]), tuple(q[i] - o[i])], at, thick, color, weigh)

    def into(self, name, material, new_name=None):
        j, w = np.zeros((len(self.p), 4), int), np.zeros((len(self.p), 4))
        for i, d in enumerate(self.w):
            for k, (b, x) in enumerate(sorted(d.items(), key=lambda e: -e[1])[:4]):
                j[i, k], w[i, k] = JOINT[b] if x > 0 else 0, x
        made = W.primitive({"pos": np.array(self.p), "nor": np.array(self.n), "uv": np.array(self.uv), "idx": np.arange(len(self.p)).reshape(-1, 3), "joints": j, "weights": w}, material)
        print("%-14s %d triangles" % (new_name or name, len(self.p) // 3))
        if name not in nodes:
            return part(name, [made])
        n = nodes[name]
        m = g["meshes"][n["mesh"]]
        m["primitives"] = [made]
        n["name"] = m["name"] = new_name or name


def ears(line):
    """Cuts a simple outline into triangles."""
    p = [tuple(q) for q in line]
    cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) < 0:
        p.reverse()
    out = []
    while len(p) > 3:
        for i in range(len(p)):
            a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]
            if cross(a, b, c) > 0 and not any(min(cross(a, b, q), cross(b, c, q), cross(c, a, q)) > 0 for q in p if q not in (a, b, c)):
                out.append((a, b, c))
                p.pop(i)
                break
        else:
            raise ValueError("the outline crosses itself")
    return out + [tuple(p)]


# ---------------------------------------------------------------- helm
SIDES = 12
MID = .004  # the head's middle, forward
RINGS = [(1.798, .124, .146), (1.846, .113, .133), (1.884, .080, .094), (1.905, .030, .036)]


def ring(y, rx, rz, drop=0.0):
    a = [2 * np.pi * i / SIDES for i in range(SIDES)]
    return [np.array([rx * np.sin(t), y - drop * (1 - np.cos(t)) / 2, MID + rz * np.cos(t)]) for t in a]


helm = Piece()
low = [ring(1.755, .128, .150, .045), ring(1.798, .129, .151, .030)]  # the gold band hangs lower behind
shell = [ring(1.798, *RINGS[0][1:], .030)] + [ring(*r) for r in RINGS[1:]]
for i in range(SIDES):
    k, t = (i + 1) % SIDES, 2 * np.pi * (i + .5) / SIDES
    o = (np.sin(t), .3, np.cos(t))
    helm.face([low[0][i], low[0][k], low[1][k], low[1][i]], "gold", HEAD, o)
    helm.face([low[1][i], low[1][k], shell[0][k], shell[0][i]], "gold", HEAD, (0, 1, 0))
    inner = [p * (.94, 1, .94) for p in (low[0][i], low[0][k])]
    helm.face([low[0][i], low[0][k], inner[1], inner[0]], "gold", HEAD, (0, -1, 0))
    for a, b in zip(shell, shell[1:]):
        helm.face([a[i], a[k], b[k], b[i]], "silver", HEAD, o)
helm.face(shell[-1], "silver", HEAD, (0, 1, 0))


def front(x, y, off):
    """A point on the front of the dome (or the band), a little in front of it."""
    ys = [1.755, 1.798] + [r[0] for r in RINGS[1:]]
    rx, rz = np.interp(y, ys, [.128, .129] + [r[1] for r in RINGS[1:]]), np.interp(y, ys, [.150, .151] + [r[2] for r in RINGS[1:]])
    return np.array([x, y, MID + rz - abs(x) / (rx * np.sin(np.pi / 6)) * rz * (1 - np.cos(np.pi / 6)) + off])


blade = [(0.017, 1.758), (0.021, 1.798), (.030, 1.846), (.0145, 1.872), (0, 1.889)]  # half width of the gold blade up the forehead
for (w0, y0), (w1, y1) in zip(blade, blade[1:]):
    for s in (1, -1):
        helm.face([front(0, y0, .009), front(s * w0, y0, .005), front(s * w1, y1, .005), front(0, y1, .009)], "gold", HEAD, (0, .3, 1))
        helm.face([front(s * w0, y0, .005), front(s * w1, y1, .005), front(s * w1, y1, -.01), front(s * w0, y0, -.01)], "gold", HEAD, (s, 0, 0))
nose = [(.017, 1.760, .163), (.0095, 1.738, .160), (.0125, 1.690, .166)]
for (w0, y0, z0), (w1, y1, z1) in zip(nose, nose[1:]):
    helm.face([(-w0, y0, z0), (w0, y0, z0), (w1, y1, z1), (-w1, y1, z1)], "gold", HEAD, (0, 0, 1))
    helm.face([(-w0, y0, z0 - .010), (w0, y0, z0 - .010), (w1, y1, z1 - .010), (-w1, y1, z1 - .010)], "dark", HEAD, (0, 0, -1))
    for s in (1, -1):
        helm.face([(s * w0, y0, z0), (s * w1, y1, z1), (s * w1, y1, z1 - .010), (s * w0, y0, z0 - .010)], "gold", HEAD, (s, 0, 0))
w, y, z = nose[-1]
helm.face([(-w, y, z), (w, y, z), (w, y, z - .010), (-w, y, z - .010)], "gold", HEAD, (0, -1, 0))
for s in (1, -1):  # cheek guards, gold along the front edge
    def cheek(z, y, s=s):
        return s * np.interp(z, [-.03, .03, .115], [.120, .117, .096])
    edge = [(.088, 1.770), (.112, 1.690), (.080, 1.596)]
    helm.plate([edge[0], edge[1], edge[2], (.022, 1.668), (-.012, 1.748)], cheek, .010, "dark", HEAD)
    helm.strip(edge, [.018, .020, .006], cheek, .017, "gold", HEAD)
helm.into("Helm", HELM)

# The wings, traced from the picture: pixels there to metres here.
PX = .00066


def trace(*pts):
    return [(.004 - (x - 22) * PX * 1.15, 1.772 + (560 - y) * PX) for x, y in pts]


for name, s in (("HelmHorn", -1), ("HelmHorn.001", 1)):
    wing = Piece()
    lean = lambda off: lambda z, y: s * (.133 + .10 * max(y - 1.80, 0) + .85 * max(.004 - z, -.012) + off)  # the feathers open outward, so they show from the front
    wing.plate(trace((6, 362), (45, 300), (82, 312), (40, 380), (38, 478), (20, 478)), lean(0), .009, "silver", HEAD)
    wing.plate(trace((8, 362), (45, 250), (123, 160), (112, 228), (84, 306), (38, 380)), lean(.002), .009, "silver", HEAD)
    wing.plate(trace((44, 300), (48, 235), (137, 78), (125, 145), (92, 238)), lean(-.002), .009, "silver", HEAD)
    wing.plate(trace((46, 245), (46, 195), (60, 142), (165, 0), (152, 50), (122, 128)), lean(.002), .009, "silver", HEAD)
    wing.strip(trace((46, 292), (123, 160)), [.007, .003], lean(.002), .013, "gold", HEAD)
    wing.strip(trace((48, 238), (137, 78)), [.007, .003], lean(0), .014, "gold", HEAD)
    wing.strip(trace((18, 560), (24, 475), (6, 361), (46, 250), (46, 195), (61, 141), (165, 0)), [.013, .012, .011, .011, .011, .010, .002], lean(0), .018, "gold", HEAD)
    wing.plate(trace((18, 500), (48, 556), (24, 640), (-6, 560)), lean(.001), .022, "gold", HEAD)
    wing.into(name, HELM)

# ---------------------------------------------------------------- face, as the game's own player model has it: flat black eyes, a low nose, no brows and no mouth
man = next(m for m in g["meshes"] if m["name"].startswith("Mannequin"))
bare_skin = next(p for p in man["primitives"] if g["materials"][p["material"]]["name"] == "Skin")
head = G.acc(bare_skin["attributes"]["POSITION"])[G.acc(bare_skin["indices"]).reshape(-1, 3)].astype(float)
head = head[(np.abs(head[:, :, 0]).max(1) < .15) & (head[:, :, 1].min(1) > 1.5)]


def on_face(x, y, off):
    """The point of his face straight behind (x, y), and a little in front of it."""
    best = 0.0
    for a, b, c in head:
        m = np.array([b[:2] - a[:2], c[:2] - a[:2]]).T
        if abs(np.linalg.det(m)) > 1e-10:
            u, v = np.linalg.solve(m, np.array([x, y]) - a[:2])
            if u > -1e-6 and v > -1e-6 and u + v < 1 + 1e-6:
                best = max(best, a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2]))
    assert best > .05, "no face there"
    return np.array([x, y, best + off])


g["materials"].append({"doubleSided": True, "name": "EyeBlack", "pbrMetallicRoughness": {"baseColorFactor": [0, 0, 0, 1], "metallicFactor": 0, "roughnessFactor": 1}})
BLACK = len(g["materials"]) - 1
for name, s in (("Eye", -1), ("Eye.001", 1)):
    eye = Piece()
    IN, OUT, PEAK, EYE_Y, TALL = .0155, .0600, .0360, 1.7170, .0105  # a diamond, its corners level
    cols = []
    for x in np.linspace(IN, OUT, 13):
        h = TALL * float(np.interp(x, [IN, PEAK, OUT], [0, 1, 0]))
        cols.append((on_face(s * x, EYE_Y + h, .0025), on_face(s * x, EYE_Y - h, .0025)))
    for (t0, b0), (t1, b1) in zip(cols, cols[1:]):
        eye.face([t0, t1, b1, b0], "black", HEAD, (0, 0, 1))
    eye.into(name, BLACK)
bump = Piece()
root, tip = on_face(0, 1.738, .001), on_face(0, 1.674, .018)
for s in (1, -1):
    side = on_face(s * .017, 1.668, -.002)
    bump.face([root, tip, side], "skin", HEAD, (s, 0, .5))
    bump.face([tip, side, on_face(0, 1.664, -.002)], "skin", HEAD, (0, -1, .3))
bump.n = [n if n[1] > -.3 else np.array([0, 0, 1.0]) for n in bump.n]  # lit like the face: a dark underside looks like a mouth from afar
bump.into("Nose", next(i for i, m in enumerate(g["materials"]) if m["name"] == "NeitiznotHelm"))

# ---------------------------------------------------------------- d'hide body
man = next(m for m in g["meshes"] if m["name"].startswith("Mannequin"))
mat = {m["name"]: i for i, m in enumerate(g["materials"])}
old = next(p for p in man["primitives"] if p["material"] == mat["BlackDhide"])
pos, idx = G.acc(old["attributes"]["POSITION"]), G.acc(old["indices"]).reshape(-1, 3)
far = np.abs(pos[idx].mean(1)[:, 0])
bare = far > .20  # his arms: skin now, the vest is only the body
top = pos[idx][:, :, 1].max(1) > 1.505
nape = ~bare & top & (far < .12)  # what stood up round his neck is neck now
gone = ~bare & ~nape & (far > .115) & (pos[idx].mean(1)[:, 1] > 1.38)  # shoulders that would stick out of the sleeves
every = idx[bare]  # to measure the arms by
bare |= nape
bare &= nape | (np.abs(pos[idx][:, :, 0]).max(1) > .325)  # nothing needed inside the sleeves
gone |= ~bare & (far > .20)
print("bare arms: %d triangles, body under the vest: %d" % (bare.sum(), (~bare).sum()))
faces = lambda base, tris, material: dict(base, material=material, indices=W.acc(tris.reshape(-1, 1).astype(np.uint16), "SCALAR", 34963))
of = {g["materials"][p["material"]]["name"]: p for p in man["primitives"]}
skin, plate, boots = of["Skin"], of["RunePlate"], of["Boots"]
tri = G.acc(skin["indices"]).reshape(-1, 3)
hand = np.abs(G.acc(skin["attributes"]["POSITION"])[tri][:, :, 0]).min(1) > .70
part("BareArms", [faces(old, idx[bare & ~nape], mat["Skin"]), faces(skin, tri[hand], mat["Skin"])])
part("OwnBoots", [boots])
part("MysticGloves", [faces(skin, tri[hand], plain("MysticGloves", "b9b9bd"))])
blue = plain("MysticBoots", "3d5c82")
shin = G.acc(plate["indices"]).reshape(-1, 3)
shin = shin[G.acc(plate["attributes"]["POSITION"])[shin][:, :, 1].max(1) < .53]  # no thighs: they would come through the skirt
part("MysticBoots", [faces(plate, shin, blue), dict(boots, material=blue)])
neck = faces(old, idx[nape], mat["Skin"])
skin["indices"] = W.acc(tri[~hand].reshape(-1, 1).astype(np.uint16), "SCALAR", 34963)
old["indices"] = W.acc(idx[~bare & ~gone].reshape(-1, 1).astype(np.uint16), "SCALAR", 34963)
man["primitives"] = [skin, neck]
part("UnderVest", [old])


def cut(tris, axis, at):
    """Where a flat cut goes through the mesh."""
    out = []
    for t in tris:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            p, q = pos[t[a]], pos[t[b]]
            if (p[axis] - at) * (q[axis] - at) < 0:
                out.append(p + (q - p) * (at - p[axis]) / (q[axis] - p[axis]))
    return np.array(out)


SPINE = [(1.03, "DEF-hips"), (1.12, "DEF-spine.001"), (1.245, "DEF-spine.002"), (1.38, "DEF-spine.003")]


def body_weight(p):
    ys = [y for y, _ in SPINE]
    w = {b: float(np.interp(p[1], ys, np.eye(4)[i])) for i, (_, b) in enumerate(SPINE)}
    s = .45 * step(.09, .18, abs(p[0])) * step(1.36, 1.47, p[1])
    w = {b: x * (1 - s) for b, x in w.items()}
    w["DEF-shoulder.L" if p[0] > 0 else "DEF-shoulder.R"] = s
    return w


vest = Piece()
SEG = 16
rows = []
#        height, half width, front, back: at least this, and always outside the body underneath
for y, hx, zf, zb in ((1.000, .158, .134, .132), (1.040, .150, .134, .124), (1.150, .146, .134, .112), (1.250, .168, .142, .130), (1.350, .184, .150, .146), (1.430, .180, .146, .150), (1.490, .150, .112, .135), (1.530, .100, .066, .108)):
    c = cut(idx[~bare], 1, y)
    if len(c) and y < 1.45:
        c = c[np.abs(c[:, 0]) < .19]
        hx, zf, zb = max(hx, np.abs(c[:, 0]).max() + .010), max(zf, c[:, 2].max() + .010), max(zb, min(-c[:, 2].min() + .006, .152))
    row = []
    for i in range(SEG + 1):
        a = 2 * np.pi * (i / SEG - .5)
        sx, cz = np.sin(a), np.cos(a)
        r = (abs(sx) ** 2.7 + abs(cz) ** 2.7) ** (-1 / 2.7)
        row.append((np.array([hx * sx * r, y, (zf if cz > 0 else zb) * cz * r]), ((.002 + .996 * i / SEG) * VEST / N, (Y1 - y) / (Y1 - Y0))))
    rows.append(row)
for a, b in zip(rows, rows[1:]):
    for i in range(SEG):
        q = [a[i], a[i + 1], b[i + 1], b[i]]
        m = np.mean([p for p, _ in q], 0)
        vest.face([p for p, _ in q], None, body_weight, (m[0], .02, m[2]), [t for _, t in q])
for a, d in ((rows[0], 1), (rows[-1], -1)):  # turned-in edges
    for i in range(SEG):
        p, q = a[i][0], a[i + 1][0]
        vest.face([p, q, q * (.88, 1, .88) + (0, .012 * d, 0), p * (.88, 1, .88) + (0, .012 * d, 0)], "black", body_weight, (0, -d, 0))


def sleeve(s, stations, color, weigh, n=8, on=None):
    """A tube round an arm. stations: how far out, extra room, and the least height and depth."""
    rs = []
    for x, room, least in stations:
        c = cut(every if x > .21 else idx, 0, s * x)
        lo, hi = c[:, 1:].min(0), c[:, 1:].max(0)
        mid, r = (lo + hi) / 2, np.maximum((hi - lo) / 2 + room, least)
        if x < .24:
            mid, r = np.array([1.440, -.052]), np.array(least)
        rs.append([np.array([s * x, mid[0] + r[0] * np.sin(2 * np.pi * (i + .5) / n) * 1.05, mid[1] + r[1] * np.cos(2 * np.pi * (i + .5) / n) * 1.05]) for i in range(n)])
    for a, b in zip(rs, rs[1:]):
        for i in range(n):
            k = (i + 1) % n
            m = (a[i] + a[k] + b[i] + b[k]) / 4 - (np.mean(a, 0) + np.mean(b, 0)) / 2
            (on or vest).face([a[i], a[k], b[k], b[i]], color, weigh, m)
    for a, o in ((rs[0], -s), (rs[-1], s)):  # rims
        c = np.mean(a, 0)
        for i in range(n):
            k = (i + 1) % n
            (on or vest).face([a[i], a[k], c + (a[k] - c) * .8, c + (a[i] - c) * .8], color, weigh, (o, 0, 0))


for s, S in ((1, "L"), (-1, "R")):
    def shoulder(p, S=S):
        t = step(.150, .250, abs(p[0]))
        return {"DEF-upper_arm." + S: t, "DEF-shoulder." + S: (1 - t) * .6, "DEF-spine.003": (1 - t) * .4}
    sleeve(s, [(.150, 0, (.082, .080)), (.205, 0, (.094, .094)), (.270, .014, (.088, .092)), (.352, .016, (.084, .090))], "red", shoulder)
    sleeve(s, [(.612, .007, (.03, .03)), (.665, .007, (.03, .03)), (.728, .007, (.03, .03))], "steel", {"DEF-forearm." + S: 1.0})
    # His arms are stiff pieces with a gap at the elbow, which the old black sleeves hid.
    c = np.concatenate([cut(every, 0, s * .445), cut(every, 0, s * .487)])
    mid, half = (c.max(0) + c.min(0)) / 2, (c.max(0) - c.min(0)) / 2 * .97
    mid[0], half[0] = s * .466, .050
    ball = [[mid + half * (np.sin(b) * np.cos(a), np.sin(a) * np.sin(b), np.cos(b)) for a in 2 * np.pi * np.arange(8) / 8] for b in np.pi * np.arange(6) / 5]
    for a, b in zip(ball, ball[1:]):
        for i in range(8):
            q = [a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]]
            for t in (q[:3], [q[0], q[2], q[3]]):
                vest.face(t, "skin", {"DEF-upper_arm." + S: .5, "DEF-forearm." + S: .5}, np.mean(q, 0) - mid)
vest.into("HelmFin", BODY, "DhideBody")

# ---------------------------------------------------------------- d'hide legs
legs = Piece()
ROUND = 12
#        height, middle and half width, middle and half depth
TUBE = [(.095, .083, .046, -.044, .052), (.138, .087, .046, -.048, .058), (.160, .088, .054, -.050, .066), (.230, .091, .060, -.050, .072), (.330, .094, .065, -.046, .078), (.430, .096, .064, -.022, .077),
        (.500, .095, .062, 0, .072), (.560, .094, .063, .012, .074), (.660, .097, .072, .014, .088), (.780, .095, .078, .006, .098), (.880, .088, .081, 0, .108), (.960, .080, .076, -.002, .108)]


def leg_weight(p):
    b = "L" if p[0] > 0 else "R"
    hip, knee = step(.86, .99, p[1]), step(.585, .475, p[1])
    other = .5 * step(.03, 0, abs(p[0])) * step(.76, .86, p[1])  # the crotch belongs to both
    w = {"DEF-hips": hip, "DEF-thigh." + b: (1 - hip) * (1 - knee) * (1 - other), "DEF-shin." + b: (1 - hip) * knee}
    w["DEF-thigh." + ("R" if b == "L" else "L")] = (1 - hip) * (1 - knee) * other
    return w


def hoop(y, mx, hx, zf, zb, s, power=2.3):
    out = []
    for i in range(ROUND + 1):
        a = 2 * np.pi * (i / ROUND - .5)
        k = (abs(np.sin(a)) ** power + abs(np.cos(a)) ** power) ** (-1 / power)
        out.append((np.array([s * (mx + hx * np.sin(a) * k), y, (zf if np.cos(a) > 0 else zb) * np.cos(a) * k]), ((.002 + .996 * i / ROUND) * VEST / N, (L1 - y) / (L1 - L0))))
    return out


def wrap(hoops, middle):
    for a, b in zip(hoops, hoops[1:]):
        c = np.mean([p for p, _ in a[:-1] + b[:-1]], 0)
        for i in range(ROUND):
            q = [a[i], a[i + 1], b[i + 1], b[i]]
            o = np.mean([p for p, _ in q], 0) - c
            legs.face([p for p, _ in q], None, leg_weight if middle is None else middle, (o[0], 0, o[2]), [t for _, t in q])


for s in (1, -1):
    tube = []
    for y, mx, hx, mz, hz in TUBE:
        tube.append([(p + (0, 0, mz), t) for p, t in hoop(y, mx, hx, hz, hz, s)])
    wrap(tube, None)
    foot = [p for p, _ in tube[0]]
    c = np.mean(foot[:-1], 0)
    for a, b in zip(foot, foot[1:]):  # turned in at the ankle
        legs.face([a, b, c + (b - c) * .75 + (0, .012, 0), c + (a - c) * .75 + (0, .012, 0)], "black", leg_weight, (0, -1, 0))


def seat_weight(p):
    t = .55 * step(.97, .84, p[1])
    l = .5 + .5 * float(np.clip(p[0] / .10, -1, 1))
    return {"DEF-hips": 1 - t, "DEF-thigh.L": t * l, "DEF-thigh.R": t * (1 - l)}


seat = [hoop(y, 0, hx, zf, zb, 1) for y, hx, zf, zb in ((.835, .140, .084, .088), (.880, .163, .108, .110), (.950, .160, .116, .118), (1.020, .148, .118, .114))]
wrap(seat, seat_weight)
for a, b in zip(seat[0], seat[0][1:]):
    legs.face([a[0], b[0], np.array([0, .815, 0])], "black", seat_weight, (0, -1, 0))
legs.into("DhideLegs", CHAPS)

# ---------------------------------------------------------------- mystic robes
robe = Piece()
wide = [[(p * (1.03, 1, 1.03), (u, y / 2)) for p, (u, y) in row] for row in rows]
for a, b in zip(wide, wide[1:]):
    for i in range(SEG):
        q = [a[i], a[i + 1], b[i + 1], b[i]]
        m = np.mean([p for p, _ in q], 0)
        robe.face([p for p, _ in q], None, body_weight, (m[0], .02, m[2]), [t for _, t in q])
for i in range(SEG):
    p, q = wide[-1][i][0], wide[-1][i + 1][0]
    robe.face([p, q, q * (.88, 1, .88) - (0, .012, 0), p * (.88, 1, .88) - (0, .012, 0)], "white", body_weight, (0, 1, 0))
for s, S in ((1, "L"), (-1, "R")):
    def arm(p, S=S):
        t, e = step(.150, .250, abs(p[0])), step(.42, .51, abs(p[0]))
        return {"DEF-forearm." + S: e, "DEF-upper_arm." + S: t * (1 - e), "DEF-shoulder." + S: (1 - t) * .6, "DEF-spine.003": (1 - t) * .4}
    sleeve(s, [(.150, 0, (.082, .080)), (.205, 0, (.094, .094)), (.270, .014, (.086, .090)), (.352, .014, (.080, .086)), (.440, .014, (.076, .080)), (.500, .014, (.078, .080))], "slate", arm, on=robe)
    sleeve(s, [(.490, .018, (.081, .084)), (.560, .02, (.092, .096)), (.665, .02, (.118, .124))], "blue", arm, on=robe)  # open and wide
    sleeve(s, [(.600, .006, (.03, .03)), (.735, .006, (.03, .03))], "blue", {"DEF-forearm." + S: 1.0}, on=robe)

    # The collar: flat on the shoulders, then a point that turns up and out.
    def collar(p, S=S):
        t = .55 * step(.07, .20, abs(p[0]))
        return {"DEF-spine.003": 1 - t, "DEF-shoulder." + S: t}
    fore = [(.050, 1.524, .096), (.125, 1.500, .142), (.205, 1.562, .062), (.285, 1.592, .020), (.345, 1.655, -.030), (.455, 1.628, -.055)]
    back = [(.050, 1.572, -.112), (.130, 1.566, -.142), (.205, 1.575, -.120), (.285, 1.606, -.090), (.350, 1.672, -.072), (.455, 1.628, -.055)]
    fore, back = ([np.array(p) * (s, 1, 1) for p in e] for e in (fore, back))
    for i in range(5):
        for lower in (0, 1):
            d = np.array([0, -.016 * lower, 0])
            robe.face([fore[i] + d, fore[i + 1] + d * (i < 4), back[i + 1] + d * (i < 4), back[i] + d], "white", collar, (0, 1 - 2 * lower, 0))
        for e, o in ((fore, 1), (back, -1)):
            robe.face([e[i], e[i + 1], e[i + 1] - (0, .016 * (i < 4), 0), e[i] - (0, .016, 0)], "white", collar, (0, 0, o))
    front_top = wide[-1]
    robe.face([fore[0], fore[1], (s * .128, 1.440, .150), (s * .046, 1.440, .160)], "white", collar, (0, 0, 1))  # runs down into the lapel
robe.face([(-.050, 1.572, -.112), (.050, 1.572, -.112), (.050, 1.500, -.135), (-.050, 1.500, -.135)], "white", {"DEF-spine.003": 1.0}, (0, 0, -1))
robe.into("MysticTop", ROBE)


def skirt_weight(p):
    low = step(.98, .45, p[1]) * .72
    shin = step(.52, .22, p[1]) * .30
    left = .5 + .5 * np.clip(p[0] / .13, -1, 1)
    w = {"DEF-hips": 1 - low}
    for b, x in (("L", left), ("R", 1 - left)):
        w["DEF-thigh." + b], w["DEF-shin." + b] = low * x * (1 - shin), low * x * shin
    return w


skirt = Piece()
SK = [(1.006, .146, .134, .126), (.930, .186, .166, .152), (.780, .230, .216, .178), (.600, .266, .262, .206), (.420, .288, .292, .232), (.250, .312, .318, .262)]
hoops = []
for y, hx, zf, zb in SK:
    a = [2 * np.pi * (i / SEG - .5) for i in range(SEG + 1)]
    hoops.append([(np.array([hx * np.sin(k), y, (zf if np.cos(k) > 0 else zb) * np.cos(k)]), ((.002 + .996 * i / SEG) * VEST / N, .502 + .496 * (SK[0][0] - y) / (SK[0][0] - SK[-1][0]))) for i, k in enumerate(a)])
for a, b in zip(hoops, hoops[1:]):
    for i in range(SEG):
        q = [a[i], a[i + 1], b[i + 1], b[i]]
        m = np.mean([p for p, _ in q], 0)
        skirt.face([p for p, _ in q], None, skirt_weight, (m[0], .1, m[2]), [t for _, t in q])
for i in range(SEG):  # the fur along the hem
    a, b = hoops[-1][i][0], hoops[-1][i + 1][0]
    for k in range(3):
        p, q = a + (b - a) * k / 3, a + (b - a) * (k + 1) / 3
        m = (p + q) / 2
        tip = m * (1.13, 1, 1.13) - (0, .020 + .022 * ((i + k) % 2), 0)
        skirt.face([p + (0, .012, 0), q + (0, .012, 0), tip], "fur", skirt_weight, (m[0], .2, m[2]))
        skirt.face([p * (.97, 1, .97), q * (.97, 1, .97), tip], "fur", skirt_weight, (0, -1, 0))
skirt.into("MysticSkirt", ROBE)

def drop(names):
    """Takes parts out of the file for good and renumbers what is left."""
    lose = {i for i, n in enumerate(g["nodes"]) if n.get("name") in names}
    assert len(lose) == len(names) and not any(g["nodes"][i].get("children") for i in lose)
    new = {o: k for k, o in enumerate(i for i in range(len(g["nodes"])) if i not in lose)}
    gone = {g["nodes"][i]["mesh"] for i in lose}
    mesh = {o: k for k, o in enumerate(i for i in range(len(g["meshes"])) if i not in gone)}
    g["nodes"] = [n for i, n in enumerate(g["nodes"]) if i not in lose]
    g["meshes"] = [m for i, m in enumerate(g["meshes"]) if i not in gone]
    for n in g["nodes"]:
        if "children" in n:
            n["children"] = [new[c] for c in n["children"] if c in new]
        if "mesh" in n:
            n["mesh"] = mesh[n["mesh"]]
    for sc in g["scenes"]:
        sc["nodes"] = [new[c] for c in sc["nodes"] if c in new]
    for sk in g["skins"]:
        sk["joints"] = [new[j] for j in sk["joints"]]
        if "skeleton" in sk:
            sk["skeleton"] = new[sk["skeleton"]]
    for a in g.get("animations", []):
        for c in a["channels"]:
            c["target"]["node"] = new[c["target"]["node"]]


drop({"Brow", "Brow.001", "Mouth", "Pupil", "Pupil.001"})
W.save(dest)
