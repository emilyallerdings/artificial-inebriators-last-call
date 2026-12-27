"""Fits Rat Chef's skeleton to his arms. In the downloaded model the elbow, wrist and finger bones sit too close to the body (the
wrist bone is halfway down his forearm), nothing hangs on the fingers, and the hands are turned thumb up instead of palm down like
everybody else's. After this he can hold things and close his hands:
python fit_rat_chef.py assets/fighters/rat_chef.glb    Changes the file in place; a second run finds it done and changes nothing."""
import json
import struct
import sys

import numpy as np

raw = bytearray(open(sys.argv[1], "rb").read())
n = struct.unpack("<I", raw[12:16])[0]
g = json.loads(raw[20:20 + n])
data = bytearray(raw[28 + n:])
KIND = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def view(i):  # A window on the data itself: writing to it changes the file.
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    t, c = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
    return np.ndarray((a["count"], c), t, data, v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or t.itemsize * c, t.itemsize))


def local(node):
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * np.array(node.get("scale", [1, 1, 1]), float)
    m[:3, 3] = node.get("translation", [0, 0, 0])
    return m


skin = g["skins"][0]
joints = skin["joints"]
names = [g["nodes"][j]["name"] for j in joints]
parent = {c: i for i, x in enumerate(g["nodes"]) for c in x.get("children", [])}


def world(i):
    return (world(parent[i]) if i in parent else np.eye(4)) @ local(g["nodes"][i])


bind = view(skin["inverseBindMatrices"])
rest = {m: np.linalg.inv(b.reshape(4, 4).T.astype(float)) for m, b in zip(names, bind)}
if abs(rest["DEF-hand.R"][0, 3]) > 0.95:
    print("already done")
    sys.exit()

MID = 1.4  # How high the arms are.
FINGERS = {"f_index": 0.035, "f_middle": 0.007, "f_ring": -0.015, "f_pinky": -0.045}
KNUCKLES = [1.122, 1.151, 1.177]
new = {"forearm": (0.662, MID, -0.002), "hand": (1.03, MID, 0.0)}
for f, z in FINGERS.items():
    for k in range(3):
        new["%s.0%d" % (f, k + 1)] = (KNUCKLES[k], MID, z)
for k, (x, z) in enumerate([(1.06, 0.045), (1.095, 0.068), (1.125, 0.072)]):
    new["thumb.0%d" % (k + 1)] = (x, MID, z)

# Bones.
was = {j: world(j) for j in joints}
now = {}
for i, m in enumerate(names):
    now[joints[i]] = was[joints[i]].copy()
    if m[4:-2] in new:
        x, y, z = new[m[4:-2]]
        go = np.array([x if m.endswith("L") else -x, y, z]) - rest[m][:3, 3]
        frame = was[joints[i]] @ np.linalg.inv(rest[m])  # From the model's space to the scene's.
        now[joints[i]][:3, 3] += frame[:3, :3] @ go
        fixed = rest[m].copy()
        fixed[:3, 3] += go
        bind[i] = np.linalg.inv(fixed).T.reshape(16)
for j in joints:
    up = now.get(parent.get(j)) if parent.get(j) in now else (world(parent[j]) if j in parent else np.eye(4))
    at = np.linalg.inv(up) @ now[j]
    node = g["nodes"][j]
    if "matrix" in node:
        node["matrix"] = [float(v) for v in at.T.reshape(16)]
    else:
        node["translation"] = [float(v) for v in at[:3, 3]]

# What hangs on them.
at = {m: i for i, m in enumerate(names)}
seen = set()
for mesh in g["meshes"]:
    for p in mesh["primitives"]:
        a = p["attributes"]
        if a["POSITION"] in seen:
            continue
        seen.add(a["POSITION"])
        label = g["materials"][p["material"]]["name"]
        pos, js, ws = view(a["POSITION"]), view(a["JOINTS_0"]), view(a["WEIGHTS_0"])
        one = 1.0 if ws.dtype == np.dtype("<f4") else float(np.iinfo(ws.dtype).max)
        part = np.zeros(len(pos), int)
        if "skin" in label:  # Hand, forearm and upper arm are separate pieces that overlap a little at the joints.
            tri = view(p["indices"]).reshape(-1, 3).astype(int)
            _, same = np.unique(pos.round(4), axis=0, return_inverse=True)
            same = same.ravel()
            up = list(range(same.max() + 1))

            def top(i):
                while up[i] != i:
                    up[i] = up[up[i]]
                    i = up[i]
                return i
            for x, y, z in same[tri]:
                up[top(x)] = top(y)
                up[top(y)] = top(z)
            piece = np.array([top(i) for i in same])
            for k in np.unique(piece):
                x = np.abs(pos[piece == k][:, 0])
                if x.min() > 0.35:
                    part[piece == k] = 3 if x.max() > 1.1 else (2 if x.max() > 0.9 else 1)
        for i, v in enumerate(pos):
            x, s = abs(v[0]), "L" if v[0] > 0 else "R"
            kind = part[i] or (0 if x < 0.4 else (1 if x < 0.662 else 2))
            if kind == 0:
                continue
            if kind == 1:  # Sleeve and upper arm: whatever the forearm had goes to the upper arm.
                for k in range(4):
                    if names[js[i][k]].startswith(("DEF-forearm", "DEF-hand")):
                        js[i][k] = at["DEF-upper_arm." + s]
                continue
            who, share = ["DEF-forearm." + s], [1.0]
            if kind == 3:
                for q in ("POSITION", "NORMAL", "TANGENT"):  # A quarter turn round the arm: the thumb to the front, the palm down.
                    if q in a:
                        w = view(a[q])[i]
                        mid = MID if q == "POSITION" else 0.0
                        w[1], w[2] = mid - w[2], w[1] - mid
                z = view(a["POSITION"])[i][2]
                f = min(FINGERS, key=lambda name: abs(FINGERS[name] - z))
                r = [float(np.clip((x - k) / 0.016 + 0.5, 0, 1)) for k in KNUCKLES]
                if z > 0.055 and x < 1.16:
                    r = [0.0, 0.0, 0.0]  # The thumb goes along with the palm.
                who = ["DEF-hand." + s] + ["DEF-%s.0%d.%s" % (f, k, s) for k in (1, 2, 3)]
                share = [1 - r[0], r[0] * (1 - r[1]), r[0] * r[1] * (1 - r[2]), r[0] * r[1] * r[2]]
            w = np.zeros(4)
            w[:len(share)] = np.array(share) * one
            js[i] = [at[m] for m in who] + [0] * (4 - len(who))
            ws[i] = w if one == 1.0 else np.round(w)
            if one != 1.0:
                ws[i][int(np.argmax(ws[i]))] += int(one) - int(ws[i].astype(int).sum())
        acc = g["accessors"][a["POSITION"]]
        acc["min"], acc["max"] = [float(v) for v in pos.min(0)], [float(v) for v in pos.max(0)]

text = json.dumps(g, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
out = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + data
open(sys.argv[1], "wb").write(out)
print("fitted")
