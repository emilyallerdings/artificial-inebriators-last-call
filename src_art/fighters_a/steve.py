"""STEVE - the owner's figure (Jack+Black.obj) as a fighter: steve_figure.py took its toy joints out, here it gets a skeleton and real cloth."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *
from toonkit import _lerp

D_ = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'steve_figure.npz')); V_, F_, C_, K_ = D_['v'].astype(float), D_['f'].astype(int), D_['c'] / 255., D_['k'].astype(int); SX, SY, SZ, EL, WR = D_['j']
rig = Rig(hip_z=.93, spine=(1.05, 1.20, 1.33), neck=1.455, head=1.53, top=1.80, shoulder=(SX - .02, SY - .01, SZ), elbow=EL, wrist=WR, hip_x=.145, knee_z=.51, ankle_z=.12, hand=1.35, foot=.17, arm_r=.085, leg_r=.125, spine_y=.02, neck_y=.03, head_y=.02)
m = Model('steve', rig); tree_ = BVHTree.FromPolygons(V_.tolist(), F_.tolist())
def near_(P): r_ = [tree_.find_nearest(p_) for p_ in P.tolist()]; return A([x[0] for x in r_]), A([x[1] for x in r_]), np.array([x[2] for x in r_])
def dist(P): q, n, _ = near_(P); d = P - q; return np.where((d * n).sum(1) < 0, -1, 1) * np.linalg.norm(d, axis=1)
def shade(P, N, ao, cu):
    """The figure's own colours, blended within the triangle, on stuff that isn't plastic any more."""
    q, _, i = near_(P); a_, b_, c_ = (V_[F_[i, k_]] for k_ in range(3)); n = np.cross(b_ - a_, c_ - a_); w = np.maximum((n * n).sum(1), 1e-18); u = (np.cross(b_ - q, c_ - q) * n).sum(1) / w; v = (np.cross(c_ - q, a_ - q) * n).sum(1) / w
    B_ = np.clip(np.stack([u, v, 1 - u - v], 1), 0, 1); B_ /= B_.sum(1, keepdims=True); C = sum(C_[F_[i, k_]] * B_[:, k_:k_ + 1] for k_ in range(3)); kd = K_[F_[i, B_.argmax(1)]]
    rough = np.choose(kd, [.56, .90, .88, .60]); g = fbm(P, 60, 3, 4) - .5; C = C * (1 + np.choose(kd, [.10, .14, .30, .22]) * g)[:, None]
    warm = (kd == 0) & (C[:, 0] > C[:, 2] * 1.04) & (C.mean(1) > .36); C = np.where(warm[:, None], C * A([1.08, 1., .92]), C); hair_ = (kd == 0) & ~warm; rough = np.where(hair_, .66, rough)
    return np.clip(C * (.72 + .28 * ao)[:, None], 0, 1), rough, 0., None
def weave(P, N):
    q, _, i = near_(P); kd = K_[F_[i, 0]]; t = tri(P, N, lambda a, b: np.sin((a + b) * 2100) * .5); k_ = tri(P, N, lambda a, b: np.sin(a * 2300) * np.sin(b * 2300) * .5); return np.choose(kd, [0 * t, .00018 * k_, .00022 * t, 0 * t])

me_ = bpy.data.meshes.new('t'); me_.from_pydata(V_.tolist(), [], F_.tolist()); ob_ = bpy.data.objects.new('t', me_); bpy.context.scene.collection.objects.link(ob_)
g_ = ob_.vertex_groups.new(name='g'); head_ = (np.abs(V_[:, 0]) < .2) & (V_[:, 2] > 1.43); hand_ = np.abs(V_[:, 0]) > WR
for w_, sel in ((.10, head_), (.45, hand_), (1., ~head_ & ~hand_)): g_.add(np.nonzero(sel)[0].tolist(), w_, 'REPLACE')
md_ = ob_.modifiers.new('d', 'DECIMATE'); md_.ratio = 19000 / len(F_); md_.use_collapse_triangulate = True; md_.vertex_group = 'g'; md_.vertex_group_factor = 2.; e_ = bpy.data.meshes.new_from_object(ob_.evaluated_get(bpy.context.evaluated_depsgraph_get()))
P0, T0_ = A([v_.co[:] for v_ in e_.vertices]), np.array([list(f_.vertices) for f_ in e_.polygons]); bpy.data.objects.remove(ob_); log('triangles', len(T0_))

def weigh(P, r):
    """The joints alone, but fingers stay a fist round a grip, hair and beard go with the head, and the shirt never does."""
    W = r.weights(P); n = len(P); _, _, i = near_(P); kd = K_[F_[i, 0]]; mid_ = (np.abs(P[:, 0]) < .21) & (P[:, 2] > 1.42)
    for S in ('.L', '.R'):
        for b in [b for b in W if b.endswith(S) and ('DEF-f_' in b or 'DEF-thumb' in b)]: W['DEF-hand' + S] = W['DEF-hand' + S] + W.pop(b)
    hd = mid_ & (kd == 0); t = np.where(hd, smooth(P[:, 2], 1.43, 1.47), 0.)
    for b in W: W[b] = W[b] * (1 - t)
    W['DEF-head'] = W['DEF-head'] + t; sh = kd == 1
    for b in ('DEF-head', 'DEF-neck'): W['DEF-spine.003'] = W['DEF-spine.003'] + np.where(sh, W[b] * (1. if b == 'DEF-head' else .6), 0); W[b] = np.where(sh, W[b] * (0. if b == 'DEF-head' else .4), W[b])
    return W
mc = P0[T0_].mean(1); hf = (np.abs(mc[:, 0]) < .2) & (mc[:, 2] > 1.44)
for sel, dens in ((hf, 3.2), (~hf, 1.)):
    u_, inv = np.unique(T0_[sel], return_inverse=True); p = Part(P0[u_], inv.reshape(-1, 3).tolist(), Material(shade, weave, local=True), 180, Fn(dist)); m.add(p, density=dens, weights=weigh)
m.finish(face=.50)
