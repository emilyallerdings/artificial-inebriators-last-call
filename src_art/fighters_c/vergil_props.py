"""Vergil's things: his sword and scabbard, the can and the plastic chair. The man himself: tools/import/fit_vergil.py.
  blender -b --factory-startup -P src_art/fighters_c/vergil_props.py -- props [quick] [nopreview]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fc import *
SP2, SP3, HIPS, HEAD = 'DEF-spine.002', 'DEF-spine.003', 'DEF-hips', 'DEF-head'
OX, MA, CR, CO = '#5e1a1c', '#d9912b', '#e8dcc0', '#b8643a'


def saber():
    """A katana: gently curved single edge, dark oval guard, blue wrap over white ray skin."""
    ST = metal('#d3dbe2', .14, .25, .1); GO = metal('#b99b5a', .32); DK = metal('#23262c', .4); n = 13; L = .92
    c = lambda y: .055 * (y / L) ** 2
    top = [(-(.09 + L * i / n), c(L * i / n) + .016 * (1 - .15 * i / n)) for i in range(n)]; bot = [(-(.09 + L * i / n), c(L * i / n) - .018 * (1 - .15 * i / n)) for i in range(n)]
    pts = top + [(-(.09 + L), c(L) + .012)] + bot[::-1]
    blade = mesh(And(Poly([(y, z) for y, z in pts], .05, rot=(0, 0, 90)), Fn(lambda P: np.abs(P[:, 0]) - .0008 - .115 * np.clip(P[:, 2] + .018 - .055 * (np.clip(-P[:, 1] - .09, 0, 1) / L) ** 2, 0, .024))), ST, h=.0045, tris=1100, sharp=30)
    wrap = mesh(Loft([((0, y, 0), .0125, .0175) for y in (-.07, .0, .08, .16)], cap=.1), paint('#e4e2da', .6, 0), h=.0035, tris=700)
    wrap.paint(Fn(lambda P: .0062 - np.minimum(np.abs((P[:, 1] + P[:, 2] * .9) % .034 - .017), np.abs((P[:, 1] - P[:, 2] * .9) % .034 - .017))), cloth('#1b2c55', 'rib'), .0006, .0012)
    guard = mesh(Loft([((0, -.071, 0), .030, .038), ((0, -.079, 0), .030, .038)], cap=.05), DK, h=.004, tris=420)
    prop('vergil_saber', [blade, wrap, guard, mesh(Loft([((0, -.080, 0), .010, .020), ((0, -.098, 0), .009, .0195)], cap=.05), GO, h=.0035, tris=220), mesh(Loft([((0, .155, 0), .0135, .0185), ((0, .172, 0), .012, .017)], cap=.2), GO, h=.0035, tris=220)])


def scabbard():
    BL = paint('#0d0f16', .16, .3); GO = metal('#b99b5a', .32); f = Loft([((0, -y, .055 * (y / .92) ** 2), .015 * (1 - .15 * y), .027 * (1 - .15 * y)) for y in np.linspace(0, .97, 9)], cap=.3)
    p = mesh(f, BL, h=.0055, tris=1000); p.paint(Fn(lambda P: np.maximum(-P[:, 1] - .022, -9.)), GO, .0008, .0008); p.paint(Fn(lambda P: P[:, 1] + .93), GO, .0008, .0008)
    CO_ = cloth('#2c4f95', 'rib')
    prop('vergil_scabbard', [p, mesh(Loft([((0, -.15, .0015), .019, .031), ((0, -.20, .0026), .019, .031)], cap=.1), CO_, h=.0045, tris=300), tube([(.016, -.17, .02), (.03, -.24, .075), (.012, -.33, .05), (.02, -.40, .085)], .004, CO_, 7)])


def can():
    """The white energy drink: white can, three clawed stripes in silver."""
    WH, SI = paint('#f4f5f6', .25, .1), paint('#8f969d', .3, .3)
    q = lathe([(-.062, .020), (-.062, .024), (-.056, .031), (.046, .031), (.058, .0245), (.061, .0255), (.061, .021), (.057, .019)], WH, (0, 0, 0), (0, 0, 1), 26)
    claw = Many([Poly([(x - .0035, .034 - d), (x + .0035, .030 - d), (x + .0025, .006), (x + .0045, -.004), (x + .0005, -.034 + d), (x - .0022, -.006), (x - .0010, .004)], .1, (0, -.03, 0)) for x, d in ((-.011, .004), (0, 0), (.011, .006))])
    q.paint(And(claw, Half((0, 0, 0), (0, 1, 0))), SI, .0004, .0005)
    prop('vergil_can', [q, cyl((0, 0, .055), (0, 0, .058), .0195, metal('#c3c7cc', .25), n=22), box((0, -.004, .0605), (.012, .020, .002), metal('#c3c7cc', .25), .0008)], 512)


def chair():
    """A stacking garden chair in white. Origin on the floor under the seat."""
    G = plastic('#eceeec', .38); P = []
    seat = Disp(Box((0, 0, .43), (.235, .225, .014), .02), lambda Q: .10 * (.05 - Q[:, 0] ** 2 - Q[:, 1] ** 2)); P.append(mesh(Cut(seat, *[Cyl((x, y, .3), (x, y, .6), .012) for x in (-.06, 0, .06) for y in (.10, .15)]), G, h=.009, tris=1000, sharp=45))
    bk = And(Shell(Loft([((0, .02, .43), .245, .215, 2.8), ((0, .06, .64), .262, .235, 2.6), ((0, .11, .90), .235, .235, 2.4)], cap=.05), .013), Half((0, .12, 0), (0, -1, 0)), Fn(lambda Q: Q[:, 2] - .875 + 1.1 * Q[:, 0] ** 2), Above(.42))
    bk = Cut(bk, *[Box((x, .30, .655 - .3 * abs(x)), (.012, .2, .13), .01) for x in (-.13, -.078, -.026, .026, .078, .13)]); P.append(mesh(bk, G, h=.0085, tris=2000, sharp=45))
    for s in (1, -1):
        P.append(mesh(U(Cap((s * .215, -.195, .43), (s * .255, -.245, .02), .021, .017), Cap((s * .215, .195, .43), (s * .250, .285, .02), .021, .017), Cap((s * .235, -.205, .42), (s * .272, -.185, .645), .018), Loft([((s * .272, -.215, .645), .030, .012), ((s * .278, 0, .66), .028, .012), ((s * .262, .22, .66), .022, .012)], side=(1, 0, 0)), k=.02), G, h=.0095, tris=1000, sharp=50))
    prop('vergil_chair', P)


T = dict(saber=saber, scabbard=scabbard, can=can, chair=chair)
if 'props' in ARGS:
    for n in T: fresh(); T[n]()
