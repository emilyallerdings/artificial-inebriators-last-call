"""Reads Assetto Corsa's track files (.kn5) and the line its computer drivers take (fast_lane.ai)."""
import struct
import numpy as np


def read(path):
    """-> textures {name: bytes}, materials [{name, shader, blend, scissor, props, tex}], meshes [{name, mat, pos, nrm, uv, tri, lit}], nodes {name: 4 x 4}"""
    b = open(path, "rb").read()
    p = 6

    def num():
        nonlocal p
        p += 4
        return struct.unpack_from("<I", b, p - 4)[0]

    def raw(n):
        nonlocal p
        p += n
        return b[p - n:p]

    def text():
        return raw(num()).decode("utf8", "replace")

    version = num()
    if version > 5:
        num()
    textures, materials, meshes, nodes = {}, [], [], {}
    for _ in range(num()):
        num()
        name = text()
        textures[name] = raw(num())
    for _ in range(num()):
        m = {"name": text(), "shader": text()}
        m["blend"], m["scissor"] = raw(2)
        num()
        m["props"] = {}
        for _ in range(num()):
            k = text()
            m["props"][k] = struct.unpack("<f", raw(4))[0]
            raw(36)
        m["tex"] = {}
        for _ in range(num()):
            k = text()
            num()
            m["tex"][k] = text()
        materials.append(m)

    def node(at):
        nonlocal p
        kind, name, children, on = num(), text(), num(), raw(1)[0]
        if kind == 1:
            at = np.frombuffer(raw(64), "<f4").reshape(4, 4) @ at
            nodes[name] = at
        else:
            assert kind == 2, (name, "has bones")
            raw(3)
            n = num()
            v = np.frombuffer(raw(n * 44), "<f4").reshape(n, 11)
            tri = np.frombuffer(raw(num() * 2), "<u2").reshape(-1, 3).astype(np.int64)
            mat = num()
            raw(4 + 8 + 16)
            seen = raw(1)[0]
            pos = np.c_[v[:, :3], np.ones(n)] @ at
            meshes.append({"name": name, "mat": mat, "pos": pos[:, :3], "nrm": v[:, 3:6] @ at[:3, :3], "uv": v[:, 6:8].copy(), "tri": tri, "seen": bool(seen and on)})
        for _ in range(children):
            node(at)

    node(np.eye(4))
    assert p == len(b), (p, len(b))
    return textures, materials, meshes, nodes


def lane(path):
    """-> n x 3, in the order it is driven"""
    b = open(path, "rb").read()
    version, n = struct.unpack_from("<2I", b)
    assert version == 7, version
    return np.array([struct.unpack_from("<3f", b, 16 + i * 20) for i in range(n)])
