"""PROOF - a dough golem out of the bar's cellar: rising belly, scored crust on back, shoulders and fists, tiny head, huge grin, barrel hoops for a belt."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

rig = Rig(hip_z=.80, spine=(.98, 1.22, 1.46), neck=1.70, head=1.76, top=2.02, shoulder=(.44, .02, 1.52), elbow=.86, wrist=1.22, hip_x=.20, knee_z=.44, ankle_z=.13,
          hand=2.45, foot=.24, arm_r=.17, leg_r=.17, head_y=-.20, neck_y=-.10, finger_fat=1.25, finger_len=.80, curl=(16, 26, 22))
m = Model('proof', rig)
def _doughm(c, crumb=1.):
    c, w = rgb(c), rgb('#fbf3e2')
    def sh(P, N, ao, cu):
        n = fbm(P, 7, 3, 2); f = smooth(fbm(P, 34, 3, 6) + .35 * N[:, 2] * .5 + .15 * np.clip(cu, 0, 1), .50, .78); C = c * (.88 + .22 * n)[:, None]; C = C + (rgb('#d79a5c') - C) * (.55 * smooth(n, .55, .75) + .30 * (1 - ao))[:, None]; C = C + (w - C) * (f * .65)[:, None]
        return C * (.55 + .45 * ao)[:, None], .62 + .30 * f, 0., None
    def h(P, N): a = noise(P, 42, 3); return .0016 * fbm(P, 50, 3, 4) - .0045 * crumb * smooth(a, .80, .93)
    return Material(sh, h)
def _crust(dark=0.):
    a, b, d, w = rgb('#c77f35'), rgb('#7a3b14'), rgb('#2c140a'), rgb('#f6ead0')
    def sh(P, N, ao, cu):
        n = fbm(P, 11, 4, 3); C = a + (b - a) * np.clip(smooth(n, .30, .62) + dark, 0, 1)[:, None]; C = C + (d - C) * (smooth(n + .3 * np.clip(cu, 0, 1), .62, .85) * .8)[:, None]; f = smooth(fbm(P, 28, 3, 9) + .30 * N[:, 2], .62, .85); C = C + (w - C) * (f * .75)[:, None]
        return C * (.5 + .5 * ao)[:, None], np.clip(.42 + .30 * n + .3 * f, 0, 1), 0., None
    return Material(sh, lambda P, N: .0032 * ridge(P, 34, 3, 5) ** 2 + .0010 * noise(P, 170, 6))
DO, CRU = _doughm('#e9cda0'), _crust()

trunk = torso([(.56, .240, .215, .02, 2.2), (.72, .355, .320, -.02, 2.2), (.92, .425, .420, -.07, 2.2), (1.12, .440, .440, -.085, 2.2), (1.34, .430, .365, -.045, 2.2), (1.54, .390, .270, .02, 2.2), (1.70, .270, .220, -.01, 2.2), (1.80, .17, .17, -.09, 2.2)], cap=.7)
sag = [Sym(Ball((.20, -.255, 1.42), (.205, .125, .135), (0, 8, 14))), Sym(Ball((.33, -.06, .86), (.15, .24, .10))), Ball((0, .17, 1.52), (.36, .16, .22)), Sym(Ball((.14, .22, .72), (.19, .16, .15)))]
lg = lambda s: leg(rig, s, [(0, .205, .215), (.4, .200, .205, .010), (.8, .165, .170, .006), (1, .150, .158), (1.25, .165, .175, .004, .01), (1.7, .150, .165, 0, .005), (2, .150, .185, 0, -.02)], .6)
arm_ = lambda s: U(arm(rig, s, [(0, .185, .195), (.3, .180, .190, 0, .0), (.75, .138, .140), (1, .125, .125), (1.35, .178, .172, 0, -.012), (1.7, .160, .150, 0, -.008), (2, .110, .100)], .7), Ball((s * .52, -.03, 1.56), (.17, .16, .16)), k=.06)
feet = [U(Ball((s * .20, -.075, .060), (.150, .215, .085)), *[Ball((s * (.115 + .058 * i), -.250 + .013 * abs(i - 1.) ** 2, .045), (.036, .050, .042)) for i in range(4)], k=.022) for s in (1, -1)]
F0 = U(trunk, *sag, *both(lg), *feet, k=.08); F0 = U(F0, *both(arm_), k=.09); rolls = lambda P: -.012 * np.cos(np.clip((P[:, 2] - .95) / .11, -1.6, 1.6) * math.pi) * smooth(P[:, 1], -.1, .1) * 0 - .010 * (fbm(P, 6, 2, 3) - .5)
F0 = Disp(F0, rolls); F0 = Cut(F0, Sym(Loft([((.18, -.60, .845), .02, .012), ((.33, -.40, .83), .03, .014), ((.47, -.10, .86), .03, .010)])), Ball((0, -.545, 1.10), (.030, .04, .026)), k=.05); full = And(U(F0, *both(lambda s: hand(rig, s, 1.32, .010, 1.4)), k=.045), Above(0), k=.01)
b = mesh(full, DO, h=.0125, tris=11500); hands_detail(b, rig, '#c98a4a', 1.6); m.add(b, density=.9)

# ---- crust plates: baked shell with deep scores that show the crumb
def plate(region, thick, h, tris, scores, name=None, dk=0., k=.02):
    f = And(Off(F0, thick), region, k=k); f = Disp(f, lambda P: -.010 * fbm(P, 13, 3, 8)); s = U(*[Fn(g) for g in scores]); f = Cut(f, Fn(lambda P: np.maximum(s.f(P), -(F0.f(P) - thick * .35))), k=.010); p = mesh(f, _crust(dk), h=h, tris=tris); p.paint(Fn(lambda P: np.maximum(s.f(P) - .006, F0.f(P) - thick * .80)), DO, 0, .005); return p
wv = lambda P, s=0: .030 * (noise(P, 6, s) - .5)
back_r = Fn(lambda P: np.maximum(np.hypot((P[:, 0]) / .43, (P[:, 2] - 1.42) / .42) * .42 - .40 + wv(P, 3) * 1.6, .03 - P[:, 1]), (-.55, 0, .9), (.55, .6, 1.95))
m.add(plate(back_r, .042, .0125, 3600, [lambda P, i=i: np.abs(P[:, 2] - 1.42 - .13 * i - .55 * (np.abs(P[:, 0]) - .12) + wv(P, 5)) - .017 for i in (-2, -1, 0, 1, 2)]), density=.9)
for s in (1, -1):
    sr = Fn(lambda P, s=s: np.maximum(np.linalg.norm((P - A((s * .53, .0, 1.62))) / A((.215, .25, .175)), axis=1) * .19 - .19 + wv(P, 7), -9), (s * .53 - .25, -.3, 1.4), (s * .53 + .25, .3, 1.85)); m.add(plate(sr, .040, .0105, 1700, [lambda P, i=i, s=s: np.abs(s * P[:, 0] - .54 - .075 * i + .35 * P[:, 1] + wv(P, 9)) - .013 for i in (-1.5, -.5, .5, 1.5)]))
    ar = Fn(lambda P, s=s: np.maximum(np.abs(s * P[:, 0] - 1.03) - .125 + wv(P, 11), .015 - (P[:, 2] - 1.52) * .9 - .4 * (P[:, 1] - .02)), (s * 1.03 - .2, -.25, 1.4), (s * 1.03 + .2, .3, 1.75)); m.add(plate(ar, .026, .0100, 1200, [lambda P, i=i, s=s: np.abs(s * P[:, 0] - 1.03 - .070 * i + .5 * P[:, 1] + wv(P, 13)) - .010 for i in (-1, 0, 1)], dk=.15))
    kr = Fn(lambda P, s=s: np.linalg.norm((P - A((s * .20, -.16, .455))) / A((.105, .12, .10)), axis=1) * .10 - .10 + wv(P, 15) * .6, (s * .2 - .15, -.35, .3), (s * .2 + .15, 0, .6)); m.add(plate(kr, .024, .0100, 700, [lambda P, s=s: np.abs(P[:, 0] - s * .20 + .4 * (P[:, 2] - .45)) - .009]))

# ---- barrel hoops, flour-sack loincloth, rope
IR = metal('#5a554f', .5, 1., .9); IR2 = _r = None
for z, r_, w in ((.700, .010, .026), (.775, .012, .022)):
    hp = And(Shell(Off(F0, .008), .013), Fn(lambda P, z=z, w=w: np.abs(P[:, 2] - z - .10 * P[:, 1] * .3) - w), k=.004); q = mesh(hp, IR, h=.0098, tris=1500, lo=(-.5, -.52, z - .12), hi=(.5, .42, z + .12)); rust = Fn(lambda P: .055 * (.50 - fbm(P, 16, 3, 4))); q.paint(rust, stone('#7d4526', .95, .15), .0004, .006); m.add(q)
    P1, N1 = surf(hp, [(x, -1, z) for x in (-.040, .040)], (0, 1, 0)); m.add([ball(p + n * .002, (.012, .008, .012), IR, 10) for p, n in zip(P1, N1)])
clo = U(torso([(.30, .275, .300, -.045, 2.2), (.50, .275, .310, -.045, 2.2), (.70, .345, .325, -.025, 2.2), (.80, .37, .36, -.05)], cap=.2), Off(F0, .006), k=.04); clo = Disp(clo, hem_folds((0, 0, 0), 9, .016, .70, .36, .4, 12))
sk_ = And(Shell(clo, .010), Below(.745), Fn(lambda P: np.where(P[:, 1] < 0, .335 + .55 * np.abs(P[:, 0]) + .020 * (noise(P, 30, 4) - .5), .40 + .5 * np.abs(P[:, 0]) + .020 * (noise(P, 30, 4) - .5)) - P[:, 2]), Fn(lambda P: np.abs(P[:, 0]) - .175 - .10 * smooth(P[:, 2], .60, .72)), k=.005); SA = cloth('#b89f74', 'canvas', .008, .95, .0020, .5, '#8a7450')
c = mesh(sk_, SA, h=.0098, tris=2400, lo=(-.32, -.48, .28), hi=(.32, .42, .76)); wh = U(*[X(Ball((0, 0, 0), (.0095, .3, .026)), (s * (.014 + .012 * i * 0), -.35, .560 - .034 * i), 1, (0, s * 38, 0)) for i in range(4) for s in (1, -1)], Cap((0, -.35, .60), (0, -.35, .40), .0045)); c.paint(And(U(wh, k=.0), Fn(lambda P: P[:, 1])), cloth('#7a2f22', 'canvas', .008, .95, 0), 0, .003); m.add(c, weights=lambda P, r: (lambda t: {'DEF-hips': 1 - t, 'DEF-thigh.L': t / 2, 'DEF-thigh.R': t / 2})(smooth(P[:, 2], .74, .46) * .8))      # both thighs alike, or a wide stance stretches it

# ---- head: a bun, hardly any neck, and a grin from ear to ear
AT, SZ = (0, -.265, 1.865), .36; F_, P_ = place(AT, SZ); E, er = (.135, -.355, .085), .058
sk = U(Ball((0, .02, .10), (.34, .36, .30)), Ball((0, -.09, -.16), (.40, .33, .27)), Sym(Ball((.285, -.17, -.12), (.15, .15, .13))), k=.12); sk = Cut(sk, Sym(Ball((.135, -.42, .085), (.095, .09, .065))), k=.05); sk = U(sk, Sym(Loft([((.03, -.355, .150), .036, .036), ((.14, -.365, .185), .042, .042), ((.27, -.265, .165), .030, .034)], side=(0, 1, 0))), k=.05); sk = U(sk, Ball((0, -.415, -.025), (.062, .055, .050)), lids(E, er, .20, -.45, 9, .018, 8), k=.026)
H = Head.__new__(Head); f_ = lambda x, z: float(surf(sk, (x, -1, z), (0, 1, 0))[0][0, 1]); H.lips = None; hb = H._mouth(sk, f_, .27, -.185, .75, .275, .150); neck = Loft([((0, .10, -.05), .30, .28), ((0, .30, -.42), .40, .33), ((0, .66, -.80), .42, .34)], cap=.3); hb = Cut(U(hb, neck, k=.09), sockets(E, er, 8))
h = mesh(F_(hb), DO, h=.0056, tris=5200); h.paint(F_(Off(H.lips, .004)), _doughm('#d9a066', .2), 0, .004); m.add(h, density=2., weights=lambda P, r: (lambda t: {'DEF-head': t, 'DEF-neck': 1 - t})(smooth(P[:, 2] - .5 * (P[:, 1] + .20), 1.68, 1.80)))
m.add(P_(eyes(E, er * .985, .034, .014, (0, 0), '#ffdf8f', '#e07a12', 8, 4.)), weights='DEF-head'); tp = H.teeth('#d9b67c', n=7, gap=5); ow_, oh_, mz_, sm_ = H.mouth_box; H.mouth_box = (ow_ * .74, oh_, mz_, sm_ * .74); tp = H.teeth('#d9b67c', n=6, gap=4)[:2] + tp[2:]; m.add(P_(tp), weights='DEF-head', density=1.5)
top = Fn(lambda P: np.maximum(.225 + .55 * np.clip(-P[:, 1] - .12, 0, 1) * .5 - P[:, 2] - .28 * smooth(P[:, 1], .05, .35) + .05 * (noise(P, 9, 4) - .5), -9), (-.5, -.6, -.2), (.5, .6, .7)); loaf = And(U(Off(sk, .045), Ball((0, .06, .32), (.27, .30, .16)), k=.08), top, k=.03); sc_ = U(*[Fn(lambda P, i=i: np.abs(P[:, 0] + .45 * (P[:, 1] - .05) - .155 * i + .03 * (noise(P, 8, 5) - .5)) - .022) for i in (-1, 0, 1)])
loaf = Cut(Disp(loaf, lambda P: -.02 * fbm(P, 6, 3, 8)), Fn(lambda P: np.maximum(sc_.f(P), .33 - P[:, 2])), k=.02); q = mesh(F_(loaf), CRU, h=.0060, tris=2000); q.paint(F_(Fn(lambda P: np.maximum(sc_.f(P) - .004, np.maximum(.33 - P[:, 2], loaf.f(P) * 0)))), DO, 0, .003); m.add(q, weights='DEF-head', density=1.4)
wheat = [strand([(s * .24, .02 + .03 * i, .30), (s * (.33 + .02 * i), .05 + .04 * i, .46), (s * (.40 + .05 * i), .10 + .06 * i, .56 - .05 * i)], .012, .004, 1) for s in (1,) for i in range(2)]; ears_ = [Ball(A((.33 + .02 * i, .05 + .04 * i, .46)) + A((.012 * j, .008 * j, .020 * j)) + A(((-1) ** j * .012, 0, 0)), (.013, .013, .028), (0, 25, 0)) for i in range(2) for j in range(6)]
m.add(mesh(F_(Many(wheat + ears_, .004)), plain('#d9a640', .7), h=.0040, tris=900), weights='DEF-head')
m.finish(face=.62)
