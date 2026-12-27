"""Puts the game's skeleton into the SketchUp Grand Dad (the copy that stands in a T-pose):
blender -b --factory-startup -P tools/import/fit_grand_dad.py -- "custom models/Grand Dad/grand dad.skp" assets/fighters/grand_dad.glb"""
import math
import os
import sys
import tempfile

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "..", "src_art", "toon")]
from read_skp import parts
from toonkit import Rig

src, dest = sys.argv[sys.argv.index("--") + 1:]
SIZE = 1 / 80  # 150 units tall in the file, 1.87 m in the game
found, looks = parts(src)
found = [p for p in found if "#" not in p["name"]]  # the jumping copy has names like body#1
assert sorted(p["name"] for p in found) == ["body", "eye", "face", "glove1", "glove2", "hair", "hat", "pupil1", "pupil2"]
rig = Rig(hip_z=.57, spine=(.66, .79, .91), neck=1.08, head=1.14, top=1.87, shoulder=(.215, .03, .995), elbow=.40, wrist=.60, hip_x=.135, knee_z=.33, ankle_z=.13,
          hand=1.9, foot=.2, arm_r=.075, leg_r=.10, hip_y=.03)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
tmp = tempfile.mkdtemp()
mats = {}


def material(n):
    if n not in mats:
        m = mats[n] = bpy.data.materials.new(n)
        m.use_nodes = True
        t, b = m.node_tree, m.node_tree.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value = 0.75
        if looks[n]["picture"]:
            f = os.path.join(tmp, "gdad_%s.png" % n)
            open(f, "wb").write(looks[n]["picture"])
            x = t.nodes.new("ShaderNodeTexImage")
            x.image = bpy.data.images.load(f)
            t.links.new(x.outputs[0], b.inputs["Base Color"])
            if min(x.image.pixels[3::4]) < 0.99:
                t.links.new(x.outputs[1], b.inputs["Alpha"])
        else:
            b.inputs["Base Color"].default_value = (*[(c / 255) ** 2.2 for c in looks[n]["color"]], 1)
    return mats[n]


ad = bpy.data.armatures.new("Rig")
arm = bpy.data.objects.new("Rig", ad)
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for b in rig.J:
    e = ad.edit_bones.new(b)
    e.head, e.tail = rig.J[b], rig.E[b]
    if rig.parent[b]:
        e.parent = ad.edit_bones[rig.parent[b]]
bpy.ops.object.mode_set(mode="OBJECT")
for p in found:
    ids = list(p["verts"])
    at = {k: i for i, k in enumerate(ids)}
    P = np.array([p["verts"][i] for i in ids]) * SIZE
    me = bpy.data.meshes.new(p["name"])
    me.from_pydata(P.tolist(), [], [[at[i] for i in f[0]] for f in p["faces"]])
    uv = me.uv_layers.new(name="UVMap")
    used = sorted({f[2] for f in p["faces"]})
    for u in used:
        me.materials.append(material(u))
    k = 0
    for q, f in zip(me.polygons, p["faces"]):
        q.material_index = used.index(f[2])
        for c in f[1]:
            uv.data[k].uv = c
            k += 1
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(62))
    ob = bpy.data.objects.new(p["name"], me)
    scene.collection.objects.link(ob)
    n = len(P)
    if p["name"].startswith("glove"):  # a closed fist: it stays one piece
        W = {"DEF-hand." + ("L" if P[:, 0].mean() > 0 else "R"): np.ones(n)}
    elif p["name"] == "body":
        W = rig.weights(P)
        for s in "LR":  # the sleeve ends in the glove and must not follow single fingers
            for b in [b for b in W if b.endswith(s) and ("DEF-f_" in b or "thumb" in b)]:
                W["DEF-hand." + s] = W["DEF-hand." + s] + W.pop(b)
    else:
        W = {"DEF-head": np.ones(n)}
    names = list(W)
    M = np.maximum(np.array([W[b] for b in names]), 0)
    M[M < .01] = 0
    if len(names) > 4:
        M[M < np.sort(M, 0)[-4]] = 0
    assert (M.sum(0) > 1e-6).all()
    M /= M.sum(0)
    for b in rig.J:
        ob.vertex_groups.new(name=b)
    for b, row in zip(names, M):
        for j in np.nonzero(row)[0]:
            ob.vertex_groups[b].add([int(j)], float(row[j]), "REPLACE")
    ob.parent = arm
    ob.modifiers.new("Armature", "ARMATURE").object = arm
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dest), export_format="GLB", export_yup=True, export_animations=False, export_skins=True, export_morph=False, export_image_format="AUTO")
print("FITTED", len(found), "parts", sum(len(p["faces"]) for p in found), "triangles", os.path.getsize(dest), "bytes")
