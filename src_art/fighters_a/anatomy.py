"""Heads, mouths, leg muscles and hair for the fighters in this folder. Unit head space: about 1 tall, centre 0, face to -Y."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'toon'))
from toonkit import *


class Head:
    """Human head from bone landmarks. skin: field to mesh; lips, brow line etc. stay available for painting.

    jaw, chin, cheek, brow: 1 = normal; eye = (x, z, r); mouth = (half width, z, smile -1..1); open: None or (half width, height) of an open mouth.
    """
    def __init__(self, jaw=1., chin=1., cheek=1., brow=1., crown=1., width=1., eye=(.155, .03, .085), upper=.30, lower=-.42, tilt=8., nose_size=.125, nose_wide=1., nose_hook=0., nose_z=-.15, nose_y=0.,
                 mouth=(.115, -.285, .1), lip=1., open=None, ears=True, ear_size=.13, bags=.0, folds=.6, turn=6, ear_turn=24, extra=(), carve=()):
        W = width; ex, ez, er = eye; mw, mz, sm = mouth
        skull = Ball((0, .07, .14 * crown), (.345 * W, .41, .355 * crown)); fore = Ball((0, -.10, .20), (.27 * W, .25, .24))
        face = Loft([((0, -.07, .16), .315 * W, .31, 2.3), ((0, -.09, -.02), .305 * W, .30, 2.4), ((0, -.10, -.20), .270 * W * jaw ** .6, .285, 2.6), ((0, -.115, -.34), .225 * W * jaw, .265, 2.7), ((0, -.16, -.44), .150 * W * chin, .20, 2.6)], cap=.35)
        jawb = Sym(Loft([((.265 * W * jaw ** .5, .07, -.06), .055, .07), ((.250 * W * jaw, .045, -.25), .065 * jaw, .075), ((.15 * W * jaw, -.17, -.40), .07 * jaw, .07), ((.03, -.30, -.435), .07 * chin, .07 * chin)]))
        neck = Loft([((0, .08, -.10), .20 * W, .22), ((0, .09, -.60), .20 * W * jaw ** .5, .21)], cap=.1)
        base = U(U(skull, fore, k=.12), face, jawb, k=.09); base = U(base, Ball((0, -.355, -.425), (.085 * chin, .06 * chin, .062 * chin)), Sym(Ball((.205 * W, -.285, -.085), (.095 * cheek, .075 * cheek, .062 * cheek), (0, 20, 30))), k=.07)
        base = U(base, Ball((0, -.335, mz), (.145, .085, .105)), k=.07)                                                   # muzzle
        base = Cut(base, Sym(Ball((ex, -.44, ez + .005), (er * 1.45, .085, er * .95), (0, 0, 12))), k=.05)
        ey = float(surf(base, (ex, -1, ez), (0, 1, 0))[0][0, 1]) + er * .72; self.eye = (ex, ey, ez); self.er, self.turn = er, turn
        base = U(base, Sym(Loft([((.02, -.385 - .012 * brow, ez + er * 1.15), .035, .034 * brow), ((ex * .75, -.375 - .02 * brow, ez + er * 1.42), .036, .040 * brow), ((ex * 1.6, -.29 - .01 * brow, ez + er * 1.25), .030, .034 * brow)], side=(0, 1, 0))), k=.05)
        yb = float(surf(base, (0, -1, ez + .01), (0, 1, 0))[0][0, 1]); yn = float(surf(base, (0, -1, nose_z), (0, 1, 0))[0][0, 1])
        self.nose_at = (0, yn - nose_size * .42 + nose_y, nose_z); nadd, ncut = nose(self.nose_at, nose_size, (0, yb + .012, ez + .035), nose_wide, nose_hook)
        base = U(base, nadd, k=.028); base = U(base, lids(self.eye, er, upper, lower, tilt, .016, turn), k=.022)
        if folds: base = Cut(base, Sym(Loft([((.075 * nose_wide, yn - .03, nose_z + .02), .010, .010), ((.135, yn + .012, (nose_z + mz) / 2), .012 * folds, .013 * folds), ((mw * 1.38, yn + .05, mz - .02), .004, .004)], sub=5)), k=.022)
        if bags:
            q = surf(base, [(ex - er * .75, -1, ez - er * 1.05), (ex, -1, ez - er * 1.50), (ex + er * 1.0, -1, ez - er * 1.05)], (0, 1, 0))[0]; q[:, 1] -= .004
            base = Cut(base, Sym(Loft([(q[0], .004, .004), (q[1], .009 * bags, .009 * bags), (q[2], .003, .003)])), k=.020)
        f = lambda x, z: float(surf(self._b, (x, -1, z), (0, 1, 0))[0][0, 1]); self._b = base; self.lips = None; self.mouth = mouth; self.open = open
        if open is None:
            q = [(t * mw, f(t * mw, mz + sm * .05 * t * t), mz + sm * .05 * t * t) for t in (-1, -.5, 0, .5, 1)]; g = lambda p, dy, dz: (p[0], p[1] + dy, p[2] + dz)
            up = Loft([(g(p, .004, .010 * lip * (1 - abs(t)) + .002), (.006 + .013 * lip * (1 - t * t)) * (1 if t else .92), .005 + .012 * lip * (1 - t * t)) for p, t in zip(q, (-1, -.5, 0, .5, 1))], side=(0, 0, 1))
            lo = Loft([(g(p, .004, -.018 * lip * (1 - t * t) - .002), .005 + .016 * lip * (1 - t * t), .004 + .016 * lip * (1 - t * t)) for p, t in zip(q, (-1, -.5, 0, .5, 1))], side=(0, 0, 1))
            self.lips = U(up, lo); base = U(base, self.lips, k=.014); base = Cut(base, Loft([(g(p, -.010, 0), .0045, .024) for p in q], side=(0, 0, 1)), k=.010); base = Cut(base, Ball((0, f(0, mz - .075) - .012, mz - .072), (.075, .022, .020)), k=.04)
        else: base = self._mouth(base, f, mw, mz, sm, *open)
        for a in extra: base = U(base, a, k=.03)
        base = Cut(base, ncut, k=.008)
        if ears: base = U(base, Sym(ear((.372 * W, .055, -.01), ear_size, ear_turn)), k=.022)
        for c in carve: base = Cut(base, c, k=.02)
        self.bald = base; self.skin = Cut(U(base, neck, k=.04), sockets(self.eye, er, turn))

    def _mouth(self, base, f, mw, mz, sm, ow, oh):
        """Open mouth: a crescent hole with lips, two rows of teeth, tongue (parts from teeth())."""
        n = 9; T = np.linspace(-1, 1, n); up = [(t * ow, mz + oh * .30 + sm * .13 * ow / .15 * t * t) for t in T]; lo = [(t * ow, mz - oh * .70 * (1 - t * t) + oh * .30 * t * t + sm * .13 * ow / .15 * t * t) for t in T]
        poly = [(x, z) for x, z in up] + [(x, z - 1e-4) for x, z in lo[::-1]]; self.hole = Poly(poly, .5, (0, -.45, 0)); self.mouth_box = (ow, oh, mz, sm)
        rim = lambda L, r: Loft([((x, f(x, z) + .006, z), r * (.55 + .45 * (1 - t * t)), r * (.55 + .45 * (1 - t * t))) for (x, z), t in zip(L, T)], side=(0, 0, 1), sub=3)
        self.lips = U(rim(up, .017), rim(lo, .022)); self._mf = f; b = U(base, self.lips, k=.02); deep = Ball((0, -.24, mz), (ow * 1.12, .17, oh * 1.15 + sm * .05))
        return Cut(b, And(self.hole, Half((0, -.18, 0), (0, 1, 0))), k=.008)

    def teeth(self, col='#e9e0cc', gum='#8a3f3c', lower=True, gap=None, n=8):
        """Parts of an open mouth in unit space: upper and lower teeth, tongue, dark throat."""
        ow, oh, mz, sm = self.mouth_box; y = self._mf(0, mz + oh * .3) + .035; r = ow * 1.02; out = []
        arch = lambda x: y + .10 * (np.abs(x) / max(ow, 1e-6)) ** 2.2; curve = lambda x: sm * .13 * ow / .15 * (x / ow) ** 2
        def row(z0, hgt, s, nn):
            F_ = []; w = 2 * ow / nn
            for i in range(nn):
                x = -ow + w * (i + .5)
                if gap is not None and i == gap and s > 0: continue
                F_.append(Box((x, arch(x), z0 + curve(x) - s * hgt / 2), (w * .47, .018, hgt / 2), .010, (0, 0, math.degrees(math.atan2(.22 * x, ow * ow) * .8))))
            return mesh(Many(F_, .004), plain(col, .28), h=.0075, tris=900)
        out.append(row(mz + oh * .36, oh * .42, 1, n))
        if lower: out.append(row(mz - oh * .62, oh * .30, -1, n - 1) if sm < .8 else row(mz - oh * .52, oh * .26, -1, n - 1))
        out.append(mesh(U(Ball((0, y + .10, mz - oh * .42), (ow * .55, .10, oh * .22))), skin('#a84a48', .35), h=.012, tris=260))
        out.append(mesh(And(Ball((0, -.17, mz + sm * .03), (ow * 1.15, .16, oh * .95 + abs(sm) * .06)), Half((0, y + .075, 0), (0, -1, 0))), plain('#2a0c0e', .6), h=.014, tris=300)); return out

    def eyes(self, col='#4b7ba6', iris_r=.044, pupil=.018, look=(0, 0), white='#e9e1d6', density=4.): return eyes(self.eye, self.er * .985, iris_r, pupil, look, white, col, self.turn, density)

    def brows(self, thick=.034, rise=0., depth=.03, inner=.045, reach=1.75, seed=2, n=6, k=.9):
        """Eyebrow tufts lying on the brow ridge; rise > 0 lifts the outer end (angry), < 0 the inner end."""
        ex, _, ez = self.eye; er = self.er; b = self.bald; T = []; r = np.random.default_rng(seed)
        for i in range(n):
            t = i / (n - 1); x = inner + (ex * reach - inner) * t; z = ez + er * 1.42 + rise * (t - .4) + .022 * math.sin(math.pi * min(t * 1.1, 1)); w = thick * (1 - .55 * t ** 2); P, N = surf(b, [(x + dx, -1, z + dz) for dx, dz in ((0, -w * .45), (er * .30, w * .15), (er * .62, w * (.75 - 1.2 * t) + r.uniform(-.1, .1) * w))], (0, 1, 0))
            T.append(Loft([(P[0] + N[0] * depth * .20, w * .50, depth * .55), (P[1] + N[1] * depth * .45, w * .48, depth * .60), (P[2] + N[2] * depth * .18, w * .12, depth * .22)], side=(0, 0, 1), sub=3))
        x = np.linspace(inner, ex * reach * 1.04, 6); t = np.linspace(0, 1, 6); P, N = surf(b, np.stack([x, 0 * x - 1, ez + er * 1.42 + rise * (t - .4) + .022 * np.sin(math.pi * np.minimum(t * 1.1, 1))], 1), (0, 1, 0))
        core = Loft([(p + n * depth * .25, thick * .56 * (1 - .62 * u ** 2), depth * .62 * (1 - .5 * u)) for p, n, u in zip(P, N, t)], side=(0, 0, 1)); return Sym(U(core, *T, k=thick * k))


def tufts(field, starts, dirs, flow, length, r, lift=.25, curl=0., flat=.55, seed=1, segs=4, jitter=.12, root=.35, taper=.10):
    """Locks of hair lying on a field. starts/dirs: rays that find the roots; flow(P) -> growing direction; length, r: number or f(P); lift: how far tips stand off (0 lie, 1 upright)."""
    g = np.random.default_rng(seed); P, N = surf(field, starts, dirs); D = np.atleast_2d(flow(P)); D = np.broadcast_to(D, P.shape) + g.normal(0, jitter, P.shape); out = []
    for p, n, d in zip(P, N, D):
        L = (length(p) if callable(length) else length) * g.uniform(.8, 1.2); w = (r(p) if callable(r) else r) * g.uniform(.85, 1.15); d = d - (d @ n) * n * (1 - lift); d /= max(np.linalg.norm(d), 1e-9); q = p - n * w * root; pts = [q]; dd = d * (1 - .4 * lift) + n * lift * .9
        for i in range(1, segs):
            dd = dd / np.linalg.norm(dd); pts.append(pts[-1] + dd * L / (segs - 1)); dd = dd + curl * np.array([0, 0, -1.]) + (d - dd) * .3
        sd = np.cross(d, n); out.append(strand(pts, w, w * taper, flat, sd / max(np.linalg.norm(sd), 1e-9)))
    return out


def legs(rig, s, hip=.13, knee=.075, ankle=.05, mass=1., bow=0.):
    """Bare or trousered muscular leg: quads, teardrop, hamstring, kneecap, calf, shin."""
    J = rig.J; a, b, c = J['DEF-thigh.L'], J['DEF-shin.L'], J['DEF-foot.L']; at = lambda t: a + (b - a) * t if t <= 1 else b + (c - b) * (t - 1); L1, L2 = a[2] - b[2], b[2] - c[2]
    core = leg(rig, 1, [(0, hip, hip * 1.10, bow), (.45, hip * .86, hip * .95, bow), (.85, knee * 1.10, knee * 1.15, bow * .5), (1, knee, knee * 1.06), (1.35, knee * .98, knee * 1.12, 0, knee * .12), (1.7, ankle * 1.15, ankle * 1.25), (2, ankle, ankle * 1.15)])
    p = lambda t, x, y: at(t) + A((x, y, 0)); h, k_, m = hip, knee, mass
    f = U(core, Ball(p(.38, .05 * h, -h * .52), (h * .52 * m, h * .52 * m, L1 * .34)), Ball(p(.46, h * .50, -h * .20), (h * .42 * m, h * .52 * m, L1 * .34), (0, -5, 0)), Ball(p(.66, -h * .30, -h * .42), (h * .34 * m, h * .38 * m, L1 * .20), (0, 6, 0)), Ball(p(.40, 0, h * .52), (h * .55 * m, h * .46 * m, L1 * .36)),
          Ball(p(1.0, 0, -k_ * .86), (k_ * .52, k_ * .36, k_ * .66)), Ball(p(1.30, k_ * .38, k_ * .62), (k_ * .58 * m, k_ * .66 * m, L2 * .24)), Ball(p(1.34, -k_ * .42, k_ * .56), (k_ * .56 * m, k_ * .66 * m, L2 * .26)), k=h * .22)
    return f if s > 0 else Flip(f)


def place(at, size):
    """Move unit-space parts and fields onto the neck: returns (for_field, for_parts)."""
    return (lambda f: X(f, at, size)), (lambda ps: [p.scale(size).move(*at) for p in (ps if isinstance(ps, (list, tuple)) else [ps])])


# ------------------------------------------------------------------------------------------------------------- wardrobe
def trousers(rig, trunk, rings, top, amp=.010, k=.05, seed=5, knee=4, hem=5):
    """Field of trousers: leg rings as in leg(), joined to the trunk up to height `top`, with folds at crotch, knee and hem."""
    hx, z0, z1 = rig.hip_x, rig.hip_z, rig.ankle_z
    f = U(And(Off(trunk, .004), Below(top)), *both(lambda s: leg(rig, s, rings, .3)), k=k); w = max(rings[0][1], .1)
    return Disp(f, add_folds(*[limb_folds((s * hx, 0, z0), (s * hx, 0, z1), [(.50, 10, knee, w * .13), (.48, 180, 3, w * .14), (.88, 0, hem, w * .11), (.86, 180, 4, w * .11), (.10, -30 * s, 3, w * .14)], amp, w * 1.6, seed + s) for s in (1, -1)]))


def folds_arm(rig, amp=.0085, r=.14, seed=11, to=2.):
    """Folds of both sleeves: shoulder, elbow, cuff."""
    sx, sy, sz = rig.sh; e = rig.elbow if to <= 1 else rig.wrist; t = (rig.elbow - sx) / (e - sx)
    sp = [(.12, 40, 3, .015), (.10, 180, 3, .015)] + ([(t, 0, 5, .013), (t, 200, 3, .013), (.90, 20, 4, .011)] if to > 1 else [(.85, 20, 4, .011), (.8, 200, 3, .011)])
    return add_folds(*[limb_folds((s * sx, sy, sz), (s * e, sy, sz), sp, amp, r, seed + s) for s in (1, -1)])


def buttons(field, pts, r=.009, m=None):
    P, N = surf(field, [(x, -1, z) for x, z in pts], (0, 1, 0)); m = m or metal('#b08a45', .35)
    return [lathe([(-.003, r * .9), (r * .2, r), (r * .38, r * .75), (r * .28, r * .3), (r * .28, 0)], m, q, n, 10, 50) for q, n in zip(P, N)]


def rope(pts, r, col='#b59a68', n=8, sub=6, strands=3, turns=9.):
    """Laid rope through points: a tube whose surface winds."""
    C = spline(A(pts), sub); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; p = tube(pts, r, cloth(col, 'plain', .004, .92, .0008, .6), n, sub); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
    def g(P):
        out = np.zeros(len(P))
        for j in range(0, len(P), 40000):
            Q = P[j:j + 40000]; i = np.argmin(((Q[:, None] - C[None]) ** 2).sum(2), 1); q = Q - C[i]; s = d[i] + (q * T[i]).sum(1); up = np.cross(T[i], np.cross((.1, .3, 1.), T[i])); up /= np.maximum(np.linalg.norm(up, axis=1, keepdims=True), 1e-9); b = np.cross(T[i], up)
            out[j:j + 40000] = np.abs(np.sin(.5 * strands * np.arctan2((q * b).sum(1), (q * up).sum(1)) + s / r * .9)) ** .6 * r * .30
        return out
    p.sharp = 180; return p.detail(g)
