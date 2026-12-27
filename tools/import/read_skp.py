"""Reads the shapes out of a SketchUp file (2021 and later) without SketchUp: parts(path) -> (list of parts, pictures and colours by material).
The file is a short header and a zip; model.dat in it is nested records: u16 tag, u32 length, content."""
import io
import re
import struct
import zipfile

import numpy as np


class Rec:
    def __init__(self, b, at, n):
        self.b, self.at, self.n = b, at, n

    def kids(self, tag):
        a, end = self.at, self.at + self.n
        while a + 6 <= end:
            t, n = struct.unpack_from("<HI", self.b, a)
            assert a + 6 + n <= end, "broken record"
            if t == tag:
                yield Rec(self.b, a + 6, n)
            a += 6 + n

    def get(self, *tags):
        r = self
        for t in tags:
            r = next(r.kids(t), None)
            if r is None:
                return None
        return r

    raw = property(lambda s: s.b[s.at:s.at + s.n])
    int = property(lambda s: int.from_bytes(s.raw, "little"))
    text = property(lambda s: s.raw.decode())
    doubles = property(lambda s: np.frombuffer(s.raw, "<f8"))


ID = (0x5dc, 0x5de)


def loop(face_loop, edges):
    out = []
    for use in face_loop.kids(0xfa0):
        a, b = edges[use.get(0xfa1).int]
        out.append(b if use.get(0xfa2).int else a)
    return out


def parts(path):
    data = open(path, "rb").read()
    z = zipfile.ZipFile(io.BytesIO(data[data.index(b"PK\x03\x04"):]))
    b = z.read("model.dat")
    top = Rec(b, 0, len(b)).get(0x1f4)
    names = {m.get(*ID).int: m.get(0x32cc).text for m in top.get(0x1f7, 0x30d4, 0x30d5).kids(0x32c8)}
    looks = {}
    for n in names.values():
        xml = z.read("materials/%s/material.xml" % n).decode()
        pic = re.search(r'path="\./([^"]+)"', xml)
        looks[n] = {"color": [int(re.search(r'color%s="(\d+)"' % c, xml)[1]) for c in ("Red", "Green", "Blue")], "picture": z.read("materials/%s/%s" % (n, pic[1])) if pic else None}
    out = []
    for d in top.get(0x1f9, 0x1770, 0x1771).kids(0x157c):
        g = d.get(0x1388)
        if g.get(0x138b) is None:
            continue
        verts = {v.get(*ID).int: v.get(0x9c5).doubles for v in g.get(0x1389).kids(0x9c4)}
        edges = {e.get(0x7d0, *ID).int: (e.get(0xbb9).int, e.get(0xbba).int) for e in g.get(0x138a).kids(0xbb8)}
        faces = []
        for f in g.get(0x138b).kids(0xdac):
            ids = loop(f.get(0xdae, 0x1194, 0x1195), edges)
            n = f.get(0xdad).doubles[:3]
            side = np.cross([0, 0, 1], n) if np.hypot(n[0], n[1]) > 1e-3 else np.array([1.0, 0, 0])  # the face's own flat axes
            side = side / np.linalg.norm(side)
            P = np.array([verts[i] for i in ids])
            uv = np.zeros((len(ids), 2))
            m = f.get(0x7d0, 0x5dc, 0x5dd, 0x36b1, 0x36b2, 0x2710, 0x2711, 0x2713)
            if m is not None and m.get(0x2714).int:
                q = np.column_stack([P @ side, P @ np.cross(n, side), np.ones(len(P))]) @ np.linalg.inv(m.get(0x2715).doubles.reshape(3, 3))
                uv = q[:, :2] / q[:, 2:]
            faces.append((ids, uv, names[f.get(0x7d0, 0x7d1).int], n))
        out.append({"name": d.get(0x157e).text, "verts": verts, "faces": faces})
    return out, looks
