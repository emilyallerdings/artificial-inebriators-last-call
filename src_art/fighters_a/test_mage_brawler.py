"""THE BARTENDER - broad, neat and dangerous: rolled sleeves, burgundy waistcoat, bow tie, long apron, bar towel, gloves that glow like a lit cocktail."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK = '#8a5538'
rig = Rig(hip_z=.96, spine=(1.07, 1.22, 1.38), neck=1.57, head=1.64, top=1.90, shoulder=(.255, .02, 1.49), elbow=.55, wrist=.82, hip_x=.115, knee_z=.52, ankle_z=.11,
          hand=1.55, foot=.18, arm_r=.10, leg_r=.11, head_y=-.035, finger_fat=1.08)
m = Model('test_mage_brawler', rig)
trunk = torso([(.90, .148, .118, .0), (1.00, .155, .125, -.003), (1.12, .152, .122, -.010), (1.26, .185, .135, -.008), (1.41, .228, .142, .002), (1.52, .180, .112, .015), (1.585, .092, .088, .0)], cap=.5)
core = U(trunk, Sym(Ball((.105, -.085, 1.40), (.115, .065, .095))), Sym(Cap((.05, .03, 1.60), (.22, .03, 1.535), .05, .068)), Sym(Ball((.10, .09, 1.40), (.10, .06, .15))), k=.05)

# ---- strong bare forearms and gloves
fore = U(*both(lambda s: muscles_arm(rig, s, .092, 1.05)), *both(lambda s: arm(rig, s, [(1.02, .074, .072), (1.28, .088, .080), (1.6, .070, .062), (2, .046, .040)], .6)), k=.03); HD = U(*both(lambda s: hand(rig, s, 1.1)), k=0)
skf = And(U(fore, HD, k=.02), Sym(Half((.505, 0, 0), (-1, 0, 0))), Sym(Half((.80, 0, 0), (1, 0, 0))))
b = mesh(skf, skin(SK, .5, ruddy='#7a2c1c'), h=.0065, tris=2400)
def veins(P): x = np.abs(P[:, 0]); return .0022 * sum(np.exp(-((P[:, 1] - .02 - a - .018 * np.sin(x * 26 + f)) / .0035) ** 2) for a, f in ((-.03, 0), (.015, 2.), (.045, 4.))) * smooth(x, .56, .62) * (P[:, 2] > 1.50)
b.detail(veins)
for k_, (x, r_) in enumerate(((.625, .030),)):                                                                 # tattoo: coupe glass on the left forearm
    tat = Poly([(-.030, .035), (.030, .035), (.020, .015), (.004, .006), (.004, -.025), (.018, -.032), (-.018, -.032), (-.004, -.025), (-.004, .006), (-.020, .015)], .2, (x, -.05, 1.505), (0, 90, 0)); b.paint(tat, skin('#3a2a30', .55, .5, .2), 0, .0015)
m.add(b, density=1.3)
GL = U(Off(HD, .0035), *both(lambda s: arm(rig, s, [(1.80, .058, .054), (1.92, .052, .047), (2.03, .047, .041)], .2)), k=.012); GL = And(GL, Sym(Half((.768, 0, 0), (-1, 0, 0)))); cuff = Sym(Torus((.772, .02, 1.49), .052, .007, (0, 90, 0), (1, 1.05, 1)))
g = mesh(U(GL, cuff, k=.006), leather('#2a2420', .48, 1., .7), h=.0058, tris=4600)
GLOW = glow('#ff6a10', .55, '#ffa030'); GL2 = glow('#25d5c8', .9, '#c8fff0')
kn = [rig.J[f'DEF-f_{f}.0{j}.L'] for f in FINGERS for j in (1, 2)]; h_ = rig.hand
g.paint(Sym(Many([Ball(p + A((0, 0, .013 * h_)), (.013 * h_, .0095 * h_, .010 * h_)) for p in kn[::2]])), GLOW, .0035, .0012)                  # glowing knuckle studs
lines = Many([Cap(A((rig.wrist - .02, .02, 1.49 + .03 * h_)), kn[2 * i] + A((-.012 * h_, 0, .02 * h_)), .0032 * h_) for i in range(4)] + [Cap(kn[2 * i] + A((.012 * h_, 0, .012 * h_)), rig.E[f'DEF-f_{f}.03.L'] + A((-.004, 0, .010 * h_)), .0030 * h_) for i, f in enumerate(FINGERS)])
g.paint(Sym(Off(lines, .0006)), GLOW, -.001, .0012); g.paint(Sym(Ball((rig.wrist + .055 * h_, .02, 1.49 - .02 * h_), (.024 * h_, .024 * h_, .014 * h_))), GLOW, .001, .003)                 # veins of light, palm
g.paint(Off(cuff, .002), metal('#b88a3c', .3), 0); g.paint(Sym(Fn(lambda P: np.abs(P[:, 0] - .797) - .0045)), GLOW, 0, .001); m.add(g, density=1.5)

# ---- shirt with rolled sleeves
slv = lambda s: arm(rig, s, [(0, .096, .100), (.35, .092, .096), (.7, .086, .088), (.86, .086, .086)], .15)
shf = Disp(U(Off(core, .008), *both(slv), k=.04), folds_arm(rig, .007, .15, 11, 1)); roll = Sym(Loft([((.462, .02, 1.49), .088, .088), ((.485, .02, 1.49), .097, .097), ((.512, .02, 1.49), .097, .097), ((.530, .02, 1.49), .086, .086)], side=(0, 1, 0), cap=.1)); hole = Sym(Cyl((.50, .02, 1.49), (.60, .02, 1.49), .078))
sh = mesh(Cut(U(And(shf, Above(1.02), Sym(Half((.50, 0, 0), (1, 0, 0)))), roll, k=.006), hole, k=.004), cloth('#d9d3c4', 'twill', .004, .82, .0014, .25), h=.0078, tris=4300)
sh.detail(lambda P: -.0028 * np.exp(-((np.abs(P[:, 0]) - .497) / .0035) ** 2)); sh.seam(Fn(lambda P: np.abs(P[:, 0]) - .238 - .04 * (P[:, 2] - 1.49)), .002, .004); m.add(sh)
m.add([p for s in (1, -1) for p in [mesh(X(Torus((0, 0, 0), .099, .0055, (0, 90, 0), (1, 1, 1.0)), (s * .405, .021, 1.49)), metal('#b88a3c', .3), h=.0045, tris=420)]])    # sleeve garters
collar = And(Shell(Loft([((0, .012, 1.545), .094, .090), ((0, .002, 1.605), .090, .087), ((0, -.012, 1.650), .098, .096)], cap=.1), .009), Above(1.555), Fn(lambda P: P[:, 2] - 1.632 + .22 * np.clip(.05 - np.abs(P[:, 0]), 0, 1) * (P[:, 1] < 0))); collar = Cut(collar, Poly([(0, 1.572), (.05, 1.68), (-.05, 1.68)], .2, (0, -.1, 0)))
m.add(mesh(collar, cloth('#e2dccd', 'twill', .004, .8, .0008, .2), h=.0048, tris=800)); m.add(mesh(Loft([((0, .012, 1.52), .078, .076), ((0, -.030, 1.78), .062, .062)], cap=.2), skin(SK, .5), h=.008, tris=500))
yk = float(surf(U(core, collar), (0, -1, 1.572), (0, 1, 0))[0][0, 1]) - .008
bow = U(Sym(Loft([((.004, 0, 0), .013, .012), ((.028, -.006, .003), .020, .013), ((.062, .002, .006), .031, .011), ((.074, .010, .007), .029, .006)], side=(0, 0, 1), cap=.3)), Box((0, -.008, 0), (.013, .012, .015), .006), k=.004); bo = mesh(X(bow, (0, yk, 1.572)), cloth('#17151a', 'rib', .003, .42, .0006, .2), h=.0036, tris=900); bo.detail(lambda P: -.003 * np.exp(-((P[:, 2] - 1.572) / .004) ** 2) * smooth(np.abs(P[:, 0]), .075, .02)); m.add(bo, weights='DEF-spine.003')

# ---- waistcoat, buttons, chain, towel
vee = Fn(lambda P: np.where(P[:, 1] < .02, P[:, 2] - 1.300 - 2.5 * np.abs(P[:, 0]), -1.) * .35)
wst = And(Off(core, .018), Above(.955), Below(1.545), vee, Fn(lambda P: np.where(P[:, 1] < 0, 1.03 - .85 * (.095 - np.abs(np.abs(P[:, 0]) - .05)) - P[:, 2], -1) * .5), Sym(Half((.205, 0, 1.45), (1, 0, .12))), k=.004); wst = Disp(wst, limb_folds((0, 0, 1.0), (0, 0, 1.5), [(.25, 45, 3, .016), (.25, -45, 3, .016)], .0045, .3, 8))
w = mesh(wst, cloth('#6c1a28', 'twill', .005, .62, .0010, .4, '#4a0f1a'), h=.0064, tris=3000); w.seam(Fn(lambda P: P[:, 0] - .014), .003, .003, Fn(lambda P: P[:, 1])); w.paint(Fn(lambda P: np.where(P[:, 1] > .06, -1., 1.) * 1. + 0 * P[:, 0]), cloth('#241a22', 'twill', .004, .62, .0014, .2), 0)
w.paint(Fn(lambda P: np.where(P[:, 1] < .02, np.abs(vee.f(P) + .010) - .009, .1)), cloth('#8a2a38', 'rib', .004, .5, 0, .3), .0022, .0008); pk = Sym(Box((.105, -.16, 1.150), (.036, .06, .005), .004, (0, -5, 0))); w.paint(pk, cloth('#8a2a38', 'rib', .004, .5, 0, .3), .0028); m.add(w)
m.add(buttons(wst, [(0, z) for z in np.linspace(1.045, 1.270, 5)])); P1, N1 = surf(wst, [(x, -1, 1.155 - .050 * (1 - ((x - .050) / .05) ** 2)) for x in np.linspace(0, .100, 9)], (0, 1, 0)); m.add(tube(P1 + N1 * .005, .0032, metal('#c9a04e', .3), 6, 2))
over = U(Off(shf, .012), Off(wst, .008)); tw = And(Shell(Disp(over, lambda P: -.004 * np.sin((P[:, 0] + .1 * P[:, 2]) * 130)), .011), Fn(lambda P: np.abs(P[:, 0] + .150 + .10 * (P[:, 2] - 1.5)) - .050 - .006 * np.sin(P[:, 2] * 40)), Fn(lambda P: np.where(P[:, 1] < .02, 1.235, 1.30) - P[:, 2] + .02 * P[:, 0]), k=.005)
t = mesh(tw, cloth('#d8d6cc', 'knit', .005, .95, .0012, .2), h=.0062, tris=1500, lo=(-.27, -.22, 1.2), hi=(-.05, .22, 1.66)); t.paint(Fn(lambda P: np.minimum(np.abs(np.abs(P[:, 2] - 1.275) - .012) - .004, .3)), cloth('#2a6f73', 'knit', .005, .95, 0), 0); m.add(t, weights=lambda P, r: (lambda W: W)(r.weights(P)))

# ---- trousers, apron, shoes
pants = trousers(rig, trunk, [(0, .112, .124), (.5, .094, .104, .004, -.004), (1, .074, .080, 0, -.004), (1.5, .070, .080, 0, .012), (1.9, .070, .088, 0, .004)], 1.05, .009); p = mesh(pants, cloth('#26262c', 'twill', .004, .8, .0014, .5, '#1a1a20'), h=.0078, tris=2600); m.add(p)
AP = U(torso([(.46, .205, .175, -.015, 2.3), (.75, .196, .172, -.012, 2.3), (.98, .172, .148, -.006), (1.06, .165, .142, -.004)], cap=.1), Off(pants, .010), k=.03); AP = Disp(AP, hem_folds((0, 0, 0), 8, .013, 1.0, .5, .3, 9))
ap = And(Shell(AP, .008), Above(.475), Below(1.045), Fn(lambda P: P[:, 1] - .015 - .05 * smooth(P[:, 2], .9, .5)), k=.004); a = mesh(ap, cloth('#33302e', 'canvas', .005, .9, .0012, .6, '#211f1e'), h=.0075, tris=2200, lo=(-.27, -.26, .45), hi=(.27, .09, 1.06)); a.stitch(Fn(lambda P: P[:, 2] - .492), '#8a7a5a', 'x'); a.stitch(Fn(lambda P: P[:, 1] + .002 - .05 * smooth(P[:, 2], .9, .5)), '#8a7a5a', 'z')
stain = Fn(lambda P: np.hypot(P[:, 0] + .07, P[:, 2] - .70) - .035 + .03 * (noise(P, 30, 3) - .5)); a.paint(stain, cloth('#3d2a24', 'canvas', .005, .7, 0), 0, .012); m.add(a, weights=skirt(rig, .75, 1.0))
st = mesh(And(Shell(Off(U(pants, wst, ap), .004), .009), Above(1.018), Below(1.052), k=.004), leather('#4a2c18', .42, 1.), h=.0055, tris=1300, lo=(-.24, -.23, 1.0), hi=(.24, .2, 1.07)); m.add(st, weights='DEF-hips')
yb, nb = surf(U(pants, wst, ap), (0, -1, 1.035), (0, 1, 0)); m.add(mesh(X(Cut(Box((0, 0, 0), (.030, .006, .024), .005), Box((0, 0, 0), (.018, .02, .013), .003)), yb[0] + A((0, -.014, 0))), metal('#b88a3c', .3), h=.004, tris=400), weights='DEF-hips')
for s in (1, -1): m.add(shoe(rig, s, .315, .054, .080, .95, .022, 8, mat_=leather('#2a1712', .28, .5, .5), sole_mat=leather('#171210', .6), h=.0058, tris=1100, laces=True))

# ---- head: fade haircut swept back, neat beard, one-sided half smile
AT, SZ = (0, -.045, 1.775), .272; F_, P_ = place(AT, SZ)
hd = Head(jaw=1.10, chin=1.15, cheek=1.05, brow=1.0, eye=(.150, .03, .080), upper=.26, lower=-.46, tilt=5, nose_size=.128, nose_wide=1.28, nose_z=-.14, mouth=(.112, -.288, .35), lip=1.25, folds=.7, ear_size=.125)
h = mesh(F_(hd.skin), skin(SK, .48, ruddy='#7a2c1c'), h=.0040, tris=5200); h.paint(F_(Off(hd.lips, .003)), skin('#7a4438', .4), 0, .0015); BK = '#17110f'
top = lambda P: np.interp(P[:, 1], [-.42, -.30, -.20, -.10, -.02, .03], [-.27, -.245, -.22, -.15, -.02, .10])
beard = Fn(lambda P: np.maximum(np.maximum(P[:, 2] - top(P), P[:, 1] - .045), -Ball((0, -.42, -.285), (.132, .3, .052)).f(P) - .0) + .012 * (noise(P, 40, 2) - .5)); mst = Fn(lambda P: np.maximum(np.abs(P[:, 2] + .232 + .35 * np.abs(P[:, 0]) ** 1.4) - .020, np.maximum(np.abs(P[:, 0]) - .135, P[:, 1])))
earb = Sym(Ball((.40, .055, -.01), (.085, .115, .155))); B = X(Cut(U(beard, mst, k=.01), earb), AT, SZ); bm_ = And(Disp(F_(Off(hd.bald, .040)), lambda P: -.0022 * noise(P, 160, 3)), B, k=.010); m.add(mesh(bm_, hair(BK, '#4a352a', (0, 0, -1), .8), h=.0040, tris=1700, lo=(-.12, -.2, 1.62), hi=(.12, .0, 1.83)), weights='DEF-head', density=1.8)
line = Fn(lambda P: np.maximum(np.where(P[:, 1] < -.05, .245 - .25 * (np.abs(P[:, 0]) - .1) * (np.abs(P[:, 0]) > .1), np.interp(P[:, 1], [-.05, .02, .10, .2, .45], [.10, .08, -.05, -.16, -.20])) - P[:, 2], -9)); h.paint(X(Cut(line, earb), AT, SZ), fur(BK, '#3a2a22', (0, .5, -1), .85, .4, 700), .0006, .006)
m.add(h, density=2.6, weights='DEF-head'); m.add(P_(hd.eyes('#6b4422', .043, .018, (.0, .0), '#e6ddd0')), weights='DEF-head')
m.add(mesh(F_(hd.brows(.036, .030, .030, .045, 1.75)), hair(BK, '#4a352a', (1, 0, .2)), h=.0031, tris=800), weights='DEF-head', density=2)
H = []
for i, y in enumerate(np.linspace(-.30, .30, 9)):
    for x in np.linspace(-.20, .20, 6): H += tufts(hd.bald, [(x * (1 - .25 * abs(i - 3) / 5), y, 1)], (0, 0, -1), lambda P, x=x: A((x * .5, 1, .30)), .20 - .008 * i, .056, .34 + (.30 if i < 2 else 0), .02, .62, i * 7 + int(20 * x) + 30, 4, .05, .4)
m.add(mesh(F_(Many(H, .030)), hair(BK, '#54402f', (0, 1, .1)), h=.0046, tris=2000), weights='DEF-head', density=1.6)
m.finish()
