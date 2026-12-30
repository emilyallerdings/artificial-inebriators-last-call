"""Makes the Spy's things from nothing, after the ones in Team Fortress 2: butterfly knife, revolver, his watch, and a folder with photographs.
  blender -b --factory-startup --python tools/import/make_spy_tools.py -- assets/weapons
Held things point along +Z of the game, their grip is at the origin, up is +Y. Metres."""
import math
import os
import sys

import bmesh
import bpy

OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1])


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, metal, rough, glow=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


def side(points, wide, m, bevel=.0015, x=0.0):
    """A shape seen from the side, points (ahead, up), pulled out to a width."""
    bm = bmesh.new()
    a = [bm.verts.new((x - wide / 2, -z, y)) for z, y in points]
    b = [bm.verts.new((x + wide / 2, -z, y)) for z, y in points]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(points)
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    me = bpy.data.meshes.new("part")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(35))
    ob = bpy.data.objects.new("part", me)
    bpy.context.collection.objects.link(ob)
    return ob


def box(z0, z1, y0, y1, wide, m, bevel=.0015, x=0.0):
    return side([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], wide, m, bevel, x)


def rod(z0, z1, y, r, m, x=0.0, n=20, r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if r2 is None else r2, depth=z1 - z0, location=(x, -(z0 + z1) / 2, y), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.object
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = len(p.vertices) == 4
    return o


def post(x, z, y0, y1, r, m, n=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=y1 - y0, location=(x, -z, (y0 + y1) / 2))
    o = bpy.context.object
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = len(p.vertices) == 4
    return o


def save(name):
    for o in bpy.data.objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = bpy.data.objects[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = o.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.calc_loop_triangles()
    print("INFO", name, len(o.data.loop_triangles), "triangles", tuple(round(v, 3) for v in o.dimensions))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True)


# --- The butterfly knife, open: two handles side by side with a row of holes, and a blade with a clipped point.
fresh()
STEEL, EDGE, DARK, HOLE = mat("steel", (.42, .43, .46), .8, .32), mat("edge", (.78, .8, .84), .85, .2), mat("grey", (.16, .165, .18), .7, .4), mat("hole", (.01, .01, .012), 0, 1)
for y in (-.0085, .0085):
    side([(-.075, y - .0065), (.062, y - .0075), (.066, y), (.062, y + .0075), (-.075, y + .0065), (-.08, y)], .014, STEEL, .0022)
    for i in range(5):
        z = -.056 + i * .024
        for x in (-.0072, .0072):
            box(z, z + .013, y - .0032, y + .0032, .0008, HOLE, 0, x)
box(-.086, -.074, -.004, .004, .008, DARK, .001)
rod_at = [(.064, -.0085), (.064, .0085)]
for z, y in rod_at:
    side([(z - .005, y - .005), (z + .005, y - .005), (z + .005, y + .005), (z - .005, y + .005)], .0175, DARK, .002)
side([(.06, -.011), (.17, -.0125), (.205, -.006), (.228, .009), (.178, .0125), (.06, .0125)], .0042, STEEL, .0012)
side([(.075, -.014), (.17, -.0155), (.207, -.0085), (.23, .0085), (.2, -.0035), (.17, -.0105), (.075, -.0105)], .0016, EDGE, .0004)
save("spy_knife")

# --- The revolver: a long heavy barrel with a rib, a fat cylinder, a wooden grip.
fresh()
GUN, SHINE, WOOD, BRASS = mat("gun", (.09, .095, .11), .75, .36), mat("shine", (.36, .37, .4), .85, .28), mat("wood", (.16, .065, .03), 0, .5), mat("brass", (.62, .42, .14), .8, .32)
HOLE = mat("hole", (.002, .002, .002), 0, 1)
side([(-.05, .03), (.02, .024), (.1, .03), (.104, .046), (.098, .094), (-.02, .094), (-.045, .08), (-.06, .055)], .026, GUN, .004)
rod(.095, .268, .079, .0125, GUN)
rod(.262, .2705, .079, .0148, GUN)
rod(.25, .2712, .079, .0066, HOLE)
rod(.098, .235, .055, .0078, SHINE)
side([(.095, .055), (.25, .06), (.25, .079), (.095, .079)], .013, GUN, .003)
box(-.018, .264, .0885, .0965, .0105, GUN, .0015)
for i in range(9):
    box(.105 + i * .016, .112 + i * .016, .0962, .0985, .0108, SHINE, .0006)
side([(.24, .096), (.262, .096), (.256, .109), (.25, .109)], .004, GUN, .001)
box(-.018, -.009, .096, .1045, .02, GUN, .001)
rod(.012, .072, .0655, .0268, SHINE, 0, 24)
for i in range(6):
    a = math.pi / 3 * i + math.pi / 6
    rod(.02, .0735, .0655 + math.sin(a) * .0245, .0062, GUN, math.cos(a) * .0245, 10)
    a += math.pi / 6
    rod(.0085, .0125, .0655 + math.sin(a) * .0165, .0062, BRASS, math.cos(a) * .0165, 12)
side([(-.044, .078), (-.03, .086), (-.05, .112), (-.066, .114), (-.062, .104), (-.052, .096)], .009, SHINE, .0015)
side([(-.052, .06), (-.012, .034), (-.018, .006), (-.036, -.055), (-.05, -.074), (-.088, -.068), (-.084, -.03), (-.066, .02)], .03, WOOD, .007)
for x in (-.0155, .0155):
    post_z = -.05
    side([(post_z - .008, -.012), (post_z, -.02), (post_z + .008, -.012), (post_z, -.004)], .0015, BRASS, .0004, x)
side([(-.014, .028), (.05, .03), (.054, .004), (.044, -.006), (.004, -.004), (-.014, .008), (-.008, .012), (.006, .002), (.042, .0), (.0485, .006), (.045, .025), (-.014, .024)], .009, GUN, .001)
side([(.012, .028), (.022, .028), (.025, .014), (.019, .005), (.016, .006), (.0175, .015)], .006, SHINE, .0008)
save("spy_revolver")

# --- The folder, shut: brown card with a tab, sheets sticking out, a red stamp. It lies on its back.
fresh()
CARD, SHEET, STAMP = mat("card", (.62, .42, .2), 0, .8), mat("sheet", (.86, .85, .8), 0, .8), mat("stamp", (.55, .03, .03), 0, .7)
box(-.17, .17, 0, .004, .25, CARD, .001)
box(-.155, .176, .004, .012, .235, SHEET, .001)
box(-.17, .17, .012, .016, .25, CARD, .001)
box(-.1, 0, 0, .004, .29, CARD, .001)
box(.03, .085, .016, .017, .15, STAMP, 0)
box(-.02, .005, .016, .017, .19, STAMP, 0)
save("spy_folder")

# --- The invisibility watch: flat on top of the wrist, the strap goes round. +Y is out of the back of the hand.
fresh()
GOLD, GLASS, LEATHER = mat("gold", (.72, .5, .18), .85, .28), mat("dial", (.75, .95, .85), 0, .2, .5), mat("leather", (.05, .03, .02), 0, .6)
bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=.043, depth=.026, rotation=(math.pi / 2, 0, 0))
bpy.context.object.data.materials.append(LEATHER)
post(0, 0, .036, .05, .021, GOLD, 24)
post(0, 0, .049, .052, .017, GLASS, 24)
save("spy_watch")

# --- The photographs, four next to each other: a heart, a candlelit dinner for two, a walk at sunset, a rose. Nothing to see here.
import numpy as np

n = 160
y, x = np.mgrid[0:n, 0:n] / (n - 1.0)
y = 1 - y


def paint(a, where, color):
    a[where] = color


def person(a, cx, base, tall, color):
    paint(a, (x - cx) ** 2 + (y - base - tall) ** 2 < .058 ** 2, color)
    paint(a, ((x - cx) / .085) ** 2 + ((y - base) / (tall - .04)) ** 2 < 1, color)


def sheet(k):
    a = np.zeros((n, n, 3)) + (.5, .1, .16)
    a *= (1.15 - .9 * ((x - .5) ** 2 + (y - .5) ** 2))[..., None]
    dark = (.07, .02, .04)
    if k == 0:
        u, v = (x - .5) * 3.1, (y - .54) * 3.1
        paint(a, (u * u + v * v - 1) ** 3 - u * u * v ** 3 < 0, (.95, .3, .42))
    if k == 1:
        glow = np.exp(-((x - .5) ** 2 + (y - .55) ** 2) * 14)[..., None]
        a = a * .6 + glow * np.array((1, .62, .2))
        person(a, .24, .3, .36, dark)
        person(a, .76, .3, .33, dark)
        paint(a, (y < .32) & (abs(x - .5) < .36), (.8, .76, .72))
        paint(a, (abs(x - .5) < .014) & (y > .3) & (y < .5), (.95, .92, .85))
        paint(a, ((x - .5) / .016) ** 2 + ((y - .535) / .034) ** 2 < 1, (1, .9, .4))
    if k == 2:
        a = np.stack([.95 - .3 * y, .5 - .25 * y, .25 + .3 * y], -1)
        paint(a, ((x - .5) ** 2 + (y - .42) ** 2 < .17 ** 2), (1, .86, .45))
        paint(a, y < .3, (.3, .12, .2))
        person(a, .42, .28, .3, dark)
        person(a, .58, .28, .27, dark)
    if k == 3:
        paint(a, (abs(x - .5 + .05 * np.sin(y * 7)) < .014) & (y < .55), (.12, .3, .1))
        t = np.arctan2(y - .64, x - .5)
        r = np.hypot(x - .5, y - .64)
        paint(a, r < .17 + .018 * np.cos(5 * t), (.85, .08, .14))
        paint(a, (np.sin(t * 2 + r * 60) > .55) & (r < .15), (.5, .02, .07))
    edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) < .06
    paint(a, edge, (.93, .91, .87))
    return a


a = np.concatenate([sheet(k) for k in range(4)], 1)[::-1]
im = bpy.data.images.new("photos", n * 4, n)
im.pixels = np.concatenate([a, np.ones(a.shape[:2] + (1,))], -1).astype(np.float32).ravel()
im.filepath_raw, im.file_format = os.path.join(OUT, "spy_photos.png"), "PNG"
im.save()
