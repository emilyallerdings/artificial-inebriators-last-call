"""Gives Star Platinum's fingers to their bones (the downloaded model moves each hand in one piece), so he can make a fist and point:
python finger_star_platinum.py assets/fighters/jotaro_star_platinum.glb    Changes the file in place; doing it twice changes nothing more."""
import json
import struct
import sys

import numpy as np

raw = bytearray(open(sys.argv[1], "rb").read())
n = struct.unpack("<I", raw[12:16])[0]
g, base = json.loads(raw[20:20 + n]), 28 + n
KIND = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDE = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def view(i):  # A window on the file itself: writing to it changes the file.
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    t, c = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
    return np.ndarray((a["count"], c), t, raw, base + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or t.itemsize * c, t.itemsize))


skin = g["skins"][0]
names = [g["nodes"][x]["name"] for x in skin["joints"]]
at = {m: np.linalg.inv(b.reshape(4, 4).T)[:3, 3] for m, b in zip(names, view(skin["inverseBindMatrices"]))}
p = g["meshes"][0]["primitives"][0]
pos, js, ws = (view(p["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
one = 1.0 if ws.dtype == np.dtype("<f4") else float(np.iinfo(ws.dtype).max)
# Separate pieces: the studs on the back of the glove stay on the hand.
_, same = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
same = same.reshape(-1)
up = np.arange(same.max() + 1)


def top(i):
    while up[i] != i:
        up[i] = up[up[i]]
        i = up[i]
    return i


for a, b, c in same[view(p["indices"]).reshape(-1, 3)]:
    up[top(a)] = top(b)
    up[top(b)] = top(c)
piece = np.array([top(i) for i in same])
long = {q: np.abs(pos[piece == q][:, 0]).max() for q in set(piece)}
changed = 0
for i, v in enumerate(pos):
    if abs(v[0]) < 0.78 or long[piece[i]] < 0.9:
        continue
    s = "L" if v[0] > 0 else "R"
    best = None
    for f in ("f_index", "f_middle", "f_ring", "f_pinky", "thumb"):
        pts = [at["DEF-%s.0%d.%s" % (f, k, s)] for k in (1, 2, 3)]
        pts.append(pts[2] + (pts[2] - pts[1]) * 1.2)
        along = 0.0
        for k in range(3):
            d = pts[k + 1] - pts[k]
            size = np.linalg.norm(d)
            x = np.dot(v - pts[k], d) / size
            away = np.abs(v - pts[k] - d / size * np.clip(x, 0, size)) * ((1, 0.6, 1.4) if f != "thumb" else (1, 1, 1))  # Fingers lie side by side in z.
            far = np.linalg.norm(away)
            if best is None or far < best[0]:
                best = (far, f, along + (x if k == 0 else max(x, 0.0)), [0.004 if f != "thumb" else 0.012, np.linalg.norm(pts[1] - pts[0]), np.linalg.norm(pts[2] - pts[0])])
            along += size
    _, f, x, joints = best
    soft = 0.007
    r = [float(np.clip((x - j) / (2 * soft) + 0.5, 0, 1)) for j in joints]
    if r[0] <= 0.0:
        continue  # The palm and the wrist stay as they were.
    share = [1 - r[0], r[0] * (1 - r[1]), r[0] * r[1] * (1 - r[2]), r[0] * r[1] * r[2]]
    js[i] = [names.index("DEF-hand." + s)] + [names.index("DEF-%s.0%d.%s" % (f, k, s)) for k in (1, 2, 3)]
    w = np.array(share) / sum(share) * one
    if one != 1.0:
        w = np.round(w)
        w[np.argmax(w)] += one - w.sum()
    ws[i] = w
    changed += 1
print("points given to fingers:", changed)
open(sys.argv[1], "wb").write(raw)
