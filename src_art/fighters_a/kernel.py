"""KERNEL PANIC - has not slept since the last release: slouchy hoodie, blanket pegged on as a cape, moon pyjamas, bunny slippers, a bun held by a pencil, bags under the eyes."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK = '#cf9f7e'
rig = Rig(hip_z=.80, spine=(.91, 1.03, 1.16), neck=1.315, head=1.375, top=1.68, shoulder=(.175, .02, 1.245), elbow=.42, wrist=.65, hip_x=.100, knee_z=.44, ankle_z=.10,
          hand=1.32, foot=.165, arm_r=.095, leg_r=.10, head_y=-.055, neck_y=-.01, finger_len=1.08)
m = Model('kernel', rig)
trunk = torso([(.72, .135, .115, .01), (.82, .145, .125, .01), (.95, .140, .120, -.004), (1.10, .148, .118, -.002), (1.22, .138, .095, .015), (1.31, .070, .066, .008)], cap=.5); core = U(trunk, Sym(Cap((.04, .025, 1.325), (.15, .022, 1.275), .036, .052)), k=.04)

# ---- hands, neck
b = mesh(And(U(*both(lambda s: hand(rig, s, .95)), *both(lambda s: arm(rig, s, [(1.6, .036, .032), (2, .032, .027)], .4)), k=.014), Sym(Half((.60, 0, 0), (-1, 0, 0)))), skin(SK, .55, ruddy='#a8503c'), h=.0056, tris=3400); hands_detail(b, rig, '#5b4a86', 1.1); m.add(b, density=1.4)
m.add(mesh(Loft([((0, .010, 1.24), .066, .062), ((0, -.034, 1.36), .0615, .0670), ((0, -.038, 1.42), .0550, .0600), ((0, -.038, 1.47), .044, .046)], cap=.3), skin(SK, .55, ruddy='#a8503c'), h=.0068, tris=500))

# ---- hoodie: two sizes too big, ribbed cuffs and hem, kangaroo pocket, bunched hood, a pair of braces printed on it
HO = lambda: cloth('#5b5670', 'knit', .0042, .94, .0016, .45); RB = lambda c='#4a4560': cloth(c, 'rib', .006, .94, 0, .4)
slv = lambda s: arm(rig, s, [(0, .086, .094, 0, -.004), (.4, .086, .092, 0, -.008), (1, .078, .084, 0, -.010), (1.5, .074, .082, 0, -.012), (1.76, .066, .074, 0, -.010), (1.84, .046, .048)], .2)
f = U(torso([(.70, .186, .165, .004), (.76, .205, .186, .000), (.88, .204, .186, -.010), (1.02, .192, .172, -.010), (1.16, .182, .146, .002), (1.26, .150, .108, .014), (1.33, .088, .080, .010)], cap=.2), Off(core, .012), *both(slv), k=.045)
f = Disp(f, add_folds(folds_arm(rig, .0125, .17, 61), limb_folds((0, 0, .72), (0, 0, 1.25), [(.10, 20, 4, .016), (.12, -30, 3, .016), (.10, 180, 4, .018), (.55, 60, 3, .02), (.55, -60, 3, .02), (.6, 180, 3, .022)], .0100, .4, 7)))
cu = U(*both(lambda s: arm(rig, s, [(1.80, .047, .046), (1.90, .046, .044), (2.02, .043, .040), (2.10, .042, .038)], .1)), k=0); hemf = torso([(.690, .176, .156, .004), (.735, .182, .162, .003)], cap=.1)
hd_ = mesh(Cut(U(And(f, Above(.725), Sym(Half((.625, 0, 0), (1, 0, 0)))), And(cu, Sym(Half((.655, 0, 0), (1, 0, 0)))), And(hemf, Above(.690)), k=.010), Sym(Cyl((.640, .02, 1.245), (.72, .02, 1.245), .036)), Loft([((0, .0, .66), .166, .146), ((0, .0, .70), .166, .146), ((0, .0, .74), .150, .13)], cap=.1), k=.003), HO(), h=.0076, tris=5600, lo=(-.68, -.24, .68), hi=(.68, .24, 1.36))
hd_.paint(Sym(Half((.606, 0, 0), (-1, 0, 0))), RB(), 0, .001); hd_.paint(Below(.737), RB(), 0, .001)
pocket = Fn(lambda P: np.where(P[:, 1] < 0, np.maximum(np.abs(P[:, 2] - .835) - .070, np.abs(P[:, 0]) - .135 + .75 * np.clip(P[:, 2] - .825, 0, 1)), .2) * .8); hd_.paint(pocket, HO(), .0050, .0014); hd_.stitch(Off(pocket, -.006), '#9a93b8', 'x', None, .009); hd_.seam(Fn(lambda P: np.abs(P[:, 0]) - .186), .002, .004, Fn(lambda P: 1.13 - P[:, 2]))
br = lambda s: [Cap((s * .062, 0, .058), (s * .046, 0, .064), .007), Cap((s * .046, 0, .064), (s * .040, 0, .050), .007), Cap((s * .040, 0, .050), (s * .040, 0, .018), .007), Cap((s * .040, 0, .018), (s * .058 * 0 + s * .054, 0, 0), .007), Cap((s * .054, 0, 0), (s * .040, 0, -.018), .007), Cap((s * .040, 0, -.018), (s * .040, 0, -.050), .007), Cap((s * .040, 0, -.050), (s * .046, 0, -.064), .007), Cap((s * .046, 0, -.064), (s * .062, 0, -.058), .007)]
g_ = U(*[Cap(A((s * .090, 0, 0)) - q_a * s * A((1, 0, 0)) + A((0, 0, z0)), A((s * .090, 0, 0)) - q_b * s * A((1, 0, 0)) + A((0, 0, z1)), .0068) for s in (1, -1) for q_a, z0, q_b, z1 in ((.040, .062, .022, .056), (.022, .056, .020, .016), (.020, .016, .004, 0), (.004, 0, .020, -.016), (.020, -.016, .022, -.056), (.022, -.056, .040, -.062))], Ball((0, 0, .022), .010), Ball((0, 0, -.022), .010), Cap((0, 0, -.022), (-.010, 0, -.046), .007, .003))
hd_.paint(Fn(lambda P: np.where(P[:, 1] < 0, g_.f(np.stack([P[:, 0], 0 * P[:, 0], P[:, 2] - 1.055], 1)), .2)), paint('#8fe3c4', .6, .35, '#5b5670', 0.), .0006, .0010); hd_.paint(Fn(lambda P: np.where(P[:, 1] < 0, np.hypot(P[:, 0] - .09, P[:, 2] - .945) - .022 + .03 * (noise(P, 40, 3) - .5), .2)), cloth('#3d2f38', 'knit', .0042, .8, 0), 0, .008); m.add(hd_)
hood = U(Loft([((0, -.086, 1.262), .030, .026), ((.075, -.055, 1.300), .036, .032), ((.112, .025, 1.340), .042, .038), ((.075, .110, 1.330), .052, .046), ((0, .142, 1.300), .060, .054), ((-.075, .110, 1.330), .052, .046), ((-.112, .025, 1.340), .042, .038), ((-.075, -.055, 1.300), .036, .032), ((0, -.086, 1.262), .030, .026)], side=(0, 0, 1), sub=5), Ball((0, .125, 1.245), (.100, .055, .085)), k=.035)
q = mesh(Disp(hood, lambda P: -.006 * np.sin(np.arctan2(P[:, 0], P[:, 1]) * 9 + 6 * noise(P, 14, 3)) - .008 * noise(P, 26, 6)), HO(), h=.0070, tris=1900); m.add(q, weights=lambda P, r: (lambda t: {'DEF-spine.003': 1 - t, 'DEF-neck': t})(smooth(P[:, 2], 1.26, 1.42) * .6))
for s in (1, -1): P1, N1 = surf(U(f, hood), [(s * x, -1, z) for x, z in ((.028, 1.262), (.034, 1.215), (.030, 1.165), (.038, 1.120 - .02 * s))], (0, 1, 0)); m.add([tube(P1 + N1 * .005, .0042, cloth('#e8e2d2', 'twill', .003, .9, 0), 6, 4), cyl(P1[-1] + N1[-1] * .005, P1[-1] + N1[-1] * .005 + A((0, 0, -.018)), .0052, metal('#b9bcc2', .3), n=8)])

# ---- pyjama trousers with moons
pants = trousers(rig, trunk, [(0, .112, .122), (.4, .098, .116, .008, -.002), (1, .078, .096, .012, -.004), (1.5, .074, .092, .014, .006), (1.86, .072, .090, .014, .004)], .92, .0125, .045, 71, 4, 6); p = mesh(And(pants, Above(.085)), cloth('#7f9fc4', 'twill', .004, .9, .0020, .3), h=.0076, tris=3400)
def moons(P):
    a, z = np.where(np.abs(P[:, 1]) > 0, P[:, 0], 0), P[:, 2]; t = .085; r = np.floor(z / t); u = ((a + .5 * t * (r % 2)) / t) % 1 - .5; v = (z / t) % 1 - .5; return np.maximum(np.hypot(u, v) * t - .0165, .0145 - np.hypot(u - .10, v - .05) * t)
p.paint(Fn(moons), cloth('#f3e7a8', 'twill', .004, .9, 0), 0, .0010); m.add(p)
# bunny slippers
for s in (1, -1):
    a = rig.J['DEF-foot.L']; FU = fur('#cbbcc4', '#fbf4f4', (0, .6, -.5), .95, 1.2, 300); PK = plain('#e59aa8', .8)
    sl = U(Ball((0, -.075, .062), (.072, .110, .058)), Ball((0, .030, .055), (.060, .085, .052)), Ball((0, -.150, .070), (.064, .060, .056)), k=.04); sl = And(Disp(sl, lambda P: -.006 * noise(P, 70, 3)), Above(.018), k=.006); sl = Cut(sl, Ball((0, .035, .125), (.050, .070, .055)), k=.02)
    ears_ = U(strand([(.022, -.120, .110), (.034, -.105, .165), (.052, -.070, .205), (.070, -.025, .205)], .021, .010, .42, (1, .3, 0)), strand([(-.022, -.120, .110), (-.030, -.110, .170), (-.036, -.095, .225), (-.040, -.080, .262)], .021, .010, .42, (1, .3, 0)))
    e1 = mesh(U(sl, ears_, k=.012), FU, h=.0056, tris=1700); e1.paint(U(strand([(.024, -.133, .120), (.038, -.118, .165), (.054, -.083, .197), (.066, -.045, .200)], .011, .005, .9, (1, .3, 0)), strand([(-.023, -.133, .125), (-.032, -.124, .170), (-.038, -.108, .222), (-.040, -.093, .245)], .011, .005, .9, (1, .3, 0))), PK, 0, .002)
    fy = lambda x, z: surf(sl, (x, -1, z), (0, 1, 0))[0][0]; prt = [e1, ball(fy(0, .076), (.0085, .006, .0065), PK, 10), ball(fy(.030, .092), (.0075, .006, .009), plain('#1b1518', .15), 10), ball(fy(-.030, .092), (.0075, .006, .009), plain('#1b1518', .15), 10), mesh(And(U(Ball((0, -.075, .012), (.076, .114, .022)), Ball((0, .035, .012), (.063, .088, .022)), k=.03), Above(0), Below(.024), k=.004), rubber('#5a4a52'), h=.0070, tris=300)]
    P1 = fy(0, .060); prt += [tube([P1 + A((0, -.002, .006)), P1 + A((dx, -.001, -.004)), P1 + A((dx * 2, .004, -.002))], .0018, plain('#4a3038'), 5, 3) for dx in (.009, -.009)]
    prt = [x.turn(z=9).move(x=a[0], y=a[1]) for x in prt]; m.add(prt if s > 0 else [x.mirrored() for x in prt], weights='DEF-foot' + ('.L' if s > 0 else '.R'))

# ---- blanket cape: heavy fleece, fringe, pegged to the shoulders
cb = U(torso([(.24, .330, .270, .070, 2.1), (.45, .300, .250, .055, 2.1), (.75, .255, .225, .030, 2.2), (1.00, .225, .200, .010, 2.3), (1.18, .200, .165, .010), (1.28, .160, .120, .020), (1.35, .10, .09, .02)], cap=.2), Off(core, .030), Sym(Ball((.150, .02, 1.255), (.085, .110, .105))), k=.04)
cb = Disp(cb, add_folds(hem_folds((0, .02, 0), 8, .026, 1.12, .40, .4, 8), limb_folds((0, 0, .6), (0, 0, 1.25), [(.75, 180, 3, .02)], .008, .5, 9)))
side = Fn(lambda P: (np.interp(P[:, 2], [.2, .9, 1.12, 1.20, 1.30], [-.02, .015, .050, -.055, -.085]) + .012 * np.sin(P[:, 2] * 21) - P[:, 1]) * .85); wd = Fn(lambda P: np.abs(P[:, 0]) - np.interp(P[:, 2], [.2, .7, 1.05, 1.18, 1.30], [.40, .36, .235, .205, .200])); hem = Fn(lambda P: .300 + .05 * np.clip(-P[:, 0] * 3, -1, 1) + .012 * np.sin(np.arctan2(P[:, 0], P[:, 1]) * 5) - P[:, 2])
cape = And(Shell(cb, .014), side, wd, hem, Below(1.335), k=.006); PL = lambda c: cloth(c, 'canvas', .007, .97, .0022, .3, mix(c, '#101018', .25)); c = mesh(cape, PL('#8d2f3c'), h=.0088, tris=4200, lo=(-.42, -.2, .2), hi=(.42, .42, 1.37))
pt = .16; ang = lambda P: np.arctan2(P[:, 0], P[:, 1] + .02) * .26; bd = lambda x, w, o=0.: (np.abs(((x / pt + o) % 1) - .5) - w) * pt; c.paint(Fn(lambda P: np.minimum(bd(ang(P), .17), bd(P[:, 2], .17))), PL('#5d2440'), 0, .0016); c.paint(Fn(lambda P: np.maximum(bd(ang(P), .17), bd(P[:, 2], .17))), PL('#2d2440'), 0, .0016); c.paint(Fn(lambda P: np.minimum(bd(ang(P), .022, .5), bd(P[:, 2], .022, .5))), PL('#e9b75a'), 0, .0014)
def capew(P, r):
    z = P[:, 2]; W = {}; ch = [('DEF-hips', -9, .80), ('DEF-spine.001', .80, .97), ('DEF-spine.002', .97, 1.10), ('DEF-spine.003', 1.10, 9)]; a = smooth(z, .72, .98); b_ = smooth(z, .92, 1.08); d = smooth(z, 1.04, 1.18); W['DEF-spine.003'] = d; W['DEF-spine.002'] = (1 - d) * b_; W['DEF-spine.001'] = (1 - d) * (1 - b_) * a; h_ = (1 - d) * (1 - b_) * (1 - a); lo = smooth(z, .74, .40) * .55; l = smooth(P[:, 0], -.12, .12); W['DEF-hips'] = h_ * (1 - lo); W['DEF-thigh.L'] = h_ * lo * l; W['DEF-thigh.R'] = h_ * lo * (1 - l); return W
m.add(c, weights=capew); fr = []; g = np.random.default_rng(3)
for a in np.linspace(-88, 88, 34):
    d = A((math.sin(math.radians(a)), math.cos(math.radians(a)), 0)); z = .315 + .05 * np.clip(-d[0] * .3 * 3, -1, 1); P1, N1 = surf(Off(cb, .007), A((0, .06, z)) + d * .8, -d)
    if P1[0][1] > -.005: fr.append(tube([P1[0], P1[0] + A((g.uniform(-.006, .006), g.uniform(-.004, .008), -.030)), P1[0] + A((g.uniform(-.010, .010), g.uniform(-.006, .012), -.062))], .0062, PL('#e9b75a'), 5, 2, .0045))
m.add(fr, weights=capew)
for s in (1, -1):
    P1, N1 = surf(U(cape, f), [(s * .125, -1, 1.262)], (0, 1, 0)); peg = [extrude([(.004, .030), (.012, .034), (.010, -.020), (.016, -.046), (.006, -.046), (.002, -.018)], .011, wood('#d9b07a', '#a87a45', 2, .7), bevel=.0015), extrude([(-.004, .030), (-.012, .034), (-.010, -.020), (-.016, -.046), (-.006, -.046), (-.002, -.018)], .011, wood('#d9b07a', '#a87a45', 2, .7), bevel=.0015), cyl((-.0075, 0, .004), (.0075, 0, .004), .0065, metal('#b9bcc2', .3), n=10)]; m.add([x.scale(1.25).turn(x=-12, z=s * 28).move(*(P1[0] + N1[0] * .010)) for x in peg], weights='DEF-spine.003')

# ---- head
AT, SZ = (0, -.065, 1.535), .300; F_, P_ = place(AT, SZ)
hd = Head(jaw=.90, chin=.88, cheek=1.0, brow=.6, eye=(.155, .02, .100), upper=.10, lower=-.40, tilt=-9, nose_size=.108, nose_wide=1.05, nose_hook=-.3, nose_z=-.155, mouth=(.085, -.300, -.45), lip=.95, bags=2.2, folds=.55, ear_size=.135, ear_turn=34)
h = mesh(F_(hd.skin), skin(SK, .55, 1., 1.3, '#a8503c'), h=.0042, tris=4800); ex, ey, ez = hd.eye
h.paint(F_(Sym(Ball((ex, ey - .09, ez - hd.er * 1.02), (hd.er * 1.10, .13, hd.er * .50)))), skin('#7d5a78', .5, .8, .5, '#5a2f5a'), 0, .020); h.paint(F_(Sym(Off(Cut(Ball(hd.eye, hd.er + .024), Ball(hd.eye, hd.er + .006)), -.001))), skin('#b5605c', .45, .6, .6), 0, .010); h.paint(F_(Off(hd.lips, .003)), skin('#b0695c', .45), 0, .0015); m.add(h, density=2.6, weights='DEF-head')
ey_ = hd.eyes('#5a4632', .040, .013, (0, -.004), '#ead6cc')
def veins(P): return ridge(P + .02 * np.stack([noise(P, 30, i) for i in range(3)], 1), 34, 2, 5)
for e, s in zip(ey_, (1, -1)): e.layers.insert(0, (Fn(lambda P: (.93 - veins(P)) * .1), mat(plain('#c8564e', .15)), 0, .003))
m.add(P_(ey_), weights='DEF-head'); BK = '#2a1c22'; HC = lambda d: hair(BK, '#7a5560', d); m.add(mesh(F_(hd.brows(.030, -.045, .026, .055, 1.7)), hair(BK, '#6a4a54', (1, 0, .2)), h=.0030, tris=700), weights='DEF-head', density=2)
capf = U(Off(hd.bald, .032), Ball((0, .09, .18), (.375, .42, .345)), k=.05); line = Fn(lambda P: np.interp(P[:, 1], [-.45, -.30, -.12, .02, .12, .45], [.29, .265, .17, .11, -.10, -.25]) - P[:, 2]); ear_ = Sym(Ball((.41, .055, -.01), (.10, .115, .155)))
def comb(P): return -.016 * noise(np.stack([np.arctan2(P[:, 0], P[:, 1] - .30) * .5, 0 * P[:, 0], np.arctan2(P[:, 0], P[:, 2] - .30) * .15], 1), 24, 3)
bun = Ball((.02, .20, .62), (.175, .175, .155)); bn = Disp(bun, lambda P: -.026 * np.abs(np.sin(2.2 * np.arctan2(P[:, 0] - .02, P[:, 1] - .20) + (P[:, 2] - .62) * 16)) ** .7 - .012 * noise(P, 22, 4))
hv = mesh(F_(U(Cut(Disp(And(capf, line, k=.02), comb), ear_, k=.02), bn, k=.03)), HC((0, .8, .55)), h=.0056, tris=3400); m.add(hv, weights='DEF-head', density=1.5)
T = []
for i, (x, dx, L) in enumerate(((-.20, -.9, .30), (-.13, -.55, .26), (-.05, -.35, .22), (.03, .30, .27), (.10, .55, .24), (.17, .8, .30), (.22, 1., .28))): T += tufts(U(hd.bald, capf, k=.01), [(x, -1, .285)], (0, 1, 0), lambda P, dx=dx: A((dx, -.2, -.75)), L, .044, .38, .03, .55, 80 + i, 4, .10, .5)
for i, (y, z) in enumerate(((-.15, .185), (-.08, .150))): T.append(Sym(U(*tufts(hd.bald, [(1, y, z)], (-1, 0, 0), lambda P: A((.18, -.15, -1)), .40 - .06 * i, .036, .25, 0, .6, 95 + i, 4, .06, .5))))
for i, a in enumerate((20, 95, 160, 215, 290, 340)): d = A((math.cos(math.radians(a)), math.sin(math.radians(a)), .25)); T += tufts(bun, A((.02, .20, .62)) + d * .6, -d, lambda P, d=d: d + A((0, 0, .6 if i % 2 else -.5)), .17, .026, .8, .1, .6, 110 + i, 4, .2, .6)
for i, (x, y) in enumerate(((-.12, .0), (.14, .05), (.06, -.12))): T += tufts(capf, [(x, y, 1.2)], (0, 0, -1), lambda P: A((.4 * (-1) ** i, .3, 1)), .16, .014, .95, .15, .6, 130 + i, 4, .2, .6)
m.add(mesh(F_(Many(T, .012)), HC((.2, 0, -1)), h=.0042, tris=2400), weights='DEF-head', density=1.5)
d = A((.88, -.18, .30)); d /= np.linalg.norm(d); c0 = A((.02, .19, .63)); L0 = AT + c0 * SZ; pr = [cyl(L0 - d * .105, L0 + d * .085, .0062, paint('#e8b52e', .4, .5, '#c79a5a', 0), n=6, bevel=.0004), cyl(L0 - d * .118, L0 - d * .105, .0066, metal('#b9bcc2', .3), n=10), cyl(L0 - d * .130, L0 - d * .118, .0060, plain('#dd8a92', .8), n=10), lathe([(0, .0062), (.016, .0018)], wood('#d9b07a', '#a87a45', 0, .7), L0 + d * .085, d, 8), lathe([(0, .0018), (.005, 0)], plain('#1b1a1c', .5), L0 + d * .101, d, 6)]; m.add(pr, weights='DEF-head')
m.finish(face=.56)
