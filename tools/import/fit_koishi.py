"""Puts Miy's Koishi Komeiji (an MMD model, .pmx) onto the game's bones, with her third eye and its cords.
  python -I tools/import/fit_koishi.py "<folder of the model>" assets/fighters/koishi.glb
Needs numpy and Pillow. The model's file isn't changed. The .glb is read first: how its bones are turned, and where the spine is, stay
as they are (any earlier koishi.glb will do), the rest is measured from the model. Its arms are raised into a T-pose.
What hangs or floats gets bones of its own, moved by src/roster/parts/koishi_look.gd: third_eye, cord_<which>.<n> (ropes, held at both
ends), and hair_*, skirt_*, sleeve_*, bow_* .<n> (chains that hang). The layers that the model keeps hidden (underwear, skin under her
clothes, cat ears, tears) stay out, also of the pictures."""
import io
import os
import re
import site
import struct
import sys

sys.path.append(site.getusersitepackages())
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb  # noqa: E402

SRC, OUT = sys.argv[1:3]
TALL = 1.62


class Pmx:
    """What is needed of a PMX 2.0 file."""

    def __init__(self, path):
        self.d, self.o = open(path, "rb").read(), 8
        assert self.d[:4] == b"PMX "
        self.g = [self.u("B") for _ in range(self.u("B"))]  # text, extra uv, then how many bytes an index has: vertex, texture, material, bone, morph, body
        for _ in range(4):
            self.text()
        n = self.u("i")
        self.pos, self.nor, self.uv = np.zeros((n, 3)), np.zeros((n, 3)), np.zeros((n, 2))
        self.bi, self.bw = np.full((n, 4), -1), np.zeros((n, 4))
        for i in range(n):
            x = self.u("8f")
            self.pos[i], self.nor[i], self.uv[i] = x[:3], x[3:6], x[6:]
            self.o += 16 * self.g[1]
            t = self.u("B")
            if t == 0:
                self.bi[i, 0], self.bw[i, 0] = self.index(5), 1
            elif t in (1, 3):
                self.bi[i, 0], self.bi[i, 1], w = self.index(5), self.index(5), self.u("f")
                self.bw[i, :2] = w, 1 - w
                self.o += 36 * (t == 3)
            else:
                self.bi[i] = [self.index(5) for _ in range(4)]
                self.bw[i] = self.u("4f")
            self.o += 4
        n = self.u("i")
        self.idx = np.array([self.index(2, True) for _ in range(n)]).reshape(-1, 3)
        self.tex = [self.text().replace("\\", "/") for _ in range(self.u("i"))]
        self.mats, at = [], 0
        for _ in range(self.u("i")):
            name = self.text()
            self.text()
            self.o += 44
            flag = self.u("B")
            self.o += 20
            tex = self.index(3)
            self.index(3)
            self.o += 1
            if self.u("B"):
                self.o += 1
            else:
                self.index(3)
            self.text()
            k = self.u("i") // 3
            self.mats.append({"name": name, "two": flag & 1, "tex": self.tex[tex] if tex >= 0 else None, "tris": self.idx[at:at + k]})
            at += k
        self.at, self.names, self.parent = [], [], []
        for _ in range(self.u("i")):
            name = self.text()
            self.text()
            p, parent = np.array(self.u("3f")), self.index(5)
            self.o += 4
            f = self.u("H")
            if f & 1:
                self.index(5)
            else:
                self.o += 12
            if f & 0x300:
                self.index(5)
                self.o += 4
            self.o += 12 * bool(f & 0x400) + 24 * bool(f & 0x800) + 4 * bool(f & 0x2000)
            if f & 0x20:
                self.index(5)
                self.o += 8
                for _ in range(self.u("i")):
                    self.index(5)
                    if self.u("B"):
                        self.o += 24
            self.at.append(p)
            self.names.append(name)
            self.parent.append(parent)

    def u(self, f):
        r = struct.unpack_from("<" + f, self.d, self.o)
        self.o += struct.calcsize("<" + f)
        return r if len(r) > 1 else r[0]

    def text(self):
        n = self.u("i")
        self.o += n
        return self.d[self.o - n:self.o].decode("utf-8" if self.g[0] else "utf-16-le", "replace")

    def index(self, kind, vertex=False):
        return self.u({1: "B" if vertex else "b", 2: "H" if vertex else "h", 4: "i"}[self.g[kind]])


path = next(os.path.join(p, f) for p, _, all_ in os.walk(SRC) for f in all_ if f.lower().endswith(".pmx"))
m = Pmx(path)
AT = np.array(m.at)
ID = {n: i for i, n in reversed(list(enumerate(m.names)))}
SCALE = TALL / np.ptp(m.pos[:, 1])
LOW = m.pos[:, 1].min()


def game(p):
    """From the model's space (it faces -Z) to the game's."""
    return (np.asarray(p) - [0, LOW, 0]) * [SCALE, SCALE, -SCALE] - [0, 0, 0.037]


# --------------------------------------------------------------------------------------------------- which bone goes where
SIDES = (("左", "L", 1), ("右", "R", -1))
to = {}  # its bone -> [[bone of the game, share], ...]
place = {}  # bone of the game -> where, in the model's space
parent = {}  # only of the new bones


def give(names, bone):
    for n in names:
        to[ID[n]] = [[bone, 1.0]]


give(["下半身"], "DEF-hips")
give(["上半身2"], "DEF-spine.003")
give(["首"], "DEF-neck")
give(["頭", "左目", "右目", "舌", "舌ボーン", "左ハイライト", "右ハイライト", "ぼうし"] + ["帽子つば%d" % i for i in range(1, 9)], "DEF-head")
give(["サードボーン", "瞳"], "third_eye")
for jp, s, _ in SIDES:
    give([jp + "肩", jp + "襟前", jp + "襟後"], "DEF-shoulder." + s)
    give([jp + n for n in ("腕", "腕捩", "腕捩1", "腕捩2", "腕捩3")], "DEF-upper_arm." + s)
    give([jp + n for n in ("ひじ", "手捩", "手捩1", "手捩2", "手捩3")], "DEF-forearm." + s)
    to[ID[jp + "ひじ+"]] = [["DEF-upper_arm." + s, 0.5], ["DEF-forearm." + s, 0.5]]
    give([jp + "手首"], "DEF-hand." + s)
    give([jp + "足"], "DEF-thigh." + s)
    give([jp + "ひざ", jp + "足ハート"], "DEF-shin." + s)
    give([jp + "足首"], "DEF-foot." + s)
    give([jp + "足つま先"], "DEF-toe." + s)
    for a, b in (("肩", "shoulder"), ("腕", "upper_arm"), ("ひじ", "forearm"), ("手首", "hand"), ("足", "thigh"), ("ひざ", "shin"), ("足首", "foot"), ("足つま先", "toe")):
        if b != "shoulder":
            place["DEF-%s.%s" % (b, s)] = ID[jp + a]
    for a, b, n in (("親指", "thumb", "０１２"), ("人指", "f_index", "１２３"), ("中指", "f_middle", "１２３"), ("薬指", "f_ring", "１２３"), ("小指", "f_pinky", "１２３")):
        for i in range(3):
            give([jp + a + n[i]], "DEF-%s.%02d.%s" % (b, i + 1, s))
            place["DEF-%s.%02d.%s" % (b, i + 1, s)] = ID[jp + a + n[i]]


def chain(name, bones, above):
    for i, b in enumerate(bones):
        n = "%s.%d" % (name, i + 1)
        to.setdefault(b, [[n, 1.0]])
        place[n], parent[n] = b, above if i == 0 else "%s.%d" % (name, i)


used = np.zeros(len(AT), bool)
used[np.unique(m.bi[m.bw > 0])] = True
strands = {}
for i, n in enumerate(m.names):
    k = re.fullmatch(r"(.*(?:髪|リボン)右?\d?)_(\d)_1", n)
    if k and used[i]:
        strands.setdefault(k[1], []).append(i)
for i, (n, bones) in enumerate(strands.items()):
    if n == "帽子リボン":
        chain("bow_hat", bones, "DEF-head")
    elif n == "襟リボン":
        chain("bow_collar", bones, "DEF-spine.003")
    else:
        chain("hair_%02d" % i, bones, "DEF-head")
for k in range(8):
    chain("skirt_%d" % k, [ID["スカート_%d_%d" % (i, k)] for i in range(5)], "DEF-hips")
    for jp, s, _ in SIDES:
        give(["%s袖_0_%d" % (jp, k)], "DEF-forearm." + s)
        chain("sleeve_%s%d" % (s, k), [ID["%s袖_%d_%d" % (jp, i, k)] for i in (1, 2)], "DEF-forearm." + s)
# The cords. Those to her ankles have more bones than they need: what was tied to one that goes is shared by its neighbours.
CORDS = {"eye_L": ("コード左%d", range(1, 11), "DEF-spine.003"), "eye_R": ("コード右%d", range(1, 14), "DEF-spine.003"),
         "leg_L": ("左足コード%d", (1, 3, 5, 7, 9, 12, 14, 16, 18, 20, 22, 24, 26, 27), "DEF-hips"),
         "leg_R": ("右足コード%d", (1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 20, 21, 23, 25), "DEF-hips")}
for name, (jp, keep, above) in CORDS.items():
    kept = [ID[jp % i] for i in keep]
    for i, b in enumerate(kept):  # Not one below the other: the rope puts each of them itself.
        n = "cord_%s.%d" % (name, i + 1)
        to[b] = [[n, 1.0]]
        place[n], parent[n] = b, above
    for i in range(keep[0], keep[-1] + 1):
        b = ID[jp % i]
        if b not in kept:
            j = next(j for j, k in enumerate(keep) if k > i)
            a, c = kept[j - 1], kept[j]
            x = np.linalg.norm(AT[b] - AT[a]) / (np.linalg.norm(AT[b] - AT[a]) + np.linalg.norm(AT[c] - AT[b]))
            to[b] = [["cord_%s.%d" % (name, j), 1 - x], ["cord_%s.%d" % (name, j + 1), x]]
place["third_eye"], parent["third_eye"] = ID["サードボーン"], "DEF-spine.003"

# ------------------------------------------------------------------------------------------------------- arms out: a T-pose
R, T = np.tile(np.eye(3), (len(AT), 1, 1)), np.zeros((len(AT), 3))


def below(b):
    out = [b]
    for i in out:
        out += [k for k, p in enumerate(m.parent) if p == i]
    return out


for jp, s, sign in SIDES:
    arm, elbow, wrist = ID[jp + "腕"], ID[jp + "ひじ"], ID[jp + "手首"]
    for a, b in ((arm, elbow), (elbow, wrist), (wrist, ID[jp + "中指１"])):
        now = R @ AT[:, :, None]
        now = now[:, :, 0] + T
        d = (now[b] - now[a]) * [sign, 1, 1]
        w = -np.arctan2(d[1], d[0]) * sign
        r = np.array([[np.cos(w), -np.sin(w), 0], [np.sin(w), np.cos(w), 0], [0, 0, 1]])
        for k in below(a):
            R[k], T[k] = r @ R[k], r @ (T[k] - now[a]) + now[a]
        if a == elbow:  # The sleeve hangs on a bone beside the elbow; here it goes with the forearm.
            for k in below(ID[jp + "ひじ+"])[1:]:
                R[k], T[k] = r @ R[k], r @ (T[k] - now[a]) + now[a]
AT_T = np.einsum("nij,nj->ni", R, AT) + T
bi, bw = np.maximum(m.bi, 0), m.bw / m.bw.sum(1, keepdims=True)
pos = np.einsum("nk,nkij,nj->ni", bw, R[bi], m.pos) + np.einsum("nk,nki->ni", bw, T[bi])
nor = np.einsum("nk,nkij,nj->ni", bw, R[bi], m.nor)
pos, nor = game(pos), nor * [1, 1, -1]
nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
print("INFO in the model's file: %d triangles; from %.3f to %.3f m here" % (len(m.idx), pos[:, 1].min(), pos[:, 1].max()))

# ----------------------------------------------------------------------------------------------------------------- the bones
old = glb.Glb(OUT)
sk = old.g["skins"][0]
nodes = old.g["nodes"]
above = {nodes[c]["name"]: n["name"] for n in nodes for c in n.get("children", [])}
rest = np.linalg.inv(old.acc(sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
names = [nodes[j]["name"] for j in sk["joints"]]
world = {n: rest[i] for i, n in enumerate(names) if n == "root" or n.startswith("DEF-")}
parent = {n: above[n] if n != "root" else None for n in world} | parent
for n, b in place.items():
    t = world.get(n, np.eye(4)).copy()
    t[:3, 3] = game(AT_T[b])
    world[n] = t
order = []


def sort(n):
    order.append(n)
    for k in parent:
        if parent[k] == n:
            sort(k)


sort("root")
assert len(order) == len(parent)


def quat(r):
    w = np.sqrt(max(0, 1 + r[0, 0] + r[1, 1] + r[2, 2])) / 2
    if w > 0.1:
        q = np.array([(r[2, 1] - r[1, 2]) / 4 / w, (r[0, 2] - r[2, 0]) / 4 / w, (r[1, 0] - r[0, 1]) / 4 / w, w])
    else:
        i = int(np.argmax(np.diag(r)))
        j, k = (i + 1) % 3, (i + 2) % 3
        v = np.sqrt(max(0, 1 + r[i, i] - r[j, j] - r[k, k])) / 2
        q = np.zeros(4)
        q[i], q[j], q[k], q[3] = v, (r[j, i] + r[i, j]) / 4 / v, (r[k, i] + r[i, k]) / 4 / v, (r[k, j] - r[j, k]) / 4 / v
    return (q / np.linalg.norm(q)).tolist()


for n in order:  # Exactly a turn, whatever rounding did to it.
    u, _, v = np.linalg.svd(world[n][:3, :3])
    world[n][:3, :3] = u @ v
w = glb.Writer()
w.g["nodes"] = [{"name": "Rig", "children": [2]}, {"name": "Body", "mesh": 0, "skin": 0}]
w.g["scenes"][0]["nodes"] = [0, 1]
for i, n in enumerate(order):
    l = world[n] if parent[n] is None else np.linalg.inv(world[parent[n]]) @ world[n]
    kids = [2 + k for k, c in enumerate(order) if parent[c] == n]
    w.g["nodes"].append({"name": n, "translation": l[:3, 3].tolist(), "rotation": quat(l[:3, :3])} | ({"children": kids} if kids else {}))
bind = np.array([np.linalg.inv(world[n]).T for n in order]).astype(np.float32).reshape(-1, 16)
w.g["skins"] = [{"name": "Rig", "joints": list(range(2, 2 + len(order))), "inverseBindMatrices": w.acc(bind, "MAT4")}]

# ------------------------------------------------------------------------------------------------------------------- weights
share = np.zeros((len(pos), len(order)), np.float32)
low = np.clip((m.pos[:, 1] - 10.2) / 1.2, 0, 1)
low = low * low * (3 - 2 * low)
waist = ID["上半身"]
for k in range(4):
    for b in np.unique(m.bi[m.bw[:, k] > 0, k]):
        at = np.flatnonzero((m.bi[:, k] == b) & (m.bw[:, k] > 0))
        if b == waist:  # One bone of the model for two of the game.
            share[at, order.index("DEF-spine.001")] += bw[at, k] * (1 - low[at])
            share[at, order.index("DEF-spine.002")] += bw[at, k] * low[at]
        for n, x in to.get(b, []):
            share[at, order.index(n)] += bw[at, k] * x
joints = np.argsort(-share, axis=1)[:, :4]
weights = np.take_along_axis(share, joints, 1)

# --------------------------------------------------------------------------------------------------------------- what is drawn
LOOKS = [  # name, its materials, picture, what glTF needs to know
    ("skin", ["肌", "白目", "口内", "舌", "歯"], "hada", 0.6, {}),
    ("eyes", ["まゆ", "瞳", "ハイライト"], "morph", 0.25, {"alphaMode": "MASK", "alphaCutoff": 0.5}),
    ("eyeliner", ["アイライン"], "morph", 0.6, {"alphaMode": "BLEND"}),
    ("hair", ["髪"], "hair", 0.55, {}),
    ("hairback", ["髪後"], "hair", 0.55, {"alphaMode": "MASK", "alphaCutoff": 0.5, "doubleSided": True}),
    ("clothes", ["帽子", "帽子リボン", "ドロワ", "襟", "ボタン", "服", "スカート", "黒フリル", "ブーツ", "ブーツ底"], "huku", 0.8, {}),
    ("third_eye", ["サードアイ", "コード"], "morph", 0.35, {}),
]
uv = m.uv.copy()
skin_of = {a["name"]: a["tris"] for a in m.mats}
parts, seen = {}, {}
covered = np.array([n in ("DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-thigh.L", "DEF-thigh.R", "third_eye") for n in order])
for look, mats, pic, _, _ in LOOKS:
    tris = np.concatenate([skin_of[n] for n in mats])
    if look == "skin":  # Under the blouse and the bloomers there is nothing to see.
        y, inner = m.pos[:, 1], share[:, covered].sum(1) > 0.95
        gone = inner & (y > 7.6) & (y < 13.0) | (share[:, order.index("third_eye")] > 0.5)
        tris = tris[~gone[tris].all(1)]
    if look == "eyes":
        tris = tris[~(share[:, order.index("third_eye")] > 0.5)[tris].all(1)]  # Her third eye is shut.
    a, b, c = pos[tris[:, 0]], pos[tris[:, 1]], pos[tris[:, 2]]
    tris = tris[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-12]
    parts[look] = tris
    seen.setdefault(pic, []).append(tris)
folder = os.path.join(os.path.dirname(path), "tex")
pictures = {}
for pic, tris in seen.items():
    img = Image.open(os.path.join(folder, pic + ".png")).convert("RGBA")
    if pic == "morph":  # The light in her eyes has no picture: a white spot will do.
        px = np.array(img)
        white = (px >= 253).all(2)
        n = 12
        s = np.cumsum(np.cumsum(white, 0), 1)
        full = (s[n:, n:] - s[:-n, n:] - s[n:, :-n] + s[:-n, :-n]) == n * n
        y, x = np.argwhere(full)[0] + n // 2 + 1
        uv[np.unique(skin_of["ハイライト"])] = [x / px.shape[1], y / px.shape[0]]
    keep = Image.new("L", img.size)
    draw = ImageDraw.Draw(keep)
    for t in np.concatenate(tris):
        c = uv[t] - np.floor(uv[t].min(0))
        draw.polygon([(x * img.width, y * img.height) for x, y in c], fill=255, outline=255)
    keep = keep.filter(ImageFilter.MaxFilter(17))
    flat = np.array(img)[np.array(keep) > 0].reshape(-1, 4).mean(0)
    img = Image.composite(img, Image.new("RGBA", img.size, tuple(int(v) for v in flat[:3]) + ((0,) if pic in ("morph", "hair") else (255,))), keep)
    out = io.BytesIO()
    if pic in ("morph", "hair"):
        img.save(out, "PNG")
    else:
        img.convert("RGB").resize((1024, 1024) if pic == "hada" else img.size, Image.LANCZOS).save(out, "JPEG", quality=92, subsampling=0)
    pictures[pic] = out.getvalue()
NAME = {"hada": "skin", "morph": "morph", "hair": "hair", "huku": "clothes"}
w.g["materials"], w.g["meshes"] = [], [{"name": "Body", "primitives": []}]
total = 0
for look, mats, pic, rough, more in LOOKS:
    tex = w.texture(NAME[pic], pictures[pic], 2048, False)
    w.g["materials"].append({"name": look, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": rough, "baseColorTexture": {"index": tex}}} | more)
    tris = parts[look]
    ids, flat = np.unique(tris, return_inverse=True)
    idx = flat.reshape(-1, 3)[:, ::-1]  # Seen in a mirror: the other way round.
    a, b, c = (pos[ids[idx[:, k]]] for k in range(3))
    facing = (np.einsum("ij,ij->i", np.cross(b - a, c - a), nor[ids[idx[:, 0]]]) > 0).mean()
    w.g["meshes"][0]["primitives"].append(w.primitive({"pos": pos[ids], "nor": nor[ids], "uv": uv[ids], "idx": idx, "joints": joints[ids], "weights": weights[ids]}, len(w.g["materials"]) - 1))
    total += len(tris)
    lost = np.unique(m.bi[ids[share[ids].sum(1) < 0.99]])
    assert not len(lost), (look, [m.names[b] for b in lost])
    print("  %-10s %6d triangles, %.0f%% facing out" % (look, len(tris), facing * 100))
w.save(OUT)
print("INFO wrote %s: %d triangles, %d bones" % (OUT, total, len(order)))
