"""Makes the light in-game copies of Frank and the others he turns into (frank, frank_pink, frank_salamander, frank_chin).
  blender -b --factory-startup --python tools/import/fit_frank.py -- <model.blend> assets/fighters/<name>.glb
The .blend files are the owner's models from "custom models/Frank" (frank, pink, salamander, chin .glb) in a T-pose and with their real
materials, which a GLB can't hold: horrogame/models/{glasses_guy, pink_suit_guy, frog_guy, ninja_guy}/rigged_tpose/*.blend. They are half a
million to 3.4 million triangles. Same method as fit_yandere_dev.py; the sources aren't changed. The recorder of the salamander becomes
assets/weapons/recorder.glb."""
import math
import os
import shutil
import sys
import tempfile
import time

import bmesh
import bpy
import numpy as np

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
WHO = os.path.basename(OUT)[:-4]
T0 = time.time()
MOUTH = {"teeth": 520, "gums": 260, "tongue": 80}
EYES = {"eye.L": 320, "eye.R": 320}
# Triangles for each part. What isn't here is only painted onto the others (seams, brows, lashes) or left out (OFF).
WANT = {
    "frank": {"body": 9500, "shirt": 4200, "collar": 700, "slacks": 3000, "placket": 260, "cuff.L": 200, "cuff.R": 200, "glasses": 1000, "shoe.L": 460, "shoe.R": 460, "sole.L": 320,
              "sole.R": 320, "laces.L": 160, "laces.R": 160, **{"button.%d" % i: 40 for i in range(7)}, **EYES, **MOUTH},
    "frank_pink": {"body": 9500, "suit": 6500, "hem.a": 160, "hem.b": 160, "hem.face": 700, "zip_pull": 28, **EYES, **MOUTH},
    "frank_salamander": {"body": 9500, "suit": 5600, "frog_hood": 2800, "frog_edges": 600, "frog_eye_whites": 360, "frog_eyeballs": 560, "frog_pupils": 360, "neckband": 600, "cuff.L": 200,
                         "cuff.R": 200, "slipper.L": 340, "slipper.R": 340, **EYES},
    "frank_chin": {"body": 9500, "suit": 6000, "hood": 2600, "hood_edge": 600, "neckband": 460, "cuff.L": 200, "cuff.R": 200, "sock.L": 340, "sock.R": 340, **MOUTH},
}[WHO]
FUZZY = ["brows", "lashes"]
OFF = ["lenses", "recorder_holes", "recorder_ivory", "recorder_wood"] + (["eye.L", "eye.R"] if WHO == "frank_chin" else [])  # His eyes are shut; the open ones are paint.
SKIN = ["body"]
CLOTH = ["shirt", "slacks", "suit", "hood", "frog_hood"]
# How far outside a part the baking rays start: further than what thinning moved, nearer than its neighbours.
REACH = {"body": .010, "shirt": .008, "slacks": .008, "suit": .008, "frog_hood": .003, "hood": .003, "collar": .003, "shoe": .004, "sole": .004, "slipper": .003, "sock": .003}
SIZE = 2048 if WHO == "frank" else 1024  # Of the picture of the clothes: only the shirt has a pattern.
PER, CLUMPS, ALONG = 19, 1500, 14  # Hairs to a curl, curls, points to a hair; the rest is short hair close to the skin. See gl_dress.py of the model.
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
    if n in bpy.data.objects:
        bpy.data.objects.remove(bpy.data.objects[n])
for m in bpy.data.materials:  # Metal has no colour of its own to bake.
    if m.use_nodes:
        for x in m.node_tree.nodes:
            if x.type == "BSDF_PRINCIPLED":
                for l in list(x.inputs["Metallic"].links):
                    m.node_tree.links.remove(l)
                x.inputs["Metallic"].default_value = 0

if WHO == "frank_salamander":  # The recorder lies along y on his right hand. By itself: held where the lower hand goes, the bell ahead.
    copies = []
    for n in ("recorder_wood", "recorder_ivory", "recorder_holes"):
        c = parts[n].copy()
        c.data = parts[n].data.copy()
        sc.collection.objects.link(c)
        c.parent = None
        c.modifiers.clear()
        c.vertex_groups.clear()
        old = c.data.materials[0]
        col = {"recorder_wood": (.045, .016, .008), "recorder_ivory": (.72, .62, .44), "recorder_holes": (.006, .005, .005)}[n]
        m = bpy.data.materials.new(n)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*col, 1)
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .42
        c.data.materials.clear()
        c.data.materials.append(m)
        copies.append(c)
    P = np.concatenate([points(c) for c in copies])
    lo, hi = P.min(0), P.max(0)
    print("INFO recorder", lo, hi)
    mid = (lo + hi) / 2
    for c in copies:
        q = points(c) - mid
        c.data.vertices.foreach_set("co", q.astype(np.float32).ravel())
        if tris(c) > 1200:
            only(c)
            m = c.modifiers.new("Thin", "DECIMATE")
            m.ratio = 1200 / tris(c)
            bpy.ops.object.modifier_apply(modifier=m.name)
    only(*copies)
    bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(OUT), "..", "weapons", "recorder.glb"), use_selection=True, export_format="GLB", export_animations=False, export_yup=True)
    bpy.data.objects.remove(copies[0])
for n in OFF:
    if n in parts:
        bpy.data.objects.remove(parts.pop(n))

# ------------------------------------------------------------------------------------------------- thin copies
low = {}
for n, o in parts.items():
    if n not in WANT:
        continue
    c = o.copy()
    c.data = o.data.copy()
    c.name = "low " + n
    sc.collection.objects.link(c)
    c.modifiers.clear()
    want = WANT.get(n, 70)
    if n in CLOTH:  # They have a thickness; only the outside is ever seen. One half of the points is the outside.
        P = points(c)
        half = len(P) // 2
        gap = P[half:half * 2] - P[:half]
        if len(P) == half * 2 and np.median(np.linalg.norm(gap, axis=1)) < .006:
            N = np.empty(len(P) * 3)
            c.data.vertices.foreach_get("normal", N)
            first = np.median((N.reshape(-1, 3)[:half] * gap).sum(1)) < 0
            bm = bmesh.new()
            bm.from_mesh(c.data)
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.index >= half) == first], context="VERTS")
            bm.to_mesh(c.data)
            bm.free()
            print("  %s: two layers, the %s one is outside" % (n, "first" if first else "second"))
    if n == "body":  # Face and hands keep more.
        g = c.vertex_groups.new(name="_keep")
        P = points(c)
        face = (P[:, 2] > 1.50) & (P[:, 1] < -.03)
        hand = abs(P[:, 0]) > .73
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
    d = np.full(len(c.data.vertices), REACH.get(n.split(".")[0], .0009), np.float32)
    if n == "body":  # Nearer on the head, or loose hairs are painted across his face and ears.
        P = points(c)
        d[P[:, 2] > 1.50] = .004
        d[(P[:, 2] > 1.55) & (abs(P[:, 0]) > .070) & (P[:, 1] > -.05) & (P[:, 1] < .05)] = .0015
    a.data.foreach_set("value", d)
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
            if p.center.z > 1.50 and abs(p.center.x) < .13:
                for i in p.loop_indices:
                    uv[i].uv *= 2.3
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=.003, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
say("thinned", tris(skin), tris(wear))

# ------------------------------------------------------------------------------------------------- bake
sc.render.engine = "CYCLES"
if WHO == "frank":
    short = parts["hair"].copy()  # The short hair goes into the picture of the skin.
    short.data = parts["hair"].data.copy()
    short.name = "short"
    sc.collection.objects.link(short)
    bm = bmesh.new()
    bm.from_mesh(short.data)
    bm.verts.ensure_lookup_table()
    P = points(parts["hair"]).reshape(-1, ALONG * 3, 3)
    EAR = ((abs(P[..., 0]) > .072) & (P[..., 1] > -.03) & (P[..., 1] < .04) & (P[..., 2] > 1.56) & (P[..., 2] < 1.645)).any(1)  # Hairs that would lie on his ears.
    off = np.repeat(EAR | (np.arange(len(P)) < CLUMPS * PER), ALONG * 3)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if off[v.index]], context="VERTS")
    bm.to_mesh(short.data)
    bm.free()
    parts["short"] = short
pr = bpy.context.preferences.addons["cycles"].preferences
pr.compute_device_type = "OPTIX"
pr.get_devices()
for d in pr.devices:
    d.use = d.type == "OPTIX"
sc.cycles.device = "GPU"
sc.render.bake.margin = 12


def new_mat(o, name, kinds, size):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = name == "Skin"
    imgs = {}
    for k in kinds:
        i = bpy.data.images.new(name.lower() + "_" + k, size, size, alpha=False)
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


def mend(a):
    """Where a ray met nothing the picture is black: those spots take the colour from beside them."""
    high, wide = a.shape[:2]
    a = a.reshape(-1, 4).copy()
    gone = a[:, :3].max(1) < .004
    left = np.flatnonzero(gone)
    for _ in range(12):
        near = np.stack([(left + d) % len(a) for d in (1, -1, wide, -wide)], 1)
        there = ~gone[near]
        n = there.sum(1)
        now = n > 0
        a[left[now]] = (a[near[now]] * there[now][..., None]).sum(1) / n[now][:, None]
        gone[left[now]] = False
        left = left[~now]
    a = a.reshape(high, wide, 4)
    a[..., 3] = 1
    return a


def put(i, a):
    i.pixels.foreach_set(a.astype(np.float32).ravel())
    i.update()
    i.pack()
    i.file_format = "PNG" if i.name.startswith("hair") else "JPEG"


# The clothes bake from one object: twenty take five times as long.
names = [n for n in parts if n not in SKIN + FUZZY + ["hair", "short"]]
dressed = [parts[n] for n in names]
for o in dressed:
    only(o)
    bpy.ops.object.modifier_remove(modifier="Armature")
only(*dressed)
bpy.ops.object.join()
for n in names:
    del parts[n]
dressed[0].name = "worn"
parts["worn"] = dressed[0]
for o in parts.values():
    o.hide_render = False
for o, src, fuzzy in ((skin, ["body"], [n for n in FUZZY + ["short"] if n in parts]), (wear, ["worn"], [])):
    m, im = new_mat(o, o.name, ("color", "normal", "rough", "shade"), 2048 if o == skin else SIZE)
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
    c, s = mend(pixels(im["color"][0])), pixels(im["shade"][0])
    s[s[..., 0] < .004] = 1  # Eyes, teeth and crumbs get no light at all in this pass, so none is taken from them.
    c[..., :3] *= (.62 + .38 * np.clip(s[..., :3], 0, 1))  # Folds and corners stay dark in flat light.
    c[..., 3] = 1
    put(im["color"][0], c)
    put(im["normal"][0], mend(pixels(im["normal"][0])))
    put(im["rough"][0], mend(pixels(im["rough"][0])))
    if o == skin:
        for k in ("normal", "rough"):
            im[k][0].scale(1024, 1024)
            im[k][0].pack()
    else:
        im["rough"][0].scale(512, 512)
        im["rough"][0].pack()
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

# ------------------------------------------------------------------------------------------------- hair
hairs = []
if WHO == "frank":
    # One picture with see-through strands: six long strips above, six tufts below. Strips of mesh carry it.
    S = 1024
    STRIPS = 6
    TALL = .75  # The share of the picture the long strips take.
    DARK = np.array([.0150, .0103, .0086])
    hair_col = np.zeros((S, S, 3), np.float32) + DARK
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
            tone = DARK * rng.uniform(.5, 2.1)
            for d in range(-4, 5):
                xi = np.clip(np.round(c).astype(int) + d, x0, x1 - 1)
                m = np.abs(xi - c) <= r_
                hair_a[y[m], xi[m]] = 1
                hair_col[y[m], xi[m]] = tone * (1 - .35 * np.abs(xi - c)[m, None] / np.maximum(r_[m, None], .5))


    sw = S // STRIPS
    cutoff = int(S * (1 - TALL))
    for i in range(STRIPS):
        draw(i * sw + 3, (i + 1) * sw - 3, cutoff + 6, S - 1, 34 - 4 * (i % 3), 2.6, .22, .6)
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
    HEAD = np.array(rig.data.bones["DEF-head"].head_local) + [0, .01, .09]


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


    H = strands("hair", ALONG)[:CLUMPS * PER].reshape(CLUMPS, PER, ALONG, 3)
    C = np.concatenate([H.mean(1), H[::3, :6].mean(1)])
    C[:, 1:-1] = (C[:, :-2] + C[:, 1:-1] * 2 + C[:, 2:]) / 4  # Without the smallest kinks.
    hair = strips(along(C, [0, .2, .45, .72, 1]), rng.uniform(.0062, .0108, len(C)), [.8, 1, 1.1, 1, .7], "Hair", True, 42)
    U = strands("hair", ALONG)[CLUMPS * PER:][~EAR[CLUMPS * PER:]]
    pick = rng.choice(len(U), 900, replace=False)  # Tufts underneath close the gaps.
    under = strips(along(U[pick], [0, .5, 1]), rng.uniform(.005, .009, len(pick)), [.9, 1, 1], "Under", False, 35)
    hairs = [hair, under]

# ------------------------------------------------------------------------------------------------- one body
only(skin, wear, *hairs)
bpy.ops.object.join()
skin.name = skin.data.name = "Body"
for o in [o for o in bpy.data.objects if o not in (skin, rig)]:
    bpy.data.objects.remove(o)
skin.data.validate()
skin.parent = rig
skin.modifiers.clear()
skin.modifiers.new("Armature", "ARMATURE").object = rig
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
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_image_format="AUTO", export_jpeg_quality=92, export_animations=False, export_morph=False,
                          export_skins=True, export_yup=True, export_tangents=False, export_vertex_color="NONE")
shutil.rmtree(TMP)
say("written", tris(skin))
