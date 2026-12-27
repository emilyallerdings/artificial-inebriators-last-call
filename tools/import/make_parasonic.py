"""Builds MT Foxtrot's Parasonic D2 Silenced Pistol after references/MT Foxtrot/pistol.png (see picture_gun.py):
python tools/import/make_parasonic.py "references/MT Foxtrot/pistol.png" assets/weapons/parasonic_d2.glb"""
import sys

from picture_gun import Gun

src, dest = sys.argv[1:]
G = Gun((1869, 707), (1068, 404), 0.00032, (225, 455))  # the picture 7 times bigger

BODY = [(130, 178), (150, 92), (206, 90), (206, 74), (246, 80), (300, 92), (940, 102), (940, 326), (722, 326), (660, 348), (560, 352), (350, 352), (196, 352), (192, 305), (165, 268), (128, 262)]
GRIP = [(196, 340), (350, 340), (345, 425), (318, 462), (186, 684), (56, 598), (116, 468), (192, 385)]
COLLAR = [(934, 98), (1002, 98), (1008, 120), (1008, 318), (960, 318), (934, 326)]
TRIGGER = [(412, 345), (450, 345), (437, 385), (440, 425), (456, 456), (438, 456), (418, 425), (410, 385)]
GUARD = [(322, 440), (398, 484), (522, 484), (570, 345)]
x0, x1, cy, r = 1004, 1826, 232, 66  # the silencer: from, to, middle, radius

G.slab(BODY, 58)
G.slab(GRIP, 44, 14)
G.slab(COLLAR, 70)
G.slab(TRIGGER, 12, 4)
G.strip(GUARD, 20, 9)
G.round([(x0, cy - r, cy + r), (x1 - 14, cy - r, cy + r), (x1, cy - r + 12, cy + r - 12)])
G.cap(x1, cy, r - 12, True, (x1 - 40, cy + 40))
G.cap(x1 + 2, cy, 24, True, (1840, 690))

X, Y = G.grid()
ok = G.inside(BODY, 7) | G.inside(GRIP, 8) | G.inside(COLLAR, 6) | G.inside(TRIGGER, 5) | ((X > x0) & (X < x1 - 14) & (abs(Y - cy) < r - 8))
G.save(src, dest, "parasonic_d2", ok, 0.8)
