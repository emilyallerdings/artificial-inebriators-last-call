"""Puts the owner's Flowery (loose blocks, no skeleton) onto the game's bones.
  blender -b --factory-startup --python tools/import/fit_flowery.py -- "custom models/Flowery/flowery.glb" assets/fighters/flowery.glb
Every block follows one bone, stiff, the way he was made. His coat hangs over his shoulders as in his own pose "how one piece
admirals wear their coats"; it has bones of its own (coat, coat_sleeve, coat_cuff), moved by src/roster/parts/flowery_look.gd.
His hands and faces are separate meshes, so that the game can swap them. The owner's file isn't changed."""
import json
import os
import struct
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
SIZE = 0.8  # He is 2.47 m to the tip of his hair in his own file.
COAT = "how one piece admirals wear their coats for some reason"

raw = open(SRC, "rb").read()
size = struct.unpack("<I", raw[12:16])[0]
doc = json.loads(raw[20:20 + size])
blob = raw[28 + size:]


def first(i):
    a = doc["accessors"][i]
    n = {"VEC3": 3, "VEC4": 4}[a["type"]]
    return struct.unpack_from("<%df" % n, blob, doc["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0))


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
things = bpy.data.objects
for o in things:
    o.animation_data_clear()
# The importer leaves everybody in the last pose it read: back to how the file has them.
for n in doc["nodes"]:
    o = things.get(n["name"])
    if o is None or "mesh" in n or n["name"] in ("GLTF_SceneRootNode", "root") or "camera" in n:
        continue
    t, r, s = n.get("translation", (0, 0, 0)), n.get("rotation", (0, 0, 0, 1)), n.get("scale", (1, 1, 1))
    o.rotation_mode = "QUATERNION"
    o.location, o.rotation_quaternion, o.scale = (t[0], -t[2], t[1]), (r[3], r[0], -r[2], r[1]), (s[0], s[2], s[1])
pose = next(a for a in doc["animations"] if a["name"] == COAT)
for ch in pose["channels"]:
    name = doc["nodes"][ch["target"]["node"]]["name"]
    if "Mantle" not in name and "sleeve" not in name:
        continue
    o, v = things[name], first(pose["samplers"][ch["sampler"]]["output"])
    if ch["target"]["path"] == "rotation":
        o.rotation_quaternion = (v[3], v[0], -v[2], v[1])
    elif ch["target"]["path"] == "translation":
        o.location = (v[0], -v[2], v[1])
    else:
        o.scale = (v[0], v[2], v[1])
for n in ("r_eye_open_35", "l_eye_open_48", "mouth_open_40"):  # Kept hidden inside his head; out to the front with them.
    things[n].location = (0, 0, 0)
bpy.context.view_layer.update()


def at(name):
    return things[name].matrix_world.translation * SIZE


# Which bone, and which mesh, a block belongs to: the nearest of these above it.
BONE = {
    "pelvis_20": "DEF-hips", "lowertorso_24": "DEF-spine.001", "uppertorso_131": "DEF-spine.003", "neck_64": "DEF-neck", "head_61": "DEF-head",
    "My cool Mantle!_126": "coat",
}
for s, w in (("L", "left"), ("R", "right")):
    x = s.lower()
    i = 0 if s == "R" else 1
    BONE.update({
        ("right leg_8", "left leg_17")[i]: "DEF-thigh." + s, ("right knee_5", "left knee_14")[i]: "DEF-shin." + s, ("right foot_2", "left foot_11")[i]: "DEF-foot." + s,
        ("right arm_87", "left arm_110")[i]: "DEF-upper_arm." + s, ("right elbow_84", "left elbow_107")[i]: "DEF-forearm." + s, ("right hand_81", "left hand_104")[i]: "DEF-hand." + s,
        ("r_sleeve_117", "l_sleeve_123")[i]: "coat_sleeve." + s, ("r_sleeve_elbow_114", "l_sleeve_elbow_120")[i]: "coat_cuff." + s})
MESH = {"r_eye_base_33": "eyes_happy", "l_eye_base_46": "eyes_happy", "r_eye_open_35": "eyes_open", "l_eye_open_48": "eyes_open",
        "right iris_44": "eyes_open", "left iris_52": "eyes_open", "eyeballs_53": "eyes_open", "mouth_base_38": "mouth_smile", "mouth_open_40": "mouth_open"}
for s, n in (("r", (67, 70, 73, 76, 79)), ("l", (90, 93, 96, 99, 102))):
    for kind, new, k in (("neutral", "open", n[0]), ("fist", "fist", n[1]), ("flipoff", "", n[2]), ("peace", "peace", n[3]), ("point", "point", n[4])):
        MESH["%s_hand_%s_%d" % (s, kind, k)] = "hand_%s_%s" % (new, s.upper()) if new else ""

groups = {}
for o in [o for o in things if o.type == "MESH"]:
    bone, mesh, p = None, "body", o
    while p:
        if p.name.startswith("boundry"):
            mesh = ""
        if p.name in MESH and mesh == "body":
            mesh = MESH[p.name]
        if p.name in BONE and bone is None:
            bone = BONE[p.name]
        p = p.parent
    if mesh == "":
        continue
    assert bone, o.name
    me = o.data.copy()
    me.transform(Matrix.Scale(SIZE, 4) @ o.matrix_world)
    n = bpy.data.objects.new(mesh, me)
    n.vertex_groups.new(name=bone).add(range(len(me.vertices)), 1.0, "REPLACE")
    groups.setdefault(mesh, []).append(n)

# ---------------------------------------------------------------------------------------------------------------- bones
arm = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")


def bone(name, head, parent=None, tail=None):
    b = arm.edit_bones.new(name)
    b.head = head
    b.tail = tail if tail is not None else Vector(head) + Vector((0, 0, 0.08))
    b.parent = arm.edit_bones[parent] if parent else None


hips, low, top, neck, head = at("pelvis_20"), at("lowertorso_24"), at("uppertorso_131"), at("neck_64"), at("head_61")
bone("root", (0, 0, 0))
bone("DEF-hips", hips, "root")
bone("DEF-spine.001", hips.lerp(low, 0.4), "DEF-hips")
bone("DEF-spine.002", hips.lerp(low, 0.8), "DEF-spine.001")
bone("DEF-spine.003", top, "DEF-spine.002")
bone("DEF-neck", neck, "DEF-spine.003")
bone("DEF-head", head, "DEF-neck", head + Vector((0, 0, 0.3)))
bone("coat", Vector((0, 0.06, neck.z + 0.0)), "DEF-spine.003")
for s, i in (("R", 0), ("L", 1)):
    sh, el, wr = at(("right arm_87", "left arm_110")[i]), at(("right elbow_84", "left elbow_107")[i]), at(("right hand_81", "left hand_104")[i])
    bone("DEF-shoulder." + s, sh * 0.4 + top * 0.6, "DEF-spine.003", sh)
    bone("DEF-upper_arm." + s, sh, "DEF-shoulder." + s, el)
    bone("DEF-forearm." + s, el, "DEF-upper_arm." + s, wr)
    bone("DEF-hand." + s, wr, "DEF-forearm." + s, wr + (wr - el) * 0.4)
    th, kn, ft = at(("right leg_8", "left leg_17")[i]), at(("right knee_5", "left knee_14")[i]), at(("right foot_2", "left foot_11")[i])
    bone("DEF-thigh." + s, th, "DEF-hips", kn)
    bone("DEF-shin." + s, kn, "DEF-thigh." + s, ft)
    bone("DEF-foot." + s, ft, "DEF-shin." + s, ft + Vector((0, -0.12, -0.06)))
    bone("coat_sleeve." + s, at(("r_sleeve_117", "l_sleeve_123")[i]), "coat")
    bone("coat_cuff." + s, at(("r_sleeve_elbow_114", "l_sleeve_elbow_120")[i]), "coat_sleeve." + s)
bpy.ops.object.mode_set(mode="OBJECT")

for o in list(things):
    if o != rig and o.name in bpy.context.scene.collection.all_objects:
        bpy.data.objects.remove(o)
total = 0
for mesh, parts in groups.items():
    for o in parts:
        bpy.context.scene.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    o = parts[0]
    o.name = mesh
    o.parent = rig
    o.modifiers.new("Rig", "ARMATURE").object = rig
    o.data.calc_loop_triangles()
    total += len(o.data.loop_triangles)
    print("  %-14s %5d" % (mesh, len(o.data.loop_triangles)))
lo = min(v.co.z for o in things if o.type == "MESH" for v in o.data.vertices)
hi = max(v.co.z for o in things if o.type == "MESH" for v in o.data.vertices)
print("INFO triangles", total, "from %.3f to %.3f m" % (lo, hi), "bones", len(arm.bones))

# ------------------------------------------------------------------------------------------------------------- material
pic = next(i for i in bpy.data.images if i.size[0])
pic.name = "paint"
mat = bpy.data.materials.new("flowery")
mat.use_nodes = True
mat.use_backface_culling = True  # His outlines are shells turned inside out.
tree = mat.node_tree
tex = tree.nodes.new("ShaderNodeTexImage")
tex.image, tex.interpolation = pic, "Closest"
shade = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
shade.inputs["Roughness"].default_value = 0.85
shade.inputs["Metallic"].default_value = 0.0
tree.links.new(tex.outputs["Color"], shade.inputs["Base Color"])
tree.links.new(tex.outputs["Alpha"], shade.inputs["Alpha"])
for o in things:
    if o.type == "MESH":
        o.data.materials.clear()
        o.data.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", export_animations=False, export_yup=True, export_image_format="AUTO")

# Cut out, not blended: the exporter has no switch for it.
raw = open(OUT, "rb").read()
size = struct.unpack("<I", raw[12:16])[0]
doc, rest = json.loads(raw[20:20 + size]), raw[20 + size:]
for m in doc["materials"]:
    m["alphaMode"], m["alphaCutoff"] = "MASK", 0.5
    m.pop("doubleSided", None)
text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
with open(OUT, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(text) + len(rest)) + struct.pack("<II", len(text), 0x4E4F534A) + text + rest)
print("INFO wrote", OUT)
