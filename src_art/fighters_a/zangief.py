"""ZANGIEF - mountain of a wrestler: mohawk, beard, chest fur, scars, red trunks with gold trim, laced boots, studded wristbands."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK, HR = '#c4835c', '#3a2013'
rig = Rig(hip_z=.98, spine=(1.10, 1.28, 1.47), neck=1.70, head=1.79, top=2.10, shoulder=(.325, .02, 1.60), elbow=.67, wrist=.97, hip_x=.155, knee_z=.55, ankle_z=.12,
          hand=1.72, foot=.21, arm_r=.13, leg_r=.14, head_y=-.05, finger_fat=1.12, neck_y=-.01)
m = Model('zangief', rig)

# ---- body
trunk = torso([(.88, .185, .155, .0), (.99, .215, .175, .0), (1.14, .200, .165, -.01), (1.32, .250, .185, .0), (1.50, .315, .195, .01), (1.62, .255, .160, .02), (1.70, .150, .125, .01), (1.80, .118, .118, -.02)], cap=.6)
bulk = [Sym(Ball((.215, .06, 1.48), (.115, .12, .24), (0, 14, 0))),                            # lats
        Sym(Cap((.06, .045, 1.80), (.28, .045, 1.67), .060, .075)),                               # traps
        Ball((0, -.055, 1.13), (.165, .150, .165)),                                              # strong belly
        Sym(Ball((.10, .10, 1.42), (.115, .085, .22))), Sym(Ball((.095, .085, .97), (.125, .125, .135)))]   # back, seat
body = U(trunk, *bulk, *both(lambda s: legs(rig, s, .148, .092, .068, 1.05)), k=.07)
body = U(body, *both(lambda s: muscles_arm(rig, s, .128, 1.05)), k=.055)
body = U(body, *muscles_chest(rig, .30, 1.505, -.135, .135), k=.03)
body = U(body, *[Sym(Ball((.062, -.158 - .012 * (1.5 - abs(i - 1.5)), 1.32 - i * .085), (.066, .040, .046))) for i in range(4)], k=.035)
body = U(body, Sym(Ball((.205, -.10, 1.22), (.055, .070, .13), (0, 12, 0))), Sym(Cap((.03, -.125, 1.655), (.27, -.035, 1.69), .017, .015)), k=.05)   # flanks, collar bones
body = Cut(body, Ball((0, -.225, 1.125), (.014, .03, .016)), k=.014)
body = U(body, *both(lambda s: hand(rig, s, 1.12, thick=1.15)), k=.02)

b = mesh(Cut(body, Below(.30)), skin(SK, .50, blotch=1.2), h=.0085, tris=9600)
hands_detail(b, rig)
fluff = Fn(lambda P: np.where(P[:, 1] < 0, np.maximum(np.abs(P[:, 0]) - np.interp(P[:, 2], [.98, 1.18, 1.30, 1.42, 1.50, 1.60, 1.66], [.035, .030, .045, .150, .205, .120, .0]), np.abs(P[:, 2] - 1.32) - .34) * .5 + .030 * (noise(P, 26, 3) - .5) + .02 * (noise(P, 90, 5) - .5), .2))
b.paint(fluff, fur('#4a2918', '#7d4d2e', (0, 0, -1), .75, 1.3, 230), .004, .018)
arms_h = Fn(lambda P: np.maximum(np.abs(np.abs(P[:, 0]) - .78) - .07, .012 - (P[:, 2] - 1.60) * .45) + .06 * (noise(P, 45, 8) - .5))
b.paint(arms_h, fur('#7a4a30', '#a8714c', (1, 0, -.3), .7, .5, 260), .001, .03)
for c, r_, w in (((.17, -.27, 1.47), (0, 38, 0), .085), ((-.20, -.27, 1.40), (0, -30, 0), .075), ((-.16, -.27, 1.20), (0, 55, 0), .06), ((.60, -.10, 1.62), (0, 70, 0), .05), ((.13, -.2, .74), (0, 65, 0), .06)):   # bear scars
    for d in (-.032, 0, .032): b.paint(X(Ball((0, 0, 0), (.0058, .16, w)), A(c) + A((d, 0, d * .4)), 1, r_), skin('#e0a78a', .36, .3), .0016, .0016)
b.paint(Sym(Ball((.165, -.265, 1.468), (.021, .06, .019))), skin('#8d4a38', .5), .0025, .002)
m.add(b)

# ---- trunks with gold piping and a heavy belt
line = lambda P: P[:, 2] - (.845 + .20 * np.clip(np.abs(P[:, 0]) - .09, 0, 1) + .10 * smooth(np.abs(P[:, 0]), .10, .24))
tr = And(Off(body, .012), Below(1.055), Fn(lambda P: -line(P)), Fn(lambda P: np.abs(P[:, 0]) - .4), k=.008)
tr = Disp(tr, add_folds(limb_folds((.12, 0, .80), (.12, 0, 1.05), [(.5, 30, 4, .011)], .005), limb_folds((-.12, 0, .80), (-.12, 0, 1.05), [(.5, -30, 4, .011)], .005)))
t = mesh(tr, cloth('#a3161c', 'plain', rough=.62, wrinkle=.0010, wear=.35), h=.006, tris=3400, lo=(-.33, -.27, .78), hi=(.33, .28, 1.07))
t.paint(Fn(lambda P: np.abs(line(P) - .014) - .012), cloth('#d9a02c', 'rib', .005, .5, 0), .0025); t.stitch(Fn(lambda P: line(P) - .034), '#e8c66a', 'x', pitch=.010)
m.add(t)
belt = And(Shell(Off(body, .008), .016), Above(1.028), Below(1.100), k=.008)
be = mesh(belt, leather('#3a2016', .42, 1.2), h=.006, tris=1700, lo=(-.32, -.3, 1.0), hi=(.32, .3, 1.12)); be.stitch(Fn(lambda P: P[:, 2] - 1.037), '#c79a4e'); be.stitch(Fn(lambda P: P[:, 2] - 1.091), '#c79a4e')
yb = float(surf(belt, (0, -1, 1.064), (0, 1, 0))[0][0, 1])
plate = U(X(Cyl((0, .006, 0), (0, -.014, 0), .062, .005), scale=(1.18, 1, 1)), X(Torus((0, -.014, 0), .054, .007, (90, 0, 0)), scale=(1.18, 1, 1)))
star = Poly([(.036 * (1 if i % 2 == 0 else .42) * math.sin(i * math.pi / 5), .036 * (1 if i % 2 == 0 else .42) * math.cos(i * math.pi / 5)) for i in range(10)], .022, (0, -.016, 0), round=.002)
bk = mesh(X(U(plate, star), (0, yb, 1.062)), metal('#d6a13c', .28), h=.0035, tris=800); bk.paint(X(Off(star, .002), (0, yb, 1.062)), paint('#a3161c', .3, .6, '#d6a13c'), 0); m.add(be, bk, weights='DEF-hips')

# ---- boots
def boot(s):
    a = rig.J['DEF-foot.L']; out = shoe(rig, 1, .37, .072, .118, 1.08, .03, 7, mat_=leather('#8e1a1a', .42, 1.), sole_mat=rubber('#1c1819'), h=.0065, tris=1500, laces=False)
    shaft = leg(rig, 1, [(1.13, .108, .118, .004, .012), (1.35, .112, .128, .006, .018), (1.65, .094, .105, .002, .016), (2, .082, .098, 0, .008), (2.12, .080, .098)], cap=.12)
    shaft = Disp(shaft, add_folds(limb_folds((a[0], .02, .10), (a[0], .02, .46), [(.22, 0, 4, .012), (.2, 180, 3, .012), (.6, 60, 2, .016)], .006)))
    cuff = And(Off(shaft, .010), Above(.415), Below(.462), k=.01); sh = mesh(U(And(shaft, Below(.455), k=.012), cuff, k=.004), leather('#8e1a1a', .42, 1.), h=.0075, tris=1500)
    sh.paint(Off(cuff, .004), cloth('#d9a02c', 'rib', .006, .55, 0), .001); sh.stitch(Fn(lambda P: P[:, 2] - .408), '#d9a02c', 'x', pitch=.012)
    tongue = Fn(lambda P: np.where(P[:, 1] < a[1], np.abs(P[:, 0] - a[0]) - .026, .2)); sh.paint(tongue, leather('#d9a02c', .5), -.002, .002)
    for i in range(7):
        z = .165 + i * .036; F_ = shaft; P1, N1 = surf(F_, [(a[0] + dx, -1, z + dz) for dx, dz in ((-.037, 0), (0, .016), (.037, .032))], (0, 1, 0)); P2, N2 = surf(F_, [(a[0] + dx, -1, z + dz) for dx, dz in ((.037, 0), (0, .018), (-.037, .032))], (0, 1, 0))
        out += [tube(P1 + N1 * .004, .0048, cloth('#efe2c4', 'twill', .004, wrinkle=0), 5, 2), tube(P2 + N2 * .007, .0048, cloth('#efe2c4', 'twill', .004, wrinkle=0), 5, 2)]
    out.append(sh); return out if s > 0 else [p.mirrored() for p in out]
for s in (1, -1): m.add(boot(s))

# ---- wristbands
def band(s):
    x0, x1 = .835, .965; w = And(Off(body, .013), Half((x0, 0, 0), (-1, 0, 0)), Half((x1, 0, 0), (1, 0, 0)), k=.012); out = []
    p = mesh(w, leather('#8e1a1a', .45), h=.006, tris=1000, lo=(x0, -.15, 1.45), hi=(x1, .17, 1.75)); e = lambda c: Fn(lambda P: np.abs(P[:, 0] - c) - .009)
    p.paint(U(e(x0 + .012), e(x1 - .012)), cloth('#d9a02c', 'rib', .006, .55, 0), .003); out.append(p)
    ang = np.arange(12) * math.pi / 6; d = np.stack([ang * 0, np.cos(ang), np.sin(ang)], 1); P, N = surf(w, A((.90, .02, 1.60)) + d * .3, -d)
    out += [lathe([(-.004, .0125), (.003, .0125), (.009, .008), (.0115, 0)], metal('#d6a13c', .3), q, n, 10, 60) for q, n in zip(P, N)]
    for q in out: q.weights = 'DEF-forearm.L'
    return out if s > 0 else [q.mirrored() for q in out]
for s in (1, -1): m.add(band(s))

# ---- head
AT, SZ = (0, -.055, 1.945), .325; F_, P_ = place(AT, SZ)
hd = Head(jaw=1.20, chin=1.25, cheek=1.25, brow=1.5, crown=.88, eye=(.145, .035, .072), upper=.18, lower=-.45, tilt=16, nose_size=.150, nose_wide=1.12, nose_hook=.25, nose_z=-.13, mouth=(.110, -.285, -.25), lip=.95, ear_size=.13, folds=1.)
h = mesh(F_(hd.skin), skin(SK, .50, blotch=1.5), h=.0042, tris=5400); h.paint(F_(Off(hd.lips, .003)), skin('#a85a48', .42), 0, .0015)
beardmask = Fn(lambda P: np.maximum(P[:, 2] - np.interp(P[:, 1], [-.42, -.30, -.20, -.10, -.02, .02], [-.30, -.23, -.19, -.13, -.02, .06]) + .035 * (noise(P, 14, 2) - .5), P[:, 1] - np.interp(P[:, 2], [-.3, -.18, -.1], [.2, .10, .03])))
h.paint(X(beardmask, AT, SZ), fur(HR, '#6d3f22', (0, 0, -1), .75, .9), .002, .006)
h.paint(X(Fn(lambda P: np.where(P[:, 2] > .36, np.abs(P[:, 0]) - .125 + .03 * (noise(P, 16, 3) - .5), .3)), AT, SZ), fur(HR, '#6d3f22', (0, 1, 0), .75, .7), .001, .006)
for z in (0, .05): h.paint(F_(X(Ball((0, 0, 0), (.007, .3, .11)), (.235 + z * .8, -.35, .02), 1, (0, 14, 0))), skin('#e0a78a', .36, .3), .002, .0012)
m.add(h, density=2.6, weights='DEF-head'); m.add(P_(hd.eyes('#5b88a8', .036, .015)), weights='DEF-head')
hm = hair(HR, '#7a4526', (0, .1, 1)); g = np.random.default_rng(4)
m.add(mesh(F_(hd.brows(.050, .035, .045, .035, 1.85)), hair(HR, '#6d3f22', (1, 0, .3)), h=.0032, tris=900), weights='DEF-head', density=2)
# mohawk: overlapping blades from the forehead to the nape
MO = []
for i in range(17):
    t = i / 16; a = math.radians(-52 + 176 * t); d = A((0, math.sin(a), math.cos(a)))
    for x in (-.055, 0, .055):
        hgt = (.30 - .16 * t ** 1.6 + .03 * math.sin(i * 2.1)) * (1 if x == 0 else .82)
        MO += tufts(hd.bald, A((x, .08, .12)) + d, -d, lambda P, d=d, x=x: A((x * 1.2, d[1] + .42, d[2] + .12)), hgt, .070, 1., 0, .62, i * 3 + int(x * 100) + 9, 4, .05, .5)
m.add(mesh(F_(Many(MO, .035)), hm, h=.0050, tris=2200), weights='DEF-head', density=1.6)
# beard: long tufts from the jaw line, plus a moustache
B = []
for row, (zz, L, r_, lift) in enumerate(((-.15, .15, .050, .16), (-.27, .19, .056, .25), (-.38, .24, .062, .36), (-.455, .26, .060, .30))):
    n = 13 - row
    for i in range(n):
        a = math.radians(-100 + 200 * i / (n - 1)); fr = 1 - abs(a) / 1.75
        if row == 0 and (abs(a) < .95 or abs(a) > 1.45): continue
        if row == 1 and abs(a) < .62: continue
        if row == 2 and abs(a) < .20: L_ = L * .8
        else: L_ = L * (.75 + .45 * fr)
        d = A((math.sin(a), -math.cos(a), 0)); B += tufts(hd.bald, A((0, -.02, zz)) + d, -d, lambda P, d=d: A((d[0] * .10, d[1] * .30, -1)), L_, r_, lift, 0, .6, 40 * row + i, 4, .07, .4)
P0 = [(x, z) for x, z in ((.035, -.215), (.080, -.225), (.120, -.245), (.150, -.275))]
MU = []
for i, (x, z) in enumerate(P0): MU += tufts(hd.bald, [(x, -1, z)], (0, 1, 0), lambda P, i=i: A((.95, .10, -.55 - .15 * i)), .15, .040, .35, .05, .62, 70 + i, 4, .02, .3)
B.append(Sym(U(*MU, k=.02)))
m.add(mesh(F_(Many(B, .022)), hair(HR, '#7a4526', (0, 0, -1)), h=.0045, tris=3200), weights='DEF-head', density=1.6)
m.finish()
