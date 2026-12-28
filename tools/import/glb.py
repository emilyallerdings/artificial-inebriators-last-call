"""Small glTF binary reader and writer (numpy only) used by clean_models.py. Images are decoded and scaled with ffmpeg."""
import json
import re
import struct
import subprocess

import numpy as np

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def ff(args, data):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", "pipe:0"] + args + ["pipe:1"], input=data, capture_output=True)
    if r.returncode or not r.stdout:
        raise RuntimeError(r.stderr.decode())
    return r.stdout


def image_size(data):
    if data[:4] == b"\x89PNG":
        return struct.unpack(">II", data[16:24])
    i = 2
    while i < len(data):  # JPEG: walk to the frame header
        marker, n = data[i + 1], struct.unpack(">H", data[i + 2:i + 4])[0]
        if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
            h, w = struct.unpack(">HH", data[i + 5:i + 9])
            return w, h
        i += 2 + n


def pixels(data):
    w, h = image_size(data)
    raw = ff(["-f", "rawvideo", "-pix_fmt", "rgba"], data)
    return np.frombuffer(raw, np.uint8).reshape(h, w, 4)


class Glb:
    def __init__(self, path):
        b = open(path, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.g = json.loads(b[20:20 + n])
        self.bin = b[20 + n + 8:]
        self.cache = {}

    def acc(self, i):
        a = self.g["accessors"][i]
        dt, nc = CT[a["componentType"]], NC[a["type"]]
        if "bufferView" not in a:
            return np.zeros((a["count"], nc), dt)
        v = self.g["bufferViews"][a["bufferView"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        size = np.dtype(dt).itemsize * nc
        stride = v.get("byteStride", size)
        raw = np.frombuffer(self.bin, np.uint8, stride * (a["count"] - 1) + size, off)
        if stride != size:
            raw = np.lib.stride_tricks.as_strided(raw, (a["count"], size), (stride, 1)).copy()
        out = np.frombuffer(raw.tobytes(), dt).reshape(a["count"], nc)
        if a.get("normalized"):
            out = out.astype(np.float32) / np.iinfo(dt).max
        return out

    def image(self, texture):
        """(name, bytes) of a texture index."""
        im = self.g["images"][self.g["textures"][texture]["source"]]
        v = self.g["bufferViews"][im["bufferView"]]
        o = v.get("byteOffset", 0)
        return im.get("name", "image"), self.bin[o:o + v["byteLength"]]

    def px(self, texture):
        if texture not in self.cache:
            self.cache[texture] = pixels(self.image(texture)[1])
        return self.cache[texture]


class Writer:
    def __init__(self):
        self.g = {"asset": {"version": "2.0", "generator": "last-call tools/import"}, "scene": 0, "scenes": [{"nodes": []}],
                  "nodes": [], "meshes": [], "accessors": [], "bufferViews": [], "buffers": [{}]}
        self.bin = bytearray()
        self.images = {}

    def view(self, data, target=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)}
        if target:
            v["target"] = target
        self.bin += data
        self.g["bufferViews"].append(v)
        return len(self.g["bufferViews"]) - 1

    def acc(self, arr, kind, target=None, bounds=False):
        ct = {v: k for k, v in CT.items()}[arr.dtype.type]
        a = {"bufferView": self.view(arr.tobytes(), target), "componentType": ct, "count": len(arr), "type": kind}
        if bounds:
            a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        self.g["accessors"].append(a)
        return len(self.g["accessors"]) - 1

    def texture(self, name, data, limit, jpeg):
        """Adds an image at most `limit` pixels wide or high (once, however often it is asked for)."""
        key = (hash(data), limit)
        if key not in self.images:
            w, h = image_size(data)
            s = min(1.0, limit / max(w, h))
            size = ["-vf", "scale=%d:%d:flags=lanczos" % (max(1, round(w * s)), max(1, round(h * s)))] if s < 1 else []
            if jpeg and data[:4] == b"\x89PNG":
                data = ff(size + ["-pix_fmt", "yuvj444p", "-q:v", "2", "-frames:v", "1", "-c:v", "mjpeg", "-f", "image2pipe"], data)
            elif size:
                data = ff(size + ["-frames:v", "1", "-c:v", "png", "-f", "image2pipe"], data)
            mime = "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"
            self.g.setdefault("images", []).append({"name": name, "mimeType": mime, "bufferView": self.view(data)})
            self.g.setdefault("samplers", [{"magFilter": 9729, "minFilter": 9987}])
            self.g.setdefault("textures", []).append({"source": len(self.g["images"]) - 1, "sampler": 0})
            self.images[key] = len(self.g["textures"]) - 1
        return self.images[key]

    def primitive(self, p, material):
        """p: dict of pos, nor, uv, idx and optionally joints, weights."""
        at = {"POSITION": self.acc(p["pos"].astype(np.float32), "VEC3", 34962, True),
              "NORMAL": self.acc(p["nor"].astype(np.float32), "VEC3", 34962),
              "TEXCOORD_0": self.acc(p["uv"].astype(np.float32), "VEC2", 34962)}
        if "joints" in p:
            at["JOINTS_0"] = self.acc(p["joints"].astype(np.uint8 if p["joints"].max() < 256 else np.uint16), "VEC4", 34962)
            w = np.round(p["weights"] / np.maximum(p["weights"].sum(1, keepdims=True), 1e-9) * 255).astype(int)
            w[np.arange(len(w)), w.argmax(1)] += 255 - w.sum(1)
            at["WEIGHTS_0"] = self.acc(w.astype(np.uint8), "VEC4", 34962)
            self.g["accessors"][-1]["normalized"] = True
        it = np.uint16 if len(p["pos"]) < 65535 else np.uint32
        return {"attributes": at, "indices": self.acc(p["idx"].reshape(-1, 1).astype(it), "SCALAR", 34963), "material": material}

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.g["buffers"][0]["byteLength"] = len(self.bin)
        used = {e for m in self.g.get("materials", []) for e in m.get("extensions", {})}
        if used:
            self.g["extensionsUsed"] = sorted(used)
        j = json.dumps(self.g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(self.bin)))
            f.write(struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(self.bin), 0x004E4942) + self.bin)


def match(patterns, *names):
    return any(re.search(p, n) for p in patterns for n in names)


def components(pos, idx):
    """Labels the triangles of a mesh by connected piece (vertices in the same spot count as joined)."""
    _, weld = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    t = weld.reshape(-1)[idx]
    parent = np.arange(weld.max() + 1)
    while True:  # min-label propagation with pointer jumping
        m = parent[t].min(1)
        new = parent.copy()
        for k in range(3):
            np.minimum.at(new, parent[t[:, k]], m)
            np.minimum.at(new, t[:, k], m)
        new = new[new]
        if (new == parent).all():
            return parent[t[:, 0]]
        parent = new
