"""KILN MASON: a walking brick kiln of a builder. Fire in the belly, crooked stovepipe, flat cap, soot moustache."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from fb import *
rig = Rig(hip_z=.64, spine=(.74, .90, 1.06), neck=1.29, head=1.36, top=1.86, shoulder=(.37, .02, 1.17), elbow=.67, wrist=.95, hip_x=.17, knee_z=.36, ankle_z=.11, hand=1.95, foot=.22,
          arm_r=.10, leg_r=.13, finger_fat=1.12, curl=(12, 24, 22), head_y=-.05, neck_y=-.02, finger_len=.92)
m = Model('kiln_mason', rig)
CL = clay('#b8694a'); IR = metal('#4c4b4e', .5, dirt=.9); BR = metal('#b98a3e', .3); SH = cloth('#cfc3a6', 'canvas'); TR = cloth('#33404a', 'canvas', wear=.8); LE = leather('#6b4022'); SOOT = '#191513'
# the kiln (one stiff barrel: bricks do not stretch)
def BARREL(P, r): t = smooth(P[:, 2], .60, .78); return {'DEF-hips': 1 - t, 'DEF-spine.002': t}
mouth = X(U(Box((0, 0, -.045), (.135, .3, .065), .01), Cyl((0, -.3, .02), (0, .3, .02), .135, .01)), (0, -.30, .93))
body = torso([(.56, .25, .23), (.66, .315, .285), (.80, .375, .35), (.96, .395, .375, -.01), (1.10, .375, .34), (1.21, .30, .27), (1.29, .20, .185), (1.34, .15, .14)], cap=.3)
b = m.add(mesh(Cut(body, mouth), brick(soot=X(mouth, (0, 0, .05))), h=.009, tris=3600, sharp=50))[0]; b.weights = BARREL
frame = Cut(And(Off(mouth, .034), Shell(Off(body, -.02), .045)), mouth); m.add(mesh(And(frame, Half((0, -.1, 0), (0, 1, 0))), IR, h=.006, tris=1100, sharp=40), weights='DEF-spine.002')
coal = U(*[Ball((x, -.17 + .03 * (i % 3), .87 + .035 * (i % 2)), (.045, .05, .036), (20 * i, 13 * i, 0)) for i, x in enumerate(np.linspace(-.105, .105, 7))], k=.004)
m.add(mesh(coal, glow('#ff5a14', 1.1, '#ffd070'), h=.009, tris=500), mesh(Box((0, -.10, .95), (.15, .02, .15), .01), glow('#c22a06', .45, '#ff7a20'), h=.02, tris=60), weights='DEF-spine.002')
for i in range(4): m.add(cyl((-.081 + .054 * i, -.375 + .012 * abs(i - 1.5), .84), (-.081 + .054 * i, -.375 + .012 * abs(i - 1.5), 1.065), .0085, IR, n=8), weights='DEF-spine.002')
band = lambda z, h: And(Shell(Off(body, .002), .012), Above(z - h), Below(z + h), k=.004)
m.add(mesh(band(1.175, .022), IR, h=.007, tris=700, sharp=40), weights='DEF-spine.002')
for a in np.linspace(0, 2 * np.pi, 14, endpoint=False): m.add(ball((.352 * math.sin(a), -.318 * math.cos(a), 1.178), (.013, .013, .013), BR, 6), weights='DEF-spine.002')
# stovepipe on the back
P_ = [(.17, .26, 1.02), (.19, .37, 1.10), (.20, .39, 1.30), (.20, .39, 1.52), (.24, .39, 1.60), (.24, .39, 1.72)]
m.add(tube(P_, .062, IR, 14, 4), cyl((.24, .39, 1.70), (.24, .39, 1.77), .078, IR, n=18), lathe([(0, .11), (.012, .112), (.05, .06), (.075, .0)], IR, (.24, .39, 1.81), (0, 0, 1), 18), *[cyl((.24 + .05 * math.cos(a), .39 + .05 * math.sin(a), 1.76), (.24 + .05 * math.cos(a), .39 + .05 * math.sin(a), 1.82), .006, IR, n=6) for a in (0, 2.1, 4.2)],
      *[cyl((.20, .39, z), (.20, .39, z + .03), .071, BR, n=16) for z in (1.28, 1.46)], weights='DEF-spine.002')
# arms: rolled shirt sleeves in iron shoulder rings, clay forearms
def A_(s):
    f = U(arm(rig, s, [(.1, .085, .085), (.6, .078, .080), (1, .072, .074), (1.35, .098, .092), (1.75, .078, .070), (2, .062, .055)]), hand(rig, s, 1.05, thick=1.12), k=.03)
    q = m.add(mesh(And(f, Half((s * .52, 0, 0), (-s, 0, 0))), CL, h=.0072, tris=2800, density=1.3))[0]; hands_detail(q, rig, '#e0a583', .8)
    sl = sleeve(rig, s, [(-.12, .115, .12), (.15, .125, .128), (.5, .115, .118), (.85, .105, .108), (1.1, .10, .10)], [(.12, 0, 3, .016), (.30, 160, 3, .015), (.42, 20, 3, .014)], .011, (-.12, .93)); m.add(mesh(sl, SH, h=.0075, tris=1300, sharp=60))
    x = rig.sh[0] + (rig.elbow - rig.sh[0]) * .93
    m.add(mesh(Disp(U(Torus((s * x, .02, 1.17), .092, .021, (0, 90, 0)), Torus((s * (x - .024), .02, 1.17), .098, .02, (0, 90, 0)), k=.006), lambda P: .004 * np.sin(np.arctan2(P[:, 1] - .02, P[:, 2] - 1.17) * 5 + s)), SH, h=.0065, tris=560))
    m.add(mesh(Torus((s * .345, .02, 1.17), .118, .024, (0, 90 - 8 * s, 0)), IR, h=.0075, tris=440), weights='DEF-shoulder.' + 'RL'[s > 0])
both(A_)
# trousers and boots
hip = Loft([((0, 0, .50), .225, .19, 2.6), ((0, 0, .60), .295, .27, 2.5), ((0, 0, .69), .345, .32, 2.3)], cap=.2)
def L_(s): return Disp(leg(rig, s, [(0, .125, .15), (.5, .125, .142), (1, .112, .125), (1.5, .118, .13), (1.85, .115, .13), (1.98, .10, .115)], cap=.3), limb_folds((s * .17, 0, .62), (s * .17, 0, .10), [(.5, 180, 3, .015), (.52, 10, 2, .016), (.86, 0, 4, .013), (.88, 170, 3, .013)], .012, .25, 5 + s))
m.add(mesh(U(hip, *both(L_), k=.035), TR, h=.0085, tris=3000))
both(lambda s: m.add(*shoe(rig, s, .37, .083, .125, 1.22, .032, 9, mat_=LE, tris=1200)))
# belt, apron, tools
m.add(mesh(band(.70, .030), LE, h=.007, tris=800, sharp=40), weights='DEF-hips'); m.add(box((0, -.325, .70), (.10, .03, .085), BR, .008), box((0, -.336, .70), (.055, .025, .04), LE, .004), weights='DEF-hips')
def AP(u, v):
    x = (u - .5) * (.40 + .06 * v - .05 * smooth(v, .9, 1) * smooth(np.abs(u - .5), .36, .5)); z = .695 - .33 * v
    return np.stack([x, -.338 + .75 * x * x + .035 * v + .012 * v * np.sin(u * 15), z + .02 * smooth(np.abs(u - .5), .40, .5) * v], 1)
q = m.add(sheet(AP, 17, 13, leather('#8a5a32', .6), .012), weights=skirt(rig, .7, .66))[0]; q.stitch(Fn(lambda P: np.abs(P[:, 0]) - .193 - .028 * smooth(P[:, 2], .7, .37)), along='z'); q.stitch(Fn(lambda P: P[:, 2] - .382), along='x')
m.add(mesh(U(Cap((.335, -.10, .70), (.35, -.12, .56), .017, .02), k=.01), wood('#9a6a3a', axis=2), h=.006, tris=200), extrude([(0, 0), (.045, .05), (.0, .20), (-.045, .05)], .008, metal('#aeb2b8', .25), (.35, -.12, .545), (180, 0, 90), .002), weights='DEF-hips')
# head
S_, C_ = .47, (0, -.10, 1.58)
head = U(Ball((0, .02, .10), (.44, .45, .40)), Ball((0, -.10, -.22), (.42, .40, .30)), Ball((0, -.20, -.36), (.27, .24, .16)), k=.18); E = dict(at=(.175, -.40, .06), r=.092)
add, cutn = nose((0, -.56, -.10), .19, (0, -.44, .10), 1.25); head = U(head, add, k=.05); head = U(head, Sym(Ball((.27, -.36, -.12), (.14, .12, .11))), Sym(Loft([((.05, -.47, .175), .035, .045), ((.18, -.46, .20), .05, .055), ((.33, -.34, .16), .03, .04)], side=(0, 0, 1))), k=.07)
head = U(head, lids(**E, upper=.30, lower=-.5, tilt=9), k=.02); head = Cut(U(head, Sym(ear((.42, .0, .02), .15)), k=.03), sockets(**E), cutn, k=.008)
head = Cut(head, Loft([((-.17, -.47, -.29), .012, .05), ((0, -.53, -.31), .016, .06), ((.17, -.47, -.29), .012, .05)], side=(0, 0, 1)), k=.02)
H = [mesh(head, clay('#c0714f', cracks=.6), h=.0125, tris=3600, density=2.2)]; H += eyes(**E, iris_r=.045, pupil=.02, col='#d98a2b', look=(0, -.004))
bristle = lambda q: Sym(U(*[strand([(q[0] + .03 * i, q[1] + .010 * i, q[2] - .006 * i), (q[0] + .06 + .042 * i, q[1] - .05 + .022 * i, q[2] - .06 - .012 * i), (q[0] + .085 + .055 * i, q[1] + .0 + .03 * i, q[2] - .155 - .004 * i * (5 - i))], .042, .006, .8) for i in range(6)], k=.012))
H.append(mesh(bristle((.015, -.545, -.155)), hair('#2a211d', '#5b4a40', (.5, 0, -1), .75), h=.0095, tris=1200, density=2)); H.append(mesh(Sym(brow((.06, -.49, .185), (.31, -.38, .215), .042, .04, .02)), hair('#2a211d', '#54443a', (1, 0, .3), .75), h=.009, tris=700, density=2))
cap_ = Disp(U(Ball((0, .06, .40), (.52, .54, .17), (9, 0, 0)), Ball((0, .10, .33), (.46, .48, .20)), k=.08), add_folds(limb_folds((0, -.5, .5), (0, .7, .4), [(.3, 0, 3, .05), (.6, 60, 2, .05)], .02, .9, 2, (0, 0, 1)))); cap_ = Cut(cap_, Below(.24), Ball((0, .02, .10), (.445, .455, .405)))
H.append(mesh(cap_, plaid('#6a5a44', '#3b3a34', '#b5652e', .16, wrinkle=.0008), h=.013, tris=1400, density=1.6)); peak = And(Shell(Ball((0, -.30, .16), (.44, .42, .20), (14, 0, 0)), .035), Half((0, -.22, 0), (0, 1, 0)), Above(.235)); H.append(mesh(peak, plaid('#6a5a44', '#3b3a34', '#b5652e', .16, wrinkle=0), h=.01, tris=600, sharp=60, density=1.6)); H.append(ball((0, .08, .575), .035, LE, 10))
m.add(*placed(H, C_, S_), weights='DEF-head'); m.add(mesh(Loft([((0, -.03, 1.26), .13, .13), ((0, -.06, 1.44), .115, .12)]), clay('#a85c40'), h=.01, tris=400))
sc = Disp(U(Torus((0, -.035, 1.325), .165, .042, (8, 0, 0)), Torus((0, -.045, 1.375), .135, .036, (4, 5, 0)), k=.02), limb_folds((-.2, 0, 1.33), (.2, 0, 1.33), [(.3, 0, 3, .014), (.7, 20, 3, .014)], .006, .3)); m.add(mesh(sc, cloth('#b23a2a', 'twill'), h=.0075, tris=1000), weights='DEF-spine.003')
m.finish()
