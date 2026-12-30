"""Puts the owner's Team Fortress 2 Spy (a rip by Slipsy, in Collada, which Blender no longer reads) on the game's bones.
  blender -b --factory-startup --python tools/import/fit_spy.py -- "<folder with spy.dae>" assets/fighters/spy.glb [picture.png]
Reads the file by itself, lifts his arms into the T-pose the game wants, gives him bones with the game's names, and keeps five of his faces as
shape keys (Blink, Mad, Open, Grin, Pain; see parts/spy_face.gd). The source isn't changed."""
import math
import os
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

import bpy
import numpy as np
from mathutils import Vector

SRC, OUT, *PIC = sys.argv[sys.argv.index("--") + 1:]
HIGH = 1.86
FACES = {"Blink": ["CloseLidUpL+CloseLidUpR", "CloseLidLoL+CloseLidLoR"], "Mad": ["madUpper"], "Open": ["AH"], "Grin": ["Smile01"], "Pain": ["painBig"]}
FINGERS = {"thumb": "thumb", "index": "f_index", "middle": "f_middle", "ring": "f_ring", "pinky": "f_pinky"}
bpy.ops.wm.read_factory_settings(use_empty=True)

# ------------------------------------------------------------------------------------------------- the file
root = ET.parse(os.path.join(SRC, "spy.dae")).getroot()
q = "{%s}" % root.tag[1:].split("}")[0]


def numbers(source, wide):
    return np.array(source.find(q + "float_array").text.split(), float).reshape(-1, wide)


def by_id(el):
    return {s.get("id"): s for s in el.iter() if s.get("id")}


geo = {g.get("name"): g.find(q + "mesh") for g in root.iter(q + "geometry")}
mesh = geo["spy_morphs_low"]
ids = by_id(mesh)
vertices = ids[mesh.find(q + "vertices").get("id")].find(q + "input").get("source")[1:]
P = numbers(ids[vertices], 3)
tris, mats, uvs, normals = [], [], [], []
for t in mesh.findall(q + "triangles"):
    src = {i.get("semantic"): (int(i.get("offset")), i.get("source")[1:]) for i in t.findall(q + "input")}
    a = np.array(t.find(q + "p").text.split(), int).reshape(-1, max(o for o, _ in src.values()) + 1)
    tris.append(a[:, 0].reshape(-1, 3))
    uvs.append(numbers(ids[src["TEXCOORD"][1]], 2)[a[:, src["TEXCOORD"][0]]])
    normals.append(numbers(ids[src["NORMAL"][1]], 3)[a[:, src["NORMAL"][0]]])
    mats += [t.get("material").removesuffix("-material")] * (len(a) // 3)
T, UV, N = np.concatenate(tris), np.concatenate(uvs), np.concatenate(normals)
shape = {}
for name, parts in FACES.items():
    d = np.zeros_like(P)
    for p in parts:
        g = geo[p]
        d += numbers(next(s for s in g.findall(q + "source") if "positions" in s.get("id")), 3) - P
    shape[name] = d
    print("INFO face", name, "moves up to", np.abs(d).max().round(3))
skin = next(c for c in root.iter(q + "controller") if c.get("id").endswith("morphs_low-skin")).find(q + "skin")
ids = by_id(skin)
vw = skin.find(q + "vertex_weights")
src = {i.get("semantic"): i.get("source")[1:] for i in vw.findall(q + "input")}
bones = ids[src["JOINT"]].find(q + "Name_array").text.split()
weights = numbers(ids[src["WEIGHT"]], 1)[:, 0]
bind = next(i.get("source")[1:] for i in skin.find(q + "joints").findall(q + "input") if i.get("semantic") == "INV_BIND_MATRIX")
where = {b: np.linalg.inv(m)[:3, 3] for b, m in zip(bones, numbers(ids[bind], 16).reshape(-1, 4, 4))}


# ------------------------------------------------------------------------------------------------- whose bone is whose
def game_names(bone):
    """What moves with a bone of his: [(the game's bone, share)]."""
    m = re.fullmatch(r"(.*)_([LR])", bone)
    n, s = (m[1], m[2]) if m else (bone, "")
    one = {"bip_pelvis": "hips", "bip_spine_0": "spine.001", "bip_spine_1": "spine.002", "bip_spine_2": "spine.003", "bip_spine_3": "spine.003", "bip_neck": "neck", "bip_head": "head",
           "prp_cig": "head", "medal_bone": "spine.003", "mvm": "hips"}
    if n in one:
        return [(one[n], 1)]
    if n.startswith("prop_bone"):
        return [("hips", 1)]
    if n.startswith("weapon_bone"):
        return [("hand." + (s or "R"), 1)]
    two = {"hlp_suitArmTop": [("upper_arm.", .5), ("shoulder.", .5)], "hlp_suitArmpitBack": [("SPINE", .7), ("upper_arm.", .3)], "hlp_thigh": [("thigh.", .6), ("HIPS", .4)],
           "prp_coat_front_0": [("HIPS", .5), ("thigh.", .5)], "prp_coat_back_0": [("HIPS", .6), ("thigh.", .4)]}  # His tails go along with his legs, half way.
    if n in two:
        return [({"SPINE": "spine.003", "HIPS": "hips"}.get(a, a + s), k) for a, k in two[n]]
    for a, b in FINGERS.items():
        if n.startswith("bip_" + a):
            return [("%s.0%d.%s" % (b, int(n[-1]) + 1, s), 1)]
    return [({"bip_collar": "shoulder", "bip_upperArm": "upper_arm", "bip_lowerArm": "forearm", "prp_wristInner": "forearm", "prp_wristOuter": "forearm", "bip_hand": "hand", "effect_hand": "hand",
              "bip_hip": "thigh", "bip_knee": "shin", "bip_foot": "foot", "bip_toe": "toe"}[n] + "." + s, 1)]


at = {}
for b in bones:
    names = game_names(b)
    if len(names) == 1 and names[0][0] not in at and not b.startswith(("prp", "effect", "weapon", "prop", "medal", "mvm")):
        at[names[0][0]] = where[b]
names = list(at)
index = {n: i for i, n in enumerate(names)}
W = np.zeros((len(P), len(names)))
counts, flat = np.array(vw.find(q + "vcount").text.split(), int), np.array(vw.find(q + "v").text.split(), int).reshape(-1, 2)
who = np.repeat(np.arange(len(P)), counts)
for v, (j, w) in zip(who, flat):
    for n, k in game_names(bones[j]):
        W[v, index[n]] += weights[w] * k
assert (W.sum(1) > .5).all()
W[W < np.sort(W, 1)[:, -4:-3]] = 0  # Four bones to a point, no more.
W /= W.sum(1, keepdims=True)

# ------------------------------------------------------------------------------------------------- the T-pose
UP, FRONT = np.array([0, 0, 1.0]), np.array([0, -1.0, 0])


def unit(v):
    return v / np.linalg.norm(v)


def frame(along, other):
    a = unit(along)
    b = unit(other - a * (a @ other))
    return np.column_stack([a, b, np.cross(a, b)])


def least(a, b):
    """The smallest turn that brings a to b."""
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())


R = {n: np.eye(3) for n in names}
new = dict(at)
PARENT = {"spine.001": "hips", "spine.002": "spine.001", "spine.003": "spine.002", "neck": "spine.003", "head": "neck"}
for s, way in (("L", 1.0), ("R", -1.0)):
    X = np.array([way, 0, 0])
    up, low, hand = (at[n + s] for n in ("upper_arm.", "forearm.", "hand."))
    hinge = np.cross(low - up, hand - low)
    want = np.cross(X, FRONT)
    R["upper_arm." + s] = frame(X, want) @ frame(low - up, hinge).T
    R["forearm." + s] = frame(X, want) @ frame(hand - low, hinge).T
    knuckles = at["f_index.01." + s] - at["f_pinky.01." + s]
    palm = frame(X, FRONT) @ frame(at["f_middle.01." + s] - hand, knuckles).T  # Fingers out, thumb to the front.
    R["hand." + s] = palm
    for f in FINGERS.values():
        j = ["%s.0%d.%s" % (f, i, s) for i in (1, 2, 3)]
        far = P[W[:, index[j[2]]] > .4]
        far = far[np.argsort(-np.linalg.norm(far - at[j[2]], axis=1))[:8]].mean(0)
        spots = [at[k] for k in j] + [far]
        for i, k in enumerate(j):
            d = palm @ unit(spots[i + 1] - spots[i])
            R[k] = palm if f == "thumb" else least(d, unit(np.array([d[0], d[1] * .55, 0]))) @ palm
            PARENT[k] = j[i - 1] if i else "hand." + s
    hip, knee, foot = (at[n + s] for n in ("thigh.", "shin.", "foot."))
    for n, d in (("thigh.", knee - hip), ("shin.", foot - knee)):
        R[n + s] = least(unit(d), unit(np.array([.4 * d[0] / abs(d[2]) if n == "thigh." else 0, 0, -1])))
    toe = at["toe." + s] - foot
    R["foot." + s] = R["toe." + s] = least(unit(toe * [1, 1, 0]), FRONT)  # His feet point outwards.
    PARENT.update({"shoulder." + s: "spine.003", "upper_arm." + s: "shoulder." + s, "forearm." + s: "upper_arm." + s, "hand." + s: "forearm." + s,
                   "thigh." + s: "hips", "shin." + s: "thigh." + s, "foot." + s: "shin." + s, "toe." + s: "foot." + s})


def depth(n):
    return 0 if n not in PARENT else 1 + depth(PARENT[n])


for n in sorted(names, key=depth):
    if n in PARENT:
        p = PARENT[n]
        new[n] = new[p] + R[p] @ (at[n] - at[p])
Q = np.zeros_like(P)
turned = np.zeros((len(P), 3, 3))
for n, i in index.items():
    w = W[:, i]
    Q += w[:, None] * ((P - at[n]) @ R[n].T + new[n])
    turned += w[:, None, None] * R[n]
corner = T.ravel()
N = np.einsum("nij,nj->ni", turned[corner], N)
N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
floor, k = Q[:, 2].min(), HIGH / (Q[:, 2].max() - Q[:, 2].min())
shift = np.array([0, -new["hips"][1] * k, -floor * k])
Q = Q * k + shift
new = {n: v * k + shift for n, v in new.items()}

# ------------------------------------------------------------------------------------------------- his eyes: seen from the front, the picture lies flat on them
for eye in ("eyeball_l", "eyeball_r"):
    mine = np.array([m == eye for m in mats])
    spots = np.repeat(mine, 3)
    pts = Q[corner[spots]]
    lo, hi = pts.min(0), pts.max(0)
    mid, r = (lo + hi) / 2, max(hi - lo) / 2
    UV[spots] = (pts[:, [0, 2]] - mid[[0, 2]]) / r * .5 + .5
    print("INFO", eye, "at", mid.round(3), "wide", r.round(4))

me = bpy.data.meshes.new("Body")
me.from_pydata(Q.tolist(), [], T.tolist())
layer = me.uv_layers.new(name="UVMap")
layer.data.foreach_set("uv", UV.astype(np.float32).ravel())
me.polygons.foreach_set("use_smooth", np.ones(len(T), bool))
me.normals_split_custom_set(N.tolist())
body = bpy.data.objects.new("Body", me)
bpy.context.scene.collection.objects.link(body)
body.shape_key_add(name="Basis")
for name, d in shape.items():
    key = body.shape_key_add(name=name, from_mix=False)
    key.data.foreach_set("co", (Q + d * k).astype(np.float32).ravel())  # Only his head has any, and that wasn't turned.
    key.value = 0

# ------------------------------------------------------------------------------------------------- the game's skeleton
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones
base = eb.new("root")
base.head, base.tail = (0, 0, 0), (0, .3, 0)
for n in sorted(names, key=depth):
    b = eb.new("DEF-" + n)
    s = n[-1]
    d = {"foot": -UP * .5 + FRONT, "toe": FRONT}.get(n.split(".")[0], UP)
    if n[:4] in ("thig", "shin"):
        d = -UP
    elif n[-2:] in (".L", ".R") and n[:3] not in ("foo", "toe"):
        d = np.array([1.0 if s == "L" else -1.0, 0, 0])
    b.head, b.tail = new[n], new[n] + unit(d) * (.04 if "." in n and n[-4:-2].isdigit() else .12)
    b.parent = eb["DEF-" + PARENT[n]] if n in PARENT else base
bpy.ops.object.mode_set(mode="OBJECT")
for n, i in index.items():
    g = body.vertex_groups.new(name="DEF-" + n)
    r = np.round(W[:, i], 3)
    for w in np.unique(r):
        if w > 0:
            g.add(np.flatnonzero(r == w).tolist(), float(w), "REPLACE")
body.parent = arm
body.modifiers.new("Armature", "ARMATURE").object = arm

# ------------------------------------------------------------------------------------------------- materials
TMP = tempfile.mkdtemp()


def load(path):
    im = bpy.data.images.load(os.path.join(SRC, path))
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(im.size[1], im.size[0], 4)


def save(a, name):
    im = bpy.data.images.new(name, a.shape[1], a.shape[0])
    a = a.copy()
    a[..., 3] = 1
    im.pixels.foreach_set(a.astype(np.float32).ravel())
    im.filepath_raw, im.file_format = os.path.join(TMP, name + ".png"), "PNG"
    im.save()
    return bpy.data.images.load(im.filepath_raw)


def eye():
    """White, and the iris on it, the way TF2 puts it there."""
    n = 256
    y, x = np.mgrid[0:n, 0:n]
    r = np.hypot(x - n / 2 + .5, y - n / 2 + .5) / (n / 2)
    a = np.ones((n, n, 4))
    a[..., :3] = np.array([.86, .84, .82]) * (1 - .25 * np.clip(r, 0, 1)[..., None] ** 2)
    iris = load("eye-iris-blue.png")
    h, w = iris.shape[:2]
    big = IRIS
    u = np.clip(((x - n / 2) / (n / 2) / big * .5 + .5) * w, 0, w - 1).astype(int)
    v = np.clip(((y - n / 2) / (n / 2) / big * .5 + .5) * h, 0, h - 1).astype(int)
    part = np.clip((big - r) / .06, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - part) + iris[v, u, :3] * part
    return a


IRIS = .7
pics = {"Suit": save(load("spy_red.png"), "spy_suit"), "Head": save(load("spy_head_red.png"), "spy_head"), "Eyes": save(eye(), "spy_eyes")}
order = ["Suit", "Head", "Eyes"]
for name in order:
    m = bpy.data.materials.new("Spy" + name)
    m.use_nodes = True
    m.use_backface_culling = False
    b = m.node_tree.nodes["Principled BSDF"]
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = pics[name]
    m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .25 if name == "Eyes" else .7
    me.materials.append(m)
me.polygons.foreach_set("material_index", np.array([{"spy_red": 0, "spy_head_red": 1}.get(m, 2) for m in mats], np.int32))
print("INFO triangles", len(T), "size", (Q.max(0) - Q.min(0)).round(3))
for n in ("hips", "head", "upper_arm.L", "forearm.L", "hand.L", "thigh.L", "foot.L"):
    print("INFO bone", n, new[n].round(3))
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
body.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_image_format="AUTO", export_animations=False, export_morph=True, export_morph_normal=False, export_skins=True, export_yup=True, export_tangents=False)

if PIC:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 900, 800
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.7, .7, .75, 1)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (.9, .1, -.4)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    head = Vector((0, 0, HIGH - .15))
    for i, (d, at_, size, face) in enumerate([((0, -1, 0), Vector((0, 0, .95)), 2.2, None), ((.8, .8, .3), Vector((0, 0, .95)), 2.2, None), ((.2, -1, 0), head, .42, None),
                                              ((.2, -1, 0), head, .42, "Mad"), ((.2, -1, 0), head, .42, "Open"), ((.2, -1, 0), head, .42, "Grin"), ((.2, -1, 0), head, .42, "Blink")]):
        d = Vector(d).normalized()
        cam.data.ortho_scale = size
        cam.location = at_ + d * 6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        for key in me.shape_keys.key_blocks[1:]:
            key.value = float(key.name == face)
        sc.render.filepath = PIC[0].replace(".png", "%d.png" % i)
        bpy.ops.render.render(write_still=True)
shutil.rmtree(TMP)
