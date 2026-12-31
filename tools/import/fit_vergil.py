"""Makes the light in-game copy of the downloaded Vergil.
  blender -b --factory-startup --python tools/import/fit_vergil.py -- <devil_may_cry_5_vergil_base__textures.glb> <out.glb>
The download has 250,000 triangles (the hair is in it twice), 14 materials and an MMD skeleton of 1,251 bones whose nodes are broken; only
its mesh, weights and bind pose are good. So: thin each part, put all pictures on one sheet, move the weights to the game's bones, raise the
arms to a T-pose. The coat tails get strands "coat_<place>.1" to ".5" for parts/hair.gd. The source isn't changed."""
import os
import subprocess
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb  # noqa: E402

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
# Triangles, roughness. Not here: Hair_14 (a second copy of Hair) and Teeth (behind closed lips).
PARTS = {"Coat": (8200, .8), "Pants": (4300, .75), "Boots": (1700, .6), "material_0": (3000, .7), "Hands": (3900, .65), "Head": (5600, .6),
         "Hair": (11000, .5), "Eyes": (420, .2), "Lashes": (700, .8), "Tearducts": (60, .3), "Tearducts_2": (120, .3), "Eye_Shading": (56, .8), "Brows": (296, .8)}
SHEET = (2048, 1024)

# ------------------------------------------------------------------------------------------------- bones (metres, Y up, arms still lowered)
BONES = {"root": (None, (0, 0, 0)), "DEF-hips": ("root", (0, .93, 0)), "DEF-spine.001": ("DEF-hips", (0, 1.0, .002)),
         "DEF-spine.002": ("DEF-spine.001", (0, 1.127, .008)), "DEF-spine.003": ("DEF-spine.002", (0, 1.261, .014)),
         "DEF-neck": ("DEF-spine.003", (0, 1.43, -.03)), "DEF-head": ("DEF-neck", (0, 1.554, -.009))}
MAP = {4: "DEF-hips", 137: "DEF-spine.001", 138: "DEF-spine.002", 139: "DEF-spine.003", 757: "DEF-neck", 778: "DEF-head"}  # A joint and all below it.
STRANDS = {"front_R": 1145, "front_L": 1157, "side_L": 1173, "side_R": 1181, "hip_R": 1189, "back_R": 1197, "back_M": 1205, "back_L": 1213, "hip_L": 1221}

c = glb.Glb(SRC)
g = c.g
joints = g["skins"][0]["joints"]
rest = np.linalg.pinv(c.acc(g["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))[:, :3, 3]
for s, x, shoulder, arm, fore, hand, pad, wrist, fingers, thigh, shin, foot, toe, knee in (
        ("L", 1, 140, 141, 142, 143, 442, 406, (144, 181, 248, 285, 218), 5, 6, 7, 8, 39),
        ("R", -1, 450, 451, 452, 453, 749, 716, (454, 491, 558, 595, 528), 65, 66, 67, 68, 99)):
    for n, up, at in (("shoulder", "spine.003", (.02, 1.40, 0)), ("upper_arm", "shoulder", (.179, 1.373, -.034)), ("forearm", "upper_arm", (.355, 1.237, -.036)),
                      ("hand", "forearm", (.545, 1.092, -.025)), ("thigh", "hips", (.097, .892, .006)), ("shin", "thigh", (.097, .523, -.001)),
                      ("foot", "shin", (.115, .098, -.018)), ("toe", "foot", (.112, .028, .075))):
        BONES["DEF-%s.%s" % (n, s)] = ("DEF-" + up if "." in up or up == "hips" else "DEF-%s.%s" % (up, s), (at[0] * x, at[1], at[2]))
    MAP.update({shoulder: "DEF-shoulder." + s, arm: "DEF-upper_arm." + s, fore: "DEF-forearm." + s, hand: "DEF-hand." + s, thigh: "DEF-thigh." + s, shin: "DEF-shin." + s,
                foot: "DEF-foot." + s, toe: "DEF-toe." + s, pad: ("DEF-shoulder." + s, "DEF-upper_arm." + s), wrist: ("DEF-forearm." + s, "DEF-hand." + s),
                knee: ("DEF-thigh." + s, "DEF-shin." + s)})
    for n, j in zip(("f_index", "f_middle", "f_ring", "f_pinky", "thumb"), fingers):
        for k in range(3):
            BONES["DEF-%s.0%d.%s" % (n, k + 1, s)] = ("DEF-%s.0%d.%s" % (n, k, s) if k else "DEF-hand." + s, tuple(rest[j + k]))
            MAP[j + k] = "DEF-%s.0%d.%s" % (n, k + 1, s)
for n, j in STRANDS.items():
    for k in range(5):
        BONES["coat_%s.%d" % (n, k + 1)] = ("coat_%s.%d" % (n, k) if k else "DEF-hips", tuple(rest[j + k]))
        MAP[j + k] = "coat_%s.%d" % (n, k + 1)
for j in range(1140, 1226):  # The coat above the waist goes with the back.
    if j not in MAP and np.any(rest[j]):
        MAP[j] = "DEF-spine.003" if rest[j][1] > 1.25 else "DEF-spine.002"
names = list(BONES)
at = np.array([BONES[n][1] for n in names], float)
parent = [names.index(BONES[n][0]) if BONES[n][0] else -1 for n in names]
up = {k: i for i, n in enumerate(g["nodes"]) for k in n.get("children", [])}
number = {n: i for i, n in enumerate(joints)}
to = np.zeros((len(joints), len(names)))
for i, n in enumerate(joints):
    while n in number and number[n] not in MAP:
        n = up.get(n)
    t = MAP[number[n]] if n in number else "DEF-hips"
    for b in (t if isinstance(t, tuple) else (t,)):
        to[i, names.index(b)] = .5 if isinstance(t, tuple) else 1

# ------------------------------------------------------------------------------------------------- one sheet of pictures


def picture(data, w, h):
    raw = glb.ff(["-vf", "scale=%d:%d:flags=lanczos" % (w, h), "-f", "rawvideo", "-pix_fmt", "rgb24"], data)
    return np.frombuffer(raw, np.uint8).reshape(h, w, 3)


mesh = {g["materials"][m["primitives"][0]["material"]]["name"]: m["primitives"][0] for m in g["meshes"][:15]}
tex = {n: g["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"] for n, p in mesh.items()}
color = np.zeros((SHEET[1], SHEET[0], 3), np.uint8)
rough = np.zeros((SHEET[1], SHEET[0], 3), np.uint8)
place = {}  # Picture -> how its coordinates get onto the sheet.
spots = [(x, y, 512, 512) for y in (0, 512) for x in (0, 512, 1024)] + [(1536, 0, 256, 512)] + [(1792, y, 128, 128) for y in (0, 128, 256, 384)] + \
    [(1920, y, 128, 128) for y in (0, 128, 256, 384)]
users = {}
for n in PARTS:
    users.setdefault(tex[n], []).append(n)
size = {t: glb.image_size(c.image(t)[1]) for t in users}
for t in sorted(users, key=lambda t: -size[t][0] * size[t][1]):
    w, h = size[t]
    k = next(i for i, s in enumerate(spots) if s[2] >= min(w, 512) and s[3] >= min(h, 512))
    X, Y, W, H = spots.pop(k)
    uv = np.concatenate([c.acc(mesh[n]["attributes"]["TEXCOORD_0"]) for n in users[t]]).astype(float)
    edge = 4 / np.array([W, H])  # A rim that repeats the picture, so that small mipmaps don't mix neighbours.
    lo = np.minimum(uv.min(0), 1) if (uv.min(0) < 0).any() else np.zeros(2)
    hi = np.maximum(uv.max(0), 1)
    span = (hi - lo) / (1 - 2 * edge)
    lo = lo - span * edge
    px = picture(c.image(t)[1], w, h)
    v, u = np.mgrid[0:H, 0:W]
    u = (lo[0] + (u + .5) / W * span[0]) * w - .5
    v = (lo[1] + (v + .5) / H * span[1]) * h - .5
    u0, v0 = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = (u - u0)[..., None], (v - v0)[..., None]
    P = lambda a, b: px[b % h, a % w].astype(float)
    color[Y:Y + H, X:X + W] = np.clip((P(u0, v0) * (1 - fu) + P(u0 + 1, v0) * fu) * (1 - fv) + (P(u0, v0 + 1) * (1 - fu) + P(u0 + 1, v0 + 1) * fu) * fv + .5, 0, 255)
    rough[Y:Y + H, X:X + W, 1] = int(255 * PARTS[users[t][0]][1])
    if t == tex["Coat"]:  # The only part with a map of its own: metal buttons.
        mr = picture(c.image(g["materials"][mesh["Coat"]["material"]]["pbrMetallicRoughness"]["metallicRoughnessTexture"]["index"])[1], w, h)
        rough[Y:Y + H, X:X + W, 1:] = mr[np.floor(v + .5).astype(int) % h, np.floor(u + .5).astype(int) % w, 1:]
        print("INFO coat rough %.2f metal %.2f" % (mr[..., 1].mean() / 255, mr[..., 2].mean() / 255))
    place[t] = (lo, span, np.array([X, Y], float), np.array([W, H], float))


def png(a):
    return subprocess.run(["ffmpeg", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (a.shape[1], a.shape[0]), "-i", "pipe:0", "-frames:v", "1", "-c:v", "png",
                           "-f", "image2pipe", "pipe:1"], input=a.tobytes(), capture_output=True, check=True).stdout


# ------------------------------------------------------------------------------------------------- thin
bpy.ops.wm.read_factory_settings(use_empty=True)
made = []
for n, (want, _) in PARTS.items():
    q = mesh[n]["attributes"]
    P, N, U = (c.acc(q[k]).astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    T = c.acc(mesh[n]["indices"]).reshape(-1, 3).astype(int)
    W = np.zeros((len(P), len(names)))
    J, w = c.acc(q["JOINTS_0"]).astype(int), c.acc(q["WEIGHTS_0"]).astype(float)
    for k in range(4):
        W += to[J[:, k]] * w[:, k:k + 1]
    W /= W.sum(1, keepdims=True)
    piece = glb.components(P, T)
    of = np.zeros(len(P), int)
    of[T.ravel()] = np.repeat(piece, 3)
    _, first, weld = np.unique(np.column_stack([np.round(P, 5), of]), axis=0, return_index=True, return_inverse=True)
    F = weld.reshape(-1)[T]
    ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])
    if n == "Hair":  # Every strip is there twice, front and back in the same place; the material shows both sides anyway.
        ok[np.setdiff1d(np.arange(len(F)), np.unique(np.sort(F, 1), axis=0, return_index=True)[1])] = False
    F, corner = F[ok], T[ok].ravel()
    me = bpy.data.meshes.new(n)
    me.from_pydata(P[first].tolist(), [], F.tolist())
    me.uv_layers.new(name="uv").data.foreach_set("uv", U[corner].astype(np.float32).ravel())
    o = bpy.data.objects.new(n, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    used = np.flatnonzero(W[first].max(0) > .001)
    for b in used:
        vg = o.vertex_groups.new(name=names[b])
        for i in np.flatnonzero(W[first][:, b] > .001):
            vg.add([int(i)], float(W[first[i], b]), "REPLACE")
    if n == "Head":  # The face keeps more than the skull under the hair.
        vg = o.vertex_groups.new(name="_thin")
        p = P[first]
        vg.add(np.flatnonzero((p[:, 2] < .02) | (p[:, 1] < 1.49) | (p[:, 1] > 1.645)).tolist(), 1.0, "REPLACE")
        vg.add(np.flatnonzero(~((p[:, 2] < .02) | (p[:, 1] < 1.49) | (p[:, 1] > 1.645))).tolist(), .25, "REPLACE")
    for _ in range(5):
        have = len(o.data.polygons)
        if have <= want * 1.02:
            break
        m = o.modifiers.new("Thin", "DECIMATE")
        m.ratio = want / have
        m.use_collapse_triangulate = True
        if n == "Head":
            m.vertex_group = "_thin"
            m.vertex_group_factor = 1
        bpy.ops.object.modifier_apply(modifier=m.name)
    me = o.data
    me.calc_loop_triangles()
    p = np.array([v.co[:] for v in me.vertices])
    t = np.array([x.vertices[:] for x in me.loop_triangles])
    loops = np.array([x.loops[:] for x in me.loop_triangles])
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)[loops.ravel()].astype(float)
    ww = np.zeros((len(p), len(names)))
    group = [names.index(x.name) if x.name in names else -1 for x in o.vertex_groups]
    for i, v in enumerate(me.vertices):
        for x in v.groups:
            if group[x.group] >= 0:
                ww[i, group[x.group]] += x.weight
    # Light: every corner takes the direction the full model has at that spot, so the lost shape still shows.
    tree = BVHTree.FromPolygons(P.tolist(), T.tolist())
    flat = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    flat /= np.maximum(np.linalg.norm(flat, axis=1, keepdims=True), 1e-12)
    corner = t.ravel()
    nor = np.empty((len(corner), 3))
    seen = {}
    for i, v in enumerate(corner):
        f = flat[i // 3]
        best = None
        if v not in seen:
            hits = tree.find_nearest_range(Vector(p[v]), .004) or [tree.find_nearest(Vector(p[v]))]
            seen[v] = sorted(hits, key=lambda h: h[3])[:24]
        for h in seen[v]:
            a, b, d = P[T[h[2]]]
            e = np.linalg.lstsq(np.column_stack([b - a, d - a]), np.array(h[0]) - a, rcond=None)[0]
            x = N[T[h[2]]].T @ np.array([1 - e.sum(), e[0], e[1]])
            x /= max(np.linalg.norm(x), 1e-9)
            if x @ f > .35:
                best = x
                break
        nor[i] = f if best is None else best
    lo, span, xy, wh = place[tex[n]]
    uv = ((uv - lo) / span * wh + xy) / SHEET
    made.append((n, p[corner], nor, uv, ww[corner]))
    print("INFO %-12s %6d -> %5d" % (n, len(T), len(t)), flush=True)

# ------------------------------------------------------------------------------------------------- T-pose
pos, nor, uv, wei = (np.concatenate([m[k] for m in made]) for k in range(1, 5))
top = np.argsort(-wei, 1)[:, :4]
four = np.take_along_axis(wei, top, 1)
four /= four.sum(1, keepdims=True)
turn = [np.eye(3) for _ in names]
new = at.copy()


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v = np.cross(a, b)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + a @ b)


for i, n in enumerate(names):
    k = parent[i]
    if k < 0:
        continue
    new[i] = new[k] + turn[k] @ (at[i] - at[k])
    turn[i] = turn[k]
    for b, tip in (("upper_arm", "forearm"), ("forearm", "hand"), ("hand", "f_middle.03")):
        if n[:-2] == "DEF-" + b:
            side = 1 if n[-1] == "L" else -1
            turn[i] = between(at[names.index("DEF-%s.%s" % (tip, n[-1]))] - at[i], np.array([side, 0, 0.]))
R = np.array(turn)
moved = np.zeros_like(pos)
aimed = np.zeros_like(nor)
for k in range(4):
    b = top[:, k]
    moved += four[:, k:k + 1] * (np.einsum("nij,nj->ni", R[b], pos - at[b]) + new[b])
    aimed += four[:, k:k + 1] * np.einsum("nij,nj->ni", R[b], nor)
aimed /= np.maximum(np.linalg.norm(aimed, axis=1, keepdims=True), 1e-9)

# ------------------------------------------------------------------------------------------------- write
key = np.column_stack([np.round(moved, 5), np.round(aimed, 2), np.round(uv, 5)])
_, first, idx = np.unique(key, axis=0, return_index=True, return_inverse=True)
w = glb.Writer()
w.g["asset"]["extras"] = {k: g["asset"]["extras"][k] for k in ("author", "license", "source", "title")}  # The licence asks for the name to stay.
w.g["materials"] = [{"name": "Vergil", "doubleSided": True, "pbrMetallicRoughness": {
    "baseColorTexture": {"index": w.texture("vergil_color", png(color), 2048, True)},
    "metallicRoughnessTexture": {"index": w.texture("vergil_rough", png(rough), 1024, True)}, "metallicFactor": 1, "roughnessFactor": 1}}]
tri = idx.reshape(-1, 3)
tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
prim = w.primitive({"pos": moved[first], "nor": aimed[first], "uv": uv[first], "idx": tri, "joints": top[first], "weights": four[first]}, 0)
w.g["meshes"].append({"name": "Vergil", "primitives": [prim]})
for i, n in enumerate(names):
    k = parent[i]
    d = {"name": n, "translation": (new[i] - (new[k] if k >= 0 else 0)).tolist()}
    kids = [j for j, x in enumerate(parent) if x == i]
    if kids:
        d["children"] = kids
    w.g["nodes"].append(d)
I = np.tile(np.eye(4, dtype=np.float32), (len(names), 1, 1))
I[:, 3, :3] = -new
w.g["skins"] = [{"joints": list(range(len(names))), "skeleton": 0, "inverseBindMatrices": w.acc(I.reshape(-1, 16), "MAT4")}]
w.g["nodes"].append({"name": "Vergil", "mesh": 0, "skin": 0})
w.g["scenes"][0]["nodes"] = [0, len(names)]
w.save(OUT)
print("INFO written", len(tri), "triangles", len(first), "points", len(names), "bones", os.path.getsize(OUT), "bytes")
