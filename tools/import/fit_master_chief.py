"""Puts the owner's Spartan (Halo 3 Master Chief) on the game's bones.
  blender -b --factory-startup --python tools/import/fit_master_chief.py -- "custom models/Master Chief/spartan.glb" assets/fighters/master_chief.glb [picture.png]
He stands with bent knees and his arms hanging forward, on a skeleton of his own: straightens him into the T-pose the game wants, gives him
bones with the game's names, thins the suit under the armour, and makes the pictures smaller. The source isn't changed."""
import math
import os
import re
import shutil
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector

SRC, OUT, *PIC = sys.argv[sys.argv.index("--") + 1:]
HIGH = 2.05
KEEP = {"undersuit": .45, "hands": .55}  # Share of the triangles. The armour keeps all of its own.
VISOR = "Image_18"
GAMMA, BRIGHT = .7, 1.5
METAL = .35  # Of what the pictures say: metal without a room to mirror is black.
FINGERS = {"thumb": "thumb", "index": "f_index", "middle": "f_middle", "ring": "f_ring", "pinky": "f_pinky"}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
parts = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig]

# ------------------------------------------------------------------------------------------------- whose bone is whose
SIDE = {"l": "L", "r": "R"}


def game_name(bone):
    n = re.sub(r"_0\d*$", "", bone)
    n = n.removesuffix("_end")
    if n in ("_rootJoint", "b_pelvis"):
        return "hips"
    n = n.removeprefix("b_")
    if n in ("spine", "spine1", "neck", "head"):
        return {"spine": "spine.001", "spine1": "spine.003"}.get(n, n)
    s, n = SIDE[n[0]], n[2:]
    for a, b in FINGERS.items():
        if n.startswith(a):
            return "%s.0%d.%s" % (b, ("low", "mid", "tip").index(n.split("_")[1]) + 1, s)
    return {"clavicle": "shoulder", "upperarm": "upper_arm", "forearm": "forearm", "hand": "hand", "thigh": "thigh", "calf": "shin", "foot": "foot", "toe": "toe"}[n] + "." + s


turn = Matrix.Rotation(-math.pi / 2, 4, "Z")  # He looks along +X; the game's bodies along -Y.
real = [b for b in rig.pose.bones if "_end_" not in b.name and b.name != "_rootJoint"]
at = {game_name(b.name): np.array(turn @ (rig.matrix_world @ b.head)) for b in real}
assert at["hand.L"][0] > 0 > at["hand.R"][0]

# ------------------------------------------------------------------------------------------------- one mesh
for o in parts:
    kind = o.data.materials[0].name
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    share = next((v for k, v in KEEP.items() if k in kind), 1)
    if share < 1:
        m = o.modifiers.new("Thin", "DECIMATE")
        m.ratio = share
        m.use_collapse_triangulate = True
        bpy.ops.object.modifier_move_to_index(modifier=m.name, index=0)
        bpy.ops.object.modifier_apply(modifier=m.name)
    M = turn @ o.matrix_world
    for m in list(o.modifiers):  # The file has him lying down; only his pose stands him up.
        bpy.ops.object.modifier_apply(modifier=m.name)
    o.parent = None
    o.matrix_world = M
bpy.ops.object.select_all(action="DESELECT")
for o in parts:
    o.select_set(True)
body = bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.join()
me = body.data
P = np.empty(len(me.vertices) * 3)
me.vertices.foreach_get("co", P)
P = P.reshape(-1, 3)
names = list(at)
index = {n: i for i, n in enumerate(names)}
W = np.zeros((len(P), len(names)))
group = [index[game_name(g.name)] for g in body.vertex_groups]
for v in me.vertices:
    for g in v.groups:
        W[v.index, group[g.group]] += g.weight
assert (W.sum(1) > .5).all()
W[W < np.sort(W, 1)[:, -4:-3]] = 0  # Four bones to a point, no more.
W /= W.sum(1, keepdims=True)

# ------------------------------------------------------------------------------------------------- the T-pose
UP = np.array([0, 0, 1.0])
FRONT = np.array([0, -1.0, 0])


def unit(v):
    return v / np.linalg.norm(v)


def frame(along, other):
    """Three axes: along, the part of other across it, and the third."""
    a = unit(along)
    b = unit(other - a * (a @ other))
    return np.column_stack([a, b, np.cross(a, b)])


def least(a, b):
    """The smallest turn that brings a to b."""
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())


R = {n: np.eye(3) for n in names}
new = dict(at)
PARENT = {"spine.001": "hips", "spine.003": "spine.001", "neck": "spine.003", "head": "neck"}
for s, way in (("L", 1.0), ("R", -1.0)):
    X = np.array([way, 0, 0])
    up, low, hand = (at[n + s] for n in ("upper_arm.", "forearm.", "hand."))
    hinge = np.cross(low - up, hand - low)  # The elbow turns about this; in the T-pose that is straight up or down.
    want = np.cross(X, FRONT)
    R["upper_arm." + s] = frame(X, want) @ frame(low - up, hinge).T
    R["forearm." + s] = frame(X, want) @ frame(hand - low, hinge).T
    knuckles = at["f_index.01." + s] - at["f_pinky.01." + s]
    palm = frame(X, FRONT) @ frame(at["f_middle.01." + s] - hand, knuckles).T  # Fingers out, thumb to the front.
    R["hand." + s] = palm
    for f in FINGERS.values():
        j = ["%s.0%d.%s" % (f, i, s) for i in (1, 2, 3)]
        far = P[W[:, index[j[2]]] > .5]
        far = far[np.argsort(-np.linalg.norm(far - at[j[2]], axis=1))[:12]].mean(0)
        spots = [at[k] for k in j] + [far]
        for i, k in enumerate(j):
            d = palm @ unit(spots[i + 1] - spots[i])
            flat = unit(np.array([d[0], d[1] * .55, 0]))  # Straight, but still a little apart.
            R[k] = palm if f == "thumb" else least(d, flat) @ palm
            PARENT[k] = j[i - 1] if i else "hand." + s
    hip, knee, foot = (at[n + s] for n in ("thigh.", "shin.", "foot."))
    for n, d in (("thigh.", knee - hip), ("shin.", foot - knee)):
        side = .5 * d[0] / abs(d[2]) if n == "thigh." else 0  # Half as far apart as he stood, or the thigh plates run into each other.
        R[n + s] = least(unit(d), unit(np.array([side, 0, -1])))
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
me.calc_loop_triangles()
N = np.empty(len(me.loops) * 3, np.float32)
me.corner_normals.foreach_get("vector", N)
corner = np.empty(len(me.loops), np.int32)
me.loops.foreach_get("vertex_index", corner)
N = np.einsum("nij,nj->ni", turned[corner], N.reshape(-1, 3))
N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
floor, k = Q[:, 2].min(), HIGH / (Q[:, 2].max() - Q[:, 2].min())
shift = np.array([0, -new["hips"][1] * k, -floor * k])
Q = Q * k + shift
new = {n: v * k + shift for n, v in new.items()}
me.vertices.foreach_set("co", Q.ravel())
me.update()
me.normals_split_custom_set(N.tolist())

# ------------------------------------------------------------------------------------------------- the game's skeleton
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
bpy.context.scene.collection.objects.link(arm)
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones
root = eb.new("root")
root.head, root.tail = (0, 0, 0), (0, .3, 0)
for n in sorted(names, key=depth):
    b = eb.new("DEF-" + n)
    s = n[-1]
    d = {"foot": -UP * .5 + FRONT, "toe": FRONT}.get(n.split(".")[0], UP)
    if n[:4] in ("thig", "shin"):
        d = -UP
    elif n[-2:] in (".L", ".R") and n[:3] not in ("foo", "toe"):
        d = np.array([1.0 if s == "L" else -1.0, 0, 0])
    b.head, b.tail = new[n], new[n] + unit(d) * (.04 if "." in n and n[-4:-2].isdigit() else .12)
    b.parent = eb["DEF-" + PARENT[n]] if n in PARENT else root
bpy.ops.object.mode_set(mode="OBJECT")
body.vertex_groups.clear()
for n, i in index.items():
    g = body.vertex_groups.new(name="DEF-" + n)
    for w in np.unique(np.round(W[:, i], 3)):
        if w > 0:
            g.add(np.flatnonzero(np.round(W[:, i], 3) == w).tolist(), float(w), "REPLACE")
body.name = me.name = "Body"
body.parent = arm
body.modifiers.new("Armature", "ARMATURE").object = arm

# ------------------------------------------------------------------------------------------------- materials
TMP = tempfile.mkdtemp()
NAMES = {"masterchief_high": "Armour", "masterchief_high_black": "Armour", "masterchief_high_arms": "Arms", "masterchief_high_hands": "Hands", "masterchief_high_lights": "Lights",
         "masterchief_high_undersuit": "Undersuit", "masterchief_high_visor": "Visor"}
SIZES = {"Armour": 2048, "Arms": 2048, "Hands": 2048, "Undersuit": 1024, "Visor": 512, "Lights": 2048}
saved = {}


def picture(im, size, colour):
    """A smaller JPEG of a picture; one for everybody who uses it."""
    key = im.name
    if key not in saved:
        c = im.copy()
        c.scale(min(size, im.size[0]), min(size, im.size[1]))
        if colour and key != VISOR:  # Painted for a much brighter sun than any bar has: he would be a silhouette. The hues stay.
            a = np.empty(c.size[0] * c.size[1] * 4, np.float32)
            c.pixels.foreach_get(a)
            a = a.reshape(-1, 4)
            v = np.maximum(a[:, :3].max(1, keepdims=True), 1e-4)
            a[:, :3] *= np.minimum(BRIGHT * v ** (GAMMA - 1), 1 / v)
            c.pixels.foreach_set(a.ravel())
            c.update()
        path = os.path.join(TMP, "chief_%s.jpg" % key.lower())
        c.filepath_raw, c.file_format = path, "JPEG"
        c.save(quality=93)
        saved[key] = bpy.data.images.load(path)
        saved[key].colorspace_settings.name = "sRGB" if colour else "Non-Color"
    return saved[key]


def source(sock):
    """The picture behind a socket, whatever sums lie between them."""
    while sock.is_linked:
        n = sock.links[0].from_node
        if n.type == "TEX_IMAGE":
            return n.image
        sock = next((i for i in n.inputs if i.is_linked), n.inputs[0])
    return None


made = {}
slots = []
for old in me.materials:
    name = NAMES[re.sub(r"\.\d+$", "", old.name)]
    if name not in made:
        b0 = next(n for n in old.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        color, normal, rough = (source(b0.inputs[i]) for i in ("Base Color", "Normal", "Roughness"))
        m = bpy.data.materials.new("Chief" + name)
        m.use_nodes = True
        m.use_backface_culling = False
        nt = m.node_tree
        b = nt.nodes["Principled BSDF"]
        size = SIZES[name]

        def tex(im, colour):
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = picture(im, size, colour)
            return t.outputs[0]
        nt.links.new(tex(color, True), b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = .6
        if normal:
            n = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(tex(normal, False), n.inputs["Color"])
            nt.links.new(n.outputs[0], b.inputs["Normal"])
        if rough:
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            nt.links.new(tex(rough, False), sep.inputs[0])
            nt.links.new(sep.outputs["Green"], b.inputs["Roughness"])
            part = nt.nodes.new("ShaderNodeMath")
            part.operation = "MULTIPLY"
            part.inputs[1].default_value = 1.0 if name == "Visor" else METAL
            nt.links.new(sep.outputs["Blue"], part.inputs[0])
            nt.links.new(part.outputs[0], b.inputs["Metallic"])
        if name == "Lights":
            nt.links.new(b.inputs["Base Color"].links[0].from_socket, b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 1.0
        made[name] = m
        print("INFO material", name, color.name, normal and normal.name, rough and rough.name)
    slots.append(list(made).index(name))
which = np.empty(len(me.polygons), np.int32)
me.polygons.foreach_get("material_index", which)
me.materials.clear()
for m in made.values():
    me.materials.append(m)
me.polygons.foreach_set("material_index", np.array(slots, np.int32)[which])
me.calc_loop_triangles()
print("INFO triangles", len(me.loop_triangles), "size", (Q.max(0) - Q.min(0)).round(3), "lowest", Q[:, 2].min().round(4))
for n in ("hips", "spine.003", "head", "upper_arm.L", "forearm.L", "hand.L", "hand.R", "thigh.L", "shin.L", "foot.L"):
    print("INFO bone", n, new[n].round(3))

for o in [o for o in bpy.data.objects if o not in (arm, body)]:
    bpy.data.objects.remove(o)
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
body.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_image_format="AUTO", export_animations=False, export_morph=False, export_skins=True, export_yup=True, export_tangents=False)

if PIC:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1000
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.7, .7, .75, 1)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 4
    sun.rotation_euler = (.9, .1, -.4)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.4
    for i, d in enumerate([(0, -1, 0), (0, 1, .25), (.7, -.7, .5)]):
        d = Vector(d).normalized()
        cam.location = Vector((0, 0, 1.02)) + d * 6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = PIC[0].replace(".png", "%d.png" % i)
        bpy.ops.render.render(write_still=True)
shutil.rmtree(TMP)
