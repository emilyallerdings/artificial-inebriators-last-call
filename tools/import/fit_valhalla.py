"""Takes the owner's Valhalla from the first Artificial Inebriators: only the shapes. This game has its own materials, water, trees and
mountains (src/maps/valhalla.gd).   python fit_valhalla.py <old valhalla.glb> <new valhalla.glb>"""
import json, math, struct, sys
KEEP = ["CannonGlow", "Collision-colonly", "EnergyBlue", "Forerunner-col", "ForerunnerDark", "ForerunnerDark-col", "PelicanHull-col", "ValleyGrass-col", "ValleyRock-col"]
b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n]); data = b[28 + n:]
out = {"asset": j["asset"], "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}
blob = bytearray(); mats = {}
def accessor(i, low=False):
    a = dict(j["accessors"][i]); v = dict(j["bufferViews"][a["bufferView"]])
    while len(blob) % 4: blob.append(0)
    raw = data[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    if a["type"] == "VEC3" and low: # The corners of the cliffs run up into spikes.
        f = list(struct.unpack("<%df" % (len(raw) // 4), raw))
        for k in range(1, len(f), 3): f[k] = min(f[k], 24.0 + 2.0 * math.sin(f[k - 1] * 0.35 + f[k + 1] * 0.5))
        raw = struct.pack("<%df" % len(f), *f); a["max"][1] = max(f[1::3])
    v["byteOffset"] = len(blob); v["buffer"] = 0; blob.extend(raw)
    out["bufferViews"].append(v); a["bufferView"] = len(out["bufferViews"]) - 1
    out["accessors"].append(a); return len(out["accessors"]) - 1
for node in j["nodes"]:
    if node["name"] not in KEEP: continue
    mesh = {"name": node["name"], "primitives": []}
    for p in j["meshes"][node["mesh"]]["primitives"]:
        name = j["materials"][p["material"]]["name"]
        if name not in mats: mats[name] = len(mats); out["materials"].append({"name": name})
        mesh["primitives"].append({"attributes": {k: accessor(v, k == "POSITION" and node["name"] == "ValleyRock-col") for k, v in p["attributes"].items()}, "indices": accessor(p["indices"]), "material": mats[name]})
    out["meshes"].append(mesh); node = dict(node); node["mesh"] = len(out["meshes"]) - 1
    out["nodes"].append(node); out["scenes"][0]["nodes"].append(len(out["nodes"]) - 1)
while len(blob) % 4: blob.append(0)
out["buffers"] = [{"byteLength": len(blob)}]
t = json.dumps(out).encode(); t += b" " * (-len(t) % 4)
open(sys.argv[2], "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)
print(len(out["nodes"]), "parts,", (28 + len(t) + len(blob)) // 1024, "KB")
