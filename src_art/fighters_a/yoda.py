"""Not in the game any more: he is made of Lego now (tools/import/fit_lego_yoda.py).
MASTER YODA - 900 years old and it shows: long ears, tired eyes, wisps of hair, a linen robe three sizes too big, three toes on each foot.
blender -b --factory-startup -P src_art/fighters_a/yoda.py [-- quick]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK, RU, DK = '#8b9a62', '#a3805a', '#5f6d40'
# 1.05 m tall: a third of him is head.
rig = Rig(hip_z=.395, spine=(.45, .535, .62), neck=.700, head=.735, top=1.05, shoulder=(.135, .012, .675), elbow=.285, wrist=.425, hip_x=.075, knee_z=.225, ankle_z=.070,
          hand=1.05, foot=.13, arm_r=.062, leg_r=.07, head_y=-.035, finger_fat=1.35, finger_len=1.05)
m = Model('yoda', rig)
SKIN = lambda r=.62: skin(SK, r, 1.5, 1.0, RU)
trunk = torso([(.34, .118, .098, 0), (.42, .122, .100, 0), (.52, .112, .092, .004), (.62, .118, .088, .008), (.69, .092, .070, .012), (.73, .052, .050, .008)], cap=.5)

# ---- hands: three thick fingers and a thumb, with claws
def paw(s):
    S = '.L' if s > 0 else '.R'; h = rig.hand; J, E = rig.J, rig.E; w = J['DEF-hand' + S]; at = lambda t, dy=0, dz=0: (w[0] + s * t * h, w[1] + dy * h, w[2] + dz * h)
    p = [Loft([(at(-.02), .022, .020), (at(.03), .036, .023, 2.5), (at(.075), .046, .021, 2.7), (at(.095), .040, .016, 2.6)], side=(0, 1, 0), cap=.7)]
    for f in ('index', 'middle', 'pinky'):
        q = [J[f'DEF-f_{f}.0{j}{S}'] for j in (1, 2, 3)] + [E[f'DEF-f_{f}.03{S}']]; r = .0155
        p.append(Loft([(q[0], r, r), (q[1], r * 1.08, r * 1.02), (q[2], r * 1.05, r * .98), (q[3], r * .86, r * .74)], side=(0, 1, 0), sub=2))
    q = [J[f'DEF-thumb.0{j}{S}'] for j in (1, 2, 3)] + [E[f'DEF-thumb.03{S}']]; p.append(Loft([(q[0], .020, .018), (q[1], .017, .016), (q[2], .0165, .015), (q[3], .013, .011)], side=(0, 1, 0), sub=2))
    return U(*p, k=.012)
def nails(s):
    S = '.L' if s > 0 else '.R'; out = []
    for b in ('DEF-f_index', 'DEF-f_middle', 'DEF-f_pinky', 'DEF-thumb'):
        a, e = rig.J[f'{b}.03{S}'], rig.E[f'{b}.03{S}']; d = (e - a) / np.linalg.norm(e - a); up = np.cross(d, (0, s, 0)); up *= np.sign(up[2]); up /= np.linalg.norm(up)
        out.append(Loft([(e - d * .012 + up * .006, .0095, .006), (e + d * .004 + up * .005, .0085, .0055), (e + d * .017 - up * .002, .0025, .002)], side=(0, 1, 0), sub=3))
    return out
fore = lambda s: arm(rig, s, [(.7, .034, .034), (1, .031, .031), (1.5, .029, .028), (2, .022, .021)], .5)
wr = lambda P: -.0011 * ridge(P, (150, 60, 60), 2, 4) ** 4
b = mesh(U(*both(fore), *both(paw), k=.012), SKIN(), h=.0046, tris=3200); b.detail(wr); m.add(b, density=1.2)
m.add(mesh(Many(nails(1) + nails(-1)), plain('#4b4632', .35), h=.0030, tris=700), density=1.2)

# ---- feet: bare, broad, three toes in front and one behind
def foot_(s):
    x = rig.hip_x * s; p = [leg(rig, s, [(.1, .056, .060), (.7, .046, .048), (1, .040, .042), (1.6, .034, .036), (2, .036, .040)], .9), Ball((x, .022, .058), (.040, .044, .040)), Loft([((x, .050, .030), .032, .028), ((x, .0, .040), .040, .040), ((x, -.055, .028), .052, .026, 2.4), ((x, -.090, .020), .050, .018, 2.4)], cap=.6)]
    for dx in (-.036, 0, .036): p.append(Loft([((x + dx * .8, -.075, .022), .019, .018), ((x + dx * 1.15, -.115, .022), .018, .018), ((x + dx * 1.35, -.150, .015), .015, .014)], sub=3))
    p.append(Loft([((x + s * -.012, .050, .020), .016, .015), ((x + s * -.020, .085, .014), .012, .012)], sub=3)); return U(*p, k=.022)
def claws(s): x = rig.hip_x * s; return [Loft([((x + dx * 1.33, -.152, .021), .009, .007), ((x + dx * 1.45, -.176, .008), .0025, .002)], sub=3) for dx in (-.036, 0, .036)]
f = mesh(And(U(*both(foot_)), Above(.0)), SKIN(), h=.0050, tris=2600); f.detail(wr); m.add(f)
m.add(mesh(Many(claws(1) + claws(-1)), plain('#4b4632', .35), h=.0032, tris=300))

# ---- clothes: rough shirt, a robe crossed in front, rope belt, wide sleeves, skirts down to the shins
LIN = lambda c='#b9a680': cloth(c, 'canvas', .0065, .95, .0020, .5, None, 1.3)
WOOL = lambda c='#77603f': cloth(c, 'canvas', .008, .96, .0024, .5, None, 1.4)
under = U(Off(trunk, .012), Loft([((0, .010, .67), .075, .062), ((0, -.002, .715), .062, .058)], cap=.2), k=.03)
m.add(mesh(And(under, Above(.40), Below(.722)), LIN(), h=.0062, tris=1500))
sleeve = lambda s, g=0.: arm(rig, s, [(-.75, .050 + g, .046 + g), (-.05, .066 + g, .062 + g), (.4, .064 + g, .066 + g, 0, -.004), (1, .072 + g, .080 + g, 0, -.014), (1.55, .082 + g, .098 + g, 0, -.030), (1.76, .086 + g, .108 + g, 0, -.038)], .25)
skirt_ = torso([(.150, .182, .162, .006), (.25, .168, .148, .004), (.36, .146, .124, .002), (.44, .134, .112, .002), (.53, .124, .104, .004), (.62, .128, .100, .008), (.70, .104, .084, .012), (.755, .076, .070, .012)], cap=.2)
robe = U(skirt_, *both(sleeve), k=.035)
robe = Disp(robe, add_folds(hem_folds((0, 0, 0), 9, .011, .46, .16, .6, 3), folds_arm(rig, .0045, .13, 5), limb_folds((0, 0, .40), (0, 0, .74), [(.15, 40, 3, .014), (.18, -50, 3, .014), (.6, 30, 2, .016), (.6, 200, 3, .016)], .0045, .2, 8)))
lap = Fn(lambda P: np.where(P[:, 1] < 0, P[:, 0] + .012 + .10 * (P[:, 2] - .46), .3))   # one side lies over the other
hem = Fn(lambda P: .160 + .010 * np.sin(3 * np.arctan2(P[:, 0], P[:, 1])) + .012 * (noise(P, 22, 4) - .5) - P[:, 2])
openf = Fn(lambda P: np.where(P[:, 1] < .0, np.minimum((.004 + .24 * (P[:, 2] - .50)) - np.abs(P[:, 0] + .06 * (P[:, 2] - .50)), P[:, 2] - .49), -.05))
cuff = Sym(Half((.372, 0, 0), (1, 0, 0)))
neckh = Fn(lambda P: np.where(P[:, 2] > .66, .066 - np.hypot(P[:, 0], P[:, 1] - .006), -.05))
coat = And(Shell(robe, .011), hem, Off(openf, 0), neckh, cuff, k=.004)
c = mesh(coat, WOOL(), h=.0058, tris=6500, lo=(-.42, -.24, .12), hi=(.42, .24, .80))
c.seam(lap, .006, .006, Fn(lambda P: P[:, 2] - .50)); c.stitch(Fn(lambda P: hem.f(P) + .014), '#4a3a25', pitch=.012); c.paint(Fn(lambda P: np.abs(hem.f(P) + .006) - .010), WOOL('#5d4a30'), 0, .006)
def cw(P, rig=rig):
    W = skirt(rig, .55, .40)(P); return W
m.add(c, weights=cw, density=1.2)
collar = Loft([((.080 * math.sin(a), .014 - .070 * math.cos(a),   .728 - .035 * max(math.cos(a), 0) ** 2), .018, .016) for a in np.linspace(math.radians(25), math.radians(335), 15)], side=(0, 0, 1), cap=.6)
m.add(mesh(Disp(collar, lambda P: .006 * (noise(P, 40, 2) - .5)), WOOL('#6a5538'), h=.0056, tris=900), weights='DEF-spine.003')
belt = [rope([(.150 * math.sin(a), .003 - .130 * math.cos(a), .455 + dz) for a in np.linspace(0, 2 * math.pi, 25)], .0085, '#a88b58', 8, 3, 3) for dz in (0, .017)] + [rope([(.012, -.136, .455), (.022, -.152, .40), (.026, -.164, .33), (.022, -.174, .28)], .0075, '#a88b58', 7, 4), rope([(-.004, -.136, .455), (-.012, -.150, .41), (-.014, -.162, .36)], .0075, '#a88b58', 7, 4), ball((.004, -.138, .462), (.020, .014, .016), cloth('#a88b58', 'canvas', .005), 12)]
m.add(belt, weights='DEF-spine.001')

# ---- the head: broad on top, small in the chin, ears as wide as he is tall sitting down
AT, SZ = (0, -.050, .862), .360; F_, P_ = place(AT, SZ)
EYE, ER = (.150, -.335, .035), .098
skull = U(Ball((0, .04, .13), (.435, .43, .335)), Ball((0, -.08, .16), (.375, .32, .25)), k=.10)
face = Loft([((0, -.09, .10), .365, .30, 2.2), ((0, -.11, -.08), .325, .285, 2.2), ((0, -.13, -.22), .265, .255, 2.2), ((0, -.15, -.32), .175, .200, 2.2), ((0, -.16, -.38), .090, .13)], cap=.5)
h0 = U(skull, face, Sym(Ball((.215, -.285, -.105), (.105, .085, .075), (0, 25, 25))), Ball((0, -.350, -.195), (.165, .070, .080)), Ball((0, -.330, -.345), (.080, .062, .050)), k=.08)
h0 = Cut(h0, Sym(Ball((.150, -.440, .030), (.135, .085, .090))), k=.06)
h0 = U(h0, Sym(Loft([((.030, -.402, .140), .030, .034), ((.150, -.408, .172), .034, .040), ((.275, -.325, .110), .026, .030)], side=(0, 1, 0))), k=.05)
h0 = U(h0, Loft([((0, -.395, .090), .034, .035), ((0, -.430, -.010), .040, .042), ((0, -.455, -.075), .052, .046)], sub=3), Sym(Ball((.045, -.425, -.080), (.034, .036, .028))), k=.035)
h0 = U(h0, lids(EYE, ER, .20, -.42, -9, .020, 8), k=.022)
f0 = lambda x, z: float(surf(h0, (x, -1, z), (0, 1, 0))[0][0, 1]); MZ = -.225
line_ = [(t * .185, MZ - .018 * t * t) for t in (-1, -.6, -.2, .2, .6, 1)]; Q = [(x, f0(x, z), z) for x, z in line_]
lip = U(Loft([((x, y + .004, z + .016), .017 * (1 - .5 * abs(x) / .2), .013) for x, y, z in Q], side=(0, 0, 1)), Loft([((x, y + .003, z - .018), .019 * (1 - .5 * abs(x) / .2), .015) for x, y, z in Q], side=(0, 0, 1)))
h0 = Cut(U(h0, lip, k=.020), Loft([((x, y - .010, z), .005, .026) for x, y, z in Q], side=(0, 0, 1)), k=.010)
h0 = Cut(h0, Sym(Ball((.026, -.480, -.098), (.013, .020, .010))), k=.006)
h0 = Cut(h0, Sym(Loft([((.075, -.425, -.075), .006, .008), ((.160, -.370, -.150), .013, .014), ((.225, -.300, -.250), .005, .005)], sub=4)), k=.025)            # cheeks
for z_, wd in ((.215, .23), (.275, .25), (.335, .22)): h0 = Cut(h0, Loft([((x, float(surf(skull, (x, -1, z_ + .02 * math.cos(x * 12)), (0, 1, 0))[0][0, 1]) - .004, z_ + .02 * math.cos(x * 12)), .008 * (1.1 - abs(x) / wd), .012) for x in np.linspace(-wd, wd, 9)], side=(0, 0, 1)), k=.030)   # the forehead
# ears: long leaves, a little down at the tips, hollow in front
EA = [((.350, .040, .045), .060, .090), ((.470, .045, .075), .042, .125), ((.640, .050, .085), .032, .142), ((.820, .062, .060), .024, .095), ((1.000, .080, -.005), .015, .050), ((1.120, .090, -.060), .006, .012)]
EI = [((.420, -.030, .060), .036, .050), ((.560, -.010, .085), .034, .092), ((.720, .010, .080), .027, .088), ((.880, .036, .045), .017, .050), ((.970, .052, .018), .006, .014)]
ear_ = Cut(Loft(EA, side=(0, 1, 0)), Loft(EI, side=(0, 1, 0)), k=.022)
h1 = U(h0, Sym(ear_), k=.040)
nk = Loft([((0, .030, -.20), .185, .185), ((0, .060, -.46), .175, .170), ((0, .080, -.66), .20, .18)], cap=.2)
hd = Cut(U(h1, nk, k=.05), sockets(EYE, ER, 8))
def age(P):
    Q_ = (P - AT) / SZ; r = -.0016 * ridge(Q_, (7, 7, 15), 2, 5) ** 6 * smooth(np.abs(Q_[:, 0]), .50, .36)
    for i, a in enumerate((-.5, -.15, .2)):   # crow's feet
        d = np.abs(Q_[:, 2] - .03 - a * (np.abs(Q_[:, 0]) - .24)); r = r - .0011 * np.exp(-(d / .007) ** 2) * smooth(np.abs(Q_[:, 0]), .245, .27) * smooth(np.abs(Q_[:, 0]), .37, .30) * (Q_[:, 1] < -.05)
    veins = ridge(Q_ @ rotm((0, 0, 0)), (4, 9, 11), 2, 9); return r + .0010 * smooth(veins, .90, .98) * smooth(np.abs(Q_[:, 0]), .45, .60) - .0006 * np.exp(-((Q_[:, 2] - MZ + .055) / .006) ** 2) * (np.abs(Q_[:, 0]) < .1) * (Q_[:, 1] < -.2)
h = mesh(F_(hd), SKIN(.60), h=.0042, tris=8200); h.detail(age)
h.paint(X(Sym(Loft([(p, a * 1.25, b_ * 1.02) for p, a, b_ in EI], side=(0, 1, 0))), AT, SZ), skin('#a98a68', .6, 1.2, .8, '#b0604c'), 0, .006)
h.paint(F_(Off(lip, .002)), skin('#77764f', .5, 1., .5, RU), 0, .004)
spots = Fn(lambda P: (.62 - noise(P, 60, 12) + .5 * smooth(((P - AT) / SZ)[:, 2], .30, .10)) * .04); h.paint(spots, skin(DK, .62, 1.5, .6, RU), 0, .010)
m.add(h, density=2.4, weights='DEF-head')
m.add(P_(eyes(EYE, ER * .985, .060, .024, (0, -.004), '#ddd8bb', '#7a6a2c', 8, 4.)), weights='DEF-head')
# wisps: behind the ears and at the back, never on top
wh = []; g = np.random.default_rng(4)
for i in range(52):
    a = g.uniform(-1, 1); th = math.radians(90 + 80 * a); zz = g.uniform(-.08, .20); o = A((math.cos(th) * 1.0, .04 + math.sin(th) * 1.0, zz + .05)); q, n = surf(skull, o, A((0, .04, zz)) - o); p = q[0]; L = g.uniform(.10, .21); side_ = A((g.uniform(-.5, .5), 0, -1.))
    wh.append(strand([p - n[0] * .01, p + n[0] * .040 + side_ * L * .25, p + n[0] * .055 + side_ * L * .65, p + n[0] * .035 + side_ * L], .0125, .003, .6, (1, 0, 0)))
m.add(mesh(F_(Many(wh, .004)), hair('#dcd8c8', '#fffdf2', (0, .1, 1), .8), h=.0032, tris=3000), weights='DEF-head', density=1.6)
m.finish(face=.50)
