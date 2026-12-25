"""Extra materials and pieces for the fighters of this folder, on top of toonkit. Blender space: Z up, faces -Y, left = +X."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'toon'))
from toonkit import *
import toonkit as tk


def _near(self, P):
    """The rough far distance may only start beyond every melt radius used here (heads are modelled 1 unit tall, k up to .2)."""
    if not self.box or len(P) < 64: return self.f(P)
    out = np.maximum(np.maximum(self.lo - P, P - self.hi), 0); d = np.sqrt((out * out).sum(1)); m = d < .26
    if m.all(): return self.f(P)
    if m.any(): d[m] = self.f(P[m])
    return d
tk.F.__call__ = _near
_pose = tk.pose
def _shown(ob, rig_ob, name): a, o = _pose(ob, rig_ob, name); a.hide_render = o.hide_render = False; return a, o
tk.pose = _shown                                                                  # copies of a hidden model must be visible


def brick(cols=('#a4533a', '#8c4030', '#b8694a', '#6f3529'), mortar='#a79a88', row=.075, length=.165, centre=(0, 0), depth=.007, soot=None):
    """Brickwork laid round the Z axis. soot: field; near it the bricks are smoked black."""
    C, mo = np.array([rgb(c) for c in cols]), rgb(mortar)
    def lay(P):
        x, y = P[:, 0] - centre[0], P[:, 1] - centre[1]; R = np.maximum(np.hypot(x, y), .03); w = noise(P, 14, 5) - .5; v = P[:, 2] / row + w * .10; i = np.floor(v); n = np.maximum(np.round(2 * np.pi * np.median(R) / length), 5); u = np.arctan2(y, x) / (2 * np.pi) * n + .5 * (i % 2) + w * .06; j = np.floor(u)
        fu, fv = np.abs(u - j - .5) * length, np.abs(v - i - .5) * row; d = np.minimum(length * .5 - fu, row * .5 - fv); q = np.abs(np.sin(i * 127.1 + (j % n) * 311.7) * 43758.5) % 1
        return smooth(d, .003, .010), q
    def sh(P, N, ao, cu):
        m, q = lay(P); f = fbm(P, 45, 3, 2); c = C[(q * len(C)).astype(int) % len(C)] * (.82 + .36 * f)[:, None]; c = tk._lerp(np.repeat(mo[None], len(P), 0) * (.75 + .4 * f)[:, None], c, m)
        c = tk._lerp(c, np.minimum(c * 1.3 + .05, 1), np.clip(cu, 0, 1) * .5)
        if soot is not None: c = tk._lerp(c, c * .16, smooth(soot(P) + .05 * (f - .5), .10, .0))
        return tk._dirt(c, ao, .55), .88 - .10 * m * f, 0., None
    return Material(sh, lambda P, N: depth * lay(P)[0] + .0022 * fbm(P, 60, 3, 4))


def clay(col, crack='#4a221a', rough=.72, cracks=1.):
    """Fired clay: finger-smoothed, a few fine cracks, darker where sheltered."""
    c, d = rgb(col), rgb(crack); cr = lambda P: smooth(ridge(P + .02 * noise(P, 20, 9)[:, None], 9, 2, 12), .972, .992) * smooth(fbm(P, 5, 2, 4), .46, .60) * cracks
    def sh(P, N, ao, cu):
        n = fbm(P, 11, 3, 3); g = noise(P, 240, 2); C = c * (.80 + .34 * n + .07 * g)[:, None]; C = tk._lerp(C, np.minimum(C * 1.25 + .06, 1), np.clip(cu, 0, 1) * .55); C = tk._lerp(C, np.repeat(d[None], len(P), 0), cr(P) * .85)
        return tk._dirt(C, ao, .5), np.clip(rough + .2 * (n - .5), .2, 1), 0., None
    return Material(sh, lambda P, N: .0009 * fbm(P, 38, 2, 6) - .0022 * cr(P))


def bone(col='#dccfae', stain='#7a5a34', rough=.55, cracks=1.):
    """Old bone: stained in the hollows, pitted, hairline cracks."""
    c, d = rgb(col), rgb(stain); cr = lambda P: smooth(ridge(P, (13, 13, 9), 2, 15), .975, .993) * smooth(fbm(P, 6, 2, 3), .48, .6) * cracks
    def sh(P, N, ao, cu):
        n = fbm(P, 13, 3, 3); pit = smooth(noise(P, 170, 5), .74, .9); C = c * (.86 + .24 * n)[:, None]; C = tk._lerp(C, np.repeat(d[None], len(P), 0), np.clip((1 - ao) * .85 + .5 * (n - .6) - .25 * np.minimum(cu, 0), 0, .8)); C = tk._lerp(C, d * .45 + 0 * C, cr(P) * .8); C = C * (1 - .18 * pit)[:, None]
        return C, np.clip(rough + .22 * (n - .5) + .1 * pit, .2, 1), 0., None
    return Material(sh, lambda P, N: .0010 * fbm(P, 30, 3, 7) - .0016 * cr(P) - .0005 * smooth(noise(P, 170, 5), .74, .9))


def plaid(base, a, b, size=.045, **k):
    """Checked wool over a cloth weave."""
    m = cloth(base, 'twill', .005, **k); A_, B_ = rgb(a), rgb(b)
    def sh(P, N, ao, cu):
        C, r, me, g = m.shade(P, N, ao, cu); t = np.arctan2(P[:, 1], P[:, 0]) * .19; u = P[:, 0] if True else t; s = lambda x, w: smooth(np.abs((x / size) % 1 - .5), w + .02, w - .02)
        v = P[:, 1] + P[:, 2]; C = tk._lerp(C, C * .35 + A_ * .65, .55 * s(u, .17)); C = tk._lerp(C, C * .35 + A_ * .65, .55 * s(v, .17)); C = tk._lerp(C, C * .2 + B_ * .8, .7 * s(u + size * .5, .035)); return tk._lerp(C, C * .2 + B_ * .8, .7 * s(v + size * .5, .035)), r, me, g
    return Material(sh, m.height)


def sleeve(rig, s, rings, spots, amp=.008, cut=(0, 2), k=0, seed=3):
    """Arm of cloth between arm positions cut = (t0, t1), with tension folds."""
    px = lambda t: rig.sh[0] + (rig.elbow - rig.sh[0]) * t if t <= 1 else rig.elbow + (rig.wrist - rig.elbow) * (t - 1)
    f = arm(rig, s, rings, cap=.3); a, b = (s * px(0), rig.sh[1], rig.sh[2]), (s * px(2), rig.sh[1], rig.sh[2])
    f = Disp(f, limb_folds(a, b, spots, amp, .3, seed + (s > 0), (0, 0, -1))); return And(f, Half((s * px(cut[1]), 0, 0), (s, 0, 0)), Half((s * px(cut[0]), 0, 0), (-s, 0, 0)), k=.006)


def placed(parts, at, scale, turn=(0, 0, 0)):
    """Unit-space parts (head about 1 tall) to their place on the figure."""
    return [p.turn(*turn).scale(scale).move(*at) for p in parts]


def sheet(f, nu, nv, col, thick=.012, closed=False, bevel=0):
    """Cloth from f(u, v) -> Nx3 (u, v arrays 0..1), nu x nv points, real thickness and clean edges. closed: u wraps round."""
    u, v = np.meshgrid(np.linspace(0, 1, nu, endpoint=not closed), np.linspace(0, 1, nv)); P = A(f(u.ravel(), v.ravel())); G = P.reshape(nv, nu, 3)
    du = (np.roll(G, -1, 1) - np.roll(G, 1, 1)) if closed else np.gradient(G, axis=1); dv = np.gradient(G, axis=0); N = np.cross(du, dv).reshape(-1, 3); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    n = nu * nv; V = np.vstack([P + N * thick / 2, P - N * thick / 2]); F = []; w = nu if closed else nu - 1; I = lambda j, i: j * nu + i % nu
    for j in range(nv - 1):
        for i in range(w): q = (I(j, i), I(j, i + 1), I(j + 1, i + 1), I(j + 1, i)); F += [q, tuple(x + n for x in q[::-1])]
    for i in range(w): F += [(I(0, i + 1), I(0, i), I(0, i) + n, I(0, i + 1) + n), (I(nv - 1, i), I(nv - 1, i + 1), I(nv - 1, i + 1) + n, I(nv - 1, i) + n)]
    if not closed:
        for j in range(nv - 1): F += [(I(j, 0), I(j + 1, 0), I(j + 1, 0) + n, I(j, 0) + n), (I(j + 1, nu - 1), I(j, nu - 1), I(j, nu - 1) + n, I(j + 1, nu - 1) + n)]
    return Part(V, F, col, 50)


def ridged_horn(curve, radius, col, rings=60, n=14, ridge_=.07, count=17, flat=1.):
    """Horn along curve(t) with radius(t) and raised growth rings."""
    t = np.linspace(0, 1, rings * 2); C = A([curve(x) for x in t]); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); s = np.cross(T[0], (1., 0, 0)); s /= np.linalg.norm(s); V = []
    for i, x in enumerate(t):
        s = s - (s @ T[i]) * T[i]; s /= np.linalg.norm(s); b = np.cross(T[i], s); w = np.arange(n) * 2 * np.pi / n; r = radius(x) * (1 + ridge_ * (np.abs(np.sin(x ** .85 * count * np.pi)) ** .6 * 2 - 1) * (1 - x * .8)); V.append(C[i] + r * (np.cos(w)[:, None] * s + flat * np.sin(w)[:, None] * b))
    m = len(t); F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(m - 1) for j in range(n)] + [tuple(range(n))[::-1], tuple(range((m - 1) * n, m * n))]
    return Part(np.vstack(V), F, col, 75)


class Fighter(Model):
    """Model with parts that keep a material of their own: own[name] = (parts, colour, strength), e.g. Eye_Glow, so the game can dim or flare them."""
    def __init__(self, *a): super().__init__(*a); self.own = {}
    def build(self, res=2048):
        ob = super().build(res)
        for name, (parts, col, power) in self.own.items():
            m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; c = (*[float(x) for x in np.where(rgb(col) <= .04045, rgb(col) / 12.92, ((rgb(col) + .055) / 1.055) ** 2.4)], 1)
            b.inputs['Base Color'].default_value = c; b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = power; b.inputs['Roughness'].default_value = .3; ob.data.materials.append(m); k = len(ob.data.materials) - 1
            P = {tuple(np.round(v, 4)) for p in parts for v in p.v}; on = [tuple(np.round(A(v.co), 4)) in P for v in ob.data.vertices]
            for f in ob.data.polygons:
                if all(on[i] for i in f.vertices): f.material_index = k
        return ob


def bark(col='#6f5138', deep='#2a1c13', moss=.6, axis=2, size=1., rough=.86, amp=1.):
    """Bark in long plates with deep cracks; moss settles on what faces up. axis: the way the plates run."""
    c, d = rgb(col), rgb(deep); g1, g2 = rgb('#6f7f2c'), rgb('#3f5220'); fr = np.array([24., 24., 24.]) / size; fr[axis] = 5.5 / size
    def pl(P): w = P + .035 * size * np.stack([noise(P, 9 / size, 41 + i) - .5 for i in range(3)], 1); r = ridge(w, fr, 2, 12); return smooth(r, .93, .70), r
    mo = lambda P, N: moss * smooth(fbm(P, 7, 3, 9) + .34 * N[:, 2], .50, .72)
    def sh(P, N, ao, cu):
        k, r = pl(P); f = fbm(P, fr * 5, 2, 3); C = tk._lerp(np.repeat(d[None], len(P), 0), c * (.62 + .8 * f)[:, None], k); C = tk._lerp(C, C * .6 + .4 * np.array([.62, .55, .45]), np.clip(cu, 0, 1) * .5)
        q = np.clip(mo(P, N), 0, 1); n = noise(P, 260, 7); C = tk._lerp(C, g2 + (g1 - g2) * (.2 + .9 * n)[:, None], q); return tk._dirt(C, ao, .6), np.clip(rough + .1 * f, 0, 1), 0., None
    return Material(sh, lambda P, N: amp * (.0065 * size * pl(P)[0] + .002 * size * fbm(P, fr * 5, 2, 3)) + .0035 * mo(P, N) * noise(P, 240, 7))


def rings(col='#c79a62', dark='#7a4f2a', centre=(0, 0), size=.02):
    """Sawn end grain round the Z axis."""
    c, d = rgb(col), rgb(dark)
    def t(P): x, y = P[:, 0] - centre[0], P[:, 1] - centre[1]; a = np.arctan2(y, x); return .5 + .5 * np.sin((np.hypot(x, y) + .035 * fbm(np.stack([np.cos(a), np.sin(a), 0 * a], 1), 1.5, 2, 3)) / size * 6.283), smooth(np.abs(np.sin(a * 3.5 + noise(P, 9, 4))), .06, .0)
    def sh(P, N, ao, cu): r, k = t(P); C = tk._lerp(np.repeat(d[None], len(P), 0), c, np.clip(r * .8 + .2 * noise(P, 90, 2), 0, 1)); C = C * (1 - .6 * k)[:, None] * (.8 + .35 * fbm(P, 12, 2, 5))[:, None]; return tk._dirt(C, ao, .5), .75, 0., None
    return Material(sh, lambda P, N: .0014 * t(P)[0] - .004 * t(P)[1])


def wet(col, deep, rough=.38, grime=1.):
    """Oilskin: dark waxed cloth, creased, shiny where rubbed, salt along the creases."""
    c, d = rgb(col), rgb(deep); cr = lambda P: ridge(P + .02 * noise(P, 14, 6)[:, None], (22, 22, 15), 2, 8) ** 5
    def sh(P, N, ao, cu):
        n = fbm(P, 8, 3, 2); C = tk._lerp(np.repeat(d[None], len(P), 0), c, np.clip(.25 + .9 * n, 0, 1)); C = tk._lerp(C, C * .5 + .5 * np.array([.55, .66, .66]), np.clip(cu * .9, 0, 1) * .45); salt = smooth(cr(P), .55, .95) * smooth(fbm(P, 5, 2, 7), .5, .65) * grime
        C = tk._lerp(C, np.array([.62, .70, .68]) + 0 * C, salt * .35); return tk._dirt(C, ao, .6), np.clip(rough + .3 * (n - .5) + .3 * salt, .12, 1), 0., None
    return Material(sh, lambda P, N: .0022 * cr(P) + .0003 * noise(P, 260, 3))


def coat_tail(rig, top, hem, r0, r1, gap=.10, flare=.1, folds=9, amp=.09, y=0., tatter=.0, a0=0., seed=3):
    """f(u, v) for sheet(): skirt of a coat, open in front. r0, r1: (half width, half depth) at the top and the hem; gap: half opening at the hem in radians."""
    rr = np.random.default_rng(seed); ph = rr.uniform(0, 6.3, 6)
    def f(u, v):
        g = gap * v + a0; a = -np.pi / 2 + g + u * (2 * np.pi - 2 * g); k = v ** 1.2; w = 1 + amp * k * (np.sin(a * folds + .9 * np.sin(2 * a + ph[0]) + ph[1]) + .45 * np.sin(a * (folds + 5) + ph[2]))
        z = top + (hem - top) * v; t = smooth(v, .80, 1) * tatter * (np.sin(a * 19 + ph[3]) + .8 * np.sin(a * 33 + ph[4]) + .7 * np.sin(a * 7 + ph[5])); return np.stack([np.cos(a) * (r0[0] + (r1[0] - r0[0]) * v) * w, y + np.sin(a) * (r0[1] + (r1[1] - r0[1]) * v) * w, z + t], 1)
    return f
