"""The bird the Roaring Knight turns into (E), after the "Fly" frames of his sprite sheet: a long black streak of feathers with a beak and antlers.
  blender -b --factory-startup --python tools/import/knight_bird.py -- assets/weapons/knight_bird.glb [folder for pictures]
Every feather is a spike of eight faces, black, with the same spike a little bigger and inside out as its line (see parts/knight_ink.gd).
Three objects: Body, WingL and WingR; the wings turn round their roots. Written with +X ahead, +Y left, +Z up; saved with +Z ahead."""
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT, *PICS = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
mats = []
for n, c in (("Black", 0.0), ("Outline", 1.0)):
    m = bpy.data.materials.new(n)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.004, 0.004, 0.006, 1) if c == 0 else (1, 1, 1, 1)
    b.inputs["Roughness"].default_value = 1.0
    b.inputs["Emission Color"].default_value = (c, c, c, 1)
    b.inputs["Emission Strength"].default_value = c
    mats.append(m)


def spike(b, a, z, wide, thick, at=0.35, up=(0, 0, 1)):
    """From a to z, widest `at` of the way along, `wide` across its up side."""
    a, z = Vector(a), Vector(z)
    along = (z - a).normalized()
    side = along.cross(Vector(up)).normalized()
    top = side.cross(along).normalized()
    mid = a.lerp(z, at)
    for shell in (False, True):
        g = 0.004 if shell else 0.0
        p = [b.verts.new(x) for x in (a - along * g, z + along * g, mid + side * (thick / 2 + g), mid + top * (wide / 2 + g), mid - side * (thick / 2 + g), mid - top * (wide / 2 + g))]
        faces = [b.faces.new((p[e], p[2 + i], p[2 + (i + 1) % 4])) for e in (0, 1) for i in range(4)]
        bmesh.ops.recalc_face_normals(b, faces=faces)
        if shell:
            bmesh.ops.reverse_faces(b, faces=faces)
        for f in faces:
            f.material_index = int(shell)
            f.smooth = shell


def part(name, spikes, root=(0, 0, 0)):
    b = bmesh.new()
    for s in spikes:
        spike(b, *s)
    me = bpy.data.meshes.new(name)
    b.to_mesh(me)
    b.free()
    for m in mats:
        me.materials.append(m)
    turn = Matrix.Rotation(math.radians(-90), 4, "Z")  # Ahead is -Y in Blender, which is +Z in the file.
    me.transform(Matrix.Translation(-Vector(root)))
    me.transform(turn)
    o = bpy.data.objects.new(name, me)
    o.location = turn @ Vector(root)
    bpy.context.scene.collection.objects.link(o)
    return o


body = [((1.45, 0, 0.0), (-0.9, 0, 0.1), 0.42, 0.34, 0.42),  # The trunk, and the beak at its end.
        ((1.0, 0, 0.1), (-1.5, 0, 0.3), 0.26, 0.2, 0.3), ((0.6, 0, 0.0), (-1.35, 0, -0.08), 0.26, 0.2, 0.3)]
for s in (1, -1):
    body += [((0.4, 0.05 * s, 0.1), (-1.25, 0.24 * s, 0.24), 0.2, 0.08, 0.4), ((0.4, 0.05 * s, 0.0), (-1.05, 0.2 * s, -0.24), 0.2, 0.08, 0.4),
             # The antlers lie back, three points each.
             ((0.92, 0.08 * s, 0.12), (0.5, 0.2 * s, 0.36), 0.06, 0.05, 0.4), ((0.72, 0.14 * s, 0.24), (0.78, 0.2 * s, 0.42), 0.05, 0.04, 0.3), ((0.6, 0.17 * s, 0.3), (0.34, 0.2 * s, 0.32), 0.05, 0.04, 0.3)]
parts = [part("Body", body)]
ROOT = (0.45, 0.12, 0.02)
for n, s in (("WingL", 1), ("WingR", -1)):
    feathers = []
    # [how far it sweeps out from straight back, how far down, how long, how wide]
    for out, down, long, wide in ((12, 3, 1.75, 0.36), (24, 10, 1.7, 0.44), (37, 18, 1.55, 0.5), (50, 27, 1.35, 0.5), (64, 36, 1.15, 0.44), (78, 38, 0.8, 0.32)):
        a, d = math.radians(out), math.radians(down)
        tip = Vector((-math.cos(a) * math.cos(d), s * math.sin(a) * math.cos(d), -math.sin(d))) * long
        r = Vector((ROOT[0], ROOT[1] * s, ROOT[2]))
        across = Vector((0, 0, 1)).cross(tip).normalized()  # Flat, so they lie next to each other.
        feathers.append((r + tip * 0.0, r + tip, wide, 0.05, 0.42, tuple(across)))
    parts.append(part(n, feathers, (ROOT[0], ROOT[1] * s, ROOT[2])))
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_animations=False, export_yup=True)

if PICS:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.25, .25, .3, 1)
    for m in mats:
        m.use_backface_culling = True
    sc.render.resolution_x, sc.render.resolution_y = 700, 420
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 3.6
    for n, d in (("side", (-1, 0, 0)), ("top", (0, .01, 1)), ("behind", (.3, 1, .5))):
        cam.location = Vector(d).normalized() * 10
        cam.rotation_euler = (-Vector(d)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = "%s/bird_%s.png" % (PICS[0], n)
        bpy.ops.render.render(write_still=True)
