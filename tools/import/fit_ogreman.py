"""Puts Ogreman on the game's bones.
  blender -b --factory-startup --python tools/import/fit_ogreman.py -- "custom models/ogre/ogreman.glb" assets/fighters/ogreman.glb [picture.png]
The model is light already (8500 triangles) and stands in a T-pose with a skeleton of its own; the bones only need the game's names. The source isn't changed."""
import math
import sys

import bpy
from mathutils import Vector

SRC, OUT, *PIC = sys.argv[sys.argv.index("--") + 1:]
NAMES = {"hips": "DEF-hips", "spine": "DEF-spine.001", "chest": "DEF-spine.003", "neck": "DEF-neck", "head": "DEF-head"}
for s in "lr":
    for a, b in (("shoulder", "shoulder"), ("upperarm", "upper_arm"), ("forearm", "forearm"), ("hand", "hand"), ("thigh", "thigh"), ("shin", "shin"), ("foot", "foot")):
        NAMES["%s_%s" % (a, s)] = "DEF-%s.%s" % (b, s.upper())

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = next(o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig)
for o in [o for o in bpy.data.objects if o not in (rig, body)]:  # The importer's bone shapes.
    if o.type == "MESH":
        bpy.data.objects.remove(o)
for b in rig.data.bones:
    if b.name not in NAMES:
        raise SystemExit("unknown bone " + b.name)
    b.name = NAMES[b.name]  # The weights follow.
MATERIALS = {"ShrekHead": "Face", "Material": "Eyes", "ShrekBody": "Clothes and hands", "ShrekBody.001": "Teeth", "ShrekBody.002": "Vest", "ShrekBody.003": "Lace", "ShrekBody.004": "Shirt", "ShrekBody.005": "Boots"}
for m in bpy.data.materials:  # AltColors goes by these names: face, eyes and teeth stay as they are.
    m.name = MATERIALS.get(m.name, m.name)
rig.name = "Rig"
body.name = body.data.name = "Body"
P = [body.matrix_world @ v.co for v in body.data.vertices]
print("INFO size", [round(max(p[i] for p in P) - min(p[i] for p in P), 3) for i in range(3)], "lowest", round(min(p.z for p in P), 3))
print("INFO groups", sorted(g.name for g in body.vertex_groups), "loose", sum(1 for v in body.data.vertices if not v.groups))
bpy.ops.object.select_all(action="DESELECT")
for o in (rig, body):
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_animations=False, export_morph=False, export_skins=True, export_yup=True)

if PIC:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 1500, 1100
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.location = (1.6, -5.2, 1.7)
    cam.rotation_euler = (Vector((0, 0, 1.05)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = PIC[0]
    bpy.ops.render.render(write_still=True)
