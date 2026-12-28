"""Koyo Nishi Park (Rokko Island, Kobe) from public data, for src/maps/koyo_nishi_park.gd. One metre is one metre; x east, z south, 0/0 is 34.6877704 N 135.2662048 E.
  blender -b --factory-startup -P fit_koyo_nishi_park.py -- <folder with the downloads> <game>/assets/maps/koyo_nishi_park [debug.png]
The folder holds (README.md says from where): gsi_X_Y.jpg (aerial photo, zoom 18), dem_Y.txt (heights, zoom 15), osm.json (OpenStreetMap).
Out: ground.png (red bare earth, green gravel path, blue paving, alpha: 255 minus asphalt), park.json (heights, outline, trees, shrubs, paths, buildings).
The aerial photo itself doesn't go into the game: it only says what is where."""
import bpy, sys, json, math, random
import numpy as np

args = sys.argv[sys.argv.index('--') + 1:]
src, out = args[0], args[1]
LA, LO = 34.6877704, 135.2662048
MX = 111320 * math.cos(math.radians(LA))
MZ = 110940
rnd = random.Random(8)

def xy(p): return ((p['lon'] - LO) * MX, -(p['lat'] - LA) * MZ)
def tile(lat, lon, z):
    n = 2 ** z * 256
    return (lon + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
def load(p):
    i = bpy.data.images.load(p); w, h = i.size
    return np.array(i.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, :3].copy()

# --- Heights ---------------------------------------------------------------------------------------------------------
rows = []
for y in (13013, 13014):
    for l in open(f'{src}/dem_{y}.txt').read().strip().split('\n'):
        rows.append([float(v) if v != 'e' else np.nan for v in l.split(',')])
dem = np.array(rows)
dem = np.where(np.isnan(dem), 4.6, dem)
px, py = tile(LA, LO, 15); px -= 28696 * 256; py -= 13013 * 256
DM = 156543.034 * math.cos(math.radians(LA)) / 2 ** 15
BASE = 6.8  # The field, above the sea.
def high(x, z):
    u, v = px + x / DM - .5, py + z / DM - .5
    i, j = int(math.floor(u)), int(math.floor(v)); a, b = u - i, v - j
    return float((dem[j, i] * (1 - a) + dem[j, i + 1] * a) * (1 - b) + (dem[j + 1, i] * (1 - a) + dem[j + 1, i + 1] * a) * b) - BASE
STEP = 2.0; X0, Z0, X1, Z1 = -220, -210, 230, 216
NX, NZ = int((X1 - X0) / STEP) + 1, int((Z1 - Z0) / STEP) + 1

# --- What the map says -----------------------------------------------------------------------------------------------
osm = json.load(open(f'{src}/osm.json', encoding='utf-8'))['elements']
ways = {e['id']: (e.get('tags') or {}, [xy(p) for p in e['geometry'] if p]) for e in osm if e['type'] == 'way'}
outline = ways[870278776][1][:-1]
def inside(p, poly):
    r = False
    for i in range(len(poly)):
        (a, b), (c, d) = poly[i], poly[i - 1]
        if (b > p[1]) != (d > p[1]) and p[0] < (c - a) * (p[1] - b) / (d - b) + a: r = not r
    return r
def seg(p, a, b):
    d = (b[0] - a[0], b[1] - a[1]); l = d[0] ** 2 + d[1] ** 2
    t = max(0, min(1, ((p[0] - a[0]) * d[0] + (p[1] - a[1]) * d[1]) / l)) if l else 0
    return math.hypot(p[0] - a[0] - d[0] * t, p[1] - a[1] - d[1] * t)
def edge(p, poly): return min(seg(p, poly[i], poly[i - 1]) for i in range(len(poly)))
near = lambda l: any(abs(x) < 130 and abs(z) < 90 for x, z in l)
paths = [l for t, l in ways.values() if t.get('highway') == 'footway' and 'footway' not in t and near(l)]
MAIN = [i for i, (t, l) in ways.items() if i in (242820393, 242820394, 242820467, 242820466)]
roads = [(l, 12.5 if t.get('name') == '向洋中央通り' else 7.0) for t, l in ways.values() if t.get('highway') == 'tertiary']
service = [(l, 5.5) for t, l in ways.values() if t.get('highway') in ('service', 'residential', 'unclassified', 'living_street')]
walks = [(l, 3.5) for t, l in ways.values() if t.get('footway') == 'sidewalk' or t.get('name') == '向洋１０号線']

# --- The ground picture ----------------------------------------------------------------------------------------------
Q = 0.25; GX0, GZ0, GX1, GZ1 = -200, -190, 210, 200
W, H = int((GX1 - GX0) / Q), int((GZ1 - GZ0) / Q)
gx = GX0 + (np.arange(W) + .5) * Q; gz = GZ0 + (np.arange(H) + .5) * Q
PX, PZ = np.meshgrid(gx, gz)
def stroke(line, wide, soft=.5):
    m = np.zeros((H, W), np.float32)
    for a, b in zip(line, line[1:]):
        x0, x1 = min(a[0], b[0]) - wide - 1, max(a[0], b[0]) + wide + 1; z0, z1 = min(a[1], b[1]) - wide - 1, max(a[1], b[1]) + wide + 1
        i0, i1 = max(0, int((x0 - GX0) / Q)), min(W, int((x1 - GX0) / Q)); k0, k1 = max(0, int((z0 - GZ0) / Q)), min(H, int((z1 - GZ0) / Q))
        if i1 <= i0 or k1 <= k0: continue
        X, Z = PX[k0:k1, i0:i1], PZ[k0:k1, i0:i1]
        dx, dz = b[0] - a[0], b[1] - a[1]; l = dx * dx + dz * dz or 1
        t = np.clip(((X - a[0]) * dx + (Z - a[1]) * dz) / l, 0, 1)
        d = np.hypot(X - a[0] - dx * t, Z - a[1] - dz * t)
        m[k0:k1, i0:i1] = np.maximum(m[k0:k1, i0:i1], np.clip((wide / 2 - d) / soft + .5, 0, 1))
    return m
def fill(poly):
    r = np.zeros((H, W), bool)
    for i in range(len(poly)):
        (a, b), (c, d) = poly[i], poly[i - 1]
        if b == d: continue
        r ^= ((b > PZ) != (d > PZ)) & (PX < (c - a) * (PZ - b) / (d - b) + a)
    return r.astype(np.float32)
def blur(a, n):
    k = np.ones(2 * n + 1) / (2 * n + 1)
    a = np.apply_along_axis(lambda r: np.convolve(np.pad(r, n, 'edge'), k, 'valid'), 1, a)
    return np.apply_along_axis(lambda r: np.convolve(np.pad(r, n, 'edge'), k, 'valid'), 0, a).astype(np.float32)

photo = np.concatenate([np.concatenate([load(f'{src}/gsi_{x}_{y}.jpg') for x in range(229568, 229572)], 1) for y in range(104110, 104113)], 0)
ox, oy = tile(LA, LO, 18); ox -= 229568 * 256; oy -= 104110 * 256
PM = 156543.034 * math.cos(math.radians(LA)) / 2 ** 18
U = np.clip(ox + PX / PM - .5, 0, photo.shape[1] - 2); V = np.clip(oy + PZ / PM - .5, 0, photo.shape[0] - 2)
i, j = U.astype(int), V.astype(int); a, b = (U - i)[..., None], (V - j)[..., None]
pic = (photo[j, i] * (1 - a) + photo[j, i + 1] * a) * (1 - b) + (photo[j + 1, i] * (1 - a) + photo[j + 1, i + 1] * a) * b
R, G, B = pic[..., 0], pic[..., 1], pic[..., 2]
light = pic.mean(2)
park = fill(outline)
earth = np.clip((light - .47) / .22, 0, 1) * np.clip((R - G + .0) / .04, 0, 1)
earth = blur(earth.astype(np.float32), 3) * park
gravel = np.zeros((H, W), np.float32)
for l in paths: gravel = np.maximum(gravel, stroke(l, 2.6 if l not in [ways[i][1] for i in MAIN] else 3.4, .8))
gravel *= np.clip(park + (blur(park, 8) > .02), 0, 1)
tar = np.zeros((H, W), np.float32)
for l, w in roads + service: tar = np.maximum(tar, stroke(l, w, .3))
pave = np.zeros((H, W), np.float32)
for l, w in walks: pave = np.maximum(pave, stroke(l, w, .3))
T = math.radians(-7.5)  # The whole island is turned by this.
def rect(cx, cz, w, h):
    return [(cx + x * math.cos(T) - z * math.sin(T), cz + x * math.sin(T) + z * math.cos(T)) for x, z in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
places = {'pergola': [71.8, -37.6, 21, 8], 'court': [69.8, -47.0, 15, 10.5], 'plaza': [79.5, 40.0, 18, 18], 'gazebo_yard': [-45, 57.5, 13, 11]}
# Level ground where something is built on it, with a slope of 3 m round it.
PADS = {'yard': [71, -42.0, 23, 20], 'plaza': places['plaza'], 'gazebo_yard': places['gazebo_yard']}
level = {k: round(float(np.median([high(c[0] + a * c[2] * .4, c[1] + b * c[3] * .4) for a in (-1, -.5, 0, .5, 1) for b in (-1, -.5, 0, .5, 1)])), 2) for k, c in PADS.items()}
def ground(x, z):
    y = high(x, z)
    for k, c in PADS.items():
        dx, dz = x - c[0], z - c[1]; u, v = dx * math.cos(T) + dz * math.sin(T), -dx * math.sin(T) + dz * math.cos(T)
        d = max(abs(u) - c[2] / 2 - 1.5, abs(v) - c[3] / 2 - 1.5, 0) / 4
        t = max(0, 1 - d); y += (level[k] - y) * t * t * (3 - 2 * t)
    return y
heights = [round(ground(X0 + i * STEP, Z0 + k * STEP), 2) for k in range(NZ) for i in range(NX)]
for k in ('pergola', 'plaza', 'gazebo_yard'): pave = np.maximum(pave, fill(rect(*places[k])))
earth = np.maximum(earth, fill(rect(*places['court'])) * .85)
school = fill(ways[871599467][1])
earth = np.maximum(earth, school * np.clip((light - .5) / .1, 0, 1))
# Round the park: what is neither road nor lawn is paved.
outer = (1 - park) * (1 - np.clip((G - R) / .03, 0, 1)) * (1 - school)
pave = np.maximum(pave, blur(outer.astype(np.float32), 4) * .9)
pave *= 1 - np.minimum(tar, 1)
gravel *= 1 - pave
img = np.stack([earth, gravel, pave, 1 - tar], 2)
im = bpy.data.images.new('g', W, H, alpha=True); im.colorspace_settings.name = 'Non-Color'; im.alpha_mode = 'CHANNEL_PACKED'
im.pixels = np.clip(img, 0, 1).astype(np.float32)[::-1].ravel(); im.filepath_raw = out + '/ground.png'; im.file_format = 'PNG'; im.save()

# --- Trees: where the photo is dark and green ------------------------------------------------------------------------
green = ((light < .47) & (G >= R - .005) & (G > B - .03)).astype(np.float32)
crown = blur(green, 7)
wide = blur(green, 14)
keep_off = blur(np.maximum.reduce([gravel > .5, pave > .5, tar > .5]).astype(np.float32), 2)
at = lambda m, x, z: float(m[min(H - 1, max(0, int((z - GZ0) / Q))), min(W - 1, max(0, int((x - GX0) / Q)))])
shelters = []
for i, (t, l) in ways.items():
    if 'building' in t and i != 870265327:
        x, z = np.mean(l[:-1], 0)
        if inside((x, z), outline) and math.dist(l[0], l[2]) < 8:
            shelters.append([round(float(x), 1), round(float(z), 1), round(math.dist(l[0], l[1]), 1), round(math.dist(l[1], l[2]), 1), round(-math.degrees(math.atan2(l[1][1] - l[0][1], l[1][0] - l[0][0])), 1)])
blocks = [l for t, l in ways.values() if 'building' in t]
HEDGE = [(-42, 31), (-37, 26.5), (-30, 25), (-20, 29), (-22, 36), (-27, 44.5), (-34.5, 49), (-38, 41)]
FIELD = [(2, -46), (26, -47), (46, -44), (49, -32), (54, -20), (56, -6), (50, 2), (42, 4), (33, -10), (20, -17), (8, -13), (0, -20), (-4, -36)]
def clear(x, z):
    for k in ('pergola', 'plaza', 'gazebo_yard', 'court'):
        c = places[k]
        if inside((x, z), rect(c[0], c[1], c[2] + 2, c[3] + 2)): return False
    if any(math.hypot(x - s[0], z - s[1]) < max(s[2], s[3]) * .5 + 1.8 for s in shelters): return False
    return math.hypot(x + 14, z + 43) > 3.5 and math.hypot(x - 60, z + 35.5) > 5 and not inside((x, z), HEDGE) and not inside((x, z), FIELD)
trees = []
cand = [(rnd.uniform(-195, 205), rnd.uniform(-185, 195)) for _ in range(42000)]
cand.sort(key=lambda p: -at(crown, *p) - .3 * at(wide, *p))
buckets = {}
for x, z in cand:
    c = at(crown, x, z); mine = inside((x, z), outline)
    if c < (.5 if mine else .62): break_out = True; continue
    if at(keep_off, x, z) > (.05 if mine else .3) or not clear(x, z): continue
    if not mine and any(inside((x, z), b) or edge((x, z), b) < 2.5 for b in blocks if abs(b[0][0] - x) < 70 and abs(b[0][1] - z) < 90): continue
    gap = 5.4 if mine else 7.5
    k = (int(x // 8), int(z // 8))
    if any(math.hypot(x - q[0], z - q[1]) < gap for i in (-1, 0, 1) for j in (-1, 0, 1) for q in buckets.get((k[0] + i, k[1] + j), [])): continue
    tone = pic[min(H - 1, int((z - GZ0) / Q)), min(W - 1, int((x - GX0) / Q))]
    warm = float(np.clip((tone[0] - tone[1] + .02) / .06, 0, 1))
    t = [round(x, 1), round(z, 1), round(6.2 + 3.2 * at(wide, x, z) + rnd.uniform(-.8, 1.0), 1), round(warm, 2), 1 if mine else 0]
    trees.append(t); buckets.setdefault(k, []).append(t)

# --- Shrubs: the round thicket, and along the paths where there is green -----------------------------------------------
shrubs = []
def shrub(x, z, r):
    if at(gravel, x, z) < .1 and at(pave, x, z) < .4 and all(math.hypot(x - s[0], z - s[1]) > (r + s[2]) * .62 for s in shrubs): shrubs.append([round(x, 1), round(z, 1), round(r, 2)])
INNER = ways[242820392][1]
for _ in range(900):
    x, z = rnd.uniform(-43, -19), rnd.uniform(24, 50)
    if inside((x, z), HEDGE) and min(seg((x, z), a, b) for a, b in zip(INNER, INNER[1:])) > 2.2: shrub(x, z, rnd.uniform(.9, 1.5))
for l in paths:
    for a, b in zip(l, l[1:]):
        n = int(math.dist(a, b) / 1.1) + 1
        for k in range(n):
            for s in (-1, 1):
                t = (k + rnd.random()) / n; d = rnd.uniform(2.6, 4.2) * s; L = math.dist(a, b) or 1
                x, z = a[0] + (b[0] - a[0]) * t - (b[1] - a[1]) / L * d, a[1] + (b[1] - a[1]) * t + (b[0] - a[0]) / L * d
                if inside((x, z), outline) and at(crown, x, z) > .45 and clear(x, z) and rnd.random() < .6: shrub(x, z, rnd.uniform(.6, 1.15))
for i in range(len(outline)): # A belt along the streets.
    a, b = outline[i - 1], outline[i]; n = int(math.dist(a, b) / 1.6) + 1; L = math.dist(a, b) or 1
    for k in range(n):
        t = (k + rnd.random()) / n; d = rnd.uniform(1.5, 4.5)
        for s in (-1, 1):
            x, z = a[0] + (b[0] - a[0]) * t - (b[1] - a[1]) / L * d * s, a[1] + (b[1] - a[1]) * t + (b[0] - a[0]) / L * d * s
            if inside((x, z), outline) and at(crown, x, z) > .3 and clear(x, z): shrub(x, z, rnd.uniform(.7, 1.2))

# --- Buildings ---------------------------------------------------------------------------------------------------------
buildings = []
FLOORS = {98883266: 4, 98883216: 2, 98883267: 14, 98883236: 14, 98883204: 14, 871581926: 6, 871581927: 6, 867721877: 2, 98883227: 13, 864958248: 14, 98883193: 3}
for i, (t, l) in ways.items():
    if 'building' not in t or i == 870265327 or t['building'] == 'roof' and i != 98883193: continue
    x, z = np.mean(l[:-1], 0)
    if inside((x, z), outline): continue
    if not (-215 < x < 225 and -205 < z < 210): continue
    kind = 'house' if t['building'] == 'detached' else 'mart' if i == 98623997 else 'school' if t['building'] in ('school', 'kindergarten') else 'low' if t['building'] in ('garages', 'retail', 'roof') else 'flats'
    n = FLOORS.get(i, int(t.get('building:levels', 0)) or {'house': 2, 'school': 3, 'low': 2, 'flats': 8 if len(l) > 6 else 2}.get(kind, 3))
    pts = [[round(p[0], 1), round(p[1], 1)] for p in l[:-1]]
    area = sum(pts[k - 1][0] * pts[k][1] - pts[k][0] * pts[k - 1][1] for k in range(len(pts)))
    if area < 0: pts.reverse()
    buildings.append({'kind': kind, 'floors': n, 'line': pts, 'tone': rnd.random()})

data = {'step': STEP, 'corner': [X0, Z0], 'count': [NX, NZ], 'heights': heights, 'level': level, 'places': places, 'shelters': shelters, 'picture': [GX0, GZ0, GX1, GZ1], 'outline': [[round(a, 1), round(b, 1)] for a, b in outline],
        'trees': trees, 'shrubs': shrubs, 'paths': [[[round(a, 1), round(b, 1)] for a, b in l] for l in paths], 'buildings': buildings,
        'roads': [[[round(a, 1), round(b, 1)] for a, b in l] + [w] for l, w in roads]}
json.dump(data, open(out + '/park.json', 'w'), separators=(',', ':'))
print('OUT', len(trees), 'trees,', sum(t[4] for t in trees), 'in the park,', len(shrubs), 'shrubs,', len(buildings), 'buildings, heights', min(heights), max(heights), 'picture', W, H)

if len(args) > 2:
    d = np.zeros((H, W, 4), np.float32); d[..., 3] = 1
    d[..., :3] = np.array([.35, .42, .2]); 
    for m, c in ((earth, (.76, .66, .5)), (gravel, (.85, .8, .68)), (pave, (.6, .6, .6)), (tar, (.25, .25, .27))): d[..., :3] = d[..., :3] * (1 - m[..., None]) + np.array(c) * m[..., None]
    def dot(x, z, r, c):
        i0, i1, k0, k1 = [int(v) for v in ((x - r - GX0) / Q, (x + r - GX0) / Q, (z - r - GZ0) / Q, (z + r - GZ0) / Q)]
        i0, k0 = max(i0, 0), max(k0, 0)
        m = np.hypot(PX[k0:k1, i0:i1] - x, PZ[k0:k1, i0:i1] - z) < r; d[k0:k1, i0:i1, :3][m] = c
    for b in buildings: m = fill(b['line']) > 0; d[m, :3] = (.8, .45, .35)
    for s in shrubs: dot(*s[:2], s[2], (.4, .6, .15))
    for t in trees: dot(t[0], t[1], 2.2, (.1 + .4 * t[3], .32, .1)); dot(t[0], t[1], .4, (0, 0, 0))
    k0, k1, i0, i1 = int((-90 - GZ0) / Q), int((95 - GZ0) / Q), int((-130 - GX0) / Q), int((135 - GX0) / Q)
    o = np.concatenate([d[k0:k1, i0:i1], np.dstack([pic, np.ones((H, W))])[k0:k1, i0:i1].astype(np.float32)], 0)
    im = bpy.data.images.new('d', o.shape[1], o.shape[0]); im.pixels = o[::-1].ravel(); im.filepath_raw = args[2]; im.file_format = 'PNG'; im.save()
