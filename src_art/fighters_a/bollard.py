"""BOLLARD - harbour stevedore, half man half mooring post: barrel belly, forearms like hams, yellow oilskin bib overalls, striped jersey, knit cap, rubber boots, rope."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK = '#d09a7c'
rig = Rig(hip_z=.84, spine=(.98, 1.18, 1.38), neck=1.62, head=1.69, top=1.98, shoulder=(.33, .02, 1.50), elbow=.68, wrist=.98, hip_x=.165, knee_z=.47, ankle_z=.12,
          hand=1.95, foot=.21, arm_r=.13, leg_r=.14, head_y=-.09, neck_y=-.03, finger_fat=1.22, finger_len=.9)
m = Model('bollard', rig)
trunk = torso([(.72, .215, .190, .0), (.84, .270, .245, -.02), (.98, .305, .300, -.055), (1.14, .318, .315, -.065), (1.30, .315, .270, -.035), (1.46, .300, .205, .005), (1.58, .215, .160, .02), (1.67, .150, .140, -.01)], cap=.6)
core = U(trunk, Sym(Cap((.06, .04, 1.70), (.28, .035, 1.585), .075, .095)), Sym(Ball((.13, -.15, 1.44), (.15, .09, .105))), k=.07)

# ---- forearms and hands
arms = U(*both(lambda s: muscles_arm(rig, s, .118, 1.05)), *both(lambda s: arm(rig, s, [(1.0, .096, .094), (1.25, .128, .118), (1.55, .112, .100), (1.85, .074, .066), (2.02, .062, .054)], .6)), k=.04)
skf = And(U(arms, *both(lambda s: hand(rig, s, 1.2, thick=1.3)), k=.022), Sym(Half((.655, 0, 0), (-1, 0, 0)))); b = mesh(skf, skin(SK, .52, blotch=1.6, ruddy='#b84a36'), h=.0075, tris=5000); hands_detail(b, rig, '#dcb09a', 1.5)
b.paint(Fn(lambda P: np.maximum(np.abs(np.abs(P[:, 0]) - .80) - .11, -(P[:, 2] - 1.50) * .5) + .06 * (noise(P, 45, 8) - .5)), fur('#9a6a48', '#c89468', (1, 0, -.3), .7, .4, 260), .0008, .03)
knot = U(X(Torus((0, 0, 0), .020, .0045, squash=(1, .72, 1)), (-.014, 0, 0)), X(Torus((0, 0, 0), .020, .0045, squash=(1, .72, 1)), (.014, 0, 0)), Cap((-.050, -.006, 0), (.0, -.006, 0), .0045), Cap((.0, .006, 0), (.050, .006, 0), .0045))   # reef knot tattoo
b.paint(X(knot, (.815, -.110, 1.535), (1.25, 1.25, 30), (62, 0, 0)), skin('#3f4a55', .55, .5, .2), 0, .0012); m.add(b, density=1.2)

# ---- striped jersey, sleeves pushed up
slv = lambda s: arm(rig, s, [(0, .135, .142), (.3, .134, .138), (.7, .118, .120), (.94, .116, .114), (1.02, .118, .116)], .12)
jf = Disp(U(Off(core, .008), *both(slv), k=.055), folds_arm(rig, .010, .2, 21, 1)); pushed = Sym(Fn(lambda P: np.zeros(len(P))) if False else Loft([((.60, .02, 1.50), .112, .112), ((.63, .02, 1.50), .128, .126), ((.66, .02, 1.50), .120, .118), ((.685, .02, 1.50), .127, .125), ((.71, .02, 1.50), .108, .106)], side=(0, 1, 0), cap=.1))
j = mesh(Cut(U(And(jf, Above(1.02), Sym(Half((.68, 0, 0), (1, 0, 0)))), pushed, k=.012), Sym(Cyl((.690, .02, 1.50), (.78, .02, 1.50), .100)), k=.004), cloth('#ddd5c2', 'knit', .007, .92, .0016, .35), h=.0095, tris=3900)
lvl = lambda P: np.where(np.abs(P[:, 0]) > .36, np.abs(P[:, 0]) - .36 + 1.50, P[:, 2] + .30 * np.clip(np.abs(P[:, 0]) - .24, 0, .12) * 0)
stripe = Fn(lambda P: (np.abs(((np.where(np.abs(P[:, 0]) + .35 * (P[:, 2] - 1.45) > .345, np.abs(P[:, 0]), P[:, 2])) / .056) % 1 - .5) - .235) * .056); j.paint(stripe, cloth('#22314f', 'knit', .007, .92, .0016, .35), 0, .0010); m.add(j)
neck_ = And(Shell(Loft([((0, .0, 1.60), .150, .142), ((0, -.02, 1.665), .134, .132), ((0, -.045, 1.735), .136, .136)], cap=.05), .016), Above(1.615), Below(1.725), k=.012); m.add(mesh(neck_, cloth('#22314f', 'rib', .009, .92, 0, .35), h=.006, tris=600), weights=lambda P, r: (lambda t: {'DEF-spine.003': 1 - t, 'DEF-neck': t})(smooth(P[:, 2], 1.63, 1.75)))

# ---- oilskin bib overalls
OIL = Material(None); _p = leather('#f4b51a', .34, .35, .4, 2.); OIL = _p
wide = [(0, .160, .172), (.45, .148, .160, .006), (.95, .128, .138, .004), (1.15, .122, .134, .004), (1.40, .110, .122, .004)]
leg_ = trousers(rig, trunk, wide, 1.05, .013, .06, 7, 5, 4); bib = Off(core, .020)
bibc = Fn(lambda P: np.where(P[:, 1] < .02, np.maximum(P[:, 2] - 1.455, np.abs(P[:, 0]) - np.interp(P[:, 2], [1.0, 1.12, 1.26, 1.46], [.40, .36, .225, .175])), P[:, 2] - 1.13 - .25 * np.clip(.2 - np.abs(P[:, 0]), 0, 1)) * .85)
ov = And(U(Off(leg_, .004), bib, k=.03), bibc, Above(.30), k=.008); ov = Disp(ov, limb_folds((0, 0, .8), (0, 0, 1.4), [(.42, 35, 3, .022), (.42, -40, 3, .022), (.40, 180, 3, .02)], .006, .5, 4))
o = mesh(ov, OIL, h=.0092, tris=5000); o.stitch(Fn(lambda P: bibc.f(P) + .014), '#8a5a10', 'x', pitch=.013); o.stitch(Fn(lambda P: bibc.f(P) + .024), '#8a5a10', 'x', pitch=.013); o.seam(Fn(lambda P: P[:, 0]), where=Fn(lambda P: np.maximum(P[:, 2] - 1.08, .74 - P[:, 2])))
pocket = Box((0, -.35, 1.335), (.085, .16, .052), .012); o.paint(pocket, OIL, .005, .0012); o.stitch(Off(pocket, -.008), '#8a5a10', 'x', None, .012); o.paint(Fn(lambda P: P[:, 2] - .40 + .16 * (noise(P, 12, 3) - .5)), leather('#8a6a22', .6, .4, .5, 2.), 0, .10)
m.add(o)
for s in (1, -1):                                                                                      # shoulder straps with brass hooks
    path = [(s * .125, -1), (s * .150, -1), (s * .175, -1)]; over = Off(U(jf, core), .006); st = And(Shell(U(over, bib), .010), Fn(lambda P, s=s: np.abs(P[:, 0] * s - np.where(P[:, 1] < .02, .135 + .10 * np.clip(P[:, 2] - 1.40, 0, 1), .163 - .27 * np.clip(1.68 - P[:, 2], 0, .56))) - .027), Fn(lambda P: np.where(P[:, 1] < .02, 1.40, 1.12) - P[:, 2]), k=.004)
    q = mesh(st, OIL, h=.0072, tris=600, lo=((-.05 if s > 0 else -.3), -.40, 1.1), hi=((.3 if s > 0 else .05), .3, 1.75)); m.add(q)
    P1, N1 = surf(And(Shell(bib, .012), Above(1.2)), [(s * .138, -1, 1.415)], (0, 1, 0)); m.add(mesh(X(U(Cut(Cyl((0, .006, 0), (0, -.008, 0), .026, .003), Cyl((0, .02, 0), (0, -.02, 0), .012)), Cyl((0, .006, -.0), (0, -.010, 0), .009, .003)), P1[0] + A((0, -.006, 0))), metal('#b98d3f', .35), h=.0042, tris=360), weights='DEF-spine.003')

# ---- mooring rope over one shoulder and round the belly, hook at the hip
R = []; belt = U(Off(U(jf, core), .012), Off(ov, .004)); n_ = 34
for i in range(n_ + 1):
    a = 2 * math.pi * i / n_; n = A((.62, 0, .785)); u = A((.785, 0, -.62)); vv = A((0, 1, 0)); d = math.cos(a) * u + math.sin(a) * vv; o_ = A((.02, -.02, 1.30)); P1, _ = surf(belt, o_ + d * .9, -d); R.append(P1[0] + d * .012)
rp = rope(R, .0235, '#c4a56c', 9, 3, 3); rp2 = rope([p * 1 + A((-.030, 0, -.040)) + .010 * (p - A((0, 0, 1.3))) for p in R], .0235, '#b8985f', 9, 3, 3)
def ropew(P, r): W = r.weights(P); return {b: w for b, w in W.items() if 'arm' not in b}
m.add(rp, rp2, weights=ropew)
k0 = R[0] if R[0][2] < 1.3 else R[n_ // 2]; hk = U(tube is None and Ball((0, 0, 0), 1) or Torus((0, 0, -.055), .040, .0125, (90, 0, 0)), k=0); hk = Cut(hk, Box((-.035, 0, -.040), (.030, .05, .022), .002)); hk = U(hk, Cyl((0, 0, -.02), (0, 0, .035), .014, .004), Torus((0, 0, .050), .018, .007, (90, 0, 0)), k=.006)
m.add(mesh(X(hk, k0 + A((.030, -.030, -.055)), 1.35, (0, 12, 60)), metal('#5f6266', .45, .9, 1.), h=.006, tris=500), weights='DEF-hips')

# ---- rubber boots
RB = Material(plastic('#23423a', .36).shade, lambda P, N: .00010 * noise(P, 420, 3) + .0016 * ridge(P, (16, 16, 26), 2, 4) ** 4)
for s in (1, -1):
    out = shoe(rig, 1, .385, .082, .118, 1.22, .034, 9, mat_=RB, sole_mat=rubber('#c9b98a'), h=.007, tris=1300, laces=False, cap_line=0, welt=False); a = rig.J['DEF-foot.L']
    shf = leg(rig, 1, [(1.10, .152, .164, .004, .006), (1.4, .138, .150, .004, .012), (1.75, .106, .120, .002, .014), (2, .092, .112, 0, .010), (2.12, .090, .112)], .1); shf = Disp(shf, limb_folds((a[0], .02, .10), (a[0], .02, .46), [(.25, 0, 3, .014), (.25, 180, 3, .014)], .006, .25))
    top = And(Off(shf, .010), Above(.345), Below(.385), k=.012); sh = mesh(Cut(U(And(shf, Below(.38)), top, k=.006), And(Off(shf, -.012), Above(.36)), k=.004), RB, h=.008, tris=1100); sh.paint(Off(top, .003), rubber('#c9b98a'), .001); out.append(sh); m.add(out if s > 0 else [p.mirrored() for p in out])

# ---- head
AT, SZ = (0, -.115, 1.835), .335; F_, P_ = place(AT, SZ)
hd = Head(jaw=1.32, chin=1.45, cheek=1.45, brow=1.35, crown=.84, width=1.06, eye=(.150, .045, .062), upper=.22, lower=-.35, tilt=4, nose_size=.185, nose_wide=1.28, nose_hook=-.1, nose_z=-.12, mouth=(.15, -.295, .55), lip=1., open=(.155, .115), ear_size=.175, ear_turn=40, folds=1.4,
          extra=[Ball((0, -.25, -.50), (.20, .17, .10))])
h = mesh(F_(hd.skin), skin(SK, .52, 1.4, 2.2, '#b84030'), h=.0046, tris=4800); h.paint(F_(Off(hd.lips, .003)), skin('#b56a5a', .42), 0, .0015); h.paint(F_(Ball((0, -.55, -.13), (.16, .16, .10))), skin('#cf7f66', .45, 1.6, 2.5, '#c23a2a'), 0, .03)
stub = Fn(lambda P: np.maximum(P[:, 2] - np.interp(P[:, 1], [-.42, -.25, -.05, .05], [-.17, -.13, -.05, .08]), P[:, 1] - .06) + .10 * (noise(P, 70, 2) - .5)); h.paint(X(stub, AT, SZ), skin('#a5806c', .68, 2.4, .6, '#7a5a50'), 0, .012); h.paint(F_(Off(hd.lips, .003)), skin('#b56a5a', .42), 0, .0015)
h.paint(F_(X(Ball((0, 0, 0), (.007, .3, .075)), (.215, -.35, .115), 1, (0, -24, 0))), skin('#e6b7a0', .36, .3), .002, .0015)
h.paint(X(Fn(lambda P: np.maximum(np.maximum(-.27 + .5 * np.clip(.25 - P[:, 1], 0, 1) - P[:, 2], .07 - P[:, 1]), .16 - np.linalg.norm((P - A((.40, .055, -.01))) * [0, 1, 1], axis=1)) + .09 * (noise(P, 60, 9) - .5)), AT, SZ), fur('#7d3b1c', '#b5683c', (0, .1, -1), .85, .5, 420), .0012, .010)
m.add(h, density=2.5, weights='DEF-head'); m.add(P_(hd.eyes('#4f7f86', .034, .014, (0, 0), '#ecdfd2')), weights='DEF-head'); m.add(P_(hd.teeth('#dccfa8', gap=3, n=7)), weights='DEF-head', density=1.6)
RD = '#7d3b1c'; m.add(mesh(F_(hd.brows(.062, .010, .055, .030, 1.9, 4)), hair(RD, '#c57a45', (1, 0, .2)), h=.0036, tris=900), weights='DEF-head', density=2)
chop = poly2([(-.03, .10), (-.095, .08), (-.115, -.10), (-.215, -.20), (-.265, -.31), (-.215, -.385), (-.10, -.360), (.0, -.27), (.022, -.10)])
SB = Fn(lambda P: np.where(np.abs(P[:, 0]) > .12, chop(P[:, 1:3] + .018 * (noise(P, 22, 3) - .5)[:, None]), .2) * .9); SF = And(Disp(Off(Cut(hd.bald, Sym(Ball((.42, .06, 0), (.09, .13, .19)))), .030), lambda P: -.020 * noise(P * [1, 1, .30], 26, 4) - .012 * noise(P * [1, 1, .3], 60, 5)), SB, k=.030)
SF = And(SF, Fn(lambda P: np.abs(P[:, 0]) - .45)); g = np.random.default_rng(8); CT = []
for z in np.arange(.06, -.36, -.052):
    for y in np.arange(-.25, .02, .050):
        q = A((0, y + g.uniform(-.012, .012), z + g.uniform(-.012, .012)))
        if chop(q[None, 1:3])[0] < -.012: CT += tufts(hd.bald, [(1, q[1], q[2])], (-1, 0, 0), lambda P: A((0, -.30, -1)), .135, .034, .34, .05, .5, int(g.integers(1e6)), 4, .16, .2)
SF = U(SF, Sym(Many(CT, .010)), k=.012)
m.add(mesh(F_(SF), hair(RD, '#c57a45', (0, -.25, -1)), h=.0042, tris=2300, lo=(-.19, -.30, 1.62), hi=(.19, .0, 1.90)), weights='DEF-head', density=1.6)
cp = Off(hd.bald, .030); cut_ = Fn(lambda P: .150 - .10 * P[:, 1] * 0 - .22 * np.clip(P[:, 1], -.1, .5) - P[:, 2]); crown_ = Loft([((0, .05, .10), .375, .425, 2.1), ((0, .07, .34), .345, .385, 2.1), ((0, .11, .52), .23, .25), ((0, .16, .60), .10, .11)], cap=.8)
cap = And(U(cp, crown_, k=.04), cut_, Above(.0), k=.02); cap = Disp(cap, lambda P: -.010 * np.sin(P[:, 2] * 24 + 3 * noise(P, 4, 3)) * smooth(P[:, 2], .30, .42)); ed = Fn(lambda P: cut_.f(P)); roll = And(Off(U(cp, crown_, k=.04), .030), ed, Fn(lambda P: -cut_.f(P) - .150), k=.03)
c = mesh(F_(Cut(U(cap, roll, k=.012), Off(hd.bald, -.03))), cloth('#a5382a', 'rib', .010, .95, 0, .4), h=.0056, tris=2200); m.add(c, weights='DEF-head', density=1.1)
m.finish()
