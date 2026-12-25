"""PEARL TENPIN - retired league champion: silver-lilac beehive, cat-eye glasses, pearls, teal bowling shirt, capri slacks, two-tone shoes, wrist brace."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK = '#dba88c'
rig = Rig(hip_z=.86, spine=(.97, 1.10, 1.24), neck=1.405, head=1.465, top=1.73, shoulder=(.205, .02, 1.335), elbow=.47, wrist=.715, hip_x=.125, knee_z=.47, ankle_z=.105,
          hand=1.38, foot=.165, arm_r=.10, leg_r=.125, head_y=-.035, finger_fat=1.05)
m = Model('pearl', rig)
trunk = torso([(.76, .175, .160, .015), (.86, .215, .190, .015), (.97, .200, .170, -.005), (1.08, .180, .155, -.015), (1.21, .190, .150, -.010), (1.32, .165, .115, .010), (1.40, .090, .080, .010)], cap=.6)
core = U(trunk, Ball((0, -.085, 1.215), (.165, .085, .080)), Sym(Cap((.04, .025, 1.42), (.17, .025, 1.37), .040, .058)), k=.05)

# ---- arms: soft upper arm, real forearm, brace on the right wrist
arms = U(*both(lambda s: arm(rig, s, [(0, .070, .074), (.45, .066, .072, 0, -.006), (.95, .052, .054), (1.25, .058, .056), (1.6, .046, .042), (2, .036, .031)], .6)), k=0)
b = mesh(And(U(arms, *both(lambda s: hand(rig, s, 1.0)), k=.016), Sym(Half((.315, 0, 0), (-1, 0, 0)))), skin(SK, .54, 1.2, 1.4, '#c4483a'), h=.0062, tris=4700); hands_detail(b, rig, '#c02838', 1.2); b.paint(Fn(lambda P: np.where(np.abs(P[:, 0]) < .68, .03 + .05 * (noise(P, 120, 3) - .72) * -1 - .03 + .05 * (.80 - noise(P, 95, 5)), .1)), skin('#c08a6c', .54), 0, .008); m.add(b, density=1.25)
br = And(Shell(U(arms, X(hand(rig, 1, 1.0), scale=(-1, 1, 1)) if False else Flip(hand(rig, 1, 1.0)), k=.012), .009), Half((-.625, 0, 0), (1, 0, 0)), Half((-.795, 0, 0), (-1, 0, 0)), Fn(lambda P: .030 - np.hypot(P[:, 0] + .745, (P[:, 1] + .045) * 1.0)), k=.004)
q = mesh(br, leather('#2b2a30', .5, .7), h=.0052, tris=1300, lo=(-.81, -.1, 1.24), hi=(-.61, .12, 1.42)); q.paint(Fn(lambda P: np.minimum(np.abs(P[:, 0] + .650) - .010, np.abs(P[:, 0] + .715) - .010)), cloth('#d8c9a0', 'rib', .004, .8, 0), .0016); q.paint(Box((-.685, .02, 1.385), (.016, .030, .02), .003), metal('#b9bcc2', .25), .002); m.add(q)

# ---- bowling shirt: teal with cream panels, open collar, name badge, camp hem
slv = lambda s: arm(rig, s, [(-.55, .050, .050, 0, -.030), (-.2, .084, .086, 0, -.006), (.05, .094, .098), (.4, .100, .104, 0, -.006), (.62, .104, .110, 0, -.008)], .1)
flare = torso([(.80, .238, .218, .012), (.88, .240, .218, .008), (.98, .222, .196, -.004), (1.10, .200, .178, -.014), (1.24, .204, .170, -.012), (1.33, .178, .128, .010), (1.40, .098, .090, .010)], cap=.3)
f = U(flare, Off(core, .010), *both(slv), k=.035); f = Disp(f, add_folds(folds_arm(rig, .006, .16, 31, 1), hem_folds((0, 0, 0), 7, .011, 1.02, .80, .2, 3), limb_folds((0, 0, .85), (0, 0, 1.35), [(.45, 60, 3, .017), (.45, -60, 3, .017), (.6, 180, 3, .018)], .0055, .4, 5)))
nk = Fn(lambda P: np.where(P[:, 1] < .03, P[:, 2] - 1.300 - 1.5 * np.abs(P[:, 0]), P[:, 2] - 1.402 - 1.5 * np.clip(np.abs(P[:, 0]) - .075, 0, 1)) * .5); sf = And(Shell(f, .008), nk, Above(.835), Sym(Half((.372, 0, 0), (1, 0, 0))), k=.004)
TE, CR = cloth('#13777a', 'twill', .004, .62, .0014, .3, '#0c5558'), cloth('#ead9b4', 'twill', .004, .66, .0014, .3); s_ = mesh(sf, TE, h=.0070, tris=5300, lo=(-.39, -.28, .82), hi=(.39, .28, 1.48))
panel = Fn(lambda P: np.where(P[:, 1] < .03, np.abs(np.abs(P[:, 0]) - .128 - .05 * smooth(P[:, 2], 1.0, .85)) - .030, .2)); s_.paint(And(panel, Sym(Half((.21, 0, 0), (1, 0, 0)))), CR, .0006); s_.stitch(Fn(lambda P: np.where(P[:, 1] < .03, np.abs(np.abs(P[:, 0]) - .128 - .05 * smooth(P[:, 2], 1.0, .85)) - .034, .2)), '#e9bd55', 'z', pitch=.009)
s_.paint(Fn(lambda P: .024 - (.372 - np.abs(P[:, 0])) * 1. - .0 + 0 * P[:, 1] if False else np.where(np.abs(P[:, 0]) > .30, .352 - np.abs(P[:, 0]), .2)), CR, .0012); s_.stitch(Fn(lambda P: P[:, 2] - .850), '#e9bd55'); s_.seam(Fn(lambda P: P[:, 0] - .016), .0026, .003, Fn(lambda P: P[:, 1]))
s_.seam(Fn(lambda P: P[:, 2] - 1.285 - .02 * np.cos(P[:, 0] * 14)), .002, .003, Fn(lambda P: .02 - P[:, 1]))
pin = U(Loft([((0, 0, -.085), .020, .3, 2), ((0, 0, -.040), .036, .3, 2), ((0, 0, .015), .024, .3, 2), ((0, 0, .045), .014, .3, 2), ((0, 0, .072), .020, .3, 2), ((0, 0, .092), .010, .3, 2)], cap=.2), k=0)
back = Fn(lambda P: np.where(P[:, 1] > .05, 0., 1.)); on = lambda g: Fn(lambda P: np.maximum(g.f(P), back.f(P) * 9 - .001 * 0) if False else np.where(P[:, 1] > .05, g.f(P), .2))
s_.paint(on(Ball((.030, .16, 1.150), (.082, .3, .082))), paint('#b22a34', .55, 0), .0008); s_.paint(on(X(pin, (-.045, .16, 1.145), 1.35, (0, 14, 0))), CR, .0014); s_.paint(on(And(X(Fn(lambda P: np.minimum(np.abs(P[:, 2] - .034), np.abs(P[:, 2] - .048)) - .0035), (-.045, .16, 1.145), 1.35, (0, 14, 0)), X(pin, (-.045, .16, 1.145), 1.35, (0, 14, 0)))), cloth('#b22a34', 'twill', .004, .6, 0), 0)
m.add(s_, weights=skirt(rig, .35, .90)); m.add(buttons(sf, [(0, z) for z in np.linspace(.875, 1.275, 6)], .0085, plastic('#f1ead9', .25)), weights=skirt(rig, .35, .90))
yb, nb = surf(sf, (-.128, -1, 1.245), (0, 1, 0)); bdg = mesh(X(Box((0, 0, 0), (.036, .004, .012), .004), yb[0] + nb[0] * .004, 1, (-8, 0, -14)), paint('#b22a34', .35, .3), h=.0034, tris=260); bdg.paint(X(Box((0, 0, 0), (.032, .02, .0085), .003), yb[0] + nb[0] * .004, 1, (-8, 0, -14)), plain('#f3ead2', .5), 0, .0006); m.add(bdg, weights='DEF-spine.003')
col = Sym(Poly([(.004, -.004), (.060, .035), (.094, -.020), (.078, -.075), (.040, -.052)], .010, round=.004)); fr = Off(f, .012); P0 = Fn(lambda P: np.abs(P[:, 0]) * 0); cl = And(Shell(Off(f, .009), .009), Sym(Fn(lambda P: np.where(P[:, 1] < .06, poly2([(.012, 1.300), (.085, 1.415), (.130, 1.395), (.135, 1.325), (.075, 1.262)])(np.stack([P[:, 0], P[:, 2]], 1)), .2), (0, -.3, 1.2), (.2, .3, 1.5))), k=.004)
cl = U(cl, Loft([((-.108, -.010, 1.405), .024, .006), ((-.092, .055, 1.412), .028, .006), ((-.050, .098, 1.418), .030, .006), ((0, .112, 1.420), .030, .006), ((.050, .098, 1.418), .030, .006), ((.092, .055, 1.412), .028, .006), ((.108, -.010, 1.405), .024, .006)], side=(0, 0, 1), sub=4), k=.012)
m.add(mesh(cl, CR, h=.0055, tris=1200, lo=(-.18, -.25, 1.23), hi=(.18, .16, 1.45)), weights='DEF-spine.003')
m.add(mesh(And(U(Loft([((0, .012, 1.28), .100, .080), ((0, .006, 1.38), .070, .069), ((0, -.018, 1.44), .0565, .0620), ((0, -.022, 1.50), .0520, .0565), ((0, -.022, 1.56), .044, .046)], cap=.3), Ball((0, -.03, 1.29), (.11, .075, .06)), Cut(core, Below(1.28)), k=.02), Above(1.24)), skin(SK, .54, 1.2, 1.6, '#c4483a'), h=.007, tris=1250))
nb_ = U(Loft([((0, .010, 1.30), .100, .080), ((0, .006, 1.385), .069, .067), ((0, -.02, 1.45), .064, .064)], cap=.2), Off(core, .001), k=.02); pe = []
for a in np.linspace(-150, 150, 27): d = A((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); z = 1.375 - .055 * smooth(abs(a), 100, 0); P1, N1 = surf(nb_, A((0, .005, z)) + d * .3, -d); pe.append(ball(P1[0] + N1[0] * .006, .0098, Material(plastic('#f2ebe0', .14).shade), 8))
m.add(pe, weights='DEF-spine.003')

# ---- slacks, shoes, ankles
pants = trousers(rig, trunk, [(0, .138, .150), (.5, .116, .128, .004, -.004), (1, .088, .096, 0, -.004), (1.3, .078, .090, 0, .010), (1.62, .066, .078, 0, .010)], 1.0, .008, .05, 41, 3, 2)
p = mesh(And(pants, Above(.262)), cloth('#c9554a', 'twill', .005, .8, .0012, .4, '#a33f38'), h=.0078, tris=2600); p.seam(Fn(lambda P: np.abs(P[:, 0]) - .125), .0016, .003, Fn(lambda P: P[:, 1])); p.stitch(Fn(lambda P: P[:, 2] - .282), '#e6a08a', 'x'); m.add(p)
m.add(mesh(And(U(*both(lambda s: leg(rig, s, [(1.3, .058, .068, 0, .012), (1.6, .048, .058, 0, .014), (1.9, .040, .048, 0, .004), (2.1, .042, .050)], .3))), Below(.30), Above(.09)), skin(SK, .54), h=.0075, tris=700))
for s in (1, -1):
    sh = shoe(rig, s, .285, .050, .078, 1.0, .020, 8, mat_=leather('#efe2c6', .36, .5, .6), sole_mat=leather('#7a4c28', .5), h=.0056, tris=1300, laces=True, cap_line=.70); up = sh[0]; a = rig.J['DEF-foot.L']; back_ = a[1] + .285 * .30
    up.paint(Fn(lambda P: np.minimum(P[:, 1] - (back_ - .285 * .72 + .35 * np.abs(P[:, 0]) ** 1.3), (back_ - .285 * .30) - P[:, 1] + .6 * (P[:, 2] - .06) * 0)), leather('#17666a', .34, .5, .6), .0004); m.add(sh)
    m.add(mesh(And(Shell(leg(rig, s, [(1.55, .044, .054, 0, .012), (1.9, .042, .050, 0, .004), (2.1, .044, .052)], .1), .007), Above(.10), Below(.165), k=.006), cloth('#efe6d2', 'rib', .006, .92, 0), h=.0055, tris=420))

# ---- head
AT, SZ = (0, -.045, 1.590), .268; F_, P_ = place(AT, SZ)
hd = Head(jaw=.92, chin=.86, cheek=1.12, brow=.45, crown=.95, eye=(.152, .035, .090), upper=.38, lower=-.48, tilt=-5, nose_size=.118, nose_wide=1.0, nose_hook=-.3, nose_z=-.115, mouth=(.105, -.275, .9), lip=1.2, folds=.8, bags=.4, ear_size=.12)
h = mesh(F_(hd.skin), skin(SK, .54, 1., 1.6, '#c4483a'), h=.0040, tris=5200); h.paint(F_(Off(hd.lips, .003)), skin('#b3202e', .30, .3, .2), .0006, .0012); h.paint(F_(Sym(Ball((.235, -.36, -.10), (.075, .12, .055)))), skin('#dc7f74', .5, 1., 1.), 0, .016); h.paint(F_(Sym(Off(And(Ball(hd.eye, hd.er + .030), Above(hd.eye[2] + .030)), 0))), skin('#6fa7a8', .45, .4, .1), 0, .005)
h.paint(F_(Ball((.115, -.43, -.215), .0125)), skin('#5a2f22', .5), .0012, .0008); m.add(h, density=2.6, weights='DEF-head'); m.add(P_(hd.eyes('#3f8f7a', .046, .019, (0, .004))), weights='DEF-head')
LI = hair('#a79bb4', '#efe7f2', (0, .2, 1)); m.add(mesh(F_(hd.brows(.020, .030, .018, .060, 1.75, 2, 6)), hair('#7c6f86', '#b9adc4', (1, 0, .2)), h=.0029, tris=600), weights='DEF-head', density=2)
La = [tufts(U(Ball(hd.eye, hd.er + .018), k=0), [(hd.eye[0] + dx, -1, hd.eye[2] + hd.er * .42 - abs(dx) * .15)], (0, 1, 0), lambda P, dx=dx: A((dx * 9, -1, .7)), .055, .011, .8, -.2, .6, 5 + i, 3, .02, .2) for i, dx in enumerate((.0, .030, .055, .075))]; m.add(mesh(F_(Sym(U(*[x for t in La for x in t]))), plain('#1a1416', .5), h=.0026, tris=400), weights='DEF-head')
# glasses
ex, ey, ez = hd.eye; gy = ey - hd.er * 1.22; ln = [(-.115, -.010), (-.075, -.075), (.020, -.082), (.090, -.050), (.120, .010), (.165, .095), (.110, .078), (.020, .068), (-.080, .058)]; ln = spline(A(ln + ln[:1]), 4)[:-1].tolist(); out_ = Poly(ln, .030, round=.004); inn_ = Off(Poly(ln, .2), -.026)
lens = lambda f_: Sym(X(f_, (ex + .004, gy, ez + .004), 1, (0, 0, 9))); fr_ = U(lens(Cut(out_, inn_)), Loft([((-.055, gy + .006, ez + .038), .012, .011), ((0, gy - .010, ez + .050), .013, .011), ((.055, gy + .006, ez + .038), .012, .011)], side=(0, 0, 1)), Sym(Cap((ex + .15, gy + .030, ez + .075), (.350, .06, ez + .05), .012, .010)), Sym(Cap((.350, .06, ez + .05), (.345, .14, ez - .03), .010, .009)), k=.010)
g_ = mesh(F_(fr_), plastic('#a3142c', .18), h=.0029, tris=1800); [g_.paint(F_(Sym(Ball((ex + .145 + .012 * i, gy, ez + .068 + .010 * i), .0075))), metal('#f2efe6', .1), .0014, .0006) for i in range(2)]; m.add(g_, weights='DEF-head', density=2.4)
for s in (1, -1): m.add(P_([ball((.375 * s, .02, -.155), .026, Material(plastic('#f2ebe0', .12).shade), 12), ball((.375 * s, .02, -.115), .010, metal('#d0a040', .25), 8)]), weights='DEF-head')
# beehive: wound tiers and a swept fringe
bee = U(Ball((0, .07, .20), (.375, .420, .300)), Ball((0, .10, .40), (.315, .345, .260)), Ball((0, .13, .60), (.250, .270, .220)), Ball((0, .15, .77), (.160, .170, .130)), Ball((0, .30, -.02), (.300, .230, .260)), k=.10); bee = Cut(bee, Fn(lambda P: np.maximum(P[:, 2] - .125 - .55 * np.abs(P[:, 0]) * 0 + (P[:, 1] + .10) * .55, P[:, 1] - .02) , (-.5, -.6, -.5), (.5, .02, .4)), k=.03)
def wind(P): a = np.arctan2(P[:, 0], -(P[:, 1] - .10)); t = P[:, 2] / .200 + a / 6.2832; return .020 * (1 - np.abs(np.sin(math.pi * t)) ** .55) * smooth(P[:, 2], .22, .34) - .010 * noise(P * [1, 1, 3.2] + .06 * np.stack([a, a, a], 1), 16, 3)
def flowb(P): x, y = P[:, 0], P[:, 1] - AT[1] - .10 * SZ; return np.stack([-y, x, .30 * np.hypot(x, y)], 1)
def windb(P, st): x, y = P[:, 0], P[:, 1] - AT[1] - .10 * SZ; a = np.arctan2(x, y); return np.stack([np.hypot(x, y) / st, a * .075 / st, P[:, 2] + .0085 * a], 1)
flowb.warp = windb
hv = mesh(F_(Disp(bee, wind)), hair('#a79bb4', '#f1e9f4', ((0, .4, 1), flowb, lambda P: smooth(P[:, 2], AT[2] + .20 * SZ, AT[2] + .34 * SZ))), h=.0052, tris=3600); m.add(hv, weights='DEF-head', density=1.5)
T = []
for i, x in enumerate(np.linspace(-.24, .24, 9)): T += tufts(U(hd.bald, bee, k=.02), [(x, -1, .235 + .03 * math.cos(x * 5))], (0, 1, 0), lambda P, x=x: A((.55 + x, .10, .55 - .9 * abs(x))), .24, .060, .30, .02, .55, 40 + i, 4, .05, .55)
for i, (y, z) in enumerate(((-.17, .13), (-.10, .10), (-.02, .16))): T.append(Sym(U(*tufts(U(hd.bald, bee, k=.02), [(1, y, z)], (-1, 0, 0), lambda P: A((.0, .8, .45)), .22, .058, .28, 0, .55, 60 + i, 4, .05, .5))))
T.append(Sym(strand([(.335, -.10, .05), (.375, -.12, -.03), (.365, -.10, -.10), (.385, -.135, -.15), (.375, -.17, -.13)], .018, .006, .7)))
m.add(mesh(F_(Many(T, .020)), LI, h=.0046, tris=1900), weights='DEF-head', density=1.5)
pinm = X(pin, scale=(1, .10, 1)); m.add(mesh(X(U(Ball((0, 0, -.040), .036), Ball((0, 0, .020), .022), Ball((0, 0, .058), .021), k=.03), (AT[0] + .068, AT[1] - .052, AT[2] + .115), .62, (0, 28, 0)), paint('#efe6d2', .22, .2, '#b98a55', 0), h=.0034, tris=300), weights='DEF-head')
m.finish(face=.52)
