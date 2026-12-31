"""Steve's body out of the owner's figure: blender -b --factory-startup -P src_art/fighters_a/steve_figure.py -- <Jack+Black.obj>
Takes the toy apart at its shoulder joints, turns the arms out into the T-pose, stands the legs straight, fills the gaps between the panels,
melts everything into one skin and smooths it where the joints were. Writes steve_figure.npz: v points, f triangles, c colours (sRGB, 0 to 255),
k what each point is (0 skin and hair, 1 shirt, 2 jeans, 3 shoes), j the joints it found."""
import bpy, bmesh, os, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

A = np.array
def sm(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
V, C, F = [], [], []
for l in open(sys.argv[sys.argv.index('--') + 1]):
    if l.startswith('v '): p = [float(x) for x in l.split()[1:7]]; V.append(p[:3]); C.append(p[3:])
    elif l.startswith('f '): F.append([int(x.split('/')[0]) - 1 for x in l.split()[1:4]])
V, C, F = A(V), A(C), A(F); V = np.c_[V[:, 1], -V[:, 0], V[:, 2] + 40] * (1.80 / 80) + A([.013, -.03, 0])   # faces -Y, 1.80 m tall
E_ = np.unique(np.sort(np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0)
def spread(X, e, n): return np.stack([np.bincount(e[:, 0], X[e[:, 1], i], n) + np.bincount(e[:, 1], X[e[:, 0], i], n) for i in range(X.shape[1])], 1)

# ---- what each point is, and the black of the gaps replaced by the colour round it
r, g, b = C.T; lum = C.mean(1); z = V[:, 2]
teal, blue = (g > r * 1.5) & (b > r * 1.5) & (g > b * .68), (b > r * 1.35) & (g <= b * .68)
arm_ = (np.abs(V[:, 0]) > .225) & (z > .70)
shoe = (z < .16) & ~blue & ~teal
bad = (z > .10) & (z < 1.44) & ~teal & ~blue & ~shoe & (lum < .36) | (teal | blue) & (lum < .16)
kind = np.where(teal, 1, np.where(blue, 2, np.where(shoe, 3, 0))); ok = ~bad; print('gaps repainted', int(bad.sum()))
C2, K = C.copy(), np.eye(4)[kind]
while not ok.all():
    w = spread(ok[:, None] * 1., E_, len(V)); new = ~ok & (w[:, 0] > 0)
    if not new.any(): break
    C2[new] = (spread(C2 * ok[:, None], E_, len(V)) / np.maximum(w, 1))[new]; K[new] = (spread(K * ok[:, None], E_, len(V)))[new]; ok |= new
kind = K.argmax(1)

# ---- apart at the shoulders. The border follows the gap between arm and trunk, and further down the one between hand and thigh
def border(s, z): return (.216 + (1.40 - z) * (.085 if s > 0 else .120)) * sm(z, .84, .92) + .256 * (1 - sm(z, .84, .92))
def piece(keep):
    """The largest connected piece of the faces in keep, with its holes closed."""
    me = bpy.data.meshes.new('p'); me.from_pydata(V.tolist(), [], F[keep].tolist()); bm = bmesh.new(); bm.from_mesh(me); seen, best = set(), []
    for v0 in bm.verts:
        if v0 in seen: continue
        todo, got = [v0], []; seen.add(v0)
        while todo:
            q = todo.pop(); got.append(q)
            for e in q.link_edges:
                o = e.other_vert(q)
                if o not in seen: seen.add(o); todo.append(o)
        if len(got) > len(best): best = got
    best = set(best); bmesh.ops.delete(bm, geom=[q for q in bm.verts if q not in best], context='VERTS'); bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.verts.index_update(); return A([q.co[:] for q in bm.verts]), [[q.index for q in f.verts] for f in bm.faces]
tree0 = BVHTree.FromPolygons(V.tolist(), F.tolist()); parts = []; arms = {}; isarm = np.zeros(len(V), bool); X_, Z_ = V[:, 0], V[:, 2]
for s in (1, -1):
    v, f = piece(((X_ * s > border(s, Z_)) & (Z_ > .66))[F].all(1)); mid = lambda z0: (v[np.abs(v[:, 2] - z0) < .012].min(0) + v[np.abs(v[:, 2] - z0) < .012].max(0)) / 2
    S, E, W = mid(1.385), mid(1.135), mid(.925); S[2], E[2], W[2] = 1.385, 1.135, .925; print('arm', s, len(v), S.round(3), E.round(3), W.round(3), v[:, 2].min().round(3)); arms[s] = (v, f, S, E, W)
    isarm |= (X_ * s > border(s, Z_) - .030 * sm(Z_, 1.04, 1.12) * (1 - sm(Z_, 1.33, 1.40))) & (Z_ > .66)   # a little more under the armpit, where the inside of the sleeve lies on the trunk
tv, tf = piece(~isarm[F].any(1))
def look(P): return A([F[tree0.find_nearest(p)[2]][0] for p in P.tolist()])
parts.append((tv, tf, look(tv)))

# ---- arms out
SX, SZ = .250, 1.385; SY = float(np.mean([arms[s][2][1] for s in (1, -1)])); LU = float(np.mean([np.linalg.norm(arms[s][3] - arms[s][2]) for s in (1, -1)])); LF = float(np.mean([np.linalg.norm(arms[s][4] - arms[s][3]) for s in (1, -1)]))
def turn(a, b): return A(Vector(a).rotation_difference(Vector(b)).to_matrix())
for s, (v, f, S, E, W) in arms.items():
    ax = A([s, 0, 0.]); q90 = A([[0, 0, -s], [0, 1, 0], [s, 0, 0]], float)      # hanging down -> out to the side, palms down
    u1, u2 = (E - S) / np.linalg.norm(E - S), (W - E) / np.linalg.norm(W - E); R1, R2 = q90 @ turn(u1, (0, 0, -1)), q90 @ turn(u2, (0, 0, -1))
    a = (v - S) @ R1.T + A([s * SX, SY, SZ]); b_ = (v - E) @ R2.T + A([s * (SX + LU), SY, SZ]); t = sm(-(v[:, 2] - E[2]), -.05, .05)[:, None]
    parts.append((a * (1 - t) + b_ * t, f, look(v)))

# ---- legs straight under the hips
HX, AY = .150, .012
def stand(P):
    q = P.copy(); zz = P[:, 2]; k = 1 - sm(zz, .30, .84); s = np.sign(P[:, 0]); cx = np.interp(zz, [.02, .14, .38, .62, .80], [.205, .197, .172, .139, .130]); cy = np.interp(zz, [.05, .14, .26, .50, .62], [.055, .055, .063, .025, 0.])
    leg = (zz < .84) & (np.abs(P[:, 0]) > .0); q[:, 0] -= np.where(leg, s * (cx - HX) * k * np.clip(np.abs(P[:, 0]) / .06, 0, 1), 0); q[:, 1] -= np.where(leg, (cy - AY) * k, 0); return q
parts[0] = (stand(parts[0][0]), parts[0][1], parts[0][2])

# ---- one skin
vv, ff, kk, cc, n = [], [], [], [], 0
for v, f, i in parts: vv.append(v); ff += [[a + n for a in q] for q in f]; kk.append(kind[i]); cc.append(C2[i]); n += len(v)
RV, RK, RC = np.vstack(vv), np.concatenate(kk), np.vstack(cc); rt = BVHTree.FromPolygons(RV.tolist(), ff); RF = A(ff)
def add_ball(c, r, rot=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, location=c, scale=r, rotation=(0, rot, 0)); o = bpy.context.object; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new('b'); me.from_pydata(RV.tolist(), [], ff); ob = bpy.data.objects.new('b', me); bpy.context.scene.collection.objects.link(ob); obs = [ob]
for s in (1, -1):
    obs += [add_ball((s * .205, SY, 1.372), (.100, .080, .088)), add_ball((s * .13, .0, .80), (.098, .112, .125)), add_ball((s * .10, .015, .90), (.125, .140, .09))]
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = ob; bpy.ops.object.join(); md = ob.modifiers.new('r', 'REMESH'); md.mode = 'VOXEL'; md.voxel_size = .0042; md.adaptivity = 0
e = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bm = bmesh.new(); bm.from_mesh(e); bmesh.ops.triangulate(bm, faces=bm.faces); bm.verts.index_update()
P, T = A([q.co[:] for q in bm.verts]), A([[q.index for q in f.verts] for f in bm.faces]); print('remeshed', len(P), len(T))
g = np.arange(len(P))
while True:
    m = g[T].min(1); q = g.copy(); np.minimum.at(q, T.ravel(), np.repeat(m, 3)); q = q[q]
    if (q == g).all(): break
    g = q
T = T[g[T[:, 0]] == np.bincount(g[T[:, 0]]).argmax()]; used = np.unique(T); m = np.zeros(len(P), int); m[used] = np.arange(len(used)); P, T = P[used], m[T]
e2 = np.unique(np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1), axis=0); nb = np.maximum(np.bincount(e2.ravel(), minlength=len(P)), 1)[:, None]
def near(c, r0, r1): return 1 - sm(np.linalg.norm((P - A(c)), axis=1), r0, r1)
M = np.zeros(len(P))
for s in (1, -1): M = np.maximum(M, near((s * .215, SY, 1.385), .085, .150)); M = np.maximum(M, near((s * .215, SY, 1.24), .10, .16))
hip = sm(P[:, 2], .60, .70) * (1 - sm(P[:, 2], .915, .945)) * (np.abs(P[:, 0]) < .30); M = np.maximum(M, hip)
cuff = SX + LU; M = np.maximum(M, .8 * (1 - sm(np.abs(np.abs(P[:, 0]) - cuff + .01), .035, .07)) * (P[:, 2] > 1.2))
for i in range(90): P = P + (M[:, None] * .6) * (spread(P, e2, len(P)) / nb - P)
for kx in (.5, -.53) * 4: P = P + kx * (spread(P, e2, len(P)) / nb - P)     # the steps of the voxels everywhere, without shrinking

# ---- colours of the toy on the new skin
hits = [rt.find_nearest(p) for p in P.tolist()]; at = A([h[0][:] for h in hits]); tri = RF[[h[2] for h in hits]]; d = np.stack([np.linalg.norm(RV[tri[:, i]] - at, axis=1) for i in range(3)], 1); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True)
c = (RC[tri] * w[:, :, None]).sum(1); k = RK[tri[np.arange(len(P)), d.argmin(1)]]
# clean borders between shirt, jeans, skin and shoes, then even cloth with only a little of the toy's shading left in it
H = np.eye(4)[k]; face = (np.abs(P[:, 0]) < .20) & (P[:, 2] > 1.44)
for i in range(40): H = .4 * H + .6 * spread(H, e2, len(P)) / nb
old = k; k = np.where(P[:, 2] > 1.52, k, H.argmax(1))      # the collar is smoothed too, the face isn't
bare = (k == 0) & ~face; neck = (k == 0) & (old != 0) & face; c[neck] = np.median(c[(k == 0) & ~face & (P[:, 2] > 1.2)], 0)
for sel, keep in ((k == 1, .35), (k == 2, .55), (bare, .25)):
    good = sel & (c.mean(1) > .75 * np.median(c[sel].mean(1))); good &= np.abs(c - np.median(c[good], 0)).max(1) < .22; base = np.median(c[good], 0); x = np.where(good[:, None], c, base)
    for i in range(25): x = np.where(sel[:, None], .4 * x + .6 * spread(np.where(sel[:, None], x, base), e2, len(P)) / nb, x)
    c = np.where(sel[:, None], base + (x - base) * keep, c)
np.savez_compressed(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'steve_figure.npz'), v=P.astype('f4'), f=T.astype('u4'), c=np.clip(c * 255 + .5, 0, 255).astype('u1'), k=k.astype('u1'), j=A([SX, SY, SZ, SX + LU, SX + LU + LF]))
print('figure', len(P), 'points', len(T), 'triangles', P.min(0).round(3), P.max(0).round(3), 'joints', SX, round(SY, 3), SZ, round(SX + LU, 3), round(SX + LU + LF, 3))
