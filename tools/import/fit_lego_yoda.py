"""Puts the Lego Yoda on the game's bones, and makes his saber's hilt out of the one that came with him.
  blender -b --factory-startup --python tools/import/fit_lego_yoda.py -- lego_yoda.glb assets/fighters/yoda.glb assets/weapons/yoda_saber.glb assets/weapons/yoda_pieces.glb [picture.png]
"Lego Yoda" by charlesavila626 (Sketchfab, CC BY 4.0), see docs/CREDITS.md. The source isn't changed.
Everything is hard plastic, so every piece follows one bone. Only the arms, which come bent, are straightened into a T-pose and bend at the elbow, and
the cape hangs on three strands of its own (parts/hair.gd). The pieces are written out once more, each by itself, for when he falls apart. The legs have no knees; the bones for them are there, but nothing hangs on them."""
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

SRC, OUT, HILT, PIECE, *PIC = sys.argv[sys.argv.index("--") + 1:]
SIZE = 0.21  # The model is 5.2 high.
BACK = 0.68  # How far in front of the middle it stands.
HIP = 1.08  # Where the legs are cut off the block they hang on.
SHOULDER, ELBOW, WRIST = Vector((0.98, -0.62, 2.68)), Vector((1.2, -1.02, 2.42)), Vector((1.21, -1.74, 2.36))  # Of the left arm, in the model's own measure.
GRIP = Vector((1.2, -2.16, 2.36))  # The middle of the hand's hole.
PIECES = {"Object_14": "Legs", "Object_17": "Cape", "Object_19": "Print", "Object_20": "Torso", "Object_23": "Hood", "Object_26": "ArmL", "Object_29": "HandL", "Object_33": "ArmR", "Object_36": "HandR",
          "Object_4": "Head", "Object_5": "Eyes", "Object_6": "Pupils", "Object_8": "Hilt"}
PAINT = {"Skin": ("Skin", None), "White": ("Eyes", None), "Material.005": ("Pupils", None), "Material.008": ("Robe", (0.085, 0.042, 0.016)), "Clothing": ("Clothing", None), "Texture": ("Torso", None), "Metal": ("Metal", None)}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
dg = bpy.context.evaluated_depsgraph_get()
part = {}
for old, new in PIECES.items():  # As it stands there, without its own skeleton.
    o = bpy.data.objects[old]
    e = o.evaluated_get(dg)
    m = bpy.data.meshes.new_from_object(e, preserve_all_data_layers=True, depsgraph=dg)
    m.transform(o.matrix_world)
    part[new] = m
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
for m in bpy.data.materials:
    if m.name in PAINT:
        name, color = PAINT[m.name]
        m.name = name
        m.use_backface_culling = False  # The cape is a single sheet.
        n = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
        if n:
            n.inputs["Metallic"].default_value = 0.0
            n.inputs["Roughness"].default_value = 0.3
            if color:
                n.inputs["Base Color"].default_value = (*color, 1.0)


def edit(m, fn):
    b = bmesh.new()
    b.from_mesh(m)
    fn(b)
    b.to_mesh(m)
    b.free()
    m.update()


def smooth(x, a, b):
    x = min(max((x - a) / (b - a), 0.0), 1.0)
    return x * x * (3 - 2 * x)


# --- The skeleton, in metres -----------------------------------------------------------------------------------------
def put(p):
    return Vector((p[0] * SIZE, (p[1] + BACK) * SIZE, p[2] * SIZE))


sh = put(SHOULDER)
long_u, long_f = (ELBOW - SHOULDER).length * SIZE, (WRIST - ELBOW).length * SIZE
ex = sh.x + long_u
palm = (GRIP - WRIST).length * SIZE
wx = ex + long_f + palm - 0.05  # Things in a hand sit 5 cm further out and 1 cm lower than its bone starts (Body.socket).
J, E, UP = {}, {}, {}


def bone(n, a, b, p):
    J[n], E[n], UP[n] = Vector(a), Vector(b), p


bone("root", (0, 0, 0), (0, 0, 0.1), None)
bone("DEF-hips", (0, 0, HIP * SIZE), (0, 0, 0.31), "root")
bone("DEF-spine.001", (0, 0, 0.31), (0, 0, 0.42), "DEF-hips")
bone("DEF-spine.002", (0, 0, 0.42), (0, 0, 0.53), "DEF-spine.001")
bone("DEF-spine.003", (0, 0, 0.53), (0, 0, 0.655), "DEF-spine.002")
bone("DEF-neck", (0, 0, 0.655), (0, 0, 0.69), "DEF-spine.003")
bone("DEF-head", (0, 0, 0.69), (0, 0, 1.05), "DEF-neck")
for s, S in ((1, ".L"), (-1, ".R")):
    def at(x, y, z): return (x * s, y, z)
    bone("DEF-shoulder" + S, at(0.05, sh.y, sh.z), at(sh.x, sh.y, sh.z), "DEF-spine.003")
    bone("DEF-upper_arm" + S, at(sh.x, sh.y, sh.z), at(ex, sh.y, sh.z), "DEF-shoulder" + S)
    bone("DEF-forearm" + S, at(ex, sh.y, sh.z), at(wx, sh.y, sh.z), "DEF-upper_arm" + S)
    bone("DEF-hand" + S, at(wx, sh.y, sh.z), at(wx + 0.08, sh.y, sh.z), "DEF-forearm" + S)
    lx = 0.5 * SIZE
    bone("DEF-thigh" + S, at(lx, 0, HIP * SIZE), at(lx, 0, 0.12), "DEF-hips")
    bone("DEF-shin" + S, at(lx, 0, 0.12), at(lx, 0, 0.04), "DEF-thigh" + S)
    bone("DEF-foot" + S, at(lx, 0, 0.04), at(lx, -0.09, 0.02), "DEF-shin" + S)
    bone("DEF-toe" + S, at(lx, -0.09, 0.02), at(lx, -0.13, 0.02), "DEF-foot" + S)
# The cape, from the shoulders down: left, middle, right.
CAPE = {"L": [(0.24, 0.05, 0.62), (0.35, 0.1, 0.45), (0.42, 0.14, 0.26), (0.46, 0.16, 0.05)], "M": [(0, 0.15, 0.64), (0, 0.25, 0.46), (0, 0.34, 0.26), (0, 0.4, 0.05)]}
CAPE["R"] = [(-x, y, z) for x, y, z in CAPE["L"]]
for side, line in CAPE.items():
    for i in range(3):
        bone("DEF-cape_%s.%d" % (side, i + 1), line[i], line[i + 1], "DEF-spine.003" if i == 0 else "DEF-cape_%s.%d" % (side, i))


# --- The pieces, each with its bones ---------------------------------------------------------------------------------
def straighten(m, s):
    """The bent arm into a T-pose: each half turned until it points outwards, blended round the elbow. The hand is turned, too: its hole points forward."""
    mir = Matrix.Diagonal((s, 1, 1, 1))
    a, b, c, g = SHOULDER, ELBOW, WRIST, GRIP
    out = Vector((1, 0, 0))
    r1 = (b - a).normalized().rotation_difference(out)
    fore = (c - b).normalized()
    r2 = fore.rotation_difference(out)
    hole = r2 @ Vector((0, 0.26, 0.966))  # Along the hand's hole, before the wrist turns.
    twist = Matrix.Rotation(math.atan2(-1.0, 0.0) - math.atan2(hole.y, hole.z), 3, "X")
    test = twist @ hole
    if test.y > 0 or abs(test.y) < 0.9:
        twist = Matrix.Rotation(-(math.atan2(-1.0, 0.0) - math.atan2(hole.y, hole.z)), 3, "X")
    ends = []
    for v in m.vertices:
        p = mir @ v.co
        along = (p - b).dot(((b - a).normalized() + fore).normalized())
        w = smooth(along, -0.22, 0.22)
        up = r1 @ (p - a)
        low = r2 @ (p - b)
        if "Hand" in m.name:
            low = twist @ low
            w = 1.0
        q = up * (1 - w) + (low + out * (b - a).length) * w
        ends.append(w)
        v.co = Vector((s * (q.x * SIZE + sh.x), q.y * SIZE + sh.y, q.z * SIZE + sh.z))
    return ends


def hangs(p):
    """How a point of the cape is shared between the strands and their three bones."""
    out = {}
    side = smooth(abs(p.x), 0.06, 0.36)
    where = {"M": 1 - side, "L" if p.x > 0 else "R": side}
    x = (0.62 - p.z) / 0.19
    top = smooth(p.z, 0.5, 0.62)
    for k, w in where.items():
        for i in range(3):
            v = max(0.0, 1.0 - abs(min(max(x, 0.5), 2.5) - (i + 0.5)))
            if w * v * (1 - top) > 0.001:
                out["DEF-cape_%s.%d" % (k, i + 1)] = w * v * (1 - top)
    out["DEF-spine.003"] = top
    return out


weights, objects = {}, []
for name, m in part.items():
    m.name = name
    if name == "Hilt":
        continue
    if name[:3] in ("Arm", "Han"):
        s, S = (1, ".L") if name[-1] == "L" else (-1, ".R")
        k = straighten(m, s)
        rows = [{"DEF-hand" + S: 1.0}] * len(k) if name.startswith("Hand") else [{"DEF-upper_arm" + S: 1 - w, "DEF-forearm" + S: w} for w in k]
    else:
        for v in m.vertices:
            v.co = put(v.co)
        if name == "Legs":
            def cut(b):
                r = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=(0, 0, HIP * SIZE), plane_no=(0, 0, 1))
                edges = [g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
                bmesh.ops.split_edges(b, edges=edges)
                for low in (True, False):
                    rim = [q for q in b.edges if q.is_boundary and all(abs(v.co.z - HIP * SIZE) < 1e-4 for v in q.verts) and (sum(f.calc_center_median().z for f in q.link_faces) < HIP * SIZE) == low]
                    bmesh.ops.holes_fill(b, edges=rim, sides=0)
            edit(m, cut)
            b = bmesh.new()  # Which side of the cut each corner belongs to is a matter of its faces.
            b.from_mesh(m)
            rows = []
            for v in b.verts:
                z = sum(f.calc_center_median().z for f in v.link_faces) / max(len(v.link_faces), 1)
                x = sum(f.calc_center_median().x for f in v.link_faces) / max(len(v.link_faces), 1)
                rows.append({"DEF-hips": 1.0} if z > HIP * SIZE - 0.001 and v.co.z > HIP * SIZE - 0.001 else {"DEF-thigh.L" if x > 0 else "DEF-thigh.R": 1.0})
            b.free()
        elif name == "Cape":
            rows = [hangs(v.co) for v in m.vertices]
        elif name in ("Torso", "Print"):
            rows = [{"DEF-spine.003": t, "DEF-hips": 1 - t} for t in (smooth(v.co.z, 0.27, 0.5) for v in m.vertices)]
        else:
            rows = [{"DEF-head": 1.0}] * len(m.vertices)
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    for i, row in enumerate(rows):
        for b, w in row.items():
            if w > 0.0:
                (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i], w, "REPLACE")
    objects.append(o)

loose = []  # Each by itself, round its own middle. Where that was goes along as the object's place.
for names in (["Head", "Eyes", "Pupils"], ["Hood"], ["Torso", "Print"], ["Legs"], ["Cape"], ["ArmL", "HandL"], ["ArmR", "HandR"]):
    copies = []
    for n in names:
        c = bpy.data.objects.new(n, bpy.data.objects[n].data.copy())
        bpy.context.collection.objects.link(c)
        copies.append(c)
    bpy.ops.object.select_all(action="DESELECT")
    for c in copies:
        c.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    if len(copies) > 1:
        bpy.ops.object.join()
    c = bpy.context.view_layer.objects.active
    c.name = "Piece" + names[0]
    c.vertex_groups.clear()
    mid = sum((v.co for v in c.data.vertices), Vector()) / len(c.data.vertices)
    c.data.transform(Matrix.Translation(-mid))
    c.location = mid
    loose.append(c)

arm = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for n in J:
    b = arm.edit_bones.new(n)
    b.head, b.tail = J[n], E[n]
    if UP[n]:
        b.parent = arm.edit_bones[UP[n]]
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.select_all(action="DESELECT")
for o in objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = objects[0]
bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = body.data.name = "Body"
body.parent = rig
body.modifiers.new("Rig", "ARMATURE").object = rig
P = [v.co for v in body.data.vertices]
print("INFO size", [round(max(p[i] for p in P) - min(p[i] for p in P), 3) for i in range(3)], "top", round(max(p.z for p in P), 3), "faces", len(body.data.polygons), "loose", sum(1 for v in body.data.vertices if not v.groups))
print("INFO shoulder", [round(v, 3) for v in sh], "elbow", round(ex, 3), "wrist", round(wx, 3), "materials", [m.name for m in body.data.materials])


def export(objs, path, skins):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_animations=False, export_morph=False, export_skins=skins, export_yup=True)


export([rig, body], OUT, True)
export(loose, PIECE, False)
for o in loose:
    bpy.data.objects.remove(o)
hilt = part["Hilt"]  # Its grip in the middle, pointing ahead.
mid = Vector((-2.83, -0.14, 0.95))
for v in hilt.vertices:
    p = (v.co - mid) * SIZE * 0.72
    v.co = Vector((p.x, -p.z, p.y))
h = bpy.data.objects.new("Hilt", hilt)
bpy.context.collection.objects.link(h)
print("INFO the blade comes out at", round(-min(v.co.y for v in hilt.vertices), 3))
export([h], HILT, False)

if PIC:
    h.location = (wx + 0.05, sh.y, sh.z - 0.0117)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 1100, 900
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    for i, at in enumerate(((0.9, -2.6, 0.9), (-1.4, 2.4, 1.2))):
        cam.location = at
        cam.rotation_euler = (Vector((0, 0, 0.55)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = PIC[0].replace(".png", "%d.png" % i)
        bpy.ops.render.render(write_still=True)
