"""Modelling helpers for the second group of fighters and the weapons.
Everything is written in game axes (metres, X = the figure's left, Y up, Z forward); meshes are turned to Blender's axes on creation.
Soft shapes are distance fields (numpy) meshed with OpenVDB. Materials are painted by paint_b.py into one texture set per model."""
import bpy, bmesh, os, sys, math
import numpy as np
from mathutils import Matrix, Vector
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SCRATCH = r'C:\Users\ericl\AppData\Local\Temp\claude\s\913938232162\scratchpad\models_b'
A = np.array
def v(*a): return np.array(a, float)
def bl(p): p = np.asarray(p, float); return np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)
def gm(p): p = np.asarray(p); return np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)

# ---------------------------------------------------------------- distance fields
class S:
    def __init__(s, f, lo, hi): s.f, s.lo, s.hi = f, A(lo, float), A(hi, float)
    def __add__(s, o): return blend(0, s, o)
    def __sub__(s, o): return cut(s, o)
    def at(s, p=(0, 0, 0), rot=None):
        """Turn (degrees x, y, z; x first) and then move."""
        p = A(p, float); R = rotm(rot) if rot is not None else np.eye(3)
        c = A([[x, y, z] for x in (s.lo[0], s.hi[0]) for y in (s.lo[1], s.hi[1]) for z in (s.lo[2], s.hi[2])]) @ R.T + p
        return S(lambda P: s.f((P - p) @ R), c.min(0), c.max(0))
    def grow(s, d): return S(lambda P: s.f(P) - d, s.lo - d, s.hi + d)
    def mirror(s):
        m = A([-1, 1, 1.]); lo = np.minimum(s.lo, [-s.hi[0], s.lo[1], s.lo[2]]); hi = np.maximum(s.hi, [-s.lo[0], s.hi[1], s.hi[2]])
        return S(lambda P: np.minimum(s.f(P), s.f(P * m)), lo, hi)
    def bump(s, g, m=.02):
        """Push the surface out by g(P) metres (folds, dents)."""
        return S(lambda P: s.f(P) - g(P), s.lo - m, s.hi + m)
def rotm(r):
    x, y, z = [math.radians(a) for a in r]
    return A(Matrix.Rotation(z, 3, 'Z') @ Matrix.Rotation(y, 3, 'Y') @ Matrix.Rotation(x, 3, 'X'))
def ell(c, r):
    c = A(c, float); r = np.full(3, r, float) if np.isscalar(r) else A(r, float)
    def f(P):
        q = (P - c) / r; k0 = np.linalg.norm(q, axis=-1); k1 = np.linalg.norm(q / r, axis=-1)
        return np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -r.min())
    return S(f, c - r, c + r)
def cap(a, b, ra, rb=None):
    """Round cone from a to b."""
    a, b = A(a, float), A(b, float); rb = ra if rb is None else rb; d = b - a; L = max(d @ d, 1e-12)
    def f(P):
        t = np.clip(((P - a) @ d) / L, 0, 1); return np.linalg.norm(P - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
    m = max(ra, rb); return S(f, np.minimum(a, b) - m, np.maximum(a, b) + m)
def path(pts, rs, k=.0): return blend(k, *[cap(pts[i], pts[i + 1], rs[i], rs[i + 1]) for i in range(len(pts) - 1)])
def box(c, h, r=.0):
    c, h = A(c, float), A(h, float)
    def f(P):
        q = np.abs(P - c) - (h - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    return S(f, c - h, c + h)
def cyl(c, r, h, rnd=.0, r2=None):
    """Upright (Y) cylinder or cone, h = half height, r at the bottom, r2 at the top."""
    c = A(c, float); r2 = r if r2 is None else r2
    def f(P):
        q = P - c; t = np.clip(q[..., 1] / (2 * h) + .5, 0, 1); R = r + (r2 - r) * t
        dx = np.hypot(q[..., 0], q[..., 2]) - R + rnd; dy = np.abs(q[..., 1]) - h + rnd
        return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - rnd
    m = max(r, r2); return S(f, c - [m, h, m], c + [m, h, m])
def torus(c, R, r):
    c = A(c, float)
    def f(P): q = P - c; return np.hypot(np.hypot(q[..., 0], q[..., 2]) - R, q[..., 1]) - r
    return S(f, c - [R + r, r, R + r], c + [R + r, r, R + r])
def half(n, d):
    n = A(n, float); n /= np.linalg.norm(n); return S(lambda P: P @ n - d, [-9] * 3, [9] * 3)
def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * .25
def blend(k, *ss):
    def f(P):
        d = ss[0].f(P)
        for s in ss[1:]: d = smin(d, s.f(P), k)
        return d
    return S(f, np.min([s.lo for s in ss], 0), np.max([s.hi for s in ss], 0))
def cut(a, b, k=0.): return S(lambda P: -smin(-a.f(P), b.f(P), k), a.lo, a.hi)
def both(a, b, k=0.): return S(lambda P: -smin(-a.f(P), -b.f(P), k), np.maximum(a.lo, b.lo), np.minimum(a.hi, b.hi))
def shell(a, t): return S(lambda P: np.abs(a.f(P) + t / 2) - t / 2, a.lo, a.hi)

# ---------------------------------------------------------------- materials (recipes; painted in paint_b.bake)
MATS = {}
def srgb(h): h = h.lstrip('#'); return A([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def lin(c): c = np.asarray(c, float); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def mat(name, col, kind='paint', glow=0, **kw):
    """kind: a recipe of paint_b. glow > 0: an own emissive material that keeps its name in the file."""
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; c = (*lin(srgb(col)), 1)
    b.inputs['Base Color'].default_value = c; b.inputs['Roughness'].default_value = kw.get('rough', .35)
    if glow: b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = glow
    MATS[name] = m; RECIPE[name] = dict(kind=kind, col=srgb(col), glow=glow, **kw); return m
RECIPE = {}

# ---------------------------------------------------------------- meshes
PARTS = []
def raw(name, V, F, m, bones=None, smooth=40, soft=.025):
    me = bpy.data.meshes.new(name); me.from_pydata(bl(V).tolist(), [], [list(map(int, f)) for f in F]); me.validate(); me.materials.append(m)
    if smooth: me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(smooth))
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    o['bones'] = [bones] if isinstance(bones, str) else (bones or []); o['soft'] = soft; PARTS.append(o); return o
def fix(o):
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); return o
def apply(o):
    bpy.context.view_layer.objects.active = o
    for md in list(o.modifiers):
        with bpy.context.temp_override(object=o, active_object=o): bpy.ops.object.modifier_apply(modifier=md.name)
def resmooth(o, a): o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(a)); return o
def solid(name, s, m, bones=None, vox=.012, tris=None, soft=.025, smooth=70):
    """Mesh a distance field; tris: thin it out to about that many triangles."""
    import openvdb as vdb
    lo = s.lo - vox * 3; n = np.ceil((s.hi + vox * 3 - lo) / vox).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + vox * np.arange(n[i]) for i in range(3)], indexing='ij'), -1)
    d = np.clip(s.f(g.reshape(-1, 3)).reshape(n), -vox * 3, vox * 3).astype(np.float32)
    G = vdb.FloatGrid(vox * 3); G.copyFromArray(d); G.gridClass = vdb.GridClass.LEVEL_SET
    P, T, Q = G.convertToPolygons(isovalue=0., adaptivity=0.); P = P * vox + lo
    o = fix(raw(name, P, [q[::-1] for q in Q.tolist()] + [t[::-1] for t in T.tolist()], m, bones, smooth=smooth, soft=soft))
    if tris and ntris(o) > tris: md = o.modifiers.new('d', 'DECIMATE'); md.ratio = tris / ntris(o); apply(o)
    return resmooth(o, smooth)
def frames(P):
    P = A(P, float); T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    u = np.cross(T[0], [0, 0, 1.])
    if np.linalg.norm(u) < .2: u = np.cross(T[0], [1., 0, 0])
    U = []
    for t in T: u = u - t * (u @ t); u /= np.linalg.norm(u); U.append(u)
    U = A(U); return T, U, np.cross(T, U)
def curve(pts, n):
    p = A(pts, float); p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); o = []
    for t in np.linspace(0, len(p) - 3 - 1e-9, n):
        i = int(t); f = t - i; a, b, c, d = p[i:i + 4]; o.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return A(o)
def tube(name, pts, rs, m, bones=None, n=10, seg=None, flat=1., up=None, soft=.025, smooth=60):
    """Tapered strand through pts with radii rs; flat < 1 squashes it along `up`."""
    Q = curve(np.column_stack([A(pts, float), np.broadcast_to(rs, len(pts))]), seg or len(pts) * 4); P, R = Q[:, :3], np.maximum(Q[:, 3], .0008); T, U, W = frames(P)
    if up is not None: up = A(up, float); W = up - T * (T @ up)[:, None]; W /= np.maximum(np.linalg.norm(W, axis=1), 1e-6)[:, None]; U = np.cross(W, T)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    V = (P[:, None] + R[:, None, None] * (np.cos(a)[None, :, None] * U[:, None] + flat * np.sin(a)[None, :, None] * W[:, None])).reshape(-1, 3)
    F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(P) - 1) for j in range(n)] + [tuple(range(n))[::-1], tuple(range((len(P) - 1) * n, len(P) * n))]
    return fix(raw(name, V, F, m, bones, soft=soft, smooth=smooth))
def skirt(name, rows, m, bones=None, n=48, thick=.014, wave=0., waves=8, hem=0., gap=None, soft=.05, smooth=70, seed=4):
    """Cloth hanging in rings. rows: (y, rx, rz, cz). wave: fold depth growing downwards; hem: raggedness of the edge; gap: (centre, half width) degrees left open, 0 = front."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); rng = np.random.default_rng(seed)
    if gap: c, w = map(math.radians, gap); a = np.linspace(c + w, c + 2 * np.pi - w, n)
    ph = rng.uniform(0, 6.3, 3); V = []; L = len(rows)
    for i, r in enumerate(rows):
        t = i / max(L - 1, 1); k = 1 + wave * t * (np.cos(a * waves + ph[0] * 0 + .8 * np.sin(a * 2 + ph[1])) * .7 + .3 * np.sin(a * (waves - 3) + ph[2]))
        y = np.full(n, float(r[0]))
        if hem and i == L - 1: y += hem * rng.uniform(-1, 1, n) * np.where(np.arange(n) % 5 < 2, 1.4, .4)
        V.append(np.stack([np.sin(a) * r[1] * k, y, np.cos(a) * r[2] * k + (r[3] if len(r) > 3 else 0)], -1))
    V = np.concatenate(V); w = n - 1 if gap else n
    F = [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(L - 1) for j in range(w)]
    o = raw(name, V, F, m, bones, soft=soft, smooth=smooth); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = thick; md.offset = 0; apply(o); fix(o); return resmooth(o, smooth)
def bevel(o, w, seg=2, ang=40, smooth=40):
    md = o.modifiers.new('b', 'BEVEL'); md.width = w; md.segments = seg; md.limit_method = 'ANGLE'; md.angle_limit = math.radians(ang); md.harden_normals = False; apply(o); return resmooth(o, smooth)
def plate(name, outline, t, m, bones=None, bev=.0, T=None):
    """Flat shape from a 2D outline (x, y), t thick in z; T turns the points into place."""
    o2 = A(outline, float); n = len(o2); h = t / 2; V = np.vstack([np.column_stack([o2, np.full(n, h)]), np.column_stack([o2, np.full(n, -h)])])
    F = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    o = fix(raw(name, T(V) if T else V, F, m, bones, smooth=30)); return bevel(o, bev) if bev else o
def blade(name, spine, widths, t, m, wide=(0, 1, 0), bones=None):
    """Double-edged blade along a line: diamond section, `wide` is the direction of the edges."""
    P = A(spine, float); T, _, _ = frames(P); W = A(wide, float) - T * (T @ A(wide, float))[:, None]; W /= np.linalg.norm(W, axis=1)[:, None]; N = np.cross(T, W)
    w = np.stack([A(widths, float)] * 2) if A(widths).ndim == 1 else A(widths, float).T; t = np.broadcast_to(t, len(P))
    V = np.stack([P + W * w[0][:, None], P + N * t[:, None] / 2, P - W * w[1][:, None], P - N * t[:, None] / 2], 1).reshape(-1, 3)
    F = [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j) for i in range(len(P) - 1) for j in range(4)] + [(3, 2, 1, 0), tuple(range(4 * len(P) - 4, 4 * len(P)))]
    return fix(raw(name, V, F, m, bones, smooth=20))
def bx(name, c, h, m, bones=None, bev=.0, rot=None, seg=2):
    V = A([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float) * h
    if rot is not None: V = V @ rotm(rot).T
    o = fix(raw(name, V + A(c, float), [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, bones, smooth=30)); return bevel(o, bev, seg) if bev else o
def lathe(name, prof, m, bones=None, n=28, axis='y', c=(0, 0, 0), smooth=40, rot=None):
    """Turned shape from (radius, height) pairs."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    V = np.concatenate([np.stack([np.sin(a) * max(r, 1e-4), np.full(n, float(h)), np.cos(a) * max(r, 1e-4)], -1) for r, h in prof])
    if axis == 'z': V = np.stack([V[:, 0], -V[:, 2], V[:, 1]], -1)
    if axis == 'x': V = np.stack([V[:, 1], V[:, 0], V[:, 2]], -1)
    if rot is not None: V = V @ rotm(rot).T
    F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(prof) - 1) for j in range(n)] + [tuple(range(n))[::-1], tuple(range((len(prof) - 1) * n, len(prof) * n))]
    return fix(raw(name, V + A(c, float), F, m, bones, smooth=smooth))
def turn(objs, R, p=(0, 0, 0)):
    """Rotate (3x3, game axes) and move finished parts."""
    C = A([[1, 0, 0], [0, 0, -1], [0, 1, 0.]]); M = Matrix((C @ A(R) @ C.T).tolist()).to_4x4(); M.translation = Vector(bl(A(p, float)))
    for o in objs: o.data.transform(M)
def join(objs, name):
    for o in bpy.context.view_layer.objects: o.select_set(o in objs)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        with bpy.context.temp_override(active_object=objs[0], object=objs[0], selected_objects=objs, selected_editable_objects=objs): bpy.ops.object.join()
    objs[0].name = name; objs[0].data.name = name; return objs[0]
def ntris(o): return sum(p.loop_total - 2 for p in o.data.polygons)

# ---------------------------------------------------------------- skeleton, skin
def skeleton(hip=.92, waist=.12, chest=.3, neck=.09, head=.28, hipw=.1, shw=.19, arm=(.27, .25, .17), foot=.2, armz=0., ankle=.09, shy=-.03):
    """Joints from a few body measures. hip: height of the hip joint; arm: upper, fore, hand lengths."""
    J = {}; y = hip + .1; b = chest / 2; J['DEF-hips'] = (v(0, hip, 0), v(0, y, 0)); J['DEF-spine.001'] = (v(0, y, 0), v(0, y + waist, 0)); y += waist
    J['DEF-spine.002'] = (v(0, y, 0), v(0, y + b, 0)); y += b; J['DEF-spine.003'] = (v(0, y, 0), v(0, y + b, 0)); y += b
    J['DEF-neck'] = (v(0, y, 0), v(0, y + neck, .01)); J['DEF-head'] = (v(0, y + neck, .01), v(0, y + neck + head, .01)); s = y + shy; knee = ankle + (hip - ankle) * .5
    for sd, q in (('L', 1), ('R', -1)):
        x = shw; J['DEF-shoulder.' + sd] = (v(q * .035, s - .01, armz), v(q * x, s, armz))
        for n, l in zip(('upper_arm', 'forearm', 'hand'), arm): J[f'DEF-{n}.{sd}'] = (v(q * x, s, armz), v(q * (x + l), s, armz)); x += l
        J['DEF-thigh.' + sd] = (v(q * hipw, hip, 0), v(q * hipw, knee, .012)); J['DEF-shin.' + sd] = (v(q * hipw, knee, .012), v(q * hipw, ankle, -.01))
        J['DEF-foot.' + sd] = (v(q * hipw, ankle, -.01), v(q * hipw, .03, foot * .55)); J['DEF-toe.' + sd] = (v(q * hipw, .03, foot * .55), v(q * hipw, .03, foot))
    return J
PARENT = {'DEF-hips': 'root', 'DEF-spine.001': 'DEF-hips', 'DEF-spine.002': 'DEF-spine.001', 'DEF-spine.003': 'DEF-spine.002', 'DEF-neck': 'DEF-spine.003', 'DEF-head': 'DEF-neck'}
FING = ['f_index', 'f_middle', 'f_ring', 'f_pinky', 'thumb']
for s_ in 'LR':
    PARENT.update({f'DEF-shoulder.{s_}': 'DEF-spine.003', f'DEF-upper_arm.{s_}': f'DEF-shoulder.{s_}', f'DEF-forearm.{s_}': f'DEF-upper_arm.{s_}', f'DEF-hand.{s_}': f'DEF-forearm.{s_}',
                   f'DEF-thigh.{s_}': 'DEF-hips', f'DEF-shin.{s_}': f'DEF-thigh.{s_}', f'DEF-foot.{s_}': f'DEF-shin.{s_}', f'DEF-toe.{s_}': f'DEF-foot.{s_}'})
    for f in FING: PARENT.update({f'DEF-{f}.01.{s_}': f'DEF-hand.{s_}', f'DEF-{f}.02.{s_}': f'DEF-{f}.01.{s_}', f'DEF-{f}.03.{s_}': f'DEF-{f}.02.{s_}'})
TORSO = ['DEF-hips', 'DEF-spine.001', 'DEF-spine.002', 'DEF-spine.003']
def ARM(s, k=4): return [f'DEF-{n}.{s}' for n in ('shoulder', 'upper_arm', 'forearm', 'hand')][:k]
def LEG(s): return [f'DEF-{n}.{s}' for n in ('thigh', 'shin', 'foot', 'toe')]
THIGHS = ['DEF-thigh.L', 'DEF-shin.L', 'DEF-thigh.R', 'DEF-shin.R']
def hand(J, m, r=.021, size=1., vox=.0075, tris=1500, fingers=4, bony=0., nail=None):
    """Both hands: palm down, fingers slightly curled, thumb forward; adds the finger bones. bony: 0 fleshy .. 1 thin with knuckles."""
    for sd, q in (('L', 1), ('R', -1)):
        w, e = J['DEF-hand.' + sd]; u = np.linalg.norm(e - w) * size; Bs = ['DEF-hand.' + sd]; X = lambda a, b, c: w + v(q * a * u, b * u, c * u); R = r * size
        fs = FING[:fingers]; zs = np.linspace(.21, -.21, fingers); ln = A([.93, 1., .95, .78])[:fingers] if fingers == 4 else A([.95, 1., .85])[:fingers]
        s = [blend(.02, cap(X(.02, 0, .03), X(.4, .0, .17), R * 1.15, R * 1.05), cap(X(.02, 0, -.03), X(.4, .0, -.15), R * 1.15, R * 1.0), cap(X(.15, -.01, 0), X(.42, .01, 0), R * 1.25, R * 1.1))]
        if bony: s = [blend(.012, *[cap(X(.04, 0, z * .2), X(.45, .0, z), R * .75, R * .62) for z in zs], ell(X(.08, 0, 0), (R * 1.3, R, R * 1.5)))]
        tips = []
        for f, z, l in zip(fs, zs, ln):
            p = [X(.45, .015, z), X(.45 + .28 * l, .0, z * 1.08), X(.45 + .45 * l, -.06, z * 1.1), X(.45 + .58 * l, -.13, z * 1.1)]
            for i in range(3): n = f'DEF-{f}.0{i + 1}.{sd}'; J[n] = (p[i], p[i + 1]); Bs.append(n)
            k = 1 - .3 * bony; g = path(p, [R * .86 * k, R * .82 * k, R * .76 * k, R * .62 * k], .006); s.append(g); tips.append(p)
            if bony: s += [ell(p[i], R * .84) for i in range(3)]
        p = [X(.1, -.02, .2), X(.3, -.05, .42), X(.46, -.08, .52), X(.6, -.11, .56)]
        for i in range(3): n = f'DEF-thumb.0{i + 1}.{sd}'; J[n] = (p[i], p[i + 1]); Bs.append(n)
        s.append(path(p, [R * 1.15 * (1 - .3 * bony), R * .95 * (1 - .25 * bony), R * .88 * (1 - .2 * bony), R * .7], .008)); solid('hand', blend(.010, *s), m, Bs, vox=vox, tris=tris, soft=.007)
        if nail:
            for P in tips: solid('nail', ell(P[3] + v(q * .004, R * .42, 0), (R * .5, R * .22, R * .42)), nail, f'DEF-{fs[tips_i(tips, P)]}.03.{sd}', vox=.004, tris=60)
def tips_i(t, P): return next(i for i, x in enumerate(t) if x is P)
def armature(J):
    a = bpy.data.armatures.new('rig'); o = bpy.data.objects.new('Armature', a); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); r = a.edit_bones.new('root'); r.head = (0, 0, 0); r.tail = (0, 0, .2)
    for n, (h, t) in J.items(): b = a.edit_bones.new(n); b.head = bl(h); b.tail = bl(t)
    for n in J: a.edit_bones[n].parent = a.edit_bones[PARENT[n]]
    bpy.ops.object.mode_set(mode='OBJECT'); return o
def segd(P, a, b): d = b - a; t = np.clip(((P - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(P - a - t[:, None] * d, axis=1)
def points(o): c = np.zeros(len(o.data.vertices) * 3); o.data.vertices.foreach_get('co', c); return gm(c.reshape(-1, 3))
def skin(o, J):
    P = points(o); B = list(o['bones']) or ['DEF-spine.003']; D = np.stack([segd(P, *J[b]) for b in B]); W = np.exp(-(D - D.min(0)) / o['soft'])
    if len(B) > 4: W[W < np.sort(W, 0)[-4]] = 0
    W[W < .02] = 0; W /= W.sum(0)
    for b, w in zip(B, W):
        g = o.vertex_groups.new(name=b)
        for i in np.nonzero(w)[0]: g.add([int(i)], float(w[i]), 'REPLACE')

# ---------------------------------------------------------------- output
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True); PARTS.clear(); MATS.clear(); RECIPE.clear()
def export(p, objs):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    for o in bpy.context.view_layer.objects: o.select_set(o in objs)
    bpy.ops.export_scene.gltf(filepath=p, export_format='GLB', use_selection=True, export_animations=False, export_yup=True, export_skins=True, export_image_format='JPEG', export_jpeg_quality=92)
def finish(fid, J, size=2048):
    """Skin all parts, join them, paint the textures and write the fighter."""
    from paint_b import bake
    for o in PARTS: skin(o, J)
    body = join(list(PARTS), fid); PARTS[:] = [body]; bake(body, size); rig = armature(J); body.parent = rig
    md = body.modifiers.new('Armature', 'ARMATURE'); md.object = rig; p = os.path.join(ROOT, 'assets', 'fighters', fid + '.glb'); export(p, [body, rig])
    print('FIGHTER', fid, ntris(body), 'tris', [m.name for m in body.data.materials], os.path.getsize(p) // 1024, 'KB'); return rig, body
def pose(rig, P):
    """P: bone (without DEF-) -> degrees about game axes x, y, z, relative to rest pose and parent."""
    C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    for b in rig.pose.bones:
        b.rotation_mode = 'QUATERNION'; r = P.get(b.name[4:]) if b.name.startswith('DEF-') else None
        if r is None: b.rotation_quaternion = (1, 0, 0, 0); continue
        Q = C @ Matrix(rotm(r).tolist()) @ C.transposed(); R = b.bone.matrix_local.to_3x3(); b.rotation_quaternion = (R.inverted() @ Q @ R).to_quaternion()
def fist(sd, a=62):
    q = 1 if sd == 'L' else -1; d = {f'{f}.0{i}.{sd}': (0, 0, -q * a * (1.15 if i > 1 else .9)) for f in FING[:4] for i in (1, 2, 3)}; d[f'thumb.02.{sd}'] = (0, q * 25, -q * 45); return d
POSES = [
    {'upper_arm.L': (0, 0, -72), 'upper_arm.R': (0, 0, 72), 'forearm.L': (0, -18, 0), 'forearm.R': (0, 18, 0), 'thigh.L': (0, 0, 4), 'thigh.R': (0, 0, -4)},
    {'spine.001': (8, -14, 0), 'spine.003': (6, -14, 0), 'head': (-8, 24, 0), 'upper_arm.R': (0, 55, 20), 'forearm.R': (0, 12, 0), 'upper_arm.L': (0, -30, -50), 'forearm.L': (0, -100, 0),
     'thigh.L': (-48, 0, 6), 'shin.L': (55, 0, 0), 'thigh.R': (28, 0, -6), 'shin.R': (22, 0, 0), 'foot.R': (12, 0, 0), **fist('L'), **fist('R')},
    {'spine.001': (-6, 10, 0), 'spine.003': (-8, 8, 0), 'head': (6, -10, 0), 'upper_arm.L': (0, 0, 48), 'forearm.L': (0, 0, 50), 'upper_arm.R': (0, 0, -40), 'forearm.R': (0, 0, -70),
     'thigh.L': (-85, 0, 14), 'shin.L': (95, 0, 0), 'thigh.R': (18, 0, -10), 'shin.R': (50, 0, 0), **fist('R')}]
def lamp(name, rot, e, col, soft=.1):
    L = bpy.data.lights.new(name, 'SUN'); L.energy = e; L.color = col; L.angle = soft; o = bpy.data.objects.new(name, L); o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.scene.collection.objects.link(o)
def shoot(name, w, h, cx, cy, scale, floor=True, pitch=4.):
    """Ordinary lit render (key, fill, rim) from the front."""
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = w, h; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.eevee.taa_render_samples = 16
    W = bpy.data.worlds.new('w'); sc.world = W; W.use_nodes = True; b = W.node_tree.nodes['Background']; b.inputs[0].default_value = (.13, .15, .2, 1); b.inputs[1].default_value = 1
    lamp('key', (52, 0, 38), 4.2, (1, .9, .76)); lamp('fill', (62, 0, -62), 1.1, (.6, .75, 1)); lamp('rim', (-58, 0, 25), 4.5, (.65, .8, 1)); lamp('rim2', (-60, 0, -40), 2.5, (1, .7, .5))
    if floor:
        bpy.ops.mesh.primitive_plane_add(size=60, location=(cx, 0, 0)); m = bpy.data.materials.new('floor'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.05, .055, .07, 1); bpy.context.object.data.materials.append(m)
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = scale; co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); sc.camera = co; e = math.radians(pitch)
    co.location = (cx, -20 * math.cos(e), cy + 20 * math.sin(e)); co.rotation_euler = (math.radians(90) - e, 0, 0); sc.render.filepath = os.path.join(SCRATCH, name + '.png'); bpy.ops.render.render(write_still=True); print('PREVIEW', sc.render.filepath)
def sheet(fid, rig, body, poses=None, hgt=2.0, step=None):
    """Front, side and back (relaxed), three poses, and a second picture of the head."""
    P = poses or POSES; step = step or hgt * .74; items = [(rig, body, P[0], 0)]
    for p, yaw in ((P[0], 90), (P[0], 180), (P[0], 28), (P[1], 35), (P[2], -20)):
        r = rig.copy(); r.data = rig.data; b = body.copy(); b.parent = r; b.modifiers['Armature'].object = r
        for o in (r, b): bpy.context.scene.collection.objects.link(o)
        items.append((r, b, p, yaw))
    for i, (r, b, p, yaw) in enumerate(items): r.location = (i * step, 0, 0); r.rotation_euler = (0, 0, math.radians(yaw)); bpy.context.view_layer.update(); pose(r, p)
    shoot(fid, 1900, 620, step * 2.5, hgt * .5, step * 6.1); sc = bpy.context.scene; h = rig.data.bones['DEF-head']; c = sc.camera.data; c.ortho_scale = hgt * 1.02; sc.render.resolution_x, sc.render.resolution_y = 1300, 680
    items[1][0].location = (hgt * .5, 0, 0); items[1][0].rotation_euler = (0, 0, math.radians(40))
    for r, *_ in items[2:]: r.location.x += 50
    sc.camera.location.x = hgt * .25; sc.camera.location.z += h.head_local.z * .97 - hgt * .5; sc.render.filepath = os.path.join(SCRATCH, fid + '_face.png'); bpy.ops.render.render(write_still=True); print('PREVIEW', sc.render.filepath)
