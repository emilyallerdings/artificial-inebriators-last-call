"""Weapons and thrown things. +Z forward, +Y up, origin at the grip."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_b import *
from paint_b import bake
W = {}; SIZE = {}
def weapon(size=1024):
    def d(f): W[f.__name__] = f; SIZE[f.__name__] = size; return f
    return d
def brass(): return mat('brass', '#c9973f', 'metal', rough=.28)
def steel(): return mat('steel', '#b9bfc8', 'metal', rough=.26, grime=0, blot=.35)
def iron(n='iron', c='#4a4d55', **k): return mat(n, c, 'iron', **k)
def wood(n, c, c2, ax='z', **k): return mat(n, c, 'wood', col2=srgb(c2), axis=ax, **k)
def grip(a, b, r, col='#4f2f22', wraps=6):
    m = mat('grip', col, 'leather', grain=.004); tube('grip', [(0, 0, a), (0, 0, (a + b) / 2), (0, 0, b)], [r, r * 1.1, r], m, n=12)
    for i in range(wraps): solid('wrap', torus((0, 0, 0), r * 1.04, r * .24).at((0, 0, a + (b - a) * (i + .5) / wraps), (90 + 16, 0, 0)), mat('wrap', '#33211b', 'leather', grain=.003), vox=r * .2, tris=84)

@weapon()
def tile_sword():
    """The builder's sword: a stepped blade of glazed tiles set in a brass channel."""
    grip(-.09, .1, .02); g = brass(); T = [mat('tile' + str(i), c, 'glaze', rough=.12) for i, c in enumerate(('#c4552b', '#e3b98a', '#8e2a22'))]
    bx('guard', (0, 0, .125), (.03, .12, .025), g, bev=.008); bx('pommel', (0, 0, -.115), (.032, .032, .028), g, bev=.008); bx('spine', (0, 0, .5), (.014, .056, .36), g, bev=.004)
    for i in range(5):
        z = .215 + i * .142; w = .064 - i * .003
        for q in (1, -1): bx('t', (0, q * w * .52, z), (.022, w * .5, .067), T[(i + (q < 0)) % 3], bev=.007)
    plate('tip', [(-.056, 0), (.056, 0), (.056, .035), (.0, .125), (-.056, .035)], .042, T[1], bev=.007, T=lambda V: np.stack([V[:, 2], V[:, 0], V[:, 1] + .858], -1)); bx('collar', (0, 0, .852), (.026, .06, .009), g, bev=.004)
@weapon()
def bomb_crate():
    """Crate of fireworks with a lit fuse. Origin in the middle, 0.8 m."""
    d = wood('core', '#4a2f1d', '#2a1a10'); h = .36; bx('core', (0, 0, 0), (h, h, h), d); w = [wood('plank' + a, '#a9743f', '#6b4222', a) for a in 'xyz']; r = iron(rust=.5)
    for i in range(3):
        o = (i - 1) * .235
        for s in (1, -1): bx('p', (s * h, o, 0), (.028, .108, h - .02), w[2], bev=.01, seg=1); bx('p', (0, o, s * h), (h - .02, .108, .028), w[0], bev=.01, seg=1); bx('p', (o, s * h, 0), (.108, .028, h - .02), w[2], bev=.01, seg=1)
    for x in (1, -1):
        for z in (1, -1):
            bx('post', (x * h, 0, z * h), (.05, h + .045, .05), w[1], bev=.014, seg=1)
            for y in (1, -1): bx('strap', (x * h, y * h * .82, z * h), (.056, .03, .056), r)
    star = [(math.sin(i * math.pi / 5) * (.19 if i % 2 == 0 else .085), math.cos(i * math.pi / 5) * (.19 if i % 2 == 0 else .085)) for i in range(10)]
    for ry in (0, 90, 180, 270): R = rotm((0, ry, 0)); plate('star', star, .02, mat('star', '#d9a522', 'paint', chip=.5, under=srgb('#a9743f')), T=lambda V, R=R: (V + [0, 0, h + .033]) @ R.T, bev=.005)
    for x, z, c in ((-.13, .1, '#b8303a'), (.14, .05, '#2a7d96'), (0, -.15, '#b8303a')): lathe('rocket', [(.055, .36), (.055, .47), (.07, .47), (0, .57)], mat('rocket' + c[1:3], c, 'paint', chip=.2, rough=.7), n=16, c=(x, 0, z))
    tube('fuse', [(.02, .38, .02), (.05, .5, .0), (.0, .58, .06), (.06, .66, .04)], [.014] * 4, mat('fuse', '#c9b58c', 'cloth', weave=.006), n=6)
    solid('Spark', blend(.02, *[cap((.06, .67, .04), v(.06, .67, .04) + d_, .022, .004) for d_ in .075 * A([[1, .3, 0], [-1, .3, 0], [0, 1, 0], [0, .3, 1], [0, .3, -1], [.6, .9, .5], [-.6, .9, -.5]])]), mat('Spark_Glow', '#ffd66b', glow=5), vox=.009, tris=240)
@weapon()
def anvil():
    s = blend(.05, box((0, -.24, 0), (.2, .07, .27), .03), box((0, -.06, 0), (.095, .14, .14), .03), box((0, .13, -.05), (.15, .1, .33), .025)); s = blend(.03, s, cap((0, .15, .26), (0, .185, .56), .085, .018)); s = cut(s, box((.0, .26, -.28), (.03, .08, .03)))
    solid('anvil', s, iron(rust=.75), vox=.014, tris=2000, smooth=40); bx('face', (0, .235, -.06), (.135, .012, .3), steel(), bev=.006)
    for q in (1, -1):
        for z in (.19, -.19): lathe('bolt', [(.0, 0), (.03, 0), (.03, .018), (.018, .03), (0, .03)], steel(), n=6, smooth=20, c=(q * .15, -.175, z))
@weapon()
def branch_club():
    """A gnarled branch, thick end forward, with a sprouting leaf."""
    P = [(0, 0, -.16), (0, .01, .05), (.012, -.006, .28), (-.008, .01, .5), (0, .016, .74)]; s = path(P, [.024, .023, .034, .058, .078], .03)
    s = blend(.03, s, ell((0, 0, -.17), .036), cap((0, .05, .55), (.01, .13, .62), .03, .016), cap((.02, 0, .4), (.075, -.02, .45), .026, .02), ell((-.05, .02, .66), .045), ell((.045, -.03, .58), .035)); solid('club', s, mat('bark', '#7d5a3c', 'bark', axis='z', scale=.55, moss=.5), vox=.01, tris=1500)
    lathe('end', [(.056, .0), (.052, .012), (0, .013)], wood('cut', '#c99a5e', '#8a5a30', scale=.7), axis='z', n=18, c=(0, .016, .803)); plate('leaf', [(0, 0), (.03, .03), (.032, .07), (0, .12), (-.032, .07), (-.03, .03)], .006, mat('leaf', '#5f8f2f', 'leather', grain=.012), T=lambda V: V @ rotm((25, 60, 0)).T + [.01, .13, .62])
    for i in range(6): solid('cord', torus((0, 0, 0), .026, .0075).at((0, .004, -.1 + i * .026), (90, 0, 0)), mat('cord', '#b39d6e', 'cloth', weave=.005), vox=.006, tris=130)
@weapon()
def harpoon_rifle():
    """The lighthouse keeper's long gun, with a brass signal lamp in place of a scope."""
    w, b, d = wood('stock', '#7c4a2c', '#40230f'), brass(), mat('gunmetal', '#4d545f', 'metal', rough=.35)
    s = blend(.03, box((0, -.035, -.22), (.021, .05, .13), .018).at((0, -.03, 0), (-8, 0, 0)), box((0, .02, .1), (.024, .035, .2), .016), cap((0, .0, -.03), (0, -.1, -.07), .024, .02), box((0, .035, .42), (.021, .022, .2), .014)); solid('stock', s, w, vox=.0095, tris=900)
    lathe('barrel', [(.0, .1), (.021, .1), (.019, .9), (.03, .9), (.03, .97), (.015, .97), (.015, .92), (0, .92)], d, axis='z', n=16, c=(0, .066, 0)); bx('lock', (0, .035, .02), (.027, .022, .07), d, bev=.004)
    for z in (.3, .6): lathe('band', [(.0, 0), (.029, 0), (.029, .035), (0, .035)], b, axis='z', n=16, c=(0, .06, z))
    lathe('lamp', [(0, -.045), (.032, -.045), (.036, -.03), (.03, .03), (.04, .035), (.04, .06), (.034, .06), (0, .058)], b, axis='z', n=18, c=(0, .135, .1)); lathe('Lens', [(.033, 0), (.028, .012), (0, .018)], mat('Lens_Glow', '#8ff5e4', glow=3), axis='z', n=16, c=(0, .135, .158)); bx('mount', (0, .1, .1), (.01, .02, .03), d, bev=.003)
    tube('trigger', [(0, -.01, .07), (0, -.055, .06), (0, -.05, .0), (0, -.01, -.02)], [.006] * 4, b, n=6); solid('hammer', cap((0, .06, -.02), (0, .105, -.05), .014, .009), d, vox=.006, tris=120); blade('barb', [(0, .066, .95), (0, .066, 1.0), (0, .066, 1.13)], [.008, .035, .001], .02, steel())
@weapon(512)
def stake():
    lathe('wood', [(0, -.2), (.03, -.2), (.034, -.17), (.032, .12), (.03, .14)], wood('stake', '#9a6a3c', '#5b3a1d'), axis='z', n=8, smooth=20); lathe('point', [(.036, .1), (.038, .12), (.034, .17), (0, .42)], steel(), axis='z', n=8, smooth=20)
    lathe('ring', [(0, -.16), (.041, -.16), (.041, -.125), (0, -.125)], iron(), axis='z', n=12); solid('loop', torus((0, 0, 0), .035, .008).at((0, 0, -.235), (0, 0, 90)), iron(), vox=.006, tris=260); tube('rag', [(0, .03, .02), (.0, .06, -.05), (.01, .05, -.16)], [.02, .026, .012], mat('rag', '#8e2b26', 'cloth'), n=8, flat=.3)
@weapon(512)
def ghost_gull():
    """The keeper's bird. Wings are separate nodes with their origin at the shoulder. Flies to +Z, 0.5 m long."""
    w, g, o = mat('gull', '#dfeae6', 'fur', axis='z', col2=srgb('#93aeb0'), scale=.7), mat('tip', '#2c5560', 'fur', axis='z', scale=.7), mat('beak', '#d98b26', 'glaze', crackle=0, rough=.35)
    solid('body', blend(.05, ell((0, 0, 0), (.075, .075, .16)), ell((0, .055, .16), .062), cap((0, .01, -.12), (0, .025, -.25), .045, .014)), w, vox=.011, tris=1000); solid('beak', blend(.01, cap((0, .05, .21), (0, .045, .27), .02, .012), cap((0, .045, .27), (0, .03, .285), .012, .005)), o, vox=.005, tris=200)
    for q in (1, -1): solid('Eye', ell((q * .05, .072, .188), (.013, .015, .015)), mat('Eye_Glow', '#8ff5e4', glow=3), vox=.005, tris=90)
    plate('tail', [(-.02, 0), (.02, 0), (.07, -.13), (.025, -.11), (0, -.14), (-.025, -.11), (-.07, -.13)], .012, g, T=lambda V: np.stack([V[:, 0], V[:, 2] + .02, V[:, 1] - .2], -1)); out = [('ghost_gull', list(PARTS))]
    for s_, q in (('L', 1), ('R', -1)):
        n = len(PARTS)
        def feather(x, z, l, ww, a, m, y=0):
            """One long feather from (x, z) pointing back and outwards by a degrees."""
            R = rotm((0, a, 0)); O = [(0, .02), (ww * .8, -.02), (ww, -l * .6), (ww * .3, -l), (-ww * .5, -l * .92), (-ww, -l * .4), (-ww * .7, 0)]
            def T(V): U = np.stack([V[:, 0], V[:, 2] + y, V[:, 1]], -1) @ R.T + [x, 0, z]; U[:, 1] += .055 * np.sin(np.clip(U[:, 0] / .5, 0, 1.1) * 3.); return U * [q, 1, 1]
            plate('f', O, .007, m, T=T)
        for i in range(8): t = i / 7; feather(.04 + .33 * t, .035 + .03 * math.sin(t * 3), .15 + .12 * t ** 1.5, .026, -4 - 62 * t ** 1.6, g if i > 4 else w, .002 * (i % 2))
        for i in range(6): t = i / 5; feather(.03 + .27 * t, .06 + .03 * math.sin(t * 3), .1, .028, -4 - 30 * t, w, .01 + .002 * (i % 2))
        tube('arm', [(0, .0, .05), (.12, .035, .085), (.27, .057, .09), (.4, .035, .05)], [.03, .024, .018, .006], w, n=8, flat=.6, up=(0, 1, 0))
        if q < 0: PARTS[-1].data.transform(Matrix.Scale(-1, 4, (1, 0, 0))); fix(PARTS[-1])
        turn(PARTS[n:], np.eye(3), (q * .05, .03, .0)); out.append((f'Wing_{s_}', PARTS[n:], (q * .05, .03, .0)))
    return out
@weapon()
def bottle_staff():
    """The brewer's staff: copper pipe curling round a bubbling flask. Held in the middle, flask forward."""
    c, d = mat('copper', '#c0693c', 'metal', rough=.3), mat('patina', '#3f7d6c', 'paint', chip=1, under=srgb('#a85a34')); tube('pole', [(0, 0, -.8), (0, 0, -.2), (0, 0, .4), (0, 0, .62)], [.018, .02, .02, .022], c, n=12, seg=8); a = np.linspace(0, 1, 14)
    tube('coil', [(math.sin(t * 9.5) * (.03 + .085 * math.sin(t * 3)), math.cos(t * 9.5) * (.03 + .085 * math.sin(t * 3)), .6 + t * .32) for t in a], [.015] * 14, c, n=8, seg=44); solid('flask', blend(.02, ell((0, 0, .74), .072), cap((0, 0, .8), (0, 0, .87), .026, .022)), mat('Brew_Glow', '#b8e84a', glow=1.6, rough=.08), vox=.01, tris=600)
    lathe('cork', [(0, 0), (.022, 0), (.028, .04), (0, .04)], mat('cork', '#b08a5a', 'stone'), axis='z', n=12, c=(0, 0, .885))
    for z in (-.12, .12, .5): lathe('joint', [(0, 0), (.032, 0), (.034, .015), (.032, .03), (0, .03)], d, axis='z', n=6, smooth=20, c=(0, 0, z))
    solid('valve', torus((0, .06, .4), .035, .008) + cap((0, .0, .4), (0, .06, .4), .009) + cap((-.03, .06, .4), (.03, .06, .4), .006) + cap((0, .06, .37), (0, .06, .43), .006), mat('valve', '#a5302a', 'paint'), vox=.006, tris=500); lathe('foot', [(0, -.84), (.02, -.83), (.028, -.8), (.022, -.74), (0, -.74)], d, axis='z', n=12)
@weapon(512)
def whip_handle():
    grip(-.11, .1, .019, '#5a2436', 7); b = brass(); lathe('pommel', [(0, -.16), (.016, -.155), (.03, -.135), (.022, -.11), (0, -.11)], b, axis='z', n=16); lathe('collar', [(0, .095), (.027, .095), (.033, .11), (.02, .15), (0, .15)], b, axis='z', n=16); L = mat('lash', '#6e2a3a', 'leather', grain=.004); a = np.linspace(0, 1, 9)
    for j in range(3): tube('strand', [(.008 * math.cos(t * 9 + j * 2.1), .008 * math.sin(t * 9 + j * 2.1), .13 + t * .15) for t in a], [.009] * 8 + [.006], L, n=6, seg=18)
@weapon()
def boar_spear():
    """Knight's spear: broad leaf blade, stop bar, red streamer."""
    tube('shaft', [(0, 0, -.8), (0, 0, 0), (0, 0, .72)], [.018, .021, .018], wood('ash', '#a67b48', '#6b4622'), n=12, seg=6); blade('head', [(0, 0, .78), (0, 0, .86), (0, 0, .95), (0, 0, 1.06), (0, 0, 1.2)], [.02, .075, .068, .042, .001], [.03, .035, .032, .025, .002], steel())
    d = iron(rust=.3); lathe('socket', [(0, .66), (.026, .66), (.03, .7), (.024, .8), (0, .8)], d, axis='z', n=14); solid('lugs', cap((0, -.1, .75), (0, .1, .75), .014) + ell((0, .105, .75), .022) + ell((0, -.105, .75), .022), d, vox=.008, tris=350)
    for q in (1, -1): tube('ribbon', [(0, 0, .66), (q * .03, -.06, .6), (q * .02, -.12, .5), (q * .06, -.2, .44)], [.022, .03, .026, .006], mat('ribbon', '#9e2826', 'cloth'), n=6, flat=.25)
    for i in range(5): solid('cord', torus((0, 0, 0), .022, .006).at((0, 0, -.06 + i * .03), (90, 0, 0)), mat('cord', '#5a3a26', 'leather', grain=.004), vox=.006, tris=110)
    lathe('butt', [(0, -.86), (.015, -.84), (.024, -.79), (0, -.78)], d, axis='z', n=12)
@weapon()
def tavern_greatsword():
    """Huge notched sword; the guard is a pair of ram horns round a bottle-green stone."""
    grip(-.24, .1, .023, '#3e2a3f', 9); b = mat('horn', '#cdb58a', 'bone'); g = brass(); m = steel()
    blade('blade', [(0, 0, .16), (0, 0, .26), (0, 0, .3), (0, 0, .9), (0, 0, 1.12), (0, 0, 1.36)], [.05, .105, .085, .1, .12, .001], [.036, .036, .036, .032, .026, .002], m); bx('fuller', (0, 0, .58), (.0205, .02, .3), mat('fuller', '#5a606c', 'metal', rough=.45), bev=.004)
    for q in (1, -1): tube('horn', [(0, 0, .13), (0, q * .1, .13), (0, q * .2, .19), (0, q * .215, .3), (0, q * .15, .34), (0, q * .12, .29)], [.04, .042, .036, .026, .015, .004], b, n=9, seg=20); solid('Gem', ell((q * .035, 0, .135), (.02, .032, .028)), mat('Gem_Glow', '#3fc07a', glow=1.5, rough=.05), vox=.007, tris=220)
    solid('hub', ell((0, 0, .135), (.045, .06, .05)), g, vox=.009, tris=400); lathe('pommel', [(0, -.31), (.03, -.3), (.042, -.27), (.03, -.24), (0, -.235)], g, axis='z', n=16)
@weapon()
def baseball_bat():
    """Ash bat with taped handle, a burnt ring and scuffs. 0.95 m."""
    w = wood('ash', '#c89a5c', '#8a5a2c', rough=.4); lathe('bat', [(0, -.17), (.024, -.168), (.029, -.158), (.026, -.147), (.0165, -.135), (.0155, .05), (.018, .2), (.026, .36), (.033, .5), (.0355, .62), (.035, .72), (.029, .765), (.016, .78), (0, .782)], w, axis='z', n=24, smooth=60)
    t = mat('tape', '#2b2f38', 'cloth', weave=.004, fold=.2)
    for i in range(9): lathe('tape', [(.0165, -.128 + i * .021), (.0195, -.126 + i * .021), (.0188, -.109 + i * .021), (.0165, -.107 + i * .021)], t, axis='z', n=16)
    d = mat('burn', '#4a2614', 'wood', col2=srgb('#2a140a'), axis='z')
    for z in (.42, .445): lathe('ring', [(.027, z), (.0302 + (z - .42) * .1, z + .001), (.0305 + (z - .42) * .1, z + .009), (.028, z + .01)], d, axis='z', n=24)
@weapon(512)
def bone(): solid('bone', blend(.03, cap((0, 0, -.2), (0, 0, .2), .026), *[ell((0, q * .032, z), .038) for q in (1, -1) for z in (-.23, .23)]), mat('bone', '#ddd0ae', 'bone'), vox=.009, tris=900)
@weapon()
def ram_skull_cannon():
    """Bone cannon: a ram's skull with a brass throat. The jaw is a separate node hinged at the back. Shoots to +Z, 0.9 m long."""
    b, h = mat('bone', '#d9cba6', 'bone'), mat('horn', '#6a5548', 'bark', axis='z', scale=.5); s = blend(.08, ell((0, .1, -.12), (.2, .19, .22)), box((0, .05, .2), (.1, .085, .2), .06), ell((0, .16, .02), (.17, .07, .1))); s = blend(.03, s, *[ell((q * .055, .05, .4), (.05, .05, .04)) for q in (1, -1)])
    for q in (1, -1): s = cut(cut(s, ell((q * .15, .09, .07), (.08, .062, .078)), .02), ell((q * .035, .09, .43), (.02, .03, .05)), .01)
    solid('skull', cut(s, box((0, -.06, .25), (.06, .06, .3), .03), .02), b, vox=.014, tris=1100)
    for q in (1, -1):
        solid('Eye', ell((q * .115, .09, .075), .03), mat('Eye_Glow', '#ff8a2b', glow=5), vox=.012, tris=110); tube('horn', [(q * .14, .2, -.12), (q * .3, .3, -.22), (q * .4, .18, -.3), (q * .38, .0, -.2), (q * .33, -.02, -.02), (q * .38, .06, .06)], [.075, .075, .064, .048, .028, .004], h, n=8, seg=13)
        for i in range(3): bx('tooth', (q * .075, -.035, .2 + i * .075), (.016, .024, .026), b, bev=.007, seg=1)
    lathe('throat', [(0, -.1), (.07, -.1), (.075, .12), (.05, .12), (.05, .0), (0, .0)], brass(), axis='z', n=16, c=(0, .0, .08)); n = len(PARTS)
    solid('jaw', blend(.05, *[cap((q * .13, -.04, -.1), (q * .07, -.13, .34), .045, .034) for q in (1, -1)], ell((0, -.13, .34), (.08, .035, .06))), b, vox=.016, tris=420)
    for q in (1, -1):
        for i in range(3): bx('tooth', (q * .066, -.085, .2 + i * .07), (.014, .026, .024), b, bev=.006, seg=1)
    return [('ram_skull_cannon', PARTS[:n]), ('Jaw', PARTS[n:], (0, -.04, -.1))]
@weapon(512)
def sticky_flask():
    """Sticky grenade: a glowing round bottle with rubber suckers."""
    solid('glass', ell((0, 0, 0), .06), mat('Goo_Glow', '#e04aa0', glow=2, rough=.08), vox=.009, tris=500); r = mat('rubber', '#2e2a33', 'rubber')
    for a in range(3): solid('strap', torus((0, 0, 0), .06, .01).at((0, 0, 0), (0, a * 60, 90)), r, vox=.007, tris=340)
    for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, -1, 0)): d = v(*d); solid('sucker', cap(d * .058, d * .075, .014, .026), r, vox=.007, tris=130)
    lathe('neck', [(0, .05), (.025, .05), (.025, .085), (.034, .085), (.034, .1), (0, .1)], brass(), n=14); solid('pin', torus((0, 0, 0), .022, .005).at((.0, .122, 0), (90, 0, 0)), steel(), vox=.004, tris=200)
@weapon()
def keg_maul():
    """Two-handed hammer: a steel-hooped beer keg on a pole. Gripped near the bottom, head forward."""
    tube('pole', [(0, 0, -.35), (0, 0, .2), (0, 0, .78)], [.024, .026, .026], iron(rust=.4), n=12, seg=6); h = steel(); R = [(.0, -.3), (.15, -.3), (.15, -.27), (.175, -.27), (.205, -.12), (.21, 0), (.205, .12), (.175, .27), (.15, .27), (.15, .3), (0, .3)]
    lathe('keg', R, wood('keg', '#8f5a30', '#4f2c14', 'y'), n=18, c=(0, 0, .82))
    for y in (-.22, -.09, .09, .22): r = {.22: .192, .09: .21}[abs(y)]; lathe('hoop', [(0, y - .022), (r, y - .022), (r + .006, y - .016), (r + .006, y + .016), (r, y + .022), (0, y + .022)], h, n=18, c=(0, 0, .82))
    for q in (1, -1): lathe('cap', [(0, q * .3), (.12, q * .3), (.12, q * .33), (.05, q * .33), (.05, q * .36), (0, q * .36)], h, n=16, c=(0, 0, .82))
    solid('tap', blend(.01, cap((0, 0, 1.02), (0, 0, 1.13), .024, .018), cap((0, 0, 1.12), (0, -.05, 1.14), .017)) + cap((0, 0, 1.08), (0, .07, 1.08), .012, .02), brass(), vox=.008, tris=300); lathe('butt', [(0, -.42), (.03, -.41), (.045, -.37), (.03, -.33), (0, -.33)], brass(), axis='z', n=12); grip(-.28, -.04, .027, wraps=6)
@weapon()
def ember_brand():
    """A burning iron: black hilt, blade of three tongues of fire."""
    grip(-.12, .09, .02, '#40283f'); solid('guard', path([(0, .12, .16), (0, .05, .115), (0, -.05, .115), (0, -.12, .16)], [.01, .022, .022, .01], .02) + ell((0, 0, -.14), .03), iron(rust=.2), vox=.008, tris=500); blade('poker', [(0, 0, .1), (0, .02, .3), (0, -.01, .5)], [.03, .024, .001], .05, iron('hot', '#3a2a28', rust=.7))
    def tongue(n, P, w, t, m): Q = curve(np.column_stack([A(P, float), w]), 18); blade(n, Q[:, :3], np.maximum(Q[:, 3], .001), np.maximum(Q[:, 3] * t, .002), m)
    r, o, y = mat('Fire_Red', '#e8301c', glow=2.5), mat('Fire_Orange', '#ff8a1e', glow=4), mat('Fire_Yellow', '#ffe07a', glow=6)
    tongue('f', [(0, 0, .12), (0, .05, .35), (0, -.03, .6), (0, .06, .85), (0, .0, 1.12)], [.05, .085, .075, .055, .0], .4, r); tongue('f', [(0, 0, .12), (0, .045, .35), (0, -.025, .58), (0, .045, .78), (0, .02, .93)], [.035, .055, .046, .03, .0], .85, o); tongue('f', [(0, 0, .12), (0, .035, .33), (0, -.02, .52), (0, .02, .68)], [.02, .028, .02, .0], 2.1, y)
    for z, q in ((.4, 1), (.62, -1), (.78, 1)): tongue('lick', [(0, q * .06, z - .1), (0, q * .13, z), (0, q * .12, z + .12)], [.03, .028, .0], .4, r)
@weapon(512)
def knife():
    tube('grip', [(0, 0, -.07), (0, 0, 0), (0, 0, .06)], [.015, .019, .015], wood('rose', '#6b3626', '#331610', scale=.5), n=12, flat=.7, up=(1, 0, 0)); b = brass(); lathe('cap', [(0, -.095), (.018, -.09), (.019, -.07), (0, -.07)], b, axis='z', n=14); bx('bolster', (0, 0, .068), (.013, .03, .01), b, bev=.004)
    for z in (-.04, .0, .035): lathe('rivet', [(.0, -.0155), (.005, -.015), (.005, .015), (0, .0155)], b, axis='x', n=8, c=(0, 0, z))
    blade('blade', [(0, 0, .075), (0, 0, .12), (0, .002, .2), (0, .01, .25), (0, .024, .29)], [[.022, .026], [.022, .034], [.022, .032], [.014, .026], [.001, .001]], [.012, .012, .01, .007, .001], steel())
@weapon(512)
def rose():
    """A violet rose, bloom forward."""
    g = mat('stem', '#3d6a34', 'leather', grain=.006); tube('stem', [(0, 0, -.2), (0, .008, -.05), (0, -.004, .12)], [.005, .006, .007], g, n=7); p = [mat('petal_a', '#6a3fae', 'cloth', weave=.004, fold=.05, thread=.2), mat('petal_b', '#8a63c9', 'cloth', weave=.004, fold=.05, thread=.2)]
    solid('bud', ell((0, 0, .165), (.02, .02, .032)), p[0], vox=.006, tris=200)
    for ring, (n, r, z, s, tilt) in enumerate(((3, .012, .165, .032, 8), (5, .022, .16, .036, 24), (6, .034, .15, .04, 48))):
        for i in range(n):
            a = 2 * math.pi * (i + ring * .4) / n; K = 5; V = []; F = []   # a cupped petal: grid bent outwards at the rim
            for y in range(K):
                for x in range(K):
                    u = x / (K - 1) * 2 - 1; t = y / (K - 1); w = s * 1.25 * math.sin(math.pi * (.2 + .62 * t)) ; out = r * (.35 + t * .75) + math.sin(math.radians(tilt)) * s * 1.1 * t * t - .35 * s * u * u * (1 - .5 * t); V.append((out, u * w, (t - .55) * s * 1.7 * math.cos(math.radians(tilt * .7)) - .012 * abs(u) ** 3))
            F = [(y * K + x, y * K + x + 1, (y + 1) * K + x + 1, (y + 1) * K + x) for y in range(K - 1) for x in range(K - 1)]; V = A(V); c, s_ = math.cos(a), math.sin(a); V = np.stack([V[:, 0] * c - V[:, 1] * s_, V[:, 0] * s_ + V[:, 1] * c, V[:, 2] + z], -1)
            o = raw('petal', V, F, p[ring % 2]); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .003; apply(o); fix(o); resmooth(o, 80)
    for i in range(5): a = i * 72; plate('sepal', [(-.007, 0), (.007, 0), (0, .035)], .003, g, T=lambda V, a=a: (V @ rotm((50, 0, 0)).T + [0, .004, .115]) @ rotm((0, 0, a)).T)
    for z, a in ((-.02, 0), (-.09, 180)): plate('leaf', [(0, 0), (.018, .025), (.016, .05), (0, .075), (-.016, .05), (-.018, .025)], .004, g, T=lambda V, z=z, a=a: V @ rotm((35, 0, a)).T + [0, 0, z])
@weapon()
def sea_mine():
    """Spiky ball with a grumpy porthole eye. 0.7 m, origin in the middle."""
    b = mat('mine', '#2f5560', 'paint', chip=1); solid('ball', ell((0, 0, 0), .24), b, vox=.022, tris=760); lathe('belt', [(.235, -.03), (.252, -.025), (.252, .025), (.235, .03)], iron(rust=.9), n=28); k = 14; G = math.pi * (3 - 5 ** .5); C = brass(); I = steel()
    for i in range(k):
        y = 1 - 2 * (i + .5) / k; r = (1 - y * y) ** .5; d = v(math.cos(i * G) * r, y, math.sin(i * G) * r)
        if d[2] > .82: continue
        R = A(Vector((0, 1, 0)).rotation_difference(Vector(d)).to_matrix()); n = len(PARTS); lathe('base', [(.05, .225), (.052, .245), (.04, .256), (.0, .256)], iron(rust=.9), n=8); lathe('spike', [(.034, .25), (.026, .28), (.0, .375)], I, n=7, smooth=50); turn(PARTS[n:], R)
    lathe('port', [(.0, .2), (.11, .2), (.11, .235), (.1, .25), (.085, .25), (.085, .235), (0, .235)], C, axis='z', n=22); lathe('Eye', [(.085, .232), (.06, .246), (0, .252)], mat('Eye_Glow', '#ffe9b0', glow=1.5, rough=.05), axis='z', n=16); solid('pupil', ell((0, -.005, .25), (.03, .036, .012)), mat('pupil', '#0d0f14', 'glaze', crackle=0, rough=.08), vox=.007, tris=150); bx('lid', (0, .058, .248), (.088, .032, .02), b, rot=(0, 0, -10), bev=.01)
@weapon()
def captcha_box():
    """A cage trap built from tick-box forms: 1.1 m cube, origin at the middle of the floor."""
    w, b, k = mat('panel', '#d4d2ca', 'paint', chip=.4), mat('frame', '#2f4a8c', 'paint'), mat('ink', '#5a5f6b', 'paint', chip=.2); g = mat('Tick_Glow', '#4be07f', glow=4); s = steel(); H = .55
    for x in (1, -1):
        for z in (1, -1): bx('post', (x * H, H, z * H), (.04, H + .04, .04), b, bev=.01, seg=1)
        for y in (0, 1): bx('beam', (x * H, y * 2 * H, 0), (.035, .035, H), b, bev=.008, seg=1); bx('beam', (0, y * 2 * H, x * H), (H, .035, .035), b, bev=.008, seg=1)
    bx('floor', (0, .0, 0), (H, .015, H), w)
    for ry in (0, 90, 180, 270):
        n = len(PARTS); bx('sign', (0, 1.24, H), (.5, .14, .02), w, bev=.01, seg=1); bx('sq', (-.36, 1.24, H + .02), (.075, .075, .01), b, bev=.005, seg=1); bx('sq', (-.36, 1.24, H + .028), (.055, .055, .008), w); solid('tick', path([(-.4, 1.24, H + .045), (-.37, 1.205, H + .045), (-.31, 1.3, H + .045)], [.013] * 3), g, vox=.01, tris=110)
        for i, l in enumerate((.24, .16)): bx('text', (-.2 + l, 1.28 - i * .08, H + .024), (l, .018, .006), k)
        for i in range(4): lathe('bar', [(.016, .02), (.016, 2 * H - .02)], s, n=8, c=(-.33 + i * .22, 0, H))
        turn(PARTS[n:], rotm((0, ry, 0)))
@weapon(512)
def cartridge():
    """Game cartridge (thrown). 0.16 m wide, label to +Y so it flies flat."""
    s, d = mat('shell', '#5c5570', 'rubber'), mat('shell_dark', '#2e2a3c', 'rubber'); bx('body', (0, 0, 0), (.08, .013, .075), s, bev=.005, seg=3); bx('neck', (0, 0, -.085), (.062, .01, .018), d, bev=.003); bx('pins', (0, .0, -.1), (.052, .004, .008), brass())
    def art(P, N, c, r):   # a worn printed label: low sun over hills
        x, z = P[:, 0], P[:, 2] - .012; c = mix(np.repeat(srgb('#e3a04e')[None], len(x), 0), srgb('#b8433a'), st(-.03, .045, z)); c[np.hypot(x - .015, z - .008) < .014] = srgb('#f6e3b0'); c[z < -.008 + .009 * np.sin(x * 90)] = srgb('#3b6b62'); c[z < -.022 + .006 * np.sin(x * 130 + 2)] = srgb('#234542'); e = (np.abs(x) > .054) | (np.abs(z) > .04); c[e] = srgb('#d9cfb4'); return mix(c, srgb('#cfc4a6'), st(.35, .7, fbm(P * 90, 3, 4))), r * 0 + .45
    bx('label', (0, .0135, .012), (.06, .002, .046), mat('label', '#ffffff', 'paint', chip=0, tint=art), bev=.001, seg=1)
    for i in range(4): bx('rib', (0, .0135, .061 + i * .0035), (.07, .002, .001), d)
from paint_b import mix, st, fbm

def build(name):
    reset(); r = W[name]() or [(name, list(PARTS))]; objs = []; T = 0
    for e in r:
        o = join(e[1], e[0]); T += ntris(o); bake(o, SIZE[name])
        if len(e) > 2: p = Vector(bl(e[2])); o.data.transform(Matrix.Translation(-p)); o.location = p; o.parent = objs[0]
        objs.append(o)
    p = os.path.join(ROOT, 'assets', 'weapons', name + '.glb'); export(p, objs); print('WEAPON', name, T, os.path.getsize(p) // 1024, 'KB', '' if T < 3000 else '<<< TOO MANY')
def overview(names, out='weapons', cols=6):
    """Every weapon read back from its file, on a grid."""
    reset(); obs = []
    for i, n in enumerate(names):
        before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, 'assets', 'weapons', n + '.glb')); new = [o for o in bpy.data.objects if o not in before]; bpy.context.view_layer.update()
        P = A([list(o.matrix_world @ Vector(c)) for o in new if o.type == 'MESH' for c in o.bound_box]); c = (P.min(0) + P.max(0)) / 2; D = np.ptp(P, axis=0); long_ = D[1] > 2.2 * max(D[0], D[2]); k = (1.25 if long_ else .86) / max(D)
        R = Matrix.Rotation(math.radians(20), 4, 'X') @ Matrix.Rotation(math.radians(-62 if long_ else 28), 4, 'Z')
        if n in ('ghost_gull', 'cartridge'): R = Matrix.Rotation(math.radians(60), 4, 'X')
        if long_: R = Matrix.Rotation(math.radians(-38), 4, 'Y') @ R
        M = Matrix.Translation(((i % cols) * 1.08, 0, -(i // cols) * 1.08)) @ R @ Matrix.Scale(k, 4) @ Matrix.Translation(-Vector(c))
        for o in new:
            if o.parent is None: o.matrix_world = M @ o.matrix_world
    rows = (len(names) + cols - 1) // cols; shoot(out, 300 * cols, 300 * rows, (cols - 1) * .54, -(rows - 1) * .54, max(cols, rows) * 1.08, floor=False, pitch=0)
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; look = 'look' in a; todo = [n for n in a if n in W] or list(W)
    if not look:
        for n in todo: build(n)
    overview(todo, 'weapons', min(6, len(todo)))
