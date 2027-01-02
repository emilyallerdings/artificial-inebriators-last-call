"""Gives the owner's Josuke Higashikata and his Crazy Diamond skeletons with the game's bones: both models come as a bare T-pose without one.
  blender -b --factory-startup --python tools/import/fit_josuke.py -- "custom models/Josuke/josuke-higashikata.glb" assets/fighters/josuke.glb [folder for pictures]
  blender -b --factory-startup --python tools/import/fit_josuke.py -- "custom models/Josuke/crazy-diamond/crazy-diamond.gltf" assets/fighters/josuke_crazy_diamond.glb [folder for pictures]
Where the joints are was measured on the model (metres, at 1.85 m). The source isn't changed."""
import math
import sys

import bpy
import numpy as np
from mathutils import Quaternion, Vector
from mathutils.kdtree import KDTree

SRC, OUT, *PIC = sys.argv[sys.argv.index("--") + 1:]
STAND = SRC.endswith(".gltf")
MEASURED, HIGH = 1.85, 2.05 if STAND else 1.9
BONES = {  # name: (parent, joint). Left ones are mirrored.
    "hips": (None, (0, -.01, .98)), "spine.001": ("hips", (0, -.012, 1.11)), "spine.002": ("spine.001", (0, -.005, 1.235)), "spine.003": ("spine.002", (0, .015, 1.37)),
    "neck": ("spine.003", (0, .04, 1.565)), "head": ("neck", (0, .025, 1.64)),
    "shoulder.L": ("spine.003", (.05, .03, 1.5)), "upper_arm.L": ("shoulder.L", (.225, .05, 1.492)), "forearm.L": ("upper_arm.L", (.52, .048, 1.488)), "hand.L": ("forearm.L", (.79, .04, 1.484)),
    "thigh.L": ("hips", (.1, -.005, .965)), "shin.L": ("thigh.L", (.112, -.005, .53)), "foot.L": ("shin.L", (.104, .06, .1)), "toe.L": ("foot.L", (.104, -.11, .03)),
}
FINGERS = {"f_index": [(.866, .006, 1.493), (.9105, .0045, 1.492), (.9375, .003, 1.49)], "f_middle": [(.866, .0315, 1.49), (.92, .0315, 1.488), (.949, .0315, 1.485)],
           "f_ring": [(.8635, .057, 1.482), (.916, .0594, 1.477), (.945, .064, 1.474)], "f_pinky": [(.8575, .0765, 1.474), (.901, .081, 1.468), (.927, .0855, 1.465)],
           "thumb": [(.806, -.006, 1.473), (.837, -.0255, 1.46), (.861, -.0375, 1.452)]}
ENDS = {"head": (0, .01, 1.84), "toe.L": (.104, -.2, .03), "f_index.03.L": (.962, .002, 1.488), "f_middle.03.L": (.974, .0315, 1.483), "f_ring.03.L": (.964, .068, 1.472), "f_pinky.03.L": (.94, .088, 1.463), "thumb.03.L": (.885, -.05, 1.446)}
if STAND:
    for n, at in {"hips": (0, -.03, 1.0), "spine.001": (0, -.04, 1.13), "spine.002": (0, -.03, 1.26), "spine.003": (0, 0, 1.39), "neck": (0, .035, 1.55), "head": (0, .02, 1.625), "shoulder.L": (.05, .03, 1.5), "upper_arm.L": (.215, .045, 1.487),
                  "forearm.L": (.5, .035, 1.477), "hand.L": (.77, .022, 1.468), "thigh.L": (.1, -.015, .98), "shin.L": (.108, .02, .585), "foot.L": (.108, .07, .1), "toe.L": (.108, -.08, .03)}.items():
        BONES[n] = (BONES[n][0], at)
    FINGERS = {"f_index": [(.8885, -.013, 1.478), (.9404, -.018, 1.476), (.97, -.021, 1.474)], "f_middle": [(.8885, .018, 1.478), (.9488, .014, 1.476), (.983, .014, 1.473)], "f_ring": [(.886, .0455, 1.467), (.941, .05, 1.464), (.9695, .055, 1.462)],
               "f_pinky": [(.878, .071, 1.455), (.92, .076, 1.451), (.944, .082, 1.45)], "thumb": [(.806, -.025, 1.455), (.848, -.046, 1.441), (.87, -.065, 1.432)]}
    ENDS = {"head": (0, .01, 1.84), "toe.L": (.108, -.17, .03), "f_index.03.L": (1.0, -.022, 1.47), "f_middle.03.L": (1.018, .014, 1.47), "f_ring.03.L": (1.003, .061, 1.46), "f_pinky.03.L": (.971, .087, 1.448), "thumb.03.L": (.9, -.088, 1.425)}
for f, at in FINGERS.items():
    for i, p in enumerate(at):
        BONES["%s.0%d.L" % (f, i + 1)] = ("%s.0%d.L" % (f, i) if i else "hand.L", p)
NEXT = {"hips": "spine.001", "spine.001": "spine.002", "spine.002": "spine.003", "spine.003": "neck", "neck": "head", "hand.L": "f_middle.01.L"}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
parts = [o for o in bpy.data.objects if o.type == "MESH"]
low = min((o.matrix_world @ v.co).z for o in parts for v in o.data.vertices)
high = max((o.matrix_world @ v.co).z for o in parts for v in o.data.vertices)
k = HIGH / (high - low)
for o in parts:
    world = o.matrix_world.copy()
    o.parent = None
    o.matrix_world.identity()
    for v in o.data.vertices:
        v.co = ((world @ v.co) - Vector((0, 0, low))) * k
for o in [o for o in bpy.data.objects if o not in parts]:
    bpy.data.objects.remove(o)
body = max(parts, key=lambda o: len(o.data.vertices))
eyes = next(o for o in parts if o != body)

s = HIGH / MEASURED
rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
eb = rig.data.edit_bones
root = eb.new("root")
root.head, root.tail = (0, 0, 0), (0, .3, 0)
root.use_deform = False


def other(n):
    return n[:-1] + "R" if n and n.endswith(".L") else n


for n, (parent, at) in BONES.items():
    child = NEXT.get(n) or next((m for m, (p, _) in BONES.items() if p == n), None)
    end = ENDS.get(n) or BONES[child][1]
    for name, up, m in [(n, parent, 1)] + ([(other(n), other(parent), -1)] if n.endswith(".L") else []):
        b = eb.new("DEF-" + name)
        b.head, b.tail = Vector((at[0] * m, at[1], at[2])) * s, Vector((end[0] * m, end[1], end[2])) * s
        b.parent = eb["DEF-" + up] if up else root
bpy.ops.object.mode_set(mode="OBJECT")

# The seams of the picture split the surface: closed, or the heat doesn't get across.
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=.0002)
bpy.ops.object.mode_set(mode="OBJECT")

# Heat needs a closed body without anything inside, which he isn't: it is worked out on a cast of him, ten times as large, and brought over.
cast = body.copy()
cast.data = body.data.copy()
bpy.context.scene.collection.objects.link(cast)
m = cast.modifiers.new("r", "REMESH")
m.mode, m.voxel_size = "VOXEL", .007
bpy.context.view_layer.objects.active = cast
bpy.ops.object.select_all(action="DESELECT")
cast.select_set(True)
bpy.ops.object.modifier_apply(modifier="r")
big = rig.copy()
big.data = rig.data.copy()
bpy.context.scene.collection.objects.link(big)
for o in (cast, big):
    o.scale = (10, 10, 10)
    o.select_set(True)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
bpy.context.view_layer.objects.active = big
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
names = [g.name for g in cast.vertex_groups]
at = {n: i for i, n in enumerate(names)}
H = np.zeros((len(cast.data.vertices), len(names)))
for v in cast.data.vertices:
    for g in v.groups:
        H[v.index, g.group] = g.weight
print("INFO cast", len(H), "without heat", int((H.sum(1) < .01).sum()))
tree = KDTree(len(H))
for v in cast.data.vertices:
    if H[v.index].sum() > .01:
        tree.insert(v.co, v.index)
tree.balance()
me = body.data
W = np.zeros((len(me.vertices), len(names)))
for v in me.vertices:
    for _, i, d in tree.find_n(v.co * 10, 4):
        W[v.index] += H[i] / (d + .01)
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
bpy.data.objects.remove(cast)
bpy.data.objects.remove(big)
body.parent = rig
body.modifiers.new("Armature", "ARMATURE").object = rig
P = np.array([v.co for v in me.vertices]) / s
x, y, z = P.T


def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def give(share, bone):
    """This share of each vertex goes to one bone; the rest stays as it was."""
    W[:] = W * (1 - share)[:, None]
    W[:, at["DEF-" + bone]] += share


mid = np.abs(x) < .1
# Skull, hair and the knot at the back of it are one hard piece; the collar and the badges stay with the chest.
if STAND:  # The helmet is hard; the tubes stay with the back they are plugged into.
    tubes = (np.abs(x) < .24) & (y > .1) & (z > 1.5)
    give(((np.abs(x) < .12) & ~tubes) * smooth(1.575, 1.625, z), "head")
    give(tubes * smooth(.1, .13, y), "spine.003")
collar = mid & (z > 1.5) & (z < 1.69) & (np.hypot(x, y - .03) > .078) & ~((y < .0) & (z > 1.6))
if not STAND:
    give((mid & ~collar) * smooth(1.6, 1.655, z + .25 * np.clip(-y, 0, .1)), "head")
    give(collar * 1.0, "spine.003")
# No arm pulls at the middle of the coat, and no leg at anything above the belt.
for side, sgn in (("L", 1), ("R", -1)):
    for n in ("upper_arm", "forearm", "hand", "shoulder"):
        W[:, at["DEF-%s.%s" % (n, side)]] *= smooth(.03, .14, x * sgn) if n == "shoulder" else smooth(.13, .24, x * sgn)
    for n in ("thigh", "shin", "foot", "toe"):
        W[:, at["DEF-%s.%s" % (n, side)]] *= 1 - smooth(.95, 1.06, z)
empty = W.sum(1) < .01
have = np.flatnonzero(~empty)
for i in np.flatnonzero(empty):
    W[i] = W[have[np.argmin(((P[have] - P[i]) ** 2).sum(1))]]
top = np.argsort(-W, 1)[:, 4:]
np.put_along_axis(W, top, 0, 1)
W /= W.sum(1, keepdims=True)
body.vertex_groups.clear()
for j, n in enumerate(names):
    g = body.vertex_groups.new(name=n)
    r = np.round(W[:, j], 3)
    for w in np.unique(r[r > 0]):
        g.add(np.flatnonzero(r == w).tolist(), float(w), "REPLACE")
eyes.vertex_groups.new(name="DEF-head").add(range(len(eyes.data.vertices)), 1.0, "REPLACE")
for m in bpy.data.materials:
    m.name = ("Stand" if STAND else "Josuke") + ("Eyes" if "eye" in m.name else "Body")  # AltColors leaves eyes alone, and finds the skin by itself.
bpy.ops.object.select_all(action="DESELECT")
eyes.select_set(True)
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = body.data.name = "Body"
for p in body.data.polygons:
    p.use_smooth = True
print("INFO triangles", sum(len(p.vertices) - 2 for p in body.data.polygons), "bones", len(rig.data.bones))
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
body.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_animations=False, export_morph=False, export_skins=True, export_yup=True)

if PIC:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = sc.render.resolution_y = 900
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.3
    pb = rig.pose.bones

    def turn(n, axis, deg):  # About an axis of the world.
        b = pb["DEF-" + n]
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = (b.bone.matrix_local.to_quaternion().inverted() @ Quaternion(axis, math.radians(deg)) @ b.bone.matrix_local.to_quaternion()) @ b.rotation_quaternion
    for side, m in (("L", 1), ("R", -1)):
        turn("upper_arm." + side, (0, 1, 0), 65 * m)
        turn("forearm." + side, (0, 0, 1), -80 * m)
        for f in ("index", "middle", "ring", "pinky"):
            for i in (1, 2, 3):
                turn("f_%s.0%d.%s" % (f, i, side), (0, 1, 0), 70 * m)
    turn("thigh.L", (1, 0, 0), -60)
    turn("shin.L", (1, 0, 0), 70)
    turn("thigh.R", (1, 0, 0), 20)
    turn("head", (0, 0, 1), 40)
    for n, d in (("front", (0, -1, 0)), ("side", (1, -.4, .1)), ("back", (-.3, 1, .1))):
        d = Vector(d).normalized()
        cam.location = Vector((0, 0, .95)) + d * 6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = PIC[0] + ("/stand_%s.png" if STAND else "/posed_%s.png") % n
        bpy.ops.render.render(write_still=True)
