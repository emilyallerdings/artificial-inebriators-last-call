"""Weapons and thrown things of the fighters in this folder. Forward is -Y here (+Z in the game), up is Z, origin at the grip.
Run: blender -b --factory-startup -P weapons_a.py -- [names...] [quick]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anatomy import *
ALL = {}
def weapon(f): ALL[f.__name__] = f; return f
STEEL, DARK, BRASS = lambda **k: metal('#8d9096', .32, **k), lambda **k: metal('#3c3e43', .36, .9, .5, **k), lambda **k: metal('#c0913f', .30, **k)
def grip_wood(col='#6b3a1e', dk='#2c150a'): return wood(col, dk, 2, .38, .8)
def screw(at, side=1, r=.005, m=None): return cyl(at, A(at) + A((side * .003, 0, 0)), r, m or STEEL(), bevel=.0008, n=10)
def guard(y0, y1, z, drop, r=.0035, m=None): return tube([(0, y0, z), (0, y0 - .002, z - drop * .7), (0, (y0 + y1) / 2, z - drop), (0, y1 + .004, z - drop * .75), (0, y1, z)], r, m or DARK(), 7, 3)


@weapon
def revolver():
    """The Regular's long-barrelled six-shooter, worn blueing and a walnut grip."""
    z = .070; bl = metal('#4a4f5a', .28, 1.1, .5); p = [cyl((0, -.085, z), (0, -.300, z), .0125, bl, bevel=.002, n=8), cyl((0, -.302, z), (0, -.303, z), .0065, plain('#0b0b0c'), n=12)]
    p.append(mesh(U(Box((0, -.185, z - .017), (.0065, .100, .008), .005), Box((0, -.19, z + .0135), (.0040, .105, .0035), .001)), bl, h=.0032, tris=240)); p.append(extrude([(.296, z + .014), (.276, z + .014), (.290, z + .027), (.296, z + .027)], .0032, bl, bevel=.0006))
    drum = Cut(Cyl((0, -.030, z - .010), (0, -.082, z - .010), .0255, .004), *[Cyl((.0275 * math.sin(a), -.052, z - .010 + .0275 * math.cos(a)), (.0275 * math.sin(a), -.10, z - .010 + .0275 * math.cos(a)), .0065, .002) for a in np.arange(6) * math.pi / 3 + .52]); p.append(mesh(drum, STEEL(wear=1.), h=.0026, tris=640))
    fr = Cut(U(Poly([(-.022, z + .018), (.092, z + .018), (.096, z - .012), (.092, z - .042), (.030, z - .042), (-.002, z - .045), (-.040, z - .030), (-.044, z - .002)], .020, rot=(0, 0, -90), round=.005)), Box((0, -.056, z - .010), (.03, .0275, .0275), .003)); p.append(mesh(fr, bl, h=.0030, tris=550))
    p.append(mesh(U(Loft([((0, .020, z - .025), .0115, .020), ((0, .026, .015), .0125, .0185), ((0, .036, -.025), .0135, .021), ((0, .052, -.058), .0165, .027)], cap=.5), Ball((0, .030, z - .012), (.0105, .020, .016)), k=.01), grip_wood(), h=.0036, tris=550))
    p += [extrude([(-.030, z + .006), (-.050, z + .020), (-.066, z + .040), (-.058, z + .044), (-.044, z + .032), (-.026, z + .020)], .007, bl, bevel=.0015), guard(.012, -.036, z - .042, .030, .0032, BRASS()), extrude([(.012, z - .042), (.018, z - .060), (.022, z - .062), (.020, z - .042)], .005, STEEL(), bevel=.001), screw((.0125, .028, .010), 1, .0055, BRASS()), screw((-.0125, .028, .010), -1, .0055, BRASS())]
    return p


@weapon
def bottle_rocket():
    """Firework stuck in a beer bottle with tape and a wick."""
    glass = Material(plastic('#6a3a14', .10).shade); b = lathe([(-.105, 0), (-.105, .026), (-.100, .032), (.010, .032), (.030, .028), (.055, .015), (.095, .0128), (.097, .0155), (.108, .0155), (.110, .012), (.110, 0)], glass, n=18)
    lab = lathe([(-.080, .0322), (-.0795, .0328), (-.010, .0328), (-.0095, .0322)], plain('#e3d3a4', .8), n=18); lab.paint(U(Torus((0, .062, 0), .033, .004, (90, 0, 0)), Torus((0, .028, 0), .033, .004, (90, 0, 0)), Ball((0, .045, .033), (.013, .012, .01))), plain('#b0372a', .7), 0, .0008)
    r = [b, lab, cyl((0, -.10, 0), (0, -.215, 0), .0042, wood('#c9a06a', '#8a5f34', 1, .7), n=8), cyl((0, -.150, .017), (0, -.262, .017), .0175, plain('#b5281f', .6), n=16), lathe([(0, .0205), (.003, .0205), (.046, 0)], plain('#e8b93a', .55), (0, -.262, .017), n=16), lathe([(0, .013), (.014, .015), (.014, .010)], DARK(), (0, -.150, .017), (0, 1, 0), 14)]
    r[3].paint(Fn(lambda P: (np.abs(((P[:, 1] * 38 + np.arctan2(P[:, 0], P[:, 2] - .017) / 6.283 * 2) % 1) - .5) - .22) * .02), plain('#efe3c4', .6), 0, .0007)
    r += [mesh(And(U(Cyl((0, -.14, .017), (0, -.25, .017), .0188), Cap((0, -.14, 0), (0, -.25, 0), .0062), k=.010), Fn(lambda P: np.minimum(np.abs(P[:, 1] + .172 + .1 * P[:, 0]), np.abs(P[:, 1] + .226 - .1 * P[:, 0])) - .0095)), cloth('#8b8f94', 'canvas', .002, .45, .0006), h=.0032, tris=600), tube([(0, -.148, .020), (.004, -.135, .034), (-.004, -.122, .046), (.006, -.112, .052)], .0022, cloth('#cfc6b0', 'plain'), 6, 4), ball((.006, -.111, .053), .0045, glow('#ff8a2a', 1.2), 8)]; return r


@weapon
def shaker():
    """The Bartender's cobbler shaker, engraved, with a dent and a glowing seam."""
    st = metal('#b9bcc2', .16, .5, .5, brush=1); s = lathe([(-.085, 0), (-.085, .026), (-.081, .030), (.030, .043), (.034, .0445), (.036, .0445), (.037, .042)], st, n=26); band = lathe([(.037, .0395), (.041, .0395)], glow('#ff8a20', .8, '#ffd27a'), n=26); top = lathe([(.041, .042), (.042, .0455), (.050, .0455), (.053, .042), (.076, .029), (.082, .0215), (.084, .0225), (.086, .021), (.110, .0185), (.118, .014), (.121, 0)], st, n=26)
    s.detail(lambda P: -.0012 * smooth(np.abs(((np.arctan2(P[:, 0], P[:, 2]) * 7 / math.pi + P[:, 1] * 60) % 1) - .5), .06, .02) * smooth(np.abs(P[:, 1] - .025), .035, .030)); s.detail(lambda P: -.0012 * smooth(np.abs(((np.arctan2(P[:, 0], P[:, 2]) * 7 / math.pi - P[:, 1] * 60) % 1) - .5), .06, .02) * smooth(np.abs(P[:, 1] - .025), .035, .030))
    v = s.v; d = np.linalg.norm(v - A((.035, .045, .025)), axis=1); s.v = v - np.outer(.005 * np.exp(-(d / .022) ** 2), A((.8, 0, .6))); return [s, band, top]


@weapon
def pin_club():
    """Pearl's bowling pin, chipped, taped at the grip and swung by the neck."""
    s = 1.55; pr = [(-.075, 0), (-.074, .014), (-.062, .0215), (-.045, .0235), (-.020, .0205), (.010, .0180), (.050, .0205), (.100, .0315), (.150, .0390), (.190, .0400), (.235, .0345), (.268, .0275), (.271, .0255), (.272, 0)]; x = np.linspace(0, len(pr) - 1, 34); q = spline(A(pr[1:-1]), 3)
    W = paint('#ece4d0', .24, .75, '#b98a55', 0.); p = lathe([(a * s, max(b, 0) * s) for a, b in [pr[0]] + q.tolist() + [pr[-1]]], W, n=22, sharp=60)
    for y in (-.012, .004): p.paint(Fn(lambda P, y=y: np.abs(P[:, 1] + y * s + .0) - .0045 * s), paint('#b3262b', .3, .6, '#b98a55', 0.), 0, .0008)
    crown = Poly([(-.030, -.014), (.030, -.014), (.036, .022), (.016, .004), (0, .028), (-.016, .004), (-.036, .022)], .3, (0, 0, 0), (0, 0, 0)); p.paint(And(X(crown, (0, -.165 * s, 0), 1.0, (90, 0, 0)), Above(0)), paint('#b3262b', .3, .6, '#b98a55', 0.), 0, .0010)
    dents = [((.3, -.17, .95), .010), ((-.7, -.20, .7), .008), ((.8, -.14, -.5), .012), ((-.2, -.22, -.95), .009), ((.1, -.12, 1), .006)]
    for (a, y, c), r in dents: p.paint(Ball((a * .040 * s, y * s, c * .040 * s), (r, r * 1.5, r)), wood('#c89a62', '#7c5228', 1, .8), -.0012, .002)
    tp = lathe([(.022 * s, .0190 * s), (.022 * s, .0200 * s), (.060 * s, .0232 * s), (.060 * s, .0222 * s)], leather('#2a2420', .7, .6), n=22); tp.detail(lambda P: -.0014 * smooth(np.abs(((P[:, 1] * 75 + np.arctan2(P[:, 0], P[:, 2]) / 6.283) % 1) - .5), .40, .48))
    p.v[:, 1] += .045 * s * 0; return [p.move(y=.040 * s), tp.move(y=.040 * s)]


@weapon
def bowling_ball():
    """Marbled teal ball with drilled holes and a crown."""
    def sh(P, N, ao, cu):
        n = fbm(P + .03 * np.stack([noise(P, 14, i) for i in range(3)], 1), 13, 4, 2); r = ridge(P + .04 * np.stack([noise(P, 9, i + 5) for i in range(3)], 1), 9, 3, 7); C = _l(rgb('#0c4a52')[None] * (.7 + .8 * n)[:, None], rgb('#3fb7ae'), smooth(r, .80, .96)); C = _l(C, rgb('#e9d9a8'), smooth(r, .95, .99) * .7); sc = scratches(P); return C * (ao ** .5)[:, None], .13 + .35 * sc + .1 * n, 0., None
    _l = lambda a, b, t: a + (b - a) * t[:, None]; R = .125; h = [A((-.026, -R * .955, .028)), A((.026, -R * .955, .028)), A((0, -R * .985, -.042))]
    f = Cut(Ball((0, 0, 0), R), *[Cap(q * 1.05, q * .55, .0145) for q in h], k=.004); p = mesh(f, Material(sh), h=.0055, tris=2400)
    for q in h: p.paint(Cap(q * .97, q * .5, .0150), plain('#0a1416', .5), 0, .0008)
    c = Poly([(-.028, -.012), (.028, -.012), (.034, .020), (.015, .002), (0, .026), (-.015, .002), (-.034, .020)], .3); p.paint(And(X(c, (0, 0, .0), 1, (90, 0, 0)), Above(.05)), metal('#d9b45a', .25), 0, .0008); return [p]


@weapon
def throwing_axe():
    """Holler's fairground axe: painted head, short curved handle with a leather wrap."""
    hd = wood('#a56a35', '#5b3215', 1, .45); hv = Loft([((0, .135, -.022), .0125, .0190), ((0, .105, -.014), .0115, .0165), ((0, .02, .0), .0105, .0150), ((0, -.10, .008), .0100, .0155), ((0, -.225, .0), .0105, .0190), ((0, -.262, -.001), .0100, .0195)], cap=.4); p = [mesh(hv, hd, h=.0052, tris=700)]
    red = paint('#b8322a', .36, .9, '#8f9299'); bl = Poly([(.150, .026), (.195, .021), (.262, .024), (.287, .070), (.280, .125), (.215, .148), (.140, .138), (.120, .112), (.158, .075)], .03, rot=(0, 0, -90)); wedge = lambda P: np.abs(P[:, 0]) - np.interp(P[:, 2], [.0, .03, .10, .150], [.0165, .0135, .0065, .0006])
    head = U(And(bl, Fn(lambda P: wedge(P) * .95), k=.002), And(Loft([((0, -.200, -.055), .0135, .016), ((0, -.200, -.02), .0195, .030), ((0, -.200, .028), .0185, .034)], cap=.15), Fn(lambda P: np.abs(P[:, 0]) - .021)), k=.010); a = mesh(head, red, h=.0036, tris=1200)
    edge = Fn(lambda P: .108 - .8 * np.abs(P[:, 1] + .205) ** 1.6 - P[:, 2]); a.paint(edge, metal('#c9ccd1', .20, .4, .3), -.0004, .0016)
    star = Poly([(.017 * (1 if i % 2 == 0 else .42) * math.sin(i * math.pi / 5), .017 * (1 if i % 2 == 0 else .42) * math.cos(i * math.pi / 5)) for i in range(10)], .2, (0, -.210, .062), (0, 0, 90)); a.paint(star, paint('#f0dfb0', .4, .9, '#8f9299'), 0, .0007); p.append(a)
    w = mesh(And(Off(hv, .0028), Half((0, .085, 0), (0, 1, 0)), Half((0, -.045, 0), (0, -1, 0)), k=.003), leather('#3b2417', .6, 1.), h=.0046, tris=500); w.detail(lambda P: -.0016 * smooth(np.abs(((P[:, 1] * 62 + np.arctan2(P[:, 0], P[:, 2]) / 6.283) % 1) - .5), .38, .48)); return p + [w, tube([(0, .128, -.020), (.010, .150, -.030), (.004, .175, -.050), (-.006, .165, -.075)], .0028, leather('#3b2417', .6), 6, 3)]


@weapon
def keyboard():
    """Kernel's mechanical keyboard: heavy case, coffee stains, one key missing, swung by its end."""
    L, W = .40, .135; y0 = -.155; case = mesh(Cut(Box((0, y0, 0), (W / 2, L / 2, .013), .006), Box((0, y0, .016), (W / 2 - .008, L / 2 - .008, .010), .002)), plastic('#4a4742', .55), h=.0048, tris=700); p = [case]; g = np.random.default_rng(3)
    cols = ['#cfc6b0', '#cfc6b0', '#a39a86', '#7f3d34']; cap_ = [plastic(c, .5) for c in cols]; n = 15; pitch = (L - .022) / n
    for r in range(5):
        x = (r - 2) * (W - .022) / 5; i = 0.
        while i < n - .01:
            w = 6 if (r == 0 and i == 4) else (1.5 if i == 0 and r in (1, 2) else (1.5 if i >= 13.4 else 1)); w = min(w, n - i)
            if not (r == 3 and int(i) == 7):
                y = y0 + L / 2 - .011 - (i + w / 2) * pitch; m_ = cap_[3 if (r == 4 and i == 0) or (r == 2 and i >= 13) else 2 if (i < 1 or i >= 13 or r == 0) else 0]; tilt = g.uniform(-2.5, 2.5)
                p.append(_key(x, y, (W - .022) / 5 * .90, w * pitch - pitch * .10, .0155, m_, tilt))
            i += w
    case.paint(Ball((.03, y0 + .08, .013), (.035, .05, .02)), plastic('#33251a', .35), 0, .012); p.append(tube([(0, y0 + L / 2 - .004, .0), (0, y0 + L / 2 + .03, -.004), (.02, y0 + L / 2 + .06, -.03), (.0, y0 + L / 2 + .05, -.065), (-.025, y0 + L / 2 + .03, -.09)], .0032, rubber(), 6, 3)); return p
def _key(x, y, w, l, h, m, tilt):
    a, b = w / 2, l / 2; c, d = a * .74, b - a * .26; v = [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0), (-c, -d, .009), (c, -d, .009), (c, d, .009), (-c, d, .009)]; return Part(v, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], m, 30).turn(tilt, tilt).move(x, y, .0065)


@weapon
def chalice():
    """Gold goblet with garnets, held by the stem; upright."""
    G = metal('#d2a23c', .24, .8, .7); c = lathe([(-.085, 0), (-.085, .040), (-.080, .041), (-.072, .030), (-.058, .012), (-.030, .0085), (-.012, .016), (0, .018), (.012, .016), (.030, .0095), (.046, .014), (.058, .030), (.076, .044), (.105, .050), (.140, .052), (.144, .0535), (.146, .052), (.144, .0495), (.105, .046), (.080, .038), (.070, .020), (.068, 0)], G, axis=(0, 0, 1), n=28)
    c.detail(lambda P: .0016 * np.abs(np.sin(np.arctan2(P[:, 0], P[:, 1]) * 9)) ** .5 * smooth(np.abs(P[:, 2] - .070), .020, .010) - .0012 * smooth(np.abs(((np.arctan2(P[:, 0], P[:, 1]) * 9 / math.pi) + .5 * np.sin(P[:, 2] * 300)) % 1 - .5), .14, .06) * smooth(np.abs(P[:, 2] - .124), .013, .010)); wine = lathe([(.121, 0), (.121, .0475)], Material(plastic('#4a0713', .06).shade), axis=(0, 0, 1), n=24); wine.f = [f for f in wine.f]; p = [c, lathe([(.118, 0), (.119, .046), (.121, .0475), (.1212, 0)], Material(plastic('#5a0a18', .06).shade), axis=(0, 0, 1), n=24)]
    for i in range(6): a = i * math.pi / 3; p.append(ball((.0505 * math.sin(a), -.0505 * math.cos(a), .104), (.0065, .0065, .0085), Material(plastic(('#9b1022', '#135a86')[i % 2], .06).shade), 10))
    return p


@weapon
def coconut():
    """Hairy coconut, cracked, with a drink inside and a straw stub."""
    H = fur('#4a2d18', '#9a6a3c', (.2, 1, .1), .95, 1.4, 260); f = Disp(Ball((0, 0, 0), (.066, .074, .066)), lambda P: -.004 * noise(P * [1, .3, 1], 90, 3)); q = Half((0, -.044, .030), (0, -.72, .69)); p = mesh(Cut(f, Ball((0, -.022, .018), .050), Cap((0, -.06, .05), (0, -.10, .09), .05)), H, h=.0046, tris=1700)
    p.paint(Off(U(Ball((0, -.022, .018), .050), Cap((0, -.06, .05), (0, -.10, .09), .05)), .0012), plain('#f1e9d6', .45), 0, .0008); p.paint(Off(U(Ball((0, -.022, .018), .050), Cap((0, -.06, .05), (0, -.10, .09), .05)), -.0014), plain('#f1e9d6', .45), 0, .0008)
    for a in range(3): p.paint(Ball((.021 * math.sin(a * 2.09), .073, .021 * math.cos(a * 2.09)), .0085), plain('#160c07', .9), -.002, .0015)
    wk = And(Ball((0, -.022, .018), .049), Half((0, -.040, .034), (0, -.69, .72))); return [p, mesh(wk, Material(plastic('#dfeee4', .06).shade), h=.006, tris=300), cyl((.012, -.030, .020), (.036, -.088, .104), .0045, plain('#d8423a', .4), n=10)]


@weapon
def barrel():
    """Full-size keg to throw: bowed staves, rusty hoops, bung and a burnt brand. Origin at its middle."""
    H, R0, R1 = .36, .235, .285; n = 18; W = wood('#8f5a2c', '#4a2811', 1, .55, 2.2); p = []; r = lambda y: R1 - (R1 - R0) * (abs(y) / H) ** 2
    for i in range(n):
        a = 2 * math.pi * i / n; w = 2 * math.pi / n; ys = np.linspace(-H, H, 7); g = .5 * w * .965; o = .003 * math.sin(i * 7.1); v, f = [], []
        for y in ys:
            for s, dr in ((-g, 0), (-g * .55, .0035), (g * .55, .0035), (g, 0)): v.append((math.sin(a + s) * (r(y) + dr + o), y, math.cos(a + s) * (r(y) + dr + o)))
        for j in range(6): f += [(j * 4 + k, j * 4 + k + 1, j * 4 + k + 5, j * 4 + k + 4) for k in range(3)]
        q = Part(v, [x[::-1] for x in f], W, 50); off = A((i * .61, 0, 0)); q.r = q.v + off; q.field = None; p.append(q)
    for s in (1, -1): p.append(lathe([(0, 0), (0, R0 - .014)], W, (0, s * (H - .028), 0), (0, s, 0), 18)); p.append(lathe([(-.03, R0 - .013), (.0, R0 - .013), (.0, R0 + .001)], W, (0, s * H, 0), (0, s, 0), 18))
    for y, w in ((-.325, .026), (-.225, .022), (-.10, .022), (.10, .022), (.225, .022), (.325, .026)): p.append(lathe([(y - w, r(y - w) + .001), (y - w, r(y - w) + .0085), (y + w, r(y + w) + .0085), (y + w, r(y + w) + .001)], RUST, n=26))
    p.append(cyl((0, 0, R1 - .01), (0, 0, R1 + .022), .026, wood('#b98a55', '#6a4420', 2, .7), n=12)); return p
def _rust():
    a, b = metal('#55504a', .5, .8, .8), stone('#7a4426', .95, .1)
    def sh(P, N, ao, cu): t = smooth(fbm(P, 22, 4, 3) + .25 * (1 - ao), .48, .62); x, y = a.shade(P, N, ao, cu), b.shade(P, N, ao, cu); return x[0] + (y[0] - x[0]) * t[:, None], x[1] + (y[1] - x[1]) * t, x[2] * (1 - t), None
    return Material(sh, lambda P, N: .0010 * fbm(P, 60, 3, 3))
RUST = _rust()


@weapon
def microphone():
    """Stage microphone: dented grille, brass collar, cable stub."""
    g = ball((0, -.118, 0), (.0335, .036, .0335), metal('#a7abb2', .28, .6, .8), 24); g.detail(lambda P: -.0016 * (np.maximum(np.abs(np.sin(np.arctan2(P[:, 0], P[:, 2]) * 17)), np.abs(np.sin((P[:, 1] + .118) * 520))) < .60).astype(float)); b = lathe([(-.070, 0), (-.070, .0115), (-.066, .0135), (.060, .0175), (.074, .0235), (.088, .0265)], metal('#26272c', .42, .6, .4), n=22)
    return [g, b, lathe([(.086, .027), (.088, .0325), (.096, .0335), (.100, .0315)], BRASS(), n=24), lathe([(.108, .0338), (.111, .0360), (.119, .0360), (.122, .0338)], BRASS(), n=24), box((0, -.030, .0165), (.009, .024, .005), plastic('#b0372a', .4), .0015), tube([(0, .068, 0), (0, .095, 0), (.012, .125, -.012), (.0, .150, -.040)], .0045, rubber(), 8, 3)]


@weapon
def leek():
    """Spring onion the length of an arm: white bulb with roots, layered leaves."""
    def sh(P, N, ao, cu): t = smooth(-P[:, 1] + .02 * noise(P, 30, 2), .02, .24); s = noise(P, (240, 5, 240), 3); C = _m(rgb('#eef0d8'), rgb('#9fc25a'), smooth(t, .0, .45)); C = _m(C, rgb('#2f7a34'), smooth(t, .35, 1.)); return C * (.84 + .28 * s)[:, None] * (.5 + .5 * ao)[:, None], .38 + .12 * s, 0., None
    _m = lambda a, b, t: a + (b - a) * t[:, None]; M = Material(sh, lambda P, N: .0008 * noise(P, (240, 5, 240), 3)); st = Loft([((0, .205, 0), .016, .016), ((0, .185, 0), .0275, .0265), ((0, .14, 0), .0215, .021), ((0, .0, 0), .0195, .019), ((0, -.16, .002), .0215, .021), ((0, -.24, .004), .026, .019)], cap=.6); L = [st]
    for i, (dx, dz, l, w) in enumerate(((-.075, .055, .30, .030), (.080, .040, .27, .029), (.010, .085, .33, .030), (-.030, -.045, .24, .026), (.045, -.030, .22, .024))): L.append(Loft([((dx * .06, -.17, dz * .06), .017, .010), ((dx * .30, -.27, dz * .28), w, .0070), ((dx * .8, -.38, dz * .8), w * .86, .0050), ((dx * 1.5, -.22 - l, dz * 1.0 - .02), .004, .0025)], side=(1, .0, -dx * 6)))
    p = [mesh(U(*L, k=.006), M, h=.0050, tris=2200)]; g = np.random.default_rng(5)
    for i in range(11): a = i * 2.4; r = .010 * math.sqrt(i / 11); q = A((r * math.cos(a), .212, r * math.sin(a))); e = q + A((g.uniform(-.018, .018), g.uniform(.018, .040), g.uniform(-.020, .012))); p.append(tube([q, (q + e) / 2 + g.uniform(-.005, .005, 3), e], .0016, plain('#d9cfa8', .8), 4, 2, .0006))
    return p


@weapon
def gourd():
    """Dried gourd flask with a cord, a stopper and a paper label."""
    f = Disp(U(Ball((0, -.060, 0), (.078, .076, .078)), Ball((0, .038, 0), (.050, .050, .050)), Loft([((0, .078, 0), .022, .022), ((0, .112, .002), .014, .014)], cap=.3), k=.040), lambda P: -.0015 * noise(P, 22, 3)); S = Material(leather('#b9762c', .30, .15, .5).shade, lambda P, N: .0004 * fbm(P, 50, 3, 2)); b = mesh(f, S, h=.0066, tris=1500)
    b.paint(X(Box((0, 0, 0), (.026, .032, .2), .003), (0, -.066, 0), 1, (0, 0, 6)), plain('#e6d8b2', .85), .0006, .0008); b.paint(And(U(Torus((0, -.066, 0), .013, .0032, squash=(1, 1.1, 9)), Cap((0, -.090, .08), (.002, -.044, .08), .0026)), Above(0)), plain('#8c1f1f', .8), 0, .0007)
    c = [mesh(Torus((0, -.004, 0), .049 - i * .001, .0052, (90, 0, 0)), rope_m, h=.0046, tris=420).move(y=i * .008) for i, rope_m in enumerate([cloth('#a5282b', 'rib', .006, .8, 0)] * 2)]; return [b, *c, tube([(0, -.002, -.052), (.018, .004, -.080), (-.004, .012, -.105), (.012, .010, -.130)], .0040, cloth('#a5282b', 'rib', .006, .8, 0), 7, 4), ball((.012, .010, -.136), .010, cloth('#a5282b', 'rib', .004, .8, 0), 10), lathe([(0, .0105), (.016, .0125), (.020, .010), (.021, 0)], wood('#6a3a1c', '#2c160a', 1), (0, .108, .002), (0, 1, 0), 14)]


def _barrel(z, y0, y1, r, m): return [cyl((0, y0, z), (0, y1, z), r, m, n=14), cyl((0, y1 - .0005, z), (0, y1 - .0015, z), r * .55, plain('#08080a'), n=10)]


@weapon
def smg():
    """Stubby stamped-steel machine pistol with a wooden foregrip and a long magazine."""
    z = .062; M = metal('#4b4e52', .40, 1., .7); p = [mesh(Cut(U(Box((0, -.075, z), (.019, .150, .025), .007), Box((0, -.075, z + .024), (.010, .130, .005), .002)), Box((.022, -.095, z + .006), (.008, .038, .009), .002)), M, h=.0044, tris=700)]; p[0].detail(lambda P: .0014 * smooth(np.abs(np.abs(P[:, 2] - z) - .011), .003, .001) * (np.abs(P[:, 0]) > .017))
    p += _barrel(z + .002, -.220, -.330, .0095, DARK()); sh = Cut(Cyl((0, -.222, z + .002), (0, -.300, z + .002), .0170, .003), Cyl((0, -.2, z + .002), (0, -.32, z + .002), .0135, 0), *[Cyl(A((0, y, z + .002)) + .03 * A((math.sin(a), 0, math.cos(a))), A((0, y, z + .002)) - .03 * A((math.sin(a), 0, math.cos(a))), .0050, 0) for y in (-.240, -.260, -.280) for a in (0, 1.05, 2.1)]); p.append(mesh(sh, M, h=.0032, tris=1000))
    p += [mesh(Loft([((0, .010, z - .02), .0145, .023), ((0, .018, 0), .0155, .021), ((0, .032, -.048), .0165, .024)], cap=.4), plastic('#2a2826', .7), h=.0050, tris=320), extrude([(.092, z - .02), (.128, z - .02), (.140, z - .165), (.104, z - .172)], .022, DARK(), bevel=.003), mesh(Loft([((0, -.185, z - .02), .015, .021), ((0, -.188, z - .055), .0165, .018), ((0, -.183, z - .095), .0150, .020)], cap=.5), wood('#7d4a26', '#3d200e', 2, .45), h=.0050, tris=320)]
    p += [guard(-.004, -.060, z - .024, .034, .0032), extrude([(.024, z - .024), (.030, z - .044), (.035, z - .046), (.033, z - .024)], .006, STEEL(), bevel=.001), tube([(.013, .070, z), (.013, .20, z - .004), (.013, .215, z - .02), (.013, .215, z - .075), (0, .215, z - .085), (-.013, .215, z - .075), (-.013, .215, z - .02), (-.013, .20, z - .004), (-.013, .070, z)], .0045, DARK(), 7, 3), extrude([(.200, z + .025), (.196, z + .044), (.206, z + .044), (.212, z + .025)], .004, DARK(), bevel=.0008), box((0, .050, z + .034), (.022, .012, .014), DARK(), .002), cyl((.018, -.09, z + .006), (.040, -.09, z + .006), .0055, STEEL(), n=10)]; return p


@weapon
def sniper_rifle():
    """Long bolt-action rifle: taped walnut stock, big scope, muzzle brake."""
    z = .070; WD = wood('#6e4322', '#331a0b', 1, .42); st = U(Loft([((0, .330, .004), .019, .062), ((0, .230, .018), .0195, .046), ((0, .110, .040), .0175, .026), ((0, .045, .046), .0170, .022), ((0, -.030, .046), .0210, .024), ((0, -.180, .050), .0200, .021), ((0, -.420, .054), .0165, .015)], cap=.3), Loft([((0, .035, .035), .0160, .024), ((0, .050, -.010), .0165, .021), ((0, .068, -.048), .0165, .023)], cap=.5), k=.02); s = mesh(st, WD, h=.0070, tris=1300); s.paint(Half((0, .318, 0), (0, -1, 0)), rubber(), .001, .0008); s.paint(Fn(lambda P: np.abs(P[:, 1] + .33) - .026), cloth('#5a5b45', 'canvas', .003, .85, .0008), .0012, .0008)
    M = metal('#3a3d42', .34, 1., .5); p = [s, cyl((0, -.06, z), (0, -.70, z), .0115, M, .0088, n=14), cyl((0, .055, z), (0, -.075, z), .0165, M, n=14)]; mb = Cut(Cyl((0, -.695, z), (0, -.765, z), .0150, .002), Cyl((0, -.68, z), (0, -.80, z), .0062, 0), *[Box((0, y, z + .002), (.03, .005, .0075), .001) for y in (-.714, -.734, -.750)]); p.append(mesh(mb, M, h=.0032, tris=420))
    sz = z + .052; p += [lathe([(-.120, .0150), (-.118, .0185), (-.075, .0185), (-.060, .0130), (.075, .0130), (.100, .0225), (.160, .0225), (.162, .0205), (.158, .0195)], metal('#2b2d31', .4, .8, .4), (0, 0, sz), n=20), ball((0, -.155, sz), (.0195, .003, .0195), glow('#2f6fae', .25), 14), ball((0, .117, sz), (.015, .003, .015), Material(plastic('#1a2430', .05).shade), 12), cyl((0, 0, sz + .010), (0, 0, sz + .027), .0095, DARK(), n=12), cyl((.010, 0, sz), (.027, 0, sz), .0095, DARK(), n=12)]
    for y in (.040, -.055): p += [mesh(U(Torus((0, y, sz), .0150, .0045, (90, 0, 0), (1, 1, 1.8)), Box((0, y, z + .026), (.008, .008, .010), .002)), DARK(), h=.0042, tris=260)]
    p += [tube([(.012, .035, z + .004), (.034, .038, z - .002), (.050, .044, z - .018)], .0048, STEEL(), 8, 3), ball((.053, .045, z - .022), .0095, STEEL(), 12), guard(.030, -.030, .026, .030, .0032), extrude([(.000, .026), (.006, .008), (.011, .006), (.010, .026)], .006, STEEL(), bevel=.001), extrude([(.045, .026), (.105, .028), (.108, -.018), (.052, -.024)], .024, DARK(), bevel=.003)]; return p


@weapon
def desert_eagle():
    """Oversized hand cannon: slab slide, ribbed top, brass-inlaid grips."""
    z = .066; M = metal('#a9aab0', .24, .7, .6, brush=1); sl = Cut(U(Poly([(-.052, z - .013), (.205, z - .013), (.210, z + .004), (.204, z + .024), (.150, z + .031), (-.044, z + .031), (-.054, z + .014)], .030, rot=(0, 0, -90), round=.004)), Box((.013, -.060, z + .018), (.010, .030, .011), .002), Box((0, -.215, z + .003), (.0085, .02, .0085), .0085)); s = mesh(sl, M, h=.0034, tris=900)
    s.detail(lambda P: -.0014 * (np.abs(((P[:, 1] * 230) % 1) - .5) < .22) * smooth(P[:, 1], .006, .010) * smooth(P[:, 1], .046, .042) * (np.abs(P[:, 0]) > .013)); s.detail(lambda P: -.0010 * (np.abs(((P[:, 1] * 160) % 1) - .5) < .2) * (P[:, 2] > z + .0305) * (P[:, 1] < -.02) * (P[:, 1] > -.19)); fr = Poly([(-.030, z - .012), (.150, z - .012), (.146, z - .034), (.060, z - .036), (.046, z - .030), (.014, z - .034), (.000, -.066), (-.052, -.070), (-.034, .002), (-.046, z - .024)], .025, rot=(0, 0, -90), round=.004); f = mesh(fr, metal('#8b8c93', .32, .8, .6), h=.0040, tris=700)
    g = Sym(X(Poly([(-.028, .022), (.004, .026), (-.006, -.058), (-.044, -.062)], .012, rot=(0, 0, -90), round=.004), (.0105, 0, 0))); gr = mesh(g, plastic('#1d1b1c', .55), h=.0036, tris=420); gr.detail(lambda P: .0009 * (np.abs(np.sin((P[:, 1] + P[:, 2]) * 420)) * np.abs(np.sin((P[:, 1] - P[:, 2]) * 420)))); gr.paint(Sym(Ball((.0165, .018, -.016), (.01, .0095, .0095))), BRASS(), .001, .0006)
    return [s, f, gr, cyl((0, -.2085, z + .003), (0, -.212, z + .003), .0078, DARK(), n=14), cyl((0, -.2118, z + .003), (0, -.2126, z + .003), .0060, plain('#08080a'), n=12), guard(-.012, -.066, z - .034, .032, .0038, metal('#8b8c93', .32)), extrude([(.028, z - .034), (.034, z - .054), (.040, z - .055), (.038, z - .034)], .006, BRASS(), bevel=.001), extrude([(-.046, z + .006), (-.064, z + .022), (-.058, z + .028), (-.044, z + .020)], .008, DARK(), bevel=.0015), extrude([(.186, z + .029), (.180, z + .039), (.190, z + .039), (.198, z + .029)], .004, DARK(), bevel=.0008), box((0, .036, z + .034), (.020, .009, .008), DARK(), .0015)]


@weapon
def tomahawk():
    """Light black throwing hatchet with a spike and cord-wrapped grip."""
    hv = Loft([((0, .13, -.012), .0085, .0145), ((0, .05, -.002), .0080, .0125), ((0, -.10, .002), .0078, .0120), ((0, -.225, .0), .0082, .0150)], cap=.4); h = mesh(hv, plastic('#33363a', .6), h=.0046, tris=500); bl = Poly([(.170, .016), (.225, .016), (.262, .066), (.256, .118), (.196, .108), (.152, .090), (.176, .050)], .03, rot=(0, 0, -90)); sp = Poly([(.178, -.012), (.222, -.012), (.206, -.050), (.196, -.092), (.188, -.050)], .03, rot=(0, 0, -90))
    head = And(U(bl, sp, Box((0, -.200, .002), (.014, .026, .020), .004), k=.004), Fn(lambda P: (np.abs(P[:, 0]) - np.interp(P[:, 2], [-.092, -.02, .02, .07, .118], [.0010, .0095, .0095, .0060, .0006])) * .96)); a = mesh(head, metal('#2f3136', .45, .9, .5), h=.0034, tris=1000); a.paint(Fn(lambda P: .088 - 1.2 * np.abs(P[:, 1] + .205) ** 1.5 - P[:, 2]), metal('#b9bdc4', .22, .4, .3), -.0003, .0014); a.paint(Sym(Ball((.01, -.200, .044), (.02, .009, .009))), plain('#0b0b0c'), -.001, .0008)
    w = mesh(And(Off(hv, .0028), Half((0, .105, 0), (0, 1, 0)), Half((0, -.040, 0), (0, -1, 0)), k=.003), cloth('#7a7a55', 'canvas', .003, .85, 0), h=.0044, tris=500); w.detail(lambda P: .0022 * np.abs(np.sin((P[:, 1] * 230 + np.arctan2(P[:, 0], P[:, 2]) * .5))) ** .6); return [h, a, w] + [cyl((s * .010, y, .002), (s * .0165, y, .002), .0045, STEEL(), n=10) for s in (1, -1) for y in (-.186, -.214)]


@weapon
def frying_pan():
    """Rat Chef's cast-iron pan, a size too big: thick rim with two lips, ribbed handle with a hole, greasy shine and burnt-on spots. Cooking side up."""
    c = A((0, -.285, .020)); R = .150; pan = lathe([(-.030, 0), (-.030, R * .80), (-.026, R * .84), (.012, R * 1.0), (.017, R * 1.035), (.021, R * 1.03), (.022, R * .985), (.015, R * .955), (-.016, R * .80), (-.021, R * .74), (-.0215, 0)], 0 if False else _pan_iron(c, R), c, (0, 0, 1), 40, 50)
    for s in (1, -1): d = np.abs(np.arctan2(pan.v[:, 1] - c[1], s * (pan.v[:, 0]))); k = np.exp(-(d / .16) ** 2) * smooth(pan.v[:, 2], .02, .040); pan.v = pan.v + np.stack([s * .017 * k, 0 * k, -.004 * k], 1)
    pan.r = pan.v.copy(); hf = U(Loft([((0, -.150, .024), .030, .0095, 2.6), ((0, -.120, .021), .0175, .0090, 2.6), ((0, -.02, .0), .0150, .0100, 2.4), ((0, .055, -.006), .0180, .0100, 2.4), ((0, .085, -.007), .0195, .0085, 2.4)], cap=.8), Cap((0, -.150, .008), (0, -.06, -.004), .006, .004), k=.012); hf = Cut(hf, Cyl((0, .075, -.03), (0, .075, .03), .0085, .003), Box((0, -.028, .013), (.0065, .060, .006), .004, (12, 0, 0)), k=.003)
    h = mesh(hf, _pan_iron(c, R, .8), h=.0052, tris=1100); helper = mesh(Cut(Loft([((-.040, c[1] - R * .97, .034), .012, .007, 2.6), ((0, c[1] - R * 1.16, .034), .014, .007, 2.6), ((.040, c[1] - R * .97, .034), .012, .007, 2.6)], side=(0, 1, 0)), Ball((0, c[1] - R, .034), (.018, .012, .03))), _pan_iron(c, R, .8), h=.0050, tris=420); return [pan, h, helper]
def _pan_iron(c, R, rub=0.):
    base = metal('#3a3836', .50, 1.1, .5); gr = rgb('#1c1512'); rs = rgb('#6b3a20')
    def sh(P, N, ao, cu):
        C, r, m, _ = base.shade(P, N, ao, cu); q = np.hypot(P[:, 0], P[:, 1] - c[1]) / R; inn = smooth(q, .98, .85) * (N[:, 2] > .3); n = fbm(P, 26, 4, 3); b = fbm(P, 70, 3, 8); oil = inn * smooth(n, .38, .62); C = C + (gr - C) * (inn * (.35 + .5 * smooth(b, .45, .62)))[:, None]; r = r + (.16 + .14 * b - r) * oil
        out = (1 - inn) * smooth(fbm(P, 34, 3, 11) + .2 * (1 - ao), .60, .72) * .7; C = C + (rs - C) * out[:, None]; r = r + (.92 - r) * out; swirl = inn * smooth(np.abs(np.sin(q * 60 + 3 * n)), .95, 1) * .25; C = C * (1 + swirl)[:, None]; drip = (1 - inn) * smooth(noise(P, (60, 60, 9), 4), .72, .82) * (q > .7); C = C + (gr - C) * (drip * .8)[:, None]; r = r + (.18 - r) * drip; return C, np.clip(r, .1, 1), m * (1 - .8 * out) * .9 + 0, None
    return Material(sh, lambda P, N: .0009 * fbm(P, 95, 3, 5) + .0005 * noise(P, 300, 2))


if __name__ == '__main__':
    for n in [a for a in ARGS if a in ALL] or list(ALL):
        try: fresh(); prop(n, ALL[n]())
        except Exception as e: import traceback; traceback.print_exc(); print('FAILED', n)
