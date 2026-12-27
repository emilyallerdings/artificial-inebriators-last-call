"""Gives Miku's fingers to their bones, so her hands can close (the downloaded model moves each hand in one piece), and her
face to her head (it hung on her chest and neck), so it stays behind her fringe when she looks up:
python finger_miku.py assets/fighters/miku.glb    Changes the file in place; doing it twice changes nothing more."""
import json
import struct
import sys

import numpy as np

raw = bytearray(open(sys.argv[1], "rb").read())
n = struct.unpack("<I", raw[12:16])[0]
g, base = json.loads(raw[20:20 + n]), 28 + n
KIND = {5121: "u1", 5123: "<u2", 5126: "<f4"}
WIDE = {"VEC3": 3, "VEC4": 4, "MAT4": 16}


def view(i):  # A window on the file itself: writing to it changes the file.
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    t, c = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
    step = v.get("byteStride") or t.itemsize * c
    return np.ndarray((a["count"], c), t, raw, base + v.get("byteOffset", 0) + a.get("byteOffset", 0), (step, t.itemsize))


skin = g["skins"][0]
names = [g["nodes"][x]["name"] for x in skin["joints"]]
at = {m: np.linalg.inv(b.reshape(4, 4).T)[:3, 3] for m, b in zip(names, view(skin["inverseBindMatrices"]))}
changed = 0
print("neck and head at", at["DEF-neck"][1], at["DEF-head"][1])
for mesh in g["meshes"]:
    for p in mesh["primitives"]:
        label = g["materials"][p["material"]]["name"]
        if label.startswith("material"):
            pos, js, ws = (view(p["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
            one = 1.0 if ws.dtype == np.dtype("<f4") else float(np.iinfo(ws.dtype).max)
            low, high = at["DEF-neck"][1], at["DEF-head"][1]
            for i, v in enumerate(pos):
                x = float(np.clip((v[1] - low) / max(high - low, 0.01), 0, 1))
                w = x * one if one == 1.0 else round(x * one)
                js[i] = [names.index("DEF-head"), names.index("DEF-neck"), 0, 0]
                ws[i] = [w, one - w, 0, 0]
        if "hand_CH" not in label:
            continue
        pos, js, ws = (view(p["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
        one = 1.0 if ws.dtype == np.dtype("<f4") else float(np.iinfo(ws.dtype).max)
        for i, v in enumerate(pos):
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
                    far = np.linalg.norm(v - pts[k] - d / size * np.clip(x, 0, size))
                    if best is None or far < best[0]:
                        best = (far, f, along + (x if k == 0 else max(x, 0.0)), [0.0, np.linalg.norm(pts[1] - pts[0]), np.linalg.norm(pts[2] - pts[0])])
                    along += size
            _, f, x, joints = best
            soft = 0.006
            r = [float(np.clip((x - j) / (2 * soft) + 0.5, 0, 1)) for j in joints]
            if r[0] <= 0.0:
                continue  # The palm and the wrist stay as they were.
            share = [1 - r[0], r[0] * (1 - r[1]), r[0] * r[1] * (1 - r[2]), r[0] * r[1] * r[2]]
            js[i] = [names.index("DEF-hand." + s)] + [names.index("DEF-%s.0%d.%s" % (f, k, s)) for k in (1, 2, 3)]
            w = np.array(share) / sum(share) * one
            ws[i] = w if one == 1.0 else np.round(w)
            if one != 1.0:
                ws[i][int(np.argmax(ws[i]))] += int(one) - int(ws[i].astype(int).sum())
            changed += 1
open(sys.argv[1], "wb").write(raw)
print("gave", changed, "points to fingers")
