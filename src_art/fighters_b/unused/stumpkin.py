"""STUMPKIN: a grumpy old tree stump on root feet. The trunk is his head and chest; moss beard, knothole eyes, one hopeful sprig on top."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from fb import *
rig = Rig(hip_z=.46, spine=(.54, .64, .74), neck=.86, head=.92, top=1.42, shoulder=(.36, .03, .84), elbow=.66, wrist=.96, hip_x=.19, knee_z=.29, ankle_z=.10, hand=2.0, foot=.20,
          arm_r=.075, leg_r=.10, finger_fat=1.1, curl=(12, 24, 20), finger_len=1.0)
m = Fighter('stumpkin', rig)
BK = bark(); BA = bark('#75563c', axis=0, size=.7, moss=.45); BL = bark('#6a4c34', size=.75, moss=.3); IN = plain('#1a0f0a', .8)
def TW(P, r):   # the trunk bends low down, the face stays in one piece; limbs as usual
    W = r.weights(P); z = P[:, 2]; o = {k: v for k, v in W.items() if any(q in k for q in ('arm', 'hand', 'f_', 'thumb', 'thigh', 'shin', 'foot', 'toe'))}; k = np.clip(1 - sum(o.values()), 0, 1)
    for b, e in zip(('DEF-hips', 'DEF-spine.001', 'DEF-spine.002', 'DEF-spine.003', 'DEF-head'), (.44, .52, .60, .68, 9)): t = smooth(z, e, e + .11); o[b] = k * (1 - t); k = k * t
    return o
trunk = torso([(.36, .30, .27), (.46, .385, .34), (.58, .37, .335), (.75, .355, .32), (.95, .345, .315), (1.15, .36, .33), (1.30, .385, .35), (1.40, .39, .355)], cap=.12)
def flute(P): a = np.arctan2(P[:, 1], P[:, 0]); return -.017 * np.sin(a * 7 + 1.2 * np.sin(2 * a + 1) + 2 * P[:, 2]) - .010 * np.sin(a * 13 + 4 * P[:, 2] + 2)
trunk = Disp(trunk, flute)
top = Fn(lambda P: P[:, 2] - (1.345 + .055 * np.sin(P[:, 0] * 7 + 1) + .05 * P[:, 1] + .05 * np.maximum(np.sin(np.arctan2(P[:, 1], P[:, 0]) * 9), 0) ** 3 * smooth(np.hypot(P[:, 0], P[:, 1]), .27, .35)))
bowl = Fn(lambda P: np.maximum(np.hypot(P[:, 0], P[:, 1] * 1.09) - .318, 1.315 + .055 * np.sin(P[:, 0] * 7 + 1) + .05 * P[:, 1] - P[:, 2]))
# face, modelled straight in metres. y of the bark is about -.32
E = dict(at=(.125, -.285, 1.085), r=.070); ey = Sym(Ball((.125, -.32, 1.085), (.082, .06, .078)))
browf = Sym(Loft([((.018, -.345, 1.115), .030, .035), ((.09, -.372, 1.150), .044, .045), ((.19, -.330, 1.195), .042, .042), ((.27, -.24, 1.23), .02, .025)], side=(0, 0, 1)))
bag = Sym(Loft([((.055, -.335, 1.035), .012, .02), ((.125, -.352, 1.002), .017, .024), ((.20, -.30, 1.02), .012, .018)], side=(0, 0, 1)))
nose_ = U(Loft([((.0, -.30, 1.09), .040, .045), ((.004, -.40, 1.02), .050, .050), ((.012, -.475, .985), .058, .052), ((.014, -.50, .98), .050, .046)], cap=.35), Ball((-.045, -.37, .975), (.032, .04, .03)), Ball((.055, -.37, .975), (.032, .04, .03)), k=.03)
mouth = Loft([((-.215, -.29, .800), .012, .10), ((-.12, -.32, .845), .036, .10), ((0, -.335, .862), .046, .10), ((.12, -.32, .858), .040, .10), ((.225, -.28, .835), .012, .10)], side=(0, 0, 1), cap=.4)
lipl = Loft([((-.20, -.315, .765), .018, .03), ((0, -.355, .788), .034, .038), ((.20, -.31, .790), .018, .03)], side=(0, 0, 1)); cheek = Sym(Ball((.235, -.265, .935), (.075, .06, .06)))
def arm_(s):
    a = arm(rig, s, [(-.35, .13, .14), (0, .095, .10), (.35, .068, .070, .01, .012), (.7, .072, .072, -.008, -.006), (1, .082, .085), (1.3, .088, .086, .008, .006), (1.7, .074, .070), (2, .070, .062)])
    kn = U(Ball((s * .66, .085, .87), (.045, .04, .05)), Ball((s * .50, -.02, .905), (.04, .03, .03)), Cap((s * .56, .05, .90), (s * .53, .09, 1.02), .026, .015), k=.02); return U(a, kn, k=.03)
def leg_(s):
    f = [leg(rig, s, [(-.3, .13, .14), (.3, .118, .125), (1, .098, .105), (1.6, .105, .115), (1.95, .115, .12)])]
    for x0, x1, y1, r in ((-.02, -.115, -.21, .036), (.0, -.035, -.285, .042), (.02, .06, -.29, .044), (.05, .165, -.22, .040), (.06, .20, -.02, .036), (-.02, .03, .19, .042), (.05, .13, .13, .032)):
        k = smooth(np.array(-y1), -.1, .3); f.append(Loft([((s * (.19 + x0 * .5), y1 * .08 + .01, .15), r * 1.4, r * 1.3), ((s * (.19 + (x0 + x1) * .5), y1 * .55, .078), r * 1.12, r * 1.05), ((s * (.19 + x1 * .95), y1 * .9, .034), r * .85, r * .8), ((s * (.19 + x1 * 1.12), y1 * 1.08, .022), r * .40, r * .45)], sub=4))
    return Cut(U(*f, k=.03), Below(0.))
body = U(trunk, k=0); body = U(body, browf, bag, nose_, lipl, cheek, k=.035); body = Cut(body, mouth, k=.02); body = Cut(body, ey, k=.02); body = U(body, U(*both(arm_)), k=.06); body = U(body, U(*both(leg_)), k=.055); body = Cut(Cut(body, Fn(lambda P: -top(P))), bowl, k=.008)
b = m.add(mesh(body, BK, h=.0088, tris=13500, sharp=60, density=1.1), weights=TW)[0]
b.paint(Fn(lambda P: .43 - np.abs(P[:, 0]) + .12 * smooth(P[:, 2], .98, 1.05)), BA, 0, .03); b.paint(Fn(lambda P: P[:, 2] - .36), BL, 0, .03)
b.paint(Fn(lambda P: np.maximum(bowl(P) - .012, 1.27 - P[:, 2])), rings('#b98a4c', '#7a4a22', (.03, .02), .034), 0, .003); b.paint(Off(mouth, .004), IN, 0, .006)
for s in (1, -1):
    h_ = m.add(mesh(And(U(hand(rig, s, 1.08, .009, 1.15), Cap((s * .90, .03, .84), (s * .98, .03, .84), .068, .060), k=.03), Half((s * .925, 0, 0), (-s, 0, 0))), BA, h=.0068, tris=2900, density=1.2))[0]
m.add(cyl((.014, -.505, .981), (.0145, -.527, .978), .0385, rings('#c99a5c', size=.05), n=14, bevel=.006), weights='DEF-head')
ex = [mesh(Cut(Sym(And(Ball(E['at'], .088), U(Half((.125, -.3, 1.108), (.26, 0, -1)), Half((.125, -.3, 1.046), (-.1, 0, 1))))), Sym(Ball(E['at'], .071))), BA, h=.006, tris=900)]
ex += eyes(**E, iris_r=.036, pupil=.015, col='#c98a1c', white='#e6d9a8', look=(0, .003), turn=8, density=3); m.add(*ex, weights='DEF-head')
r_ = np.random.default_rng(5); T_ = []
for i, x in enumerate(np.linspace(-.165, .165, 8)):
    if i == 5: continue
    up = i % 2 == 0; yy = -.292 + .9 * x * x; T_.append(box((x, yy, (.884 if up else .806) + .06 * x + r_.uniform(-.006, .006)), (.040 + r_.uniform(-.006, .006), .035, .058), wood('#c9a873', '#8a6539', 2), .008, (0, r_.uniform(-9, 9), 0)))
m.add(*T_, weights=TW)
# moss beard and brows: many small hanging tufts
M_ = fur('#4c5f22', '#93a043', (0, .1, -1), .95, .8); tf = []
for i in range(46):
    x = r_.uniform(-.24, .24); z = .755 - .20 * (x / .24) ** 2 * -1 * .35 - r_.uniform(0, .10); y = -.335 + .85 * x * x + .02; L = r_.uniform(.10, .19) * (1.15 - 2.2 * abs(x)); tf.append(strand([(x, y, z), (x * 1.04 + r_.uniform(-.012, .012), y - .035, z - L * .5), (x * .98 + r_.uniform(-.02, .02), y - .022, z - L)], r_.uniform(.022, .032), .004, .6, sharp=2))
m.add(mesh(U(*tf, k=.010), M_, h=.0068, tris=3400), weights=TW)
bt = [strand([(s * (.06 + .035 * i), -.375 + .010 * i + .02 * (i > 3), 1.150 + .011 * i), (s * (.085 + .037 * i), -.405 + .013 * i, 1.158 + .014 * i), (s * (.125 + .040 * i), -.395 + .020 * i, 1.140 + .020 * i)], .023, .004, .7) for i in range(6) for s in (1, -1)]; m.add(mesh(U(*bt, k=.008), M_, h=.006, tris=1300), weights='DEF-head')
# shelf mushrooms, sprig with leaves
CAP = Material(lambda P, N, ao, cu: (tk._dirt(tk._lerp(np.repeat(rgb('#a8452a')[None], len(P), 0) * (.8 + .4 * fbm(P, 25, 2, 3))[:, None], rgb('#eadcb8'), np.clip(smooth(-N[:, 2], -.1, .2) + smooth(noise(P, 55, 4), .76, .80), 0, 1)), ao, .4), .45, 0., None), lambda P, N: .001 * fbm(P, 60, 2, 2))
for (x, y, z), r, b_ in (((.285, .23, 1.16), .105, 'DEF-head'), ((.33, .17, 1.065), .075, 'DEF-head'), ((.24, .29, 1.055), .062, 'DEF-head'), ((-.35, .15, .66), .075, 'DEF-spine.001'), ((-.32, .21, .59), .055, 'DEF-spine.001')):
    m.add(mesh(Cut(Ball((x, y, z), (r, r, r * .52)), Ball((x, y, z - r * .55), (r * .95, r * .95, r * .45)), k=.01), CAP, h=.007, tris=360), weights=TW)
sp = [(.05, .04, 1.30), (.055, .04, 1.42), (.035, .03, 1.52), (.05, .02, 1.61)]; TWG = bark('#7d6a3f', size=.3, moss=0); LF = Material(lambda P, N, ao, cu: (rgb('#5f9a2e') * (.7 + .5 * fbm(P, 30, 2, 2) + .25 * np.clip(cu, -1, 1))[:, None], .5, 0., None), lambda P, N: .0012 * ridge(P, 60, 1, 3))
m.add(tube(sp, .017, TWG, 8, 4, .008), tube([(.04, .032, 1.49), (.0, .02, 1.53), (-.03, .015, 1.55)], .010, TWG, 6, 3, .006), weights='DEF-head')
def leaf(at, yaw, pitch, L):
    def f(u, v): t = v; w = L * .36 * np.sin(np.pi * np.clip(t, .02, .985) ** .8); x = (u - .5) * 2 * w; return np.stack([x, -t * L, L * (.10 * np.sin(t * 3) - .16 * t * t) + .25 * np.abs(x)], 1)
    return sheet(f, 5, 8, LF, .005).turn(pitch, 0, yaw).move(*at)
m.add(leaf((.05, .02, 1.60), 20, -30, .20), leaf((.05, .02, 1.60), 150, -20, .17), leaf((-.03, .015, 1.55), -75, -15, .16), leaf((.05, .02, 1.605), 265, -45, .11), weights='DEF-head')
m.finish(face=.85)
