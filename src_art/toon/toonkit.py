"""toonkit - model stylised-realistic fighters and weapons by script (Blender 5.3), with baked PBR textures.

Shapes are signed distance fields (SDF): describe a form with rings and blobs, melt or cut them, then `mesh()` makes polygons.
Materials are procedural (cloth, leather, skin, fur, metal ...) and are baked per texel to base colour, normal, roughness/metal/AO.
Normals come from the exact field, so folds, tendons and knuckles stay crisp on a light mesh. No outlines, no flat colours.

MODELLING SPACE is Blender's: metres, Z up, the fighter FACES -Y, his LEFT is +X. (Export turns this into +Z forward, Y up.)

    import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'toon'))
    from toonkit import *

    rig = Rig(hip_z=.9, spine=(1.0, 1.15, 1.3), neck=1.48, head=1.56, top=1.85, shoulder=(.21, .02, 1.42),
              elbow=.50, wrist=.76, hip_x=.11, knee_z=.5, ankle_z=.1, hand=1.3)      # T-pose joints, see Rig
    m = Model('bob', rig)
    body = U(torso([(0.85, .15, .11), (1.05, .13, .10), (1.35, .21, .13), (1.47, .09, .08)]),     # z, half width, half depth[, y][, power]
             *both(lambda s: arm(rig, s, [(0, .07, .07), (.5, .055, .06), (1, .045, .05), (1.4, .055, .055), (2, .033, .036)])),
             *both(lambda s: hand(rig, s)), Sym(Ball((.09, -.10, 1.36), (.09, .05, .06))), k=.03)
    b = m.add(mesh(body, skin('#c98d68'), h=.008, tris=8000))[-1]                               # automatic weights
    hands_detail(b, rig)                                                                        # nails, knuckle creases
    shirt = And(Off(body, .012), Below(1.45), Above(1.0))                                       # clothes: offset the body, cut it
    shirt = Disp(shirt, limb_folds((0, 0, 1.0), (0, 0, 1.4), [(.1, 0, 3, .02)], .008))          # real folds, in the geometry
    s = mesh(shirt, cloth('#7a2f2a', 'twill'), h=.007, tris=4000)
    s.paint(Ball((.1, -.15, 1.3), .03), leather('#4a2c1a'), raise_=.002)                        # crisp patch, slightly raised
    s.seam(Fn(lambda P: P[:, 0]), where=...) ; s.stitch(Fn(lambda P: P[:, 2] - 1.02), along='round')   # line where field = 0
    m.add(s); m.add(mesh(head, skin('#c98d68'), h=.004, tris=4000), weights='DEF-head', density=2.5)   # one bone, finer texels
    m.finish()          # writes assets/fighters/bob.glb and a preview picture (3-point lighting, poses, face close-ups)

Fields: Ball(c, r|(rx,ry,rz), rot) Box(c, half, round, rot) Cap(a, b, ra, rb) Loft(rings, side) Cyl(a, b, r, round) Torus(c, R, r, rot, squash)
  Poly(points2d, depth, at, rot) Above(z) Below(z) Half(point, normal) Fn(f)
Mixing: U(*fields, k=0) melts, Cut(a, *b, k=0), And(a, *b, k=0), Off(a, d) grows, Shell(a, t) hollow skin t thick outward,
  Many(list, k) = fast U for hundreds (hair), surf(field, o, d) finds the surface along a ray,
  Sym(a) mirrors +X to -X, X(a, at, scale, rot) places a field built round the origin, Disp(a, f) adds f(P) metres (negative = outward).
  Operators: a | b, a & b, a - b.   rot is always (x, y, z) degrees.
Loft rings: ((x,y,z), ra, rb[, power]): ra along `side` (default X), rb across. power 2 = ellipse, 3-4 = blocky. Rings are splined.
Materials (colours are '#rrggbb'): skin cloth(weave: twill canvas knit rib plain) denim leather metal wood fur hair stone rubber
  plastic glow eye_white iris. A bare '#rrggbb' = matte paint, '!#rrggbb' = glow. dataclass-like: see the functions.
Part: paint(field, material, raise_, soft) seam(field) stitch(field) detail(f) move turn scale mirrored bend; density = texel share.
Weights in add(): 'auto', a bone name (rigid), or a function(P, rig) -> {bone: array}. skirt(rig) gives weights for coat tails.
Anatomy for bare skin: muscles_arm(rig, s, mass), muscles_chest(...): fields to melt into the body with a small k.
Hard parts for weapons and props: box() cyl() lathe() extrude() tube() ball() give Parts directly, with bevels.
prop('name', [parts]) writes assets/weapons/name.glb (forward is -Y here, +Z in the game; origin is the grip).
Face kit (head about 1 unit tall, centre 0): eyes(), lids(), sockets(), brow(), ear(); X(field, at, scale) and part.scale().move().
Run:  bash /c/Games/last-call-swarm/heavy.sh timeout 170 blender.exe -b --factory-startup -P src_art/fighters_a/bob.py [-- quick]
  quick = 1024 textures while trying out, and no export; nopreview = export only. Final is 2048.
Pictures go to $TOON_OUT (or the temp folder toon_previews).
"""
import bpy, bmesh, math, os, sys, tempfile, time
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.environ.get('TOON_OUT') or os.path.join(tempfile.gettempdir(), 'toon_previews')
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
QUICK = 'quick' in ARGS
T0 = time.time()


def log(*a): print(f'[{time.time() - T0:5.1f}s]', *a, flush=True)
def A(v): return np.asarray(v, dtype=np.float64)


def rotm(rot):
    """3x3 numpy matrix of XYZ euler degrees."""
    return np.array((Matrix.Rotation(math.radians(rot[2]), 3, 'Z') @ Matrix.Rotation(math.radians(rot[1]), 3, 'Y')
                     @ Matrix.Rotation(math.radians(rot[0]), 3, 'X')))


def smooth(x, a, b):
    """0 at a, 1 at b, soft between (a may be larger than b)."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------------------------------------------------------- fields
class F:
    """A field: f(P Nx3) -> distance (negative inside); lo/hi: box round its inside."""
    def __init__(self, f, lo, hi):
        self.f, self.lo, self.hi = f, A(lo), A(hi); self.box = bool(np.all(np.isfinite(self.lo)) and np.all(np.isfinite(self.hi)))

    def __call__(self, P): return self.near(P, .06)

    def near(self, P, m):
        """The field, but further than m from its box only the distance to the box (much faster); fades over so blends stay smooth."""
        if not self.box or len(P) < 64: return self.f(P)
        out = np.maximum(np.maximum(self.lo - P, P - self.hi), 0); d = np.sqrt((out * out).sum(1)); i = d < m
        if not i.any(): return d
        q = self.f(P[i]); t = smooth(d[i], m * .5, m); d[i] = q * (1 - t) + d[i] * t; return d

    def __or__(s, o): return U(s, o)
    def __and__(s, o): return And(s, o)
    def __sub__(s, o): return Cut(s, o)


INF = np.array([np.inf] * 3)


def Fn(f, lo=-INF, hi=INF): return F(f, lo, hi)
def Above(z): return Half((0, 0, z), (0, 0, -1))
def Below(z): return Half((0, 0, z), (0, 0, 1))


def Half(p, n):
    """Everything behind the plane through p; n points out of the kept side."""
    p, n = A(p), A(n) / np.linalg.norm(n)
    return Fn(lambda P: (P - p) @ n)


def Ball(c, r, rot=(0, 0, 0)):
    c = A(c); r = A([r] * 3 if np.isscalar(r) else r); M = rotm(rot)
    def f(P):
        Q = (P - c) @ M
        a = np.sqrt(((Q / r) ** 2).sum(1)); b = np.sqrt(((Q / r ** 2) ** 2).sum(1))
        return np.where(a < 1e-6, -r.min(), a * (a - 1) / np.maximum(b, 1e-9))
    e = np.sqrt(((M * r) ** 2).sum(1))
    return F(f, c - e, c + e)


def Box(c, half, round=.01, rot=(0, 0, 0)):
    c, h, M = A(c), A(half), rotm(rot); round = min(round, h.min() * .98)
    def f(P):
        q = np.abs((P - c) @ M) - h + round
        return np.sqrt((np.maximum(q, 0) ** 2).sum(1)) + np.minimum(q.max(1), 0) - round
    e = np.abs(M) @ h
    return F(f, c - e, c + e)


def Cap(a, b, ra, rb=None):
    """Round-ended stick, tapering from ra to rb."""
    a, b = A(a), A(b); rb = ra if rb is None else rb; ab = b - a; L = max(ab @ ab, 1e-12)
    def f(P):
        t = np.clip((P - a) @ ab / L, 0, 1)
        return np.linalg.norm(P - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)
    r = max(ra, rb)
    return F(f, np.minimum(a, b) - r, np.maximum(a, b) + r)


def Cyl(a, b, r, round=.005, r2=None):
    """Flat-ended cylinder or cone (r2) with rounded rims."""
    a, b = A(a), A(b); ab = b - a; L = np.linalg.norm(ab); n = ab / L; r2 = r if r2 is None else r2
    def f(P):
        q = P - a; t = q @ n; rad = np.linalg.norm(q - t[:, None] * n, axis=1)
        R = r + (r2 - r) * np.clip(t / L, 0, 1)
        dx = rad - R + round; dy = np.abs(t - L / 2) - L / 2 + round
        return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - round
    m = max(r, r2)
    return F(f, np.minimum(a, b) - m, np.maximum(a, b) + m)


def Torus(c, R, r, rot=(0, 0, 0), squash=(1, 1, 1)):
    """Ring round the Z axis (before rot); squash scales it per axis."""
    c, M, s = A(c), rotm(rot), A(squash)
    def f(P):
        Q = (P - c) @ M / s
        return (np.hypot(np.hypot(Q[:, 0], Q[:, 1]) - R, Q[:, 2]) - r) * s.min()
    e = np.abs(M) @ (np.array([R + r, R + r, r]) * s)
    return F(f, c - e, c + e)


def poly2(pts):
    """Distance function of a 2D polygon, takes (N,2)."""
    V = A(pts)
    def f(q):
        d = np.full(len(q), np.inf); s = np.ones(len(q))
        for i in range(len(V)):
            a, b = V[i], V[i - 1]; e = b - a; w = q - a
            t = np.clip(w @ e / max(e @ e, 1e-12), 0, 1); bb = w - t[:, None] * e
            d = np.minimum(d, (bb * bb).sum(1))
            c1 = q[:, 1] >= a[1]; c2 = q[:, 1] < b[1]; c3 = e[0] * w[:, 1] > e[1] * w[:, 0]
            s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        return s * np.sqrt(d)
    return f


def _corners(lo, hi): return np.array([[a, b, c] for a in (lo[0], hi[0]) for b in (lo[1], hi[1]) for c in (lo[2], hi[2])])


def Poly(pts, depth, at=(0, 0, 0), rot=(0, 0, 0), round=0):
    """Outline drawn in X (side) and Z (up), extruded `depth` along Y (centred), then turned and placed."""
    g = poly2(pts); at, M = A(at), rotm(rot); V = A(pts)
    def f(P):
        Q = (P - at) @ M
        d = g(Q[:, [0, 2]]) + round; w = np.abs(Q[:, 1]) - depth / 2 + round
        return np.minimum(np.maximum(d, w), 0) + np.hypot(np.maximum(d, 0), np.maximum(w, 0)) - round
    C = _corners((V[:, 0].min(), -depth / 2, V[:, 1].min()), (V[:, 0].max(), depth / 2, V[:, 1].max())) @ M.T + at
    return F(f, C.min(0), C.max(0))


def spline(pts, sub=5):
    """Catmull-Rom through rows of any width."""
    p = A(pts)
    if len(p) < 3 or sub < 2: return p
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for i in range(len(p) - 1):
        a, b, c, d = q[i:i + 4]
        for t in np.linspace(0, 1, sub, endpoint=False):
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-1]])


def _hermite(x, y, q, flat=False):
    """Smooth curve through (x, y) with uneven steps, no wild overshoot."""
    d = np.diff(y) / np.diff(x); m = np.r_[d[0], (d[1:] * np.diff(x)[:-1] + d[:-1] * np.diff(x)[1:]) / (x[2:] - x[:-2]), d[-1]]
    if flat: m[0] = m[-1] = 0
    i = np.clip(np.searchsorted(x, q, 'right') - 1, 0, len(x) - 2); h = x[i + 1] - x[i]; t = (q - x[i]) / h
    return (2 * t ** 3 - 3 * t * t + 1) * y[i] + (t ** 3 - 2 * t * t + t) * h * m[i] + (3 * t * t - 2 * t ** 3) * y[i + 1] + (t ** 3 - t * t) * h * m[i + 1]


def Loft(rings, side=(1, 0, 0), cap=1., sub=4):
    """Limb of changing section along a splined axis. cap: how far the ends bulge (in radii), .1 = nearly flat."""
    R = A([(*r[0], r[1], r[2], r[3] if len(r) > 3 else 2.) for r in rings])
    R = spline(R, sub); R[:, 3:5] = np.maximum(R[:, 3:5], 5e-4); R[:, 5] = np.maximum(R[:, 5], 1.2)
    C, ra, rb, pw = R[:, :3], R[:, 3], R[:, 4], R[:, 5]
    T = np.gradient(C, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    S = A(side) - (T @ A(side))[:, None] * T; S /= np.maximum(np.linalg.norm(S, axis=1, keepdims=True), 1e-9)
    B = np.cross(T, S); a, e = C[:-1], C[1:] - C[:-1]; L = np.maximum((e * e).sum(1), 1e-12); n = len(a)
    TAB = np.concatenate([C, S, B, T, R[:, 3:6]], 1); round2 = bool(np.all(np.abs(pw - 2) < 1e-6))
    def f1(P):
        t = np.clip((P @ e.T - (a * e).sum(1)) / L, 0, 1); d = np.zeros_like(t)                 # nearest place on the axis
        for j in range(3): d += (P[:, j:j + 1] - a[:, j] - t * e[:, j]) ** 2
        idx = np.argmin(d, 1); tt = t[np.arange(len(P)), idx][:, None]; g = TAB[idx] * (1 - tt) + TAB[idx + 1] * tt; q = P - g[:, :3]
        u, v, w = np.abs((q * g[:, 3:6]).sum(1)), np.abs((q * g[:, 6:9]).sum(1)), np.abs((q * g[:, 9:12]).sum(1)); r1, r2, p = g[:, 12], g[:, 13], g[:, 14]
        mn = np.minimum(r1, r2); w = np.where((idx + tt[:, 0] > 1e-6) & (idx + tt[:, 0] < n - 1e-6), 0, w) / (cap * mn + 1e-6)
        rel = np.sqrt((u / r1) ** 2 + (v / r2) ** 2 + w * w) if round2 else ((u / r1) ** p + (v / r2) ** p + w ** p) ** (1 / p)
        return (rel - 1) * mn
    ch = A(rings[-1][0]) - A(rings[0][0]); L0 = np.linalg.norm(ch); ch = ch / max(L0, 1e-9); hs = (A([q[0] for q in rings]) - A(rings[0][0])) @ ch
    if len(rings) > 2 and L0 > 1e-6 and np.all(np.diff(hs) > .15 * L0 / len(rings)) and (T @ ch).min() > .55 and abs(A(side) @ ch) < .75:   # nearly straight: one smooth function of the height
        G = A([(*q[0], q[1], q[2], q[3] if len(q) > 3 else 2.) for q in rings]); hh = np.linspace(0, L0, 160); G = np.stack([_hermite(hs, G[:, i], hh, i > 2) for i in range(6)], 1); G[:, 3:5] = np.maximum(G[:, 3:5], 5e-4); G[:, 5] = np.maximum(G[:, 5], 1.2)
        s0 = A(side) - (A(side) @ ch) * ch; s0 /= np.linalg.norm(s0); b0 = np.cross(ch, s0); o = A(rings[0][0])
        def f1(P):
            z = (P - o) @ ch; zz = np.clip(z, 0, L0) * (159 / L0); i = np.minimum(zz.astype(int), 158); t = (zz - i)[:, None]; g = G[i] * (1 - t) + G[i + 1] * t
            q = P - g[:, :3]; u, v = np.abs(q @ s0), np.abs(q @ b0); w = np.maximum(np.maximum(-z, z - L0), 0); r1, r2, p = g[:, 3], g[:, 4], g[:, 5]; mn = np.minimum(r1, r2); w = w / (cap * mn + 1e-6)
            rel = np.sqrt((u / r1) ** 2 + (v / r2) ** 2 + w * w) if round2 else ((u / r1) ** p + (v / r2) ** p + w ** p) ** (1 / p)
            return (rel - 1) * mn
    f = lambda P: np.concatenate([f1(P[i:i + 60000]) for i in range(0, len(P), 60000)]) if len(P) else np.zeros(0)
    m = np.maximum(ra, rb)[:, None] * 1.02
    return F(f, (C - m).min(0), (C + m).max(0))


def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def U(*s, k=0.):
    """Union; k = melt radius in metres."""
    s = [x for x in s if x is not None]
    def f(P):
        m = .06 + 3 * k; d = s[0].near(P, m)
        for x in s[1:]: d = smin(d, x.near(P, m), k)
        return d
    return Fn(f, np.min([x.lo for x in s], 0) - k * .25, np.max([x.hi for x in s], 0) + k * .25)


def Many(fields, k=0., group=4):
    """Union of a lot of small fields (hair, fur, scales): same as U, but sorted into nested boxes, so it stays fast."""
    L = list(fields)
    if len(L) <= group: return U(*L, k=k)
    c = np.array([(a.lo + a.hi) / 2 for a in L]); o = np.argsort(c[:, int(np.argmax(np.ptp(c, 0)))]); h = len(L) // 2
    return U(Many([L[i] for i in o[:h]], k, group), Many([L[i] for i in o[h:]], k, group), k=k)


def surf(field, o, d, far=2.):
    """Where rays from o (Nx3 or 3) along d first meet the field: (points, normals). Rays that miss end at `far`."""
    o = np.atleast_2d(A(o)); d = np.broadcast_to(A(d), o.shape); d = d / np.linalg.norm(d, axis=1, keepdims=True); t = np.zeros(len(o))
    for _ in range(90): t = np.minimum(t + np.maximum(field.f(o + t[:, None] * d), 0) * .7, far)
    P = o + t[:, None] * d; e = 1e-3; N = np.stack([field.f(P + e * np.eye(3)[i]) - field.f(P - e * np.eye(3)[i]) for i in range(3)], 1); return P, N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def And(a, *b, k=0.):
    def f(P):
        m = .06 + 3 * k; d = a.near(P, m)
        for x in b: d = -smin(-d, -x.near(P, m), k)
        return d
    return Fn(f, np.max([a.lo] + [x.lo for x in b], 0), np.min([a.hi] + [x.hi for x in b], 0))


def Cut(a, *b, k=0.):
    def f(P):
        m = .06 + 3 * k; d = a.near(P, m)
        for x in b: d = -smin(-d, x.near(P, m), k)
        return d
    return Fn(f, a.lo, a.hi)


def Off(a, d): return Fn(lambda P: a.f(P) - d, a.lo - d, a.hi + d)
def Shell(a, t): return Fn(lambda P: (lambda d: np.maximum(d - t, -d))(a.f(P)), a.lo - t, a.hi + t)
def Disp(a, g, pad=.03): return Fn(lambda P: a.f(P) + g(P), a.lo - pad, a.hi + pad)


def Sym(a):
    """The field and its mirror image (+X side is the original)."""
    m = max(abs(a.lo[0]), abs(a.hi[0]))
    def f(P): return a.near(np.column_stack([np.abs(P[:, 0]), P[:, 1], P[:, 2]]), .35)
    return Fn(f, (-m, a.lo[1], a.lo[2]), (m, a.hi[1], a.hi[2]))


def Flip(a): return Fn(lambda P: a.f(P * [-1, 1, 1]), (-a.hi[0], a.lo[1], a.lo[2]), (-a.lo[0], a.hi[1], a.hi[2]))


def X(a, at=(0, 0, 0), scale=1., rot=(0, 0, 0)):
    at, M = A(at), rotm(rot); s = A([scale] * 3 if np.isscalar(scale) else scale)
    f = lambda P: a.f((P - at) @ M / s) * s.min()
    if not a.box: return Fn(f)
    C = _corners(a.lo, a.hi) * s @ M.T + at
    return Fn(f, C.min(0), C.max(0))


# ----------------------------------------------------------------------------------------------------------------- folds
def hem_folds(centre, n, amp, z0, z1, phase=0., seed=1):
    """For Disp: soft vertical folds round a skirt or coat, growing from height z0 to z1, unevenly spaced."""
    c = A(centre); r = np.random.default_rng(seed); w = r.uniform(.3, .8, 3); ph = r.uniform(0, 6.3, 3)
    def g(P):
        a = np.arctan2(P[:, 1] - c[1], P[:, 0] - c[0]); b = a * n + phase + w[0] * np.sin(2 * a + ph[0]) * 2 + w[1] * np.sin(3 * a + ph[1])
        s = np.sin(b); return -amp * (s - .35 * s * s + .2 * np.sin(2 * b + ph[2])) * smooth(P[:, 2], z0, z1)
    return g


def limb_folds(a, b, spots, amp=.006, reach=.35, seed=3, ref=(0, -1, 0)):
    """For Disp: tension folds across a limb or trunk from a to b.

    spots: (t along 0..1, angle in degrees round the limb where they gather [0 = front], how many, fold half width in metres)."""
    a, b = A(a), A(b); L = np.linalg.norm(b - a); n = (b - a) / L; u = A(ref) - (A(ref) @ n) * n; u /= np.linalg.norm(u); v = np.cross(n, u)
    r = np.random.default_rng(seed); K = []
    for t, ang, cnt, w in spots:
        for j in range(cnt):
            K.append((t * L + (j - (cnt - 1) / 2) * w * 2.5 + r.uniform(-.3, .3) * w, math.radians(ang + r.uniform(-28, 28)), w * r.uniform(.8, 1.2),
                      (1 if j % 2 else -1) * r.uniform(.25, .6), r.uniform(.65, 1.1), r.uniform(.8, 1.8)))
    def g(P):
        q = P - a; s = q @ n; x, y = q @ u, q @ v; R = np.hypot(x, y); ph = np.arctan2(y, x); d = np.zeros(len(P)); m = (R < reach) & (s > -.1) & (s < L + .1)
        if not m.any(): return d
        s, R, ph = s[m], R[m], ph[m]; e = np.zeros(len(s))
        for s0, p0, w, sl, am, sharp in K:
            dp = np.arctan2(np.sin(ph - p0), np.cos(ph - p0)); z = (s - s0 - sl * R * np.sin(dp) + .25 * R * dp * dp * np.sign(sl)) / w
            e -= am * amp * (np.exp(-z * z) - .45 * np.exp(-((z - 1.5) / .9) ** 2)) * np.maximum(np.cos(dp / 1.35), 0) ** sharp
        d[m] = e; return d
    return g


def add_folds(*g): return lambda P: sum(x(P) for x in g)


# ----------------------------------------------------------------------------------------------------------------- noise
_TAB = np.random.default_rng(7).random((32, 32, 32), dtype=np.float32)


_TURN = rotm((31, 47, 23)).astype(np.float32)


def noise(P, freq=1., seed=0):
    """Smooth value noise 0..1. freq in 1/m, a number or one per axis."""
    Q = np.asarray(P, np.float32); Q = Q @ _TURN if np.isscalar(freq) or np.ptp(freq) == 0 else Q
    Q = Q * np.asarray(freq, np.float32) + np.float32(seed * 7.31 + 1000); I = np.floor(Q); f = Q - I; f = f * f * (3 - 2 * f); I = I.astype(np.int32)
    i0, i1 = I & 31, (I + 1) & 31; x, y, z = f.T; T = _TAB
    a = T[i0[:, 0], i0[:, 1], i0[:, 2]] * (1 - x) + T[i1[:, 0], i0[:, 1], i0[:, 2]] * x; b = T[i0[:, 0], i1[:, 1], i0[:, 2]] * (1 - x) + T[i1[:, 0], i1[:, 1], i0[:, 2]] * x
    c = T[i0[:, 0], i0[:, 1], i1[:, 2]] * (1 - x) + T[i1[:, 0], i0[:, 1], i1[:, 2]] * x; d = T[i0[:, 0], i1[:, 1], i1[:, 2]] * (1 - x) + T[i1[:, 0], i1[:, 1], i1[:, 2]] * x
    return (a * (1 - y) + b * y) * (1 - z) + (c * (1 - y) + d * y) * z


def fbm(P, freq=1., octaves=3, seed=0, gain=.5):
    s, a, t = 0, 1., 0; fr = A([freq] * 3 if np.isscalar(freq) else freq)
    for i in range(octaves): s = s + a * noise(P, fr * 2.03 ** i, seed + i * 3); t += a; a *= gain
    return s / t


def ridge(P, freq, octaves=2, seed=0): return 1 - np.abs(2 * fbm(P, freq, octaves, seed) - 1)


def tri(P, N, g):
    """Lay a 2D pattern g(u, v) over a surface from three sides."""
    w = np.abs(N) ** 5; w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    return w[:, 0] * g(P[:, 1], P[:, 2]) + w[:, 1] * g(P[:, 0], P[:, 2]) + w[:, 2] * g(P[:, 0], P[:, 1])


# ------------------------------------------------------------------------------------------------------------- materials
def rgb(c): c = c.lstrip('!#'); return A([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def hexof(v): return '#' + ''.join('%02x' % int(round(255 * min(max(x, 0), 1))) for x in v)
def mix(a, b, t): return hexof(rgb(a) * (1 - t) + rgb(b) * t)


class Material:
    """shade(P, N, ao, curv) -> colour Nx3 (sRGB), roughness, metal, glow Nx3 or None;  height(P, N) -> metres or None."""
    def __init__(self, shade, height=None, local=False): self.shade, self.height, self.local = shade, height, local   # local: P is not scaled to metres


def _tone(c, v): return np.clip(c * v[:, None], 0, 1)
def _dirt(c, ao, k): return c * (1 - k * (1 - ao))[:, None]
def _lerp(a, b, t): t = np.asarray(t); return a + (b - a) * (t[:, None] if np.ndim(a) > 1 or np.ndim(b) == 1 else t)


def skin(col, rough=.55, pores=1., blotch=1., ruddy='#b0402c'):
    c, red = rgb(col), rgb(ruddy)
    def sh(P, N, ao, cu):
        n = fbm(P, 14, 3, 1); m = fbm(P, 60, 2, 5); C = _tone(c[None], .93 + .10 * n + .06 * m); C = _lerp(C, C * .35 + red * .65 * c.mean() * 1.5, np.clip((n - .52) * 1.3 * blotch + (1 - ao) * .30, 0, .45))
        C = C * (1 + np.clip(cu, -.6, .6) * .18)[:, None]; sp = noise(P, 130, 9); C = _tone(C, 1 - .10 * smooth(sp, .80, .92))
        return _dirt(C, ao, .35), rough + .14 * (m - .5) + .08 * (1 - ao), 0., None
    return Material(sh, lambda P, N: .00013 * pores * noise(P, 520, 2) + .00035 * pores * fbm(P, 70, 2, 4))


def cloth(col, weave='twill', size=.006, rough=.86, wrinkle=.0014, wear=.5, second=None, bump=1.):
    """weave: twill canvas knit rib plain; second: other thread colour; wrinkle: small crumples in metres; wear: pale worn edges."""
    c = rgb(col); c2 = rgb(second) if second else c * .72; w = 2 * math.pi / size
    pat = {'twill': lambda u, v: .5 + .5 * np.sin((u + v) * w * .75), 'canvas': lambda u, v: .5 + .25 * np.sin(u * w) + .25 * np.sin(v * w),
           'rib': lambda u, v: np.abs(np.sin(u * w * .5)) ** .6, 'knit': lambda u, v: np.abs(np.sin(u * w * .5)) ** .7 * (.7 + .3 * np.sin(v * w + 3 * np.abs(np.sin(u * w * .5)))),
           'plain': lambda u, v: np.full(len(u), .5)}[weave]
    def sh(P, N, ao, cu):
        t = tri(P, N, pat); n = fbm(P, 9, 3, 3); m = noise(P, 220, 4); C = _lerp(np.repeat(c2[None], len(P), 0), c, np.clip(.45 + .55 * t + .3 * (m - .5), 0, 1)); C = _tone(C, .86 + .28 * n)
        C = _lerp(C, C * .6 + .4 * np.array([.80, .76, .70]), np.clip(cu, 0, 1) * wear * .7 * (.4 + n)); C = C * (1 + np.clip(cu, -1, 0) * .25)[:, None]
        return _dirt(C, ao, .5), rough + .10 * (n - .5) - .04 * t, 0., None
    amp = {'knit': .0010, 'rib': .0012}.get(weave, .00032) * size / .006 * bump
    def h(P, N):
        r = tri(P, N, pat) * amp
        if wrinkle: Q = P + .03 * np.stack([noise(P, 12, 21), noise(P, 12, 22), noise(P, 12, 23)], 1); r = r + wrinkle * (ridge(Q, (26, 26, 17), 2, 11) ** 2)
        return r
    return Material(sh, h)


def denim(col='#3b4f73', **k): return cloth(col, 'twill', k.pop('size', .005), second=k.pop('second', mix(col, '#a9b6c9', .55)), wear=k.pop('wear', 1.), **k)


def leather(col, rough=.5, grain=1., wear=.8, size=1.):
    c = rgb(col)
    def sh(P, N, ao, cu):
        n = fbm(P, 11, 3, 8); g = ridge(P, 170 / size, 2, 2); C = _tone(c[None], .78 + .34 * n + .10 * g)
        wn = np.clip(cu * 1.6 + (n - .55), 0, 1) * wear; C = _lerp(C, C * .5 + .5 * np.array([.62, .47, .34]), wn * .6)
        return _dirt(C, ao, .55), np.clip(rough + .22 * (n - .5) + .12 * wn + .06 * g, .2, 1), 0., None
    return Material(sh, lambda P, N: grain * (.0005 * ridge(P, 170 / size, 2, 2) + .0011 * ridge(P, (38, 38, 24), 2, 6) ** 3))


def scratches(P):
    """0..1: short, nearly straight scratches in two directions, in patches."""
    a = smooth(ridge(P @ A(((.8, .6, 0), (-.6, .8, 0), (0, 0, 1))), (150, 8, 14), 1, 14), .955, .99) * smooth(noise(P, 38, 21), .58, .72); b = smooth(ridge(P @ A(((.6, 0, .8), (0, 1, 0), (-.8, 0, .6))), (10, 14, 170), 1, 15), .955, .99) * smooth(noise(P, 44, 22), .60, .74)
    return np.maximum(a, b)


def metal(col='#9a9da3', rough=.32, wear=.7, dirt=.6, brush=None, scratch=1.):
    """brush: axis 0..2 for brushed streaks."""
    c = rgb(col); fr = [260, 260, 260]
    if brush is not None: fr[brush] = 9
    def sh(P, N, ao, cu):
        n = fbm(P, 24, 3, 2); s = noise(P, fr, 3); sc = scratches(P) * scratch; C = _tone(c[None], .86 + .18 * n + .10 * (s - .5))
        C = _lerp(C, np.minimum(C * 1.35 + .10, 1), np.clip(cu * 1.5, 0, 1) * wear); C = C * (1 + .15 * sc)[:, None]; gr = np.clip((1 - ao) * 1.3 + (n - .62), 0, 1) * dirt
        return _lerp(C, C * .35, gr), np.clip(rough + .25 * (n - .5) + .10 * (s - .5) + .35 * gr - .10 * np.clip(cu, 0, 1), .08, 1), 1 - .5 * gr, None
    return Material(sh, lambda P, N: .00006 * noise(P, fr, 3) - .00012 * scratch * scratches(P))


def paint(col, rough=.45, chips=.5, under='#8a8a8c', under_metal=1.):
    """Painted or lacquered hard surface with worn edges."""
    c, u = rgb(col), rgb(under)
    def sh(P, N, ao, cu):
        n = fbm(P, 30, 3, 4); C = _dirt(_tone(c[None], .90 + .18 * fbm(P, 8, 2, 1)), ao, .5); w = smooth(cu * 1.4 + (n - .5) * 1.6, .75, .85) * chips
        return _lerp(C, u * .9, w), np.clip(rough + .18 * (n - .5), .1, 1), w * under_metal, None
    return Material(sh, lambda P, N: .00015 * noise(P, 90, 6))


def plastic(col, rough=.42):
    c = rgb(col)
    def sh(P, N, ao, cu):
        n = fbm(P, 20, 3, 2); return _dirt(_tone(c[None], .93 + .12 * n) * (1 + .12 * np.clip(cu, 0, 1))[:, None], ao, .4), rough + .16 * (n - .5), 0., None
    return Material(sh, lambda P, N: .00010 * noise(P, 420, 3))


def rubber(col='#26242a'): return plastic(col, .82)


def wood(col='#7a4a26', dark='#3d2212', axis=1, rough=.5, size=1.):
    """axis: direction of the grain (0 x, 1 y, 2 z)."""
    c, d = rgb(col), rgb(dark); fr = np.array([70., 70., 70.]) / size; fr[axis] = 5 / size
    ring = lambda P: .5 + .5 * np.sin(38 * fbm(P, fr * .32, 2, 3) + 3 * noise(P, fr, 5))
    def sh(P, N, ao, cu):
        r = ring(P); f = noise(P, fr * 4, 6); C = _lerp(np.repeat(d[None], len(P), 0), c, np.clip(.35 + .55 * r + .35 * (f - .5), 0, 1)); C = _tone(C, .86 + .26 * fbm(P, 9, 2, 1))
        return _dirt(_lerp(C, C * .5 + .5 * np.array([.78, .60, .40]), np.clip(cu, 0, 1) * .5), ao, .55), np.clip(rough + .18 * (f - .5) + .08 * r, .15, 1), 0., None
    return Material(sh, lambda P, N: .0004 * ring(P) + .0003 * noise(P, fr * 4, 6))


def stone(col='#8b8880', rough=.88, bump=1.):
    c = rgb(col)
    def sh(P, N, ao, cu):
        n = fbm(P, 16, 4, 2); s = noise(P, 210, 7); C = _tone(c[None], .70 + .5 * n + .16 * (s - .5)); C = _lerp(C, np.minimum(C * 1.25 + .05, 1), np.clip(cu, 0, 1) * .7)
        return _dirt(C, ao, .65), rough + .1 * (n - .5), 0., None
    return Material(sh, lambda P, N: bump * (.004 * fbm(P, 26, 3, 2) + .0008 * noise(P, 160, 8)))


def _strand(P, d, freq, stretch, seed):
    if isinstance(d, tuple) and callable(d[-1]):                    # two directions, mixed by a mask
        t = d[2](P); a, b = _strand(P, d[0], freq, stretch, seed), _strand(P, d[1], freq, stretch, seed); return tuple(x + (y - x) * t for x, y in zip(a, b))
    if hasattr(d, 'warp'): Q = d.warp(P, stretch)                    # winding hair: the function gives the stretched coordinates itself
    else: d = np.atleast_2d(A(d(P) if callable(d) else d)); d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); Q = P - (P * d).sum(1)[:, None] * d * (1 - 1 / stretch)
    Q = Q + .006 * np.stack([noise(P, 26, 31 + i) for i in range(3)], 1)
    return noise(Q, freq, seed), noise(Q, freq * .27, seed + 1)


def fur(col, tip=None, d=(0, .25, -1), rough=.82, length=1., freq=210):
    """d: the way the hairs lie, one direction, or (d1, d2, f) with f(P) = 0..1 mixing two (d may be a function P -> Nx3)."""
    c = rgb(col); t = rgb(tip) if tip else np.minimum(c * 1.55 + .03, 1)
    def sh(P, N, ao, cu):
        s, cl = _strand(P, d, freq, 14, 3); n = fbm(P, 7, 2, 5); C = _lerp(np.repeat(c[None] * .62, len(P), 0), t, np.clip(.62 * s + .55 * cl - .15 + .35 * (n - .5), 0, 1))
        return _dirt(C, ao, .55), np.clip(rough - .18 * s, .3, 1), 0., None
    def h(P, N): s, cl = _strand(P, d, freq, 14, 3); return length * (.0011 * s + .0042 * cl)
    return Material(sh, h)


def hair(col, tip=None, d=(0, .2, 1), rough=.72, freq=620):
    return fur(col, tip or hexof(np.minimum(rgb(col) * 1.6 + .04, 1)), d, rough + .1, .55, freq)


def glow(col, power=1., core=None):
    c = rgb(col); k = rgb(core) if core else np.minimum(c * .5 + .5, 1)
    def sh(P, N, ao, cu):
        n = fbm(P, 24, 2, 3); C = _lerp(np.repeat(c[None], len(P), 0), k, smooth(n, .45, .72)); return C, np.full(len(P), .4), 0., C * power * (.75 + .5 * n)[:, None]
    return Material(sh)


def plain(col, rough=.7):
    c = rgb(col)
    return Material(lambda P, N, ao, cu: (_dirt(_tone(c[None], .92 + .14 * fbm(P, 18, 3, 2)), ao, .45), rough + .12 * (noise(P, 60, 2) - .5), 0., None), lambda P, N: .00012 * noise(P, 170, 3))


def eye_white(col='#efe8dc'):
    c = rgb(col); return Material(lambda P, N, ao, cu: (_dirt(np.repeat(c[None], len(P), 0), ao, .55), np.full(len(P), .12), 0., None))


def iris(col, centre, axis, r):
    """Iris with fibres and a dark rim; centre/axis/r in the eye's own space."""
    c, o, d = rgb(col), A(centre), A(axis) / np.linalg.norm(axis); u = np.cross(d, (0, 0, 1)); u /= np.linalg.norm(u); v = np.cross(d, u)
    def sh(P, N, ao, cu):
        q = P - o; x, y = q @ u, q @ v; R = np.hypot(x, y) / r; a = np.arctan2(y, x); f = noise(np.stack([np.cos(a) * 9, np.sin(a) * 9, R * 1.5], 1), 1, 2)
        k = (.62 + .75 * f) * (1.25 - .55 * R) * (1 - .75 * smooth(R, .78, 1.)) * (1 + .5 * smooth(-y / r, -.1, .8)); return np.clip(c * k[:, None], 0, 1), np.full(len(P), .10), 0., None
    return Material(sh, local=True)


MATS, _seen = [], {}


def mat(m):
    """Material (or colour string) -> index."""
    if isinstance(m, (int, np.integer)): return int(m)
    k = m if isinstance(m, str) else id(m)
    if k not in _seen: MATS.append((glow(m) if m[0] == '!' else plain(m)) if isinstance(m, str) else m); _seen[k] = len(MATS) - 1
    return _seen[k]


# --------------------------------------------------------------------------------------------------------------- parts
class Part:
    """Polygons with a material per face. v: placed points, r: the same points where they were modelled (materials live there)."""
    def __init__(self, v, f, c, sharp=40, field=None):
        self.v, self.f = A(v).reshape(-1, 3), [tuple(int(i) for i in x) for x in f]; self.r = self.v.copy(); self.M = np.eye(3)
        self.c = [mat(c)] * len(self.f) if not isinstance(c, list) else [mat(x) for x in c]
        self.weights, self.sharp, self.field, self.layers, self.details, self.density = 'auto', sharp, field, [], [], 1.

    def copy(self):
        p = Part(self.v.copy(), self.f, list(self.c), self.sharp, self.field); p.r, p.M, p.weights, p.layers, p.details, p.density = self.r.copy(), self.M.copy(), self.weights, list(self.layers), list(self.details), self.density; return p

    def _map(self, M, t): self.v = self.v @ M.T + t; self.M = M @ self.M; return self
    def move(self, x=0, y=0, z=0): return self._map(np.eye(3), A((x, y, z)))
    def turn(self, x=0, y=0, z=0, about=(0, 0, 0)): M = rotm((x, y, z)); return self._map(M, A(about) - M @ A(about))
    def scale(self, s, about=(0, 0, 0)): return self._map(np.eye(3) * s, A(about) * (1 - s))

    def mirrored(self):
        p = self.copy()._map(np.diag([-1., 1, 1]), 0); p.f = [x[::-1] for x in p.f]
        if isinstance(p.weights, str): p.weights = p.weights.replace('.L', '.#').replace('.R', '.L').replace('.#', '.R')
        return p

    def bend(self, f):
        """Move points by any function(Nx3) -> Nx3."""
        self.v = f(self.v); self.field = None; return self

    def paint(self, field, material, raise_=0., soft=.0008):
        """Other material inside the field (in modelling space). raise_: metres the patch stands out; soft: edge blur in metres."""
        self.layers.append((field, mat(material), raise_, soft)); return self

    def detail(self, f):
        """Extra surface relief f(P) in metres (positive = out); goes to the normal map."""
        self.details.append(f); return self

    def seam(self, field, depth=.0022, width=.004, where=None, pucker=.0008):
        """Sewn groove along field = 0."""
        def f(P):
            d = field(P); m = 1. if where is None else smooth(where(P), .004, -.004)
            return m * (-depth * np.exp(-(d / width) ** 2) + pucker * noise(P, 95, 6) * np.exp(-(d / (width * 3.5)) ** 2))
        return self.detail(f)

    def stitch(self, field, material='#cdbf9a', along='round', where=None, pitch=.012, width=.0014, centre=(0, 0)):
        """Row of thread dashes along field = 0. along: 'round' (z axis), 'x', 'y', 'z'."""
        def f(P):
            s = np.arctan2(P[:, 1] - centre[1], P[:, 0] - centre[0]) * np.maximum(np.hypot(P[:, 0] - centre[0], P[:, 1] - centre[1]), .02) if along == 'round' else P[:, 'xyz'.index(along)]
            d = np.maximum(np.abs(field(P)) - width, (np.abs((s / pitch) % 1 - .5) - .34) * pitch)
            return d if where is None else np.maximum(d, where(P))
        return self.paint(Fn(f), material, .0009, .0005)

    def cull(self, field, margin=.004):
        """Throw away polygons hidden inside another field (skin under clothes)."""
        ins = field(self.v) < -margin; keep = [i for i, f in enumerate(self.f) if not all(ins[j] for j in f)]
        self.f = [self.f[i] for i in keep]; self.c = [self.c[i] for i in keep]; used = sorted({i for f in self.f for i in f}); m = {o: n for n, o in enumerate(used)}
        self.v, self.r = self.v[used], self.r[used]; self.f = [tuple(m[i] for i in f) for f in self.f]; return self


def mesh(field, col, h=.008, tris=None, lo=None, hi=None, sharp=180, density=1.):
    """Polygons of a field. h: grid size in metres (about .004 for heads, .007 for bodies); tris: wanted triangle count."""
    import openvdb
    lo = A(field.lo if lo is None else lo) - 3 * h; hi = A(field.hi if hi is None else hi) + 3 * h; S = 4
    assert np.all(np.isfinite(np.r_[lo, hi])), 'field has no bounds, give lo and hi'
    nc = np.ceil((hi - lo) / (S * h)).astype(int) + 1
    ax = [lo[i] + (np.arange(nc[i]) * S + (S - 1) / 2) * h for i in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3)
    d = np.concatenate([field(G[i:i + 200000]) for i in range(0, len(G), 200000)]).reshape(nc)
    V = np.repeat(np.repeat(np.repeat(d, S, 0), S, 1), S, 2).astype(np.float32)
    near = np.argwhere(np.abs(d) < S * h * 1.5); o = np.stack(np.meshgrid(*[np.arange(S)] * 3, indexing='ij'), -1).reshape(-1, 3)
    for i in range(0, len(near), 3000):
        I = (near[i:i + 3000, None] * S + o[None]).reshape(-1, 3); V[I[:, 0], I[:, 1], I[:, 2]] = field(lo + I * h)
    g = openvdb.FloatGrid(3.); g.copyFromArray(np.clip(V / h, -3, 3)); pts, q = g.convertToQuads(0.)
    if not len(pts): raise ValueError('empty mesh')
    pts = pts.astype(float) * h + lo; q = q.astype(int)
    a, b, c, e = (pts[q[:, i]] for i in range(4)); n = np.cross(c - a, e - b); m = (a + c) / 2; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    if np.mean(field(m + n * h) - field(m - n * h)) < 0: q = q[:, ::-1]
    me = bpy.data.meshes.new('t'); me.from_pydata(pts, [], q.tolist())
    if tris and len(q) * 2 > tris:
        ob = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(ob)
        md = ob.modifiers.new('d', 'DECIMATE'); md.ratio = tris / (len(q) * 2); md.use_collapse_triangulate = True
        me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bpy.data.objects.remove(ob); bpy.data.meshes.remove(me); me = me2
    p = Part([v.co[:] for v in me.vertices], [tuple(f.vertices) for f in me.polygons], col, sharp, field); p.density = density
    bpy.data.meshes.remove(me); log(f'mesh {len(p.f)} faces'); return p


# --------------------------------------------------------------------------------------------------- hard parts (props)
def _bmpart(bm, col, bevel, segs, sharp=35):
    if bevel:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .6]
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=segs, profile=.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.verts.index_update()
    p = Part([v.co[:] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], col, sharp); bm.free(); return p


def box(c, size, col, bevel=.003, rot=(0, 0, 0), segs=2, taper=(1, 1)):
    """Full size (x, y, z). taper scales the front (-Y) end in x and z."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if v.co.y < 0: v.co.x *= taper[0]; v.co.z *= taper[1]
    return _bmpart(bm, col, bevel, segs, 50).turn(*rot).move(*c)


def lathe(prof, col, a=(0, 0, 0), axis=(0, -1, 0), n=20, sharp=40):
    """Spin [(distance along axis, radius), ...] round an axis starting at a."""
    ax = A(axis) / np.linalg.norm(axis); s = np.cross(ax, (0, 0, 1) if abs(ax[2]) < .9 else (1, 0, 0)); s /= np.linalg.norm(s); t = np.cross(ax, s)
    bm = bmesh.new(); rings = []
    for d, r in prof:
        if r < 1e-6: rings.append([bm.verts.new(A(a) + ax * d)])
        else: rings.append([bm.verts.new(A(a) + ax * d + r * (s * math.cos(w) + t * math.sin(w))) for w in np.arange(n) * 2 * math.pi / n])
    for p, q in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n; f = list(dict.fromkeys([p[i % len(p)], p[j % len(p)], q[j % len(q)], q[i % len(q)]]))
            if len(f) > 2: bm.faces.new(f)
    for r in (rings[0], rings[-1]):
        if len(r) > 2: bm.faces.new(r)
    return _bmpart(bm, col, 0, 1, sharp)


def cyl(a, b, r, col, r2=None, bevel=.002, n=20):
    a, b = A(a), A(b); L = np.linalg.norm(b - a); r2 = r if r2 is None else r2; e = min(bevel, L / 3, r * .45, r2 * .45 + 1e-6)
    return lathe([(0, r - e), (e * .3, r - e * .3), (e, r), (L - e, r2), (L - e * .3, r2 - e * .3), (L, r2 - e)] if e > 1e-5 else [(0, r), (L, r2)], col, a, b - a, n, 50)


def extrude(pts, depth, col, at=(0, 0, 0), rot=(0, 0, 0), bevel=.003, segs=2, edge=None):
    """Outline seen from the side: points are (forward, up); thickness along X. For guns, blades, axe heads.
    edge: function (forward, up) -> thickness factor, to thin a blade towards its cutting edge."""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((-depth / 2, -p[0], p[1])) for p in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, verts=[v for v in r['geom'] if isinstance(v, bmesh.types.BMVert)], vec=(depth, 0, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .5], offset=bevel, segments=segs, profile=.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4], ngon_method='EAR_CLIP')
    if edge:
        for v in bm.verts: v.co.x *= edge(-v.co.y, v.co.z)
    return _bmpart(bm, col, 0, 1, 50).turn(*rot).move(*at)


def tube(pts, r, col, n=10, sub=4, r2=None):
    """Bent pipe or cable through points; r2: end radius."""
    C = spline(A(pts), sub); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); v, f = [], []; m = len(C)
    s = np.cross(T[0], (.13, .2, 1.)); s /= np.linalg.norm(s)
    for i in range(m):
        s = s - (s @ T[i]) * T[i]; s /= np.linalg.norm(s); t = np.cross(T[i], s); rr = r if r2 is None else r + (r2 - r) * i / (m - 1)
        v += [C[i] + rr * (s * math.cos(w) + t * math.sin(w)) for w in np.arange(n) * 2 * math.pi / n]
    for i in range(m - 1): f += [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for j in range(n)]
    return Part(v, f + [tuple(range(n))[::-1], tuple(range((m - 1) * n, m * n))], col, 60)


def ball(c, r, col, n=20, rot=(0, 0, 0)):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=max(n // 2 + 1, 5), radius=1)
    for v in bm.verts: v.co = Vector(A(v.co) * A([r] * 3 if np.isscalar(r) else r))
    return _bmpart(bm, col, 0, 1, 180).turn(*rot).move(*c)


# ------------------------------------------------------------------------------------------------------------------ rig
FINGERS = ('index', 'middle', 'ring', 'pinky')


class Rig:
    """T-pose joints in metres. J[bone] = where the bone starts, E[bone] = where it ends.

    shoulder = (x, y, z) of the upper arm joint; elbow, wrist = x distances; hand = size (1 = realistic, 1.2-1.6 stylised);
    foot = heel-to-ball length; arm_r / leg_r = limb thickness near the body (steers weights); curl = finger bend in the rest pose.
    """
    def __init__(self, hip_z=.92, spine=(1.02, 1.16, 1.30), neck=1.48, head=1.56, top=1.85, shoulder=(.21, .02, 1.42), elbow=.50, wrist=.77,
                 hip_x=.11, knee_z=.5, ankle_z=.1, hand=1.3, foot=.17, hip_y=0., arm_r=.08, leg_r=.1, neck_y=.0, head_y=-.01, curl=(10, 22, 20),
                 finger_len=1., spine_y=0., finger_fat=1.):
        J, E = {}, {}; self.J, self.E = J, E; self.parent = {}
        self.hand, self.arm_r, self.leg_r, self.foot, self.finger_fat = hand, arm_r, leg_r, foot, finger_fat; self.fingers = FINGERS
        self.sh, self.elbow, self.wrist, self.hip_x, self.knee_z, self.ankle_z, self.hip_z = A(shoulder), elbow, wrist, hip_x, knee_z, ankle_z, hip_z
        def bone(n, a, b, p): J[n], E[n], self.parent[n] = A(a), A(b), p
        y = spine_y
        bone('root', (0, 0, 0), (0, 0, .1), None)
        bone('DEF-hips', (0, 0, hip_z), (0, y, spine[0]), 'root')
        bone('DEF-spine.001', (0, y, spine[0]), (0, y, spine[1]), 'DEF-hips'); bone('DEF-spine.002', (0, y, spine[1]), (0, y, spine[2]), 'DEF-spine.001')
        bone('DEF-spine.003', (0, y, spine[2]), (0, neck_y, neck), 'DEF-spine.002')
        bone('DEF-neck', (0, neck_y, neck), (0, head_y, head), 'DEF-spine.003'); bone('DEF-head', (0, head_y, head), (0, head_y, top), 'DEF-neck')
        for s, S in ((1, '.L'), (-1, '.R')):
            m = lambda *v: (v[0] * s, v[1], v[2]); sx, sy, sz = shoulder
            bone('DEF-shoulder' + S, m(sx * .25, sy, sz - .02), m(sx, sy, sz), 'DEF-spine.003')
            bone('DEF-upper_arm' + S, m(sx, sy, sz), m(elbow, sy, sz), 'DEF-shoulder' + S)
            bone('DEF-forearm' + S, m(elbow, sy, sz), m(wrist, sy, sz), 'DEF-upper_arm' + S)
            h = hand; kx = wrist + .088 * h
            bone('DEF-hand' + S, m(wrist, sy, sz), m(kx, sy, sz), 'DEF-forearm' + S)
            for i, fn in enumerate(FINGERS):
                u = -1 + 2 * i / 3; p = np.array([kx - .010 * h * u * u - (.004 * h if i == 3 else 0), sy + u * .036 * finger_fat * h, sz + .003 * h]); a = 0; par = 'DEF-hand' + S
                L = {'index': .080, 'middle': .088, 'ring': .082, 'pinky': .064}[fn] * h * finger_len
                for j, (fr, c) in enumerate(zip((.42, .32, .26), curl)):
                    a += math.radians(c * (1 + .12 * i)); q = p + L * fr * np.array([math.cos(a), u * .10, -math.sin(a)])
                    b = f'DEF-f_{fn}.0{j + 1}' + S; bone(b, m(*p), m(*q), par); par = b; p = q
            p = np.array([wrist + .022 * h, sy - .034 * h * finger_fat, sz - .008 * h]); par = 'DEF-hand' + S
            for j, (L, d) in enumerate(((.044, (.62, -.72, -.3)), (.036, (.8, -.52, -.3)), (.03, (.93, -.28, -.25)))):
                q = p + L * h * finger_len * A(d) / np.linalg.norm(d); b = f'DEF-thumb.0{j + 1}' + S; bone(b, m(*p), m(*q), par); par = b; p = q
            hy = hip_y
            bone('DEF-thigh' + S, m(hip_x, hy, hip_z - .02), m(hip_x, hy - .01, knee_z), 'DEF-hips'); bone('DEF-shin' + S, m(hip_x, hy - .01, knee_z), m(hip_x, hy + .02, ankle_z), 'DEF-thigh' + S)
            bone('DEF-foot' + S, m(hip_x, hy + .02, ankle_z), m(hip_x, hy - foot * .75, .03), 'DEF-shin' + S)
            bone('DEF-toe' + S, m(hip_x, hy - foot * .75, .03), m(hip_x, hy - foot * 1.2, .03), 'DEF-foot' + S)

    def weights(self, P, soft=1.):
        """Automatic smooth weights from the joints alone: planes across the limbs, softly blended."""
        W = {}; J = self.J; x, y, z = P.T; n = len(P); rest = np.ones(n); ar, lr = self.arm_r * soft, self.leg_r * soft; sx, sy, sz = self.sh
        for s, S in ((1, '.L'), (-1, '.R')):                                      # arms
            X_ = x * s; line = np.hypot(y - sy, z - sz)
            a = smooth(X_, sx - ar * .75, sx + ar * .75) * (1 - smooth(line, ar * 1.5, ar * 2.4) * (1 - smooth(X_, sx + ar * 1.2, sx + ar * 2.5)))
            fore = smooth(X_, self.elbow - ar * .55, self.elbow + ar * .55); hw = .035 * self.hand; hnd = smooth(X_, self.wrist - hw, self.wrist + hw * .6)
            clav = smooth(X_, sx * .3, sx * .95) * smooth(z, sz - ar * 2., sz - ar * .2) * .7
            W['DEF-upper_arm' + S] = a * (1 - fore); W['DEF-forearm' + S] = a * fore * (1 - hnd); H = a * fore * hnd
            W['DEF-shoulder' + S] = rest * (1 - a) * clav; rest = rest * (1 - a) * (1 - clav); self._fingers(W, H, P, S)
        for s, S in ((1, '.L'), (-1, '.R')):                                      # legs
            X_ = x * s; hj = J['DEF-thigh' + S]
            th = smooth((hj[2] - lr * .15 - z) + .75 * (X_ - self.hip_x), -lr * .75, lr * .75) * smooth(X_, -.012, .03) * (z < sz - .2)
            sh = smooth(z, self.knee_z + lr * .6, self.knee_z - lr * .6); ft = smooth(z, self.ankle_z + .03, self.ankle_z - .02); b = J['DEF-toe' + S][1]; toe = smooth(y, b + .02, b - .03)
            W['DEF-thigh' + S] = rest * th * (1 - sh); W['DEF-shin' + S] = rest * th * sh * (1 - ft); W['DEF-foot' + S] = rest * th * sh * ft * (1 - toe); W['DEF-toe' + S] = rest * th * sh * ft * toe; rest = rest * (1 - th)
        ch = ['DEF-hips', 'DEF-spine.001', 'DEF-spine.002', 'DEF-spine.003', 'DEF-neck', 'DEF-head']
        for a, b in zip(ch, ch[1:]):
            j = J[b][2]; w = min(self.E[a][2] - J[a][2], self.E[b][2] - J[b][2]) * .5; t = smooth(z, j - w, j + w); W[a] = rest * (1 - t); rest = rest * t
        W['DEF-head'] = rest
        return W

    def _fingers(self, W, H, P, S):
        m = np.where(H > 0)[0]; W['DEF-hand' + S] = H.copy()
        if not len(m): return
        Q = P[m]; chains = [f'DEF-f_{f}' for f in self.fingers] + ['DEF-thumb']; D, T = [], []
        for c in chains:
            dd = np.full(len(Q), np.inf); tt = np.zeros(len(Q))
            for j in (1, 2, 3):
                a, b = self.J[f'{c}.0{j}{S}'], self.E[f'{c}.0{j}{S}']; e = b - a; t = (Q - a) @ e / (e @ e)
                d = np.linalg.norm(Q - a - np.clip(t, 0, 1)[:, None] * e, axis=1); k = d < dd; dd[k] = d[k]; tt[k] = (j - 1 + np.clip(t, -9 if j == 1 else 0, 1))[k]
            D.append(dd); T.append(tt)
        best = np.argmin(D, 0)
        for i, c in enumerate(chains):
            t = T[i]; f1 = smooth(t, -.12, .3) * (best == i); f2 = smooth(t, .78, 1.22); f3 = smooth(t, 1.78, 2.22); hw = H[m]
            for b, v in ((1, f1 * (1 - f2)), (2, f1 * f2 * (1 - f3)), (3, f1 * f2 * f3)):
                w = np.zeros(len(P)); w[m] = hw * v; W[f'{c}.0{b}{S}'] = w
            W['DEF-hand' + S][m] -= hw * f1


def skirt(rig, follow=.75, z0=None):
    """Weights for coat tails and skirts: hips on top, each side follows its thigh further down (and a little of the shin)."""
    z0 = rig.hip_z if z0 is None else z0
    def f(P, rig=rig):
        W = rig.weights(P); x, z = P[:, 0], P[:, 2]; low = smooth(z, z0 + .02, z0 - .22) * follow; l = smooth(x, -.09, .09); below = smooth(z, z0 + .06, z0 - .02)
        R = {b: w * (1 - below) for b, w in W.items()}; add = lambda b, w: R.__setitem__(b, R.get(b, 0) + w); kn = smooth(z, rig.knee_z + .1, rig.knee_z - .25) * .5
        add('DEF-hips', below * (1 - low))
        for S, q in (('.L', l), ('.R', 1 - l)): add('DEF-thigh' + S, below * low * q * (1 - kn)); add('DEF-shin' + S, below * low * q * kn)
        return R
    return f


# ----------------------------------------------------------------------------------------------------------- body builder
def both(f):
    """[f(+1), f(-1)]: build a piece for the left and the right."""
    return [f(1), f(-1)]


def torso(rings, x=0., cap=.5):
    """rings: (z, half width, half depth[, y offset[, power]]) bottom to top; power 2.4-3 gives a solid, blocky trunk."""
    return Loft([((x, r[3] if len(r) > 3 else 0, r[0]), r[1], r[2], r[4] if len(r) > 4 else 2.4) for r in rings], cap=cap)


def arm(rig, s, rings, cap=1.):
    """rings: (t, half depth, half height[, y offset[, z offset[, power]]]); t: 0 shoulder, 1 elbow, 2 wrist."""
    sx, sy, sz = rig.sh; R = []
    for r in rings:
        t = r[0]; r = list(r) + [0, 0, 2.2][len(r) - 3:]; px = sx + (rig.elbow - sx) * t if t <= 1 else rig.elbow + (rig.wrist - rig.elbow) * (t - 1)
        R.append(((s * px, sy + r[3], sz + r[4]), r[1], r[2], r[5]))
    return Loft(R, side=(0, 1, 0), cap=cap)


def leg(rig, s, rings, cap=1.):
    """rings: (t, half width, half depth[, x offset outward[, y offset[, power]]]); t: 0 hip, 1 knee, 2 ankle."""
    J = rig.J; a, b, c = J['DEF-thigh.L'], J['DEF-shin.L'], J['DEF-foot.L']; R = []
    for r in rings:
        t = r[0]; r = list(r) + [0, 0, 2.2][len(r) - 3:]; p = a + (b - a) * t if t <= 1 else b + (c - b) * (t - 1)
        R.append(((s * (p[0] + r[3]), p[1] + r[4], p[2]), r[1], r[2], r[5]))
    return Loft(R, cap=cap)


def muscles_arm(rig, s, r=.07, mass=1.):
    """Bare arm with real forms: deltoid, biceps, triceps, forearm. r = upper arm radius. Melt into the body with k = r * .3."""
    sx, sy, sz = rig.sh; e, w = rig.elbow, rig.wrist; U_, L_ = e - sx, w - e; q = lambda x, y, z: (s * x, sy + y * r, sz + z * r); B = lambda c, rr, rot=(0, 0, 0): Ball(c, A(rr) * r, (rot[0], rot[1] * s, rot[2] * s)); m = mass
    x = lambda t: sx + U_ * t; y = lambda t: e + L_ * t; ul, fl = U_ / r, L_ / r
    core = arm(rig, s, [(0, .80 * r, .85 * r), (.5, .70 * r, .72 * r), (1, .58 * r, .60 * r), (1.25, .66 * r, .62 * r), (1.6, .52 * r, .48 * r), (2, .42 * r, .36 * r, 0, 0, 2.5)])
    return U(core, U(B(q(x(.06), -.36, .18), (ul * .30, .62 * m, .78 * m), (0, 8, 14)), B(q(x(.07), .10, .42), (ul * .32, .60 * m, .70 * m), (0, 10, 0)), B(q(x(.06), .46, .14), (ul * .29, .58 * m, .74 * m), (0, 8, -14)), k=.10 * r),
             B(q(x(.60), -.42, .06), (ul * .30, .62 * m, .66 * m)),                                                     # biceps (arm turned: front)
             U(B(q(x(.50), .44, .12), (ul * .36, .52 * m, .60 * m)), B(q(x(.55), .34, -.34), (ul * .34, .50 * m, .50 * m)), k=.12 * r),       # triceps
             U(B(q(y(.26), -.36, .16), (fl * .36, .44 * m, .50 * m), (0, 3, 5)), B(q(y(.30), .22, .20), (fl * .36, .42 * m, .44 * m), (0, 4, -4)), B(q(y(.28), .02, -.28), (fl * .36, .54 * m, .40 * m)), k=.10 * r),
             B(q(e + .0, .42, .02), (.34, .30, .34)), k=.32 * r)


def muscles_chest(rig, w=.2, z=None, y=-.1, r=.1, sag=0., abs_z=None, abs_w=.05, abs_n=3, abs_r=.04, abs_y=-.1):
    """Pectorals (and, with abs_z = top height, a row of belly muscles). Melt in with a small k for definition."""
    z = rig.sh[2] - .09 if z is None else z
    P = [Sym(U(Ball((w * .50, y, z), (w * .56, r * .55, r * .92), (0, -10, 12)), Ball((w * .95, y + r * .45, z + r * .55), (w * .42, r * .45, r * .5), (0, -38, 20)), k=r * .5))]
    if abs_z:
        for i in range(abs_n): P.append(Sym(Ball((abs_w * .98, abs_y + .004 * i, abs_z - i * abs_r * 1.75), (abs_w * .92, abs_r * .55, abs_r * .92))))
    return P


def hand(rig, s, fat=1., k=.007, thick=1.):
    """Strong hand on the rig's finger joints (palm down): knuckles, tendons, thumb muscle, nails. See hands_detail for the skin."""
    S = '.L' if s > 0 else '.R'; h = rig.hand; J, E = rig.J, rig.E; ff = rig.finger_fat; w = J['DEF-hand' + S]; p, extra = [], []
    r0 = .0128 * h * fat * ff; mid = lambda t, dy=0, dz=0: (w[0] + s * t * h, w[1] + dy * h, w[2] + dz * h)
    palm = Loft([(mid(-.012), .026 * h * fat, .020 * h * thick, 2.3), (mid(.03), .038 * h * ff, .020 * h * thick, 2.7), (mid(.07), .047 * h * ff, .0175 * h * thick, 3), (mid(.090), .046 * h * ff, .013 * h * thick, 3)], side=(0, 1, 0), cap=.6)
    for f in FINGERS:
        q = [J[f'DEF-f_{f}.0{j}{S}'] for j in (1, 2, 3)] + [E[f'DEF-f_{f}.03{S}']]; r = r0 * (.84 if f == 'pinky' else 1); e = q[3] - q[2]; el = np.linalg.norm(e); e = e / el; up = np.cross(e, (0, s, 0)); up *= np.sign(up[2]); tip = q[3] - e * min(r * .8, el * .45)
        p.append(Loft([(q[0], r * 1.06, r * 1.04, 2.2), ((q[0] + q[1]) / 2, r * .98, r * .98, 2.3), (q[1], r * 1.08, r * 1.06, 2.2), ((q[1] + q[2]) / 2, r * .95, r * .93, 2.3), (q[2], r * 1.02, r * .97, 2.2), (tip, r * .90, r * .78, 2.2)], side=(0, 1, 0), sub=2))
        extra += [Ball(q[0] + A((0, 0, r * .42)), (r * 1.15, r * .85, r * .75)), Cap(A(mid(.025, (q[0][1] - w[1]) / h * .45, .013 * thick)), q[0] + A((0, 0, r * .55)), r * .32, r * .40)]
        p.append(Ball(tip + up * r * .56 + e * r * .10, A((r * .74, r * .66, r * .30)), (0, math.degrees(math.atan2(-e[2], e[0] * s)) * s, 0)))
    q = [J[f'DEF-thumb.0{j}{S}'] for j in (1, 2, 3)] + [E[f'DEF-thumb.03{S}']]; e = q[3] - q[2]; e /= np.linalg.norm(e)
    th = Loft([(q[0], r0 * 1.5, r0 * 1.4), (q[1], r0 * 1.20, r0 * 1.18), ((q[1] + q[2]) / 2, r0 * 1.06, r0 * 1.04), (q[2], r0 * 1.18, r0 * 1.10), (q[3] - e * r0 * .7, r0 * 1.0, r0 * .82)], side=(0, 1, 0), sub=2)
    web = U(Ball(mid(.034, -.030 * ff, -.010), (.030 * h, .019 * h, .017 * h), (0, 0, -35 * s)), Ball(mid(.036, .030 * ff, -.007), (.034 * h, .015 * h, .015 * h)), k=.004)
    fing = p[0]
    for x in p[1:]: fing = fing | x
    return U(U(palm, *extra, web, k=.010 * h), fing, th, k=k * h)


def hands_detail(part, rig, nail='#d9a58c', crease=1.):
    """Fingernails and knuckle/joint creases on a skin part that contains hand() fields."""
    h = rig.hand; r = .0128 * h * rig.finger_fat; ks = []
    for S, s in (('.L', 1), ('.R', -1)):
        for b in [f'DEF-f_{f}' for f in FINGERS] + ['DEF-thumb']:
            a, e = rig.J[f'{b}.03{S}'], rig.E[f'{b}.03{S}']; d = (e - a) / np.linalg.norm(e - a); up = np.cross(d, (0, s, 0)); up *= np.sign(up[2]); up /= np.linalg.norm(up); c = e - d * r * .72 + up * r * .75
            part.paint(Ball(c, A((r * .86, r * .62, r * .55)), (0, math.degrees(math.atan2(-d[2], d[0] * s)) * s, math.degrees(math.atan2(d[1], d[0] * s)) * s)), skin(nail, .32, .2, .2), .0008, .0006)
            for j in (2, 3) if 'f_' in b else (3,): p = rig.J[f'{b}.0{j}{S}']; q = rig.E[f'{b}.0{j}{S}'] - p; ks.append((p, q / np.linalg.norm(q)))
    def g(P):
        o = np.zeros(len(P)); m = np.where(np.abs(P[:, 0]) > rig.wrist + .06 * h)[0]
        if not len(m): return o
        Q = P[m]; z = np.zeros(len(Q))
        for p, n in ks:
            q = Q - p; near = (q * q).sum(1) < (r * 1.9) ** 2; t = (q[near] @ n) / r
            z[near] -= .0009 * crease * h * sum(np.exp(-((t - c) / .13) ** 2) for c in (-.42, 0, .42))
        o[m] = z; return o
    return part.detail(g)


def shoe(rig, s, length=.30, width=.055, height=.09, toe=1., sole=.024, turn=6, y=0., mat_=None, sole_mat=None, h=.005, tris=1500, extra=None, laces=True, cap_line=.72, welt=True):
    """Boot or shoe foot with welted sole, toe cap seam and laces: list of Parts, already placed. extra: field melted into the upper (local space, ankle at x=0)."""
    mat_ = mat_ or leather('#5a3420'); sole_mat = sole_mat or rubber(); a = rig.J['DEF-foot.L']; x = a[0]; back = a[1] + length * .30 + y; L, W, z = length, width, sole
    up = U(Loft([((0, back - L * .13, z + height * .42), W * .78, height * .60, 2.4), ((0, back - L * .38, z + height * .46), W * .80, height * .62, 2.3),
                 ((0, back - L * .66, z + height * .30), W * 1.00, height * .44 * toe, 2.4), ((0, back - L * .85, z + height * .25), W * .94, height * .42 * toe, 2.3)], cap=.9),
           Loft([((0, a[1], z + height * .4), W * .78, W * .98), ((0, a[1], a[2] + .03), W * .72, W * .82)], cap=.3), *([extra] if extra else []), k=.03)
    up = Cut(up, Below(z - .004)); up = Disp(up, limb_folds((0, back - L * .5, z + height), (0, back - L * .75, z + height * .4), [(.35, 0, 3, .007)], .0035, .12, 5, (0, -.2, 1)))
    def foot(P, g):                                              # footprint, grown by g
        t = [back - L * 1.0, back - L * .90, back - L * .70, back - L * .42, back - L * .12, back + .004]; wv = np.interp(P[:, 1], t, [W * .45, W * .92, W * 1.12, W * .84, W * .92, W * .62]) + g
        d1, d2 = np.abs(P[:, 0]) - wv, np.maximum(back - L - .006 - g - P[:, 1], P[:, 1] - back - .006 - g); return -smin(-d1, -d2, .03)
    slab = lambda g, z0, z1: Fn(lambda P: -smin(-foot(P, g), -(np.abs(P[:, 2] - (z0 + z1) / 2) - (z1 - z0) / 2), .004), (-W * 1.3 - g, back - L - .03, z0), (W * 1.3 + g, back + .03, z1)); r = []
    heel = Half((0, back - L * .30, 0), (0, -1, 0)); arch = Half((0, back - L * .36, 0), (0, 1, 0))
    under = U(And(slab(0, 0, z * .7), U(heel, arch)), slab(.004, z * .5, z + .006))
    u = mesh(up, mat_, h, tris, density=1.4); cy = back - L * cap_line; line = Fn(lambda P: P[:, 1] - cy + .35 * np.abs(P[:, 0]) ** 1.3)
    if cap_line: u.seam(line, .002, .0035); u.stitch(Fn(lambda P: line(P) + .006), along='x', pitch=.008); u.stitch(Fn(lambda P: line(P) - .006), along='x', pitch=.008)
    so = mesh(under, sole_mat, h, tris // 3, density=.8)
    if welt: so.stitch(Fn(lambda P: np.where(P[:, 2] > z + .003, foot(P, -.003) * 1., 9.)), along='y', pitch=.009)
    r = [u, so]
    if laces:
        for i in range(4):
            t = .40 + .065 * i; yy = back - L * t; zz = z + height * (1.04 - .15 * i); r.append(tube([(-W * .42, yy - .008, zz - .014), (-W * .1, yy, zz + .006), (W * .1, yy - .004, zz + .006), (W * .42, yy + .006, zz - .014)], .0034, cloth('#b9a98a', 'twill', .004, wrinkle=0), 6, 2))
    r = [p.turn(z=turn, about=(0, a[1], 0)).move(x=x) for p in r]
    return r if s > 0 else [p.mirrored() for p in r]


def barefoot(rig, s, length=.27, width=.05, height=.08, turn=8, ankle=.045, toes=5, k=.008, big=1.):
    """Field of a strong bare foot with toes, ankle bones, tendon; melt into the leg."""
    a = rig.J['DEF-foot.L']; back = a[1] + length * .30; L, W, H = length, width, height
    sole = Loft([((0, back - L * .12, H * .42), W * .70, H * .42, 2.4), ((0, back - L * .38, H * .50), W * .72, H * .50, 2.3), ((0, back - L * .62, H * .32), W * .98, H * .32, 2.5), ((0, back - L * .74, H * .24), W * .98, H * .24, 2.5)], cap=.7)
    neck = Loft([((0, a[1], H * .5), W * .70, W * .92), ((0, a[1], a[2] + .05), ankle, ankle * 1.08)], cap=.4); T = []; xs = np.linspace(-1, 1, toes) * W * .82
    bones = U(Ball((-W * .70, a[1] - .005, H * 1.02), .016), Ball((W * .72, a[1] + .004, H * .94), .015), Cap((0, back - L * .03, H * .5), (0, back - L * .06, a[2] + .07), .014, .012), *[Cap((xx * .35, back - L * .42, H * .93), (xx * .9, back - L * .70, H * .45), .005, .007) for xx in xs], k=.004)
    for i, xx in enumerate(xs):                                  # big toe inside
        r = min(W * (.36 if i == 0 else .235 - .014 * i) * (big if i == 0 else 1) * (5 / toes if i else 1), H * .33); tip = back - L * (.97 - .035 * i * 5 / toes)
        T.append(U(Loft([((xx * .95, back - L * .72, r * 1.25), r * .95, r * 1.0), ((xx, (back - L * .74 + tip) / 2, r * 1.28), r * .92, r * .92), ((xx * 1.0, tip + r, r * .95), r * 1.02, r * .92)], cap=1, sub=3), Ball((xx, tip + r * .75, r * 1.55), (r * .68, r * .66, r * .32), (12, 0, 0)), k=.002))
    t = T[0]
    for q in T[1:]: t = t | q
    f = And(U(U(sole, neck, k=.03), bones, t, k=k), Above(0.), k=.006); f = X(X(f, rot=(0, 0, turn)), at=(a[0], 0, 0))
    return f if s > 0 else Flip(f)


def strand(pts, r0, r1=.002, flat=.6, side=(1, 0, 0), sharp=2., belly=1.15):
    """Tapering lock of hair or tuft through points: thick at the root, pointed at the tip."""
    n = len(pts); R = []
    for i, p in enumerate(pts):
        t = i / (n - 1); r = r0 + (r1 - r0) * t ** 1.4; r *= belly if 0 < i < n - 1 else 1; R.append((p, r, r * flat, sharp))
    return Loft(R, side=side, sub=3)


# ------------------------------------------------------------------------------------------------------------- face kit
# Unit head space: the head is about 1 tall, centre at the origin, face towards -Y. Place everything with X(field, at, scale) or part.scale().move().
def eyes(at=(.17, -.36, .04), r=.10, iris_r=.048, pupil=.020, look=(0., 0.), white='#efe8dc', col='#4b7ba6', turn=4, density=4.):
    """Two wet eyeballs as Parts (unit space) with iris fibres, pupil and a dark rim. at: centre of the left one."""
    out = []; r3 = A([r] * 3 if np.isscalar(r) else r)
    for s in (1, -1):
        c = A((at[0] * s, at[1], at[2])); d = rotm((0, 0, turn * s)) @ A((look[0] / r3[1], -1, look[1] / r3[1])); d /= np.linalg.norm(d); p = ball(c, r3, eye_white(white), 24, (0, 0, turn * s)); p.r = p.v.copy(); p.M = np.eye(3)
        def cone(rad, d=d, c=c): return Fn(lambda P: np.where((P - c) @ d > 0, np.linalg.norm((P - c) - ((P - c) @ d)[:, None] * d, axis=1) - rad, 1.))
        p.paint(cone(iris_r * 1.08), mix(col, '#201510', .8), 0, .004); p.paint(cone(iris_r), iris(col, c, d, iris_r), 0, .004); p.paint(cone(pupil), '#0b0808', 0, .003); p.density = density; out.append(p)
    return out


def lids(at=(.17, -.36, .04), r=.10, upper=.35, lower=-.45, tilt=0., thick=.018, turn=4):
    """Eyelids round the eyeballs (melt into the head, cut eyeholes after). upper/lower: edge height as a share of r; tilt > 0 angry, < 0 sad (degrees)."""
    r = A([r] * 3 if np.isscalar(r) else r); big = Ball(at, r + thick, (0, 0, turn)); hole = Ball(at, r * .985, (0, 0, turn)); c = A(at); t = math.radians(tilt)
    n = A((-math.sin(t), 0, -math.cos(t))); up = Half(c + A((0, 0, r[2] * upper)), n); lo = Half(c + A((0, 0, r[2] * lower)), (0, 0, 1))
    return Sym(Cut(U(And(big, up, k=.012), And(big, lo, k=.012)), hole))


def sockets(at=(.17, -.36, .04), r=.10, turn=4): return Sym(Ball(at, A([r] * 3 if np.isscalar(r) else r) * .985, (0, 0, turn)))


def brow(inner, outer, thick=.035, depth=.035, arch=.03, taper=.45, n=7, seed=2):
    """Bushy eyebrow of overlapping tufts (left one; wrap in Sym) from the nose side to the temple."""
    a, b = A(inner), A(outer); r = np.random.default_rng(seed); T = []
    for i in range(n):
        t = i / (n - 1); c = a + (b - a) * t + A((0, 0, arch * 4 * t * (1 - t))); w = thick * (1 + (taper - 1) * t ** 2); d = (b - a) / np.linalg.norm(b - a); up = .8 - 1.1 * t + r.uniform(-.1, .1); L = np.linalg.norm(b - a) / n * 2.3
        T.append(Loft([(c - d * L * .4 + A((0, depth * .3, -w * .5 * up)), w * .7, depth * .6), (c + A((0, -depth * .35, 0)), w * .75, depth * .7), (c + d * L * .7 + A((0, depth * .1, w * .9 * up)), w * .22, depth * .25)], side=(0, 0, 1), sub=3))
    return U(*T, k=thick * .25)


def ear(at=(.46, .02, .0), size=.15, turn=22):
    """Left ear with helix, inner ridge and lobe (wrap in Sym)."""
    s = size; base = Ball((0, 0, 0), (s * .26, s * .62, s * .95), (12, 0, 0)); bowl = Ball((s * .26, -s * .10, s * .06), (s * .26, s * .40, s * .66), (12, 0, 0))
    rim = Torus((s * .08, s * .02, s * .12), s * .60, s * .11, (0, 90, 0), (1, 1, 1)); rim = X(rim, scale=(1, .92, 1.32)); inner = Ball((s * .10, s * .20, s * .05), (s * .12, s * .10, s * .45), (14, 0, 0)); tragus = Ball((s * .10, -s * .46, -s * .08), (s * .14, s * .12, s * .20))
    return X(U(Cut(base, bowl, k=s * .12), rim, inner, tragus, Ball((s * .04, -s * .08, -s * .84), (s * .16, s * .28, s * .26)), k=s * .12), at, 1, (0, -8, -turn))


def nose(at=(0, -.46, -.06), size=.12, bridge=(0, -.40, .10), wide=1., hook=0.):
    """Nose with bridge, tip, wings and nostrils: returns (field to melt in, field to cut)."""
    a, s = A(at), size; b = A(bridge); add = U(Loft([(b, s * .34, s * .40), ((a + b) / 2 + A((0, -s * (.18 + hook), 0)), s * .40, s * .55), (a, s * .52, s * .55)], sub=3), Ball(a + A((0, -s * .28, 0)), (s * .50 * wide, s * .46, s * .46)),
                                              Sym(Ball(a + A((s * .50 * wide, s * .10, -s * .06)), (s * .34, s * .46, s * .36), (0, 0, -14))), k=s * .28)
    return add, Sym(Ball(a + A((s * .27 * wide, -s * .06, -s * .40)), (s * .16, s * .24, s * .15), (0, 0, -20)))


# ---------------------------------------------------------------------------------------------------------------- baking
def _raster(uv, res):
    """uv: Tx3x2 in pixels -> pixel index, triangle, barycentrics; triangles own their pixels, edges get a safety rim."""
    out_p, out_t, out_b, out_s = [], [], [], []; e = .75
    lo = np.floor(uv.min(1) - e).astype(int).clip(0, res - 1); hi = np.ceil(uv.max(1) + e).astype(int).clip(0, res - 1); w = hi - lo + 1; cnt = w[:, 0] * w[:, 1]; start = 0; cs = np.cumsum(cnt)
    while start < len(uv):
        end = max(start + 1, int(np.searchsorted(cs, (cs[start - 1] if start else 0) + 4_000_000))); t = np.repeat(np.arange(start, end), cnt[start:end]); k = np.arange(len(t)) - np.repeat(cs[start:end] - cnt[start:end] - (cs[start - 1] if start else 0), cnt[start:end])
        px, py = lo[t, 0] + k % w[t, 0], lo[t, 1] + k // w[t, 0]; a, b, c = uv[t, 0], uv[t, 1], uv[t, 2]; q = np.stack([px + .5, py + .5], 1); D = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]); D = np.where(np.abs(D) < 1e-9, 1e-9, D)
        v = ((q[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (q[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])) / D; u2 = ((b[:, 0] - a[:, 0]) * (q[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (q[:, 0] - a[:, 0])) / D; B = np.stack([1 - v - u2, v, u2], 1)
        L = np.stack([np.linalg.norm(b - c, axis=1), np.linalg.norm(a - c, axis=1), np.linalg.norm(a - b, axis=1)], 1); dist = (B * np.abs(D)[:, None] / np.maximum(L, 1e-9)).min(1); m = dist > -e
        out_p.append((py * res + px)[m]); out_t.append(t[m]); out_b.append(np.clip(B[m], 0, 1).astype(np.float32)); out_s.append(dist[m]); start = end
    p, t, b, s = map(np.concatenate, (out_p, out_t, out_b, out_s)); o = np.argsort(np.minimum(s, 0), kind='stable'); own = np.full(res * res, -1, np.int64); own[p[o]] = o; o = own[own >= 0]; b = b[o]
    return p[o], t[o], b / b.sum(1, keepdims=True)


def _dilate(img, mask, n=10):
    for _ in range(n):
        s = np.zeros_like(img); c = np.zeros(mask.shape, np.float32)
        for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)): r = np.roll(mask, d, ax); s += np.roll(img, d, ax) * r[..., None]; c += r
        new = (~mask) & (c > 0); img[new] = s[new] / c[new][:, None]; mask = mask | new
    return img


def _image(name, arr, data):
    n = arr.shape[0]; im = bpy.data.images.new(name, n, n, alpha=False); im.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; px = np.ones((n, n, 4), np.float32); px[..., :3] = np.clip(arr, 0, 1); im.pixels.foreach_set(px.ravel())
    d = os.path.join(tempfile.gettempdir(), f'toon_{os.getpid()}'); os.makedirs(d, exist_ok=True); im.filepath_raw = os.path.join(d, name + '.png'); im.file_format = 'PNG'; im.save(); return im


class Model:
    def __init__(self, name, rig=None):
        self.name, self.rig, self.parts = name, rig, []; bpy.ops.wm.read_factory_settings(use_empty=True); MATS.clear(); _seen.clear()

    def add(self, *parts, weights=None, density=None):
        """Add Parts (or lists of them). Returns them as a flat list."""
        out = []
        for p in parts:
            for q in (p if isinstance(p, (list, tuple)) else [p]):
                if weights is not None: q.weights = weights
                if density is not None: q.density = density
                out.append(q)
        self.parts += out; return out

    def build(self, res=2048):
        if QUICK: res = min(res, 1024)
        v, f, c, sharp, pid, W, n = [], [], [], [], [], {}, 0; total = sum(len(p.v) for p in self.parts)
        for i, p in enumerate(self.parts):
            m = len(p.v); w = p.weights
            if self.rig:
                w = self.rig.weights(p.v) if w == 'auto' else {w: np.ones(m)} if isinstance(w, str) else w(p.v, self.rig)
                for b, x in w.items(): W.setdefault(b, np.zeros(total))[n:n + m] = x
            v.append(p.v); f += [tuple(j + n for j in q) for q in p.f]; c += p.c; sharp += [p.sharp] * len(p.f); pid += [i] * len(p.f); n += m
        me = bpy.data.meshes.new(self.name); me.from_pydata(np.vstack(v), [], f); assert len(me.polygons) == len(c); bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); li, lp = bm.faces.layers.int.new('m'), bm.faces.layers.int.new('p')
        for i, q in enumerate(bm.faces): q[li] = c[i]; q[lp] = pid[i]; q.smooth = True
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(sharp[e.link_faces[0].index]): e.smooth = False
        bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(self.name, me); bpy.context.scene.collection.objects.link(ob); self.ob = ob; self.tris = len(me.polygons); log('joined', self.tris); self._unwrap(ob, res); log('unwrapped'); self._bake(ob, res); log('baked')
        if self.rig: self._skin(ob, W)
        ob.data.validate(clean_customdata=False); self.tris = len(ob.data.polygons)
        if self.tris > 40000: log('TOO MANY TRIANGLES', self.tris)
        return ob

    def _unwrap(self, ob, res):
        me = ob.data; me.uv_layers.new(name='UVMap'); bpy.context.view_layer.objects.active = ob; ob.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=math.radians(68), island_margin=0, area_weight=.3); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); pid = np.empty(len(me.polygons), np.int32); me.attributes['p'].data.foreach_get('value', pid)
        dens = np.sqrt(np.array([p.density for p in self.parts])); uv *= np.repeat(dens[pid], 3)[:, None]; me.uv_layers[0].data.foreach_set('uv', uv.ravel())
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=2.5 / res, shape_method='CONVEX'); bpy.ops.object.mode_set(mode='OBJECT')

    def _bake(self, ob, res):
        me = ob.data; T = len(me.polygons); g = lambda col, a, n, t=np.float32: (lambda b: (col.foreach_get(a, b), b.reshape(-1, n))[1])(np.empty(len(col) * n, t))
        me.calc_tangents(uvmap='UVMap'); tan, nor, sgn = g(me.loops, 'tangent', 3), g(me.loops, 'normal', 3), g(me.loops, 'bitangent_sign', 1); uv = g(me.uv_layers[0].data, 'uv', 2); vi = g(me.loops, 'vertex_index', 1, np.int32)[:, 0]; co = g(me.vertices, 'co', 3); vn = g(me.vertices, 'normal', 3)
        pid, mid = g(me.attributes['p'].data, 'value', 1, np.int32)[:, 0], g(me.attributes['m'].data, 'value', 1, np.int32)[:, 0]; rest = np.vstack([p.r for p in self.parts]).astype(np.float32); size = float((co.max(0) - co.min(0)).max())
        # occlusion by rays and bulge/hollow, per vertex
        tree = BVHTree.FromPolygons(co.tolist(), vi.reshape(-1, 3).tolist()); r = np.random.default_rng(1); k = 20 if QUICK else 36; u = r.random((k, 2)); z = np.sqrt(1 - u[:, 0] * .96); a = u[:, 1] * 6.2832; H = np.stack([np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z], 1); reach = size * .16; ao = np.ones(len(co), np.float32)
        s = np.cross(vn, np.where(np.abs(vn[:, 2:3]) < .9, [[0, 0, 1.]], [[1., 0, 0]])); s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-9); t = np.cross(vn, s); D = H[None, :, 0:1] * s[:, None] + H[None, :, 1:2] * t[:, None] + H[None, :, 2:3] * vn[:, None]; O = co + vn * size * .002
        for i in range(len(co)):
            o = Vector(O[i]); x = 0.
            for d in D[i]:
                q = tree.ray_cast(o, Vector(d), reach)[3]
                if q is not None: x += 1 - q / reach
            ao[i] = 1 - x / k
        e = np.vstack([vi.reshape(-1, 3)[:, [0, 1]], vi.reshape(-1, 3)[:, [1, 2]], vi.reshape(-1, 3)[:, [2, 0]]]); q = co[e[:, 1]] - co[e[:, 0]]; L = np.maximum(np.linalg.norm(q, axis=1), 1e-9); cu = np.zeros(len(co)); cn = np.zeros(len(co))
        for A_, B_, sg in ((e[:, 0], e[:, 1], 1), (e[:, 1], e[:, 0], -1)): np.add.at(cu, A_, -(vn[A_] * q).sum(1) * sg / L); np.add.at(cn, A_, 1)
        cu = np.clip(cu / np.maximum(cn, 1) * 2.6, -1, 1); log('occlusion')
        px, tr, B = _raster(uv.reshape(-1, 3, 2) * res, res); lp = lambda a: (a[tr * 3] * B[:, 0:1] + a[tr * 3 + 1] * B[:, 1:2] + a[tr * 3 + 2] * B[:, 2:3]); L3 = vi.reshape(-1, 3)[tr]; ve = lambda a: (a[L3[:, 0]] * B[:, 0:1] + a[L3[:, 1]] * B[:, 1:2] + a[L3[:, 2]] * B[:, 2:3])
        N, Tn = lp(nor), lp(tan); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); sg = sgn[tr * 3]; P = ve(rest).astype(np.float64); AO, CU = ve(ao[:, None])[:, 0], ve(cu[:, None])[:, 0]; pt, mt = pid[tr], mid[tr]; log(f'{len(px)} texels')
        n = len(px); C, R, M, G, NN = np.zeros((n, 3), np.float32), np.zeros(n, np.float32), np.zeros(n, np.float32), None, N.copy(); step = 1.0e-3 * (2048 / res) ** .5
        for i, p in enumerate(self.parts):
            I0 = np.where(pt == i)[0]; Mi = np.linalg.inv(p.M); sc = abs(np.linalg.det(p.M)) ** (1 / 3); eps = step / sc * min(1, size)
            for j in range(0, len(I0), 250000):
                I = I0[j:j + 250000]; Q = P[I]; nl = N[I] @ Mi.T; nl /= np.maximum(np.linalg.norm(nl, axis=1, keepdims=True), 1e-9); a = AO[I]
                if p.field is not None:                         # true normal and small-scale hollows from the field
                    e_ = .0016 / sc * min(1, size); f0 = p.field(Q); gr = np.stack([p.field(Q + e_ * np.eye(3)[x]) - f0 for x in range(3)], 1); gr /= np.maximum(np.linalg.norm(gr, axis=1, keepdims=True), 1e-9); ok = np.clip((gr * nl).sum(1) * 2.5 - .5, 0, 1)[:, None]
                    nl = nl + (gr - nl) * ok; nl /= np.maximum(np.linalg.norm(nl, axis=1, keepdims=True), 1e-9); d = .018 * min(1, size) / sc; a = a * (.45 + .55 * np.clip((p.field(Q + nl * d) - f0) / d, 0, 1))
                t1 = np.cross(nl, np.where(np.abs(nl[:, 2:3]) < .9, [[0, 0, 1.]], [[1., 0, 0]])); t1 /= np.linalg.norm(t1, axis=1, keepdims=True); t2 = np.cross(nl, t1); lay = [(fl, m_, ra, so / sc if sc > .5 else so) for fl, m_, ra, so in p.layers]; base = mt[I]
                def relief(Z):
                    h = np.zeros(len(Z))
                    for m_ in np.unique(base):
                        if MATS[m_].height: q = base == m_; h[q] = MATS[m_].height(Z[q] * sc, nl[q]) / sc
                    for fl, m_, ra, so in lay:
                        w = smooth(fl(Z), so * 1.5, -so * 1.5); q = w > 0
                        if q.any(): hh = MATS[m_].height(Z[q] * sc, nl[q]) / sc if MATS[m_].height else 0.; h[q] = h[q] * (1 - w[q]) + w[q] * hh + ra * w[q]
                    for g_ in p.details: h = h + g_(Z)
                    return h
                h0 = relief(Q); d1 = (relief(Q + eps * t1) - h0) / eps; d2 = (relief(Q + eps * t2) - h0) / eps; lim = 1.6 / np.maximum(np.hypot(d1, d2), 1.6); nn = nl - t1 * (d1 * lim)[:, None] - t2 * (d2 * lim)[:, None]; nn = nn @ (np.linalg.inv(Mi)).T
                NN[I] = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); cc, rr, mm, ee = np.zeros((len(I), 3)), np.zeros(len(I)), np.zeros(len(I)), np.zeros((len(I), 3))
                for m_ in np.unique(base): q = base == m_; x = MATS[m_].shade(Q[q] * (1 if MATS[m_].local else sc), nl[q], a[q], CU[I][q]); cc[q], rr[q], mm[q] = x[0], x[1], x[2]; ee[q] = 0 if x[3] is None else x[3]
                for fl, m_, ra, so in lay:
                    w = smooth(fl(Q), so, -so); q = w > 0
                    if q.any(): x = MATS[m_].shade(Q[q] * (1 if MATS[m_].local else sc), nl[q], a[q], CU[I][q]); wq = w[q]; cc[q] = _lerp(cc[q], x[0], wq); rr[q] += (x[1] - rr[q]) * wq; mm[q] += (x[2] - mm[q]) * wq; ee[q] = _lerp(ee[q], np.zeros((q.sum(), 3)) if x[3] is None else x[3], wq)
                C[I], R[I], M[I], AO[I] = cc, rr, mm, a
                if ee.any(): G = np.zeros((n, 3), np.float32) if G is None else G; G[I] = ee
        Tn = Tn - (Tn * N).sum(1, keepdims=True) * N; Tn /= np.maximum(np.linalg.norm(Tn, axis=1, keepdims=True), 1e-9); Bn = np.cross(N, Tn) * sg; tn = np.stack([(NN * Tn).sum(1), (NN * Bn).sum(1), np.maximum((NN * N).sum(1), .12)], 1); tn /= np.linalg.norm(tn, axis=1, keepdims=True)
        mask = np.zeros(res * res, bool); mask[px] = True; mask = mask.reshape(res, res); self.cover = mask.mean()
        def img(name, a, data): x = np.zeros((res * res, 3), np.float32); x[px] = a; return _image(self.name + '_' + name, _dilate(x.reshape(res, res, 3), mask), data)
        im = [img('color', C, False), img('normal', tn * .5 + .5, True), img('orm', np.stack([AO, R, M], 1), True), img('glow', G, False) if G is not None else None]; me.free_tangents(); me.materials.append(self._material(im))
        for a in ('p', 'm'): me.attributes.remove(me.attributes[a])

    def _material(self, im):
        m = bpy.data.materials.new(self.name); m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes.new, nt.links.new; b = nt.nodes['Principled BSDF']; t = []
        for i in im: x = N('ShaderNodeTexImage') if i else None; t.append(x); x and setattr(x, 'image', i)
        L(t[0].outputs[0], b.inputs['Base Color']); nm = N('ShaderNodeNormalMap'); nm.uv_map = 'UVMap'; L(t[1].outputs[0], nm.inputs['Color']); L(nm.outputs[0], b.inputs['Normal']); s = N('ShaderNodeSeparateColor'); L(t[2].outputs[0], s.inputs[0]); L(s.outputs[1], b.inputs['Roughness']); L(s.outputs[2], b.inputs['Metallic'])
        g = bpy.data.node_groups.get('glTF Material Output') or bpy.data.node_groups.new('glTF Material Output', 'ShaderNodeTree')
        if not len(g.interface.items_tree): g.interface.new_socket('Occlusion', in_out='INPUT', socket_type='NodeSocketFloat')
        o = N('ShaderNodeGroup'); o.node_tree = g; L(s.outputs[0], o.inputs[0])
        if im[3]: L(t[3].outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 2.5
        return m

    def _skin(self, ob, W):
        names = list(W); M = np.maximum(np.array([W[b] for b in names]), 0); M[M < .01] = 0
        if len(names) > 4: M[M < np.sort(M, 0)[-4]] = 0
        s = M.sum(0); bad = s < 1e-6
        if bad.any(): M[names.index('DEF-hips') if 'DEF-hips' in names else 0, bad] = 1; s = M.sum(0)
        M /= s; ad = bpy.data.armatures.new(self.name + '_rig'); rg = bpy.data.objects.new(self.name + '_rig', ad); bpy.context.scene.collection.objects.link(rg); bpy.context.view_layer.objects.active = rg; bpy.ops.object.mode_set(mode='EDIT')
        for b in self.rig.J:
            e = ad.edit_bones.new(b); e.head, e.tail = self.rig.J[b], self.rig.E[b]
            if self.rig.parent[b]: e.parent = ad.edit_bones[self.rig.parent[b]]
        bpy.ops.object.mode_set(mode='OBJECT')
        for b in self.rig.J: ob.vertex_groups.new(name=b)
        for i, b in enumerate(names):
            g = ob.vertex_groups[b]
            for j in np.nonzero(M[i])[0]: g.add([int(j)], float(M[i, j]), 'REPLACE')
        md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = rg; ob.parent = rg; self.arm = rg

    def export(self, path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, export_animations=False, export_skins=bool(self.rig), export_morph=False, export_apply=False, export_tangents=True, export_image_format='JPEG', export_image_quality=88)
        log(f'EXPORTED {path} tris={self.tris} texture use={self.cover:.0%} size={os.path.getsize(path) / 1e6:.1f} MB')

    def finish(self, sub='fighters', face=None, res=2048):
        """Bake, export, then render the preview."""
        self.build(res)
        if not QUICK: self.export(os.path.join(os.environ.get('TOON_ASSETS') or os.path.join(ROOT, 'assets'), sub, self.name + '.glb'))
        if 'nopreview' not in ARGS: self.preview(face)

    def preview(self, face=None):
        preview(self.ob, self.arm, self.name, self.rig.J['DEF-head'][2], self.rig.E['DEF-head'][2], face)


# --------------------------------------------------------------------------------------------------------------- preview
def rot(ax, deg): return Matrix.Rotation(math.radians(deg), 3, ax)
def _lower(s, a): return rot('Y', a * s)


# Poses for judging the joints: bone -> rotation in model axes relative to the parent, as the game does it.
POSES = {
    'run': {'DEF-spine.001': rot('X', 10), 'DEF-spine.003': rot('Z', -12), 'DEF-upper_arm.L': rot('X', 45) @ _lower(1, 70), 'DEF-forearm.L': rot('Z', -85),
            'DEF-upper_arm.R': rot('X', -45) @ _lower(-1, 70), 'DEF-forearm.R': rot('Z', 95), 'DEF-thigh.L': rot('X', -70), 'DEF-shin.L': rot('X', 80),
            'DEF-thigh.R': rot('X', 30), 'DEF-shin.R': rot('X', 65), 'DEF-foot.R': rot('X', 25), 'DEF-head': rot('X', -8)},
    'punch': {'DEF-hips': rot('Z', 20), 'DEF-spine.002': rot('Z', 22), 'DEF-upper_arm.R': rot('Z', 72) @ _lower(-1, 6), 'DEF-forearm.R': rot('Z', 8),
              'DEF-upper_arm.L': rot('X', 10) @ _lower(1, 62), 'DEF-forearm.L': rot('Z', -120), 'DEF-thigh.L': rot('X', -28) @ rot('Y', -14), 'DEF-shin.L': rot('X', 35),
              'DEF-thigh.R': rot('X', 25) @ rot('Y', 14), 'DEF-shin.R': rot('X', 12), 'DEF-head': rot('Z', -30)},
    'up': {'DEF-shoulder.L': rot('Y', -15), 'DEF-shoulder.R': rot('Y', 15), 'DEF-upper_arm.L': _lower(1, -50), 'DEF-upper_arm.R': _lower(-1, -50), 'DEF-forearm.L': rot('Z', -10) @ _lower(1, -20),
           'DEF-forearm.R': rot('Z', 10) @ _lower(-1, -20), 'DEF-thigh.L': rot('Y', -16), 'DEF-thigh.R': rot('Y', 16), 'DEF-head': rot('X', -10)},
    'stand': {'DEF-upper_arm.L': _lower(1, 66), 'DEF-upper_arm.R': _lower(-1, 66), 'DEF-forearm.L': rot('Z', -22), 'DEF-forearm.R': rot('Z', 22), 'DEF-thigh.L': rot('Y', -5), 'DEF-thigh.R': rot('Y', 5), 'DEF-spine.003': rot('Z', 6), 'DEF-head': rot('Z', -8)},
}
for _p in ('run', 'punch'):
    for _S, _s in (('.L', 1), ('.R', -1)):
        for _f in FINGERS:
            for _j in (1, 2, 3): POSES[_p][f'DEF-f_{_f}.0{_j}{_S}'] = _lower(_s, (55, 65, 45)[_j - 1])
        POSES[_p]['DEF-thumb.02' + _S] = rot('Z', 25 * _s) @ _lower(_s, 35)


def pose(ob, rig_ob, name):
    """Copy of a skinned object standing in one of POSES; returns (rig copy, mesh copy)."""
    sc = bpy.context.scene; a = rig_ob.copy(); o = ob.copy(); sc.collection.objects.link(a); sc.collection.objects.link(o); o.parent = a; o.modifiers['Armature'].object = a
    for b, R in POSES.get(name, {}).items():
        if b in a.pose.bones: q = a.pose.bones[b]; q.rotation_mode = 'QUATERNION'; r = a.data.bones[b].matrix_local.to_3x3(); q.rotation_quaternion = (r.inverted() @ R @ r).to_quaternion()
    return a, o


def stage(bg=(.055, .06, .075)):
    """Key, fill and rim light, soft sky, dark backdrop, camera."""
    sc = bpy.context.scene
    if 'cam' in bpy.data.objects: return
    w = sc.world or bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; N = w.node_tree.nodes; N.clear(); b, o = N.new('ShaderNodeBackground'), N.new('ShaderNodeOutputWorld'); g, r, tc = N.new('ShaderNodeSeparateXYZ'), N.new('ShaderNodeValToRGB'), N.new('ShaderNodeTexCoord'); L = w.node_tree.links.new
    mp = N.new('ShaderNodeMapRange'); mp.inputs[1].default_value = -1; L(tc.outputs['Generated'], g.inputs[0]); L(g.outputs[2], mp.inputs[0]); L(mp.outputs[0], r.inputs[0]); e = r.color_ramp.elements; e[0].color = (.10, .08, .07, 1); e[1].color = (.42, .50, .62, 1); L(r.outputs[0], b.inputs[0]); b.inputs[1].default_value = .75; L(b.outputs[0], o.inputs[0])
    for n, en, col, rot_ in (('key', 3.4, (1, .90, .78), (52, 0, -38)), ('fill', .7, (.62, .76, 1), (62, 0, 62)), ('rim', 3.6, (.80, .90, 1), (-58, 0, 28)), ('rim2', 1.8, (1, .72, .5), (-62, 0, -35))):
        l = bpy.data.lights.new(n, 'SUN'); l.energy = en; l.color = col; l.angle = .12; x = bpy.data.objects.new(n, l); x.rotation_euler = [math.radians(v) for v in rot_]; sc.collection.objects.link(x)
    cd = bpy.data.cameras.new('cam'); cd.type = 'ORTHO'; cd.clip_end = 300; c = bpy.data.objects.new('cam', cd); sc.collection.objects.link(c); sc.camera = c; c.rotation_euler = (math.pi / 2, 0, 0)
    bp = bpy.data.meshes.new('bg'); bp.from_pydata([(-200, 60, -200), (200, 60, -200), (200, 60, 200), (-200, 60, 200)], [], [(0, 1, 2, 3)]); bo = bpy.data.objects.new('bg', bp); sc.collection.objects.link(bo); bo.visible_shadow = False
    mm = bpy.data.materials.new('bg'); mm.use_nodes = True; mm.node_tree.nodes.clear(); e = mm.node_tree.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (*bg, 1); o = mm.node_tree.nodes.new('ShaderNodeOutputMaterial'); mm.node_tree.links.new(e.outputs[0], o.inputs[0]); bp.materials.append(mm)


def shoot(at, w, h, px, name, samples=16):
    """Orthographic picture looking along +Y, w x h metres round `at`, to OUT/name; returns it as an array."""
    stage(); sc = bpy.context.scene; os.makedirs(OUT, exist_ok=True); c = bpy.data.objects['cam']; c.location = at; c.data.ortho_scale = max(w, h); r = sc.render; r.engine = 'BLENDER_EEVEE'; sc.eevee.taa_render_samples = samples; r.resolution_x = px; r.resolution_y = int(px * h / w); r.resolution_percentage = 100
    sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; r.image_settings.file_format = 'PNG'; r.filepath = os.path.join(OUT, name); bpy.ops.render.render(write_still=True)
    I = bpy.data.images.load(r.filepath); p = np.empty(len(I.pixels), np.float32); I.pixels.foreach_get(p); p = p.reshape(I.size[1], I.size[0], 4); bpy.data.images.remove(I); return p


def save(a, name): R = bpy.data.images.new('sheet', a.shape[1], a.shape[0]); R.pixels.foreach_set(a.astype(np.float32).ravel()); R.filepath_raw = os.path.join(OUT, name); R.file_format = 'PNG'; R.save(); log('PREVIEW', R.filepath_raw)


def preview(ob, rig_ob, name, hz, top, face=None):
    """Upper row: front, side, back, standing. Middle: run, punch, arms up. Lower: face close-ups. One picture, 2000 wide."""
    V = np.array([v.co[:] for v in ob.data.vertices]); H = V[:, 2].max(); wid = np.ptp(V[:, 0]); rows = []
    for views in (((None, 0, wid), (None, 90, .5 * H), ('stand', 160, .75 * H), ('stand', 25, .75 * H)), (('run', 35, .85 * H), ('punch', -40, .95 * H), ('up', -15, .9 * H), ('punch', 60, .9 * H))):
        x = 0; sets = []; ob.hide_render = False
        for ps, yaw, w in views:
            a, o = pose(ob, rig_ob, ps); a.location = (x + w / 2, 0, 0); a.rotation_euler = (0, 0, math.radians(yaw)); x += w + .04 * H; sets.append((a, o))
        ob.hide_render = True; hh = 1.32 if len(rows) else 1.08; rows.append(shoot(Vector((x / 2 - .02 * H, -20, H * (hh / 2 - .04))), x, H * hh, 2000, f'_{name}_b.png'))
        for a, o in sets: bpy.data.objects.remove(o); bpy.data.objects.remove(a)
    f = face or (top - hz) * 1.75; ims = []; ob.modifiers['Armature'].show_render = False; p0 = ob.parent; ob.parent = None; ob.hide_render = False
    for i, yaw in enumerate((0, 35, 90)):
        ob.rotation_euler = (0, 0, math.radians(yaw)); ims.append(shoot(Vector((0, -20, (hz + top) / 2)), f, f, 666, f'_{name}_f.png'))
    ob.rotation_euler = (0, 0, 0); ob.parent = p0; ob.modifiers['Armature'].show_render = True; low = np.concatenate(ims, 1); low = np.concatenate([low, np.zeros((low.shape[0], 2000 - low.shape[1], 4), np.float32)], 1); save(np.concatenate([low, rows[1], rows[0]], 0), name + '.png')


def prop(name, parts, res=1024):
    """Weapon or thrown thing: joins the parts, bakes, writes assets/weapons/<name>.glb and a small picture."""
    m = Model.__new__(Model); m.name, m.rig, m.parts = name, None, []; m.add(*parts); m.build(res); ob = m.ob
    if not QUICK: m.export(os.path.join(os.environ.get('TOON_ASSETS') or os.path.join(ROOT, 'assets'), 'weapons', name + '.glb'))
    if 'nopreview' not in ARGS:
        V = np.array([v.co[:] for v in ob.data.vertices]); c = (V.max(0) + V.min(0)) / 2; R = np.linalg.norm(V - c, axis=1).max() * 2.05
        for i, e in enumerate(((0, 0, -90), (18, 0, -40))):
            o = ob if i == 0 else ob.copy()
            if i: bpy.context.scene.collection.objects.link(o)
            o.matrix_world = Matrix.Translation((i * R, 0, 0)) @ Matrix(rotm(e)).to_4x4() @ Matrix.Translation(-Vector(c))
        shoot(Vector((R / 2, -20, 0)), R * 2, R, 1000, 'w_' + name + '.png'); log('PREVIEW', 'w_' + name)
    return m


def fresh():
    """Empty scene; call before each prop() when several are made in one run."""
    bpy.ops.wm.read_factory_settings(use_empty=True); MATS.clear(); _seen.clear()
