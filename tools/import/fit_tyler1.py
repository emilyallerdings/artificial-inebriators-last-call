"""Turns the owner's Tyler1 model into the fighter: gives it the game's bone names, thins the densest meshes, shrinks the pictures.
  blender -b --factory-startup --disable-autoexec "custom models/Tyler1/tyler.blend" --python tools/import/fit_tyler1.py -- assets/fighters/tyler1.glb
It already stands in a T-pose, facing the right way, at the right size. The .blend itself isn't changed."""
import sys

import bpy

out = sys.argv[sys.argv.index("--") + 1]
KEEP = {"Body": 0.8, "Shirt": 0.6, "Shorts": 0.5, "Shoes": 0.36, "Socks": 0.4, "Headset": 0.65, "Teeth": 0.45}  # Share of the triangles.
PICTURE = 2048

to = {"Hips": "hips", "Spine": "spine.001", "Chest": "spine.002", "UpperChest": "spine.003", "Neck": "neck", "Head": "head", "Jaw": "jaw", "Eye.L": "eye.L", "Eye.R": "eye.R"}
for s in "LR":
    for a, b in (("Shoulder", "shoulder"), ("UpperArm", "upper_arm"), ("LowerArm", "forearm"), ("Hand", "hand"), ("UpperLeg", "thigh"), ("LowerLeg", "shin"), ("Foot", "foot"), ("Toes", "toe")):
        to["%s.%s" % (a, s)] = "%s.%s" % (b, s)
    for a, b in (("Index", "f_index"), ("Middle", "f_middle"), ("Ring", "f_ring"), ("Little", "f_pinky")):
        for i, part in enumerate(("Proximal", "Intermediate", "Distal"), 1):
            to["%s%s.%s" % (a, part, s)] = "%s.0%d.%s" % (b, i, s)
    for i, part in enumerate(("Metacarpal", "Proximal", "Distal"), 1):
        to["Thumb%s.%s" % (part, s)] = "thumb.0%d.%s" % (i, s)
rig = bpy.data.objects["GymGuy_Rig"]
names = {b.name for b in rig.data.bones}
assert names == set(to), names ^ set(to)
rig.animation_data_clear()
for b in rig.pose.bones:
    b.matrix_basis.identity()
for old, new in to.items():
    rig.data.bones[old].name = "DEF-" + new  # Blender renames the vertex groups along with it.

total = 0
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    if o.data.shape_keys:
        print("shapes", o.name, [(k.name, k.value) for k in o.data.shape_keys.key_blocks])
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)  # The smile is on in the file, so it stays.
    if o.name in KEEP:
        m = o.modifiers.new("Thin", "DECIMATE")
        m.ratio = KEEP[o.name]
        m.use_collapse_triangulate = True
        while o.modifiers[0] != m:
            bpy.ops.object.modifier_move_up(modifier=m.name)
        bpy.ops.object.modifier_apply(modifier=m.name)
    assert all(len(v.groups) for v in o.data.vertices), o.name
    o.data.calc_loop_triangles()
    total += len(o.data.loop_triangles)
    print(o.name, len(o.data.loop_triangles))
print("triangles", total)
for i in bpy.data.images:
    if max(i.size) > PICTURE:
        i.scale(PICTURE, PICTURE)
        i.pack()
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=92, export_animations=False, export_morph=False, export_yup=True, export_tangents=False)
