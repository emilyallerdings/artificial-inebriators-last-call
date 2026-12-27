"""Gives the smoker cat model the game's bone names: python fit_yani.py "custom models/Yani Neko/smoker_cat.glb" assets/fighters/yani.glb
It already stands in a T-pose facing +Z at the right size, so nothing else changes."""
import json
import struct
import sys

raw = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", raw[12:16])[0]
g, rest = json.loads(raw[20:20 + n]), raw[20 + n:]
to = {"Hips": "DEF-hips", "Spine": "DEF-spine.001", "Chest": "DEF-spine.002", "UpperChest": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head"}
for side, s in (("Left", "L"), ("Right", "R")):
    for a, b in (("Shoulder", "shoulder"), ("UpperArm", "upper_arm"), ("LowerArm", "forearm"), ("Hand", "hand"), ("UpperLeg", "thigh"), ("LowerLeg", "shin"), ("Foot", "foot"), ("Toes", "toe")):
        to[side + a] = "DEF-%s.%s" % (b, s)
    for a, b in (("Index", "f_index"), ("Middle", "f_middle"), ("Ring", "f_ring"), ("Little", "f_pinky")):
        for i, part in enumerate(("Proximal", "Intermediate", "Distal"), 1):
            to[side + a + part] = "DEF-%s.0%d.%s" % (b, i, s)
    for i, part in enumerate(("Metacarpal", "Proximal", "Distal"), 1):
        to[side + "Thumb" + part] = "DEF-thumb.0%d.%s" % (i, s)
joints = g["skins"][0]["joints"]
missing = set(to) - {g["nodes"][j]["name"] for j in joints}
assert not missing, missing
for j in joints:
    x = g["nodes"][j]
    x["name"] = to.get(x["name"], "Bone" + x["name"])  # The cigarette's bone may not share the name of its mesh.
js = json.dumps(g, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
with open(sys.argv[2], "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 20 + len(js) + len(rest)) + struct.pack("<I4s", len(js), b"JSON") + js + rest)
print("renamed", len(to), "of", len(joints), "bones")
