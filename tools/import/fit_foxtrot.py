"""Fits the downloaded MT Foxtrot body to the game's skeleton: python fit_foxtrot.py <Protagonist_Ending_1.glb> <out.glb>
Turns it to face +Z, stands it on the floor, levels the arms to a T-pose, renames the bones, leaves out the phone and animations."""
import json
import struct
import sys

import numpy as np

TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
raw = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", raw[12:16])[0]
g, b = json.loads(raw[20:20 + n]), raw[28 + n:]
nodes = g["nodes"]
parent = {c: i for i, x in enumerate(nodes) for c in x.get("children", [])}


def data(i):
    a = g["accessors"][i]
    v, t, k = g["bufferViews"][a["bufferView"]], TYPES[a["componentType"]], SIZES[a["type"]]
    size = np.dtype(t).itemsize
    return np.ndarray((a["count"], k), t, b, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or k * size, size))


def local(x):
    if "matrix" in x:
        return np.array(x["matrix"]).reshape(4, 4).T
    i, j, k, w = x.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (j * j + k * k), 2 * (i * j - k * w), 2 * (i * k + j * w)], [2 * (i * j + k * w), 1 - 2 * (i * i + k * k), 2 * (j * k - i * w)],
                          [2 * (i * k - j * w), 2 * (j * k + i * w), 1 - 2 * (i * i + j * j)]]) * np.array(x.get("scale", [1, 1, 1]))
    m[:3, 3] = x.get("translation", [0, 0, 0])
    return m


def world(i):
    m = local(nodes[i])
    while i in parent:
        i = parent[i]
        m = local(nodes[i]) @ m
    return m


FLOOR = 0.902
turn = np.diag([-1.0, 1.0, -1.0, 1.0])  # Half a turn about Y.
turn[1, 3] = FLOOR
where = {x["name"]: (turn @ world(i))[:3, 3] for i, x in enumerate(nodes)}
bones = {"root": (None, [0, 0, 0]), "DEF-hips": ("root", [0, 0.13 + FLOOR, 0]), "DEF-spine.001": ("DEF-hips", where["abdomen"]),
         "DEF-spine.002": ("DEF-spine.001", [0, 0.29 + FLOOR, 0]), "DEF-spine.003": ("DEF-spine.002", where["chest"]),
         "DEF-neck": ("DEF-spine.003", where["head"]), "DEF-head": ("DEF-neck", where["head"] + [0, 0.05, 0])}
to = {"abdomen": "DEF-spine.001", "chest": "DEF-spine.003", "head": "DEF-head", "left_hip": "DEF-hips", "right_hip": "DEF-hips"}
lift = {}
for side, s, way in (("left", "L", 1.0), ("right", "R", -1.0)):
    up, low, hand = (where["%s_%s" % (side, k)] for k in ("upper_arm", "lower_arm", "hand"))
    fingers = where[side + "_fingers"]
    at = up.copy()
    pose = []
    for a, z in ((up, low), (low, hand), (hand, fingers)):
        d = (z - a) / np.linalg.norm(z - a)
        x = np.array([way, 0.0, 0.0])
        c = np.cross(d, x)
        k = np.array([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]])
        pose.append((np.eye(3) + k + k @ k / (1 + d @ x), a, at.copy()))
        at = at + x * np.linalg.norm(z - a)
    for name, i in (("upper_arm", 0), ("lower_arm", 1), ("hand", 2), ("thumb", 2), ("fingers", 2)):
        lift["%s_%s" % (side, name)] = pose[i]
        to["%s_%s" % (side, name)] = "DEF-%s.%s" % (("upper_arm", "forearm", "hand")[i], s)
    to[side + "_collar"] = "DEF-spine.003"
    bones["DEF-shoulder." + s] = ("DEF-spine.003", up * [0.35, 1, 1])
    bones["DEF-upper_arm." + s] = ("DEF-shoulder." + s, pose[0][2])
    bones["DEF-forearm." + s] = ("DEF-upper_arm." + s, pose[1][2])
    bones["DEF-hand." + s] = ("DEF-forearm." + s, pose[2][2])
    above = "DEF-hips"
    for old, new in (("thigh", "thigh"), ("calf", "shin"), ("foot", "foot")):
        to["%s_%s" % (side, old)] = "DEF-%s.%s" % (new, s)
        bones["DEF-%s.%s" % (new, s)] = (above, where["%s_%s" % (side, old)])
        above = "DEF-%s.%s" % (new, s)
    foot = where[side + "_foot"]
    bones["DEF-toe." + s] = (above, [foot[0], 0.02, foot[2] + 0.12])
names = list(bones)
index = {k: i for i, k in enumerate(names)}
spots = np.array([bones[k][1] for k in names], float)

out = {"asset": {"version": "2.0", "generator": "fit_foxtrot.py"}, "scene": 0, "scenes": [{"nodes": [0, len(names)]}], "nodes": [], "buffers": [], "bufferViews": [],
       "accessors": [], "materials": [], "textures": [], "images": [], "samplers": [{"magFilter": 9729, "minFilter": 9987}], "meshes": [{"name": "Body", "primitives": []}]}
blob = bytearray()


def view(x, target=None):
    while len(blob) % 4:
        blob.append(0)
    v = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(x)}
    if target:
        v["target"] = target
    blob.extend(x)
    out["bufferViews"].append(v)
    return len(out["bufferViews"]) - 1


def accessor(a, kind, code, target=None, bounds=False):
    a = np.ascontiguousarray(a, TYPES[code])
    x = {"bufferView": view(a.tobytes(), target), "componentType": code, "count": len(a), "type": kind}
    if bounds:
        x["min"], x["max"] = a.min(0).tolist(), a.max(0).tolist()
    out["accessors"].append(x)
    return len(out["accessors"]) - 1


for k in names:
    p, at = bones[k]
    x = {"name": k, "translation": (np.array(at, float) - (np.array(bones[p][1], float) if p else 0)).tolist()}
    kids = [index[c] for c in names if bones[c][0] == k]
    if kids:
        x["children"] = kids
    out["nodes"].append(x)
out["nodes"].append({"name": "Body", "mesh": 0, "skin": 0})
skin = g["skins"][0]
old = [nodes[j]["name"] for j in skin["joints"]]
used = {}
for i, x in enumerate(nodes):
    if "mesh" not in x or x["name"] == "Cube":
        continue
    for q in g["meshes"][x["mesh"]]["primitives"]:
        a = q["attributes"]
        pos, nor = data(a["POSITION"]).astype(float), data(a["NORMAL"]).astype(float)
        if "JOINTS_0" in a:
            m = turn  # A skinned mesh is already in the skeleton's space.
            j, w = data(a["JOINTS_0"]), data(a["WEIGHTS_0"]).astype(float)
            w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
        else:
            m = turn @ world(i)
            j, w = np.zeros((len(pos), 4), int) + old.index("head"), np.tile([1.0, 0, 0, 0], (len(pos), 1))
        pos = pos @ m[:3, :3].T + m[:3, 3]
        nor = nor @ np.linalg.inv(m[:3, :3])
        p2, n2, full = np.zeros_like(pos), np.zeros_like(nor), np.zeros((len(pos), len(names)))
        for k, name in enumerate(old):
            share = (w * (j == k)).sum(1)
            if not share.any():
                continue
            r, a0, a1 = lift.get(name, (np.eye(3), np.zeros(3), np.zeros(3)))
            p2 += share[:, None] * ((pos - a0) @ r.T + a1)
            n2 += share[:, None] * (nor @ r.T)
            full[:, index[to.get(name, "DEF-spine.003")]] += share
        top = np.argsort(-full, 1)[:, :4]
        best = np.take_along_axis(full, top, 1)
        mi = q["material"]
        if mi not in used:
            src = g["materials"][mi]
            pbr = src.get("pbrMetallicRoughness", {})
            mat = {"name": src["name"], "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.75, "baseColorFactor": pbr.get("baseColorFactor", [1, 1, 1, 1])}}
            if src.get("alphaMode", "OPAQUE") != "OPAQUE":
                mat["alphaMode"], mat["alphaCutoff"] = "MASK", 0.5
            if "baseColorTexture" in pbr:
                im = g["images"][g["textures"][pbr["baseColorTexture"]["index"]]["source"]]
                bv = g["bufferViews"][im["bufferView"]]
                o = bv.get("byteOffset", 0)
                out["images"].append({"name": im.get("name", "image"), "mimeType": im["mimeType"], "bufferView": view(b[o:o + bv["byteLength"]])})
                out["textures"].append({"source": len(out["images"]) - 1, "sampler": 0})
                mat["pbrMetallicRoughness"]["baseColorTexture"] = {"index": len(out["textures"]) - 1}
            used[mi] = len(out["materials"])
            out["materials"].append(mat)
        out["meshes"][0]["primitives"].append({"material": used[mi], "indices": accessor(data(q["indices"]), "SCALAR", 5125, 34963), "attributes": {
            "POSITION": accessor(p2, "VEC3", 5126, 34962, True), "NORMAL": accessor(n2 / np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9), "VEC3", 5126, 34962),
            "TEXCOORD_0": accessor(data(a["TEXCOORD_0"]), "VEC2", 5126, 34962), "JOINTS_0": accessor(top, "VEC4", 5123, 34962),
            "WEIGHTS_0": accessor(best / best.sum(1, keepdims=True), "VEC4", 5126, 34962)}})
inverse = np.tile(np.eye(4), (len(names), 1, 1))
inverse[:, :3, 3] = -spots
out["skins"] = [{"joints": list(range(len(names))), "skeleton": 0, "inverseBindMatrices": accessor(inverse.transpose(0, 2, 1).reshape(-1, 16), "MAT4", 5126)}]
while len(blob) % 4:
    blob.append(0)
out["buffers"] = [{"byteLength": len(blob)}]
js = json.dumps(out, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
with open(sys.argv[2], "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(blob)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
print("fitted", len(names), "bones", [m["name"] for m in out["materials"]])
