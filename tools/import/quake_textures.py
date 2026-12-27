"""Bakes the pictures of the ground breaking (assets/fx/quake): cracks, lit dust in 16 stages, thrown dirt.
Blender's Python will do: python quake_textures.py <out folder>. Everything is made here, nothing is downloaded."""
import sys, struct, zlib
import numpy as np

OUT = sys.argv[1]
rng = np.random.default_rng(7)


def png(name, a):
    a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w, c = a.shape
    raw = b"".join(b"\0" + a[y].tobytes() for y in range(h))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(f"{OUT}/{name}.png", "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- Cracks: r how deep, g how far the split has run when it gets here, b hairlines ---
def cracks(n=1024):
    deep = np.zeros((n, n)); far = np.ones((n, n)); hair = np.zeros((n, n))
    best = np.full((n, n), 9.0)

    def line(p, q, w0, w1, g0, g1, into):
        x0, x1 = sorted((p[0], q[0])); y0, y1 = sorted((p[1], q[1]))
        m = max(w0, w1) * 1.3 + 0.003
        X0, X1 = [int(np.clip((v * 0.5 + 0.5) * n, 0, n)) for v in (x0 - m, x1 + m)]
        Y0, Y1 = [int(np.clip((v * 0.5 + 0.5) * n, 0, n)) for v in (y0 - m, y1 + m)]
        if X1 <= X0 or Y1 <= Y0: return
        yy, xx = np.mgrid[Y0:Y1, X0:X1]
        xx = (xx + 0.5) / n * 2 - 1; yy = (yy + 0.5) / n * 2 - 1
        d = q - p; t = np.clip(((xx - p[0]) * d[0] + (yy - p[1]) * d[1]) / max(d @ d, 1e-9), 0, 1)
        dist = np.hypot(xx - p[0] - d[0] * t, yy - p[1] - d[1] * t) / np.maximum(w0 + (w1 - w0) * t, 0.0009)
        s = (slice(Y0, Y1), slice(X0, X1))
        into[s] = np.maximum(into[s], np.clip(1 - dist, 0, 1) ** 0.7 * min(1, 0.35 + max(w0, w1) * 45))
        near = dist < best[s]
        best[s] = np.where(near, dist, best[s])
        far[s] = np.where(near, g0 + (g1 - g0) * t, far[s])

    def grow(p, a, w, g, reach, level):
        home = a
        while g < reach and np.hypot(*p) < 0.99:
            step = rng.uniform(0.018, 0.05)
            a += rng.normal(0, 0.42); a = home + (a - home) * 0.72
            q = p + step * np.array([np.cos(a), np.sin(a)])
            keep = max(0, 1 - g / reach)
            w1 = w * (keep ** 0.7) * rng.uniform(0.55, 1.25)
            line(p, q, w * (min(1, keep + 0.05) ** 0.7), w1, g, g + step, hair if level > 1 else deep)
            p, g = q, g + step
            if rng.random() < (0.17 if level == 0 else 0.1) and level < 3:
                grow(p, a + rng.choice([-1, 1]) * rng.uniform(0.45, 1.0), w * 0.55, g, g + (reach - g) * rng.uniform(0.35, 0.85), level + 1)

    count = 13
    for i in range(count):
        a = 2 * np.pi * (i + rng.uniform(-0.32, 0.32)) / count
        r = rng.uniform(0.04, 0.2)
        grow(r * np.array([np.cos(a), np.sin(a)]), a, rng.uniform(0.013, 0.024), r, rng.uniform(0.72, 1.0), 0)
    for r in (0.3, 0.46, 0.63, 0.78): # Broken arcs between the long splits.
        for i in range(int(6 + r * 9)):
            a = rng.uniform(0, 2 * np.pi); p = r * np.array([np.cos(a), np.sin(a)])
            for k in range(rng.integers(4, 10)):
                a += rng.uniform(0.03, 0.06) / r; rr = r + rng.normal(0, 0.014)
                q = rr * np.array([np.cos(a), np.sin(a)])
                line(p, q, 0.007, 0.007, r, r, deep); p = q
    png("cracks", np.dstack([deep, np.clip(far, 0, 1), hair]))


# --- Dust: 16 stages of one cloud, and how much light reaches it from six sides (a: right, top, back; b: left, bottom, front) ---
def noise3(n, power, seed):
    r = np.random.default_rng(seed)
    k = np.fft.fftfreq(n) * n
    kx, ky, kz = np.meshgrid(k, k, np.fft.rfftfreq(n) * n, indexing="ij")
    s = np.sqrt(kx * kx + ky * ky + kz * kz); s[0, 0, 0] = 1
    f = np.fft.rfftn(r.normal(size=(n, n, n))) * s ** (-power) * (s > 1.5)
    v = np.fft.irfftn(f, s=(n, n, n)); v -= v.mean()
    return (v / v.std()).astype(np.float32)


def dust(cell=256, n=128):
    soft = noise3(n, 2.7, 1); fine = noise3(n, 2.05, 2)
    ax = (np.arange(n) + 0.5) / n * 2 - 1
    z, y, x = np.meshgrid(ax, ax, ax, indexing="ij") # y down, z towards the eye
    r = np.sqrt(x * x + y * y + z * z).astype(np.float32)
    A = np.zeros((cell * 4, cell * 4, 4)); B = np.zeros((cell * 4, cell * 4, 4))
    for f in range(16):
        t = f / 15
        s1 = np.roll(soft, (int(t * 14), int(t * 20)), (0, 1)); s2 = np.roll(fine, (int(t * 26), int(-t * 10)), (1, 2))
        size = 0.55 + 0.2 * t ** 0.5
        body = (size - r) * 4.6 + s1 * (0.62 + 0.3 * t) + s2 * (0.3 + 0.22 * t) - 1.35 * t ** 1.6
        den = np.clip(body, 0, 1.3) * smooth(0.98, 0.8, r) * (26 * (1 - 0.72 * t))
        d = den * (2 / n)
        def lit(axis, back):
            c = np.cumsum(d[::-1] if (back and axis == 0) else (np.flip(d, axis) if back else d), axis)
            c = np.flip(c, axis) if back else c
            return np.exp(-c * 0.42) * 0.78 + np.exp(-c * 0.1) * 0.22 # Light that bounced about in there reaches further.
        seen = np.flip(np.cumsum(np.flip(d, 0), 0), 0) - d
        w = np.exp(-seen) * (1 - np.exp(-d))
        al = w.sum(0); al_ = np.maximum(al, 1e-4)
        ch = [(lit(ax_, bk) * w).sum(0) / al_ for ax_, bk in ((2, True), (1, False), (0, False), (2, False), (1, True), (0, True))]
        iy, ix = divmod(f, 4)
        up = lambda im: np.clip(np.kron(im, np.ones((1, 1))), 0, 1)
        def big(im): # bilinear to the size of a cell
            g = (np.arange(cell) + 0.5) / cell * n - 0.5; i = np.clip(np.floor(g).astype(int), 0, n - 2); fr = np.clip(g - i, 0, 1)
            a = im[i] * (1 - fr)[:, None] + im[i + 1] * fr[:, None]
            return a[:, i] * (1 - fr) + a[:, i + 1] * fr
        sl = (slice(iy * cell, iy * cell + cell), slice(ix * cell, ix * cell + cell))
        for k in range(3):
            A[sl + (k,)] = big(ch[k]); B[sl + (k,)] = big(ch[k + 3])
        A[sl + (3,)] = big(al); B[sl + (3,)] = big(al)
    png("dust_a", A); png("dust_b", B[:, :, :3])


# --- Thrown dirt: four fans of clods and streaks, thick below, loose above. r shade, a cover ---
def spray(cell=512):
    out = np.zeros((cell * 2, cell * 2, 4)); out[..., 1] = 0.0
    for f in range(4):
        r = np.random.default_rng(40 + f)
        yy, xx = np.mgrid[0:cell, 0:cell]; xx = (xx + 0.5) / cell; yy = 1 - (yy + 0.5) / cell
        al = np.zeros((cell, cell)); sh = np.full((cell, cell), 0.5)
        for i in range(1500):
            up = r.beta(1.15, 2.0) * 0.9 + 0.03
            a = r.normal(0, 0.12 + 0.05 * up)
            cx = 0.5 + np.tan(a) * up * 1.05; cy = up
            size = r.uniform(0.0012, 0.0022 + 0.007 * r.random() ** 4) * (1.25 - up); long = r.uniform(1.5, 8) * (1.3 - up)
            if not 0.04 < cx < 0.96: continue
            sx, sy = np.sin(a), np.cos(a)
            m = size * long * 1.6 + 2 / cell # Only the bit of the picture it covers.
            X0, X1 = [int(np.clip(v * cell, 0, cell)) for v in (cx - m, cx + m)]
            Y0, Y1 = [int(np.clip((1 - v) * cell, 0, cell)) for v in (cy + m, cy - m)]
            q = (slice(Y0, Y1), slice(X0, X1))
            if X1 <= X0 or Y1 <= Y0: continue
            u = (xx[q] - cx) * sy - (yy[q] - cy) * sx; v = (xx[q] - cx) * sx + (yy[q] - cy) * sy
            wob = 1 + 0.35 * np.sin(np.arctan2(v, u) * 3 + i)
            c = np.clip((1 - np.hypot(u / size, v / (size * long)) * wob) * 3, 0, 1)
            sh[q] = sh[q] * (1 - c) + c * r.uniform(0.25, 1.0); al[q] = np.maximum(al[q], c)
        w = 0.035 + yy * 0.2
        haze = np.exp(-((xx - 0.5) / w) ** 2) * smooth(0.0, 0.06, yy) * smooth(0.75, 0.1, yy) * 0.85
        al = al * smooth(0, 0.03, yy)
        sh = np.where(al > haze, sh, 0.62); al = 1 - (1 - al) * (1 - haze)
        iy, ix = divmod(f, 2); s = (slice(iy * cell, iy * cell + cell), slice(ix * cell, ix * cell + cell))
        out[s + (0,)] = sh; out[s + (1,)] = sh; out[s + (2,)] = sh; out[s + (3,)] = al
    png("spray", out)


{"cracks": cracks, "dust": dust, "spray": spray}[sys.argv[2]]() if len(sys.argv) > 2 else [f() for f in (cracks, dust, spray)]
