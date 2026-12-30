"""Dedede's hammer with the jet engine that hides in it, after the one in Super Smash Bros. Brawl and Ultimate. The wood is that of assets/weapons/dedede_hammer.glb.
  blender -b --factory-startup --python tools/import/make_jet_hammer.py -- assets/weapons [picture.png]
Parts, moved by src/roster/parts/jet_hammer.gd: Front (stays shut, with the handle), Stave0-7 (hinged at the front, local X points outward), Engine, Fan, Nozzle1-3
(one inside the other, slide out along +Y of the game). Same place and size as the hammer, so one can be swapped for the other."""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0])
MID = Vector((0, -.915, 0))  # The middle of the barrel. Its axis is Blender's Z.
HINGE = -.3
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, "dedede_hammer.glb"))
src = next(o for o in bpy.data.objects if o.type == "MESH")
src.data.transform(src.matrix_world)
wood = src.data.materials[0]


def mat(name, color, metal, rough, glow=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


DARK, IRON, STEEL = mat("engine_dark", (.035, .038, .05), .6, .5), mat("engine_iron", (.12, .125, .15), .8, .42), mat("nozzle", (.055, .06, .075), .6, .4)
RING = mat("ring", (.42, .45, .51), .85, .3)
RED, INNER, BRASS = mat("stripe", (.95, .05, .22), 0, .45, 1.6), mat("inner", (.02, .018, .022), .3, .8), mat("copper", (.55, .25, .09), .8, .36)


def put(name, bm, mats, at=MID, turn=0.0, angle=38):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(angle))
    o = bpy.data.objects.new(name, me)
    o.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z")
    bpy.context.collection.objects.link(o)
    return o


def lathe(bm, points, m=0, n=36):
    """points: (radius, along the axis), from the outside bottom on round."""
    rings = [[bm.verts.new((r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n), z)) for i in range(n)] for r, z in points]
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            f = bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
            f.material_index = m


def box(bm, at, size, turn, m=0, bevel=.012):
    """at: (outward, sideways, along the axis), turned round the axis."""
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1, matrix=Matrix.Rotation(turn, 4, "Z") @ Matrix.Translation(at) @ Matrix.Diagonal((*size, 1)))
    if bevel:
        bmesh.ops.bevel(t, geom=list(t.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    for f in t.faces:
        f.material_index = m
    me = bpy.data.meshes.new("t")
    t.to_mesh(me)
    t.free()
    bm.from_mesh(me)


def pipe(bm, path, r, m, n=10):
    """A tube along points."""
    last = None
    for k, p in enumerate(path):
        p = Vector(p)
        way = (Vector(path[min(k + 1, len(path) - 1)]) - Vector(path[max(k - 1, 0)])).normalized()
        q = way.to_track_quat("Z", "Y")
        ring = [bm.verts.new(p + q @ Vector((r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n), 0))) for i in range(n)]
        if last:
            for i in range(n):
                f = bm.faces.new((last[i], last[(i + 1) % n], ring[(i + 1) % n], ring[i]))
                f.material_index = m
        last = ring


# --- The wood: the shut front with the handle, and eight staves cut out of the rest.
whole = bmesh.new()
whole.from_mesh(src.data)
bmesh.ops.remove_doubles(whole, verts=whole.verts, dist=.0005)
seen, barrel = set(), set()
for v in whole.verts:  # The biggest piece is the barrel, the other one the handle.
    if v not in seen:
        piece, todo = set(), [v]
        while todo:
            w = todo.pop()
            if w not in piece:
                piece.add(w)
                todo += [e.other_vert(w) for e in w.link_edges]
        seen |= piece
        if len(piece) > len(barrel):
            barrel = piece
keep = [v.index for v in barrel]


def part_of(which):
    bm = bmesh.new()
    bm.from_mesh(whole_me)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.index in inside) != which], context="VERTS")
    bmesh.ops.translate(bm, verts=bm.verts, vec=-MID)
    return bm


whole.verts.index_update()
inside = {v.index for v in barrel}
whole_me = bpy.data.meshes.new("whole")
whole.to_mesh(whole_me)


def cut(bm, co, no):
    """Away with everything on the side no points to."""
    bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=co, plane_no=no, clear_outer=True)


front = part_of(True)
cut(front, (0, 0, HINGE), (0, 0, 1))
handle = part_of(False)
me = bpy.data.meshes.new("t")
handle.to_mesh(me)
front.from_mesh(me)
put("Front", front, [wood])
for i in range(8):
    a = math.tau * (i + .5) / 8
    s = part_of(True)
    cut(s, (0, 0, HINGE), (0, 0, -1))
    bmesh.ops.delete(s, geom=[f for f in s.faces if f.normal.z > .8], context="FACES")
    for side in (-1, 1):
        b = a + side * math.tau / 16
        cut(s, (0, 0, 0), Vector((-math.sin(b), math.cos(b), 0)) * side)
    bmesh.ops.triangulate(s, faces=s.faces)
    r = max(Vector((v.co.x, v.co.y)).length for v in s.verts if v.co.z < HINGE + .01)
    at = Vector((math.cos(a) * r, math.sin(a) * r, HINGE))
    bmesh.ops.translate(s, verts=s.verts, vec=-at)
    bmesh.ops.rotate(s, verts=s.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(-a, 3, "Z"))
    bmesh.ops.recalc_face_normals(s, faces=s.faces)
    if sum(f.normal.x for f in s.faces) < 0:
        bmesh.ops.reverse_faces(s, faces=s.faces)
    bmesh.ops.solidify(s, geom=list(s.faces), thickness=.045)
    put("Stave%d" % i, s, [wood], MID + at, a)
bpy.data.objects.remove(src)

# --- The engine: a dark block with a collar, cooling fins, silver cylinders, copper pipes and a warning stripe.
e = bmesh.new()
lathe(e, [(.02, -.34), (.40, -.34), (.40, -.2), (.35, -.17), (.35, -.02), (.385, 0), (.385, .06), (.345, .08), (.345, .2), (.37, .22), (.37, .3), (.33, .32), (.28, .32), (.26, .1), (.02, .1)], 0)
for k in range(4):
    z = -.155 + k * .034
    lathe(e, [(.34, z), (.385, z), (.385, z + .014), (.34, z + .014)], 1)
for k in range(12):
    box(e, (.388, 0, .03), (.02, .03, .03), math.tau * k / 12, 2, .006)
for k in range(4):
    a = math.tau * (k + .5) / 4
    box(e, (.37, 0, .15), (.1, .17, .15), a, 1, .018)
    box(e, (.425, 0, .15), (.02, .11, .035), a, 3 if k % 2 else 2, .005)
    box(e, (.425, 0, .195), (.02, .11, .02), a, 3 if k % 2 else 1, .004)
    box(e, (.425, 0, .105), (.02, .11, .02), a, 3 if k % 2 else 1, .004)
    b = a + math.tau / 8
    for d in (-.09, .09):
        c, s_ = math.cos(b + d * 1.6), math.sin(b + d * 1.6)
        pipe(e, [(c * r, s_ * r, z) for r, z in ((.33, -.19), (.40, -.18), (.425, -.13), (.425, .16), (.415, .23), (.36, .26))], .02, 4 if d < 0 else 2)
put("Engine", e, [DARK, IRON, RING, RED, BRASS])
fan = bmesh.new()
lathe(fan, [(.095, 0), (.09, .05), (.05, .1), (.001, .115)], 0, 20)
for k in range(9):
    box(fan, (.17, 0, .02), (.2, .075, .012), math.tau * k / 9, 0, 0)
put("Fan", fan, [IRON], MID + Vector((0, 0, .13)))

# --- The nozzle: three ribbed pieces, each wider than the one before.
for k, (r, wide) in enumerate([(.31, .345), (.35, .39), (.395, .45)]):
    n, long = bmesh.new(), .29
    out = [(r - .02, 0)]
    for i in range(4):
        z, q = i / 4 * long, r + (wide - r) * i / 4
        out += [(q, z + .004), (q + .034, z + .018), (q + .034, z + .046), (q + .004, z + .064)]
    out += [(wide + .02, long - .012), (wide + .03, long), (wide + .012, long + .012)]
    lathe(n, out, 0, 44)
    n.faces.index_update()
    for f in n.faces:  # The top of every other rib shines.
        if (f.index // 44) % 8 == 2:
            f.material_index = 2
    lathe(n, [(wide + .012, long + .012), (wide - .012, long), (r - .02, 0)], 1, 44)
    put("Nozzle%d" % (k + 1), n, [STEEL, INNER, RING], MID + Vector((0, 0, .0)))

for o in bpy.data.objects:
    o.select_set(o.type == "MESH")
tris = 0
for o in bpy.context.selected_objects:
    o.data.calc_loop_triangles()
    tris += len(o.data.loop_triangles)
print("INFO triangles", tris)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "dedede_jet_hammer.glb"), export_format="GLB", use_selection=True)

if len(ARGS) > 1:  # A look at it, opened.
    for o in bpy.data.objects:
        if o.name.startswith("Stave"):
            o.matrix_world = o.matrix_world @ Matrix.Rotation(math.radians(26 + int(o.name[5]) * 7 % 12), 4, "Y")
        if o.name.startswith("Nozzle"):
            o.location.z += [.22, .42, .62][int(o.name[6]) - 1]
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x, s.render.resolution_y = 1100, 700
    s.world = bpy.data.worlds.new("w")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .65, 1)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (.7, .5, .3)
    s.collection.objects.link(sun)
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    s.collection.objects.link(c)
    s.camera = c
    c.location = (3.6, -2.6, 1.8)
    c.rotation_euler = (Vector((0, -.8, .25)) - c.location).to_track_quat("-Z", "Y").to_euler()
    s.render.filepath = os.path.abspath(ARGS[1])
    bpy.ops.render.render(write_still=True)
