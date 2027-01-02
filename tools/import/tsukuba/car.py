"""The RX-7's wheels: in the model the brake calipers are part of them and would go round too. Gives each a piece of its own ("... caliper"); nothing else changes.
  py tools/import/tsukuba/car.py "custom maps/Tsukuba Circuit/rx7/mazda_rx-7.glb"        writes assets/maps/tsukuba/rx7.glb"""
import json, struct, sys
import numpy as np

b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j, data = json.loads(b[20:20 + n]), bytearray(b[28 + n:])
PARTS = {1854, 108, 72, 12}   # Corners of what belongs to a caliper: itself, and its pins and bolts. Tyre, rim, disc and nuts have other numbers.


def read(i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    wide = {"SCALAR": 1, "VEC3": 3}[a["type"]]
    t = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]])
    at, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0) or t.itemsize * wide
    return np.ndarray((a["count"], wide), t, bytes(data), at, (step, t.itemsize)).copy()


def write(a):
    while len(data) % 4:
        data.append(0)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes, "target": 34963})
    data.extend(a.tobytes())
    j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125, "count": len(a), "type": "SCALAR"})
    return len(j["accessors"]) - 1


for side in ("front left", "front right", "rear left", "rear right"):
    wheel = next(x for x in j["nodes"] if x.get("name") == side + " wheel")
    part = j["nodes"][wheel["children"][0]]
    prim = j["meshes"][part["mesh"]]["primitives"][0]
    pos, tri = read(prim["attributes"]["POSITION"]), read(prim["indices"]).reshape(-1, 3)
    same, which = np.unique(pos.round(5), axis=0, return_inverse=True)
    t, up = which.ravel()[tri], np.arange(len(same))

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for x, y, z in t:
        up[root(x)] = root(y)
        up[root(y)] = root(z)
    of = np.array([root(i) for i in range(len(same))])
    names, count = np.unique(of, return_counts=True)
    mine = np.isin(of[t[:, 0]], names[np.isin(count, list(PARTS))])
    print(side, mine.sum(), "of", len(tri), "triangles are its caliper")
    j["meshes"].append({"name": side + " caliper", "primitives": [dict(prim, indices=write(tri[mine].astype("<u4").ravel()))]})
    j["nodes"].append({"name": side + " caliper", "mesh": len(j["meshes"]) - 1})
    wheel["children"].append(len(j["nodes"]) - 1)
    prim["indices"] = write(tri[~mine].astype("<u4").ravel())
while len(data) % 4:
    data.append(0)
j["buffers"][0]["byteLength"] = len(data)
head = json.dumps(j, separators=(",", ":")).encode()
head += b" " * (-len(head) % 4)
with open("assets/maps/tsukuba/rx7.glb", "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(data)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(data), b"BIN\0") + data)
