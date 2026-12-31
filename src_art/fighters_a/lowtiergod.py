"""LOWTIERGOD - the streamer, with the head the owner supplied. Black T-shirt over gym arms, heavy gold chain, joggers, white trainers."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *
from toonkit import _lerp

SK, RU = '#b98266', '#a5543f'
rig = Rig(hip_z=.96, spine=(1.07, 1.22, 1.37), neck=1.545, head=1.615, top=1.90, shoulder=(.232, .02, 1.470), elbow=.53, wrist=.80, hip_x=.112, knee_z=.52, ankle_z=.12,
          hand=1.46, foot=.18, arm_r=.10, leg_r=.11, head_y=-.035, finger_fat=1.05)
m = Model('lowtiergod', rig)
trunk = torso([(.90, .148, .118, .0), (1.00, .150, .122, -.002), (1.12, .146, .116, -.006), (1.25, .176, .126, -.006), (1.40, .208, .132, .004), (1.50, .170, .105, .015), (1.57, .085, .080, .0)], cap=.5)
core = U(trunk, Sym(Ball((.092, -.070, 1.385), (.108, .062, .085))), Sym(Cap((.05, .03, 1.575), (.20, .03, 1.52), .045, .062)), k=.05)

# ---- gym arms, hands, neck
arms = U(*both(lambda s: muscles_arm(rig, s, .080, 1.15)), *both(lambda s: arm(rig, s, [(1.05, .056, .056), (1.3, .062, .056), (1.7, .046, .040), (2, .038, .032)], .6)), k=.02)
b = mesh(And(U(arms, *both(lambda s: hand(rig, s, 1.05)), k=.022), Sym(Half((.300, 0, 0), (-1, 0, 0)))), skin(SK, .50, blotch=.9, ruddy=RU), h=.0062, tris=4800); hands_detail(b, rig, '#d3a184', 1.2); m.add(b, density=1.3)
neckf = U(Loft([((0, .012, 1.48), .084, .080), ((0, .004, 1.60), .078, .077), ((0, .005, 1.68), .076, .074), ((0, -.010, 1.75), .050, .050)], cap=.3), Sym(Cap((.035, .0, 1.68), (.075, .02, 1.54), .022, .028)), k=.03)
m.add(mesh(U(And(Off(core, .001), Above(1.47), Sym(Half((.12, 0, 0), (1, 0, 0)))), neckf, k=.03), skin(SK, .50, blotch=.9, ruddy=RU), h=.0066, tris=900))

# ---- the T-shirt: tight at chest and arms, loose at the waist, LTG across it
TEE = lambda: cloth('#17171b', 'plain', .003, .88, .0006, .25, '#1f1f25')
slv = lambda s: arm(rig, s, [(-.10, .098, .102), (.15, .098, .102), (.45, .090, .094), (.70, .086, .090)], .1)
f = U(Off(core, .013), torso([(.905, .172, .142, .0), (1.00, .168, .140, -.002), (1.12, .164, .134, -.006), (1.24, .172, .130, -.006), (1.34, .160, .110, -.004)], cap=.4), *both(slv), k=.04)
f = Disp(f, add_folds(limb_folds((0, 0, .92), (0, 0, 1.5), [(.10, 30, 3, .016), (.12, -40, 3, .016), (.16, 180, 4, .018), (.45, 180, 3, .018)], .0055, .32, 6), folds_arm(rig, .0035, .12, 23, 1.)))
nk = Fn(lambda P: np.where(P[:, 1] < .02, .118 - np.hypot(P[:, 0], (P[:, 2] - 1.605) * 1.15), .112 - np.hypot(P[:, 0], (P[:, 2] - 1.645) * 1.0))); hem = Fn(lambda P: .915 + .008 * np.sin(4 * np.arctan2(P[:, 0], P[:, 1])) - P[:, 2])
tee = And(Shell(f, .015), nk, hem, Sym(Half((.440, 0, 0), (1, 0, 0))), k=.003); t = mesh(tee, TEE(), h=.0062, tris=4600, lo=(-.47, -.26, .88), hi=(.47, .26, 1.62))
t.paint(Fn(lambda P: np.abs(nk.f(P) + .009) - .009), cloth('#101014', 'rib', .004, .9, 0), .0016, .001); t.stitch(Fn(lambda P: np.abs(P[:, 0]) - .422), '#3a3a44', 'y', pitch=.009); t.stitch(Fn(lambda P: hem.f(P) + .018), '#3a3a44', pitch=.009)
seg = lambda a, b_: lambda q: (lambda h_: np.linalg.norm(q - A(a) - h_[:, None] * (A(b_) - A(a)), axis=1))(np.clip(((q - A(a)) @ (A(b_) - A(a))) / ((A(b_) - A(a)) @ (A(b_) - A(a))), 0, 1))
LT = [((-.105, .040), (-.105, -.040)), ((-.105, -.040), (-.060, -.040)), ((-.036, .040), (.030, .040)), ((-.003, .040), (-.003, -.040)), ((.110, .040), (.056, .040)), ((.056, .040), (.056, -.040)), ((.056, -.040), (.110, -.040)), ((.110, -.040), (.110, -.002)), ((.110, -.002), (.084, -.002))]
def letters(P): q = np.stack([P[:, 0] - .22 * (P[:, 2] - 1.335), P[:, 2] - 1.335], 1); return np.where(P[:, 1] < 0, np.min([seg(a, b_)(q) for a, b_ in LT], 0) - .0100, .2)
t.paint(Fn(letters), paint('#f2f2ee', .6, .15, '#17171b', 0.), .0005, .0010); m.add(t, density=1.3)

# ---- the chain: flat curb links lying on the shirt and round the neck
ON = U(And(Off(f, .015), nk), Off(core, .002), Off(neckf, .001)); P0 = []
for a in np.linspace(-180, 180, 73)[:-1]:
    r = math.radians(a); el = float(np.interp(abs(a), [0, 25, 50, 80, 180], [-.24, -.02, .55, 1.15, 1.0])); d = A((math.sin(r), -math.cos(r), el)); d /= np.linalg.norm(d); q, n = surf(ON, A((0, .0, 1.505)) + d * .34, -d); P0.append(np.r_[q[0] + n[0] * .0078, n[0]])
P0 = A(P0)
for _ in range(3): P0 = (np.roll(P0, 1, 0) + 2 * P0 + np.roll(P0, -1, 0)) / 4
c_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[P0, P0[:1]][:, :3], axis=0), axis=1))]; NL = 54; Q0 = np.stack([np.interp(np.linspace(0, c_[-1], NL, endpoint=False), c_, np.r_[P0, P0[:1]][:, k_]) for k_ in range(6)], 1); P1 = [(q[:3], q[3:] / np.linalg.norm(q[3:])) for q in Q0]
GO = lambda: metal('#f7e3a6', .26, .15, .1); links = []
for i, (q, n) in enumerate(P1):
    d = P1[(i + 1) % NL][0] - P1[i - 1][0]; d /= np.linalg.norm(d); u = np.cross(n, d); u /= np.linalg.norm(u); d2 = d * .80 + u * .6
    links.append(Cap(q - d2 * .0085, q + d2 * .0085, .0070))
m.add(mesh(Many(links), GO(), h=.0040, tris=3000), weights=lambda P, r: (lambda k_: {'DEF-spine.003': 1 - k_, 'DEF-neck': k_})(smooth(P[:, 2], 1.52, 1.60) * .5), density=1.3)

# ---- joggers with a white stripe, trainers
pants = trousers(rig, trunk, [(0, .112, .128), (.4, .104, .118, .004, -.002), (1, .080, .090, 0, -.004), (1.5, .072, .086, 0, .010), (1.80, .056, .068, 0, .006), (1.95, .050, .060)], 1.03, .0105, .05, 57, 4, 4)
p = mesh(And(pants, Above(.150)), cloth('#23232a', 'plain', .003, .92, .0010, .3), h=.0076, tris=3000)
p.paint(Fn(lambda P: np.where(np.abs(P[:, 0]) > rig.hip_x + .01, np.abs(P[:, 1] - .004) - .011, .2)), cloth('#e8e8e4', 'plain', .003, .85, 0), .0006, .001); p.paint(Below(.185), cloth('#17171b', 'rib', .005, .92, 0), .0012, .001); m.add(p)
for s in (1, -1): m.add(shoe(rig, s, .315, .056, .088, 1.03, .030, 8, mat_=leather('#eceae4', .55, .5, .4), sole_mat=rubber('#f4f2ec'), h=.0056, tris=1300))

# ---- the head: the owner's own model (LowTierGod_Reconstructed.glb), straightened, without its bust. lowtiergod_head.npz comes from lowtiergod_head.py
D_ = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lowtiergod_head.npz')); SZ, AT = .70, A((0, .012, 1.236))
HV, HF, HC = D_['v'].astype(float) * SZ + AT, D_['f'].astype(int), D_['c'] / 255.
e_ = np.unique(np.sort(np.vstack([HF[:, [0, 1]], HF[:, [1, 2]], HF[:, [2, 0]]]), 1), axis=0); n_ = np.maximum(np.bincount(e_.ravel(), minlength=len(HV)), 1)[:, None]
for k_ in (.55, -.57) * 12:       # its surface comes in fine steps, which would show as bands: smoothed without shrinking
    s_ = np.stack([np.bincount(e_[:, 0], HV[e_[:, 1], x_], len(HV)) + np.bincount(e_[:, 1], HV[e_[:, 0], x_], len(HV)) for x_ in range(3)], 1); HV = HV + k_ * (s_ / n_ - HV)
tree_ = BVHTree.FromPolygons(HV.tolist(), HF.tolist())
def near_(P): r_ = [tree_.find_nearest(p_) for p_ in P.tolist()]; return A([x[0] for x in r_]), A([x[1] for x in r_]), np.array([x[2] for x in r_])
def dist(P): q, n, _ = near_(P); d = P - q; return np.where((d * n).sum(1) < 0, -1, 1) * np.linalg.norm(d, axis=1)
def photo(P, N, ao, cu):
    """The colours of the model itself, blended within the triangle."""
    q, _, i = near_(P); a_, b_, c_ = (HV[HF[i, k_]] for k_ in range(3)); n = np.cross(b_ - a_, c_ - a_); w = np.maximum((n * n).sum(1), 1e-18); u = (np.cross(b_ - q, c_ - q) * n).sum(1) / w; v = (np.cross(c_ - q, a_ - q) * n).sum(1) / w
    B_ = np.clip(np.stack([u, v, 1 - u - v], 1), 0, 1); B_ /= B_.sum(1, keepdims=True); C = sum(HC[HF[i, k_]] * B_[:, k_:k_ + 1] for k_ in range(3))
    lum = C.mean(1); C = _lerp(C, rgb(SK) * (.62 + .62 * lum)[:, None], .72 * smooth(lum, .46, .78))       # the lamp of the photographs is painted on: without it the face is white next to his arms
    return C, .82 - .27 * smooth(C.mean(1), .16, .36), 0., None
me_ = bpy.data.meshes.new('t'); me_.from_pydata(HV.tolist(), [], HF.tolist()); ob_ = bpy.data.objects.new('t', me_); bpy.context.scene.collection.objects.link(ob_)
md_ = ob_.modifiers.new('d', 'DECIMATE'); md_.ratio = 11000 / len(HF); md_.use_collapse_triangulate = True; e_ = bpy.data.meshes.new_from_object(ob_.evaluated_get(bpy.context.evaluated_depsgraph_get()))
h = Part([v_.co[:] for v_ in e_.vertices], [tuple(f_.vertices) for f_ in e_.polygons], Material(photo, local=True), 180, Fn(dist)); bpy.data.objects.remove(ob_)
# towards the cut its colours turn into the skin of the body
h.paint(Fn(lambda P: P[:, 2] - AT[2] - SZ * np.interp((P[:, 1] - AT[1]) / SZ, [-.20, -.115, 0, .1], [.40, .55, .605, .64]) - .010 - .012 * (noise(P, 30, 4) - .5)), skin(SK, .50, blotch=.9, ruddy=RU), 0, .016)
m.add(h, density=2.6, weights='DEF-head')
m.finish(face=.56)
