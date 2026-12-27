"""Repairs the arm rig of the downloaded Flandre: python fix_flandre.py <in.glb> <out.glb>
The file came with its shoulder joints down at the elbows and part of the blouse tied to the forearms. This puts the joints
where the arms are, lifts the upper arms to a level T-pose and shares the weights out again. Run it on clean_models' output."""
import json
import struct
import sys

import numpy as np

TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
MID = -0.010
SHOULDER, ELBOW = np.array([0.095, 1.085, 0.004]), np.array([0.185, 0.937, 0.002])  # x: distance from the middle

raw = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", raw[12:16])[0]
g, b = json.loads(raw[20:20 + n]), bytearray(raw[28 + n:])


def data(i):
    a = g["accessors"][i]
    v, t, k = g["bufferViews"][a["bufferView"]], TYPES[a["componentType"]], SIZES[a["type"]]
    size = np.dtype(t).itemsize
    return np.ndarray((a["count"], k), t, b, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride", 0) or k * size, size))


def smooth(x, a, z):
    x = np.clip((x - a) / (z - a), 0, 1)
    return x * x * (3 - 2 * x)


skin = g["skins"][0]
names = [g["nodes"][j]["name"].replace("DEF-", "") for j in skin["joints"]]
at = {k: i for i, k in enumerate(names)}
inverse = data(skin["inverseBindMatrices"])
rest = np.linalg.inv(inverse.reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
if rest[at["upper_arm.L"]][1, 3] > 1.0:
    sys.exit("These arms were repaired already.")

way = ELBOW - SHOULDER
reach = np.linalg.norm(way)
way /= reach
new_elbow = SHOULDER + [reach, 0, 0]
turn = np.arctan2(-way[1], way[0])
lift = np.array([[np.cos(turn), -np.sin(turn), 0], [np.sin(turn), np.cos(turn), 0], [0, 0, 1]])

for mesh in g["meshes"]:
    for q in mesh["primitives"]:
        a, name = q["attributes"], g["materials"][q["material"]]["name"]
        if name not in ("Body", "IClothAndBigBow", "OCloth"):
            continue
        pos, nor, joint, weight = (data(a[k]) for k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"))
        w = weight.astype(float)
        w /= w.sum(1, keepdims=True)
        full = np.zeros((len(pos), len(names)))
        for k in range(4):
            np.add.at(full, (np.arange(len(pos)), joint[:, k]), w[:, k])
        out_pos, out_nor = pos.astype(float).copy(), nor.astype(float).copy()
        bow = (pos[:, 1] < 0.945) & (pos[:, 2] < -0.005) & (full[:, at["spine.002"]] > 0.9)
        for side, s in (("L", 1.0), ("R", -1.0)):
            arm = [i for i, k in enumerate(names) if k.endswith("." + side) and k.split(".")[0] in ("shoulder", "upper_arm", "forearm")]
            hand = [i for i, k in enumerate(names) if k.endswith("." + side) and (k.startswith(("hand", "f_", "thumb")))]
            p = pos.astype(float) * [s, 1, 1] - [s * MID, 0, 0]
            nm = nor.astype(float) * [s, 1, 1]
            on = p[:, 0] > 0
            along = (p - SHOULDER) @ way
            part = smooth(along, -0.03, 0.045) * smooth(p[:, 0], 0.07, 0.1) * on * (p[:, 1] > 0.86) * (p[:, 1] < 1.17) * ~bow
            inward = (p - SHOULDER) @ [way[1], -way[0], 0]  # How far toward the waist from the line of the arm.
            part = part * (1 - smooth(inward, 0.07, 0.085))
            if name == "OCloth":
                part = part * 0
            if name == "Body":
                part = np.where((p[:, 0] > 0.13) & on & (p[:, 1] > 0.86) & (p[:, 1] < 1.05), 1.0, part)
            low = smooth(p[:, 0], 0.16, 0.21) if name == "Body" else np.zeros(len(p))
            # Weights: whatever the arm bones held is shared out by where the vertex really is.
            held = full[:, arm].sum(1) + full[:, hand].sum(1) * (part < 0.5) * on
            rest_w = full.copy()
            rest_w[:, arm] = 0
            rest_w[np.ix_((part < 0.5) & on, hand)] = 0
            up = smooth(p[:, 1], 0.95, 1.03)
            rest_w[:, at["spine.003"]] += held * up
            rest_w[:, at["spine.002"]] += held * (1 - up)
            tip = full[:, hand].sum(1) * (part >= 0.5)
            fresh = np.zeros_like(full)
            fresh[:, hand] = full[:, hand] * (part >= 0.5)[:, None]
            fresh[:, at["forearm." + side]] += (1 - tip) * low
            fresh[:, at["upper_arm." + side]] += (1 - tip) * (1 - low)
            total = np.maximum(rest_w.sum(1, keepdims=True), 1e-9)
            full = np.where(on[:, None], rest_w / total * (1 - part)[:, None] + fresh * part[:, None], full)
            # Shape: the upper arm swings up level about the shoulder, the rest goes along.
            raised = (p - SHOULDER) @ lift.T + SHOULDER
            moved = raised * (1 - low)[:, None] + (p - ELBOW + new_elbow) * low[:, None]
            p2 = p * (1 - part)[:, None] + moved * part[:, None]
            n2 = nm * (1 - part * (1 - low))[:, None] + nm @ lift.T * (part * (1 - low))[:, None]
            out_pos[on] = (p2 * [s, 1, 1] + [MID, 0, 0])[on]
            out_nor[on] = (n2 * [s, 1, 1])[on]
        top = np.argsort(-full, 1)[:, :4]
        best = np.take_along_axis(full, top, 1)
        best /= best.sum(1, keepdims=True)
        joint[:] = top
        if weight.dtype == np.float32:
            weight[:] = best
        else:
            m = np.iinfo(weight.dtype).max
            r = np.round(best * m).astype(int)
            r[:, 0] += m - r.sum(1)
            weight[:] = r
        pos[:] = out_pos
        nor[:] = out_nor / np.maximum(np.linalg.norm(out_nor, axis=1, keepdims=True), 1e-9)
        g["accessors"][a["POSITION"]].update(min=pos.min(0).tolist(), max=pos.max(0).tolist())

fixed = rest.copy()
for side, s in (("L", 1.0), ("R", -1.0)):
    world = lambda v: np.array([v[0] * s + MID, v[1], v[2]])
    shift = world(new_elbow) - world(ELBOW)
    for i, k in enumerate(names):
        if k.endswith("." + side):
            if k.startswith("upper_arm"):
                fixed[i][:3, 3] = world(SHOULDER)
            elif k.startswith("shoulder"):
                fixed[i][:3, 3] = world([0.03, 1.085, 0.004])
            elif k.startswith("forearm"):
                fixed[i][:3, 3] = world(new_elbow)
            elif k.startswith(("hand", "f_", "thumb")):
                fixed[i][:3, 3] += shift
inverse[:] = np.linalg.inv(fixed).transpose(0, 2, 1).reshape(-1, 16)
where = {j: i for i, j in enumerate(skin["joints"])}
for p, node in enumerate(g["nodes"]):
    for c in node.get("children", []):
        if p in where and c in where:
            local = np.linalg.inv(fixed[where[p]]) @ fixed[where[c]]
            if "matrix" in g["nodes"][c]:
                g["nodes"][c]["matrix"] = local.T.ravel().tolist()
            else:
                scale = np.array(g["nodes"][p].get("scale", [1, 1, 1]))
                assert np.allclose(scale, 1, atol=1e-3)
                g["nodes"][c]["translation"] = local[:3, 3].tolist()
js = json.dumps(g, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
b += b"\0" * (-len(b) % 4)
with open(sys.argv[2], "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(b)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(b), b"BIN\0") + bytes(b))
print("arms repaired")
