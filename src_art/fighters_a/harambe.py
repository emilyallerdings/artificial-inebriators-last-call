"""HARAMBE - silverback: crested head, heavy brow, bare leather chest and face, arms down to his knees, silver saddle of fur."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

rig = Rig(hip_z=.76, spine=(.90, 1.08, 1.26), neck=1.47, head=1.54, top=1.95, shoulder=(.35, .02, 1.37), elbow=.76, wrist=1.12, hip_x=.17, knee_z=.42, ankle_z=.115,
          hand=1.95, foot=.22, arm_r=.15, leg_r=.15, neck_y=-.06, head_y=-.17, finger_fat=1.15, finger_len=.92, curl=(14, 26, 22))
m = Model('harambe', rig)
trunk = torso([(.62, .17, .15, .02), (.76, .235, .205, .03), (.93, .275, .255, -.02), (1.10, .300, .245, -.01), (1.28, .345, .215, .02), (1.42, .270, .185, .03), (1.52, .180, .165, -.04), (1.60, .15, .16, -.12)], cap=.6)
bulk = [Ball((0, .13, 1.36), (.30, .135, .21)), Sym(Ball((.27, .06, 1.20), (.12, .15, .24), (0, 12, 0))), Sym(Cap((.08, .03, 1.60), (.30, .04, 1.46), .085, .10)), Ball((0, -.09, .95), (.21, .185, .19)), Sym(Ball((.11, .13, .80), (.14, .13, .14)))]
F1 = U(trunk, *bulk, *both(lambda s: legs(rig, s, .165, .112, .088, 1.05)), k=.09)
F1 = U(F1, *both(lambda s: muscles_arm(rig, s, .142, 1.0)), *both(lambda s: arm(rig, s, [(.8, .098, .098), (1.2, .122, .118), (1.55, .112, .104), (1.95, .074, .064)], .6)), k=.06)
F1 = U(F1, *muscles_chest(rig, .33, 1.285, -.165, .155), k=.035)
F1 = Cut(F1, Ball((0, -.28, 1.30), (.018, .06, .15)), k=.05)
skinpart = lambda P: np.minimum.reduce([rig.wrist + .015 - np.abs(P[:, 0]) + .02 * (noise(P, 30, 2) - .5) + .10 * np.clip(P[:, 2] - 1.36, 0, .06),
                                        np.maximum(np.hypot(np.abs(P[:, 0]) / 1.32, (P[:, 2] - 1.235) * 1.05) - .235 + .05 * (noise(P, 16, 3) - .5), P[:, 1] + .06), P[:, 2] - .115 + .05 * (noise(P, 22, 6) - .5) - .10 * np.clip(-P[:, 1] - .05, 0, 1)])
onarm = lambda P: smooth(np.abs(P[:, 0]) + .5 * (P[:, 2] - 1.37), .30, .44) * smooth(P[:, 2], .95, 1.15)
out = lambda P: np.stack([np.sign(P[:, 0]), .30 + 0 * P[:, 0], -.25 + 0 * P[:, 0]], 1)
flow = ((0, .12, -1.), out, onarm)
from toonkit import _strand
def clump(P):
    a, b = _strand(P, flow, 34, 4.5, 4); c, _ = _strand(P, flow, 66, 4.5, 8); return -(.022 * a + .010 * c) * smooth(skinpart(P), .0, .075)
furry = Disp(F1, clump)
ff = [barefoot(rig, s, .36, .082, .105, 10, .085, big=1.35, k=.012) for s in (1, -1)]
full = U(furry, *ff, *both(lambda s: hand(rig, s, 1.22, thick=1.25)), k=.03)
BLACK = fur('#1f1b1a', '#5a5049', flow, .98, 1.5, 190); LEA = lambda c, g=1.: skin(c, .62, 1.6 * g, .5, '#5a3a34')
b = mesh(full, BLACK, h=.0095, tris=14500)
silver = Fn(lambda P: np.where(P[:, 1] > -.12, np.maximum(np.abs(P[:, 2] - 1.04) - .27 + .10 * np.abs(P[:, 0]) - .10 * smooth(P[:, 1], .0, .2), -.02 - P[:, 1]) + .08 * (noise(P, (26, 26, 6), 3) - .5) + .10 * (noise(P, 9, 5) - .5), .2))
b.paint(silver, fur('#7c7b7a', '#dcd8cf', flow, .92, 1.5, 190), 0, .075)
b.paint(Fn(lambda P: skinpart(P)), LEA('#38302d'), -.002, .007)
hands_detail(b, rig, '#6e625b', 1.6); m.add(b)

# tufts that break the outline: forearms, elbows, shoulders, flanks, thighs
T = []; g = np.random.default_rng(6)
def row(x0, x1, n, ang, L, r_, lift, cz=1.37, cy=.02, seed=1):
    a = math.radians(ang); d = A((0, math.sin(a), math.cos(a))); xs = np.linspace(x0, x1, n) + g.uniform(-.012, .012, n)
    return tufts(F1, np.stack([xs, np.full(n, cy), np.full(n, cz)], 1) + .4 * d, -d, lambda P: A((.75, .5 * d[1] + .15, .5 * d[2] - .15)), L, r_, lift, .02, .55, seed, 4, .10, .5)
for i, a in enumerate((60, 95, 130, 165, 195)): T += row(.74 - .01 * (i % 2), 1.06, 7, a, .135, .034, .42, seed=10 + i)
for i, a in enumerate((10, 55, 100, 140)): T += row(.42, .68, 5, a, .12, .036, .30, seed=20 + i)
for i, a in enumerate((25, 60, 95, 130, 160)):                                                         # flanks and thighs
    d = A((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); zs = np.array([.60, .70, .82, .95, 1.06]) + .03 * (i % 2)
    T += tufts(F1, np.stack([zs * 0 + .06, zs * 0 + .02, zs], 1) + .7 * d, -d, lambda P, d=d: A((d[0] * .1, d[1] * .1, -1)), .12, .036, .26, 0, .5, 30 + i, 4, .08, .5)
tf = mesh(Sym(Many(T, .012)), BLACK, h=.0085, tris=6500); tf.paint(silver, fur('#7c7b7a', '#dcd8cf', flow, .92, 1.5, 190), 0, .075); m.add(tf, density=.7)

# ---- head
AT, SZ = (0, -.205, 1.715), .43; F_, P_ = place(AT, SZ)
E, er = (.128, -.352, .035), .056
sk = U(Ball((0, .06, .05), (.315, .40, .33)), Ball((0, .17, .235), (.205, .33, .27)), Sym(Ball((.235, -.03, -.13), (.135, .22, .27))), k=.14)
sk = U(sk, Ball((0, -.31, -.215), (.235, .235, .205)), Ball((0, -.30, -.37), (.185, .185, .125)), k=.09)
sk = Cut(sk, Sym(Ball((.135, -.46, .035), (.10, .10, .062))), k=.05)
sk = U(sk, Sym(Loft([((.0, -.395, .125), .060, .058), ((.12, -.405, .150), .062, .062), ((.24, -.325, .115), .052, .055), ((.295, -.22, .03), .035, .04)], side=(0, 0, 1))), k=.045)
sk = U(sk, lids(E, er, .22, -.40, 10, .015, 8), k=.02)
nz = U(Sym(Ball((.080, -.515, -.115), (.092, .070, .078), (0, 20, 0))), Loft([((0, -.405, .06), .040, .075), ((0, -.47, -.04), .05, .045), ((0, -.545, -.105), .055, .045)]), k=.05); sk = U(sk, nz, k=.035)
sk = Cut(sk, Sym(Ball((.070, -.585, -.108), (.042, .050, .034), (0, 24, 0))), k=.018)
fy = lambda x, z: float(surf(sk, (x, -1, z), (0, 1, 0))[0][0, 1])
mq = [(x, fy(x, z), z) for x, z in ((-.205, -.345), (-.14, -.308), (-.06, -.300), (0, -.305), (.06, -.300), (.14, -.308), (.205, -.345))]
sk = U(sk, Loft([((x, y + .006, z - .030), .018, .024) for x, y, z in mq], side=(0, 0, 1)), k=.03); sk = Cut(sk, Loft([((x, y - .012, z), .008, .035) for x, y, z in mq], side=(0, 0, 1)), k=.014)
for zz, w in ((.018, .10), (-.006, .115)): sk = Cut(sk, Sym(Loft([((.045 + w * .3, fy(.05 + w * .3, -.17 + zz * 4), -.17 + zz * 4), .006, .006), ((.165 + zz, fy(.165 + zz, -.23), -.23), .010, .012), ((.215 + zz, fy(.215 + zz, -.33), -.33), .005, .005)])), k=.02)
sk = Cut(sk, Sym(Loft([((.05, fy(.05, -.018), -.018), .004, .005), ((.12, fy(.12, -.040), -.040), .008, .009), ((.20, fy(.20, -.012), -.012), .004, .004)])), k=.016)
sk = U(sk, Sym(ear((.335, .06, .03), .095, 30)), k=.02)
neck = Loft([((0, .16, .0), .27, .25), ((0, .32, -.30), .30, .26), ((0, .40, -.60), .26, .24)], cap=.6)
face = lambda P: np.maximum(np.hypot(np.abs(P[:, 0]) * .98, (P[:, 2] + .10) * .82) - .262 + .035 * (noise(P, 12, 3) - .5), P[:, 1] + .12)      # bare face, unit space
facem = lambda P: np.minimum(face(P), Ball((.345, .05, .02), (.09, .09, .11))(P * [-1, 1, 1] if False else np.column_stack([np.abs(P[:, 0]), P[:, 1], P[:, 2]])))
hf = lambda P: np.stack([.25 * np.sign(P[:, 0]) * smooth(np.abs(P[:, 0]), 0, .1), .75 + 0 * P[:, 0], np.where(P[:, 2] > 9, 0, -.6)], 1)
headf = Cut(Disp(U(sk, neck, k=.10), lambda P: -(.030 * noise(P * [1, .35, .5], 13, 4)) * smooth(facem(P), .0, .06)), sockets(E, er, 8))
HB = fur('#241b17', '#6b4a35', hf, .98, 1.0, 330)
h = mesh(F_(headf), HB, h=.0052, tris=7500); h.paint(X(Fn(facem), AT, SZ), LEA('#3a312e', .8), -.001, .004); h.paint(F_(Off(U(Loft([(p, .02, .03) for p in mq], side=(0, 0, 1)), Ball((0, -.56, -.11), (.13, .05, .05))), .004)), LEA('#2c2523', .6), 0, .006)
def wr(P):                                                                                            # wrinkles of the brow, nose bridge and muzzle
    Q = (P - AT) / SZ; w = smooth(facem(Q), 0, -.05); return w * (.0016 * np.sin(Q[:, 2] * 105 + 8 * np.abs(Q[:, 0]) + 5 * noise(Q, 8, 1)) * smooth(np.abs(Q[:, 2] - .06), .13, .02) - .0022 * ridge(Q, 16, 2, 7) ** 4)
h.detail(wr); m.add(h, weights=lambda P, rig: (lambda t: {'DEF-head': t, 'DEF-neck': 1 - t})(smooth(P[:, 2] - .6 * (P[:, 1] + .17), 1.50, 1.62)), density=2.4)
m.add(P_(eyes(E, er * .985, .034, .014, (0, 0), '#b9a58c', '#7a4a1e', 8, 5.)), weights='DEF-head')
H = []
for i in range(9):                                                                                     # crest
    t = i / 8; a = math.radians(-28 + 130 * t); d = A((0, math.sin(a), math.cos(a)))
    for x in (-.10, 0, .10): H += tufts(sk, A((x, .10, .10)) + 1.0 * d, -d, lambda P, x=x: A((x * .8, 1, .25 - 1.1 * t)), .20, .070, .22, 0, .5, i * 3 + int(x * 10) + 50, 4, .08, .5)
for i, zz in enumerate((.14, .02, -.12, -.26, -.38)):                                                    # cheek ruff
    for j, a in enumerate((78, 100, 125, 150)):
        if zz > -.05 and a < 95: continue
        d = A((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); Tq = tufts(sk, A((0, .02, zz)) + d, -d, lambda P: A((.30, .75, -.65)), .20, .062, .36, 0, .5, 90 + i * 4 + j, 4, .08, .5); H.append(Sym(U(*Tq)))
m.add(mesh(F_(Many(H, .020)), HB, h=.0062, tris=4000), weights='DEF-head', density=1.3)
m.finish(face=.85)
