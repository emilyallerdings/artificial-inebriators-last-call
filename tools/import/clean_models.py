"""Makes clean copies of the downloaded models: no animations, no homemade parts, one skinned mesh, tidy PBR materials.
blender --background --factory-startup --python clean_models.py -- <old project> <new project> [name ...]"""
import json
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fixes  # noqa: E402
import glb  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
OLD, NEW, ONLY = args[0], args[1], args[2:]


def to_linear(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def material(src, w, mi, uv, cfg):
    """Translates one material. uv: every texture coordinate that uses it, to see which part of an alpha channel matters."""
    m = src.g["materials"][mi]
    p = m.get("pbrMetallicRoughness", {})
    name = m.get("name", "material")
    opt = {}
    for pattern, o in cfg.get("mat", {}).items():
        if glb.match([pattern], name):
            opt.update(o)
    limit = opt.get("tex", cfg.get("tex", 2048))
    factor = np.array(p.get("baseColorFactor", [1, 1, 1, 1]), float)
    pbr = {"metallicFactor": p.get("metallicFactor", 1), "roughnessFactor": p.get("roughnessFactor", 0.75)}
    out = {"name": opt.get("name", name), "pbrMetallicRoughness": pbr, "doubleSided": m.get("doubleSided", False)}
    mode = "OPAQUE" if factor[3] > 0.95 else m.get("alphaMode", "OPAQUE")
    t = p.get("baseColorTexture")
    if t:
        iname, data = src.image(t["index"])
        px = src.px(t["index"])
        if iname.startswith("auto_"):  # a homemade bake of a plain colour: back to the colour (it was linear)
            h = iname.split("_")[-1]
            factor[:3] = [int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)]
        elif np.ptp(px[..., :3].reshape(-1, 3).astype(int), axis=0).max() <= 2 and m.get("alphaMode") in (None, "OPAQUE"):
            factor[:3] *= to_linear(px[0, 0, :3] / 255)
        else:
            opaque = True
            if m.get("alphaMode") in ("BLEND", "MASK"):
                h, wd = px.shape[:2]
                i = np.floor(uv % 1 * [wd, h]).astype(int)
                a = px[np.minimum(i[:, 1], h - 1), np.minimum(i[:, 0], wd - 1), 3] / 255 * factor[3]
                opaque = (a > 0.9).mean() > 0.995
                if not opaque:
                    soft = ((a > 0.15) & (a < 0.85)).mean()
                    mode = "MASK" if soft < 0.15 else "BLEND"
                print("   alpha", name, "used min %.2f mean %.2f ->" % (a.min(), a.mean()), "OPAQUE" if opaque else mode)
            pbr["baseColorTexture"] = {"index": w.texture(iname, data, limit, opaque and len(data) > 200000)}
    mode = opt.get("alpha", mode)
    if mode != "OPAQUE":
        out["alphaMode"] = mode
        if mode == "MASK":
            out["alphaCutoff"] = opt.get("cutoff", 0.5)
    if (factor != 1).any():
        pbr["baseColorFactor"] = [round(float(x), 4) for x in factor]
    t = p.get("metallicRoughnessTexture")
    if t and not opt.get("no_mr"):
        px = src.px(t["index"])
        print("   metal/rough map", name, "metal %.2f rough %.2f" % (px[..., 2].mean() / 255, px[..., 1].mean() / 255))
        pbr["metallicRoughnessTexture"] = {"index": w.texture(*src.image(t["index"]), min(limit, 1024), True)}
        pbr["roughnessFactor"] = p.get("roughnessFactor", 1)
    t = m.get("normalTexture")
    if t:
        out["normalTexture"] = {"index": w.texture(*src.image(t["index"]), limit, False), "scale": t.get("scale", 1)}
    e = m.get("emissiveFactor", [0, 0, 0])
    t = m.get("emissiveTexture")
    if t and src.px(t["index"])[..., :3].max() < 8:
        e, t = [0, 0, 0], None
    if max(e) > 0.05 and not opt.get("no_glow"):
        out["emissiveFactor"] = e
        if t:
            out["emissiveTexture"] = {"index": w.texture(*src.image(t["index"]), limit, False)}
        s = m.get("extensions", {}).get("KHR_materials_emissive_strength", {}).get("emissiveStrength", 1)
        if s > 1:
            out["extensions"] = {"KHR_materials_emissive_strength": {"emissiveStrength": min(s, 3)}}
    if "metal" in opt:
        pbr["metallicFactor"] = opt["metal"]
    if "rough" in opt:
        pbr["roughnessFactor"] = opt["rough"]
    if "color" in opt:
        pbr["baseColorFactor"] = opt["color"]
    return out


def compact(p):
    """Drops zero-size triangles and unused vertices."""
    t = p["idx"]
    a, b, c = (p["pos"][t[:, k]] for k in range(3))
    t = t[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-12]
    used, new = np.unique(t, return_inverse=True)
    return {k: (new.reshape(-1, 3) if k == "idx" else v[used]) for k, v in p.items()}


def concat(parts):
    base = np.cumsum([0] + [len(p["pos"]) for p in parts])
    out = {k: np.concatenate([p[k] for p in parts]) for k in parts[0] if k != "idx"}
    out["idx"] = np.concatenate([p["idx"] + b for p, b in zip(parts, base)])
    return out


def remesh(p, ratio):
    """Thins a part with Blender's collapse decimation (ratio < 1) or smooths it by subdivision (ratio 4, once).
    UV seams and skin weights survive."""
    import bpy
    _, first, weld = np.unique(np.round(p["pos"], 5), axis=0, return_index=True, return_inverse=True)
    weld = weld.reshape(-1)
    tri = weld[p["idx"]]
    ok = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])
    tri, corners = tri[ok], p["idx"][ok].reshape(-1)
    # Blender is Z up; nothing here cares, so the axes stay as they are.
    me = bpy.data.meshes.new("d")
    me.from_pydata(p["pos"][first].tolist(), [], tri.tolist())
    assert len(me.polygons) == len(tri)
    me.uv_layers.new(name="uv").data.foreach_set("uv", p["uv"][corners].astype(np.float32).ravel())
    me.shade_smooth()
    if ratio < 1:
        me.normals_split_custom_set(p["nor"][corners].tolist())
    ob = bpy.data.objects.new("d", me)
    bpy.context.scene.collection.objects.link(ob)
    if "joints" in p:
        groups = {}
        for v, src in enumerate(first):
            for j, wt in zip(p["joints"][src], p["weights"][src]):
                if wt > 0:
                    groups.setdefault(int(j), []).append((v, float(wt)))
        for j in sorted(groups):
            g = ob.vertex_groups.new(name=str(j))
            for v, wt in groups[j]:
                g.add([v], wt, "ADD")
    if ratio < 1:
        mod = ob.modifiers.new("d", "DECIMATE")
        mod.ratio = ratio
        mod.use_collapse_triangulate = True
    else:
        mod = ob.modifiers.new("d", "SUBSURF")
        mod.levels = 1
        mod.subdivision_type = "CATMULL_CLARK"
        ob.modifiers.new("t", "TRIANGULATE")
    me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    n = len(me.loops)
    vi, uv, nor = np.zeros(n, int), np.zeros(n * 2, np.float32), np.zeros(n * 3, np.float32)
    me.loops.foreach_get("vertex_index", vi)
    me.uv_layers[0].data.foreach_get("uv", uv)
    me.corner_normals.foreach_get("vector", nor)
    uv, nor = uv.reshape(-1, 2), nor.reshape(-1, 3)
    pos = np.array([v.co for v in me.vertices], np.float32)
    keys = np.column_stack([vi, np.round(uv, 5), np.round(nor, 2)])
    _, first, idx = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    out = {"pos": pos[vi[first]], "uv": uv[first], "nor": nor[first], "idx": idx.reshape(-1, 3)}
    if "joints" in p:
        names = [int(g.name) for g in ob.vertex_groups]
        J, W = np.zeros((len(pos), 4), np.uint8), np.zeros((len(pos), 4), np.float32)
        for k, v in enumerate(me.vertices):
            best = sorted(((g.weight, names[g.group]) for g in v.groups), reverse=True)[:4]
            for i, (wt, j) in enumerate(best):
                J[k, i], W[k, i] = j, wt
        out["joints"], out["weights"] = J[vi[first]], W[vi[first]]
    bpy.data.objects.remove(ob)
    return out


def skeleton(w, g, rest):
    """Writes the shared skeleton with its joints at the given places. Local values keep a scale of one."""
    joints = g["skins"][0]["joints"]
    parent = {c: i for i in joints for c in g["nodes"][i].get("children", [])}
    order = {j: k for k, j in enumerate(joints)}
    for k, j in enumerate(joints):
        m = rest[k] if j not in parent else np.linalg.inv(rest[order[parent[j]]]) @ rest[k]
        n = {"name": g["nodes"][j]["name"], "translation": [round(float(x), 6) for x in m[:3, 3]], "rotation": fixes.to_quat(m[:3, :3])}
        kids = [order[c] for c in g["nodes"][j].get("children", []) if c in order]
        if kids:
            n["children"] = kids
        w.g["nodes"].append(n)
    ibm = np.linalg.inv(rest).transpose(0, 2, 1).reshape(-1, 16).astype(np.float32)
    ibm[:, [3, 7, 11]], ibm[:, 15] = 0, 1
    w.g["skins"] = [{"joints": list(range(len(joints))), "skeleton": 0, "inverseBindMatrices": w.acc(ibm, "MAT4")}]


def build(name, cfg):
    src = cfg["make"](OLD, NEW, remesh) if "make" in cfg else glb.Glb(os.path.join(OLD, cfg["src"]))
    w = glb.Writer()
    g = src.g
    groups, order = {}, []
    for node in g["nodes"]:
        if "mesh" not in node or glb.match(cfg.get("drop", []), node.get("name", "")):
            continue
        if "only" in cfg and not glb.match(cfg["only"], node.get("name", "")):
            continue
        for q in g["meshes"][node["mesh"]]["primitives"]:
            mname = g["materials"][q["material"]]["name"]
            if glb.match(cfg.get("drop_mat", []), mname):
                continue
            at = q["attributes"]
            p = {"pos": src.acc(at["POSITION"]).copy(), "nor": src.acc(at["NORMAL"]).copy(),
                 "uv": src.acc(at["TEXCOORD_0"]).copy() if "TEXCOORD_0" in at else np.zeros((g["accessors"][at["POSITION"]]["count"], 2), np.float32),
                 "idx": src.acc(q["indices"]).reshape(-1, 3).astype(int)}
            t = g["materials"][q["material"]].get("pbrMetallicRoughness", {}).get("baseColorTexture", {})
            t = t.get("extensions", {}).get("KHR_texture_transform", {})  # baked in, so nobody needs the extension
            p["uv"] = (p["uv"] * t.get("scale", [1, 1]) + t.get("offset", [0, 0])).astype(np.float32)
            if cfg.get("skin", True):
                p["joints"], p["weights"] = src.acc(at["JOINTS_0"]).copy(), src.acc(at["WEIGHTS_0"]).astype(np.float32)
            elif "skin" not in node:
                p = fixes.apply_node(p, node)
            if "part_fix" in cfg:
                p = cfg["part_fix"](p, node["name"], mname, g)
            p = compact(p)
            if not len(p["idx"]):
                continue
            m = dict(g["materials"][q["material"]])
            key = json.dumps({k: v for k, v in m.items() if k != "name" and k != "extras"} if not cfg.get("mat") else m, sort_keys=True)
            split = cfg["split"](node["name"]) if "split" in cfg else ""
            key = (split, key)
            if key not in groups:
                groups[key] = (q["material"], [])
            groups[key][1].append(p)
    s = cfg.get("scale", 1.0)
    if cfg.get("skin", True):
        rest = src.acc(g["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        rest = np.linalg.inv(rest)  # where each joint stands: column vectors
        names = [g["nodes"][j]["name"] for j in g["skins"][0]["joints"]]
        if "rest" in cfg:
            cfg["rest"]([p for _, parts in groups.values() for p in parts], rest, names)
        rest[:, :3, 3] *= s
    prims, seen, tris = [], {}, 0
    for (split, _), (mi, parts) in groups.items():
        p = concat(parts)
        r = cfg.get("decimate", 1.0)
        if isinstance(r, dict):
            r = next((v for k, v in r.items() if glb.match([k], g["materials"][mi]["name"])), 1.0)
        if r < 1 and len(p["idx"]) > 300:
            p = remesh(p, r)
        p["pos"] = p["pos"] * s
        # Points inside each triangle too: corners of a leaf card are transparent even when the leaf is not.
        uv = np.concatenate([p["uv"], p["uv"][p["idx"]].mean(1)])
        m = material(src, w, mi, uv, cfg)
        key = (split, json.dumps({k: v for k, v in m.items() if k != "name"}, sort_keys=True))
        if key in seen:
            seen[key][1].append(p)
        else:
            seen[key] = (m, [p])
    w.g["materials"], meshes, mats = [], {}, {}
    pivot = {}
    for (split, _), (m, parts) in seen.items():  # a moving part turns about its own middle
        if split:
            q = np.concatenate([p["pos"] for p in parts])
            lo, hi = pivot.get(split, (q.min(0), q.max(0)))
            pivot[split] = np.minimum(lo, q.min(0)), np.maximum(hi, q.max(0))
    for (split, key), (m, parts) in seen.items():
        p = concat(parts)
        tris += len(p["idx"])
        if key not in mats:
            mats[key] = len(w.g["materials"])
            w.g["materials"].append(m)
        if split:
            p["pos"] = p["pos"] - sum(pivot[split]) / 2
        prims.append(w.primitive(p, mats[key]))
        meshes.setdefault(split, []).append(prims[-1])
    w.g["meshes"] = [{"name": k or os.path.basename(name), "primitives": v} for k, v in meshes.items()]
    if cfg.get("skin", True):
        skeleton(w, g, rest)
        w.g["nodes"].append({"name": "Body", "mesh": 0, "skin": 0})
        w.g["nodes"].append({"name": "Rig", "children": [0, len(w.g["nodes"]) - 1]})
    else:
        for i, k in enumerate(meshes):
            n = {"name": k or os.path.basename(name), "mesh": i}
            if k:
                n["translation"] = [round(float(x), 5) for x in sum(pivot[k]) / 2]
            w.g["nodes"].append(n)
        if len(meshes) > 1:
            w.g["nodes"].append({"name": os.path.basename(name).upper(), "children": list(range(len(meshes)))})
    w.g["scenes"][0]["nodes"] = [len(w.g["nodes"]) - 1]
    path = os.path.join(NEW, "assets", name + ".glb")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    w.save(path)
    print("BUILT %-34s %6d tris %2d materials %5d KB" % (name, tris, len(prims), os.path.getsize(path) // 1024))


for name, cfg in fixes.MODELS.items():
    if not ONLY or os.path.basename(name) in ONLY:
        build(name, cfg)
