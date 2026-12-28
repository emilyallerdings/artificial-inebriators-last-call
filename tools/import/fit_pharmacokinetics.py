"""Makes the map Pharmacokinetics out of Cruelty Squad's Level1.map, which the owner supplied:
  blender -b --factory-startup -P tools/import/fit_pharmacokinetics.py -- "custom maps/Cruelty Squad HQ" assets/maps/pharmacokinetics/world.glb
Needs map_to_blend.py and the textures folder in the first folder. What it does:
- every door is open for good: moved aside, flat on the wall or into it, and nobody bumps into it
- "solid-colonly" is what people stand on and bump into. Steps up to 9 units get a ramp, because a fighter can't walk up them;
  pools are ankle deep
- "fence-colonly" are the invisible walls and lid over street, alley and courtyard, the only places without a roof
- then it fills the map from the lobby like water, to prove that nobody gets out
16 units are a metre. (272, 0, 16), the lobby floor, becomes the origin."""
import os, sys, time
import bpy
import numpy as np
from mathutils import Vector

SRC, OUT = sys.argv[-2:]
sys.path.insert(0, os.path.abspath(SRC))
import map_to_blend as M

UNIT, MIDDLE = 16.0, Vector((272, 0, 16))
DOORS = {"Door", "Elevator_Door", "Terror_Door", "ProfaneDoor", "DivineDoor"}
TRIGGERS = {"Destroyer", "Ladder"}          # invisible, never solid
STEP, WADE = 9.0, 7.0
# West, south, east, north and top of where people may be; everything outside is fence.
W, S, E, N, TOP = -640.0, -740.0, 1008.0, 650.0, 560.0

bpy.ops.wm.read_factory_settings(use_empty=True)

class Brush:
    def __init__(self, raw, kind):
        self.raw, self.kind, self.faces = raw, kind, M.brush_faces(raw)
        p = np.array([list(v) for pts, _ in self.faces for v in pts])
        self.lo, self.hi = p.min(0), p.max(0)
        self.n = np.array([list(f["n"]) for f in raw]); self.d = np.array([f["d"] for f in raw])

brushes, doors = [], []
for ent in M.read_map(os.path.join(SRC, "Level1.map")):
    kind = ent["props"].get("classname")
    list_ = [Brush(b, kind) for b in ent["brushes"]]
    if kind in DOORS:
        doors.append(list_)
    elif kind not in TRIGGERS:
        brushes += list_
solids = [b for b in brushes if b.kind != "Water"]
waters = [b for b in brushes if b.kind == "Water"]
LO, HI = np.array([b.lo for b in solids]), np.array([b.hi for b in solids])

def inside(p, grow=0.0):
    p = np.asarray(p, float)
    for i in np.nonzero(((LO - grow <= p) & (HI + grow >= p)).all(1))[0]:
        if (solids[i].n @ p <= solids[i].d + grow).all():
            return solids[i]

# ---------------------------------------------------------------- doors

def open_door(parts):
    """-> how far to move it: flat on the wall beside its opening; the sliding ones into the wall, with an edge left to see"""
    lo = np.min([b.lo for b in parts], 0); hi = np.max([b.hi for b in parts], 0)
    size, mid = hi - lo, (lo + hi) / 2
    thin = int(np.argmin(size[:2])); wide = 1 - thin
    grid = [(a, b) for a in (-.42, -.14, .14, .42) for b in (-.42, -.14, .14, .42)]
    def share(move, depth):                 # how much of the leaf lies in something solid, at this depth of its thickness
        hits = 0
        for a, b in grid:
            p = mid + move
            p[wide] += a * size[wide]; p[2] += b * size[2]; p[thin] += depth
            hits += inside(p) is not None
        return hits / len(grid)
    best = (-9, None)
    slides = parts[0].kind in ("Elevator_Door", "Terror_Door")
    for axis, sg in ((wide, 1), (wide, -1), (2, 1)) if slides else ():
        m = np.zeros(3); m[axis] = sg * size[axis]
        buried = min(share(m, -size[thin] / 2 + .3), share(m, size[thin] / 2 - .3))
        if buried > .95:
            best = max(best, (2 + (axis != 2), tuple(m * (1 - 4 / size[axis]))))
    for sg in (1, -1):                      # flat on the wall
        for side in (1, -1):
            for off in np.arange(0, 34, 1.0):
                m = np.zeros(3); m[wide] = sg * (size[wide] + 1); m[thin] = side * off
                front, back = share(m, side * size[thin] / 2), share(m, -side * (size[thin] / 2))
                behind = share(m, -side * (size[thin] / 2 + 1.5))
                if front == 0 and back == 0:
                    best = max(best, (behind - off * .005, tuple(m)))
                    break
    return best

leaves = []
for parts in doors:
    score, move = open_door(parts)
    print("DOOR %-14s at %s moved %s score %.2f" % (parts[0].kind, ((np.min([b.lo for b in parts], 0) + np.max([b.hi for b in parts], 0)) / 2).round(), [round(float(x), 1) for x in move or ()], score))
    leaves.append((parts, Vector(move or (0, 0, parts[0].hi[2] - parts[0].lo[2]))))

# ---------------------------------------------------------------- meshes

def mesh(name, polys, textured=True):
    """polys: [(points, face or None, shift)]"""
    verts, idx, uvs, slots, order, seen = [], [], [], [], [], {}
    for pts, f, shift in polys:
        if textured:
            _, w, h = M.material(f["tex"])
            if f["tex"] not in order: order.append(f["tex"])
            slots.append(order.index(f["tex"])); ua, uo, va, vo = f["uv"]
        poly = []
        for p in pts:
            q = (p + shift - MIDDLE) / UNIT
            k = (round(q.x, 4), round(q.y, 4), round(q.z, 4)) + (() if textured else (len(idx),)) # Back to back faces with the same corners would lose one.
            if k not in seen: seen[k] = len(verts); verts.append(q)
            poly.append(seen[k])
            if textured: uvs += [(p.dot(ua) + uo) / w, -(p.dot(va) + vo) / h]
        if len(set(poly)) < len(poly):      # a sliver
            uvs = uvs[:len(uvs) - 2 * len(poly)] if textured else uvs
            slots = slots[:-1] if textured else slots
            continue
        idx.append(poly)
    if not textured:                        # Blender's own cutting into triangles loses some long thin ones
        idx = [t for q in idx for t in ((q[0], q[i], q[i + 1]) for i in range(1, len(q) - 1)) if (verts[t[1]] - verts[t[0]]).cross(verts[t[2]] - verts[t[0]]).length > 1e-6]
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], idx)
    if textured:
        for t in order: me.materials.append(M.material(t)[0])
        me.polygons.foreach_set("material_index", slots)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", uvs)
    want = sum(sum(((p[i] - p[0]).cross(p[i + 1] - p[0]) for i in range(1, len(p) - 1)), Vector()).length for p, _, _ in polys) / 2 / UNIT ** 2
    if textured: me.validate()
    me.update()
    print("MESH %-15s %6d faces, %.1f of %.1f m2" % (name, len(me.polygons), sum(q.area for q in me.polygons), want))
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    return ob

O = Vector()
seen_faces = [(p, f, O) for b in brushes for p, f in b.faces if f["tex"].lower() not in M.SKIP]
mesh("world", seen_faces)
mesh("doors", [(p, f, s) for parts, s in leaves for b in parts for p, f in b.faces if f["tex"].lower() not in M.SKIP])
solid = [(p, f, O) for b in solids for p, f in b.faces]

# Ankle-deep floors in the pools.
pools = []
for b in waters:
    if min(b.hi[0] - b.lo[0], b.hi[1] - b.lo[1]) > 32:
        top = next(p for p, f in b.faces if f["n"].z > .9)
        pools.append([Vector((v.x, v.y, v.z - WADE)) for v in top])
        solid.append((pools[-1], None, O))

# A ramp in front of every step.
def under(x, y, z):
    """The highest floor at most a step below z, or None"""
    best = None
    for i in np.nonzero((LO[:, 0] <= x) & (HI[:, 0] >= x) & (LO[:, 1] <= y) & (HI[:, 1] >= y) & (HI[:, 2] >= z - STEP - .1) & (LO[:, 2] <= z))[0]:
        n, k = solids[i].n, solids[i].d - solids[i].n[:, 0] * x - solids[i].n[:, 1] * y
        if (k[np.abs(n[:, 2]) < 1e-6] < 0).any(): continue
        up = n[:, 2] > 1e-6
        t = (k[up] / n[up, 2]).min()
        if z - STEP - .1 <= t: best = t if best is None else max(best, t)
    for q in pools:
        s = [(q[(j + 1) % len(q)] - q[j]).xy.cross(Vector((x, y)) - q[j].xy) for j in range(len(q))]
        if (min(s) >= 0 or max(s) <= 0) and z - STEP - .1 <= q[0].z:
            best = q[0].z if best is None else max(best, q[0].z)
    return best

ramps = 0
for b in solids:
    for pts, f in b.faces:
        if f["n"].z < .999: continue
        for j, a in enumerate(pts):
            c = pts[(j + 1) % len(pts)]
            along = c - a; long = along.length
            if long < 4: continue
            along /= long; out = Vector((along.y, -along.x, 0))   # corners run anticlockwise from above
            many = max(1, round(long / 8)); run = None; pieces = []
            for k in range(many):
                p = a + along * long * (k + .5) / many
                low = under(*(p + out * .6).xy, p.z)
                ok = low is not None and 1.5 < p.z - low <= STEP and inside(p + out * .6 + Vector((0, 0, 1))) is None and inside(p - out * .6 + Vector((0, 0, 1))) is None
                if ok and pieces and pieces[-1][1] == k and abs(pieces[-1][2] - low) < .1: pieces[-1][1] = k + 1
                elif ok: pieces.append([k, k + 1, low])
            for k0, k1, low in pieces:
                p, q = a + along * long * k0 / many, a + along * long * k1 / many
                h = p.z - low; foot = out * h * 1.15 - Vector((0, 0, h))
                solid += [([p, p + foot, q + foot, q], None, O), ([p, p - Vector((0, 0, h)), p + foot], None, O), ([q, q + foot, q - Vector((0, 0, h))], None, O)]
                ramps += 1
print("RAMPS", ramps, "POOLS", len(pools))
mesh("solid-colonly", solid, False)

# The fence, half a street thick so nothing fast gets through.
T = 160.0; LOW = -160.0
FENCE = [((W - T, S - T, 273), (W, N + T, TOP + T)), ((W - T, S - T, 273), (E + T, S, TOP + T)), ((E, S - T, 273), (E + T, S + 400, TOP + T)),
         ((W - T, N, 273), (24, N + T, TOP + T)), ((24, 560, 273), (24 + T, N + T, TOP + T)), ((W - T, S - T, TOP), (1300, N + T, TOP + T)),
         # Round the courtyard with the footbridge: north, east, south, and the roofs west of it.
         ((644, 428, 209), (1164, 588, TOP + T)), ((1004, 60, 209), (1164, 588, TOP + T)), ((500, 60, 209), (1164, 136, TOP + T)), ((500, 60, 300), (644, 588, TOP + T)),
         ((642, 130, 192), (678, 430, 207))] # And a gap between two walls there, with nothing under it.
walls = []
for lo, hi in FENCE:
    v = [Vector((x, y, z)) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
    walls += [([v[i] for i in q], None, O) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
mesh("fence-colonly", walls, False)

for name, (m, *_) in M.MATS.items():        # plain, the map script does the rest
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    out_ = next(n for n in m.node_tree.nodes if n.type == "OUTPUT_MATERIAL")
    m.node_tree.links.new(b.outputs[0], out_.inputs["Surface"])
    m.name = name.replace("/", "_")
    b.inputs["Emission Strength"].default_value = 0
    for n in m.node_tree.nodes:
        if n.type == "TEX_IMAGE": n.image.name = m.name
os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", export_yup=True, export_apply=True)
print("SAVED", os.path.getsize(OUT) // 1024, "KB")

# ---------------------------------------------------------------- proof

t0 = time.time(); C, R = 4, 5.0            # cells of 25 cm; a body less slim than the slimmest fighter's
lo, hi = np.array([-1200, -900, -180]), np.array([1560, 820, 760]); shape = ((hi - lo) // C).astype(int)
free = np.ones(shape, bool)
def fill(a, b, n=None, d=None):
    i, k = np.maximum(((np.array(a) - R - lo) // C).astype(int), 0), np.minimum(((np.array(b) + R - lo) // C).astype(int) + 1, shape)
    if (k <= i).any(): return
    s = tuple(slice(x, y) for x, y in zip(i, k))
    if n is None: free[s] = False; return
    x, y, z = np.meshgrid(*[lo[q] + (np.arange(i[q], k[q]) + .5) * C for q in range(3)], indexing="ij", sparse=True)
    ok = np.ones(k - i, bool)
    for m, e in zip(n, d): ok &= m[0] * x + m[1] * y + m[2] * z <= e + R
    free[s] &= ~ok
for b in solids: fill(b.lo, b.hi, b.n, b.d)
for a, b in FENCE: fill(a, b)
free[0] = free[-1] = False; free[:, 0] = free[:, -1] = False; free[:, :, 0] = free[:, :, -1] = False
flat = free.ravel(); st = np.array([shape[1] * shape[2], shape[2], 1]); got = np.zeros(flat.size, np.uint16)
k = np.array([((np.array([272, -100, 40]) - lo) // C).astype(int) @ st]); assert flat[k[0]]
got[k] = 1; far = 1
escaped = None
while k.size:
    where = np.stack(np.unravel_index(k, shape), 1) * C + lo
    out_ = (where[:, 2] > TOP) | (where[:, 2] < -100) | (where[:, 0] > 1480) | (where[:, 1] < S - 40) | (where[:, 1] > N) | (where[:, 0] < -1100)
    if out_.any(): escaped = k[out_][0]; break
    n = (k[:, None] + np.array([st[0], -st[0], st[1], -st[1], 1, -1])).ravel()
    n = n[flat[n] & (got[n] == 0)]; far += 1; got[n] = far; k = np.unique(n)
got = got.reshape(shape); at = np.argwhere(got > 0)
a, b = at.min(0) * C + lo, at.max(0) * C + lo
print("REACH from", a.tolist(), "to", b.tolist(), "%.1f s" % (time.time() - t0))
if escaped is None:
    print("SEALED")
else:                                       # the way they went, backwards
    g, way = got.ravel(), [escaped]
    while g[way[-1]] > 1:
        way.append(next(q for q in (way[-1] + d for d in (st[0], -st[0], st[1], -st[1], 1, -1)) if g[q] == g[way[-1]] - 1))
    print("BAD: PEOPLE GET OUT", [(np.array(np.unravel_index(q, shape)) * C + lo).tolist() for q in way[::12]])
for name, p in (("street", (-150, 100, 40)), ("hall upstairs", (120, -150, 240)), ("garden", (760, 300, 110)), ("office", (900, 60, 90)), ("divine", (690, 376, 235)), ("behind terror", (-800, 24, 40)), ("alley", (500, -600, 40)), ("roof west", (-600, 0, 300)), ("SW room", (-300, -560, 40)), ("bedroom N", (200, 500, 235)), ("lab", (560, -400, 40)), ("lab upstairs", (980, -250, 250)), ("end of alley", (1200, -568, 116))):
    i = ((np.array(p) - lo) // C).astype(int)
    print("  %-14s %s" % (name, "reached" if (got[i[0] - 2:i[0] + 3, i[1] - 2:i[1] + 3, i[2] - 2:i[2] + 3] > 0).any() else "NOT REACHED"))
