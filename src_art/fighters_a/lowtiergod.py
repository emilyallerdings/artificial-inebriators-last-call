"""LOWTIERGOD - the streamer as a cartoon: always in the middle of a shout. Flat top with a skin fade, thin moustache and goatee, black T-shirt over gym arms, heavy gold chain, joggers, white trainers."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *

SK, RU = '#c58e6c', '#ad5844'
rig = Rig(hip_z=.96, spine=(1.07, 1.22, 1.37), neck=1.545, head=1.615, top=1.90, shoulder=(.232, .02, 1.470), elbow=.53, wrist=.80, hip_x=.112, knee_z=.52, ankle_z=.12,
          hand=1.46, foot=.18, arm_r=.10, leg_r=.11, head_y=-.035, finger_fat=1.05)
m = Model('lowtiergod', rig)
trunk = torso([(.90, .148, .118, .0), (1.00, .150, .122, -.002), (1.12, .146, .116, -.006), (1.25, .176, .126, -.006), (1.40, .208, .132, .004), (1.50, .170, .105, .015), (1.57, .085, .080, .0)], cap=.5)
core = U(trunk, Sym(Ball((.092, -.070, 1.385), (.108, .062, .085))), Sym(Cap((.05, .03, 1.575), (.20, .03, 1.52), .045, .062)), k=.05)

# ---- gym arms, hands, neck
arms = U(*both(lambda s: muscles_arm(rig, s, .080, 1.15)), *both(lambda s: arm(rig, s, [(1.05, .056, .056), (1.3, .062, .056), (1.7, .046, .040), (2, .038, .032)], .6)), k=.02)
b = mesh(And(U(arms, *both(lambda s: hand(rig, s, 1.05)), k=.022), Sym(Half((.300, 0, 0), (-1, 0, 0)))), skin(SK, .50, blotch=.9, ruddy=RU), h=.0062, tris=4800); hands_detail(b, rig, '#d3a184', 1.2); m.add(b, density=1.3)
neckf = U(Loft([((0, .012, 1.48), .082, .078), ((0, -.012, 1.60), .070, .070), ((0, -.022, 1.76), .060, .060)], cap=.3), Sym(Cap((.035, .0, 1.68), (.075, .02, 1.54), .022, .028)), k=.03)
m.add(mesh(U(And(Off(core, .001), Above(1.47), Sym(Half((.12, 0, 0), (1, 0, 0)))), neckf, k=.03), skin(SK, .50, blotch=.9, ruddy=RU), h=.0066, tris=900))

# ---- the T-shirt: tight at chest and arms, loose at the waist, LTG across it
TEE = lambda: cloth('#17171b', 'plain', .003, .88, .0006, .25, '#1f1f25')
slv = lambda s: arm(rig, s, [(-.10, .098, .102), (.15, .098, .102), (.45, .090, .094), (.70, .086, .090)], .1)
f = U(Off(core, .013), torso([(.905, .172, .142, .0), (1.00, .168, .140, -.002), (1.12, .164, .134, -.006), (1.24, .172, .130, -.006), (1.34, .160, .110, -.004)], cap=.4), *both(slv), k=.04)
f = Disp(f, add_folds(limb_folds((0, 0, .92), (0, 0, 1.5), [(.10, 30, 3, .016), (.12, -40, 3, .016), (.16, 180, 4, .018), (.45, 180, 3, .018)], .0055, .32, 6), folds_arm(rig, .0035, .12, 23, 1.)))
nk = Fn(lambda P: np.where(P[:, 1] < .02, .118 - np.hypot(P[:, 0], (P[:, 2] - 1.605) * 1.15), .112 - np.hypot(P[:, 0], (P[:, 2] - 1.645) * 1.0))); hem = Fn(lambda P: .915 + .008 * np.sin(4 * np.arctan2(P[:, 0], P[:, 1])) - P[:, 2])
tee = And(Shell(f, .015), nk, hem, Sym(Half((.440, 0, 0), (1, 0, 0))), k=.003); t = mesh(tee, TEE(), h=.0062, tris=4600, lo=(-.47, -.26, .88), hi=(.47, .26, 1.62))
t.paint(Fn(lambda P: np.abs(nk.f(P) + .009) - .009), cloth('#101014', 'rib', .004, .9, 0), .0016, .001); t.stitch(Fn(lambda P: np.abs(P[:, 0]) - .422), '#3a3a44', 'y', pitch=.009); t.stitch(Fn(lambda P: hem.f(P) + .018), '#3a3a44', pitch=.009)
seg = lambda a, b_: lambda q: (lambda h_: np.linalg.norm(q - A(a) - h_[:, None] * (A(b_) - A(a)), axis=1))(np.clip(((q - A(a)) @ (A(b_) - A(a))) / ((A(b_) - A(a)) @ (A(b_) - A(a))), 0, 1))
LT = [((-.105, .040), (-.105, -.040)), ((-.105, -.040), (-.060, -.040)), ((-.036, .040), (.030, .040)), ((-.003, .040), (-.003, -.040)), ((.110, .040), (.056, .040)), ((.056, .040), (.056, -.040)), ((.056, -.040), (.110, -.040)), ((.110, -.040), (.110, -.002)), ((.110, -.002), (.084, -.002))]
def letters(P): q = np.stack([P[:, 0] - .22 * (P[:, 2] - 1.335), P[:, 2] - 1.335], 1); return np.where(P[:, 1] < 0, np.min([seg(a, b_)(q) for a, b_ in LT], 0) - .0100, .2)
t.paint(Fn(letters), paint('#f2f2ee', .6, .15, '#17171b', 0.), .0005, .0010); m.add(t, density=1.3)

# ---- the chain: flat curb links lying on the shirt and round the neck
ON = U(And(Off(f, .015), nk), Off(core, .002), Off(neckf, .001)); P0 = []
for a in np.linspace(-180, 180, 73)[:-1]:
    r = math.radians(a); el = float(np.interp(abs(a), [0, 25, 50, 80, 180], [-.24, -.02, .55, 1.15, 1.0])); d = A((math.sin(r), -math.cos(r), el)); d /= np.linalg.norm(d); q, n = surf(ON, A((0, .0, 1.505)) + d * .34, -d); P0.append(np.r_[q[0] + n[0] * .0078, n[0]])
P0 = A(P0)
for _ in range(3): P0 = (np.roll(P0, 1, 0) + 2 * P0 + np.roll(P0, -1, 0)) / 4
c_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[P0, P0[:1]][:, :3], axis=0), axis=1))]; NL = 54; Q0 = np.stack([np.interp(np.linspace(0, c_[-1], NL, endpoint=False), c_, np.r_[P0, P0[:1]][:, k_]) for k_ in range(6)], 1); P1 = [(q[:3], q[3:] / np.linalg.norm(q[3:])) for q in Q0]
GO = lambda: metal('#f7e3a6', .26, .15, .1); links = []
for i, (q, n) in enumerate(P1):
    d = P1[(i + 1) % NL][0] - P1[i - 1][0]; d /= np.linalg.norm(d); u = np.cross(n, d); u /= np.linalg.norm(u); d2 = d * .80 + u * .6
    links.append(Cap(q - d2 * .0085, q + d2 * .0085, .0070))
m.add(mesh(Many(links), GO(), h=.0040, tris=3000), weights=lambda P, r: (lambda k_: {'DEF-spine.003': 1 - k_, 'DEF-neck': k_})(smooth(P[:, 2], 1.52, 1.60) * .5), density=1.3)

# ---- joggers with a white stripe, trainers
pants = trousers(rig, trunk, [(0, .112, .128), (.4, .104, .118, .004, -.002), (1, .080, .090, 0, -.004), (1.5, .072, .086, 0, .010), (1.80, .056, .068, 0, .006), (1.95, .050, .060)], 1.03, .0105, .05, 57, 4, 4)
p = mesh(And(pants, Above(.150)), cloth('#23232a', 'plain', .003, .92, .0010, .3), h=.0076, tris=3000)
p.paint(Fn(lambda P: np.where(np.abs(P[:, 0]) > rig.hip_x + .01, np.abs(P[:, 1] - .004) - .011, .2)), cloth('#e8e8e4', 'plain', .003, .85, 0), .0006, .001); p.paint(Below(.185), cloth('#17171b', 'rib', .005, .92, 0), .0012, .001); m.add(p)
for s in (1, -1): m.add(shoe(rig, s, .315, .056, .088, 1.03, .030, 8, mat_=leather('#eceae4', .55, .5, .4), sole_mat=rubber('#f4f2ec'), h=.0056, tris=1300))

# ---- the head, shouting
AT, SZ = (0, -.045, 1.755), .272; F_, P_ = place(AT, SZ)
class Shout(Head):
    """The mouth of somebody at the top of his lungs: a tall oval instead of a wedge, with full lips."""
    def _mouth(self, base, f, mw, mz, sm, ow, oh):
        base = U(base, Ball((0, -.265, -.515), (.165, .150, .095)), k=.06); y_ = f(0, mz + oh * .3); g_ = lambda x, z: float(surf(base, (x, -1, z), (0, 1, 0))[0][0, 1]); f = lambda x, z: min(g_(x, z), y_ + .035 + .5 * abs(x))   # the jaw drops with the mouth
        n = 17; T = np.sin(np.linspace(-math.pi / 2, math.pi / 2, n)); arc = np.sqrt(np.maximum(1 - T * T, 0)); up = [(t * ow, mz + oh * .10 + oh * .28 * a ** .8) for t, a in zip(T, arc)]; lo = [(t * ow * .94, mz + oh * .10 - oh * .72 * a ** .9) for t, a in zip(T, arc)]
        self.hole = Poly(up + [(x, z - 1e-4) for x, z in lo[::-1]], .5, (0, -.45, 0)); self.mouth_box = (ow, oh, mz, sm)
        rim = lambda L, r_, out: Loft([((x, f(x, z + out * a) + .004, z + out * a), r_ * (.50 + .50 * a), r_ * (.50 + .50 * a)) for (x, z), a in zip(L, arc)], side=(0, 0, 1), sub=2)
        self.lips = U(rim(up, .024, .010), rim(lo, .031, -.012), k=.01); self._mf = f; b_ = U(base, self.lips, k=.018)
        return Cut(b_, And(self.hole, Half((0, -.18, 0), (0, 1, 0))), k=.010)
hd = Shout(jaw=.99, chin=1.0, cheek=.62, brow=.62, crown=.97, width=.985, eye=(.146, .040, .083), upper=.26, lower=-.42, tilt=5, nose_size=.098, nose_wide=1.55, nose_hook=-.1, nose_z=-.125, mouth=(.118, -.330, .0), lip=1.45, open=(.122, .245), folds=.45, bags=0., ear_size=.122, ear_turn=16)
def lines(P):
    Q = (P - AT) / SZ; r = 0
    for zz in (.215, .255): r = r - np.exp(-((Q[:, 2] - zz + .012 * np.cos(9 * Q[:, 0])) / .007) ** 2) * smooth(np.abs(Q[:, 0]), .20, .06) * (Q[:, 1] < -.1)
    return .0006 * r
h = mesh(F_(hd.skin), skin(SK, .50, .8, .7, RU), h=.0038, tris=5600); h.detail(lines); h.paint(F_(Off(hd.lips, .003)), skin('#a8685a', .38, .5, .4), 0, .004)
lx = lambda P: np.abs(P[:, 0]); front = lambda P, v: np.where(P[:, 1] < -.05, v, .3); gr = lambda P, s_=1: .05 * (noise(P, 95, s_) - .5) + .03 * (noise(P, 160, s_ + 3) - .5)      # grain: stubble is hairs, not paint
ST = lambda k: skin(mix(SK, '#1d1210', k), .62, 1.4, .3, '#3a241c')
jawl = Fn(lambda P: np.maximum(P[:, 2] - np.interp(P[:, 1], [-.46, -.36, -.22, -.08, .02, .06], [-.45, -.40, -.33, -.22, -.02, .10]), np.maximum(P[:, 1] - .075, -.68 - P[:, 2])) + gr(P))
goat = Fn(lambda P: front(P, np.maximum(np.hypot(lx(P) / 1.25, (P[:, 2] + .590)) - .140, -(np.hypot(lx(P), P[:, 2] + .335) - .178))) + gr(P, 5))
soul = Fn(lambda P: front(P, np.hypot(lx(P) * 1.3, (P[:, 2] + .545) * .9) - .028) + gr(P, 7))
stache = Fn(lambda P: front(P, np.maximum(np.maximum(np.abs(P[:, 2] + .205 + .9 * np.clip(lx(P) - .03, 0, 1) ** 1.7) - .013 * smooth(lx(P), .005, .03) - .004, lx(P) - .160), .006 - lx(P))) + .5 * gr(P, 9))
side = Fn(lambda P: front(P, np.maximum(np.abs(np.hypot(lx(P), (P[:, 2] + .345) * .80) - .176) - .010, P[:, 2] + .235)) + .8 * gr(P, 11))
for fld, k, so in ((jawl, .42, .045), (goat, .68, .030), (side, .55, .018), (stache, .80, .010), (soul, .62, .020)): h.paint(X(fld, AT, SZ), ST(k), 0, so * SZ)
BK = '#15100f'
# the fade: skin at the neck, darker the higher it gets, a sharp line at the temples
edge = lambda P: np.interp(P[:, 1], [-.30, -.165, -.150, -.05, .02, .20, .45], [.30, .235, .15, .08, .08, -.02, -.06])
for up, k, so in ((.0, .45, .055), (.075, .75, .045), (.150, .93, .030)): h.paint(X(Fn(lambda P, up=up: edge(P) + up * (P[:, 1] > -.10) - P[:, 2] + .6 * gr(P, 13)), AT, SZ), ST(k), 0, so * SZ)
m.add(h, density=2.8, weights='DEF-head'); m.add(P_(hd.eyes('#3a2417', .043, .018, (0, .0), '#efe9e2')), weights='DEF-head')
# teeth of his own: small and even, tongue behind them
ow, oh, mz, sm = hd.mouth_box; y0 = hd._mf(0, mz + oh * .3) + .036
def row(z0, hgt, wide, n_):
    w = 2 * wide / n_; return mesh(Many([Box((x, y0 + .10 * (abs(x) / ow) ** 2.2, z0 + .012 * (x / ow) ** 2), (w * .475, .014, hgt / 2 * (1 - .12 * (i_ % 2))), .008, (0, 0, math.degrees(math.atan2(.18 * x, ow * ow) * .8))) for i_, x in enumerate(-wide + w * (np.arange(n_) + .5))], .003), plain('#f4f0e6', .25), h=.0065, tris=700)
gumy = lambda z0, s_: mesh(Loft([((x, y0 + .012 + .10 * (abs(x) / ow) ** 2.2, z0), .022, .016) for x in np.linspace(-ow * .85, ow * .85, 7)], side=(0, 0, 1)), skin('#a85850', .35), h=.010, tris=200)
top_, bot = mz + oh * .27, mz - oh * .50
th = [row(top_, .050, ow * .86, 8), gumy(top_ + .036, 1), row(bot + .010, .036, ow * .60, 7), gumy(bot - .018, -1), mesh(U(Ball((0, y0 + .10, mz - oh * .36), (ow * .52, .10, oh * .15))), skin('#b05a56', .35), h=.012, tris=260), mesh(And(Ball((0, -.17, mz), (ow * 1.15, .16, oh * .95)), Half((0, y0 + .085, 0), (0, -1, 0))), plain('#260b0d', .6), h=.014, tris=300)]
m.add(P_(th), weights='DEF-head', density=1.6)
m.add(mesh(F_(hd.brows(.021, .018, .012, .050, 1.62, n=8)), hair(BK, '#3a2a24', (1, 0, .25)), h=.0026, tris=800), weights='DEF-head', density=2)
# hair: short sponge curls, squared off, a straight line across the forehead
curl = lambda P: -.020 * (noise(P, 13, 3) - .5) - .040 * np.abs(noise(P, 32, 6) - .5) ** .7
line = Fn(lambda P: np.interp(P[:, 1], [-.45, -.20, -.12, .02, .20, .45], [.285, .280, .240, .235, .20, .15]) - P[:, 2] + .012 * (noise(P, 60, 8) - .5))
top = U(Loft([((0, .070, .16), .300, .355, 2.2), ((0, .060, .30), .318, .374, 2.4), ((0, .044, .42), .330, .384, 2.6), ((0, .036, .50), .302, .348, 2.6)], cap=.5), Off(hd.bald, .012), k=.04)
crowns = [Ball((.30 * math.cos(a) * rr, .045 + .335 * math.sin(a) * rr, .530 + .018 * math.sin(7 * a + 9 * rr) - .05 * rr ** 3), .044 + .008 * math.sin(5 * a)) for rr, n_ in ((.08, 3), (.36, 9), (.66, 16), (.96, 23)) for a in np.linspace(0, 2 * math.pi, n_, endpoint=False) + rr * 5]
m.add(mesh(F_(And(Disp(U(top, Many(crowns, .02), k=.03), curl), line, k=.010)), hair(BK, '#4a3830', (.2, .3, 1), .95), h=.0044, tris=5000), weights='DEF-head', density=1.8)
for s in (1, -1): q = surf(F_(hd.bald), (s * .5, AT[1] + .030 * SZ, AT[2] - .105 * SZ), (-s, 0, 0))[0][0]; m.add(box(q + A((s * .003, -.002, 0)), (.0050, .0105, .0105), metal('#f4f7fa', .08, 0, 0), .0012), weights='DEF-head')
m.finish(face=.56)
