"""Splits the owner's memekitpvp_realistic.glb in three (walls and floors / what stands on them, west and east), so no file is over 100 MB, and
stores its painted-in light in 8 bits, which is all the engine keeps anyway.   python fit_memekit.py <memekitpvp_realistic.glb> <folder>"""
import json, struct, sys
import numpy as np
b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n]); data = memoryview(b)[28 + n:]
def view(i): v = j["bufferViews"][i]; o = v.get("byteOffset", 0); return data[o:o + v["byteLength"]]
def split(path, want):
    out = {"asset": j["asset"], "scene": 0, "scenes": [{"nodes": []}], "extensionsUsed": j["extensionsUsed"]}
    for k in ("nodes", "meshes", "materials", "textures", "images", "samplers", "accessors", "bufferViews"): out[k] = []
    out["samplers"] = j.get("samplers", []); blob = bytearray(); mats = {}
    def add(raw, **more):
        while len(blob) % 4: blob.append(0)
        out["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), **more}); blob.extend(raw)
        return len(out["bufferViews"]) - 1
    def accessor(i, target):
        a = dict(j["accessors"][i]); raw = bytes(view(a["bufferView"])); assert not a.get("byteOffset") and "byteStride" not in j["bufferViews"][a["bufferView"]]
        if target == 34962 and a["componentType"] == 5123:
            raw = (np.frombuffer(raw, "<u2").astype(np.uint32) + 128) // 257; raw = raw.astype(np.uint8).tobytes(); a["componentType"] = 5121
            a.pop("min", None); a.pop("max", None)
        a["bufferView"] = add(raw, target=target); out["accessors"].append(a); return len(out["accessors"]) - 1
    def texture(d):
        for k, v in d.items():
            if k.endswith("Texture"):
                t = dict(j["textures"][v["index"]]); im = dict(j["images"][t["source"]]); im["bufferView"] = add(bytes(view(im["bufferView"])))
                out["images"].append(im); t["source"] = len(out["images"]) - 1; out["textures"].append(t); v["index"] = len(out["textures"]) - 1
            elif isinstance(v, dict): texture(v)
    def material(i):
        if i not in mats:
            m = json.loads(json.dumps(j["materials"][i])); texture(m); out["materials"].append(m); mats[i] = len(out["materials"]) - 1
        return mats[i]
    for node in j["nodes"]:
        if "mesh" not in node or not want(node["name"]): continue
        me = {"name": node["name"], "primitives": []}
        for p in j["meshes"][node["mesh"]]["primitives"]:
            q = {"attributes": {k: accessor(v, 34962) for k, v in p["attributes"].items()}, "indices": accessor(p["indices"], 34963)}
            if "material" in p: q["material"] = material(p["material"])
            me["primitives"].append(q)
        out["meshes"].append(me); x = {k: v for k, v in node.items() if k != "children"}; x["mesh"] = len(out["meshes"]) - 1
        out["nodes"].append(x); out["scenes"][0]["nodes"].append(len(out["nodes"]) - 1)
    while len(blob) % 4: blob.append(0)
    out["buffers"] = [{"byteLength": len(blob)}]; out = {k: v for k, v in out.items() if v != []}
    t = json.dumps(out).encode(); t += b" " * (-len(t) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)
    print(path, len(out["nodes"]), "nodes", (len(blob) >> 20), "MB")
things = lambda name: "props_" in name or name == "sign_text"
west = lambda name: "props_m" in name
split(sys.argv[2] + "/walls.glb", lambda name: not things(name))
split(sys.argv[2] + "/things_west.glb", lambda name: things(name) and west(name))
split(sys.argv[2] + "/things_east.glb", lambda name: things(name) and not west(name))
