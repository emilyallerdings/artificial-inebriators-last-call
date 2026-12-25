"""OSSO: a lanky, stooping skeleton with a ram's skull, one burning eye, a mustard poncho, rolled trousers and unlaced boots."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from fb import *
rig = Rig(hip_z=.98, spine=(1.08, 1.22, 1.38), neck=1.58, head=1.68, top=2.02, shoulder=(.215, .03, 1.52), elbow=.56, wrist=.89, hip_x=.115, knee_z=.54, ankle_z=.11, hand=1.65, foot=.20,
          arm_r=.075, leg_r=.09, head_y=-.10, neck_y=-.03, curl=(12, 24, 22), finger_len=1.12, finger_fat=1.05, spine_y=.02)
m = Fighter('osso', rig)
B = bone(); B2 = bone('#cdbd97', cracks=.6); HORN = Material(lambda P, N, ao, cu: (_c := rgb('#5d4a3c')[None] * (.6 + .8 * fbm(P, 30, 3, 2) + .35 * np.clip(cu, -1, 1))[:, None], .6 + .1 * noise(P, 60, 3), 0., None), lambda P, N: .002 * fbm(P, 40, 3, 5))
PO = cloth('#c9922e', 'canvas', wear=.7); TR = cloth('#4a3b36', 'twill', wear=.8); LE = leather('#3b2a24'); RED = cloth('#7c2f27', 'twill')
# arms: bare bones with real joint heads
def limb(a, b, r, k0=1.7, k1=1.6, bow=(0, 0, 0)):
    a, b = A(a), A(b); d = b - a; q = lambda t: a + d * t + A(bow) * 4 * t * (1 - t)
    return Loft([(q(0), r * k0, r * k0), (q(.10), r * 1.25, r * 1.2), (q(.3), r * .92, r * .92), (q(.65), r * .88, r * .9), (q(.9), r * 1.2, r * 1.15), (q(1), r * k1, r * k1 * .9)], side=(0, 1, 0), cap=.8)
def bony_hand(s):
    S = '.L' if s > 0 else '.R'; h = rig.hand; w = rig.J['DEF-hand' + S]; f = []; r = .0125 * h
    carp = U(*[Ball(w + A((s * .018 * h, y * h, .002 * h)), (.017 * h, .013 * h, .013 * h)) for y in (-.026, -.009, .009, .026)], k=.006)
    for n in FINGERS:
        q = [rig.J[f'DEF-f_{n}.0{j}{S}'] for j in (1, 2, 3)] + [rig.E[f'DEF-f_{n}.03{S}']]; k = .84 if n == 'pinky' else 1; f.append(limb(w + A((s * .025 * h, (q[0][1] - w[1]) * .55, 0)), q[0] - A((s * .004 * h, 0, 0)), r * .68 * k, 1.2, 1.45))
        for i in range(3): f.append(limb(q[i], q[i + 1], r * (.70, .62, .55)[i] * k, 1.45, 1.35 if i < 2 else .8))
    q = [rig.J[f'DEF-thumb.0{j}{S}'] for j in (1, 2, 3)] + [rig.E[f'DEF-thumb.03{S}']]
    for i in range(3): f.append(limb(q[i], q[i + 1], r * (.85, .78, .68)[i], 1.4, 1.35 if i < 2 else .8))
    return U(carp, *f, k=.004)
def A_(s):
    sh, el, wr = (s * .215, .03, 1.52), (s * .56, .03, 1.52), (s * .89, .03, 1.52); up = U(limb(sh, el, .024, 1.9, 1.75), Ball((s * .545, .03, 1.52), (.028, .042, .034)), k=.02)
    fo = U(limb((s * .575, .015, 1.525), (s * .87, .012, 1.525), .0165, 1.7, 1.8, (0, -.012, 0)), limb((s * .565, .055, 1.515), (s * .87, .052, 1.515), .0150, 1.9, 1.5, (0, .012, 0)), k=.012)
    m.add(mesh(U(up, k=0), B, h=.006, tris=700), mesh(U(fo, k=0), B, h=.0055, tris=900), mesh(bony_hand(s), B, h=.0048, tris=2350, density=1.4))
    m.add(mesh(Disp(Torus((s * .845, .032, 1.52), .047, .013, (0, 90, 0)), lambda P: .003 * np.sin(np.arctan2(P[:, 1] - .03, P[:, 2] - 1.52) * 6)), RED, h=.005, tris=420), weights='DEF-forearm.' + 'RL'[s > 0])
both(A_)
# spine and ribs (seen under the poncho)
for i in range(6): z = 1.02 + i * .06; m.add(mesh(U(Ball((0, .055, z), (.038, .032, .022)), Ball((0, .10, z - .008), (.012, .035, .014)), Sym(Ball((.045, .07, z), (.022, .013, .010))), k=.015), B2, h=.007, tris=150))
ribs = U(*[Sym(Loft([((.015, .09, 1.40 + .038 * i), .010, .013), ((.10 + .012 * (3 - i), .07, 1.385 + .038 * i), .009, .013), ((.13 + .010 * (3 - i), -.02, 1.345 + .038 * i), .009, .013), ((.07, -.105, 1.33 + .036 * i), .009, .012), ((.012, -.115, 1.335 + .034 * i), .010, .012)], side=(0, 0, 1), cap=.5)) for i in range(3)], Loft([((0, -.112, 1.30), .015, .010), ((0, -.115, 1.42), .024, .012)], cap=.5), k=.006)
m.add(mesh(ribs, B2, h=.0062, tris=1200), weights='DEF-spine.003'); m.add(mesh(U(*[Ball((0, .015 - .035 * i, 1.545 + .042 * i), (.034, .030, .022)) for i in range(4)], k=.012), B2, h=.006, tris=600))
# poncho: hangs from the shoulders, long points front and back, raised where the arms leave it
def PON(u, v):
    a = u * 2 * np.pi; sa, ca = np.sin(a), -np.cos(a); side = np.abs(sa) ** 2.2; L = .60 - .30 * side + .05 * np.sin(3 * a + 1)
    t = v; r = .085 + .20 * np.minimum(t / .30, 1) ** .75 + (.085 + .05 * side) * np.maximum(t - .30, 0) / .7; ry = .085 + .115 * np.minimum(t / .30, 1) ** .8 + .10 * np.maximum(t - .30, 0) / .7
    f = smooth(t, .25, 1); fo = 1 + f * (.10 * np.sin(a * 9 + 1.3 * np.sin(2 * a)) + .045 * np.sin(a * 14 + 2)); z = 1.615 - .088 * np.minimum(t / .30, 1) ** 1.7 - L * np.maximum(t - .22, 0) / .78
    z = z + .02 * side * smooth(t, .1, .35); tear = smooth(t, .97, 1) * .022 * np.sin(a * 23 + 3 * np.sin(5 * a)); return np.stack([sa * r * fo * 1.02, ca * ry * fo + .01 - .015 * (1 - t), z + tear], 1)
def PW(P, r):
    W = {k: np.zeros(len(P)) for k in ('DEF-spine.001', 'DEF-spine.002', 'DEF-spine.003', 'DEF-shoulder.L', 'DEF-shoulder.R', 'DEF-upper_arm.L', 'DEF-upper_arm.R')}; low = smooth(P[:, 2], 1.45, 1.05) * .6; rest = 1 - low
    W['DEF-spine.001'] += low * .5; W['DEF-spine.002'] += low * .5
    for S, s in (('.L', 1), ('.R', -1)): a = smooth(P[:, 0] * s, .15, .36) * .55; c = smooth(P[:, 0] * s, .06, .2) * .5 * (1 - a); W['DEF-upper_arm' + S] += rest * a; W['DEF-shoulder' + S] += rest * c; rest = rest * (1 - a - c)
    W['DEF-spine.003'] += rest; return W
p = m.add(sheet(PON, 66, 19, PO, .011, closed=True), weights=PW, density=1.2)[0]
stripe = lambda z0, w: Fn(lambda P, z0=z0, w=w: np.abs(P[:, 2] - (z0 + .30 * (np.abs(P[:, 0]) / np.maximum(np.hypot(P[:, 0], P[:, 1] * 1.35), .02)) ** 2.2)) - w)
p.paint(stripe(1.085, .017), cloth('#6b2c25', 'canvas')); p.paint(stripe(1.125, .006), cloth('#e6d6b0', 'canvas')); p.paint(stripe(1.045, .006), cloth('#e6d6b0', 'canvas'))
sc = Disp(U(Torus((0, -.02, 1.610), .098, .036, (12, 0, 0)), Torus((0, -.035, 1.655), .080, .030, (10, 6, 0)), k=.015), limb_folds((-.15, 0, 1.63), (.15, 0, 1.63), [(.25, 0, 3, .012), (.75, 10, 3, .012)], .006, .3)); m.add(mesh(sc, RED, h=.0065, tris=900), weights='DEF-spine.003')
# pelvis cloth, baggy trousers rolled below the knee, shins of bone
def L_(s): return And(Disp(leg(rig, s, [(-.1, .10, .11), (.3, .098, .105), (.8, .086, .092), (1.1, .085, .092), (1.45, .080, .088)], cap=.3), limb_folds((s * .115, 0, .96), (s * .115, 0, .30), [(.12, 0, 3, .014), (.55, 0, 3, .015), (.6, 170, 3, .014), (.85, 60, 3, .014)], .012, .25, 5 + s)), Above(.33))
hip = Loft([((0, .01, .88), .165, .115, 2.4), ((0, .01, .97), .160, .115, 2.3), ((0, .015, 1.055), .135, .10, 2.2)], cap=.1); tro = Cut(U(hip, *both(L_), k=.035), Ball((0, .015, 1.10), (.115, .085, .10)))
q = m.add(mesh(tro, TR, h=.0075, tris=2800))[0]; q.paint(Box((.135, -.10, .62), (.036, .06, .042), .004), cloth('#a8772c', 'canvas'), .002)
for s in (1, -1): m.add(mesh(Disp(Torus((s * .115, .005, .345), .083, .017, (0, 0, 0)), lambda P: .003 * np.sin(np.arctan2(P[:, 1], P[:, 0] - s * .115) * 5)), TR, h=.006, tris=600))
rope = U(*[Torus((0, .014, 1.035 + .016 * i), .121, .0095, (3 * i, 2 * i, 0), (1.12, .86, 1)) for i in range(2)], Cap((.03, -.095, 1.04), (.045, -.115, .90), .009, .008), Cap((.04, -.095, 1.04), (.075, -.11, .93), .009, .008), Ball((.035, -.095, 1.04), .017)); m.add(mesh(rope, cloth('#b8a67e', 'rib', .012), h=.0055, tris=900), weights='DEF-hips')
for s in (1, -1):
    m.add(mesh(U(limb((s * .115, -.008, .50), (s * .115, .015, .12), .022, 1.7, 1.6, (0, -.012, 0)), limb((s * .143, .02, .46), (s * .138, .03, .13), .010, 1.4, 1.6), k=.008), B, h=.006, tris=700))
    m.add(*shoe(rig, s, .33, .060, .115, 1.15, .028, 9, mat_=LE, tris=1050), mesh(Disp(Cut(Loft([((s * .115, .02, .09), .058, .066), ((s * .115, .024, .17), .062, .070), ((s * .115, .022, .235), .078, .086)], cap=.05), Loft([((s * .115, .02, .12), .045, .052), ((s * .115, .024, .17), .050, .058), ((s * .115, .022, .26), .069, .077)], cap=.05)), limb_folds((s * .115, .02, .10), (s * .115, .02, .24), [(.4, 0, 3, .012), (.5, 170, 2, .012)], .006, .2)), LE, h=.0055, tris=750))
# ram's skull: long muzzle, brow shelf, one empty socket, one with a fire
S_, C_ = .44, (0, -.155, 1.80)
sk = U(Ball((0, .16, .12), (.33, .38, .33)), Loft([((0, -.02, .10), .30, .27, 2.6), ((0, -.26, .02), .245, .22, 2.6), ((0, -.52, -.12), .165, .165, 2.5), ((0, -.74, -.24), .135, .115, 2.4)], cap=.6), k=.16); E = [Sym(Ball((.235, -.185, .10), (.105, .13, .098), (0, 0, 28))), Sym(Ball((.050, -.80, -.20), (.034, .10, .062), (28, 0, -10))), Loft([((0, -.86, -.13), .004, .03), ((0, -.62, -.02), .012, .03)], cap=.5)]
sk = U(sk, Sym(Loft([((.06, -.30, .235), .05, .055), ((.21, -.27, .235), .055, .055), ((.345, -.11, .15), .05, .06), ((.33, .04, -.02), .035, .045), ((.24, -.16, -.10), .04, .045), ((.17, -.36, -.10), .03, .035)], side=(0, 0, 1))), k=.05); sk = Cut(sk, *E, k=.022); sk = Cut(sk, Ball((0, -.45, -.36), (.105, .42, .17), (22, 0, 0)), k=.03)
SK = [mesh(sk, B, h=.0125, tris=3600, density=2.3)]
teeth = [((.105 - .012 * i) * s, -.42 - .095 * i, -.245 - .043 * i) for i in range(4) for s in (1, -1)]; SK += [mesh(U(*[Ball(t, (.030, .040, .058), (20, 0, 0)) for t in teeth]), bone('#e6dcbd', cracks=.2), h=.012, tris=560)]
jaw = U(Sym(Loft([((.225, .08, -.10), .05, .10), ((.205, .0, -.33), .045, .085), ((.135, -.28, -.45), .038, .062), ((.055, -.60, -.52), .040, .045)], side=(0, 1, 0))), Ball((0, -.62, -.52), (.085, .075, .045)), k=.05); SK.append(mesh(jaw, B, h=.0125, tris=1400, density=2))
SK.append(mesh(U(*[Ball(((.098 - .013 * i) * s, -.37 - .085 * i, -.415 - .025 * i), (.024, .034, .045)) for i in range(4) for s in (1, -1)]), bone('#e6dcbd', cracks=.2), h=.012, tris=480))
eye = ball((.232, -.215, .10), (.064, .064, .064), '!#ff8a1e', 14)
def hp(t): a = -.30 + 5.85 * t ** .92; dip = .16 * smooth(np.asarray(t), .09, 0); R = .33 - .17 * t; return A((.17 + .40 * t ** 1.1 + .05 * np.sin(t * 3.1), .17 + R * np.sin(a), .13 + R * np.cos(a) * 1.04 - dip))
H = ridged_horn(hp, lambda t: .135 * (1 - t) ** .75 + .008, HORN, 44, 12, .11); SK += [H, H.mirrored()]
m.add(*placed(SK, C_, S_, (4, 0, 0)), weights='DEF-head')
E = m.add(*placed([eye], C_, S_, (4, 0, 0)), weights='DEF-head'); m.own['Eye_Glow'] = (E, '#ff4a08', 2.6); m.finish(face=.75)
