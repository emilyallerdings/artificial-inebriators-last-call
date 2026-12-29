"""Kled and Skaarl: python tools/import/fit_kled.py <kled.glb>  -> assets/fighters/kled.glb
Supplied by the owner, on the skeleton and with the animations of League of Legends. Keeps both (see src/roster/parts/kled_body.gd). Changes:
the rider and his lizard become two meshes, so that she can run off without him; both take the light of the room; animations nobody plays go."""
import json, os, struct, sys

DROP = {"Turn90", "Turn-90", "Run0_lookAt_Left", "Run0_lookAt_Right", "Run0_lookAt_mid", "Recall", "Channel", "Channel_Wndup", "Run_Injured", "Run_Celebrate", "Dance_Start", "Joke_2_Into", "Joke_2_Loop"}

b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
g = json.loads(b[20:20 + n])
data = b[20 + n + 8:]

for m in g["materials"]:
    m.pop("extensions", None)
    m["pbrMetallicRoughness"].update(metallicFactor=0, roughnessFactor=0.75)
g["materials"][0]["name"], g["materials"][1]["name"] = "Skaarl", "Kled"
g.pop("extensionsUsed", None)
g["animations"] = [a for a in g["animations"] if a["name"] not in DROP]

one = g["meshes"][0]
at = next(i for i, x in enumerate(g["nodes"]) if "mesh" in x)
g["meshes"] = [{"name": k, "primitives": [p]} for k, p in zip(["Skaarl", "Kled"], one["primitives"])]
g["nodes"][at].update(name="Skaarl", mesh=0)
g["nodes"].append(dict(g["nodes"][at], name="Kled", mesh=1))
last = len(g["nodes"]) - 1
for s in g["scenes"]:
    if at in s["nodes"]:
        s["nodes"].append(last)
for x in g["nodes"]:
    if at in x.get("children", []):
        x["children"].append(last)

# Only the numbers that are still used, packed anew.
used = set()
for m in g["meshes"]:
    for p in m["primitives"]:
        used |= set(p["attributes"].values()) | {p["indices"]}
for s in g["skins"]:
    used.add(s["inverseBindMatrices"])
for a in g["animations"]:
    for s in a["samplers"]:
        used |= {s["input"], s["output"]}
SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
out, views, accs, new = bytearray(), [], [], {}


def put(raw):
    while len(out) % 4:
        out.append(0)
    views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(raw)})
    out.extend(raw)
    return len(views) - 1


same = {}
for i in sorted(used):
    a = dict(g["accessors"][i])
    assert "sparse" not in a
    v = g["bufferViews"][a["bufferView"]]
    size = SIZE[a["componentType"]] * WIDE[a["type"]]
    step = v.get("byteStride", size)
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    raw = b"".join(data[start + k * step:start + k * step + size] for k in range(a["count"]))
    if raw not in same:
        same[raw] = put(raw)
    a["bufferView"] = same[raw]
    a.pop("byteOffset", None)
    new[i] = len(accs)
    accs.append(a)
for m in g["meshes"]:
    for p in m["primitives"]:
        p["attributes"] = {k: new[v] for k, v in p["attributes"].items()}
        p["indices"] = new[p["indices"]]
for s in g["skins"]:
    s["inverseBindMatrices"] = new[s["inverseBindMatrices"]]
for a in g["animations"]:
    for s in a["samplers"]:
        s.update(input=new[s["input"]], output=new[s["output"]])
for im in g["images"]:
    v = g["bufferViews"][im["bufferView"]]
    start = v.get("byteOffset", 0)
    im["bufferView"] = put(data[start:start + v["byteLength"]])
g["accessors"], g["bufferViews"] = accs, views
while len(out) % 4:
    out.append(0)
g["buffers"] = [{"byteLength": len(out)}]
j = json.dumps(g, separators=(",", ":")).encode()
j += b" " * (-len(j) % 4)
to = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "fighters", "kled.glb")
with open(to, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(out)))
    f.write(struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(out), 0x004E4942) + out)
print(len(b), "->", os.path.getsize(to), "bytes,", len(g["animations"]), "animations,", [(im.get("name"), im.get("mimeType")) for im in g["images"]])
