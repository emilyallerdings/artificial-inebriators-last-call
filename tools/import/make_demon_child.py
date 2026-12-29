"""Makes the demon that Gorilla World's child turns into (src/maps/parts/child_wrath.gd): the same boy, propeller cap, striped shirt and all, but wrong.
  blender -b --factory-startup -P tools/import/make_demon_child.py -- <out.glb>
A distance field (round cones, eggs, a cut for the grin) becomes one skin; teeth, claws, horns and spines are cones on top. 1.8 m tall in a T-pose, faces +Z,
bones named like everybody's (Poser). Colours: vertex colour R shirt, G shorts, B cap and shoes, A flesh of the mouth, nothing: skin. UV and UV2.x: where a
point is in the T-pose (x, y, z), for patterns that stay on it."""
import bpy, sys, math
import numpy as np
import openvdb
OUT = sys.argv[sys.argv.index('--') + 1]
V = .0065
R = np.random.default_rng(6)
LO = np.array([-1.2, -.03, -.34]); HI = np.array([1.2, 1.9, .42])
N = np.ceil((HI - LO) / V).astype(int)
F = np.full(N, 1.0, np.float32)
A = lambda *p: np.array(p, float)


def window(lo, hi):
    a = np.clip(np.floor((np.minimum(lo, hi) - LO) / V).astype(int), 0, N - 1); b = np.clip(np.ceil((np.maximum(lo, hi) - LO) / V).astype(int), 1, N)
    s = tuple(slice(a[i], b[i]) for i in range(3))
    return s, np.meshgrid(*[(np.arange(a[i], b[i]) * V + LO[i]).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)


def smin(a, b, k):
    h = np.clip(k - np.abs(a - b), 0, None) / k
    return np.minimum(a, b) - h * h * k * .25


def cone(a, b, ra, rb, k=.03, at=None):
    """A round cone from a to b."""
    a, b = A(*a), A(*b); m = max(ra, rb) + k + .03
    s, (x, y, z) = window(np.minimum(a, b) - m, np.maximum(a, b) + m) if at is None else (None, at)
    d = b - a; l = d @ d
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / l, 0, 1)
    q = np.sqrt((x - a[0] - d[0] * t) ** 2 + (y - a[1] - d[1] * t) ** 2 + (z - a[2] - d[2] * t) ** 2) - (ra + (rb - ra) * t)
    if at is not None: return q
    F[s] = smin(F[s], q.astype(np.float32), k)


def egg_at(c, r, x, y, z):
    k = np.sqrt(((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2)
    g = np.sqrt(((x - c[0]) / r[0] ** 2) ** 2 + ((y - c[1]) / r[1] ** 2) ** 2 + ((z - c[2]) / r[2] ** 2) ** 2)
    return k * (k - 1) / np.maximum(g, 1e-4)


def egg(c, r, k=.04, cut=False):
    c, r = A(*c), A(*r)
    s, (x, y, z) = window(c - r - k - .03, c + r + k + .03)
    q = egg_at(c, r, x, y, z).astype(np.float32)
    F[s] = -smin(-F[s], q, k) if cut else smin(F[s], q, k)


# --- The body: starved, long in the arm ----------------------------------------------------------------------------------
egg((0, .79, 0), (.125, .085, .095))
cone((0, .8, 0), (0, 1.02, -.01), .092, .082, .05)
egg((0, 1.12, -.012), (.16, .155, .118), .05)
cone((-.17, 1.215, -.01), (.17, 1.215, -.01), .052, .052, .04)
cone((0, 1.22, -.01), (0, 1.38, .02), .056, .05, .03)
for s in (-1, 1):
    for i in range(5):  # Ribs that show.
        y = 1.03 + i * .035
        cone((s * .03, y + .012, .108), (s * .15, y, .03), .011, .009, .016)
    cone((s * .02, 1.235, .085), (s * .18, 1.235, .03), .014, .016, .02)  # Collar bone.
    egg((s * .19, 1.215, -.005), (.062, .066, .06), .03)
    cone((s * .19, 1.21, 0), (s * .53, 1.2, -.01), .05, .032)
    egg((s * .35, 1.215, .012), (.1, .036, .036), .025)
    egg((s * .53, 1.2, -.018), (.04, .036, .038), .02)
    cone((s * .53, 1.2, -.01), (s * .86, 1.2, 0), .037, .024)
    egg((s * .64, 1.2, .004), (.1, .044, .04), .03)
    for z in (-.014, .012): cone((s * .7, 1.222, z), (s * .9, 1.217, z * 1.6), .008, .006, .012)  # Tendons.
    egg((s * .91, 1.2, 0), (.062, .026, .052), .025)
    egg((s * .105, .77, 0), (.075, .08, .08), .04)
    cone((s * .105, .76, 0), (s * .115, .43, .01), .07, .042)
    egg((s * .115, .43, .022), (.045, .05, .042), .02)
    cone((s * .115, .43, .01), (s * .12, .1, -.01), .044, .03)
    egg((s * .118, .32, -.02), (.044, .09, .044), .03)
    egg((s * .125, .055, .05), (.058, .052, .125), .03)  # Shoes.
    egg((s * .125, .07, .11), (.058, .05, .06), .03)
FINGERS = [('f_index', .043), ('f_middle', .015), ('f_ring', -.014), ('f_pinky', -.041)]
LEN = {'f_index': .058, 'f_middle': .064, 'f_ring': .06, 'f_pinky': .048}
tips = {}
for s, S in ((1, 'L'), (-1, 'R')):
    for f, z in FINGERS:
        l = LEN[f]; p = [A(s * (.945 + l * i), 1.2, z * (1 + .16 * i)) for i in range(4)]
        for i in range(3):
            cone(p[i], p[i + 1], .0155 - .0022 * i, .0135 - .0022 * i, .01); egg(p[i + 1], (.0165 - .002 * i,) * 3, .008)
        tips[(f, S)] = p
    p = [A(s * .875, 1.195, .045), A(s * .925, 1.19, .088), A(s * .97, 1.187, .118), A(s * 1.012, 1.186, .138)]
    for i in range(3): cone(p[i], p[i + 1], .019 - .003 * i, .016 - .003 * i, .012)
    tips[('thumb', S)] = p


# --- The head ------------------------------------------------------------------------------------------------------------
def skull(x, y, z):
    d = egg_at((0, 1.57, -.005), (.2, .215, .2), x, y, z)
    d = smin(d, egg_at((0, 1.425, .045), (.152, .105, .142), x, y, z), .06)
    for s in (-1, 1):
        d = smin(d, egg_at((s * .115, 1.49, .12), (.055, .045, .055), x, y, z), .04)  # Cheeks pushed up by the grin.
        d = smin(d, cone((s * .025, 1.6, .195), (s * .14, 1.655, .125), .022, .022, at=(x, y, z)), .03)  # Brows, angry.
    return d


grin = lambda x: 1.41 + 2.6 * x * x
gape = lambda x: .056 * np.sqrt(np.clip(1 - (x / .158) ** 2, 0, 1))
s, (x, y, z) = window(A(-.4, 1.2, -.3), A(.4, 1.9, .4))
q = skull(x, y, z)
for e in (-1, 1): q = -smin(-q, egg_at((e * .083, 1.572, .205), (.056, .042, .062), x, y, z), .02) if False else np.maximum(q, -egg_at((e * .083, 1.572, .205), (.058, .046, .066), x, y, z))
q = np.maximum(q, -np.maximum.reduce(np.broadcast_arrays(np.abs(y - grin(x)) - gape(x), .055 - z)))  # Ear to ear.
for e in (-1, 1): q = np.maximum(q, -cone((e * .018, 1.497, .3), (e * .014, 1.52, .16), .011, .011, at=(x, y, z)))  # What is left of the nose.
q = smin(q, cone((0, 1.375, .06), (.01, 1.385, .15), .04, .034, at=(x, y, z)), .012)  # Tongue.
q = smin(q, cone((.01, 1.385, .15), (.03, 1.31, .235), .032, .02, at=(x, y, z)), .012)
q = smin(q, cone((.03, 1.31, .235), (.028, 1.225, .235), .019, .007, at=(x, y, z)), .01)
for e in (-1, 1): q = smin(q, cone((e * .19, 1.53, -.01), (e * .275, 1.64, -.05), .034, .004, at=(x, y, z)), .02)  # Ears.
F[s] = smin(F[s], q.astype(np.float32), .03)
# The cap: a shell over the top.
q = np.maximum(egg_at((0, 1.585, -.012), (.222, .232, .222), x, y, z), -(y - 1.672 + (z) * .16))
F[s] = np.minimum(F[s], q)

grid = openvdb.FloatGrid(1.0); grid.copyFromArray(F); grid.transform = openvdb.createLinearTransform(V)
pts, tris, quads = grid.convertToPolygons(0.0, 0.0)
P = pts.astype(float) + LO
faces = [tuple(q) for q in quads.tolist()] + [tuple(t) for t in tris.tolist()]
top = max(faces, key=lambda f: P[f[0], 1]); a, b, c = (P[i] for i in top[:3])
if np.cross(b - a, c - a)[1] < 0: faces = [f[::-1] for f in faces]  # The highest one has to look up.
print('SKIN', len(P), 'points', len(faces), 'faces')


# --- What is what --------------------------------------------------------------------------------------------------------
def rnd(i, j, k): 
    v = np.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453
    return v - np.floor(v)


def noise(p):
    i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f); o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                o = o + rnd(i[:, 0] + a, i[:, 1] + b, i[:, 2] + c) * (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if c else 1 - f[:, 2])
    return o


step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
X, Y, Z = P.T; ax = np.abs(X)
n1, n2 = noise(P * 14 + 3), noise(P * 37 + 9)
rag = (n1 - .5) * .1 + (n2 - .5) * .03
body = (Y < 1.3) & (ax < .4)
holes = step(.70, .74, noise(P * 11 + 50) * .75 + n2 * .25)
shirt = step(-.004, .004, Y - (.86 + rag * 1.6)) * step(.004, -.004, Y - (1.262 + .12 * np.clip(ax - .06, 0, .1))) * step(.004, -.004, ax - (.31 + rag)) * (1 - holes)
shorts = step(.004, -.004, Y - .865) * step(-.004, .004, Y - (.5 + rag * 1.8)) * step(.004, -.004, ax - .3) * (1 - step(.76, .8, noise(P * 12 + 80)))
shorts = shorts * (1 - shirt)
capd = egg_at((0, 1.585, -.012), (.222, .232, .222), X, Y, Z)
red = ((capd > -.007) & (Y - 1.672 + Z * .16 > -.004) & (ax < .24)) * 1.0
red = np.maximum(red, step(.115, .108, Y + rag * .5) * (Y < .2))
sk = skull(X, Y, Z)
flesh = ((sk < -.007) & (Y > 1.32) & (Y < 1.53) & (Z > .03) & (ax < .165) | (np.abs(X - .02) < .06) & (Z > .16) & (Y > 1.2) & (Y < 1.41) & (sk > .004) & (Y < grin(X) + .02) & (Z > .19)) * 1.0
socket = (sk < -.006) & (Y > 1.52) & (Y < 1.63) & (Z > .1)
flesh[socket] = .5  # Sockets: black, not glowing.
col = np.stack([shirt, shorts, red, flesh], 1)

# Cloth lies on the skin, and skin is not smooth.
me = bpy.data.meshes.new('demon'); B = lambda p: np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1)
me.from_pydata(B(P).tolist(), [], faces); me.update()
nr = np.zeros(len(P) * 3); me.vertices.foreach_get('normal', nr); nr = nr.reshape(-1, 3); nr = np.stack([nr[:, 0], nr[:, 2], -nr[:, 1]], 1)
sinew = 1 - np.abs(noise(P * np.array([9, 34, 34]) if False else np.where((ax > .3)[:, None], P * [9, 46, 46], P * [40, 13, 40])) - .5) * 2
bare = np.clip(1 - shirt - shorts - red - flesh, 0, 1)
fold = np.sin((Y * 60 + n1 * 9) + ax * 18) * .0035
Q = P + nr * ((shirt * .011 + shorts * .013 + (shirt + shorts) * fold) + bare * ((sinew - .6) * .012 + (n2 - .5) * .006))[:, None]
me.vertices.foreach_set('co', B(Q).ravel()); me.update()


# --- Bones ---------------------------------------------------------------------------------------------------------------
BONES = {'root': ((0, 0, 0), (0, .1, 0), None), 'hips': ((0, .79, 0), (0, .87, 0), 'root'), 'spine.001': ((0, .87, 0), (0, .98, 0), 'hips'), 'spine.002': ((0, .98, 0), (0, 1.09, -.01), 'spine.001'),
    'spine.003': ((0, 1.09, -.01), (0, 1.26, -.01), 'spine.002'), 'neck': ((0, 1.26, -.01), (0, 1.38, .01), 'spine.003'), 'head': ((0, 1.38, .01), (0, 1.78, 0), 'neck'),
    'jaw': ((0, 1.46, -.03), (0, 1.38, .15), 'head'), 'propeller': ((0, 1.8, -.01), (0, 1.94, -.01), 'head')}
for s, S in ((1, 'L'), (-1, 'R')):
    BONES['shoulder.' + S] = ((s * .03, 1.225, -.01), (s * .19, 1.21, 0), 'spine.003')
    BONES['upper_arm.' + S] = ((s * .19, 1.21, 0), (s * .53, 1.2, -.01), 'shoulder.' + S)
    BONES['forearm.' + S] = ((s * .53, 1.2, -.01), (s * .86, 1.2, 0), 'upper_arm.' + S)
    BONES['hand.' + S] = ((s * .86, 1.2, 0), (s * .945, 1.2, 0), 'forearm.' + S)
    BONES['thigh.' + S] = ((s * .105, .77, 0), (s * .115, .43, .01), 'hips')
    BONES['shin.' + S] = ((s * .115, .43, .01), (s * .12, .1, -.01), 'thigh.' + S)
    BONES['foot.' + S] = ((s * .12, .1, -.01), (s * .125, .03, .12), 'shin.' + S)
    for f in ('f_index', 'f_middle', 'f_ring', 'f_pinky', 'thumb'):
        p = tips[(f, S)]
        for i in range(3): BONES['%s.0%d.%s' % (f, i + 1, S)] = (tuple(p[i]), tuple(p[i + 1]), 'hand.' + S if i == 0 else '%s.0%d.%s' % (f, i, S))
names = [b for b in BONES if b not in ('root', 'jaw', 'propeller')]
D = np.empty((len(P), len(names)))
for j, b in enumerate(names):
    a, c = A(*BONES[b][0]), A(*BONES[b][1]); d = c - a; t = np.clip((P - a) @ d / (d @ d), 0, 1)
    D[:, j] = np.linalg.norm(P - a - t[:, None] * d, axis=1)
    if b.startswith(('f_', 'thumb', 'hand')): D[ax < .8, j] = 9
    if b.endswith('.L'): D[X < -.004, j] = 9
    if b.endswith('.R'): D[X > .004, j] = 9
soft = np.where(ax > .87, .005, np.where(ax > .3, .014, .022))[:, None]
W = np.exp(-(D - D.min(1, keepdims=True)) / soft)
hd = names.index('head'); W[Y > 1.36] = 0; W[Y > 1.36, hd] = 1
nk = (Y > 1.26) & (Y <= 1.36) & (ax < .3); W[nk] = 0; t = (Y[nk] - 1.26) / .1; W[nk, names.index('neck')] = 1 - t; W[nk, hd] = t
W[(Y > 1.30) & ((Z > .1) | (sk < .012)) & (ax < .3)] = np.eye(len(names))[hd]
W[W < .04] = 0; W /= W.sum(1, keepdims=True)
jaw = step(.012, -.012, Y - grin(np.clip(X, -.17, .17))) * step(-.06, .03, Z) * (((sk < .02) & (Y > 1.28)) | (flesh > .9) & (Z > .16))
W *= (1 - jaw)[:, None]
names.append('jaw'); W = np.concatenate([W, jaw[:, None]], 1)


# --- Hard parts: cones with a bend ----------------------------------------------------------------------------------------
class Part:
    def __init__(self): self.p, self.f, self.b = [], [], []
    def horn(self, a, way, long, r, bone, bend=(0, 0, 0), sides=8, rows=5, rings=0., flat=1.):
        a, way, bend = A(*a), A(*way), A(*bend); way = way / np.linalg.norm(way); base = len(self.p)
        side = np.cross(way, [0, 0, 1] if abs(way[2]) < .9 else [1, 0, 0]); side /= np.linalg.norm(side); other = np.cross(way, side)
        for i in range(rows + 1):
            t = i / rows; c = a + way * long * t + bend * t * t; rr = r * (1 - t) ** .8 * (1 + rings * (i % 2)) + .0002
            for k in range(sides):
                w = 2 * math.pi * k / sides; self.p.append(c + (side * math.cos(w) + other * math.sin(w) * flat) * rr); self.b.append(bone)
        for i in range(rows):
            for k in range(sides):
                q = [base + i * sides + k, base + i * sides + (k + 1) % sides, base + (i + 1) * sides + (k + 1) % sides, base + (i + 1) * sides + k]; self.f.append(tuple(q))
    def ball(self, c, r, bone, n=14):
        base = len(self.p); c = A(*c)
        for i in range(n + 1):
            for k in range(n * 2):
                u, v = math.pi * i / n, math.pi * k / n; self.p.append(c + A(math.sin(u) * math.cos(v), math.cos(u), math.sin(u) * math.sin(v)) * r); self.b.append(bone)
        for i in range(n):
            for k in range(n * 2): self.f.append((base + i * n * 2 + k, base + i * n * 2 + (k + 1) % (n * 2), base + (i + 1) * n * 2 + (k + 1) % (n * 2), base + (i + 1) * n * 2 + k))
    def slab(self, c, s, bone, twist):
        base = len(self.p); c = A(*c); cs, sn = math.cos(twist), math.sin(twist)
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1): yy, zz = y * s[1], z * s[2]; self.p.append(c + A(x * s[0], yy * cs - zz * sn, yy * sn + zz * cs)); self.b.append(bone)
        for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): self.f.append(tuple(base + i for i in q))


def front(x, y):
    zz = np.linspace(.4, -.05, 400); d = skull(np.full(400, x), np.full(400, y), zz); return zz[np.argmax(d < 0)]


bone, eyes, hair, wood = Part(), Part(), Part(), Part()
for row, (up, who) in enumerate(((1, 'head'), (-1, 'jaw'))):
    n = 15
    for i in range(n):
        x = -.142 + .284 * i / (n - 1) + R.uniform(-.004, .004); g = float(gape(A(x))[0]); y = grin(x) + up * (g + .008)
        bone.horn((x, y, front(x, y) - .016), (R.uniform(-.12, .12), -up, .1), (.034 + .8 * g) * R.uniform(.7, 1.15), .0115, who, bend=(0, 0, -.008))
for i in range(11):  # A second row further in.
    x = -.11 + .022 * i; g = float(gape(A(x))[0]); bone.horn((x, grin(x) + g + .004, front(x, grin(x)) - .05), (0, -1, .15), .03, .009, 'head'); bone.horn((x + .01, grin(x) - g - .004, front(x, grin(x)) - .05), (0, 1, .15), .03, .009, 'jaw')
for s, S in ((1, 'L'), (-1, 'R')):
    bone.horn((s * .115, 1.72, .05), (s * .75, .72, .12), .30, .044, 'head', bend=(s * -.02, .2, .1), sides=14, rows=22, rings=.09)
    bone.horn((s * .16, 1.67, .1), (s * .9, .35, .5), .08, .018, 'head', bend=(0, .04, 0), rows=8)
    for f in ('f_index', 'f_middle', 'f_ring', 'f_pinky', 'thumb'):
        p = tips[(f, S)]; w = p[3] - p[2]; bone.horn(p[3] - w * .25, w, .085 if f != 'thumb' else .07, .0125, '%s.03.%s' % (f, S), bend=(s * .0, -.03, 0), rows=8)
    for i in range(3): bone.horn((s * (.095 + i * .03), .035, .155), (s * (i - 1) * .2, -.05, 1), .075, .014, 'foot.' + S, bend=(0, -.02, 0), rows=6)
    for i in range(3): bone.horn((s * (.2 + .05 * i), 1.255 - .01 * i, -.02), (s * .4, 1, -.5), .09 - .02 * i, .016, 'upper_arm.' + S if i else 'shoulder.' + S, rows=6)
    bone.horn((s * .53, 1.2, -.045), (s * -.3, .1, -1), .1, .016, 'upper_arm.' + S, rows=6)
    eyes.ball((s * .083, 1.572, .150), .027, 'head')
for i in range(9):
    y = 1.29 - i * .055; bone.horn((0, y, -.105 - .02 * math.sin(i / 8 * math.pi)), (0, .35, -1), .13 * (1 - .07 * i), .02, 'spine.003' if y > 1.09 else 'spine.002' if y > .98 else 'spine.001' if y > .87 else 'hips', bend=(0, .05, 0), rows=7)
for i in range(70):  # Greasy hair from under the cap.
    w = R.uniform(math.radians(70), math.radians(290)); y = R.uniform(1.6, 1.68)
    a = A(math.sin(w) * .198, y, math.cos(w) * .198 - .012); out = A(math.sin(w), 0, math.cos(w))
    hair.horn(a, out * .5 + A(R.uniform(-.2, .2), -1, R.uniform(-.2, .2)), R.uniform(.1, .24), .02, 'head', bend=out * R.uniform(-.02, .05), sides=5, rows=4, flat=.5)
wood.horn((0, 1.8, -.012), (0, 1, 0), .001, .02, 'head'); wood.slab((0, 1.86, -.012), (.008, .07, .008), 'head', 0)
wood.slab((.095, 1.925, -.012), (.095, .006, .03), 'propeller', .4); wood.slab((-.085, 1.925, -.012), (.085, .006, .03), 'propeller', -.4)

# --- Put together ----------------------------------------------------------------------------------------------------------
arm = bpy.data.armatures.new('demon_rig'); rig = bpy.data.objects.new('demon_rig', arm); bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for b, (h, t, up) in BONES.items():
    e = arm.edit_bones.new('DEF-' + b if b != 'root' else b); e.head = (h[0], -h[2], h[1]); e.tail = (t[0], -t[2], t[1]); e.use_deform = b != 'root'
    if up: e.parent = arm.edit_bones['DEF-' + up if up != 'root' else up]
bpy.ops.object.mode_set(mode='OBJECT')


def finish(me, name, rest, color, weights):
    me.materials.append(bpy.data.materials.new(name)); me.shade_smooth()
    li = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', li)
    for n, uv in (('UVMap', rest[:, :2]), ('UV2', np.stack([rest[:, 2], rest[:, 1]], 1))): me.uv_layers.new(name=n).data.foreach_set('uv', uv[li].ravel())
    me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', color.ravel())
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    for b, w in weights.items():
        g = o.vertex_groups.new(name='DEF-' + b)
        for v in np.nonzero(w > .003)[0]: g.add([int(v)], float(w[v]), 'REPLACE')
    o.modifiers.new('rig', 'ARMATURE').object = rig; o.parent = rig
    return o


finish(me, 'demon_skin', P, col, {b: W[:, j] for j, b in enumerate(names)})
for part, name in ((bone, 'demon_bone'), (eyes, 'demon_eyes'), (hair, 'demon_hair'), (wood, 'demon_wood')):
    m = bpy.data.meshes.new(name); p = np.array(part.p); m.from_pydata(B(p).tolist(), [], part.f); m.validate(); m.update()
    import bmesh
    bm = bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(m); bm.free()
    finish(m, name, p, np.zeros((len(p), 4)), {b: np.array([1. if q == b else 0. for q in part.b]) for b in set(part.b)})
for o in bpy.data.objects:
    if o.type in ('CAMERA', 'LIGHT') or o.name == 'Cube': bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=False, export_vertex_color='ACTIVE', export_yup=True, export_tangents=False, export_def_bones=False)
print('DONE', OUT)
