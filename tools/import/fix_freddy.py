"""Gives Freddy Fazbear a jaw: a joint called DEF-jaw behind his mouth that carries his lower jaw and its teeth, so clips can open it
("jaw" in degrees). Works on the file itself; nothing else about it changes. Needs only numpy:
python tools/import/fix_freddy.py <the freddy_fazbear.glb from before> assets/fighters/freddy_fazbear.glb"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Glb, Writer

src, dest = sys.argv[1:]
G = Glb(src)
g = G.g
names = [n.get("name") for n in g["nodes"]]
assert "DEF-jaw" not in names, "this one is already done: start from the file from before"
W = Writer()
W.g, W.bin = g, bytearray(G.bin)
HINGE = np.array([0, 1.59, -0.03, 1])

skin = g["skins"][0]
head = names.index("DEF-head")
ibm = G.acc(skin["inverseBindMatrices"])
of_head = ibm[skin["joints"].index(head)].reshape(4, 4).T  # model -> head
at = of_head @ HINGE
g["nodes"].append({"name": "DEF-jaw", "translation": at[:3].tolist()})
g["nodes"][head].setdefault("children", []).append(len(g["nodes"]) - 1)
skin["joints"].append(len(g["nodes"]) - 1)
back = np.eye(4)
back[:3, 3] = -at[:3]
skin["inverseBindMatrices"] = W.acc(np.vstack([ibm, (back @ of_head).T.reshape(1, 16)]).astype(np.float32), "MAT4")
JAW = len(skin["joints"]) - 1


def pieces(v, t):
    _, inv = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    inv = inv.ravel()
    up = np.arange(inv.max() + 1)

    def top(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a
    for a, b, c in inv[t]:
        up[top(a)] = top(b)
        up[top(b)] = top(c)
    root = np.array([top(i) for i in range(len(up))])[inv]
    return [root == k for k in np.unique(root)]


moved = 0
for p in g["meshes"][0]["primitives"]:
    name = g["materials"][p["material"]]["name"]
    if name not in ("FHead", "FSkeleton"):
        continue
    v, t = G.acc(p["attributes"]["POSITION"]), G.acc(p["indices"]).reshape(-1, 3)
    raw = [g["accessors"][p["attributes"][k]] for k in ("JOINTS_0", "WEIGHTS_0")]
    j, w = [np.frombuffer(bytes(G.bin), np.uint8, a["count"] * 4, g["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4).copy() for a in raw]
    for m in pieces(v, t):
        lo, hi = v[m].min(0), v[m].max(0)
        chin = name == "FHead" and lo[1] < 1.5 and hi[1] < 1.62
        tooth = name == "FSkeleton" and lo[1] > 1.495 and hi[1] < 1.57 and abs(lo[0]) < .12 and hi[2] > .06
        if chin or tooth:
            j[m] = [JAW, 0, 0, 0]
            w[m] = [255, 0, 0, 0]
            moved += 1
    p["attributes"]["JOINTS_0"] = W.acc(j, "VEC4", 34962)
    p["attributes"]["WEIGHTS_0"] = W.acc(w, "VEC4", 34962)
    g["accessors"][-1]["normalized"] = True
print("pieces on the jaw:", moved)
assert moved == 9
W.save(dest)
