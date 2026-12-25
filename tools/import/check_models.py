"""Checks finished fighter models without Blender: skeleton, T-pose, facing, feet on the ground, size.
python check_models.py <glb> ..."""
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb  # noqa: E402

NEED = ["root", "DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-neck", "DEF-head"] + [
    "DEF-%s.%s" % (b, s) for b in ("shoulder", "upper_arm", "forearm", "hand", "thigh", "shin", "foot", "toe") for s in "LR"]
bad = 0
for path in sys.argv[1:]:
    c = glb.Glb(path)
    err = []
    pos, tris = [], 0
    for m in c.g["meshes"]:
        for q in m["primitives"]:
            pos.append(c.acc(q["attributes"]["POSITION"]))
            tris += c.g["accessors"][q["indices"]]["count"] // 3
            if "skins" in c.g and "WEIGHTS_0" in q["attributes"]:
                if abs(c.acc(q["attributes"]["WEIGHTS_0"]).sum(1) - 1).max() > 0.01:
                    err.append("weights do not add up to 1")
    pos = np.concatenate(pos)
    size = [max(glb.image_size(c.image(i)[1])) for i in range(len(c.g.get("textures", [])))]
    if c.g.get("animations"):
        err.append("has animations")
    if max(size, default=0) > 2048:
        err.append("texture %d px" % max(size))
    if "skins" in c.g:
        sk = c.g["skins"][0]
        names = [c.g["nodes"][j]["name"] for j in sk["joints"]]
        err += ["no " + n for n in NEED if n not in names]
        rest = np.linalg.inv(c.acc(sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
        J = dict(zip(names, rest[:, :3, 3]))
        # The bind pose must be what the nodes show.
        world = {}

        def walk(i, m):
            n = c.g["nodes"][i]
            t = np.eye(4)
            x, y, z, w = n.get("rotation", [0, 0, 0, 1])
            t[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
            t[:3, 3] = n.get("translation", [0, 0, 0])
            world[i] = m @ t
            for k in n.get("children", []):
                walk(k, world[i])
        for r in c.g["scenes"][0]["nodes"]:
            walk(r, np.eye(4))
        off = max(abs(world[j] - rest[k]).max() for k, j in enumerate(sk["joints"]))
        if off > 0.002:
            err.append("bind pose differs from the nodes by %.4f" % off)
        for s, sg in (("L", 1), ("R", -1)):
            for a, b in (("upper_arm", "forearm"), ("forearm", "hand")):
                d = J["DEF-%s.%s" % (b, s)] - J["DEF-%s.%s" % (a, s)]
                ang = np.degrees(np.arccos(np.clip(d[0] * sg / np.linalg.norm(d), -1, 1)))
                if ang > 8:
                    err.append("%s.%s is %.0f degrees off a T-pose" % (a, s, ang))
            if J["DEF-toe." + s][2] < J["DEF-foot." + s][2] + 0.02:
                err.append("toe.%s does not point to +Z" % s)
            d = J["DEF-upper_arm.L"] - J["DEF-upper_arm.R"]
        if abs(np.degrees(np.arctan2(d[2], d[0]))) > 4:
            err.append("shoulders turned %.0f degrees" % np.degrees(np.arctan2(d[2], d[0])))
        if abs(pos[:, 1].min()) > 0.02:
            err.append("feet at %.3f" % pos[:, 1].min())
    if tris > 42000:
        err.append("%d triangles" % tris)
    mb = os.path.getsize(path) / 1e6
    bad += bool(err)
    print("%-30s %5.2f m  %6d tris  %2d mats  tex %4s  %.1f MB  %s" % (os.path.basename(path), np.ptp(pos[:, 1]), tris, len(c.g["materials"]), max(size, default="-"), mb, "; ".join(err) or "ok"))
sys.exit(bad > 0)
