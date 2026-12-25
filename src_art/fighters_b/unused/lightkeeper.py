"""THE LIGHTKEEPER: the drowned keeper of a lighthouse. Storm hat, heavy oilskin with a caped shoulder and a torn hem, kelp and barnacles, a lamp burning in the chest."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from fb import *
rig = Rig(hip_z=.96, spine=(1.06, 1.19, 1.34), neck=1.55, head=1.63, top=1.93, shoulder=(.205, .02, 1.485), elbow=.50, wrist=.79, hip_x=.10, knee_z=.52, ankle_z=.11, hand=1.45, foot=.19,
          arm_r=.08, leg_r=.10, head_y=-.035, neck_y=-.01, curl=(14, 26, 24), finger_len=1.12)
m = Fighter('lightkeeper', rig)
SKN = skin('#8fb0ae', .42, ruddy='#3f6f86'); OIL = wet('#2c5058', '#10242b'); OIL2 = wet('#244048', '#0c1b21'); BR = metal('#a98b45', .34, dirt=1.); TR = cloth('#2a2f3a', 'twill'); BT = leather('#2b2322', .38); KN = cloth('#c4b48f', 'knit', .012, wrinkle=.0006); KELP = leather('#4e5a24', .3, .6)
# jumper under the coat, neck
nk = mesh(Loft([((0, .0, 1.47), .085, .080), ((0, -.012, 1.60), .062, .066), ((0, -.035, 1.68), .062, .070)]), SKN, h=.007, tris=500); m.add(nk)
m.add(mesh(U(Torus((0, -.008, 1.560), .083, .025, (8, 0, 0)), Torus((0, -.012, 1.592), .076, .021, (9, 0, 0)), torso([(1.30, .15, .115), (1.42, .165, .118), (1.52, .11, .092)]), k=.02), KN, h=.0075, tris=1300))
# coat body: double breasted, open at the neck, belt
cb = torso([(1.00, .178, .142), (1.08, .163, .130), (1.20, .180, .138), (1.34, .212, .146), (1.44, .222, .138), (1.515, .150, .115), (1.545, .105, .095)], cap=.15)
cb = Disp(cb, add_folds(limb_folds((0, 0, 1.0), (0, 0, 1.5), [(.16, 60, 3, .014), (.16, -60, 3, .014), (.5, 100, 3, .015), (.5, -100, 3, .015), (.2, 180, 3, .015)], .008, .4), lambda P: -.004 * smooth(P[:, 0], -.047, -.055) * (P[:, 1] < 0)))
vneck = Poly([(-.095, 1.60), (.095, 1.60), (-.012, 1.335)], .5, (0, -.25, 0)); lamp = Ball((.0, -.13, 1.235), .001)
c = m.add(mesh(Cut(cb, vneck, k=.01), OIL, h=.0072, tris=3300, sharp=60))[0]; c.stitch(Fn(lambda P: P[:, 0] + .044), along='z', where=Fn(lambda P: np.maximum(P[:, 1], P[:, 2] - 1.38)), material='#7e8f86'); c.seam(Fn(lambda P: P[:, 1] - .01), where=Fn(lambda P: P[:, 2] - 1.44))
for z in (1.13, 1.215, 1.30):
    for x in (-.075, .062): m.add(lathe([(0, .0165), (.005, .0165), (.009, .012), (.010, .0)], BR, (x, -.136 - .011 * (z > 1.2) - .003 * (z > 1.25), z), (0, -1, .05), 12), weights='DEF-spine.002' if z > 1.18 else 'DEF-spine.001')
def lap(s):   # broad lapels
    def f(u, v): x = .012 + .085 * v + u * (.075 * np.sin(np.pi * (.18 + .74 * v)) + .012); z = 1.345 + .185 * v + .012 * u; return np.stack([s * x, -.146 + .30 * x * x + .062 * v ** 2.2 - .010 * u * (1 - u) * 4 + .012 * u, z], 1)
    return sheet(f, 5, 9, OIL2, .009)
m.add(lap(1), lap(-1), weights='DEF-spine.003')
col = sheet(lambda u, v: (lambda a: np.stack([np.cos(a) * (.103 + .045 * v), .005 + np.sin(a) * (.092 + .048 * v), 1.525 + .10 * v - .035 * v * (np.sin(a) < 0) * np.abs(np.sin(a)) + .035 * np.sin(a) * .5 + .02], 1))(-np.pi / 2 + .62 + u * (2 * np.pi - 1.24)), 26, 5, OIL2, .011); m.add(col, weights='DEF-spine.003')
# storm cape over the shoulders
def CP(u, v):
    a = -np.pi / 2 + .42 + u * (2 * np.pi - .84); sa, ca = np.sin(a), np.cos(a); t = v; rx = .105 + (.235 * np.minimum(t / .5, 1) ** .8 + .035 * np.maximum(t - .5, 0) / .5); ry = .095 + .075 * np.minimum(t / .5, 1) ** .8 + .035 * np.maximum(t - .5, 0) / .5; f = 1 + .055 * smooth(t, .3, 1) * (np.sin(a * 8 + np.sin(2 * a)) + .5 * np.sin(a * 13 + 1))
    return np.stack([ca * rx * f, .008 + sa * ry * f, 1.552 - .040 * np.minimum(t / .5, 1) ** 2 - .185 * np.maximum(t - .3, 0) / .7 - .012 * np.sin(a * 11 + 2) * smooth(t, .85, 1)], 1)
def CW(P, r):
    x = np.abs(P[:, 0]); o = {'DEF-spine.003': np.ones(len(P))}
    for S, s in (('.L', 1), ('.R', -1)): a = smooth(P[:, 0] * s, .13, .30) * .75; q = smooth(P[:, 0] * s, .05, .18) * .6 * (1 - a); o['DEF-upper_arm' + S] = a; o['DEF-shoulder' + S] = q; o['DEF-spine.003'] = o['DEF-spine.003'] - a - q
    return o
cp = m.add(sheet(CP, 54, 12, OIL, .010), weights=CW)[0]
# sleeves with deep cuffs, hands
def A_(s):
    m.add(mesh(sleeve(rig, s, [(-.2, .075, .078), (.1, .080, .084), (.5, .070, .072), (1, .066, .068), (1.5, .064, .064), (1.9, .068, .068)], [(.42, 0, 4, .013), (.50, 160, 4, .013), (.82, 30, 3, .012), (.12, 180, 2, .013)], .010, (-.15, 1.86)), OIL, h=.0068, tris=1700, sharp=60))
    cf = Disp(Cut(Loft([((s * .690, .02, 1.485), .080, .082, 2.3), ((s * .775, .02, 1.485), .086, .090, 2.3)], side=(0, 1, 0), cap=.12), Loft([((s * .72, .02, 1.485), .062, .062), ((s * .80, .02, 1.485), .070, .072)], side=(0, 1, 0), cap=.1), k=.006), limb_folds((s * .68, .02, 1.485), (s * .79, .02, 1.485), [(.5, 60, 2, .014)], .005, .2)); q = m.add(mesh(cf, OIL2, h=.0065, tris=900, sharp=60), weights='DEF-forearm.' + 'RL'[s > 0])[0]; q.stitch(Fn(lambda P: np.abs(P[:, 0]) - .703), along='y', material='#7e8f86')
    for y in (-.02, .02): m.add(ball((s * .735, .02 + y, 1.485 + .088), (.010, .010, .006), BR, 8), weights='DEF-forearm.' + 'RL'[s > 0])
    h_ = m.add(mesh(And(U(hand(rig, s, .88), Cap((s * .73, .02, 1.485), (s * .80, .02, 1.485), .036, .034), k=.02), Half((s * .74, 0, 0), (-s, 0, 0))), SKN, h=.0054, tris=2300, density=1.3))[0]; hands_detail(h_, rig, '#5c7f8a')
both(A_)
# trousers, sea boots, torn coat skirt
hip = Loft([((0, 0, .86), .155, .115, 2.4), ((0, 0, 1.02), .150, .115, 2.3)], cap=.2)
def L_(s): return Disp(leg(rig, s, [(0, .088, .10), (.5, .080, .092), (1, .066, .076), (1.4, .066, .076)], cap=.3), limb_folds((s * .10, 0, .94), (s * .10, 0, .3), [(.6, 0, 3, .013), (.8, 170, 2, .013)], .008, .2, 4 + s))
m.add(mesh(U(hip, *both(L_), k=.03), TR, h=.008, tris=1900))
for s in (1, -1):
    sh = Disp(Cut(Loft([((s * .10, .018, .10), .056, .066), ((s * .10, .022, .22), .060, .070), ((s * .10, .010, .38), .076, .084), ((s * .10, .002, .475), .086, .094)], cap=.05), Loft([((s * .10, .004, .42), .070, .078), ((s * .10, .002, .49), .078, .086)], cap=.05)), limb_folds((s * .10, .02, .10), (s * .10, 0, .45), [(.18, 0, 4, .012), (.3, 170, 3, .012), (.6, 60, 2, .013)], .008, .2, 8 + s))
    q = m.add(mesh(sh, BT, h=.0062, tris=1300, sharp=60), *shoe(rig, s, .32, .058, .105, 1.1, .026, 8, mat_=BT, tris=1000, laces=False))[0]; m.add(mesh(Torus((s * .10, .012, .345), .080, .010, (4, 0, 0), (1, 1.06, 1)), BT, h=.006, tris=360), box((s * .10, -.078, .347), (.034, .012, .026), BR, .003))
sk = m.add(sheet(coat_tail(rig, 1.045, .30, (.172, .138), (.285, .270), .16, folds=9, amp=.085, y=.004, tatter=.045), 78, 20, OIL, .010), weights=skirt(rig, .72, 1.0), density=1.1)[0]
r_ = np.random.default_rng(3); holes = 0
bl = And(Shell(Off(cb, .001), .010), Above(1.035), Below(1.085), k=.004); m.add(mesh(bl, BT, h=.0065, tris=1000, sharp=50), weights='DEF-spine.001'); m.add(mesh(Cut(Box((-.01, -.147, 1.06), (.040, .010, .034), .006), Box((-.01, -.15, 1.06), (.026, .03, .020), .004)), BR, h=.005, tris=350), box((-.004, -.152, 1.06), (.044, .007, .008), BR, .002), weights='DEF-spine.001')
# signal lamp hanging from the belt: its flame glows
L0 = A((.215, -.035, .90)); LP = [lathe([(0, .0), (0, .050), (.012, .050), (.016, .044)], BR, L0, (0, 0, 1), 16), lathe([(0, .044), (.004, .050), (.014, .050), (.05, .018), (.058, .018), (.062, .0)], BR, L0 + A((0, 0, .100)), (0, 0, 1), 16), *[cyl(L0 + A((.043 * math.cos(a), .043 * math.sin(a), .01)), L0 + A((.043 * math.cos(a), .043 * math.sin(a), .105)), .0045, BR, n=6) for a in np.arange(5) * 1.2566], tube([L0 + A((-.045, 0, .12)), L0 + A((-.035, 0, .175)), L0 + A((0, 0, .195)), L0 + A((.035, 0, .175)), L0 + A((.045, 0, .12))], .0045, BR, 6, 3)]
GL = lathe([(.0, .0), (.0, .034), (.045, .037), (.085, .032), (.088, 0)], '!#8ff0dc', L0 + A((0, 0, .014)), (0, 0, 1), 14); m.add(*LP, GL, weights='DEF-hips')
# head: gaunt, long, hollow cheeks, wet grey side whiskers
S_, C_ = .325, (0, -.055, 1.765); E = dict(at=(.165, -.345, .055), r=.088)
hd = U(Ball((0, .06, .14), (.385, .46, .38)), Loft([((0, -.06, .05), .335, .36), ((0, -.14, -.20), .285, .30), ((0, -.20, -.40), .195, .215), ((0, -.22, -.47), .125, .155)], cap=.6), k=.12)
ad, ct = nose((0, -.555, -.10), .135, (0, -.425, .10), .85, .30); hd = U(hd, ad, k=.045); hd = U(hd, Sym(Loft([((.045, -.435, .155), .032, .05), ((.17, -.435, .185), .038, .055), ((.30, -.31, .135), .025, .04)], side=(0, 0, 1))), Sym(Loft([((.13, -.42, -.075), .025, .03), ((.265, -.315, -.05), .045, .05), ((.35, -.12, .0), .03, .04)], side=(0, 0, 1))), k=.05)
hd = Cut(hd, Sym(Ball((.30, -.30, -.235), (.10, .13, .13))), k=.12); hd = U(hd, Ball((0, -.415, -.415), (.095, .075, .075)), U(Loft([((-.13, -.385, -.268), .012, .03), ((0, -.455, -.262), .024, .04), ((.13, -.385, -.268), .012, .03)], side=(0, 0, 1)), Loft([((-.12, -.38, -.318), .012, .03), ((0, -.445, -.325), .026, .04), ((.12, -.38, -.318), .012, .03)], side=(0, 0, 1)), k=0), k=.04)
hd = Cut(hd, Loft([((-.15, -.40, -.302), .005, .04), ((0, -.47, -.291), .008, .05), ((.15, -.40, -.302), .005, .04)], side=(0, 0, 1)), k=.012); hd = U(hd, lids(**E, upper=.22, lower=-.52, tilt=6), k=.018); hd = Cut(U(hd, Sym(ear((.385, .03, .0), .15)), k=.03), sockets(**E), ct, k=.006)
H = [mesh(hd, SKN, h=.0115, tris=4200, density=2.6)]; EY = eyes(**E, iris_r=.048, pupil=.012, white='#b9c9b8', col='#9ff5e0', look=(0, .0)); H += EY
WH = hair('#5d6f70', '#b9c8c2', (0, .1, 1), .38); r2 = np.random.default_rng(8); wl = []
for i in range(17):
    t = i / 16; x, y, z = .375 - .06 * t, -.02 - .20 * t, .04 - .34 * t; L = .20 + .10 * t; o = r2.uniform(-.02, .02); wl.append(strand([(x, y, z), (x + .055 + o, y - .02, z - L * .5), (x + .01 + o, y - .02 - .05 * t, z - L)], .050, .006, .55, (0, 1, 0)))
H.append(mesh(Sym(U(*wl, k=.012)), WH, h=.0105, tris=1700, density=1.6)); H.append(mesh(Sym(brow((.055, -.475, .195), (.30, -.335, .205), .034, .036, .035)), WH, h=.008, tris=700, density=1.6))
bk = [strand([(.37 * math.sin(a), .10 + .40 * math.cos(a), .12), (.41 * math.sin(a), .13 + .43 * math.cos(a), -.16), (.35 * math.sin(a) + r2.uniform(-.03, .03), .12 + .42 * math.cos(a), -.46 + r2.uniform(-.06, .06))], .085, .010, .5, (math.cos(a), -math.sin(a), 0)) for a in np.linspace(-1.55, 1.55, 13)]; H.append(mesh(U(*bk, k=.015), WH, h=.0125, tris=1500, density=1.3))
# sou'wester: domed crown, ribs, brim long at the back
cr_ = Disp(And(Ball((0, .055, .165), (.445, .515, .42)), Above(.175)), lambda P: -.013 * np.exp(-((np.arctan2(P[:, 0], P[:, 1] - .055) / (np.pi / 3) % 1 - .5) / .055) ** 2)); H.append(mesh(cr_, wet('#a98a2c', '#5c4712', .34), h=.014, tris=1300, density=1.5, sharp=70))
def BRM(u, v): a = u * 2 * np.pi; back = .5 + .5 * np.cos(a); w = .13 + .26 * back ** 1.5 + .06 * (1 - back) ** 3; r = v * w; return np.stack([np.sin(a) * (.432 + r * .95), .055 + np.cos(a) * (.502 + r), .215 - r * (.30 + .50 * back) - .10 * r * np.abs(np.sin(a)) + .010 * np.sin(a * 5 + 1) * v], 1)
H.append(sheet(BRM, 40, 6, wet('#a98a2c', '#5c4712', .34), .022, closed=True)); H[-1].density = 1.5
P2 = placed(H, C_, S_); m.add(*P2, weights='DEF-head')
# sea growth: barnacles and kelp
BN = stone('#b9b7a6'); BC = lambda p, r, d=(0, 0, 1): lathe([(0, r), (r * .8, r * .55), (r * .85, r * .38), (r * .35, r * .25)], BN, p, d, 7)
for i in range(7): a = r_.uniform(-.8, .8); m.add(BC((.26 + r_.uniform(-.03, .03), .02 + .05 * a, 1.548 - abs(a) * .012 - .02), r_.uniform(.010, .018), (.35, a * .5, 1)), weights=CW)
for i in range(4): m.add(BC((-.135 + r_.uniform(-.03, .03), -.150 + .02 * i % 3 * .001, 1.19 + .02 * i), r_.uniform(.008, .012), (-.3, -1, .1)), weights='DEF-spine.002')
def kelp(p, L, yaw, w=.022): return sheet(lambda u, v: np.stack([(u - .5) * 2 * w * (1 - .75 * v) * (1 + .25 * np.sin(v * 17)) + .018 * np.sin(v * 7), -.004 - .012 * np.sin(v * 5) + .010 * np.sin(v * 21) * (u - .5), -L * v], 1), 4, 14, KELP, .004).turn(0, 0, yaw).move(*p)
m.add(kelp((-.19, -.105, 1.545), .34, -25), kelp((-.225, -.09, 1.54), .26, -38, .016), weights=CW); m.add(kelp((.10, -.165, 1.05), .30, 20, .016), weights=skirt(rig, .7, 1.0))
gl = [p for p, q in zip(P2, H) if any(q is e for e in EY)]
m.own['Lamp_Glow'] = ([GL], '#7df2d8', 3.); m.finish(face=.62)
