"""Puts bones in Miku's pigtails, two strands in each, so they can swing: python hair_miku.py assets/fighters/miku.glb
Run it once, after finger_miku.py. The bones move in src/roster/parts/hair.gd: DEF-hair_<side><strand>.<n>, from the root down."""
import json
import struct
import sys

import numpy as np

raw = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", raw[12:16])[0]
g, blob = json.loads(raw[20:20 + n]), bytearray(raw[28 + n:])
KIND = {5121: "u1", 5123: "<u2", 5126: "<f4"}
WIDE = {"VEC3": 3, "VEC4": 4, "MAT4": 16}


def view(i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    t, c = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
    return np.ndarray((a["count"], c), t, blob, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or t.itemsize * c, t.itemsize))


skin = g["skins"][0]
names = [g["nodes"][x]["name"] for x in skin["joints"]]
assert not any("hair_" in x for x in names), "already has them"
inverse = [m.reshape(4, 4).T.copy() for m in view(skin["inverseBindMatrices"])]
head = names.index("DEF-head")
prim = next(p for m in g["meshes"] for p in m["primitives"] if "hairtail" in g["materials"][p["material"]]["name"])
pos = view(prim["attributes"]["POSITION"]).copy()

HEIGHTS = [1.5, 1.36, 1.2, 1.04, 0.88, 0.72, 0.56, 0.42]
lines = {}
for s, sign in (("L", 1), ("R", -1)):
    own = pos[pos[:, 0] * sign > 0]
    for k, side in (("a", 1), ("b", -1)):  # Front strand, back strand.
        pts = []
        for y in HEIGHTS:
            near = own[np.abs(own[:, 1] - y) < 0.09]
            lo, hi = near.min(0), near.max(0)
            wide = (hi[2] - lo[2]) * (0.0 if y > 1.45 else 0.24)
            pts.append([(lo[0] + hi[0]) / 2, y, (lo[2] + hi[2]) / 2 + side * wide])
        lines[s + k] = np.array(pts)

world_head = np.linalg.inv(inverse[head])
head_node = g["nodes"][skin["joints"][head]]
index = {}
for key, pts in lines.items():
    up, up_node = world_head, head_node
    for i, p in enumerate(pts[:-1]):  # The last point is only where the tip hangs.
        here = np.eye(4)
        here[:3, 3] = p
        local = np.linalg.inv(up) @ here
        r = local[:3, :3]
        w = np.sqrt(max(0.0, 1 + np.trace(r))) / 2
        if i == 0:
            u, _, v = np.linalg.svd(r)
            r = u @ v
            q = np.array([r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1]])
            q = np.append(q / (4 * w), w) if w > 0.05 else None
            assert q is not None
        else:
            q = np.array([0.0, 0, 0, 1])
        node = {"name": "DEF-hair_%s.%d" % (key, i + 1), "translation": local[:3, 3].tolist(), "rotation": (q / np.linalg.norm(q)).tolist()}
        g["nodes"].append(node)
        me = len(g["nodes"]) - 1
        up_node.setdefault("children", []).append(me)
        skin["joints"].append(me)
        index[key, i] = len(skin["joints"]) - 1
        inverse.append(np.linalg.inv(here))
        up, up_node = here, node

js, ws = view(prim["attributes"]["JOINTS_0"]), view(prim["attributes"]["WEIGHTS_0"])
one = 255 if ws.dtype == np.uint8 else 1.0
for i, v in enumerate(pos):
    s = "L" if v[0] > 0 else "R"
    a, b = lines[s + "a"], lines[s + "b"]
    ys = np.array(HEIGHTS)
    x = float(np.interp(-v[1], -ys, np.arange(len(ys))))  # How far down, in bones.
    share = {}
    front, back = np.interp(-v[1], -ys, a[:, 2]), np.interp(-v[1], -ys, b[:, 2])
    f = float(np.clip((v[2] - back) / max(front - back, 0.02), 0, 1)) if v[1] < 1.45 else 0.5
    f = f * f * (3 - 2 * f)
    low = min(int(x + 0.5), 6)  # Each bone turns about its upper end: blend round the joint between two of them.
    t = float(np.clip((x + 0.5 - low), 0, 1)) if low > 0 else 1.0
    t = t * t * (3 - 2 * t)
    for key, m in ((s + "a", f), (s + "b", 1 - f)):
        if v[1] >= HEIGHTS[0]:
            share[head] = share.get(head, 0) + m
        elif low == 0:
            y = min(x / 0.5, 1.0)
            share[head] = share.get(head, 0) + m * (1 - y)
            share[index[key, 0]] = m * y
        else:
            share[index[key, low]] = share.get(index[key, low], 0) + m * t
            share[index[key, low - 1]] = share.get(index[key, low - 1], 0) + m * (1 - t)
    top = sorted(share.items(), key=lambda e: -e[1])[:4]
    top += [(0, 0.0)] * (4 - len(top))
    w = np.array([e[1] for e in top])
    w = w / w.sum() * one
    js[i] = [e[0] for e in top]
    ws[i] = np.round(w) if one == 255 else w
    if one == 255:
        ws[i][0] = int(ws[i][0]) + 255 - int(ws[i].astype(int).sum())

while len(blob) % 4:
    blob.append(0)
data = np.array([m.T.reshape(16) for m in inverse], "<f4").tobytes()
g["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
blob += data
g["accessors"].append({"bufferView": len(g["bufferViews"]) - 1, "componentType": 5126, "count": len(inverse), "type": "MAT4"})
skin["inverseBindMatrices"] = len(g["accessors"]) - 1
g["buffers"][0]["byteLength"] = len(blob)
text = json.dumps(g, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
with open(sys.argv[1], "wb") as out:
    out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
print("added", len(index), "bones for", len(pos), "points")
