"""Renders many glb files in one grid, to look at them.
blender --background --factory-startup --python contact_sheet.py -- out.png [--yaw=180] [--cols=7] [--cell=2.4] [--fit] [--pose] [--at=height shown in the middle] a.glb b.glb ...
The camera looks at the front of a model that faces +Z in glTF (-Y in Blender)."""
import math
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
opt = dict((a[2:].split("=") + ["1"])[:2] for a in args if a.startswith("--"))
files = [a for a in args if not a.startswith("--")]
out, files = files[0], files[1:]
yaw, cols, cell, fit = float(opt.get("yaw", 0)), int(opt.get("cols", 7)), float(opt.get("cell", 2.4)), "fit" in opt

# Blender axes: the model faces -Y, his left is +X.
POSE = {"DEF-spine.002": [("X", 12), ("Z", 15)], "DEF-head": [("Z", 25)], "DEF-upper_arm.L": [("Y", 55)], "DEF-forearm.L": [("Z", -70)],
        "DEF-upper_arm.R": [("Z", 60)], "DEF-forearm.R": [("Z", 70)], "DEF-hand.R": [("X", 30)], "DEF-thigh.L": [("X", -55)], "DEF-shin.L": [("X", 60)],
        "DEF-thigh.R": [("X", 25)], "DEF-shin.R": [("X", 25)]}

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
rows = math.ceil(len(files) / cols)
for i, f in enumerate(files):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            o.hide_render = True
        if o.type == "ARMATURE":
            for b in o.pose.bones:
                b.custom_shape = None
            if "pose" in opt:  # a lunge with bent arms and a turned head: shows wrong joints and weights
                for bone, turns in POSE.items():
                    if bone in o.pose.bones:
                        b = o.pose.bones[bone]
                        r = Matrix.Identity(4)
                        for axis, deg in turns:
                            r = Matrix.Rotation(math.radians(deg), 4, axis) @ r
                        head = Matrix.Translation(b.head)
                        b.matrix = head @ r @ head.inverted() @ b.matrix
                        bpy.context.view_layer.update()
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    tris = 0
    for o in new:
        if o.type == "MESH" and not o.hide_render:
            e = o.evaluated_get(dg)
            m = e.to_mesh()
            tris += sum(len(p.vertices) - 2 for p in m.polygons)
            pts += [e.matrix_world @ v.co for v in m.vertices]
            e.to_mesh_clear()
    lo = Vector([min(p[k] for p in pts) for k in range(3)])
    hi = Vector([max(p[k] for p in pts) for k in range(3)])
    name = f.replace("\\", "/").split("/")[-1]
    print("SHEET %-28s height %.2f  min(gltf xyz) %.2f %.2f %.2f  max %.2f %.2f %.2f  tris %d" % (
        name, hi.z - lo.z, lo.x, lo.z, -hi.y, hi.x, hi.z, -lo.y, tris))
    s = (cell * 0.85) / max(hi - lo) if fit else 1.0
    c = (lo + hi) / 2 if fit else Vector((0, 0, float(opt.get("at", cell / 2 - 0.15))))
    x, z = (i % cols) * cell, -(i // cols) * cell
    move = Matrix.Translation((x, 0, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Scale(s, 4) @ Matrix.Translation(-c)
    for o in new:
        if o.parent is None:
            o.matrix_world = move @ o.matrix_world
    t = bpy.data.objects.new("label", bpy.data.curves.new("label", "FONT"))
    t.data.body = name[:-4]
    t.data.size = cell * 0.06
    t.location = (x - cell * 0.45, -cell, z - cell * 0.49)
    t.rotation_euler = (math.pi / 2, 0, 0)
    scene.collection.objects.link(t)

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
cam.data.type = "ORTHO"
w, h = cols * cell, rows * cell
cam.data.ortho_scale = max(w, h)
cam.location = ((cols - 1) * cell / 2, -30, -(rows - 1) * cell / 2)
cam.rotation_euler = (math.pi / 2, 0, 0)
cam.data.clip_end = 100
scene.camera = cam
for rot, e in (((math.radians(50), 0, math.radians(-30)), 3.0), ((math.radians(75), 0, math.radians(50)), 1.0)):
    l = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    l.data.energy = e
    l.rotation_euler = rot
    scene.collection.objects.link(l)
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.5, 0.55, 1)
scene.world = world
scene.view_settings.view_transform = "Standard"
for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = e
    except TypeError:
        pass
scene.eevee.taa_render_samples = 8
px = float(opt.get("px", 300))
scene.render.resolution_x, scene.render.resolution_y = int(cols * px), int(rows * px)
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
