"""Splits a glb into several with about the same amount of data, because GitHub takes no file over 100 MB. Only nodes with a mesh are kept.
   python tools/import/split_glb.py from.glb out_a.glb out_b.glb ..."""
import json, struct, sys

raw = open(sys.argv[1], "rb").read()
size = struct.unpack_from("<I", raw, 12)[0]
j = json.loads(raw[20:20 + size])
body = raw[20 + size + 8:]
outs = sys.argv[2:]


def accessors(node):
    for p in j["meshes"][node["mesh"]]["primitives"]:
        yield from p["attributes"].values()
        if "indices" in p:
            yield p["indices"]


def weight(node):
    return sum(j["bufferViews"][v]["byteLength"] for v in {j["accessors"][a]["bufferView"] for a in accessors(node)})


for n in j["nodes"]: # Children keep their place only if nothing above them is moved.
    if "children" in n:
        assert not {"translation", "rotation", "scale", "matrix"} & n.keys(), n["name"]
piles = [[0, []] for _ in outs]
for n in sorted((n for n in j["nodes"] if "mesh" in n), key=weight, reverse=True):
    pile = min(piles, key=lambda p: p[0])
    pile[0] += weight(n)
    pile[1].append(n)
for name, (_, nodes) in zip(outs, piles):
    out = {k: json.loads(json.dumps(v)) for k, v in j.items() if k not in ("nodes", "meshes", "accessors", "bufferViews", "buffers", "scenes", "scene")}
    views, blob, view_at, acc_at, mesh_at = [], bytearray(), {}, {}, {}
    out.update(nodes=[], meshes=[], accessors=[], bufferViews=views, scene=0)

    def view(i):
        if i not in view_at:
            v = dict(j["bufferViews"][i])
            o = v.get("byteOffset", 0)
            while len(blob) % 4:
                blob.append(0)
            v["byteOffset"] = len(blob)
            blob.extend(body[o:o + v["byteLength"]])
            view_at[i] = len(views)
            views.append(v)
        return view_at[i]

    def acc(i):
        if i not in acc_at:
            a = dict(j["accessors"][i])
            assert "sparse" not in a
            a["bufferView"] = view(a["bufferView"])
            acc_at[i] = len(out["accessors"])
            out["accessors"].append(a)
        return acc_at[i]

    for n in nodes:
        n = {k: v for k, v in n.items() if k != "children"}
        if n["mesh"] not in mesh_at:
            m = json.loads(json.dumps(j["meshes"][n["mesh"]]))
            for p in m["primitives"]:
                p["attributes"] = {k: acc(a) for k, a in p["attributes"].items()}
                if "indices" in p:
                    p["indices"] = acc(p["indices"])
            mesh_at[n["mesh"]] = len(out["meshes"])
            out["meshes"].append(m)
        n["mesh"] = mesh_at[n["mesh"]]
        out["nodes"].append(n)
    for im in out.get("images", []):
        if "bufferView" in im:
            im["bufferView"] = view(im["bufferView"])
    out["scenes"] = [{"nodes": list(range(len(nodes)))}]
    while len(blob) % 4:
        blob.append(0)
    out["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(out, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(name, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(name, len(nodes), "nodes", round(len(blob) / 1e6, 1), "MB")
