"""Tsukuba Circuit: turns the owner's Assetto Corsa track into assets/maps/tsukuba.
  py tools/import/tsukuba/fit.py "custom maps/Tsukuba Circuit/ogp_tsukuba/ogp_tsukuba" [--pictures]     (from the project folder; needs numpy and Pillow)
Writes world.glb (looks, cut into squares, and "solid-colonly", what people bump into), look.json (which picture goes on which material, and how)
and with --pictures tex/*. Nothing is moved or scaled: 1 unit is 1 m, x and z as in the track's own files. Then see README.md."""
import io, json, os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kn5
from PIL import Image

SRC, OUT = sys.argv[1], "assets/maps/tsukuba"
CELL = 90.0
# Nobody bumps into these: plants, people made of paper, cloth, marks on the road, wires, cones.
SOFT_MAT = {"trees", "Material_#2559", "Material_#2075", "Material_#2028", "Material_#1541", "BUSH__grass_tA_d", "bbgrass", "tex_horizon", "Flag2", "Material_#3044", "TireMarks",
            "Material_#2866", "wires_d_material", "_crowd01_material", "_crowd02_material", "_crowd04_material", "crowd2_material", "cone01_material", "cone01_material.001", "White_Lines", "light_material",
            "bridge_material"}   # The last is a picture of an arch, right across the track.
SOFT_NAME = ("Visual", "groove", "gROOVE", "bandeira", "IC_PYLON", "StartBubble", "StartLine", "InitiationLine", "TireMarks", "OZ", "Finish")
# Arrows where cars start in Assetto Corsa; and two cones in the middle of the gate the RX-7 goes through.
GROUND = ("1OFFTRACK", "1GRASS", "1grass", "1CARPET", "1ASPH", "1CURB", "1SAND", "1sand", "1pits", "1PIT", "GREEN")   # A solid of their own: what lies under them is no place to be.
HIDDEN = ("AC_", "1WALL_CONE")
# Sides of the pictures that are seen from close by or cover a lot; everything else gets 1024 at most.
LARGE = {"ROADMD.DDS": 2048, "track_main.dds": 2048, "track_main5.dds": 2048, "map_1.dds": 2048, "GS_Trees_4.dds": 2048, "trees-pack03.dds": 2048, "grass_ta.dds": 1024}
# Where people may be (x, z), clockwise; the map script closes it. What lies outside is only looked at.
EDGE = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "edge.json")))


def inside(x, z, grow=3.0):
    p = np.array(EDGE, float)
    ok = np.zeros(len(x), bool)
    near = np.zeros(len(x), bool)
    for a, b in zip(p, np.roll(p, -1, 0)):
        cross = (a[1] > z) != (b[1] > z)
        with np.errstate(divide="ignore", invalid="ignore"):
            ok ^= cross & (x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0])
        d = b - a
        t = np.clip(((x - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d), 0, 1)
        near |= np.hypot(x - a[0] - t * d[0], z - a[1] - t * d[1]) < grow
    return ok | near


class Glb:
    def __init__(self):
        self.bin, self.j = bytearray(), {"asset": {"version": "2.0", "generator": "tools/import/tsukuba/fit.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}

    def put(self, a, kind, target):
        while len(self.bin) % 4:
            self.bin += b"\0"
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": a.nbytes, "target": target})
        self.bin += a.tobytes()
        acc = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": {"f": 5126, "u": 5125}[a.dtype.kind], "count": len(a), "type": kind}
        if kind == "VEC3":
            acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.j["accessors"].append(acc)
        return len(self.j["accessors"]) - 1

    def add(self, name, mat, pos, tri, nrm=None, uv=None):
        attr = {"POSITION": self.put(pos.astype("<f4"), "VEC3", 34962)}
        if nrm is not None:
            attr["NORMAL"] = self.put(nrm.astype("<f4"), "VEC3", 34962)
            attr["TEXCOORD_0"] = self.put(uv.astype("<f4"), "VEC2", 34962)
        prim = {"attributes": attr, "indices": self.put(tri.astype("<u4").ravel(), "SCALAR", 34963)}
        if mat is not None:
            prim["material"] = mat
        self.j["meshes"].append({"name": name, "primitives": [prim]})
        self.j["nodes"].append({"name": name, "mesh": len(self.j["meshes"]) - 1})
        self.j["scenes"][0]["nodes"].append(len(self.j["nodes"]) - 1)

    def save(self, path):
        while len(self.bin) % 4:
            self.bin += b"\0"
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        head = json.dumps(self.j, separators=(",", ":")).encode()
        head += b" " * (-len(head) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12 + 16 + len(head) + len(self.bin)))
            f.write(struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


def main():
    os.makedirs(OUT + "/tex", exist_ok=True)
    glb, look, solid, ground, of = Glb(), {}, [], [], {}
    wrong = total = 0
    for part in ("tsukuba_circuit", "ogp_layout"):
        textures, materials, meshes, _ = kn5.read("%s/%s.kn5" % (SRC, part))
        used = {m["mat"] for m in meshes if m["seen"]}
        names = {}
        for i in used:
            m = materials[i]
            name = m["name"] if m["name"] not in look else m["name"] + "|" + part
            names[i] = name
            pic = m["tex"].get("txDiffuse", "")
            often = 1.0
            if pic == "white_a.dds" and m["props"].get("useDetail"):   # White paper: all there is to see is the detail.
                pic, often = m["tex"]["txDetail"], m["props"]["detailUVMultiplier"]
            fine = m["tex"].get("txDetail", "") if m["props"].get("useDetail") and m["name"] == "Material_#3615" else ""
            alpha = "cut" if m["scissor"] or m["shader"] == "ksPerPixelAT" else "blend" if m["shader"] == "ksPerPixelAlpha" else ""
            look[name] = {"pic": stem(pic), "alpha": alpha, "times": often, "amb": round(m["props"].get("ksAmbient", .3), 2), "dif": round(m["props"].get("ksDiffuse", .2), 2), "shiny": round(m["props"].get("ksSpecular", 0), 2), "gloss": round(m["props"].get("ksSpecularEXP", 10), 1)}
            if fine:
                look[name]["fine"] = stem(fine)
                look[name]["often"] = m["props"]["detailUVMultiplier"]
            if "--pictures" in sys.argv:
                for f, see in ((pic, alpha), (fine, "")):
                    if f:
                        picture(f, textures[f], bool(see))
            of[name] = []
            glb.j["materials"].append({"name": name, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}})
            look[name]["i"] = len(glb.j["materials"]) - 1
        for m in meshes:
            if not m["seen"] or not len(m["tri"]) or m["name"].startswith(HIDDEN):
                continue
            q = m["pos"][m["tri"]]
            n = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
            good = np.linalg.norm(n, axis=1) > 1e-7
            side = (n * m["nrm"][m["tri"]].sum(1)).sum(1)
            wrong += int((side[good] < 0).sum())
            total += int(good.sum())
            m["tri"] = m["tri"][good]
            of[names[m["mat"]]].append(m)
            plain = materials[m["mat"]]["name"]
            if plain in SOFT_MAT or m["name"].startswith(SOFT_NAME):
                continue
            q = q[good]
            keep = (q[:, :, 1].min(1) < 24) & np.any([inside(q[:, k, 0], q[:, k, 2]) for k in range(3)], 0)
            if plain == "Material_#3615" or m["name"].startswith("1OFFTRACK"):   # Large pieces, whose corners may all lie outside.
                lo, hi = q.min(1), q.max(1)
                e = np.array(EDGE)
                keep = (hi[:, 0] > e[:, 0].min() - 3) & (lo[:, 0] < e[:, 0].max() + 3) & (hi[:, 2] > e[:, 1].min() - 3) & (lo[:, 2] < e[:, 1].max() + 3)
            (ground if m["name"].startswith(GROUND) else solid).append(q[keep])
    print("%d triangles, %d face away from their normals" % (total, wrong))
    for name, list_ in of.items():
        if not list_:
            continue
        v = np.cumsum([0] + [len(m["pos"]) for m in list_])
        pos, nrm, uv = (np.concatenate([m[k] for m in list_]) for k in ("pos", "nrm", "uv"))
        tri = np.concatenate([m["tri"] + a for m, a in zip(list_, v)])
        c = np.floor(pos[tri].mean(1)[:, [0, 2]] / CELL).astype(int)
        for cell in np.unique(c, axis=0):
            t = tri[(c == cell).all(1)]
            pick, t = np.unique(t, return_inverse=True)
            glb.add("%s_%d_%d" % (look[name]["i"], *cell), look[name]["i"], pos[pick], t.reshape(-1, 3), nrm[pick], uv[pick])
    number = 0
    for name, s in (("solid", solid), ("ground", ground)):
        p, t = np.unique(np.round(np.concatenate(s).reshape(-1, 3), 3), axis=0, return_inverse=True)
        t = t.reshape(-1, 3)
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
        glb.add(name + "-colonly", None, p, t)
        number += len(t)
    glb.save(OUT + "/world.glb")
    json.dump(look, open(OUT + "/look.json", "w"), indent=0)
    print("%d pieces, %d solid triangles, %.1f MB" % (len(glb.j["nodes"]), number, os.path.getsize(OUT + "/world.glb") / 1e6))


def stem(f):
    return os.path.splitext(f)[0].replace(" ", "_").replace(".", "_").lower()


done = set()


def picture(f, data, see):
    key = stem(f)
    if (key, see) in done:
        return
    done.add((key, see))
    im = Image.open(io.BytesIO(data)).convert("RGBA" if see else "RGB")   # Where nothing shows through, alpha means something else, and shrinking with it at 0 gives black.
    most = LARGE.get(f, 1024)
    if max(im.size) > most:
        k = most / max(im.size)
        im = im.resize((max(4, round(im.width * k)), max(4, round(im.height * k))), Image.LANCZOS)
    if see:
        im.save("%s/tex/%s.webp" % (OUT, key), quality=88, method=4)
    else:
        im.convert("RGB").save("%s/tex/%s.jpg" % (OUT, key), quality=88)


main()
