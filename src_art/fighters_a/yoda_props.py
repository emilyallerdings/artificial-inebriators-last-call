"""What Master Yoda brings along: his lightsaber's hilt, a syringe, and a 2001 Honda Civic (shell, glass and one wheel; src/roster/parts/civic.gd puts them together).
blender -b --factory-startup -P src_art/fighters_a/yoda_props.py -- [names...] [quick]     Forward is -Y, the car stands on z = 0."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *
ALL = {}
def weapon(f): ALL[f.__name__] = f; return f


@weapon
def yoda_saber():
    """A short hilt for a small hand: ribbed grip, brass band, slanted emitter."""
    st, dk, br = metal('#b4b8bf', .24, .8, .5), metal('#34363c', .40, .9, .5), metal('#c79a4a', .28)
    p = [lathe([(-.075, 0), (-.075, .013), (-.070, .017), (-.052, .017), (-.050, .0145), (.050, .0145), (.053, .018), (.078, .018), (.080, .015), (.098, .0145), (.112, .0185), (.128, .0185), (.128, .0125), (.118, .0115), (.118, 0)], st, n=22)]
    p += [lathe([(y, .0140), (y + .001, .0178), (y + .009, .0178), (y + .010, .0140)], dk, n=22) for y in np.arange(-.044, .046, .0145)]
    p += [lathe([(.056, .0178), (.057, .0192), (.063, .0192), (.064, .0178)], br, n=22), box((0, -.069, .019), (.010, .012, .006), paint('#b3262b', .3, .2), .0015), box((0, .0, .0185), (.006, .080, .004), st, .001), Cyl and ball((0, .078, 0), (.010, .010, .010), br, 10)]
    return p


@weapon
def syringe():
    """Ketamine, a lot of it."""
    gl, liq = plastic('#dfe9ee', .12), glow('#b9f27a', .5, '#e6ffc0')
    p = [lathe([(-.060, .0215), (-.057, .0215), (-.057, .0150), (.060, .0150), (.066, .0060), (.074, .0055), (.074, 0)], gl, n=20), lathe([(-.018, .0153), (-.017, .0157), (.058, .0157), (.059, .0153)], liq, n=20)]
    p += [cyl((0, .110, 0), (0, .018, 0), .0050, plastic('#f2f4f2', .4), n=8), lathe([(0, .0), (0, .0170), (.005, .0170), (.005, 0)], plastic('#f2f4f2', .4), (0, .114, 0), n=18), cyl((0, -.074, 0), (0, -.090, 0), .0042, plastic('#3a8f5a', .4), .0030, n=10), cyl((0, -.088, 0), (0, -.150, 0), .0013, metal('#d5d9de', .15), .0008, .0002, 6)]
    p[0].paint(Fn(lambda P: np.maximum(np.abs(((P[:, 1] * 100) % 1) - .5) * .010 - .0011, np.abs(P[:, 0]) - .006) + np.where(P[:, 2] > 0, 0, .1)), plain('#22282c'), 0, .0004)
    return p


# ---- the Civic. f = metres ahead of the middle, half width and height as in the real one: 4.44 x 1.70 x 1.44 m
FA, RA, RW = 1.33, -1.29, .300
side = lambda pts, d=3.: Poly(pts, d, rot=(0, 0, -90))
OUTL = [(2.06, .20), (2.19, .30), (2.215, .46), (2.195, .60), (2.10, .705), (1.80, .795), (1.40, .865), (1.06, .925), (.72, 1.15), (.40, 1.335), (.12, 1.415), (-.30, 1.44), (-.72, 1.415), (-1.08, 1.29), (-1.50, 1.065), (-1.72, 1.02), (-2.10, 1.005), (-2.185, .93), (-2.20, .70), (-2.215, .50), (-2.18, .32), (-2.06, .24), (-1.60, .19), (1.60, .18)]
def half(P):
    f, z = -P[:, 1], P[:, 2]; w = .850 - .030 * smooth(z, .55, .18) - .020 * smooth(z, .62, .90)
    w = w - .215 * np.clip((z - .915) / .50, 0, 1.2) ** 1.05 - .035 * smooth(z, .895, .945)                             # the cabin leans in
    return w - .34 * np.clip((np.abs(f - .0) - 1.62) / .60, 0, 1) ** 2.4
SOLID = And(side(OUTL), Fn(lambda P: (np.abs(P[:, 0]) - half(P)) * .93, (-.9, -3, 0), (.9, 3, 2)), k=.085)
GLASS_S = U(side([(.86, .955), (.40, 1.265), (.12, 1.345), (-.12, 1.365), (-.16, .955)]), side([(-.25, .955), (-.22, 1.367), (-.62, 1.350), (-1.02, 1.215), (-1.20, .985), (-1.05, .955)]))
GLASS_F = Fn(lambda P: np.maximum(np.maximum(.975 - P[:, 2], P[:, 2] - 1.335), np.abs(P[:, 0]) - (.665 - .36 * (P[:, 2] - .95))), (-.7, -3, .97), (.7, 3, 1.34))
SKINW = .075
INSIDE = And(Off(SOLID, -SKINW), Above(.42), Fn(lambda P: np.maximum(-P[:, 1] - 1.02, P[:, 1] - 1.42)), k=.02)
WELLS = Sym(U(*[Cyl((.56, -f_, RW + .015), (1.0, -f_, RW + .015), .365, .01) for f_ in (FA, RA)]))
SIL = lambda: paint('#b9b8ae', .30, .25, '#7c5a40', 0.)                                                                      # champagne, and the clear coat has seen better days


@weapon
def civic():
    """The shell: hollow cabin, open windows, seams between the panels."""
    b = Cut(SOLID, INSIDE, WELLS, And(GLASS_S, Fn(lambda P: .30 - np.abs(P[:, 0]))), And(GLASS_F, Fn(lambda P: .30 - np.abs(P[:, 1] - .32))), k=.006)
    b = Cut(b, And(Ball((0, -2.24, .36), (.62, .10, .075)), Below(.5)), k=.02)                                             # the mouth
    b = Cut(b, Ball((.885, .30, .62), (.062, .24, .13)), k=.03)                                                             # somebody's shopping trolley
    s = mesh(b, SIL(), h=.0205, tris=13000)
    F_ = lambda P: -P[:, 1]; X_ = lambda P: np.abs(P[:, 0]); Z_ = lambda P: P[:, 2]
    blk, chrome = plastic('#1b1c1e', .6), metal('#dfe3e8', .12, .2, .2)
    s.paint(INSIDE and Off(INSIDE, .012), plastic('#2c2a28', .9), 0, .004); s.paint(Off(WELLS, .006), rubber('#151515'), 0, .004)
    frame = U(Off(And(GLASS_S, Fn(lambda P: .3 - X_(P))), .022), Off(And(GLASS_F, Fn(lambda P: .3 - np.abs(P[:, 1] - .32))), .020)); s.paint(frame, blk, 0, .003)
    s.paint(Fn(lambda P: np.maximum(np.maximum(1.80 - F_(P), np.abs(Z_(P) - .645 - .06 * (X_(P) - .55)) - (.040 + .085 * smooth(X_(P), .40, .62))), .405 - X_(P))), plastic('#e9f0f2', .10), 0, .004)      # headlights, wide at the corners
    s.paint(Fn(lambda P: np.where(F_(P) > 1.7, np.minimum(np.hypot(X_(P) - .60, Z_(P) - .635) - .058, np.hypot(X_(P) - .475, Z_(P) - .64) - .034), 1.)), glow('#fff3cf', .9, '#ffffff'), 0, .004)
    s.paint(Fn(lambda P: np.maximum(np.maximum(1.62 - F_(P), np.abs(Z_(P) - .665) - .040), .755 - X_(P))), plastic('#ff9a2e', .2), 0, .004)
    s.paint(Fn(lambda P: np.maximum(np.maximum(1.9 - F_(P), np.abs(Z_(P) - .640) - .034), X_(P) - .375)), blk, 0, .003); s.paint(Fn(lambda P: np.where(F_(P) > 1.9, np.maximum(np.abs(np.maximum(np.abs(Z_(P) - .640) - .036, X_(P) - .377)) - .005, X_(P) - .4), 1.)), chrome, .002, .002)
    s.paint(Fn(lambda P: np.maximum(np.maximum(1.9 - F_(P), np.abs(Z_(P) - .365) - .062), X_(P) - .60)), blk, 0, .004)
    H = lambda P: np.minimum(np.maximum(np.abs(X_(P) - .034) - .009, np.abs(Z_(P) - 0) - .032), np.maximum(X_(P) - .034, np.abs(Z_(P)) - .008))
    for z0, end in ((.640, 1), (.900, -1)): s.paint(Fn(lambda P, z0=z0, end=end: np.where(F_(P) * end > 1.9, np.minimum(H(P - A((0, 0, z0))), np.abs(np.hypot(P[:, 0] / 1.15, Z_(P) - z0) - .050) - .006), 1.)), chrome, .003, .002)
    s.paint(Fn(lambda P: np.maximum(np.maximum(F_(P) + 1.88, np.abs(Z_(P) - .815) - .110 * smooth(X_(P), .30, .60)), .46 - X_(P))), plastic('#b3141c', .14), 0, .004); s.paint(Fn(lambda P: np.maximum(np.maximum(F_(P) + 1.9, np.abs(Z_(P) - .775) - .030), np.abs(X_(P) - .66) - .10)), plastic('#f3e9e2', .14), 0, .004)
    s.paint(Fn(lambda P: np.maximum(np.maximum(np.abs(Z_(P) - .530) - .022, .70 - X_(P)), np.abs(F_(P)) - 1.95)), plastic('#97968d', .5), .006, .004)                                           # rubbing strip
    ln = lambda P, a, b_: np.abs((F_(P) - a[0]) * (b_[1] - a[1]) - (Z_(P) - a[1]) * (b_[0] - a[0])) / math.hypot(b_[0] - a[0], b_[1] - a[1]); on = lambda P: X_(P) > .60
    def seams(P):
        d = np.full(len(P), 1.); f, z, x = F_(P), Z_(P), X_(P); m = on(P) & (z > .26) & (z < .97)
        for a, b_ in (((.90, .24), (.93, .97)), ((-.20, .24), (-.21, .97)), ((-.96, .55), (-1.20, .97))): d = np.where(m & (f < 1.05), np.minimum(d, ln(P, a, b_)), d)
        d = np.where(on(P) & (f < .92) & (f > -.98), np.minimum(d, np.abs(z - .265)), d)
        d = np.where((z > .66) & (f > 1.02) & (f < 2.02), np.minimum(d, np.abs(x - .665 + .06 * (f - 1.0))), d); d = np.where((x < .62) & (z > .6), np.minimum(d, np.minimum(np.abs(f - 2.04), np.abs(f - 1.05))), d)
        d = np.where((z > .6) & (f < -1.55), np.minimum(d, np.abs(x - .60)), d); d = np.where((x < .60) & (z > .9), np.minimum(d, np.abs(f + 1.62)), d); d = np.where((f < -1.95) & (x < .6), np.minimum(d, np.abs(z - .66)), d)
        return -.010 * np.exp(-(d / .0065) ** 2)
    s.detail(seams); s.paint(Fn(lambda P: np.where(seams(P) < -.004, -.01, .01)), '#26261f', 0, .004)
    rust = Fn(lambda P: np.where((np.hypot(np.abs(P[:, 1] - 1.29), P[:, 2] - .31) < .45) & on(P), .57 - noise(P, 17, 3) + .9 * (np.hypot(P[:, 1] - 1.29, P[:, 2] - .31) - .37), .2) * .1); s.paint(rust, stone('#7a4526', .95, .15), 0, .008)
    p = [s]; grey = cloth('#6f6a60', 'canvas', .012, .95)
    for x in (.36, -.36): p += [box((x, -.17, .56), (.50, .52, .20), grey, .05), box((x, .16, .86), (.48, .15, .62), grey, .06, (-14, 0, 0)), box((x, .28, 1.20), (.24, .09, .15), grey, .03, (-12, 0, 0))]
    p += [box((0, .86, .56), (1.22, .50, .20), grey, .05), box((0, 1.17, .82), (1.22, .15, .48), grey, .05, (-20, 0, 0)), box((0, -.86, .86), (1.34, .34, .20), plastic('#3a3834', .8), .05)]
    ring = [(.36 + .185 * math.sin(a), -.56 + .075 * math.cos(a), .985 + .170 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 21)]; p += [tube(ring, .016, blk, 7, 2), cyl((.36, -.56, .985), (.36, -.80, .88), .026, blk, n=10), box((.36, -.555, .985), (.30, .03, .055), blk, .012, (24, 0, 0))]
    for sx in (1, -1):
        p += [box((sx * .885, -.80, .985), (.20, .10, .125), SIL(), .035), box((sx * .885, -.748, .985), (.155, .008, .090), metal('#cfd8de', .05, 0, 0), .002)]
        p += [box((sx * .838, -f_, .805), (.026, .165, .030), SIL(), .010) for f_ in (.0, -.86)]
    p += [box((0, -2.215, .475), (.32, .012, .16), plain('#f0eee2', .5), .004), box((0, 2.235, .600), (.32, .012, .16), plain('#f0eee2', .5), .004), cyl((-.48, 2.10, .235), (-.48, 2.30, .232), .034, metal('#8d8f94', .3), n=14, bevel=.004), tube([(-.62, 1.15, 1.20), (-.63, 1.45, 1.55), (-.63, 1.62, 1.80)], .004, blk, 5, 2)]
    return p


@weapon
def civic_glass():
    """All the windows, one thin sheet inside the holes."""
    g = And(Off(SOLID, -.022), Fn(lambda P: -(SOLID.f(P) + .050)), U(And(GLASS_S, Fn(lambda P: .42 - np.abs(P[:, 0]))), And(GLASS_F, Fn(lambda P: .30 - np.abs(P[:, 1] - .32)))))
    return [mesh(g, plastic('#5d7a78', .1), h=.0125, tris=3200, lo=(-.85, -1.15, .93), hi=(.85, 1.55, 1.40))]


@weapon
def civic_wheel():
    """Left side: the outside is +X. Hubcap with seven spokes, one clip short of falling off."""
    tyre = lathe([(-.090, .205), (-.092, .255), (-.080, .288), (-.055, .2995), (.055, .2995), (.080, .288), (.092, .255), (.090, .205), (.060, .195)], rubber('#1c1c1d'), axis=(1, 0, 0), n=36); tyre.detail(lambda P: -.004 * (np.abs(((np.arctan2(P[:, 1], P[:, 2]) * 11) % 1) - .5) < .10) * (np.hypot(P[:, 1], P[:, 2]) > .292) - .004 * (np.abs(np.abs(P[:, 0]) - .025) < .005))
    cap = Cut(Cyl((.052, 0, 0), (.080, 0, 0), .204, .012), *[X(Loft([((0, .0, .085), .012, .05), ((0, .0, .165), .030, .05)], side=(0, 1, 0), cap=.8), (.080, 0, 0), 1, (a, 0, 0)) for a in np.arange(7) * 360 / 7], k=.008); c = mesh(cap, metal('#c4c6c8', .30, .4, .5), h=.0068, tris=2200)
    return [tyre, c, cyl((-.05, 0, 0), (.055, 0, 0), .198, metal('#2b2c2e', .6), n=24), ball((.082, 0, 0), (.012, .034, .034), metal('#dfe3e8', .12), 12)]


names = [a for a in ARGS if a in ALL] or list(ALL)
for n in names: fresh(); prop(n, ALL[n](), 2048 if n == 'civic' else 256 if n == 'civic_glass' else 512)
