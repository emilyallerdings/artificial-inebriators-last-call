"""Makes Frank's short black pistol from nothing: assets/weapons/frank_pistol.glb (he has two).
  blender -b --factory-startup --python tools/import/make_frank_pistol.py -- assets/weapons/frank_pistol.glb
Rules for guns: muzzle along +Z of the game, grip at the origin. Real size in metres; the game makes it a little bigger."""
import math
import sys

import bmesh
import bpy

OUT = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, metal, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    return m


STEEL = mat("slide", (.035, .037, .042), .6, .38)
POLY = mat("frame", (.016, .016, .018), .0, .62)
BARE = mat("barrel", (.42, .42, .44), .9, .3)
HOLE = mat("hole", (.001, .001, .001), .0, 1.0)
DOT = mat("dot", (.85, .85, .8), .0, .5)


def side(name, points, wide, m, bevel=.0022, x=0.0):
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
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(35))
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def box(name, z0, z1, y0, y1, wide, m, bevel=.0015, x=0.0):
    return side(name, [(z0, y0), (z1, y0), (z1, y1), (z0, y1)], wide, m, bevel, x)


def rod(name, z0, z1, y, r, m):
    n = 20
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=z1 - z0, location=(0, -(z0 + z1) / 2, y), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.object
    o.name = name
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = len(p.vertices) == 4


side("slide", [(-.056, .046), (.132, .046), (.136, .052), (.133, .074), (-.052, .074), (-.057, .068)], .027, STEEL, .003)
side("frame", [(-.05, .03), (.06, .029), (.122, .033), (.126, .047), (-.052, .047), (-.062, .042)], .024, POLY)
side("grip", [(-.052, .036), (.004, .034), (-.004, .012), (-.022, -.078), (-.07, -.072), (-.05, .002)], .029, POLY, .005)
side("magazine", [(-.02, -.079), (-.018, -.087), (-.072, -.081), (-.071, -.073)], .031, POLY)
for i in range(6):  # Ribs along the front and the sides of the grip.
    y = -.06 + i * .0135
    z = -.0185 + (y + .078) * .2
    side("rib%d" % i, [(z - .03, y), (z, y), (z, y + .005), (z - .03, y + .005)], .0305, POLY, .001)
side("guard", [(.0, .03), (.056, .03), (.058, .004), (.05, -.002), (.0, .002), (-.004, .006), (.0, .0085), (.047, .0055), (.0515, .009), (.05, .027), (.0, .027)], .011, POLY, .001)
side("trigger", [(.016, .03), (.024, .03), (.026, .016), (.022, .008), (.019, .009), (.02, .017)], .006, STEEL, .0008)
rod("barrel", .1, .1385, .0615, .0074, BARE)
rod("bore", .13, .1392, .0615, .0048, HOLE)
box("port", .018, .054, .0595, .0752, .0225, BARE, .001, -.0032)
for i in range(6):
    z = -.046 + i * .0062
    side("groove%d" % i, [(z, .05), (z + .0028, .05), (z + .0052, .071), (z + .0024, .071)], .0276, HOLE, 0)
box("rail", .072, .112, .026, .031, .018, POLY)
box("back_sight", -.05, -.041, .074, .0795, .019, STEEL, .001)
box("notch", -.0505, -.0405, .0765, .08, .004, HOLE, 0)
box("front_sight", .119, .126, .074, .0795, .004, STEEL, .0008)
for x in (-.006, .006):
    box("dot", -.0508, -.05, .0758, .0785, .0027, DOT, 0, x)
box("release", -.03, -.004, .0425, .047, .0275, STEEL, .001)

for o in bpy.data.objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["slide"]
bpy.ops.object.join()
o = bpy.context.object
o.name = "frank_pistol"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
o.data.calc_loop_triangles()
print("INFO", len(o.data.loop_triangles), "triangles", tuple(o.dimensions))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True)
