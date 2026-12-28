"""Makes the map Summoners Rift out of the League of Legends model the owner supplied (an .obj with 105 pictures):
  blender -b --factory-startup -P tools/import/fit_summoners_rift.py -- [pictures] <folder with summoner_rift.obj> assets/maps/summoners_rift
Once with "pictures" for the pictures, once without for the shapes; both can run at the same time.
What it writes:
- world.glb: everything there is to see, one mesh per picture. The mesh's material is called like the picture. No pictures inside
- *.webp: the pictures. Those of the scenery outside the walls at half size
- turret.glb: the ruined watchtower from the scenery, small enough to stand where the turrets do
- solid.glb: what people bump into. "ground" is the model's own; holes and a pit without a way out get a floor. "rock" are the model's
  rocks and walls without the small bits. "trees" are the clumps of trees, as blocks with smooth outlines. "fence" goes round it all
SCALE metres are one unit of the model; MIDDLE, in the middle lane, becomes the origin. In League a person is as tall as here with 6.2."""
import json, os, sys, time
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

SRC, OUT = (os.path.abspath(p) for p in sys.argv[-2:])
SCALE, MIDDLE = 6.5, np.array([1.1, -0.8, 17.2])
CELL = 0.08                                   # units, about half a metre
PADS = [((-10.5, -11.8), 1.2), ((12.25, 10.75), 1.2)]   # where the teams start, up some steps
NOOKS = [((-10.19, 1.25), .24)]               # under an arch in the west wall, where one could get in but not out
LID = 5.4                                     # units above the ground: 35 m
began = time.time()
os.makedirs(OUT, exist_ok=True)

def called(path): return os.path.splitext(os.path.basename(path))[0].lower().replace("_alpha_3dcuv_atlas_color", "").strip("_")

if "pictures" in sys.argv:
    clear = []
    for file in sorted(f for f in os.listdir(SRC) if f.endswith(".png")):
        name = called(file); im = bpy.data.images.load(os.path.join(SRC, file)); w, h = im.size
        if im.depth == 32:
            a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a)
            if a[3::4].min() < .9: clear.append(name)
        if ("periph" in name or "horizon" in name) and min(w, h) > 1024: im.scale(w // 2, h // 2)
        im.pixels[0]; im.file_format = "WEBP"; im.filepath_raw = os.path.join(OUT, name + ".webp"); im.save(quality=88)
        bpy.data.images.remove(im)
    json.dump(clear, open(os.path.join(OUT, "see_through.json"), "w"))
    print("%d pictures, %d of them see-through, %.0f s" % (len(os.listdir(SRC)) - 2, len(clear), time.time() - began)); sys.exit()

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=os.path.join(SRC, "summoner_rift.obj"), forward_axis="NEGATIVE_Z", up_axis="Y")

# ---------------------------------------------------------------- read

def picture(ob):
    return next(n.image for n in ob.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)

def alpha_of(im):
    if im.depth < 32: return None
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a)
    return a[3::4].reshape(im.size[1], im.size[0]).copy()

SPOTS = [(1/3, 1/3, 1/3), (.6, .2, .2), (.2, .6, .2), (.2, .2, .6), (.45, .45, .1), (.1, .45, .45), (.45, .1, .45)]
images, alphas, looks, ground, rocks, leaves, tower, agree = {}, {}, {}, [], [], [], [], []

for ob in [x for x in bpy.data.objects if x.type == "MESH"]:
    me = ob.data; me.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4); me.calc_loop_triangles()
    im = picture(ob); name = called(im.filepath)
    images[name] = im
    def take(what, n, kind): a = np.empty(n, kind); what(a); return a
    n = len(me.loop_triangles)
    tv = take(lambda a: me.loop_triangles.foreach_get("vertices", a), n * 3, np.int32).reshape(-1, 3)
    tl = take(lambda a: me.loop_triangles.foreach_get("loops", a), n * 3, np.int32).reshape(-1, 3)
    co = take(lambda a: me.vertices.foreach_get("co", a), len(me.vertices) * 3, np.float32).reshape(-1, 3)
    uv = take(lambda a: me.uv_layers[0].data.foreach_get("uv", a), len(me.loops) * 2, np.float32).reshape(-1, 2)
    no = take(lambda a: me.corner_normals.foreach_get("vector", a), len(me.loops) * 3, np.float32).reshape(-1, 3)
    tv, tl = tv[:, ::-1], tl[:, ::-1]          # The whole model is inside out.
    p = co[tv]; way = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); agree.append(((way * no[tl].mean(1)).sum(1) * 1.0).sum())
    looks.setdefault(name, []).append((co[tv], uv[tl], no[tl]))
    if "horizon" in name: continue
    if "grnd_terrain" in name: ground.append(co[tv]); continue
    # Which triangles hang together, and how much of each such piece can be seen through: leaves are pictures on flat cards.
    _, weld = np.unique(co.round(4), axis=0, return_inverse=True); tw = weld.ravel()[tv]
    low = np.arange(tw.max() + 1)
    while True:
        new = low.copy()
        for k in range(3): np.minimum.at(new, tw[:, k], low[tw].min(1))
        new = new[new]
        if (new == low).all(): break
        low = new
    _, piece = np.unique(low[tw[:, 0]], return_inverse=True); piece = piece.ravel()
    if name not in alphas: alphas[name] = alpha_of(im); im.buffers_free()
    a = alphas[name]; seen = np.ones(n)
    if a is not None:
        h, w = a.shape; seen[:] = 0
        for s in SPOTS:
            u = (uv[tl] * np.array(s)[None, :, None]).sum(1)
            seen += a[(u[:, 1] % 1 * h).astype(int) % h, (u[:, 0] % 1 * w).astype(int) % w] > .5
        seen /= len(SPOTS)
    p = co[tv]; area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
    count = piece.max() + 1
    share = np.bincount(piece, area * seen, count) / np.maximum(np.bincount(piece, area, count), 1e-9)
    for k in range(count):
        q = p[piece == k]; lo, hi = q.min((0, 1)), q.max((0, 1))
        if share[k] <= .93: leaves.append(q); continue
        if (hi - lo).max() > .14 and hi[2] - lo[2] > .06: rocks.append(q)     # Not the mushrooms and pebbles.
        c = (lo + hi) / 2
        if name == "periph_east_d2" and np.hypot(c[0] - 13.42, c[1] - 2.85) < .8 and max(np.abs(lo[:2] - (13.42, 2.85)).max(), np.abs(hi[:2] - (13.42, 2.85)).max()) < 1.0 and hi[2] > 16.6:
            m = piece == k; tower.append((p[m], uv[tl][m], no[tl][m]))
ground, rocks, leaves = (np.concatenate(x) for x in (ground, rocks, leaves))
turn = 1.0 if sum(agree) > 0 else -1.0
print("normals", "kept" if turn > 0 else "turned round")
print("read %.0f s: %d pictures, ground %d, rock %d, leaves %d, turret %d triangles" % (time.time() - began, len(images), len(ground), len(rocks), len(leaves), sum(len(t[0]) for t in tower)))

# ---------------------------------------------------------------- maps of heights

def tree(t): return BVHTree.FromPolygons([Vector(v) for v in t.reshape(-1, 3)], [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(len(t))])
xs, ys = np.arange(-13.6, 15.2, CELL), np.arange(-14.8, 14.0, CELL)
X, Y = np.meshgrid(xs, ys)
UP, DOWN = Vector((0, 0, 1)), Vector((0, 0, -1))
def heights(t, z, way):
    r = np.full(X.shape, np.nan)
    for i, j in np.ndindex(X.shape):
        h = t.ray_cast(Vector((X[i, j], Y[i, j], z[i, j] if isinstance(z, np.ndarray) else z)), way)
        if h[0]: r[i, j] = h[0].z
    return r
G, R, L = tree(ground), tree(rocks), tree(leaves)
g = heights(G, 40.0, DOWN); r = heights(R, 40.0, DOWN)
floor = np.where(np.isnan(g), 17.2, np.maximum(g, 16.9))
leaf_top, leaf_foot = heights(L, 40.0, DOWN), heights(L, floor + .02, UP)

def grow(m, n=1):
    for _ in range(abs(n)):
        q = np.pad(m if n > 0 else ~m, 1, constant_values=n < 0)
        q = q[1:-1, 1:-1] | q[2:, 1:-1] | q[:-2, 1:-1] | q[1:-1, 2:] | q[1:-1, :-2]
        m = q if n > 0 else ~q
    return m
def parts(m):
    of = np.zeros(m.shape, int); k = 0
    for s in zip(*np.nonzero(m)):
        if of[s]: continue
        k += 1; of[s] = k; todo = [s]
        while todo:
            i, j = todo.pop()
            for q in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if 0 <= q[0] < m.shape[0] and 0 <= q[1] < m.shape[1] and m[q] and not of[q]: of[q] = k; todo.append(q)
    return of, np.bincount(of.ravel(), minlength=k + 1)
def blur(m, n=2):
    f = m.astype(float)
    for _ in range(n):
        q = np.pad(f, 1, mode="edge"); f = (q[1:-1, 1:-1] * 4 + 2 * (q[2:, 1:-1] + q[:-2, 1:-1] + q[1:-1, 2:] + q[1:-1, :-2]) + q[2:, 2:] + q[2:, :-2] + q[:-2, 2:] + q[:-2, :-2]) / 16
    return f

# Where people may be: the ground, its holes, and where they start.
inside = ~np.isnan(g)
of, size = parts(~inside); inside |= (size < 2000)[of]
for (x, y), rad in PADS: inside |= np.hypot(X - x, Y - y) < rad
inside = grow(grow(inside, 3), -3)
of, size = parts(inside); inside = of == size[1:].argmax() + 1

high = ~np.isnan(r) & (r > floor + .3)
clump = inside & ~np.isnan(leaf_top) & (leaf_top > floor + .25) & (leaf_foot < floor + .55)
for (x, y), rad in PADS: clump &= np.hypot(X - x, Y - y) > rad
clump = grow(grow(clump, 2), -2)
of, size = parts(clump); clump = (size >= 6)[of] & clump
# Nobody gets caught in a nook without a way out.
of, size = parts(inside & ~clump & ~high); main = size[1:].argmax() + 1
nook = (of > 0) & (of != main); clump |= nook & (size[of] < 90) & (np.hypot(X - PADS[0][0][0], Y - PADS[0][0][1]) > 1.6) & (np.hypot(X - PADS[1][0][0], Y - PADS[1][0][1]) > 1.6)
for (x, y), rad in NOOKS: clump |= np.hypot(X - x, Y - y) < rad
print("nooks filled: %d cells; left open: %s" % ((nook & clump).sum(), [int(s) for i, s in enumerate(size) if i and i != main and s >= 90]))

# ---------------------------------------------------------------- shapes from maps

def cells(f, level=.5):
    """-> polygons that fill where f > level, and the edges of that area, with what is inside on the left"""
    fill, edge = [], []
    for i, j in np.ndindex(f.shape[0] - 1, f.shape[1] - 1):
        c = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]; v = [f[q] - level for q in c]
        if max(v) <= 0: continue
        poly, cuts = [], []
        for k in range(4):
            (a, b), (p, q) = (c[k], c[(k + 1) % 4]), (v[k], v[(k + 1) % 4])
            at = lambda s: (xs[s[1]], ys[s[0]])
            if p > 0: poly.append(at(a))
            if (p > 0) != (q > 0):
                t = p / (p - q); A, B = at(a), at(b); m = (A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t)
                poly.append(m); cuts.append((m, p > 0))
        if len(poly) > 2: fill.append(poly)
        for k in range(len(cuts)):
            if cuts[k][1]: edge.append((cuts[k][0], cuts[(k + 1) % len(cuts)][0]))     # Out here, back in there.
    return fill, edge
def fan(poly, z): return [[(*poly[0], z), (*poly[k], z), (*poly[k + 1], z)] for k in range(1, len(poly) - 1)]
def wall(a, b, z0, z1): return [[(*a, z0), (*b, z0), (*b, z1)], [(*a, z0), (*b, z1), (*a, z1)]]

blocks = []
of, size = parts(clump)
for k in range(1, len(size)):
    m = of == k; i, j = np.nonzero(m); box = np.s_[max(i.min() - 4, 0):i.max() + 5, max(j.min() - 4, 0):j.max() + 5]
    tops = leaf_top[m][~np.isnan(leaf_top[m])]
    z = float(np.median(floor[m])) + float(np.clip((np.percentile(tops, 70) if len(tops) else 17.6) - np.median(floor[m]), .45, .95))
    part = np.zeros(m.shape); part[box] = blur(m[box], 1)
    fill, edge = cells(part, .45)
    for p in fill: blocks += fan(p, z)
    for a, b in edge: blocks += wall(a, b, 16.6, z)       # Seen from outside,
fence = []
for out in (1, 3):                            # Twice, because one can be flown through at 80 m/s.
    for a, b in cells(blur(grow(inside, out), 3))[1]: fence += wall(b, a, 14.0, 17.2 + LID)         # and this from inside.
x0, x1, y0, y1 = xs[0], xs[-1], ys[0], ys[-1]
fence += [[(x0, y0, 17.2 + LID), (x1, y1, 17.2 + LID), (x1, y0, 17.2 + LID)], [(x0, y0, 17.2 + LID), (x0, y1, 17.2 + LID), (x1, y1, 17.2 + LID)]]
# Floors where there is none, at the height of the ground around.
wide = grow(inside, 4)
bare = wide & (np.isnan(g) | (g < 16.75)) & ~(~np.isnan(r) & (r > 16.95) & (r < 17.6) & np.isnan(g))
bare = grow(bare, 1) & wide; patches = []
of, size = parts(bare)
for k in range(1, len(size)):
    m = of == k; rim = grow(m, 2) & ~m; near = g[rim][~np.isnan(g[rim])]; near = near[near > 16.9]
    z = float(np.median(near)) - .02 if len(near) else 17.18
    print("floor of %4.0f m2 at %s, %.2f high" % (m.sum() * (CELL * SCALE) ** 2, ((np.array([X[m].mean(), Y[m].mean()]) - MIDDLE[:2]) * SCALE * (1, -1)).round(1), (z - MIDDLE[2]) * SCALE))
    for i, j in zip(*np.nonzero(m)):
        a, b, c, d = xs[j] - CELL / 2, xs[j] + CELL / 2, ys[i] - CELL / 2, ys[i] + CELL / 2
        patches += [[(a, c, z), (b, c, z), (b, d, z)], [(a, c, z), (b, d, z), (a, d, z)]]
i = ((rocks[:, :, 0].mean(1) - xs[0]) / CELL).round().astype(int); j = ((rocks[:, :, 1].mean(1) - ys[0]) / CELL).round().astype(int)
ok = (i >= 0) & (i < len(xs)) & (j >= 0) & (j < len(ys)); ok[ok] = grow(inside, 6)[j[ok], i[ok]]
ok &= rocks[:, :, 2].max(1) > 16.7
rocks = rocks[ok]
print("maps %.0f s: trees %d, fence %d, rock %d triangles" % (time.time() - began, len(blocks), len(fence), len(rocks)))

# ---------------------------------------------------------------- write

def clear():
    for x in list(bpy.data.objects): bpy.data.objects.remove(x)
    for x in list(bpy.data.materials): bpy.data.materials.remove(x)
def make(name, tris, uv=None, no=None, move=MIDDLE, scale=SCALE):
    t = (np.asarray(tris, np.float64).reshape(-1, 3) - move) * scale
    me = bpy.data.meshes.new(name); me.from_pydata([], [], []); n = len(t)
    if uv is None:
        t, inv = np.unique(t.round(3), axis=0, return_inverse=True); f = inv.ravel().reshape(-1, 3)
        f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    else: f = np.arange(n).reshape(-1, 3)
    me.vertices.add(len(t)); me.vertices.foreach_set("co", t.ravel()); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(len(f)) * 3); me.update(calc_edges=True)
    if uv is not None:
        me.uv_layers.new().data.foreach_set("uv", uv.ravel()); me.normals_split_custom_set(no.reshape(-1, 3) * turn)
        me.materials.append(bpy.data.materials.new(name))
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob
def save(file): bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, file), export_format="GLB", export_yup=True, export_animations=False, export_image_format="NONE", export_tangents=False)

clear()
for name, list_ in looks.items():
    make(name, *(np.concatenate([x[k] for x in list_]) for k in range(3)))
save("world.glb"); clear()
make("periph_east_d2", *(np.concatenate([x[k] for x in tower]) for k in range(3)), move=np.array([13.42, 2.85, 16.3]), scale=2.3)
save("turret.glb"); clear()
for name, t in (("ground", np.concatenate([ground, np.array(patches)])), ("rock", rocks), ("trees", blocks), ("fence", fence)): make(name + "-colonly", t)
save("solid.glb")
# A picture of what blocks people, for checking: trees green, rock red, floors blue.
if os.environ.get("LOOK"):
    p = np.ones((*X.shape, 4), np.float32); p[..., :3] = .08; p[inside, :3] = .6; p[inside & high, :3] = (.8, .2, .1); p[clump, :3] = (.1, .6, .1); p[bare, :3] = (.2, .3, 1)
    p = np.repeat(np.repeat(p, 3, 0), 3, 1); im = bpy.data.images.new("look", p.shape[1], p.shape[0]); im.pixels.foreach_set(p.ravel()); im.filepath_raw = os.environ["LOOK"]; im.file_format = "PNG"; im.save()
print("done in %.0f s" % (time.time() - began))
