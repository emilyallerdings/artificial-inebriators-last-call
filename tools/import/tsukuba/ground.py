"""Tsukuba Circuit: what drive.py needs to know of the track, in squares of 25 cm: how high the ground is, and what stands in the way.
  py tools/import/tsukuba/ground.py <folder for ground.npy, occ.npy and occ.png> "<track folder>"        about a minute"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kn5

OUT, SRC = sys.argv[1], sys.argv[2]
X0, Z0, X1, Z1, C = -320, -110, 330, 420, 0.25
W, H = int((X1 - X0) / C), int((Z1 - Z0) / C)
GROUND = ("1OFFTRACK", "1GRASS", "1grass", "1CARPET", "1ASPH", "1CURB", "1SAND", "1sand", "1pits", "1PIT", "GREEN")
SKIP = ("Visual", "groove", "bandeira", "arvores_SUB", "AC_", "1WALL_CONE")
SKIP_MAT = {"bridge_material", "trees", "Material_#1541", "BUSH__grass_tA_d", "bbgrass", "Material_#3615", "tex_horizon", "TireMarks", "Material_#3044", "Material_#2866"}


def squares(t):
    """Triangle t from above: which squares it may cover, which it does, and how high it is there."""
    a = t[:, [0, 2]]
    lo = np.maximum(np.floor((a.min(0) - [X0, Z0]) / C).astype(int), 0)
    hi = np.minimum(np.ceil((a.max(0) - [X0, Z0]) / C).astype(int), [W - 1, H - 1])
    e1, e2 = a[1] - a[0], a[2] - a[0]
    det = e1[0] * e2[1] - e1[1] * e2[0]
    if (hi < lo).any() or abs(det) < 1e-3:
        return None
    gx, gz = np.meshgrid(X0 + (np.arange(lo[0], hi[0] + 1) + .5) * C, Z0 + (np.arange(lo[1], hi[1] + 1) + .5) * C)
    dx, dz = gx - a[0, 0], gz - a[0, 1]
    u, v = (dx * e2[1] - dz * e2[0]) / det, (e1[0] * dz - e1[1] * dx) / det
    return slice(lo[1], hi[1] + 1), slice(lo[0], hi[0] + 1), (u >= -.001) & (v >= -.001) & (u + v <= 1.001), t[0, 1] + u * (t[1, 1] - t[0, 1]) + v * (t[2, 1] - t[0, 1])


ground, occ = np.full((H, W), -99., np.float32), np.zeros((H, W), np.int32)
parts = []
for part in ("tsukuba_circuit", "ogp_layout"):
    _, materials, meshes, _ = kn5.read("%s/%s.kn5" % (SRC, part))
    parts += [(m["name"], materials[m["mat"]]["name"], m["pos"][m["tri"]]) for m in meshes if m["seen"] and len(m["tri"])]
for name, _, tris in parts:
    if name.startswith(GROUND):
        for t in tris:
            s = squares(t)
            if s:
                g = ground[s[0], s[1]]
                k = s[2] & (s[3] > g) & (s[3] < 12)
                g[k] = s[3][k]
for number, (name, mat, tris) in enumerate(parts):
    if name.startswith(GROUND + SKIP) or mat in SKIP_MAT:
        continue
    k = (tris[:, :, 1].min(1) < 9) & (tris[:, :, 0].max(1) > X0) & (tris[:, :, 0].min(1) < X1) & (tris[:, :, 2].max(1) > Z0) & (tris[:, :, 2].min(1) < Z1)
    for t in tris[k]:   # Points all over it, 15 cm apart.
        n = int(min(200, max(np.linalg.norm(t[1] - t[0]), np.linalg.norm(t[2] - t[0]), np.linalg.norm(t[2] - t[1])) / .15)) + 2
        i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1))
        k2 = i + j <= n
        p = t[0] + (i[k2] / n)[:, None] * (t[1] - t[0]) + (j[k2] / n)[:, None] * (t[2] - t[0])
        ix, iz = ((p[:, 0] - X0) / C).astype(int), ((p[:, 2] - Z0) / C).astype(int)
        k3 = (ix >= 0) & (iz >= 0) & (ix < W) & (iz < H)
        ix, iz, y = ix[k3], iz[k3], p[k3, 1]
        high = y - ground[iz, ix]
        k4 = (high > .2) & (high < 2.6) & (ground[iz, ix] > -50)
        occ[iz[k4], ix[k4]] = number + 1
np.save(OUT + "/ground.npy", ground)
np.save(OUT + "/occ.npy", occ)
im = np.zeros((H, W, 3), np.uint8)
im[ground > -50] = np.stack([90 + 8 * np.clip(ground[ground > -50], -2, 10)] * 3, -1)
im[occ > 0] = (255, 60, 60)
Image.fromarray(im).save(OUT + "/occ.png")
