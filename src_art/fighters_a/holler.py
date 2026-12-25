"""HOLLER - the loudest axe thrower on the fairground: lanky, copper braids to the waist, mouth wide open, sleeveless check shirt, braces, laced boots, brass megaphone."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK = '#e3ac8c'
rig = Rig(hip_z=1.00, spine=(1.10, 1.24, 1.38), neck=1.555, head=1.625, top=1.90, shoulder=(.215, .02, 1.475), elbow=.515, wrist=.80, hip_x=.110, knee_z=.55, ankle_z=.12,
          hand=1.48, foot=.18, arm_r=.085, leg_r=.10, head_y=-.035, finger_fat=1.0, finger_len=1.05)
m = Model('holler', rig)
trunk = torso([(.92, .150, .120, .012), (1.00, .165, .130, .010), (1.10, .142, .110, -.002), (1.20, .140, .108, -.006), (1.34, .172, .122, .0), (1.46, .165, .098, .012), (1.55, .076, .070, .008)], cap=.5)
core = U(trunk, Ball((0, -.072, 1.352), (.135, .062, .070)), Sym(Cap((.04, .025, 1.565), (.19, .022, 1.505), .036, .050)), Sym(Ball((.09, .07, 1.38), (.09, .05, .13))), k=.05)

# ---- wiry, freckled arms, wrapped wrists
arms = U(*both(lambda s: muscles_arm(rig, s, .068, 1.05)), *both(lambda s: arm(rig, s, [(1.05, .050, .050), (1.3, .058, .052), (1.7, .042, .036), (2, .036, .030)], .6)), k=.02)
b = mesh(And(U(core, arms, *both(lambda s: hand(rig, s, 1.0)), k=.022), Sym(Half((.115, 0, 0), (-1, 0, 0)))), skin(SK, .52, blotch=1.6, ruddy='#c4503a'), h=.0062, tris=4600); hands_detail(b, rig, '#e0b09a', 1.2)
b.paint(Fn(lambda P: .06 * (.735 - noise(P, 210, 5)) + .03 * (P[:, 2] < 1.46)), skin('#b06a48', .52), 0, .004); m.add(b, density=1.3)
for s in (1, -1):
    wr = And(Shell(arms, .006), Half((s * .690, 0, 0), (-s, 0, 0)), Half((s * .800, 0, 0), (s, 0, 0)), k=.004); q = mesh(wr, cloth('#e6dcc6', 'canvas', .003, .9, .0010, .4), h=.0050, tris=420, lo=(min(s * .68, s * .81), -.1, 1.38), hi=(max(s * .68, s * .81), .12, 1.56)); q.detail(lambda P: -.0022 * smooth(np.abs(((np.abs(P[:, 0]) * 48 + np.arctan2(P[:, 1] - .02, P[:, 2] - 1.475) / 6.283) % 1) - .5), .38, .48)); m.add(q)

# ---- check shirt, sleeves torn off, knotted at the waist; vest underneath
f = U(Off(core, .012), *both(lambda s: arm(rig, s, [(-.12, .070, .080), (.10, .078, .086), (.16, .080, .088)], .1)), k=.03); f = Disp(f, limb_folds((0, 0, 1.08), (0, 0, 1.5), [(.20, 0, 5, .013), (.25, 60, 3, .015), (.25, -60, 3, .015), (.3, 180, 4, .016), (.75, 40, 2, .015), (.75, -40, 2, .015)], .0065, .3, 6))
nk = Fn(lambda P: np.where(P[:, 1] < .02, P[:, 2] - 1.300 - 1.75 * np.abs(P[:, 0]), P[:, 2] - 1.555) * .48); sf = And(Shell(f, .007), nk, Fn(lambda P: np.where(P[:, 1] < .0, 1.125 - .25 * np.clip(.10 - np.abs(P[:, 0]), 0, .1), 1.06) - P[:, 2]), Sym(Half((.243, 0, 1.47), (1, 0, .18))), k=.003)
TW = lambda c: cloth(c, 'twill', .005, .84, .0014, .5); RED, MID, BLK, OCH = TW('#b03a22'), TW('#75251c'), TW('#3a1a1c'), TW('#e0a03a')
s_ = mesh(sf, RED, h=.0064, tris=3400, lo=(-.27, -.24, 1.03), hi=(.27, .22, 1.58)); pt = .062; u = lambda P: P[:, 0] + .03 * np.sin(P[:, 2] * 9); w = lambda P: P[:, 2] + .02 * np.sin(P[:, 0] * 14); band = lambda x, wd, o=0.: (np.abs(((x / pt + o) % 1) - .5) - wd) * pt
s_.paint(Fn(lambda P: np.minimum(band(u(P), .22), band(w(P), .22))), MID, 0, .001); s_.paint(Fn(lambda P: np.maximum(band(u(P), .22), band(w(P), .22))), BLK, 0, .001); s_.paint(Fn(lambda P: np.minimum(band(u(P), .025, .5), band(w(P), .025, .5))), OCH, 0, .0008); s_.seam(Fn(lambda P: P[:, 0] - .012), .0024, .003, Fn(lambda P: P[:, 1])); s_.stitch(Fn(lambda P: nk.f(P) + .006), '#e0a03a', 'z', pitch=.009); m.add(s_)
m.add(buttons(sf, [(0, z) for z in (1.155, 1.21, 1.265)], .0075, plastic('#e9dfc8', .3)))
cl = And(Shell(Off(f, .007), .008), Sym(Fn(lambda P: np.where(P[:, 1] < .05, poly2([(.006, 1.305), (.082, 1.445), (.075, 1.535), (.118, 1.530), (.140, 1.440), (.085, 1.345)])(np.stack([P[:, 0], P[:, 2]], 1)), 1.515 - P[:, 2]), (0, -.3, 1.25), (.2, .3, 1.6))), Fn(lambda P: np.where(P[:, 1] < .05, -1, P[:, 2] - 1.575)), k=.004); q = mesh(cl, BLK, h=.0052, tris=760, lo=(-.17, -.22, 1.26), hi=(.17, .14, 1.60)); m.add(q, weights='DEF-spine.003')
yk = float(surf(sf, (0, -1, 1.118), (0, 1, 0))[0][0, 1]); kn = U(Ball((0, 0, 0), (.026, .022, .021)), Loft([((.01, 0, 0), .010, .008), ((.055, -.012, -.030), .021, .009), ((.075, -.010, -.080), .024, .006), ((.080, -.004, -.105), .004, .003)], side=(1, 0, .6)), Loft([((-.01, 0, 0), .010, .008), ((-.045, -.012, -.035), .020, .009), ((-.055, -.008, -.090), .022, .006), ((-.052, -.004, -.112), .004, .003)], side=(1, 0, -.4)), k=.010); q = mesh(X(kn, (0, yk - .012, 1.112)), RED, h=.0046, tris=560); q.paint(Fn(lambda P: np.minimum(band(P[:, 0], .22), band(P[:, 2], .22))), BLK, 0, .001); m.add(q, weights='DEF-spine.001')
m.add(mesh(And(Off(core, .0045), Above(1.24), Below(1.44), Fn(lambda P: P[:, 1] + .01)), cloth('#efe6d4', 'rib', .005, .88, .0010, .2), h=.0070, tris=320))
m.add(mesh(U(And(Off(core, .001), Above(1.38), Sym(Half((.12, 0, 0), (1, 0, 0)))), Loft([((0, .010, 1.48), .068, .066), ((0, -.012, 1.60), .0580, .0620), ((0, -.020, 1.66), .0530, .0560), ((0, -.022, 1.72), .044, .046)], cap=.3), k=.03), skin(SK, .52, blotch=1.6, ruddy='#c4503a'), h=.0068, tris=760))

# ---- high canvas trousers with braces hanging, wide belt, boots to the shin
pants = trousers(rig, trunk, [(0, .108, .118), (.4, .098, .108, .004, -.002), (1, .078, .086, 0, -.004), (1.35, .080, .092, 0, .010), (1.62, .074, .086, 0, .010)], 1.105, .010, .05, 51, 4, 5); p = mesh(And(pants, Above(.27)), cloth('#5d6147', 'canvas', .005, .9, .0018, .8, '#3f4330'), h=.0078, tris=2400)
for s in (1, -1): kp = X(Box((0, 0, 0), (.050, .2, .055), .006), (s * .105, -.15, .565), 1, (0, 0, s * 8)); p.paint(kp, cloth('#7a6a45', 'canvas', .005, .9, .0014, .8), .0022); p.stitch(Off(kp, -.005), '#d8c79a', 'x', Fn(lambda P: P[:, 1]), .009)
m.add(p); wst = Off(U(pants, f), .003); LB = lambda: leather('#6a3a1c', .45, 1.1); bl = mesh(And(Shell(wst, .010), Above(1.045), Below(1.096), k=.004), LB(), h=.0058, tris=900, lo=(-.24, -.24, 1.0), hi=(.24, .2, 1.12)); bl.stitch(Fn(lambda P: P[:, 2] - 1.053), '#d8b070'); bl.stitch(Fn(lambda P: P[:, 2] - 1.088), '#d8b070'); m.add(bl, weights='DEF-hips')
yb, nb = surf(wst, (0, -1, 1.07), (0, 1, 0)); bu = U(Cut(X(Cyl((0, .008, 0), (0, -.008, 0), .036, .004), scale=(1.2, 1, 1)), X(Cyl((0, .02, 0), (0, -.003, 0), .030, .001), scale=(1.2, 1, 1))), Ball((0, 0, 0), (.020, .010, .012)), k=0); m.add(mesh(X(bu, yb[0] + A((0, -.014, 0))), metal('#c0913f', .3, 1.), h=.0036, tris=400), weights='DEF-hips')
for s in (1, -1):
    pts = []
    for a, z in ((30, 1.05), (45, .97), (72, .915), (100, .905), (128, .945), (150, 1.05)): d = A((s * math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); P1, N1 = surf(U(pants, wst), A((0, .0, z)) + d * .6, -d); pts.append(P1[0] + N1[0] * .008)
    m.add(tube(pts, .0110, cloth('#a8321f', 'rib', .005, .8, 0), 8, 4), weights=lambda P, r, s=s: (lambda t: {'DEF-hips': 1 - t, 'DEF-thigh' + ('.L' if s > 0 else '.R'): t})(smooth(P[:, 2], 1.0, .90) * .5))
for s in (1, -1):
    BO = lambda: leather('#5a2f1a', .48, 1.1); out = shoe(rig, 1, .315, .055, .090, 1.02, .026, 8, mat_=BO(), sole_mat=rubber('#2a2320'), h=.0058, tris=800, laces=False); a = rig.J['DEF-foot.L']; sf_ = leg(rig, 1, [(1.42, .088, .100, 0, .012), (1.7, .074, .088, 0, .012), (2, .060, .076, 0, .006), (2.1, .060, .078)], .12); sf_ = Disp(sf_, limb_folds((a[0], .02, .10), (a[0], .02, .36), [(.25, 0, 3, .010), (.25, 180, 3, .010)], .005))
    q = mesh(Cut(U(And(sf_, Below(.345)), And(Off(sf_, .005), Above(.325), Below(.350)), k=.004), And(Off(sf_, -.010), Above(.33)), k=.003), BO(), h=.0068, tris=950); q.paint(Fn(lambda P: np.where(P[:, 1] < a[1], np.abs(P[:, 0] - a[0]) - .017, .2)), leather('#3a1d10', .55), -.0016, .0015); q.stitch(Fn(lambda P: np.where(P[:, 1] < a[1], np.abs(P[:, 0] - a[0]) - .026, .2)), '#d8b070', 'z', pitch=.009); out.append(q)
    for i in range(6): z = .140 + i * .032; P1, N1 = surf(sf_, [(a[0] + dx, -1, z + dz) for dx, dz in ((-.024 if i % 2 else .024, 0), (0, .016), (.024 if i % 2 else -.024, .030))], (0, 1, 0)); out.append(tube(P1 + N1 * .004, .0036, cloth('#e0a03a', 'twill', .004, wrinkle=0), 5, 2))
    out.append(mesh(And(Shell(Off(sf_, .002), .007), Above(.345), Below(.385), k=.004), cloth('#e6dcc6', 'rib', .006, .95, 0), h=.0062, tris=320)); m.add(out if s > 0 else [x.mirrored() for x in out])
# megaphone on the belt
mg = [lathe([(0, .014), (.004, .017), (.020, .016), (.022, .013), (.028, .013), (.150, .052), (.170, .066), (.176, .070), (.178, .067), (.168, .061), (.148, .047), (.03, .010)], metal('#c0913f', .28, 1., .9), n=22), lathe([(.128, .0460), (.130, .0480), (.140, .0512), (.141, .0495)], paint('#a8321f', .35, .8, '#c0913f'), n=22), tube([(0, -.050, .022), (0, -.055, .048), (0, -.095, .052), (0, -.105, .036)], .005, leather('#3a1d10'), 7, 3)]
hp = surf(U(pants, wst), A((-1, .02, .97)), (1, 0, 0))[0][0]; m.add([x.turn(x=78).turn(y=12, z=20).move(*(hp + A((-.062, -.01, .075)))) for x in mg], weights=lambda P, r: (lambda t: {'DEF-hips': 1 - t, 'DEF-thigh.R': t})(smooth(P[:, 2], 1.02, .85) * .6)); m.add(tube([hp + A((-.008, -.02, .085)), hp + A((-.040, -.015, .080)), hp + A((-.060, -.01, .05))], .006, leather('#6a3a1c'), 7, 3), weights='DEF-hips')

# ---- head, shouting
AT, SZ = (0, -.045, 1.765), .272; F_, P_ = place(AT, SZ)
hd = Head(jaw=.98, chin=.95, cheek=1.05, brow=.65, eye=(.155, .055, .092), upper=.40, lower=-.44, tilt=9, nose_size=.112, nose_wide=1.0, nose_hook=-.35, nose_z=-.085, mouth=(.125, -.290, .55), lip=1., open=(.150, .215), folds=.55, ear_size=.125, extra=[Ball((0, -.27, -.47), (.135, .13, .07))])
h = mesh(F_(hd.skin), skin(SK, .50, 1., 1.8, '#c4503a'), h=.0040, tris=4500); h.paint(F_(Off(hd.lips, .002)), skin('#b85648', .36), 0, .0015); h.paint(X(Fn(lambda P: np.maximum(.030 * (.70 - noise(P, 52, 5)), np.hypot(np.abs(P[:, 0]) * .8, P[:, 2] + .06) - .24)), AT, SZ), skin('#b06a48', .52), 0, .0022)
m.add(h, density=2.6, weights='DEF-head'); m.add(P_(hd.eyes('#5a9a5c', .046, .018, (0, .002))), weights='DEF-head'); m.add(P_(hd.teeth('#efe8d8', gap=None, n=8)), weights='DEF-head', density=1.6)
CO = '#8c3614'; HM = lambda d: hair(CO, '#e58a3c', d); m.add(mesh(F_(hd.brows(.034, .050, .028, .050, 1.7)), hair('#7a2f12', '#c96f30', (1, 0, .3)), h=.0030, tris=700), weights='DEF-head', density=2)
cap = U(Off(hd.bald, .032), Ball((0, .10, .20), (.375, .41, .34)), k=.05); line = Fn(lambda P: np.interp(P[:, 1], [-.45, -.30, -.12, .02, .12, .45], [.30, .275, .19, .10, -.18, -.34]) - P[:, 2]); ear_ = Sym(Ball((.40, .055, -.01), (.10, .115, .155))); part = Loft([((0, -.45, .30), .012, .03), ((0, -.20, .52), .012, .03), ((0, .15, .56), .012, .03), ((0, .45, .30), .012, .03)])
RT = A((.36, .12, -.14)); RN = RT / np.linalg.norm(RT); RU = np.cross(RN, (0, 1, 0)); RU /= np.linalg.norm(RU); RV = np.cross(RN, RU)      # hair is parted in the middle and combed to where the braids begin
def _az(P): Q = np.column_stack([np.abs(P[:, 0]), P[:, 1], P[:, 2]]); return np.arctan2(Q @ RV, Q @ RU), np.linalg.norm(Q - RT, axis=1)
def comb(P): a, d = _az(P); s = noise(np.stack([a * .9, 0 * a, 0 * a], 1), 9, 3); return -.026 * (s - .35) * smooth(d, .10, .35) - .010 * noise(np.stack([a * .9, 0 * a, 0 * a], 1), 26, 4)
def flow_(P): return P
def _warp(P, st): Q = (P - A(AT)) / SZ; a, d = _az(Q); return np.stack([a * .30 * SZ, d * SZ / st, np.sign(P[:, 0]) * .3], 1)
flow_.warp = _warp
hv = mesh(F_(Cut(Disp(And(cap, line, k=.02), comb), ear_, part, k=.02)), HM(tuple([(0, .5, -.8), flow_, lambda P: np.ones(len(P))])), h=.0050, tris=2700); m.add(hv, weights='DEF-head', density=1.6)
def braid():
    path = spline(A([(.345, .11, -.10), (.430, .02, -.32), (.500, -.20, -.58), (.480, -.37, -.90), (.430, -.44, -1.25), (.400, -.44, -1.60)]), 6); n = len(path); L = []; T = np.gradient(path, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); k = 15
    for i in range(k):
        t = i / (k - 1); j = min(int(t * (n - 5)), n - 5); c, d = path[j], T[j]; r = .120 * (1 - .30 * t); side = np.cross(d, (0, 1, 0)); side /= np.linalg.norm(side); sg = 1 if i % 2 else -1; L.append(Loft([(c + side * sg * r * .85 - d * r * .35 + A((0, .02, 0)), r * .40, r * .38), (c + side * sg * r * .42 + d * r * .35 + A((0, -.03, 0)), r * .60, r * .52), (c - side * sg * r * .35 + d * r * 1.45, r * .36, r * .34)], sub=3))
    end = path[-1]; tail = [strand([end, end + A((dx, dy, -.10)), end + A((dx * 1.6, dy * 1.5, -.23))], .046, .004, .8) for dx, dy in ((0, 0), (.03, .02), (-.03, -.02), (.0, .035))]; L.append(Loft([(p, .060, .055) for p in path[::4]])); return U(*L, k=.010), U(*tail, k=.01), Cap(end + A((0, 0, .03)), end + A((0, 0, -.015)), .058)
bL, tL, kL = braid(); wt = lambda P, r: (lambda t: {'DEF-head': 1 - t, 'DEF-spine.003': t})(smooth(P[:, 2], AT[2] - .16 * SZ, AT[2] - .75 * SZ))
m.add(mesh(F_(Sym(U(bL, tL, k=.01))), HM((0, .1, -1)), h=.0050, tris=4200), weights=wt, density=1.4); m.add(mesh(F_(Sym(kL)), cloth('#2c6a6c', 'rib', .003, .8, 0), h=.0050, tris=300), weights=wt)
FR = []
for i, x in enumerate((-.17, -.09, .0, .08, .16)): FR += tufts(U(hd.bald, cap, k=.01), [(x, -1, .30)], (0, 1, 0), lambda P, x=x: A((.9 if x > -.05 else -.9, -.1, -.55)), .17, .042, .25, 0, .55, 80 + i, 4, .05, .5)
FR.append(Sym(U(*tufts(hd.bald, [(1, -.13, .200)], (-1, 0, 0), lambda P: A((.1, -.1, -1)), .36, .034, .25, 0, .6, 95, 4, .04, .5)))); m.add(mesh(F_(Many(FR, .015)), HM((.4, 0, -1)), h=.0042, tris=900), weights='DEF-head', density=1.6)
bd = And(Shell(Off(cap, .006), .024), Fn(lambda P: np.abs(P[:, 2] - .335 + .62 * np.clip(P[:, 1] + .30, 0, 1)) - .046), k=.012); q = mesh(F_(bd), cloth('#2c6a6c', 'twill', .004, .8, .0012, .3), h=.0038, tris=900); q.paint(X(Fn(lambda P: np.hypot(((np.arctan2(P[:, 0], -P[:, 1]) / .24) % 1 - .5) * .24 * .42, P[:, 2] - .335 + .62 * np.clip(P[:, 1] + .30, 0, 1)) - .020), AT, SZ), cloth('#efe6d4', 'plain', .004, .8, 0), 0, .0008); m.add(q, weights='DEF-head', density=1.4)
m.finish(face=.56)
