"""THE REGULAR - a veteran who never left the bar: long worn duster, battered hat, walrus moustache, waistcoat, cartridge belt and holster."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK = '#bd8464'
rig = Rig(hip_z=.96, spine=(1.07, 1.22, 1.37), neck=1.55, head=1.62, top=1.90, shoulder=(.235, .02, 1.475), elbow=.53, wrist=.80, hip_x=.115, knee_z=.52, ankle_z=.12,
          hand=1.42, foot=.18, arm_r=.10, leg_r=.11, head_y=-.035, finger_fat=1.05)
m = Model('test_gunner', rig)

# ---- hands and the body under the clothes (only a guide for the clothes)
H_ = U(*both(lambda s: hand(rig, s, 1.05)), *both(lambda s: arm(rig, s, [(1.80, .040, .036), (2.05, .038, .032)])), k=.015)
hb = mesh(H_, skin(SK, .55, blotch=1.4), h=.0062, tris=3400); hands_detail(hb, rig, '#caa088', 1.4); m.add(hb, density=1.3)
trunk = torso([(.90, .150, .118, .0), (1.00, .160, .128, -.005), (1.12, .160, .135, -.022), (1.25, .175, .135, -.012), (1.40, .200, .130, .005), (1.50, .165, .105, .015), (1.57, .085, .080, .0)], cap=.5)
core = U(trunk, Sym(Ball((.09, -.060, 1.38), (.10, .06, .09))), Sym(Cap((.05, .03, 1.58), (.20, .03, 1.52), .045, .06)), k=.05)

# ---- trousers and boots
tl = lambda s: leg(rig, s, [(0, .106, .124, .0, .0), (.5, .098, .108, .004, -.004), (1, .078, .086, 0, -.004), (1.5, .078, .088, 0, .012), (1.85, .082, .096, 0, .004)], .3)
pants = U(And(Off(trunk, .004), Below(1.06)), *both(tl), k=.05)
pants = Disp(pants, add_folds(*[limb_folds((s * .115, 0, .95), (s * .115, 0, .12), [(.50, 10, 4, .015), (.48, 180, 3, .016), (.88, 0, 5, .013), (.86, 180, 4, .013), (.10, -30 * s, 3, .016)], .010, .17, 5 + s) for s in (1, -1)]))
p = mesh(pants, cloth('#4a4238', 'canvas', .005, .9, .0018, .8, '#2f2922'), h=.0078, tris=2600)
p.seam(Fn(lambda P: P[:, 1] - .0), where=Fn(lambda P: np.abs(np.abs(P[:, 0]) - .115) * -1 + .06)); m.add(p)
for s in (1, -1):
    m.add(shoe(rig, s, .33, .060, .098, 1.0, .026, 9, mat_=leather('#4b2d1a', .52, 1.2, 1.2), sole_mat=leather('#241912', .7), h=.006, tris=900, laces=False))
    st = lathe([(0, .006), (.004, .010), (.010, .010), (.014, .004), (.016, 0)], metal('#a58a55', .4), (0, .125, .085), (0, 1, 0), 10); st.turn(z=9).move(x=.115); m.add(st if s > 0 else st.mirrored(), weights='DEF-foot' + ('.L' if s > 0 else '.R'))

# ---- shirt (collar and cuffs), waistcoat with buttons and a watch chain
sh = mesh(And(Off(core, .006), Above(1.22), Fn(lambda P: P[:, 1] + .02)), cloth('#c9bfa6', 'twill', .004, .85, .0016, .3), h=.007, tris=900); m.add(sh)
collar = And(Shell(Loft([((0, .012, 1.52), .092, .088), ((0, .002, 1.585), .088, .086), ((0, -.012, 1.63), .098, .096)], cap=.1), .010), Above(1.535), Fn(lambda P: P[:, 2] - 1.612 + .25 * np.clip(.05 - np.abs(P[:, 0]), 0, 1) * (P[:, 1] < 0)))
collar = Cut(collar, Poly([(0, 1.545), (.055, 1.66), (-.055, 1.66)], .2, (0, -.1, 0))); m.add(mesh(collar, cloth('#c9bfa6', 'twill', .004, .85, .001, .3), h=.0048, tris=700))
neckk = mesh(Loft([((0, .012, 1.50), .074, .072), ((0, -.030, 1.76), .062, .062)], cap=.2), skin(SK, .55, blotch=1.4), h=.008, tris=500); m.add(neckk)
knot = U(Ball((0, -.100, 1.548), (.026, .020, .022)), Poly([(-.010, 0), (.010, 0), (.036, -.13), (.008, -.155), (-.026, -.135)], .012, (0, -.112, 1.545), (-7, 0, 0), .004), k=.012); m.add(mesh(knot, cloth('#6d1f1c', 'plain', .004, .55, .0012), h=.005, tris=600))
vee = Fn(lambda P: np.where(P[:, 1] < 0, P[:, 2] - 1.285 - 3.2 * np.abs(P[:, 0]), -1.) * .3)
waist = And(Off(core, .016), Above(.965), Below(1.50), vee, Fn(lambda P: np.where(P[:, 1] < 0, 1.02 - .8 * (.09 - np.abs(np.abs(P[:, 0]) - .055)) - P[:, 2], -1) * .5), Sym(Half((.21, 0, 0), (1, 0, 0))), k=.004)
waist = Disp(waist, limb_folds((0, 0, 1.0), (0, 0, 1.5), [(.25, 40, 3, .016), (.25, -45, 3, .016), (.12, 5, 2, .014)], .005, .3, 8))
w = mesh(waist, cloth('#5b4a33', 'twill', .006, .82, .0014, .6, '#3f3322'), h=.0065, tris=1700)
w.seam(Fn(lambda P: P[:, 0] - .012), .003, .003, Fn(lambda P: P[:, 1]))
pk = Sym(Box((.095, -.16, 1.145), (.036, .06, .006), .004, (0, -6, 0))); w.paint(pk, leather('#3a2a1c', .6), .003); w.stitch(Fn(lambda P: vee.f(P) + .004), '#a8946a', 'z', Fn(lambda P: P[:, 1]), .009)
m.add(w)
P1, N1 = surf(waist, [(0, -1, z) for z in np.linspace(1.045, 1.265, 5)], (0, 1, 0)); m.add([lathe([(-.003, .0085), (.002, .0095), (.0035, .007), (.0025, .003), (.0025, 0)], metal('#b08a45', .35), q, n, 12, 50) for q, n in zip(P1, N1)])
P1, N1 = surf(waist, [(x, -1, 1.150 - .055 * (1 - ((x - .045) / .05) ** 2)) for x in np.linspace(-.004, .095, 9)], (0, 1, 0)); m.add(tube(P1 + N1 * .005, .0034, metal('#c9a04e', .3), 6, 2))

# ---- cartridge belt and holster
hipf = Off(U(pants, waist), .004); tilt = lambda P: P[:, 2] - 1.000 + .16 * P[:, 0]
belt = And(Shell(hipf, .012), Fn(lambda P: np.abs(tilt(P)) - .031), k=.006); bl = mesh(belt, leather('#5e351b', .45, 1.2, 1.), h=.0058, tris=1300, lo=(-.28, -.26, .9), hi=(.28, .24, 1.1))
bl.stitch(Fn(lambda P: tilt(P) - .025), '#c6a468'); bl.stitch(Fn(lambda P: tilt(P) + .025), '#c6a468'); m.add(bl, weights='DEF-hips')
yb, nb = surf(belt, (0, -1, 1.0), (0, 1, 0)); m.add(mesh(X(U(Cut(Box((0, 0, 0), (.040, .007, .034), .006), Box((0, 0, 0), (.026, .02, .021), .004)), Box((.006, -.004, 0), (.026, .004, .004), .003)), yb[0] + A((0, -.004, 0))), metal('#b99455', .34), h=.004, tris=600), weights='DEF-hips')
an = np.radians(np.r_[np.arange(-72, -24, 8.5), np.arange(26, 60, 8.5), np.arange(130, 232, 9)]); d = np.stack([np.sin(an), -np.cos(an), 0 * an], 1); O = A((0, 0, 1.0)) + np.stack([0 * an, 0 * an, -.16 * np.sin(an) * .18], 1)
Pb, Nb = surf(belt, O + d * .5, -d)
for q, n in zip(Pb, Nb): c = q + n * .004; m.add(lathe([(0, .0068), (.038, .0068), (.0385, .0052), (.046, .0050), (.053, .003), (.055, 0)], metal('#c79a48', .28), c + A((0, 0, .024)), (0, 0, -1), 6), weights='DEF-hips')
hol = U(Loft([((.232, -.01, .985), .024, .050), ((.246, -.015, .90), .026, .050), ((.246, -.035, .80), .022, .036), ((.243, -.05, .735), .018, .026)], cap=.4), Box((.232, 0, .99), (.018, .046, .030), .012), k=.02); hol = Cut(hol, Loft([((.232, -.01, 1.06), .015, .040), ((.240, -.02, .93), .015, .034)], cap=.3), k=.005)
hh = mesh(hol, leather('#5e351b', .45, 1.2), h=.005, tris=700); hh.stitch(Fn(lambda P: np.abs(P[:, 1] + .02 + (.985 - P[:, 2]) * .12) - .030), '#c6a468', 'z', Below(.95)); m.add(hh, weights=lambda P, r: (lambda t: {'DEF-hips': 1 - t, 'DEF-thigh.L': t})(smooth(P[:, 2], .98, .84) * .85))
butt = U(Loft([((.234, .035, .985), .013, .020), ((.232, .035, 1.03), .013, .019), ((.232, .058, 1.075), .015, .022)], cap=.6), k=.0); gb = mesh(butt, wood('#6a3a1c', '#2c160a', 2, .38), h=.005, tris=400); gm_ = mesh(U(Box((.234, -.012, 1.018), (.011, .032, .024), .006), Loft([((.234, .02, 1.035), .004, .007), ((.234, .042, 1.062), .004, .005)]), k=.008), metal('#5b5d63', .3), h=.005, tris=400); m.add(gb, gm_, weights='DEF-hips')

# ---- the duster: shoulders, sleeves, open front, long tails with a back slit, shoulder cape, turned-up collar
coat_in = U(torso([(.36, .275, .225, .055, 2.2), (.60, .258, .222, .035, 2.2), (.85, .246, .205, .015, 2.3), (1.02, .218, .180, .002), (1.20, .200, .165, -.005), (1.38, .228, .176, .002), (1.49, .205, .128, .02), (1.56, .105, .100, .01)], cap=.3), Sym(Cap((.06, .03, 1.565), (.235, .02, 1.515), .055, .078)), k=.05)
slv = lambda s: arm(rig, s, [(0, .092, .094), (.35, .086, .088), (.7, .076, .078, .002), (1, .070, .070, .004), (1.4, .066, .066), (1.78, .064, .064), (1.86, .066, .066)], .2)
openf = lambda P: np.interp(P[:, 2], [.3, .7, .98, 1.2, 1.42, 1.53, 1.6], [.150, .115, .105, .095, .080, .070, .06])                                       # front edge
co = U(coat_in, *both(slv), k=.045); fo = [limb_folds((s * .235, .02, 1.475), (s * .80, .02, 1.475), [(.52, 0, 5, .013), (.50, 200, 3, .013), (.88, 20, 4, .011), (.12, 40, 3, .015), (.10, 180, 3, .015)], .0085, .14, 11 + s) for s in (1, -1)]
co = Disp(co, add_folds(hem_folds((0, .04, 0), 7, .017, 1.00, .40, .6, 5), limb_folds((0, 0, 1.0), (0, 0, 1.5), [(.10, 70, 3, .018), (.10, -70, 3, .018), (.45, 150, 3, .02), (.45, 210, 3, .02)], .0045, .35, 6), *fo))
hem = lambda P: .355 + .018 * np.sin(5 * np.arctan2(P[:, 0], -P[:, 1] + .03) + 1) - P[:, 2]
coat = And(Shell(co, .011), Fn(hem), Sym(Half((.795, 0, 0), (1, 0, 0))), Below(1.60), k=.004); front = Fn(lambda P: np.where(P[:, 1] < .03, openf(P) - np.abs(P[:, 0]), -1.) * .8)
slit = Fn(lambda P: np.where((P[:, 1] > .05), .004 + .055 * smooth(P[:, 2], .80, .36) - np.abs(P[:, 0]), -1) - 9 * (P[:, 2] > .80)); coat = And(coat, front, Fn(lambda P: slit.f(P) * .8))
CO = leather('#6b5136', .66, .8, 1.25, 1.3); c = mesh(coat, CO, h=.0082, tris=5700, lo=(-.83, -.36, .33), hi=(.83, .40, 1.62))
c.stitch(Fn(lambda P: hem(P) + .022), '#a68d5e', where=None); c.stitch(Fn(lambda P: np.where(P[:, 1] < .03, openf(P) + .012 - np.abs(P[:, 0]), .3)), '#a68d5e', 'z', Fn(lambda P: np.abs(P[:, 0]) - .3)); c.seam(Fn(lambda P: P[:, 0]), where=Fn(lambda P: .05 - P[:, 1]))
c.seam(Fn(lambda P: np.abs(P[:, 0]) - .222 + .10 * (P[:, 2] - 1.47)), .003, .004, Fn(lambda P: 1.36 - P[:, 2])); c.seam(Fn(lambda P: np.abs(P[:, 0]) - .745), .003, .004); c.stitch(Fn(lambda P: np.abs(P[:, 0]) - .737), '#a68d5e', 'y')
def dust(P): return P[:, 2] - .50 - .12 * (noise(P, 11, 4) - .5)
c.paint(Fn(dust), leather('#8d7a5c', .85, .8, .6, 1.3), 0, .16)
sk_w = skirt(rig, .9, .97)
m.add(c, weights=sk_w)
cape = And(Shell(Off(co, .013), .010), Fn(lambda P: 1.325 - .02 * np.cos(4 * np.arctan2(P[:, 0], P[:, 1])) + .32 * np.clip(np.abs(P[:, 0]) - .20, 0, 1) - P[:, 2]), Below(1.585), Sym(Half((.385, 0, 1.47), (1, 0, .35))), Fn(lambda P: np.where(P[:, 1] < .03, openf(P) + .012 - np.abs(P[:, 0]), -1.) * .8), k=.004)
cp = mesh(cape, CO, h=.0078, tris=1700, lo=(-.45, -.3, 1.25), hi=(.45, .32, 1.62)); cp.stitch(Fn(lambda P: 1.340 - .02 * np.cos(4 * np.arctan2(P[:, 0], P[:, 1])) + .32 * np.clip(np.abs(P[:, 0]) - .20, 0, 1) - P[:, 2]), '#a68d5e'); m.add(cp)
col = Shell(Loft([((0, .030, 1.52), .112, .112), ((0, .034, 1.60), .118, .118), ((0, .040, 1.665), .140, .142)], cap=.05), .011)
col = And(col, Above(1.535), Fn(lambda P: P[:, 2] - 1.655 + .28 * np.clip(-P[:, 1] - .0, 0, 1)), Fn(lambda P: np.where(P[:, 1] < 0, .052 + .3 * np.clip(P[:, 2] - 1.53, 0, 1) - np.abs(P[:, 0]), -1.) * .8), k=.004); q = mesh(col, CO, h=.0058, tris=900); m.add(q, weights='DEF-spine.003')
badge = Poly([((.026 if i % 2 == 0 else .012) * math.sin(i * math.pi / 5), (.026 if i % 2 == 0 else .012) * math.cos(i * math.pi / 5)) for i in range(10)], .007, round=.0015); yb = surf(cape, (-.155, -1, 1.40), (0, 1, 0)); m.add(mesh(X(badge, yb[0][0] + yb[1][0] * .004, 1, (-8, 0, 18)), metal('#b9a06a', .45, .9, 1.), h=.0028, tris=420), weights='DEF-spine.003')
# cuffs of the shirt
m.add(mesh(And(Shell(And(Sym(Off(arm(rig, 1, [(1.6, .046, .043), (2.05, .046, .042)], .1), .0)), Above(0)), .008), Sym(Half((.765, 0, 0), (-1, 0, 0))), Sym(Half((.818, 0, 0), (1, 0, 0)))), cloth('#c9bfa6', 'twill', .004, .85, .001, .3), h=.005, tris=800))

# ---- head: hat, moustache, stubble, eye patch of shadow
AT, SZ = (0, -.045, 1.755), .275; F_, P_ = place(AT, SZ)
hd = Head(jaw=1.04, chin=1.05, cheek=1.25, brow=1.25, eye=(.150, .03, .078), upper=.02, lower=-.38, tilt=-7, nose_size=.150, nose_wide=1.05, nose_hook=.35, nose_z=-.15, mouth=(.110, -.300, -.3), lip=.8, bags=1.5, folds=1.5, ear_size=.14)
def wrinkles(P):
    Q = (P - AT) / SZ; r = 0
    for zz in (.215, .265, .315): r = r - np.exp(-((Q[:, 2] - zz + .018 * np.cos(9 * Q[:, 0])) / .007) ** 2) * smooth(np.abs(Q[:, 0]), .24, .08) * (Q[:, 1] < -.1)
    for k, sl in ((0, .15), (1, -.25), (2, -.6)): x = np.abs(Q[:, 0]); r = r - np.exp(-((Q[:, 2] - .02 - sl * (x - .24) + .02 * k) / .006) ** 2) * smooth(x, .235, .255) * smooth(x, .34, .29) * (Q[:, 1] < 0)
    return .0011 * r
h = mesh(Cut(F_(hd.skin), X(Off(Loft([((0, 0, .004), .1, .138), ((0, 0, .3), .1, .138)], cap=.05), .0), (0, -.014, 1.826), 1.06, (-7, 3, 0))), skin(SK, .56, 1.6, 2., '#a03a28'), h=.0040, tris=4700); h.detail(wrinkles); h.paint(F_(Off(hd.lips, .003)), skin('#a3604f', .5), 0, .0015)
stub = Fn(lambda P: np.maximum(P[:, 2] - np.interp(P[:, 1], [-.42, -.25, -.05, .05], [-.23, -.17, -.02, .10]), P[:, 1] - .06) + .10 * (noise(P, 60, 2) - .5)); h.paint(X(stub, AT, SZ), skin('#a07b68', .7, 2., .5, '#6a5a55'), 0, .012)
m.add(h, density=2.6, weights='DEF-head'); m.add(P_(hd.eyes('#6f8f8a', .040, .017, (0, .002), '#ddcdbb')), weights='DEF-head')
GR = hair('#6f675e', '#cfc6b8', (0, 0, -1)); m.add(mesh(F_(hd.brows(.056, -.035, .050, .045, 1.8, 3)), hair('#6f675e', '#c9bfb0', (1, 0, .2)), h=.0031, tris=800), weights='DEF-head', density=2)
MU = []
for j, (x, z, L) in enumerate(((.022, -.205, .15), (.055, -.205, .18), (.090, -.215, .20), (.120, -.235, .21), (.045, -.235, .13), (.085, -.250, .15))): MU += tufts(hd.bald, [(x, -1, z)], (0, 1, 0), lambda P, j=j, x=x: A((.35 + 3.2 * x, .05 + x, -1.)), L, .040, .30, .05, .68, 70 + j, 4, .02, .35)
m.add(mesh(F_(Sym(U(*MU, k=.018))), GR, h=.0031, tris=1300), weights='DEF-head', density=2)
HR = []
for i, zz in enumerate((.12, .02, -.10)):
    for j, a in enumerate((114, 128, 142, 156, 172)):
        dd = A((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); HR += tufts(hd.bald, A((0, .05, zz)) + dd, -dd, lambda P: A((.05, .25, -1)), .20, .062, .22, 0, .5, i * 5 + j, 4, .06, .5)
under = And(Off(hd.bald, .022), Above(-.20), Fn(lambda P: np.where(P[:, 2] > .02, -.02, .10) - P[:, 1]), Fn(lambda P: .13 - P[:, 1] + .8 * np.clip(P[:, 2] + .0, -.2, .1)), k=.02)
m.add(mesh(F_(Sym(U(under, Many(HR, .022), k=.02))), GR, h=.0044, tris=1700), weights='DEF-head', density=1.4)
# hat: pinched crown, curled and dented brim, band
rot_ = (-7, 3, 0); hc = (0, -.014, 1.826)
brim = Fn(lambda P: np.abs(P[:, 2] - (.050 * np.clip(np.abs(P[:, 0]) / .17, 0, 1.4) ** 2.2 - .030 * np.clip(-P[:, 1] / .2, -.35, 1.2) ** 2 + .005 * np.sin(6 * np.arctan2(P[:, 1], P[:, 0]) + 1))) * .8 - .0045, (-.2, -.24, -.06), (.2, .24, .09)); rim_ = Fn(lambda P: np.hypot(P[:, 0] / .184, P[:, 1] / .240) * .19 - .19)
crown = Loft([((0, .0, -.02), .104, .142, 2.1), ((0, .0, .04), .102, .138, 2.1), ((0, .0, .10), .090, .120, 2.2), ((0, .004, .142), .072, .102, 2.3)], cap=.35)
crown = Cut(crown, Ball((0, .012, .175), (.026, .095, .046)), k=.035); crown = Cut(crown, Sym(Ball((.105, -.075, .125), (.040, .050, .045))), k=.035)
hat = U(And(brim, rim_, k=.006), crown, k=.018); hat = Cut(hat, Loft([((0, 0, -.06), .096, .132), ((0, 0, .05), .094, .128)], cap=.4)); FE = leather('#4d3a29', .85, .25, 1.1); bandf = And(Off(crown, .006), Above(.008), Below(.040), k=.004)
hx = lambda f: X(f, hc, 1.06, rot_); hm = mesh(hx(U(hat, bandf)), FE, h=.0048, tris=2500, lo=(-.24, -.28, 1.76), hi=(.24, .29, 2.06)); hm.paint(hx(Off(bandf, .002)), leather('#231711', .4), .001); hm.stitch(X(Fn(lambda P: rim_.f(P) + .010), hc, 1.06, rot_), '#8c7550', where=None)
m.add(hm, weights='DEF-head', density=1.2)
m.finish(face=.52)
