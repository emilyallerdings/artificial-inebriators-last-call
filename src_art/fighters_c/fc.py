"""Pieces shared by the fighters of this folder, on top of toonkit. Blender space: Z up, faces -Y, left = +X."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'fighters_b'))
from fb import *


def sleeves(m, rig, mat_, r=(.075, .062, .052), cut=(-.12, 1.93), amp=.007, tris=1300, cuff=None):
    """Both sleeves; r: radius at shoulder, elbow, wrist. cuff: material of a turned-back cuff."""
    a, b, c = r
    for s in (1, -1):
        f = sleeve(rig, s, [(-.12, a * 1.08, a * 1.05), (.2, a, a * 1.02), (.7, (a + b) / 2, (a + b) / 2), (1, b, b), (1.5, (b + c) / 2 * 1.04, (b + c) / 2), (2, c, c)],
                   [(.10, 0, 3, .016), (.45, 170, 3, .013), (.52, 10, 3, .013), (.88, 160, 3, .011)], amp, cut)
        m.add(mesh(f, mat_, h=.0075, tris=tris, sharp=60))
        if cuff:
            x = rig.elbow + (rig.wrist - rig.elbow) * (cut[1] - 1); m.add(mesh(Cyl((s * (x - .05), rig.sh[1], rig.sh[2]), (s * x, rig.sh[1], rig.sh[2]), c * 1.16, .006), cuff, h=.007, tris=360, sharp=50), weights='DEF-forearm.' + 'RL'[s > 0])


def hands(m, rig, mat_, r=(.045, .034), start=1.5, nails=None, tris=2300, thick=1.):
    """Both hands with the forearm from arm position `start` on. nails: nail colour for bare skin."""
    for s in (1, -1):
        x = rig.elbow + (rig.wrist - rig.elbow) * (start - 1)
        f = U(arm(rig, s, [(start - .1, r[0], r[0]), (2, r[1] * 1.05, r[1])]), hand(rig, s, 1.04, thick=thick), k=.02)
        q = m.add(mesh(And(f, Half((s * x, 0, 0), (-s, 0, 0))), mat_, h=.0068, tris=tris, density=1.2))[0]
        if nails: hands_detail(q, rig, nails, .8)


def legs(m, rig, mat_, r=(.105, .078, .066), hip=(.165, .125), top=.10, amp=.009, tris=2800, end=1.93):
    """Trousers; hip: half width and depth of the seat, top: how far they reach above the hip joint."""
    a, b, c = r; z = rig.hip_z
    seat = Loft([((0, 0, z - .07), hip[0] * .86, hip[1] * .92, 2.5), ((0, 0, z + .02), hip[0], hip[1], 2.5), ((0, 0, z + top), hip[0] * .96, hip[1] * .94, 2.4)], cap=.2)
    L = lambda s: Disp(leg(rig, s, [(0, a, a * 1.12), (.5, (a + b) / 2, (a + b) / 2 * 1.08), (1, b, b * 1.1), (1.5, (b + c) / 2, (b + c) / 2 * 1.06), (end, c, c * 1.06)], cap=.3),
                       limb_folds((s * rig.hip_x, 0, z), (s * rig.hip_x, 0, rig.ankle_z), [(.08, 0, 3, .015), (.5, 180, 3, .015), (.55, 10, 2, .014), (.9, 0, 4, .012)], amp, .22, 5 + s))
    m.add(mesh(U(seat, *both(L), k=.03), mat_, h=.0085, tris=tris))


def shoes(m, rig, mat_, length=.29, width=.056, height=.09, **k):
    for s in (1, -1): m.add(*shoe(rig, s, length, width, height, mat_=mat_, tris=1000, **k))


def trunk(rings, amp=.006, seed=2, cap=.3):
    z0, z1 = rings[0][0], rings[-1][0]
    return Disp(torso(rings, cap=cap), limb_folds((0, 0, z0), (0, 0, z1), [(.15, 20, 3, .02), (.35, 160, 3, .018), (.6, 0, 2, .02)], amp, .6, seed))


def coat(rings, thick=.012, folds=8, amp=.018, open_=.05, top=9.):
    """Long skirt part of a coat or robe, open at the front by +-open_ metres."""
    f = Shell(Disp(Loft([((0, r[3] if len(r) > 3 else 0, r[0]), r[1], r[2], 2.3) for r in rings], cap=.05), hem_folds((0, 0, 0), folds, amp, rings[-1][0] - .08, rings[0][0])), thick)   # fold first, then hollow: the other way round deep folds tear holes
    z = [r[0] for r in rings]; f = And(f, Above(min(z) + .01), Below(max(z) - .005))
    if open_: f = Cut(f, Fn(lambda P: np.where(P[:, 1] < 0, np.abs(P[:, 0]) - open_ * (1 + 1.4 * smooth(P[:, 2], max(z), min(z))), 9.)))
    return f


def buttons(m, pts, col, r=.012, weights='auto'):
    for p in pts: m.add(ball(p, (r, r * .5, r), col, 10), weights=weights)


def face(col, eye='#6b4a2a', wide=.42, jaw=(.30, .30, .22), nose_=(.13, 1.), up=.3, low=-.45, tilt=0, eye_r=.085, brows='#3a2c22', brow_t=.03, ears=.14, mouth=-.29, cheeks=.10, lips=None, look=(0, 0), iris_r=.042):
    """A sculpted head in unit space: (parts, field)."""
    E = dict(at=(.165, -.37, .05), r=eye_r); add, cutn = nose((0, -.49, -.09), nose_[0], (0, -.41, .10), nose_[1])
    h = U(Ball((0, .03, .12), (wide, .45, .40)), Ball((0, -.10, -.18), (wide * .86, .36, .28)), Ball((0, -.18, -.33), jaw), k=.16)
    h = U(h, add, k=.045); h = U(h, Sym(Ball((.23, -.33, -.10), (.13, .11, cheeks))), Sym(Loft([((.05, -.43, .165), .03, .04), ((.17, -.43, .19), .04, .045), ((.30, -.32, .15), .025, .035)], side=(0, 0, 1))), k=.06)
    h = U(h, lids(**E, upper=up, lower=low, tilt=tilt), k=.018); h = Cut(U(h, Sym(ear((wide * .97, .02, .0), ears)), k=.025), sockets(**E), cutn, k=.008)
    if lips: h = U(h, Loft([((-.12, -.41, mouth), .022, .03), ((0, -.47, mouth), .036, .04), ((.12, -.41, mouth), .022, .03)], side=(0, 0, 1)), k=.02)
    h = Cut(h, Loft([((-.15, -.44, mouth + .012), .009, .05), ((0, -.50, mouth), .012, .05), ((.15, -.44, mouth + .012), .009, .05)], side=(0, 0, 1)), k=.014)
    H = [mesh(h, col if isinstance(col, Material) else skin(col), h=.0125, tris=3600, density=2.2)]
    if lips: H[0].paint(Loft([((-.13, -.42, mouth), .03, .06), ((0, -.47, mouth), .045, .07), ((.13, -.42, mouth), .03, .06)], side=(0, 0, 1)), skin(lips, .35), 0, .006)
    H += eyes(**E, iris_r=iris_r, pupil=.019, col=eye, look=look)
    if brows: H.append(mesh(Sym(brow((.06, -.45, .175), (.30, -.35, .20), brow_t, brow_t, .02)), hair(brows), h=.009, tris=600, density=2))
    return H, h


def run(table):
    """bodies.py <name> ... builds the named entries."""
    import traceback
    for n in [a for a in ARGS if a in table] or list(table): table[n]()
