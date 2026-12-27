"""Models Flowery's friend: an orange mouse behind a boxing glove as big as himself.
  blender -b --factory-startup --python tools/import/make_glove_mouse.py -- assets/npc/glove_mouse.glb
Faces +Z in the game, feet at the origin, about 1.1 m to the tips of the ears. Moving parts are nodes of their own: Body, Head,
Tail, Foot_L, Foot_R, Arm_L, Glove. Dark outlines like Flowery's: a shell turned inside out round every part."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

OUT = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)


def paint(name, hexa, rough=0.85):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = True
    c = [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Roughness"].default_value = rough
    return m


FUR, DARK, CREAM, PINK = paint("fur", "F28A1E"), paint("fur_dark", "C4600F"), paint("cream", "FFE2B0"), paint("pink", "F59A9A")
RED, SHADE, WHITE, BLACK = paint("glove", "D9202B", 0.5), paint("glove_dark", "9C1220", 0.55), paint("white", "F6F2EA"), paint("ink", "17120F")


def ball(mat, at, size, turn=(0, 0, 0), seg=14, rings=9):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=1, location=at, rotation=[math.radians(t) for t in turn])
    return done(mat, size)


def tube(mat, a, b, r1, r2, sides=10):
    a, b = Vector(a), Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2, depth=(b - a).length, location=(a + b) / 2, rotation=(b - a).to_track_quat("Z", "Y").to_euler())
    return done(mat, (1, 1, 1))


def done(mat, size):
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.materials.append(mat)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    return o


def node(name, pivot, parts, parent=None, thick=0.014):
    """Joins parts, adds the outline and moves the origin to the pivot."""
    shells = []
    for o in parts:
        if o.get("bare"):
            continue
        s = o.copy()
        s.data = o.data.copy()
        bpy.context.scene.collection.objects.link(s)
        s.data.materials.clear()
        s.data.materials.append(BLACK)
        for v, n in [(v, v.normal.copy()) for v in s.data.vertices]:
            v.co += n * thick
        s.data.flip_normals()
        shells.append(s)
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts + shells:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = parts[0]
    o.name = o.data.name = name
    o.data.transform(Matrix.Translation(-Vector(pivot)))
    o.location = Vector(pivot) - (parent.location if parent else Vector())
    o.parent = parent
    return o


def bare(o):
    o["bare"] = True
    return o


# Blender: he looks toward -Y; his left is +X.
body = node("Body", (0, 0, 0.16), [ball(FUR, (0, 0.02, 0.36), (0.19, 0.17, 0.24)), bare(ball(CREAM, (0, -0.035, 0.34), (0.145, 0.13, 0.185)))])
bpy.context.view_layer.update()
ears = []
for s in (-1, 1):
    ears += [ball(FUR, (s * 0.21, 0.03, 0.93), (0.155, 0.045, 0.16), (0, s * 14, 0)), bare(ball(PINK, (s * 0.21, 0.0, 0.93), (0.112, 0.04, 0.116), (0, s * 14, 0)))]
face = [ball(FUR, (0, -0.01, 0.72), (0.2, 0.185, 0.175)), ball(CREAM, (0, -0.17, 0.665), (0.095, 0.1, 0.07)), bare(ball(PINK, (0, -0.272, 0.69), (0.034, 0.026, 0.026), seg=8, rings=6)),
        bare(ball(WHITE, (0, -0.225, 0.6), (0.03, 0.02, 0.034), seg=6, rings=4)), ball(FUR, (0.02, -0.03, 0.905), (0.05, 0.05, 0.075), (18, 0, 10), 6, 5)]
for s in (-1, 1):
    face += [bare(ball(WHITE, (s * 0.082, -0.15, 0.775), (0.052, 0.035, 0.066))), bare(ball(BLACK, (s * 0.074, -0.182, 0.77), (0.024, 0.014, 0.036), seg=8, rings=6)),
             bare(tube(BLACK, (s * 0.035, -0.188, 0.845), (s * 0.145, -0.15, 0.872), 0.017, 0.012, 5))]  # Cross eyebrows.
    face += [bare(tube(BLACK, (s * 0.07, -0.22, 0.665 + d * 0.012), (s * 0.26, -0.2, 0.665 + d * 0.05), 0.005, 0.003, 4)) for d in (-1, 0.6)]
head = node("Head", (0, 0, 0.58), ears + face, body)
pts = [(0, 0.17, 0.24), (0.02, 0.32, 0.2), (0.0, 0.46, 0.27), (-0.06, 0.55, 0.42), (-0.05, 0.56, 0.58), (0.02, 0.52, 0.68)]
node("Tail", pts[0], [tube(PINK, a, Vector(b) + (Vector(b) - Vector(a)) * 0.12, 0.034 - i * 0.004, 0.03 - i * 0.004, 8) for i, (a, b) in enumerate(zip(pts, pts[1:]))], body, 0.009)
for s, n in ((1, "Foot_L"), (-1, "Foot_R")):
    node(n, (s * 0.09, 0, 0.17), [tube(FUR, (s * 0.09, 0.01, 0.19), (s * 0.1, 0.01, 0.05), 0.055, 0.045, 8), ball(PINK, (s * 0.105, -0.06, 0.045), (0.068, 0.125, 0.045), seg=10, rings=6)])
node("Arm_L", (0.16, 0, 0.47), [tube(FUR, (0.15, 0, 0.47), (0.27, -0.08, 0.36), 0.045, 0.035, 8), ball(PINK, (0.285, -0.095, 0.345), (0.05, 0.05, 0.05), seg=8, rings=6)], body, 0.01)
# The glove points along the arm: straight ahead of his right shoulder.
S = Vector((-0.17, 0, 0.47))
node("Glove", S, [tube(FUR, S, S + Vector((0, -0.2, 0)), 0.045, 0.05, 8), tube(WHITE, S + Vector((0, -0.17, 0)), S + Vector((0, -0.29, 0)), 0.125, 0.15, 14), tube(SHADE, S + Vector((0, -0.28, 0)), S + Vector((0, -0.34, 0)), 0.15, 0.17, 14),
                  ball(RED, S + Vector((0, -0.55, 0.02)), (0.265, 0.27, 0.25), seg=18, rings=12), ball(RED, S + Vector((0, -0.62, -0.09)), (0.235, 0.2, 0.17), seg=16, rings=10),
                  ball(RED, S + Vector((0.2, -0.5, 0.1)), (0.095, 0.17, 0.095), (0, 0, 14), 12, 8), bare(ball(WHITE, S + Vector((-0.12, -0.6, 0.215)), (0.055, 0.07, 0.02), (0, -28, 20), 10, 6))], body, 0.018)
n = 0
for o in bpy.data.objects:
    o.data.calc_loop_triangles()
    n += len(o.data.loop_triangles)
print("INFO triangles", n)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", export_animations=False, export_yup=True)
