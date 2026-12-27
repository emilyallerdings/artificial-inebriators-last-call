"""Makes a gun out of a picture of it: every part is cut out along its outline, given a thickness and painted with the picture itself.
Used by make_parasonic.py and make_cerebral_bore.py. Places are pixels of the picture, made `big` times bigger. Muzzle along +Z, top +Y,
hand at the origin. Needs numpy and ffmpeg."""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Writer


def area(p):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1]))


def ears(p):
    """Cuts a polygon into triangles."""
    left, out = list(range(len(p))), []
    s = np.sign(area(p))

    def cr(a, b, c):
        return ((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) * s
    while len(left) > 3:
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            if cr(p[a], p[b], p[c]) <= 0:
                continue
            if any(cr(p[a], p[b], p[q]) >= 0 and cr(p[b], p[c], p[q]) >= 0 and cr(p[c], p[a], p[q]) >= 0 for q in left if q not in (a, b, c)):
                continue
            out.append((a, b, c))
            left.pop(i)
            break
        else:
            raise SystemExit("a polygon crosses itself")
    return out + [tuple(left)]


def inset(p, d):
    s = np.sign(area(p))
    out = []
    for i in range(len(p)):
        a, b, c = (np.array(p[(i + k) % len(p)], float) for k in (-1, 0, 1))
        u, v = (b - a) / np.linalg.norm(b - a), (c - b) / np.linalg.norm(c - b)
        n1, n2 = np.array([-u[1], u[0]]) * s, np.array([-v[1], v[0]]) * s
        m = (n1 + n2) / max(1 + n1 @ n2, 0.4)
        out.append(tuple(b + m * d))
    return out


class Gun:
    def __init__(self, size, skin, metres, hand, ahead=1):
        """size: of the enlarged picture. skin: of the finished one. metres: per pixel. ahead: 1 if the muzzle is on the right, -1 left."""
        self.size, self.skin, self.k, self.hand, self.ahead = size, skin, metres, hand, ahead
        self.pos, self.nor, self.uv, self.idx = [], [], [], []

    def at(self, p, x=0.0):
        return np.array([x, self.hand[1] - p[1], (p[0] - self.hand[0]) * self.ahead]) * self.k

    def tri(self, q, t, m=(None,) * 3):
        n = np.cross(q[1] - q[0], q[2] - q[0])
        l = np.linalg.norm(n)
        if l < 1e-12:
            return
        for p, u, v in zip(q, t, m):
            self.idx.append(len(self.pos))
            self.pos.append(p)
            self.uv.append((u[0] / self.size[0], u[1] / self.size[1]))
            self.nor.append(n / l if v is None else v)

    def quad(self, q, t, out, m=None):
        """out: roughly the way it faces. m: normals, for round parts."""
        m = m or [None] * 4
        if np.cross(q[1] - q[0], q[2] - q[0]) @ out + np.cross(q[2] - q[0], q[3] - q[0]) @ out < 0:
            q, t, m = q[::-1], t[::-1], m[::-1]
        for f in ((0, 1, 2), (0, 2, 3)):
            self.tri([q[i] for i in f], [t[i] for i in f], [m[i] for i in f])

    def slab(self, p, half, d=11):
        """A flat part with broken edges. half: half its thickness."""
        p = [tuple(map(float, q)) for q in p]
        small, deep = inset(p, d), inset(p, d + 5)  # deep: where the edges take their colour from
        for x in (1, -1):
            for f in ears(small):
                q, t = [self.at(small[i], x * half) for i in f], [small[i] for i in f]
                if (np.cross(q[1] - q[0], q[2] - q[0])[0] > 0) != (x > 0):
                    q, t = q[::-1], t[::-1]
                self.tri(q, t)
        for i in range(len(p)):
            j = (i + 1) % len(p)
            out = self.at(p[i]) + self.at(p[j]) - self.at(small[i]) - self.at(small[j])
            rows = [(small, half), (p, half - d), (p, d - half), (small, -half)]
            for (ra, xa), (rb, xb) in zip(rows, rows[1:]):
                self.quad([self.at(ra[i], xa), self.at(ra[j], xa), self.at(rb[j], xb), self.at(rb[i], xb)], [deep[i], deep[j], deep[j], deep[i]],
                          out + np.array([(xa + xb) * self.k, 0, 0]))

    def strip(self, path, half, wide, d=4):
        for a, b in zip(path, path[1:]):
            a, b = np.array(a, float), np.array(b, float)
            u = (b - a) / np.linalg.norm(b - a)
            v = np.array([-u[1], u[0]]) * wide
            a, b = a - u * 6, b + u * 6
            self.slab([tuple(a + v), tuple(b + v), tuple(b - v), tuple(a - v)], half, d)

    def round(self, rows, flat=1.0, sides=20, rim=9):
        """A round part along the gun. rows: (x, top, bottom). flat: how wide it is for its height."""
        ring = [(np.cos(k), np.sin(k)) for k in np.linspace(0, 2 * np.pi, sides + 1)]
        ring[-1] = ring[0]

        def pt(row, c, s):
            mid, r = (row[1] + row[2]) / 2, (row[2] - row[1]) / 2
            return self.at((row[0], mid - s * r), c * r * flat), (row[0], mid - s * max(r - rim, 0)), np.array([c / flat, s, 0]) / np.hypot(c / flat, s)
        for a, b in zip(rows, rows[1:]):
            for u, v in zip(ring, ring[1:]):
                e = [pt(a, *u), pt(b, *u), pt(b, *v), pt(a, *v)]
                self.quad([x[0] for x in e], [x[1] for x in e], e[0][2] + e[3][2], [x[2] for x in e])

    def cap(self, x, cy, r, front, t, flat=1.0, sides=20):
        """Closes a round part; t: the one place its colour comes from."""
        ring = [(np.cos(k), np.sin(k)) for k in np.linspace(0, 2 * np.pi, sides + 1)]
        for (c0, s0), (c1, s1) in zip(ring, ring[1:]):
            q = [self.at((x, cy)), self.at((x, cy - s0 * r), c0 * r * flat), self.at((x, cy - s1 * r), c1 * r * flat)]
            if (np.cross(q[1] - q[0], q[2] - q[0])[2] > 0) != front:
                q = [q[0], q[2], q[1]]
            self.tri(q, [t] * 3)

    def grid(self):
        y, x = np.mgrid[0:self.skin[1], 0:self.skin[0]]
        return (x + .5) * self.size[0] / self.skin[0], (y + .5) * self.size[1] / self.skin[1]

    def inside(self, p, d=0):
        x, y = self.grid()
        p = [tuple(map(float, q)) for q in p]
        p = inset(p, d) if d else p
        m = np.zeros(x.shape, bool)
        for a, b in zip(p, p[1:] + p[:1]):
            hit = (a[1] > y) != (b[1] > y)
            with np.errstate(divide="ignore", invalid="ignore"):
                m ^= hit & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0])
        return m

    def save(self, src, dest, name, ok, gamma):
        """ok: which pixels belong to the gun. Its colours run out over the rest, so that no edge shows the wall behind it."""
        w, h = self.skin
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-vf", "scale=%d:%d:flags=lanczos,format=rgb24" % (w, h), "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
        fill, know = np.frombuffer(raw, np.uint8).reshape(h, w, 3).astype(float) * ok[..., None], ok.astype(float)
        for _ in range(60):
            s, k = np.zeros_like(fill), np.zeros_like(know)
            for step in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                s += np.roll(fill, step, (0, 1))
                k += np.roll(know, step, (0, 1))
            new = (know == 0) & (k > 0)
            fill[new] = s[new] / k[new][:, None]
            know[new] = 1
        fill[know == 0] = (30, 26, 28)
        fill = 255 * (fill / 255) ** gamma
        fill[-30:, -40:] = 4  # black, for holes
        png = subprocess.run(["ffmpeg", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (w, h), "-i", "-", "-c:v", "png", "-f", "image2pipe", "-"],
                             input=np.clip(fill, 0, 255).astype(np.uint8).tobytes(), capture_output=True, check=True).stdout
        out = Writer()
        out.g["materials"] = [{"name": name, "doubleSided": False, "pbrMetallicRoughness": {"baseColorTexture": {"index": out.texture("skin", png, 2048, False)}, "metallicFactor": 0.2, "roughnessFactor": 0.6}}]
        p = np.array(self.pos)
        out.g["meshes"].append({"name": name, "primitives": [out.primitive({"pos": p, "nor": np.array(self.nor), "uv": np.array(self.uv), "idx": np.array(self.idx)}, 0)]})
        out.g["nodes"].append({"name": name, "mesh": 0})
        out.g["scenes"][0]["nodes"] = [0]
        out.save(dest)
        print(name, len(p), "points from", p.min(0).round(3), "to", p.max(0).round(3))
