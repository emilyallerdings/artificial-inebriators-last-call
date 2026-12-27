"""Builds MT Foxtrot's Security Systems Cerebral Bore after references/MT Foxtrot/cerebralBore.png (see picture_gun.py):
python tools/import/make_cerebral_bore.py "references/MT Foxtrot/cerebralBore.png" assets/weapons/cerebral_bore.glb"""
import sys

from picture_gun import Gun

src, dest = sys.argv[1:]
G = Gun((1944, 880), (972, 440), 0.00036, (1250, 670), -1)  # the picture 4 times bigger; the muzzle is on the left

# Where the round body begins and ends above and below, from the muzzle to the back.
ROWS = [(190, 335, 415), (212, 302, 445), (256, 270, 462), (320, 264, 490), (384, 260, 520), (404, 258, 588), (480, 252, 614), (640, 247, 638), (760, 242, 648), (840, 236, 656), (905, 236, 645),
        (955, 238, 560), (1060, 238, 545), (1200, 238, 565), (1340, 225, 585), (1440, 186, 604), (1540, 226, 582), (1640, 226, 574), (1740, 246, 556), (1800, 286, 532), (1860, 302, 526), (1886, 342, 488)]
TOP = [(850, 226), (900, 190), (965, 120), (1060, 117), (1122, 92), (1274, 94), (1292, 142), (1372, 218), (1372, 310), (850, 310)]
GRIP = [(1072, 500), (1335, 500), (1348, 590), (1402, 662), (1492, 790), (1552, 902), (1262, 930), (1200, 846), (1150, 770), (1116, 652), (1082, 575)]
TRIGGER = [(1002, 545), (1052, 545), (1046, 608), (1028, 645), (1002, 636), (1018, 605)]
GUARD = [(925, 630), (950, 698), (1118, 688)]
DARK = (1930, 870)

G.round(ROWS, 0.66, 24)
G.cap(190, 375, 40, True, (225, 400), 0.66, 24)
G.cap(188, 375, 27, True, DARK, 0.66, 24)
G.cap(1886, 415, 73, False, (1850, 420), 0.66, 24)
G.slab(TOP, 62, 16)
G.slab(GRIP, 60, 18)
G.slab(TRIGGER, 12, 4)
G.strip(GUARD, 16, 7, 3)

ok = G.inside([(x, a + 7) for x, a, b in ROWS] + [(x, b - 7) for x, a, b in ROWS[::-1]]) | G.inside(TOP, 9) | (G.inside(GRIP, 10) & (G.grid()[1] < 862))
G.save(src, dest, "cerebral_bore", ok, 0.95)
