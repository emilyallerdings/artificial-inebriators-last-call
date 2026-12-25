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
        self.g = {"materials": d.g["materials"], "images": d.g.get("images", []), "textures": d.g.get("textures", []), "accessors": [], "meshes": [], "nodes": []}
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


def rifle(p, node, mat, g):
    """The battle rifle lies on its side in his hand: stood up, muzzle to +Z, pistol grip at the origin."""
    fwd = np.array([-0.966, 0.253, 0.045])
    up = np.array([0.129, 0.328, 0.936])
    up = up - fwd * (up @ fwd) / (fwd @ fwd)
    fwd, up = fwd / np.linalg.norm(fwd), up / np.linalg.norm(up)
    m = np.stack([np.cross(up, fwd), up, fwd])
    p["pos"] = (p["pos"] - np.array(RIFLE_GRIP)) @ m.T
    p["nor"] = p["nor"] @ m.T
    return p


RIFLE_GRIP = (-1.0, 1.6, -0.1)


def moved(v):
    def go(p, *_):
        p["pos"] = p["pos"] + np.array(v)
        return p
    return go


def ae86(old, new, remesh):
    """The car as downloaded, scaled to the real one's 4.2 m, wheels on the ground at y = 0, middle at the origin."""
    d = gltf_as_glb(old + "/assets/third_party/ae86_trueno/scene.gltf")
    out = []
    for n, m, path in d.nodes():
        if "mesh" in n:
            for q in d.g["meshes"][n["mesh"]]["primitives"]:
                p = d.part(q, m)
                p["pos"] = (p["pos"] - np.array([0.035, -0.943, -0.364])) * (4.2 / 9.656)
                out.append((path[-1], d.g["materials"][q["material"]]["name"], p))
    made = Made(d, [(mat, p) for _, mat, p in out])
    for node, (name, _, _) in zip(made.g["nodes"], out):
        node["name"] = name
    return made


def wheel(name):
    for k, v in {"Circle.005_": "Wheel_RL", "Circle.001_": "Wheel_RR", "Circle.002_": "Wheel_FL", "Circle.003_": "Wheel_FR"}.items():
        if name.startswith(k):
            return v
    return ""


def asgore(old, new, remesh):
    """King Asgore, moved from his own small skeleton to the shared one, arms lifted to a T-pose, ink outline shell left out."""
    d = gltf_as_glb(old + "/assets/third_party/asgore_light_world/scene.gltf")
    base = glb.Glb(new + "/assets/fighters/jotaro.glb")
    names = [base.g["nodes"][j]["name"] for j in base.g["skins"][0]["joints"]]
    at = {n: i for i, n in enumerate(names)}
    rest = np.linalg.inv(base.acc(base.g["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
    world = {n["name"]: m for n, m, _ in d.nodes() if "name" in n}
    sk = d.g["skins"][0]
    own = [d.g["nodes"][j]["name"] for j in sk["joints"]]
    bind = d.src.acc(sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    show = np.stack([world[n] for n in own]) @ bind  # bind pose -> the pose it is shown in
    J = {n: world[n][:3, 3] for n in own}
    allpos = []
    raw = []
    for n in d.g["nodes"]:
        if "mesh" not in n or n["name"] == "Object_22":  # Object_22: the black hull that draws his outline
            continue
        for q in d.g["meshes"][n["mesh"]]["primitives"]:
            a = q["attributes"]
            pos, nor = d.src.acc(a["POSITION"]).astype(float), d.src.acc(a["NORMAL"]).astype(float)
            j, wt = d.src.acc(a["JOINTS_0"]).astype(int), d.src.acc(a["WEIGHTS_0"]).astype(float)
            wt /= wt.sum(1, keepdims=True)
            m = (show[j] * wt[..., None, None]).sum(1)
            pos = np.einsum("nij,nj->ni", m[:, :3, :3], pos) + m[:, :3, 3]
            nor = np.einsum("nij,nj->ni", m[:, :3, :3], nor)
            nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
            raw.append((d.g["materials"][q["material"]]["name"], pos, nor, j, wt, d.src.acc(q["indices"]).reshape(-1, 3).astype(int)))
            allpos.append(pos)
    P = np.concatenate(allpos)
    lo, s = P.min(0), 2.3 / np.ptp(P[:, 1])
    off = np.array([0, lo[1], 0])
    J = {k: (v - off) * s for k, v in J.items()}
    for k, v in J.items():
        print("   asgore", k, v.round(2))
    find = lambda part, sg: next(k for k in own if k.startswith(part) and J[k][0] * sg > 0)
    put, table, lift = {"root": np.zeros(3)}, {}, {}
    pelvis, torso, head = (next(k for k in own if k.startswith(x)) for x in ("pelvis", "torso", "head"))
    put["DEF-hips"] = J[pelvis]
    top = J[head]
    for i, n in enumerate(("DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-neck", "DEF-head")):
        put[n] = J[pelvis] + (top - J[pelvis]) * (0.15, 0.4, 0.65, 0.92, 1.0)[i]
    table["_rootJoint"], table[pelvis], table[head] = "DEF-hips", "DEF-hips", "DEF-head"
    for sg, sfx in ((1, ".L"), (-1, ".R")):
        u, f, h = find("upperarm", sg), find("lowerarm", sg), find("hand", sg)
        a, b, c = J[u], J[f], J[h]
        L1, L2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
        # Shortest turn that takes each arm bone to straight out sideways.
        def to_side(v):
            v = v / np.linalg.norm(v)
            t = np.array([sg, 0, 0.0])
            ax, co = np.cross(v, t), v @ t
            k = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
            return np.eye(3) + k + k @ k / (1 + co)
        ru, rf = to_side(b - a), to_side(c - b)
        nb = a + [sg * L1, 0, 0]
        nc = nb + [sg * L2, 0, 0]
        lift[u], lift[f], lift[h] = (ru, a, a), (rf, b, nb), (rf, c, nc)
        put["DEF-shoulder" + sfx] = a * [0.4, 1, 1]
        put["DEF-upper_arm" + sfx], put["DEF-forearm" + sfx], put["DEF-hand" + sfx] = a, nb, nc
        for i, n in enumerate(["f_index", "f_middle", "f_ring", "f_pinky"]):
            for k in range(3):
                put["DEF-%s.0%d%s" % (n, k + 1, sfx)] = nc + [sg * (0.1 + 0.03 * k), 0, 0.04 - 0.025 * i]
        for k in range(3):
            put["DEF-thumb.0%d%s" % (k + 1, sfx)] = nc + [sg * (0.04 + 0.03 * k), 0, 0.06]
        t, c2, ft = find("thigh", sg), find("calves", sg), find("foot", sg)
        put["DEF-thigh" + sfx], put["DEF-shin" + sfx], put["DEF-foot" + sfx] = J[t], J[c2], J[ft]
        put["DEF-toe" + sfx] = J[ft] * [1, 0, 1] + [0, 0.03, 0.14]
        table.update({u: "DEF-upper_arm" + sfx, f: "DEF-forearm" + sfx, h: "DEF-hand" + sfx, t: "DEF-thigh" + sfx, c2: "DEF-shin" + sfx, ft: "DEF-foot" + sfx})
    for n, v in put.items():
        rest[at[n], :3, 3] = v
    lifts = np.tile(np.eye(4), (len(own), 1, 1))
    for k, (r, a, b) in lift.items():
        i = own.index(k)
        lifts[i, :3, :3], lifts[i, :3, 3] = r, b - r @ a
    spine = own.index(torso)
    parts = []
    for mat, pos, nor, j, wt, idx in raw:
        pos = (pos - off) * s
        m = (lifts[j] * wt[..., None, None]).sum(1)
        y = pos[:, 1].copy()
        pos = np.einsum("nij,nj->ni", m[:, :3, :3], pos) + m[:, :3, 3]
        nor = np.einsum("nij,nj->ni", m[:, :3, :3], nor)
        full = np.zeros((len(pos), len(names)), np.float32)
        for k in range(4):
            for o in range(len(own)):
                f = j[:, k] == o
                if o != spine:
                    full[f, at[table[own[o]]]] += wt[f, k]
                else:  # his one torso bone becomes three
                    ys = [put["DEF-spine.00%d" % q][1] for q in (1, 2, 3)]
                    t = np.clip(np.interp(y, ys, [0, 1, 2]), 0, 2)
                    for q in range(3):
                        full[f, at["DEF-spine.00%d" % (q + 1)]] += (wt[:, k] * np.clip(1 - abs(t - q), 0, 1))[f]
        o = np.argsort(-full, 1)[:, :4]
        w4 = np.take_along_axis(full, o, 1)
        parts.append((mat, {"pos": pos, "nor": nor, "uv": np.zeros((len(pos), 2), np.float32), "idx": idx, "joints": o.astype(np.uint8), "weights": w4 / w4.sum(1, keepdims=True)}))
    return Made(d, parts, base.g, rest, names)


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def gopnik(parts, rest, names):
    """The download is off centre, lopsided and has both legs on one bone: centred, evened out and weighted anew."""
    at = {n: i for i, n in enumerate(names)}
    put = {"hips": (0, 0.95, 0), "spine.001": (0, 1.04, 0), "spine.002": (0, 1.16, 0), "spine.003": (0, 1.3, 0), "neck": (0, 1.47, 0), "head": (0, 1.55, 0)}
    for s, sg in ((".L", 1), (".R", -1)):
        for n, v in {"shoulder": (0.03, 1.40, 0), "upper_arm": (0.16, 1.40, 0), "forearm": (0.46, 1.40, 0), "hand": (0.76, 1.40, 0), "thigh": (0.075, 0.92, 0),
                     "shin": (0.07, 0.5, 0), "foot": (0.065, 0.09, -0.04), "toe": (0.065, 0.03, 0.06)}.items():
            put[n + s] = (v[0] * sg, v[1], v[2])
        for i, n in enumerate(("f_index", "f_middle", "f_ring", "f_pinky")):
            for k in range(3):
                put["%s.0%d%s" % (n, k + 1, s)] = ((0.80 + 0.02 * k) * sg, 1.40, 0.03 - 0.02 * i)
        for k in range(3):
            put["thumb.0%d%s" % (k + 1, s)] = ((0.78 + 0.02 * k) * sg, 1.39, 0.04)
    for n, v in put.items():
        rest[at["DEF-" + n], :3, 3] = v
    for p in parts:
        p["pos"] = p["pos"] + np.array([0.11, 0, 0.12])
        x, y, _ = p["pos"].T
        out = ramp(abs(x), 0.16, 0.4) * (y > 1.15)
        p["pos"] = np.column_stack([np.where(y > 1.15, x + np.sign(x) * np.maximum(abs(x) - 0.16, 0) * np.where(x > 0, -0.073, 0.086), x),
                                    y - out * np.where(x > 0, -0.022, 0.035), p["pos"][:, 2]])
        x, y, z = p["pos"].T
        w = np.zeros((len(x), len(names)), np.float32)
        left, arm = ramp(x, -0.03, 0.03), ramp(abs(x), 0.11, 0.21) * (y > 1.15)
        leg = 1 - ramp(y, 0.86, 0.98)
        up = [ramp(y, 0.98, 1.1), ramp(y, 1.1, 1.22), ramp(y, 1.22, 1.38), ramp(y, 1.47, 1.55)]
        core = (1 - arm) * (1 - leg)
        w[:, at["DEF-hips"]] = core * (1 - up[0])
        w[:, at["DEF-spine.001"]] = core * up[0] * (1 - up[1])
        w[:, at["DEF-spine.002"]] = core * up[1] * (1 - up[2])
        w[:, at["DEF-spine.003"]] = core * up[2] * (1 - up[3])
        w[:, at["DEF-head"]] = core * up[3]
        for s, side in ((".L", left), (".R", 1 - left)):
            f, h = ramp(abs(x), 0.42, 0.5), ramp(abs(x), 0.73, 0.79)
            w[:, at["DEF-upper_arm" + s]] = arm * side * (1 - f)
            w[:, at["DEF-forearm" + s]] = arm * side * f * (1 - h)
            w[:, at["DEF-hand" + s]] = arm * side * h
            k, a, t = 1 - ramp(y, 0.43, 0.57), 1 - ramp(y, 0.06, 0.12), ramp(z, 0.02, 0.09)
            w[:, at["DEF-thigh" + s]] = leg * side * (1 - k)
            w[:, at["DEF-shin" + s]] = leg * side * k * (1 - a)
            w[:, at["DEF-foot" + s]] = leg * side * a * (1 - t)
            w[:, at["DEF-toe" + s]] = leg * side * a * t
        o = np.argsort(-w, 1)[:, :4]
        w4 = np.take_along_axis(w, o, 1)
        p["joints"], p["weights"] = o.astype(np.uint8), w4 / w4.sum(1, keepdims=True)


def reimu(p, node, mat, g):
    """Most of her bare arms stayed behind when the arms were lifted: drawn back in along the arm, inside the sleeve."""
    if node != "Object_61":
        return p
    x, y, z = p["pos"].T
    off = np.column_stack([np.zeros(len(x)), y - 1.241, z + 0.038])
    d = np.linalg.norm(off, axis=1)
    lost = (abs(x) > 0.118) & (abs(x) < 0.5) & (y > 0.95) & (d > 0.03)
    n = off[lost] / d[lost, None]
    p["pos"][lost] = np.column_stack([x[lost], 1.241 + n[:, 1] * 0.03, -0.038 + n[:, 2] * 0.03])
    p["nor"][lost] = n
    for s, sg in ((".L", 1), (".R", -1)):
        f = ramp(x * sg, 0.27, 0.35)
        v = lost & (x * sg > 0)
        p["joints"][v] = [joint(g, "DEF-upper_arm" + s), joint(g, "DEF-forearm" + s), 0, 0]
        p["weights"][v] = np.column_stack([1 - f, f, f * 0, f * 0])[v]
    return p


def grand_dad(old, new, remesh):
    """The sculpted head from the download, in its own colours. Those are painted per vertex, so they are baked to a texture."""
    import os
    import tempfile

    import bpy
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(old, "art_src/personal/grand_dad/scene.gltf"))
    objs = [o for o in bpy.data.objects if o not in before]
    halves = [o for o in objs if o.type == "MESH" and not o.name.startswith("Icosphere")]  # the download is cut in two
    bpy.ops.object.select_all(action="DESELECT")
    for o in halves:
        o.select_set(True)
        m = o.matrix_world.copy()
        o.parent, o.matrix_world = None, m
    ob = halves[0]
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()
    objs = [o for o in bpy.data.objects if o not in before]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.001)
    bpy.ops.object.mode_set(mode="OBJECT")
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = 14000 / len(ob.data.loop_triangles or ob.data.polygons)
    bpy.ops.object.modifier_apply(modifier="d")
    ob.data.materials.clear()
    mat = bpy.data.materials.new("Head")
    mat.use_nodes = True
    t = mat.node_tree
    img = bpy.data.images.new("grand_dad_head", 1024, 1024)
    tex, col, glow = t.nodes.new("ShaderNodeTexImage"), t.nodes.new("ShaderNodeVertexColor"), t.nodes.new("ShaderNodeEmission")
    tex.image, col.layer_name = img, ob.data.color_attributes[0].name
    t.links.new(col.outputs[0], glow.inputs[0])
    t.links.new(glow.outputs[0], next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL").inputs[0])
    t.nodes.active = tex
    ob.data.materials.append(mat)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.data.shade_smooth()
    s = bpy.context.scene
    s.render.engine, s.cycles.samples, s.cycles.device = "CYCLES", 4, "CPU"
    bpy.ops.object.bake(type="EMIT", margin=6)
    path = os.path.join(tempfile.mkdtemp(), "head.png")
    img.filepath_raw, img.file_format = path, "PNG"
    img.save()
    me = ob.data
    me.calc_loop_triangles()
    v = np.array([x.co for x in me.vertices])
    L = np.array([x.vertex_index for x in me.loops])
    uv = np.array([x.uv for x in me.uv_layers.active.data], np.float32)
    nor = np.array([x.vector for x in me.corner_normals])
    tri = np.array([x.loops for x in me.loop_triangles])
    _, first, inv = np.unique(np.column_stack([L, np.round(uv, 5)]), axis=0, return_index=True, return_inverse=True)

    def y_up(a):
        return np.column_stack([a[:, 0], a[:, 2], -a[:, 1]])
    pos = y_up(v[L[first]])
    pos = (pos - [0, pos[:, 1].min(), 0]) * (0.42 / np.ptp(pos[:, 1]))
    p = {"pos": pos, "nor": y_up(nor[first]), "uv": np.column_stack([uv[first][:, 0], 1 - uv[first][:, 1]]), "idx": inv.reshape(-1)[tri]}
    for o in objs:
        bpy.data.objects.remove(o)

    class Source:
        g = {"materials": [{"name": "Head", "pbrMetallicRoughness": {"metallicFactor": 0, "baseColorTexture": {"index": 0}}}], "images": [], "textures": []}
        data = open(path, "rb").read()

        def image(self, _):
            return "grand_dad_head", self.data

        def px(self, _):
            return glb.pixels(self.data)
    return Made(Source(), [("Head", p)])


CLOTH, SKIN, HAIR, EYES = {"rough": 0.8}, {"rough": 0.6}, {"rough": 0.55}, {"rough": 0.25}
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
    "weapons/battle_rifle": {"src": C % "chief", "only": ["^BattleRifle"], "skin": False, "part_fix": rifle, "decimate": 0.35, "tex": 1024,
                             "mat": {"Base|Main|^material": {"metal": 0.6}, "AmmoCounter": {"name": "AmmoCounter"}, "Text": {"rough": 0.6}}},
    "fighters/jotaro_star_platinum": {"src": C % "star_platinum", "mat": {".": {"rough": 0.55}}},
    "fighters/kira": {"src": C % "kira", "drop_mat": ["^material_2$"], "mat": {"^material$": {"rough": 0.75}, "_[01]$": EYES}},
    "fighters/kira_killer_queen": {"src": C % "killer_queen", "mat": {"body": {"rough": 0.5}, "eye": EYES}},
    "fighters/cruelty": {"src": C % "cruelty", "drop": ["^Gun"], "mat": {"^Material": {"rough": 0.45}, "glasses": {"rough": 0.15, "alpha": "OPAQUE"}}},
    "fighters/flandre": {"src": C % "flandre", "decimate": 0.68,
                         "mat": {"^Body": SKIN, "Cloth": CLOTH, "Hair": HAIR, "Shoes": {"rough": 0.35}, "Crystal": {"rough": 0.15}}},
    "fighters/freddy_fazbear": {"src": C % "freddy", "drop": ["^Mic"],
                                "mat": {"FHead|FTorso|FBody|FOther": {"rough": 0.85}, "FSkeleton": {"rough": 0.4, "metal": 0.8}}},
    "fighters/koishi": {"src": C % "koishi", "drop_mat": ["^bra$"],
                        "mat": {"skin": SKIN, "hair": HAIR, "eye|pupil|highlight|teeth": EYES, "clothes|hat|skirt|collar|ruffles|Thigh": CLOTH}},
    "fighters/marisa_bot": {"src": C % "robowitch", "drop": ["^Hakkero"], "mat": {}},
    "fighters/suika": {"src": C % "suika", "drop": ["^Gourd"], "scale": 1.5 / 1.55},
    "fighters/surfer": {"src": C % "surfer", "drop": ["^Gun"], "mat": {"^ct_urban$": {"metal": 1.0}, "glass": {"metal": 0.0, "rough": 0.1}}},
    "fighters/trickshot": {"src": C % "trickshot", "drop": ["^Gun"], "mat": {".": {"rough": 0.9}}},
    "fighters/rat_chef": {"src": C % "rat_chef", "drop": ["^Pan"], "decimate": 0.42,
                          "mat": {"skin": SKIN, "shoe": {"rough": 0.4}, "sclera|iris|lens": {"rough": 0.12}, "frame_silver": {"metal": 1.0, "rough": 0.3}}},
    "fighters/grand_dad_head": {"make": grand_dad, "skin": False, "mat": {".": {"rough": 0.6}}},
    "fighters/ae86": {"make": ae86, "skin": False, "split": wheel,
                      "mat": {"Material.001": {"name": "PaintWhite", "rough": 0.3}, "Material.002$": {"name": "PaintBlack", "rough": 0.35},
                              "Material.004|Material.020": {"name": "Tyre", "rough": 0.9}, "Material.003": {"name": "Rim", "metal": 0.8, "rough": 0.4},
                              "Material.011": {"name": "Glass", "rough": 0.08}}},
    "fighters/ae86_asgore": {"make": asgore, "mat": {"black": {"rough": 0.4}, "blonde|white": {"rough": 0.85}, "pants|pink": {"rough": 0.8}}},
    "npc/reimu": {"src": C % "reimu", "part_fix": reimu, "drop_mat": ["Cornea"], "mat": {"Shirt|Skirt|Sleeve|Dress": CLOTH, "skin": SKIN, "hair": {"rough": 0.55, "no_mr": True}, "eye": EYES}},
    "npc/gopnik": {"src": C % "gopnik", "drop": ["^Bottle"], "rest": gopnik},
    "npc/rat": {"src": P % "rc_rat", "skin": False, "mat": {"fur|light": {"rough": 0.9}, "eye": {"rough": 0.1}}},
    "npc/giant_rat": {"src": P % "rc_giant_rat", "skin": False, "scale": 4.0, "mat": {"gold": {"metal": 1.0, "rough": 0.3}, "fur|light": {"rough": 0.9}, "rat_eye": {"rough": 0.1}}},
    "npc/scp173": {"src": P % "scp173", "skin": False},
}
