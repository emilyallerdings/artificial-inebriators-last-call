"""Makes the light in-game copy of the Epic Gamer.
  blender -b --factory-startup --python tools/import/fit_epic_gamer.py -- "custom models/Epic Gamer/epic_gamer_rigged_tpose.blend" assets/fighters/epic_gamer.glb
The model already has the game's bones and stands in a T-pose, but it is 1.4 million triangles, nearly all hair. So: thin the body and
clothes and bake what they lose (skin, cloth, stubble, brows) into two pictures, turn each clump of hair into one solid lock and the
beard into tufts. The source isn't changed."""
import math
import os
import shutil
import sys
import tempfile
import time

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
T0 = time.time()
HIGH = 1.80  # Metres, in the game. The model is 1.70.
WANT = {"body": 13000, "shirt": 3600, "collar": 420, "shorts": 1700, "socks": 520, "shoe.L": 620, "shoe.R": 620, "sole.L": 420, "sole.R": 420, "laces.L": 180, "laces.R": 180,
        "eye.L": 420, "eye.R": 420, "tongue": 120, "gum": 90, "chip_crumbs": 1500}
SKIN = ["body"]
# How far outside a part the baking rays start: further than what thinning moved, nearer than its neighbours.
REACH = {"body": .010, "shirt": .008, "shorts": .008, "socks": .005, "collar": .0022, "shoe": .004, "sole": .004}
rng = np.random.default_rng(3)


def say(*a):
    print("INFO", *a, "%.0fs" % (time.time() - T0), flush=True)


def only(*obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def points(o):
    P = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get("co", P)
    return P.reshape(-1, 3)


bpy.ops.wm.open_mainfile(filepath=SRC)
rig = bpy.data.objects["Rig"]
parts = {o.name: o for o in rig.children if o.type == "MESH"}
sc = bpy.context.scene
for n in ("Key", "Fill", "Rim", "Rim2", "Backdrop"):
    bpy.data.objects.remove(bpy.data.objects[n])

# ------------------------------------------------------------------------------------------------- thin copies
low = {}
for n, o in parts.items():
    if n not in WANT and not n.startswith("tooth"):
        continue
    c = o.copy()
    c.data = o.data.copy()
    c.name = "low " + n
    sc.collection.objects.link(c)
    c.modifiers.clear()
    want = WANT.get(n, 70)
    if n in ("shirt", "shorts", "socks"):  # They have a thickness; only the outside is ever seen. The first half of the points is the outside.
        bm = bmesh.new()
        bm.from_mesh(c.data)
        bm.verts.ensure_lookup_table()
        half = len(bm.verts) // 2
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index >= half], context="VERTS")
        bm.to_mesh(c.data)
        bm.free()
    if n == "body":  # Face and hands keep more.
        g = c.vertex_groups.new(name="_keep")
        P = points(c)
        face = (P[:, 2] > 1.36) & (P[:, 1] < -.02)
        hand = abs(P[:, 0]) > .70
        for w, m in ((.62, face), (.4, hand & ~face), (.12, ~face & ~hand)):
            g.add(np.flatnonzero(m).tolist(), w, "REPLACE")
    for go in range(8):  # With a weighted group it stops early, so several times.
        if tris(c) <= want * 1.03:
            break
        only(c)
        m = c.modifiers.new("Thin", "DECIMATE")
        m.ratio = max(want / tris(c), .45)
        m.use_collapse_triangulate = True
        if n == "body":
            m.vertex_group = "_keep"
            m.invert_vertex_group = True
            m.vertex_group_factor = [1.2, .8, .6, .5, .4, .3, .2, .1][go]
        bpy.ops.object.modifier_apply(modifier=m.name)
    if n == "body":
        c.vertex_groups.remove(c.vertex_groups["_keep"])
    for k in list(c.data.attributes):
        if k.name in ("rest", "Col"):
            c.data.attributes.remove(k)
    c.data.polygons.foreach_set("use_smooth", np.ones(len(c.data.polygons), bool))
    a = c.data.attributes.new("reach", "FLOAT", "POINT")
    a.data.foreach_set("value", np.full(len(c.data.vertices), REACH.get(n.split(".")[0], .0009), np.float32))
    low[n] = c
    print("  %-12s %7d -> %5d" % (n, tris(o), tris(c)))


def join(names, name):
    obs = [low[n] for n in names]
    only(*obs)
    if len(obs) > 1:
        bpy.ops.object.join()
    obs[0].name = obs[0].data.name = name
    return obs[0]


skin = join(SKIN, "Skin")
wear = join([n for n in low if n not in SKIN], "Wear")
for o, angle in ((skin, 66), (wear, 60)):
    for l in list(o.data.uv_layers):
        o.data.uv_layers.remove(l)
    o.data.uv_layers.new(name="UVMap")
    only(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=.0025, area_weight=.3)
    if o == skin:  # The face gets three times the detail.
        bpy.ops.mesh.select_all(action="DESELECT")
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = o.data.uv_layers[0].data
        for p in o.data.polygons:
            if p.center.z > 1.36 and abs(p.center.x) < .16:
                for i in p.loop_indices:
                    uv[i].uv *= 1.9
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=.003, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
say("thinned", tris(skin), tris(wear))

# ------------------------------------------------------------------------------------------------- bake
sc.render.engine = "CYCLES"
pr = bpy.context.preferences.addons["cycles"].preferences
pr.compute_device_type = "OPTIX"
pr.get_devices()
for d in pr.devices:
    d.use = d.type == "OPTIX"
sc.cycles.device = "GPU"
sc.render.bake.margin = 12


def new_mat(o, name, kinds):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = name == "Skin"
    imgs = {}
    for k in kinds:
        i = bpy.data.images.new(name.lower() + "_" + k, 2048, 2048, alpha=False)
        if k != "color":
            i.colorspace_settings.name = "Non-Color"
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = i
        imgs[k] = (i, t)
    o.data.materials.clear()
    o.data.materials.append(m)
    o.data.polygons.foreach_set("material_index", np.zeros(len(o.data.polygons), np.int32))
    return m, imgs


def bake(o, sources, m, node, kind, samples):
    m.node_tree.nodes.active = node
    cage = o.copy()  # Same points, moved out by the reach of their part.
    cage.data = o.data.copy()
    sc.collection.objects.link(cage)
    d = np.empty(len(o.data.vertices), np.float32)
    o.data.attributes["reach"].data.foreach_get("value", d)
    N = np.empty(len(d) * 3, np.float32)
    o.data.vertices.foreach_get("normal", N)
    cage.data.vertices.foreach_set("co", (points(o) + N.reshape(-1, 3) * d[:, None]).ravel())
    cage.data.update()
    cage.hide_render = True
    only(*([o] + sources))
    sc.cycles.samples = samples
    more = {"pass_filter": {"COLOR"}} if kind == "DIFFUSE" else {}
    bpy.ops.object.bake(type=kind, use_selected_to_active=True, use_cage=True, cage_object=cage.name, margin=12, **more)
    bpy.data.objects.remove(cage)


def pixels(i):
    a = np.empty(i.size[0] * i.size[1] * 4, np.float32)
    i.pixels.foreach_get(a)
    return a.reshape(i.size[1], i.size[0], 4)


def put(i, a):
    i.pixels.foreach_set(a.astype(np.float32).ravel())
    i.update()
    i.pack()
    i.file_format = "PNG" if i.name.startswith("hair") else "JPEG"


# The clothes bake from one object: twenty take five times as long.
dressed = [parts[n] for n in low if n not in SKIN]
for o in dressed:
    only(o)
    bpy.ops.object.modifier_remove(modifier="Armature")
only(*dressed)
bpy.ops.object.join()
for n in [n for n in low if n not in SKIN]:
    del parts[n]
dressed[0].name = "worn"
parts["worn"] = dressed[0]
for o in parts.values():
    o.hide_render = False
for o, src, fuzzy in ((skin, ["body"], ["beard", "beard_sparse", "soul_patch", "brows", "hair"]), (wear, ["worn"], [])):
    m, im = new_mat(o, o.name, ("color", "normal", "rough", "shade"))
    for x in (skin, wear):
        x.hide_render = x != o
    solid = [parts[n] for n in src]
    for x in parts.values():
        x.hide_render = x not in solid and x.name not in fuzzy
    bake(o, solid + [parts[n] for n in fuzzy], m, im["color"][1], "DIFFUSE", 12)
    for x in fuzzy:
        parts[x].hide_render = True
    bake(o, solid, m, im["normal"][1], "NORMAL", 4)
    bake(o, solid, m, im["rough"][1], "ROUGHNESS", 1)
    for x in parts.values():
        x.hide_render = x.name not in (("body", "worn") if o == skin else ("worn",))  # Else eyes and teeth turn grey.
    bake(o, solid, m, im["shade"][1], "AO", 24)
    c, s = pixels(im["color"][0]), pixels(im["shade"][0])
    s[s[..., 0] < .004] = 1  # Eyes, teeth and crumbs get no light at all in this pass, so none is taken from them.
    c[..., :3] *= (.62 + .38 * np.clip(s[..., :3], 0, 1))  # Folds and corners stay dark in flat light.
    c[..., 3] = 1
    put(im["color"][0], c)
    put(im["normal"][0], pixels(im["normal"][0]))
    put(im["rough"][0], pixels(im["rough"][0]))
    if o == skin:
        im["rough"][0].scale(1024, 1024)
        im["rough"][0].pack()
    else:
        for k in ("normal", "rough"):
            im[k][0].scale(1024, 1024)
            im[k][0].pack()
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    nt.links.new(im["color"][1].outputs[0], b.inputs["Base Color"])
    n = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(im["normal"][1].outputs[0], n.inputs["Color"])
    nt.links.new(n.outputs[0], b.inputs["Normal"])
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(im["rough"][1].outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], b.inputs["Roughness"])
    nt.nodes.remove(im["shade"][1])
    say("baked", o.name)

# ------------------------------------------------------------------------------------------------- hair and beard
# One picture with see-through strands: six long strips above, six tufts below. Strips of mesh carry it.
S = 1024
STRIPS = 6
TALL = .75  # The share of the picture the long strips take.
hair_col = np.zeros((S, S, 3), np.float32) + np.array([.044, .0245, .014])
hair_a = np.zeros((S, S), np.float32)


def draw(x0, x1, y0, y1, count, thick, bend, short):
    """Strands from the top (y1) down to y0; short: how much of the length some of them lack."""
    w = x1 - x0
    for _ in range(count):
        end = y0 + 4 + (y1 - y0) * short * rng.random() ** 1.5
        y = np.arange(int(end), y1)
        t = 1 - (y - y0) / (y1 - y0)
        c = .5 + (rng.uniform(.06, .94) - .5) * (1 - .45 * t) + bend * np.sin(rng.uniform(0, 6.3) + t * rng.uniform(2, 7)) * t
        c = x0 + np.clip(c, .03, .97) * w
        r_ = thick * rng.uniform(.6, 1.3) * np.clip((y - end) / (.35 * (y1 - y0)), .25, 1)
        tone = np.array([.044, .0245, .014]) * rng.uniform(.45, 1.9)
        for d in range(-4, 5):
            xi = np.clip(np.round(c).astype(int) + d, x0, x1 - 1)
            m = np.abs(xi - c) <= r_
            hair_a[y[m], xi[m]] = 1
            hair_col[y[m], xi[m]] = tone * (1 - .35 * np.abs(xi - c)[m, None] / np.maximum(r_[m, None], .5))


sw = S // STRIPS
cutoff = int(S * (1 - TALL))
for i in range(STRIPS):
    draw(i * sw + 3, (i + 1) * sw - 3, cutoff + 6, S - 1, 40 - 4 * (i % 3), 2.3, .10, .55)
    draw(i * sw + 3, (i + 1) * sw - 3, 2, cutoff - 6, 17, 3.0, .16, .5)
srgb = np.where(hair_col <= .0031308, hair_col * 12.92, 1.055 * np.maximum(hair_col, 1e-6) ** (1 / 2.4) - .055)
im = bpy.data.images.new("hair_color", S, S, alpha=True)
im.alpha_mode = "CHANNEL_PACKED"
put(im, np.dstack([srgb, hair_a]))
hm = bpy.data.materials.new("Hair")
hm.use_nodes = True
nt = hm.node_tree
t1 = nt.nodes.new("ShaderNodeTexImage")
t1.image = im
b = nt.nodes["Principled BSDF"]
b.inputs["Roughness"].default_value = .7
nt.links.new(t1.outputs[0], b.inputs["Base Color"])
sharp = nt.nodes.new("ShaderNodeMath")
sharp.operation = "GREATER_THAN"
sharp.inputs[1].default_value = .35
nt.links.new(t1.outputs[1], sharp.inputs[0])
nt.links.new(sharp.outputs[0], b.inputs["Alpha"])
HEAD = np.array(rig.data.bones["DEF-head"].head_local) + [0, 0, .10]


def strands(name, k):
    return points(parts[name]).reshape(-1, k, 3, 3).mean(2)


def along(L, t):
    """Points at shares t of lines L (n, k, 3)."""
    k = L.shape[1]
    q = np.asarray(t) * (k - 1)
    i = np.minimum(q.astype(int), k - 2)
    f = (q - i)[None, :, None]
    return L[:, i] * (1 - f) + L[:, i + 1] * f


def strips(C, wide, prof, name, long_, roll):
    """Flat strips along C (n, k, 3), facing away from the head. wide: half the width. roll: degrees at most out of flat."""
    n, k, _ = C.shape
    T = np.gradient(C, axis=1)
    T /= np.linalg.norm(T, axis=2, keepdims=True) + 1e-9
    away = C - HEAD
    away[..., 2] *= .35
    away /= np.linalg.norm(away, axis=2, keepdims=True) + 1e-9
    out = away - (away * T).sum(2, keepdims=True) * T
    out /= np.linalg.norm(out, axis=2, keepdims=True) + 1e-9
    side = np.cross(T, out)
    a = np.radians(rng.uniform(-roll, roll, (n, 1, 1)))
    side = side * np.cos(a) + out * np.sin(a)
    w = np.asarray(wide).reshape(-1, 1, 1) * np.asarray(prof)[None, :, None]
    V = np.stack([C - side * w, C + side * w], 2).reshape(-1, 3)
    b0 = (np.arange(n)[:, None] * k + np.arange(k - 1)).ravel() * 2
    F = np.stack([b0, b0 + 1, b0 + 3, b0 + 2], 1)
    strip = rng.integers(0, STRIPS, n)
    flip = rng.random(n) < .5
    u0, u1 = strip / STRIPS + .003, (strip + 1) / STRIPS - .003
    u0, u1 = np.where(flip, u1, u0), np.where(flip, u0, u1)
    top, low_ = (.998, 1 - TALL + .006) if long_ else (1 - TALL - .006, .002)
    v = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=1), axis=2).mean(0))]
    v = top + (low_ - top) * v / v[-1]
    UV = np.stack([np.stack([np.repeat(u0[:, None], k, 1), np.repeat(v[None], n, 0)], 2), np.stack([np.repeat(u1[:, None], k, 1), np.repeat(v[None], n, 0)], 2)], 2).reshape(-1, 2)
    me = bpy.data.meshes.new(name)
    me.from_pydata(V.tolist(), [], F.tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", UV[F.ravel()].astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", np.ones(len(F), bool))
    me.materials.append(hm)
    me.normals_split_custom_set_from_vertices(np.repeat((away * .75 + out * .25), 2, 1).reshape(-1, 3).tolist())  # Lit like one head of hair, not like strips.
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    o.vertex_groups.new(name="DEF-head").add(range(len(V)), 1, "REPLACE")
    print("  %-12s %5d triangles" % (name, tris(o)))
    return o


PER = 16  # Strands to a clump, see gg_dress.py of the model.
H = strands("hair", 20).reshape(-1, PER, 20, 3)
C = np.concatenate([H[:, :8].mean(1), H[:, 8:].mean(1)])
for _ in range(3):  # Without the smallest kinks.
    C[:, 1:-1] = (C[:, :-2] + C[:, 1:-1] * 2 + C[:, 2:]) / 4
hair = strips(along(C, [0, .06, .16, .31, .52, .76, 1]), rng.uniform(.011, .021, len(C)), [.7, .9, 1, 1, 1, .95, .8], "Hair", True, 28)
B = strands("beard", 8)
long_ = np.linalg.norm(B[:, -1] - B[:, 0], axis=1)
tree = KDTree(len(B))
for i, p in enumerate(B[:, 0]):
    tree.insert(p, i)
tree.balance()
near = np.array([tree.find_n(p, 14)[-1][2] for p in B[:, 0]])  # Only where it is thick; loose hairs are in the picture.
pick = rng.choice(np.flatnonzero((long_ > np.quantile(long_, .5)) & (near < np.quantile(near, .8))), 620, replace=False)
beard = strips(along(B[pick], [0, .5, 1]), rng.uniform(.006, .011, len(pick)), [.8, 1, 1], "Beard", False, 50)
M = strands("moustache", 8)
pick = rng.choice(len(M), 190, replace=False)
tash = strips(along(M[pick], [0, .5, 1]), rng.uniform(.0035, .006, len(pick)), [.8, 1, 1], "Moustache", False, 40)

# ------------------------------------------------------------------------------------------------- one body
only(skin, wear, hair, beard, tash)
bpy.ops.object.join()
skin.name = skin.data.name = "Body"
for o in [o for o in bpy.data.objects if o not in (skin, rig)]:
    bpy.data.objects.remove(o)
skin.data.validate()
k = HIGH / 1.70
for o in (rig, skin):
    only(o)
    o.parent = None
    o.matrix_world = Matrix.Scale(k, 4)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
skin.parent = rig
skin.modifiers.clear()
skin.modifiers.new("Armature", "ARMATURE").object = rig
# "Thin": what is left of his belly, for his last stand. Below 0 it is even bigger. Arms stay as they are.
skin.shape_key_add(name="Basis")
thin = skin.shape_key_add(name="Thin")
P = points(skin)
arm = np.zeros(len(P))
names = {g.index: g.name for g in skin.vertex_groups}
for v in skin.data.vertices:
    arm[v.index] = sum(g.weight for g in v.groups if any(s in names[g.group] for s in ("arm", "hand", "finger", "thumb", "f_", "palm", "shoulder", "head")))
step = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
w = step(P[:, 2], .60, .92) * (1 - step(P[:, 2], 1.22, 1.52)) * (1 - np.clip(arm, 0, 1))
Q = P.copy()
Q[:, 0] *= 1 - .42 * w
back = .03  # Metres behind the middle: that is where the spine is.
Q[:, 1] = np.where(P[:, 1] < back, back + (P[:, 1] - back) * (1 - .56 * w), back + (P[:, 1] - back) * (1 - .25 * w))
thin.data.foreach_set("co", Q.astype(np.float32).ravel())
only(rig, skin)
print("  loose points without a bone:", sum(1 for v in skin.data.vertices if not v.groups))
TMP = tempfile.mkdtemp()
for m in skin.data.materials:  # JPEG for everything without holes.
    for t in m.node_tree.nodes:
        if t.type == "TEX_IMAGE" and m.name != "Hair":
            path, old = os.path.join(TMP, t.image.name + ".jpg"), t.image
            old.filepath_raw, old.file_format = path, "JPEG"
            old.save(quality=93)
            t.image = bpy.data.images.load(path)
            t.image.colorspace_settings.name = old.colorspace_settings.name
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_image_format="AUTO", export_jpeg_quality=92, export_animations=False, export_morph=True, export_morph_normal=True,
                          export_skins=True, export_yup=True, export_tangents=False, export_vertex_color="NONE")
shutil.rmtree(TMP)
say("written", tris(skin))
