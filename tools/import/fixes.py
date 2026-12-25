"""What each clean model is made from, and the repairs it needs (see clean_models.py)."""
import numpy as np

import glb

C = "assets/models/characters/%s.personal.glb"
P = "assets/models/props/%s.personal.glb"


def quat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def to_quat(m):
    u, _, v = np.linalg.svd(m)
    m = u @ v
    q = np.array([1 + m[0, 0] - m[1, 1] - m[2, 2], 1 - m[0, 0] + m[1, 1] - m[2, 2], 1 - m[0, 0] - m[1, 1] + m[2, 2], 1 + np.trace(m)])
    k = int(q.argmax())
    x = [[q[0], m[1, 0] + m[0, 1], m[0, 2] + m[2, 0], m[2, 1] - m[1, 2]], [m[1, 0] + m[0, 1], q[1], m[2, 1] + m[1, 2], m[0, 2] - m[2, 0]],
         [m[0, 2] + m[2, 0], m[2, 1] + m[1, 2], q[2], m[1, 0] - m[0, 1]], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], q[3]]][k]
    return [round(float(v), 7) for v in np.array(x) / np.linalg.norm(x)]


def turn(axis, angle):
    c, s = np.cos(angle), np.sin(angle)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


def apply_node(p, node):
    m = quat(node.get("rotation", [0, 0, 0, 1]))
    p["pos"] = (p["pos"] * np.array(node.get("scale", [1, 1, 1]))) @ m.T + np.array(node.get("translation", [0, 0, 0]))
    p["nor"] = p["nor"] @ m.T
    return p


def joint(g, name):
    return next(i for i, j in enumerate(g["skins"][0]["joints"]) if g["nodes"][j]["name"] == name)


def jotaro(p, node, mat, g):
    """The collar chain is stored sticking straight out to the side; it hangs down the open coat here."""
    if node != "Object_13":
        return p
    lab = glb.components(p["pos"], p["idx"])
    chain, front = np.zeros(len(p["pos"]), bool), None
    for c in np.unique(lab):
        v = np.unique(p["idx"][lab == c])
        q = p["pos"][v]
        if 40 <= (lab == c).sum() <= 80 and q[:, 0].min() > 0.09 and q[:, 1].min() > 1.7 and q[:, 2].max() < 0:
            chain[v] = True
    assert chain.sum() > 100, "chain not found"
    q = p["pos"][chain]
    x0, yc, zc = q[:, 0].min(), q[:, 1].mean(), q[:, 2].mean()
    along, across, depth = q[:, 0] - x0, q[:, 1] - yc, q[:, 2] - zc
    body = p["pos"][~chain]
    # A shallow loop on his left lapel: down, then back up toward the collar's edge.
    total = along.max()
    t = along / total
    X = 0.135 + 0.045 * np.sin(t * np.pi)
    y = 1.63 - total * 0.85 * t
    z = np.empty(len(q))
    for i in range(len(q)):
        near = body[(abs(body[:, 0] - X[i]) < 0.05) & (abs(body[:, 1] - y[i]) < 0.06)]
        z[i] = near[:, 2].max() if len(near) else 0.1
    # One smooth depth along the chain instead of following every fold.
    k = np.polyfit(t, z, 2)
    z = np.polyval(k, t) + max(0, (z - np.polyval(k, t)).max()) + 0.012
    p["pos"][chain] = np.column_stack([X + across * 0.9, y, z + depth * 0.5])
    n = p["nor"][chain]
    p["nor"][chain] = np.column_stack([n[:, 1], -n[:, 0], n[:, 2]])
    p["joints"][chain] = [joint(g, "DEF-spine.003"), 0, 0, 0]
    p["weights"][chain] = [1, 0, 0, 0]
    return p


def main_joint(p, names):
    return np.array(names)[p["joints"][np.arange(len(p["pos"])), p["weights"].argmax(1)]]


def chief(parts, rest, names):
    """The download stands in an aiming twist, with loose hands and toes that point into the floor: square him up."""
    at = {n: i for i, n in enumerate(names)}
    a, b = rest[at["DEF-upper_arm.L"], :3, 3], rest[at["DEF-upper_arm.R"], :3, 3]
    twist = np.arctan2(a[2] - b[2], a[0] - b[0])
    legs = [n for n in names if n[4:].split(".")[0] in ("thigh", "shin", "foot", "toe")]
    spine = {"root": 0, "DEF-hips": 0, "DEF-spine.001": 0.35, "DEF-spine.002": 0.7}

    def share(y):
        return np.clip((y - 1.1) / 0.35, 0, 1)

    def spin(pos, k):  # about the vertical axis
        c, s = np.cos(twist * k), np.sin(twist * k)
        return np.column_stack([pos[:, 0] * c + pos[:, 2] * s, pos[:, 1], -pos[:, 0] * s + pos[:, 2] * c])

    # The arms already point straight out: they move along with the shoulders but do not turn.
    arms = {s: [i for i, n in enumerate(names) if n.endswith(s) and n not in legs and "shoulder" not in n] for s in (".L", ".R")}
    move = {}
    for s in arms:
        pivot = rest[at["DEF-upper_arm" + s], :3, 3].copy()
        move[s] = spin(pivot[None], 1)[0] - pivot
    for p in parts:
        k = np.where(np.isin(main_joint(p, names), legs), 0, share(p["pos"][:, 1]))
        pos, nor = spin(p["pos"], k), spin(p["nor"], k)
        for s in arms:
            a = (p["weights"] * np.isin(p["joints"], arms[s])).sum(1, keepdims=True)
            pos, nor = pos * (1 - a) + (p["pos"] + move[s]) * a, nor * (1 - a) + p["nor"] * a
        p["pos"], p["nor"] = pos, nor / np.linalg.norm(nor, axis=1, keepdims=True)
    for i, n in enumerate(names):
        if any(i in arms[s] for s in arms):
            rest[i, :3, 3] += move[n[-2:]]
        elif n not in legs:
            k = spine.get(n, 1)
            rest[i, :3, 3] = spin(rest[i:i + 1, :3, 3], k)[0]
            rest[i, :3, :3] = turn("y", twist * k) @ rest[i, :3, :3]
    for side, s in ((".L", 1), (".R", -1)):
        hand = [n for n in names if n.endswith(side) and n[4:].split(".")[0] in ("hand", "thumb", "f_index", "f_middle", "f_ring", "f_pinky")]
        fore = max((p["pos"][main_joint(p, names) == "DEF-forearm" + side, 0] * s).max(initial=-9) for p in parts)
        wrist = min((p["pos"][np.isin(main_joint(p, names), hand), 0] * s).min(initial=9) for p in parts)
        shift = (wrist - fore + 0.03) * s
        foot = ["DEF-foot" + side, "DEF-toe" + side]
        ankle = rest[at[foot[0]], :3, 3].copy()
        for p in parts:
            who = main_joint(p, names)
            p["pos"][np.isin(who, hand), 0] -= shift
            f = np.isin(who, foot)
            if f.any():
                q = p["pos"][f]
                heel, toe = q[q[:, 2] < ankle[2]], q[q[:, 2] > 0.1]
                heel, toe = heel[heel[:, 1].argmin()], toe[toe[:, 1].argmin()]
                r = turn("x", np.arctan2(toe[1] - heel[1], toe[2] - heel[2]))
                print("   foot", side, "pitch", round(float(np.degrees(np.arctan2(toe[1] - heel[1], toe[2] - heel[2]))), 1), "hand moved", round(float(shift), 3))
                q = (q - ankle) @ r.T + ankle
                q[:, 1] -= q[:, 1].min()
                p["pos"][f], p["nor"][f] = q, p["nor"][f] @ r.T
        for n in hand:
            rest[at[n], 0, 3] -= shift


def dedede(old, new, remesh):
    """A downloaded statue (no skeleton): splits it into its pieces, smooths them and hangs them on the shared skeleton."""
    import os
    src = glb.Glb(os.path.join(new, "assets/fighters/jotaro.glb"))
    d = gltf_as_glb(os.path.join(old, "art_src/personal/dedede_rtdl/scene.gltf"))
    names = [src.g["nodes"][j]["name"] for j in src.g["skins"][0]["joints"]]
    at = {n: i for i, n in enumerate(names)}
    rest = np.linalg.inv(src.acc(src.g["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
    place = {"root": (0, 0, 0), "DEF-hips": (0, 0.36, 0), "DEF-spine.001": (0, 0.5, 0), "DEF-spine.002": (0, 0.68, 0),
             "DEF-spine.003": (0, 0.86, 0), "DEF-neck": (0, 1.05, 0), "DEF-head": (0, 1.16, 0)}
    side = {"shoulder": (0.2, 1.0, 0), "upper_arm": (0.45, 1.0, 0), "forearm": (0.84, 1.0, 0), "hand": (1.16, 1.0, 0.03), "thigh": (0.34, 0.34, 0),
            "shin": (0.34, 0.22, 0.01), "foot": (0.34, 0.12, -0.02), "toe": (0.34, 0.05, 0.28)}
    for i, n in enumerate(["f_index", "f_middle", "f_ring", "f_pinky"]):
        for k in range(3):
            side["%s.0%d" % (n, k + 1)] = (1.36 + 0.08 * k, 1.0, 0.12 - 0.05 * i)
    for k in range(3):
        side["thumb.0%d" % (k + 1)] = (1.24 + 0.05 * k, 0.96, 0.14 + 0.05 * k)
    for n, v in side.items():
        for s, sfx in ((1, ".L"), (-1, ".R")):
            place["DEF-" + n + sfx] = (v[0] * s, v[1], v[2])
    for n, v in place.items():
        rest[at[n], :3, 3] = v

    def skin(p, table):
        """table: (joint, weight per vertex) pairs"""
        w = np.stack([np.broadcast_to(x, len(p["pos"])) for _, x in table], 1).astype(np.float32)
        ids = np.array([at[n] for n, _ in table])
        o = np.argsort(-w, 1)[:, :4]
        p["joints"], p["weights"] = np.zeros((len(w), 4), np.uint8), np.zeros((len(w), 4), np.float32)
        p["joints"][:, :o.shape[1]], p["weights"][:, :o.shape[1]] = ids[o], np.take_along_axis(w, o, 1)
        return p

    def ramp(x, a, b):
        t = np.clip((x - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)

    out, hammer = [], []
    for mat, p in d:
        lab = glb.components(p["pos"], p["idx"])
        for c in np.unique(lab):
            used, idx = np.unique(p["idx"][lab == c], return_inverse=True)
            q = {k: v[used].copy() for k, v in p.items() if k != "idx"}
            q["idx"] = idx.reshape(-1, 3)
            lo, hi = q["pos"].min(0), q["pos"].max(0)
            if mat == "mat4":
                hammer.append(q)
                continue
            if mat == "mat3":
                q = remesh(q, 4)
            elif mat == "mat5":  # the badge on his back lies clear of the rounded coat
                q["pos"][:, 2] -= 0.02
            x, y, z = q["pos"].T
            if lo[0] > 0.35 or hi[0] < -0.35:  # sleeve or hand
                s, sfx = (1, ".L") if lo[0] > 0 else (-1, ".R")
                a = np.array([0.45 * s, 1.0, 0])
                r = turn("z", s * np.arctan2(0.13, 0.85))  # the arms droop a little: straight out
                q["pos"], q["nor"] = (q["pos"] - a) @ r.T + a, q["nor"] @ r.T
                x = abs(q["pos"][:, 0])
                if (hi - lo)[0] < 0.7:
                    skin(q, [("DEF-hand" + sfx, 1.0)])
                else:
                    f, u = ramp(x, 0.72, 0.96), ramp(x, 0.4, 0.62)
                    skin(q, [("DEF-forearm" + sfx, f), ("DEF-upper_arm" + sfx, (1 - f) * u), ("DEF-spine.003", (1 - f) * (1 - u))])
            elif hi[1] < 0.4:  # feet
                sfx = ".L" if lo[0] > 0 else ".R"
                t = ramp(z, 0.18, 0.4)
                skin(q, [("DEF-foot" + sfx, 1 - t), ("DEF-toe" + sfx, t)])
            elif lo[1] > 0.9 and mat != "mat5":
                skin(q, [("DEF-head", 1.0)])
            else:
                t = [ramp(y, 0.3, 0.5), ramp(y, 0.5, 0.7), ramp(y, 0.7, 0.95)]
                skin(q, [("DEF-hips", 1 - t[0]), ("DEF-spine.001", t[0] * (1 - t[1])), ("DEF-spine.002", t[1] * (1 - t[2])), ("DEF-spine.003", t[2])])
            out.append((mat, q))
    return Made(d, out, src.g, rest, names), hammer


class Made:
    """Parts made here, dressed up like a Glb for clean_models.build."""

    def __init__(self, d, parts, skeleton=None, rest=None, names=None):
        self.d, self.parts, self.rest = d, parts, rest
        self.g = {"materials": d.g["materials"], "images": d.g["images"], "textures": d.g["textures"], "accessors": [], "meshes": [], "nodes": []}
        self.arrays = []
        mats = [m["name"] for m in d.g["materials"]]
        if skeleton:
            self.g["nodes"] = [dict(n) for n in skeleton["nodes"] if "mesh" not in n]
            self.g["skins"] = [{"joints": skeleton["skins"][0]["joints"],
                                "inverseBindMatrices": self.put(np.linalg.inv(rest).transpose(0, 2, 1).reshape(-1, 16))}]
        for mat, p in parts:
            at = {"POSITION": self.put(p["pos"]), "NORMAL": self.put(p["nor"]), "TEXCOORD_0": self.put(p["uv"])}
            if "joints" in p:
                at.update(JOINTS_0=self.put(p["joints"]), WEIGHTS_0=self.put(p["weights"]))
            self.g["meshes"].append({"primitives": [{"attributes": at, "indices": self.put(p["idx"]), "material": mats.index(mat)}]})
            self.g["nodes"].append({"name": mat, "mesh": len(self.g["meshes"]) - 1, **({"skin": 0} if skeleton else {})})

    def put(self, a):
        self.arrays.append(a)
        return len(self.arrays) - 1

    def acc(self, i):
        return self.arrays[i]

    def image(self, t):
        return self.d.image(t)

    def px(self, t):
        return self.d.px(t)


class gltf_as_glb:
    """A .gltf with files beside it. Iterating gives (material name, part) with the node transforms applied."""

    def __init__(self, path):
        import json
        import os
        self.dir, self.g, self.cache = os.path.dirname(path), json.load(open(path, encoding="utf8")), {}
        self.src = glb.Glb.__new__(glb.Glb)
        self.src.g, self.src.bin = self.g, open(os.path.join(self.dir, self.g["buffers"][0]["uri"]), "rb").read()

    def image(self, t):
        import os
        u = self.g["images"][self.g["textures"][t]["source"]]["uri"]
        return os.path.splitext(os.path.basename(u))[0], open(os.path.join(self.dir, u), "rb").read()

    def px(self, t):
        if t not in self.cache:
            self.cache[t] = glb.pixels(self.image(t)[1])
        return self.cache[t]

    def nodes(self):
        """Every node with its world matrix (column vectors) and the names above it."""
        def walk(i, m, path):
            n = self.g["nodes"][i]
            if "matrix" in n:
                m = m @ np.array(n["matrix"], float).reshape(4, 4).T
            else:
                t = np.eye(4)
                t[:3, :3] = quat(n.get("rotation", [0, 0, 0, 1])) * np.array(n.get("scale", [1, 1, 1]))
                t[:3, 3] = n.get("translation", [0, 0, 0])
                m = m @ t
            yield n, m, path
            for c in n.get("children", []):
                yield from walk(c, m, path + [n.get("name", "")])
        for r in self.g["scenes"][0]["nodes"]:
            yield from walk(r, np.eye(4), [])

    def part(self, q, m):
        a = q["attributes"]
        pos, idx = self.src.acc(a["POSITION"]).astype(float), self.src.acc(q["indices"]).reshape(-1, 3).astype(int)
        nor = self.src.acc(a["NORMAL"]) @ np.linalg.inv(m[:3, :3])
        uv = self.src.acc(a["TEXCOORD_0"]).copy() if "TEXCOORD_0" in a else np.zeros((len(pos), 2), np.float32)
        if np.linalg.det(m[:3, :3]) < 0:
            idx = idx[:, ::-1]
        return {"pos": pos @ m[:3, :3].T + m[:3, 3], "nor": nor / np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9), "uv": uv, "idx": idx}

    def __iter__(self):
        for n, m, _ in self.nodes():
            if "mesh" in n:
                for q in self.g["meshes"][n["mesh"]]["primitives"]:
                    yield self.g["materials"][q["material"]]["name"], self.part(q, m)


def dedede_hammer(old, new, remesh):
    """His hammer: grip at the origin, head toward +Z, striking faces up and down (Y)."""
    made, parts = dedede(old, new, remesh)
    q = turn("z", np.pi / 2)
    for p in parts:
        p["pos"] = (p["pos"] - np.array([-1.365, 0.825, 0.06])) @ q.T
        p["nor"] = p["nor"] @ q.T
    return Made(made.d, [("mat4", p) for p in parts])


MODELS = {
    "fighters/jotaro": {"src": C % "jotaro", "part_fix": jotaro,
                        "mat": {"Eye": {"rough": 0.25}, "Teeth": {"rough": 0.35}, "Tongue": {"rough": 0.45, "color": [0.45, 0.12, 0.12, 1]},
                                "Face": {"rough": 0.7}, "Body": {"rough": 0.78}}},
    "fighters/miku": {"src": C % "miku", "drop": ["^Leek"], "tex": 1024, "drop_mat": ["^nail"],
                      "mat": {"material0001": {"no_mr": True, "rough": 0.6}, "SKIN": {"rough": 0.55}, "hair": {"rough": 0.45}, "CLOTH": {"rough": 0.7},
                              "necktie": {"rough": 0.5}, "tighits": {"rough": 0.6}, "headparts": {"rough": 0.4}}},
    "fighters/master_chief": {"src": C % "chief", "drop": ["^BattleRifle"], "rest": chief,
                              "mat": {"1999": {"metal": 0.35}, "UNDERSUIT": {"metal": 0.0}, "VISOR": {"metal": 1.0, "rough": 0.35}}},
    "fighters/dedede": {"make": lambda *a: dedede(*a)[0], "scale": 1.9 / 2.05,
                        "mat": {"mat[12]": {"rough": 0.2}, "mat3": {"rough": 0.8}, "mat5": {"rough": 0.8}}},
    "weapons/dedede_hammer": {"make": dedede_hammer, "skin": False, "scale": 1.9 / 2.05, "mat": {"mat4": {"rough": 0.65}}},
}
