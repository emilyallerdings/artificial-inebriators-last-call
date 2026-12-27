"""Makes the light in-game copy of the owner's cyborg, and his right forearm as a rocket.
  blender -b --factory-startup --python tools/import/fit_cyborg.py -- "custom models/GD/cyborg.glb" assets/fighters/cyborg.glb assets/weapons/cyborg_fist.glb
The model already has the game's bones and stands in a T-pose. It is 1.3 million triangles, so: thin it roughly, throw away what
other plates of the same bone always hide, thin it to size, shrink the pictures. The owner's file isn't changed."""
import math
import sys
import time

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

SRC, OUT, FIST = sys.argv[sys.argv.index("--") + 1:][:3]
T0 = time.time()
# Triangles left of each material.
WANT = {"M_torso": 9500, "gold": 13000, "gold_satin": 250, "M_head": 11000, "cable_red": 4000, "eye": 220, "glow": 1200, "hair": 3500, "rubber": 4500,
        "sensor": 160, "M_skin": 9500, "M_shoulders": 5000, "M_forearms": 6000, "M_hands": 5500, "M_upperarms": 4500, "M_legs": 6500, "M_shins": 8000}
BIG = ("head", "skin", "torso")  # These pictures stay 2048, the rest 1024.


def say(*a):
    print("INFO", *a, "%.0fs" % (time.time() - T0), flush=True)


def only(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def thin(o, want):
    have = tris(o)
    if have <= want:
        return
    only(o)
    m = o.modifiers.new("Thin", "DECIMATE")
    m.ratio = want / have
    m.use_collapse_triangulate = True
    while o.modifiers[0] != m:
        bpy.ops.object.modifier_move_up(modifier=m.name)
    bpy.ops.object.modifier_apply(modifier=m.name)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = next(o for o in bpy.data.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers))
for o in [o for o in bpy.data.objects if o.type == "MESH" and o != body]:
    bpy.data.objects.remove(o)  # The importer's bone shape.
say("read", tris(body))
only(body)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.separate(type="MATERIAL")
bpy.ops.object.mode_set(mode="OBJECT")
parts = {}
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    name = o.data.materials[o.data.polygons[0].material_index].name
    if o.data.has_custom_normals:
        only(o)
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)  # The file splits points at every seam; thinning would tear them.
    if name.startswith("gold"):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)  # The chains came inside out.
    bm.to_mesh(o.data)
    bm.free()
    parts[name] = o
    have = tris(o)
    thin(o, WANT[name] * 3)
    print("  %-12s %7d -> %6d" % (name, have, tris(o)))
say("thinned roughly")

# Which bone each face belongs to; None if its points don't agree.
UP = [Vector((math.cos(a) * math.sqrt(1 - h * h), math.sin(a) * math.sqrt(1 - h * h), h)) for i in range(48) for h in [(i + 0.5) / 48] for a in [i * 2.399963]]
groups = {}
owner = {}
for name, o in parts.items():
    me = o.data
    names = [g.name for g in o.vertex_groups]
    main = []
    for v in me.vertices:
        g = max(v.groups, key=lambda g: g.weight)
        main.append(names[g.group] if g.weight > 0.99 else None)
    own = []
    for p in me.polygons:
        s = {main[i] for i in p.vertices}
        b = s.pop() if len(s) == 1 else None
        own.append(b)
        if b:
            V, F = groups.setdefault(b, ([], []))
            n = len(V)
            V.extend(me.vertices[i].co.copy() for i in p.vertices)
            F.append(tuple(range(n, n + len(p.vertices))))
    owner[name] = own
trees = {b: BVHTree.FromPolygons(V, F) for b, (V, F) in groups.items()}
gone = 0
for name, o in parts.items():
    if name in ("eye", "sensor", "glow", "hair"):
        continue
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    bad = []
    for f, b in zip(bm.faces, owner[name]):
        if b is None or f.normal.length < 0.5:
            continue
        turn = f.normal.to_track_quat("Z", "Y")
        at = f.calc_center_median() + f.normal * 2e-4
        if all(trees[b].ray_cast(at, turn @ d, 0.6)[0] is not None for d in UP):
            bad.append(f)
    gone += len(bad)
    print("  %-12s hidden %6d of %6d" % (name, len(bad), len(bm.faces)))
    bmesh.ops.delete(bm, geom=bad, context="FACES")
    bm.to_mesh(o.data)
    bm.free()
say("hidden faces removed:", gone)

total = 0
for name, o in parts.items():
    thin(o, WANT[name])
    only(o)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    total += tris(o)
    for v in o.data.vertices:
        assert v.groups, name
    print("  %-12s %6d" % (name, tris(o)))
say("triangles", total)

for i in bpy.data.images:
    if i.size[0] == 0:
        continue
    size = 2048 if any(b in i.name.lower() for b in BIG) else 1024
    print("  picture", i.name, tuple(i.size), "->", size)
    if max(i.size) > size:
        i.scale(size, size)
        i.pack()

# ------------------------------------------------------------------------------------------------------------ the fist
arm = []
bones = {b.name for b in rig.data.bones if b.name.endswith(".R") and ("forearm" in b.name or "hand" in b.name or "DEF-f_" in b.name or "thumb" in b.name)}
at = rig.matrix_world @ rig.data.bones["DEF-hand.R"].head_local
bpy.context.view_layer.objects.active = rig
order = [b for b in rig.data.bones if b.name in bones and ("DEF-f_" in b.name or "thumb" in b.name)]
bend = {}
for b in order:  # Parents come first. The same closed fist as in poser.gd.
    a = Matrix.Rotation(math.radians(20), 3, (0, -1, 0)) if "thumb" in b.name else Matrix.Rotation(math.radians(80), 3, (0, -1, 0))
    p = bend.get(b.parent.name, Matrix.Identity(4))
    h = rig.matrix_world @ b.head_local
    bend[b.name] = p @ Matrix.Translation(h) @ a.to_4x4() @ Matrix.Translation(-h)
turn = Matrix.Rotation(math.radians(-90), 4, "Z") @ Matrix.Translation(-at)  # It points at -X; a shot flies toward +Y here, -Z in the game.
for name, o in parts.items():
    names = [g.name for g in o.vertex_groups]
    mine = [max(v.groups, key=lambda g: g.weight).group for v in o.data.vertices]
    mine = [names[g] if names[g] in bones else None for g in mine]
    if not any(mine):
        continue
    c = o.copy()
    c.data = o.data.copy()
    bpy.context.scene.collection.objects.link(c)
    c.modifiers.clear()
    c.parent = None
    world = o.matrix_world.copy()
    c.matrix_world = Matrix.Identity(4)
    c.vertex_groups.clear()
    for v, b in zip(c.data.vertices, mine):
        if b:
            v.co = turn @ bend.get(b, Matrix.Identity(4)) @ world @ v.co
    bm = bmesh.new()
    bm.from_mesh(c.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v, b in zip(bm.verts, mine) if b is None], context="VERTS")
    bm.to_mesh(c.data)
    bm.free()
    arm.append(c)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = objs[0].data.name = name
    return objs[0]


def write(objs, path, skin):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=92, export_animations=False, export_morph=False, export_skins=skin, export_yup=True, export_tangents=False)


fist = join(arm, "cyborg_fist")
lo = [min(v.co[i] for v in fist.data.vertices) for i in range(3)]
hi = [max(v.co[i] for v in fist.data.vertices) for i in range(3)]
say("fist", tris(fist), [round(x, 3) for x in lo + hi])
write([fist], FIST, False)
body = join(list(parts.values()), "Body")
write([rig, body], OUT, True)
say("written", tris(body))
