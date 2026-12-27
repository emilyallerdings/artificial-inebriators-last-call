"""Takes the text off some signs of assets/maps/meme2/world.glb (slurs and calls for violence); the boards stay. Also paints
swastikas built of blocks like the wall they are on. Nothing else changes.
   python tools/import/blank_signs.py from.glb to.glb x,y,z [x,y,z ...] [axis:where:facing:a:b:size ...]
   x,y,z: the block a sign hangs in. axis...: a square of a wall, e.g. x:-120:1:7:2:5 is the wall at x -120 facing +x, from y 7 and z 2, 5 wide"""
import collections, json, struct, sys
import numpy as np

data = bytearray(open(sys.argv[1], "rb").read())
size = struct.unpack_from("<I", data, 12)[0]
j = json.loads(data[20:20 + size])
start = 20 + size + 8
gone = [tuple(map(int, a.split(","))) for a in sys.argv[3:] if "," in a]
walls = [a.split(":") for a in sys.argv[3:] if ":" in a]


def view(i, kind, wide):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    step = v.get("byteStride") or np.dtype(kind).itemsize * wide
    return np.ndarray((a["count"], wide), kind, data, start + v.get("byteOffset", 0) + a.get("byteOffset", 0), (step, np.dtype(kind).itemsize))


for node in j["nodes"]:
    if node["name"] != "SignText":
        continue
    for p in j["meshes"][node["mesh"]]["primitives"]:
        at = view(p["attributes"]["POSITION"], "<f4", 3)
        kind = {5123: "<u2", 5125: "<u4"}[j["accessors"][p["indices"]]["componentType"]]
        index = view(p["indices"], kind, 1)
        tri = index[:, 0].reshape(-1, 3).copy()
        mid = at[tri].mean(1)
        for x, y, z in gone:
            hit = ((mid >= [x - 0.05, y, z - 0.05]) & (mid <= [x + 1.05, y + 1, z + 1.05])).all(1)
            print((x, y, z), int(hit.sum()), "pieces")
            tri[hit] = tri[hit][:, :1] # No area left: nothing to draw.
        index[:, 0] = tri.reshape(-1)
for axis, where, facing, a, b, wide in walls:
    ax = "xyz".index(axis)
    o = [i for i in range(3) if i != ax]
    where, facing, low, wide = float(where), int(facing), np.array([int(a), int(b)]), int(wide)
    found = [] # Of every block face there: its vertices and which picture it shows.
    for node in j["nodes"]:
        for p in j["meshes"][node["mesh"]]["primitives"] if "mesh" in node else []:
            if "TEXCOORD_0" not in p["attributes"]:
                continue
            at = view(p["attributes"]["POSITION"], "<f4", 3)
            uv = view(p["attributes"]["TEXCOORD_0"], "<f4", 2)
            near = (abs(at[:, ax] - where) < 1e-3) & (at[:, o] >= low - 1e-3).all(1) & (at[:, o] <= low + wide + 1e-3).all(1)
            if not near.any():
                continue
            kind = {5123: "<u2", 5125: "<u4"}[j["accessors"][p["indices"]]["componentType"]]
            tri = view(p["indices"], kind, 1)[:, 0].reshape(-1, 3)
            tri = tri[near[tri].all(1)]
            way = np.cross(at[tri[:, 1]] - at[tri[:, 0]], at[tri[:, 2]] - at[tri[:, 0]])[:, ax]
            for f in tri[np.sign(way) == facing]:
                found.append((uv, f, tuple(np.round(uv[f].min(0), 5))))
    kinds = collections.Counter(f[2] for f in found).most_common()
    done = set() # A face is two triangles with two corners in common.
    print(axis, where, facing, "pictures", kinds)
    mark = next(k for k, n in kinds if n == 2 * (4 * wide - 3))
    wall = next(k for k, n in kinds if k != mark)
    for uv, f, k in found:
        if k == mark:
            for v in set(f.tolist()) - done:
                uv[v] += np.array(wall, "f4") - np.array(mark, "f4")
            done |= set(f.tolist())
open(sys.argv[2], "wb").write(data)
