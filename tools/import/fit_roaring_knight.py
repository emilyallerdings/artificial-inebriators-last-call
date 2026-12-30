"""Puts the Roaring Knight on the game's bones, and its swords into files of their own.
  blender -b --factory-startup --python tools/import/fit_roaring_knight.py -- RoaringKnightFRAUD.glb assets/fighters/roaring_knight.glb assets/weapons [folder for pictures]
The model stands with its arms down, faces the wrong way and has claws of one joint: the arms go up into a T, that becomes the rest pose, and
the bones get the game's names. Every part is there twice, once black and once as a slightly bigger white shell turned inside out: that is the
outline. It is a hair's breadth wide here; the shader in parts/knight_ink.gd makes it as wide as it has to be. The source isn't changed."""
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

SRC, OUT, WEAPONS, *PICS = sys.argv[sys.argv.index("--") + 1:]
TALL = 2.3  # Metres from the points of the legs to the tips of the antlers.
NAMES = {"spine": "DEF-hips", "spine.001": "DEF-spine.001", "spine.002": "DEF-spine.003", "spine.004": "DEF-head"}
for s in "LR":
    for a in ("shoulder", "upper_arm", "forearm", "hand", "thigh", "shin", "thumb.01", "thumb.02", "thumb.03", "f_index.01", "f_middle.01", "f_ring.01"):
        NAMES["%s.%s" % (a, s)] = "DEF-%s.%s" % (a, s)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
parts = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig]
knife = bpy.data.objects["Black Knife"]
rig.animation_data_clear()
for pb in rig.pose.bones:
    pb.matrix_basis = Matrix()
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)
bpy.context.view_layer.update()

MATERIALS = {"Material": "Black", "Material.001": "Outline", "Material.004": "Outline", "Material.002": "Black", "Material.003": "Eye"}
for m in list(bpy.data.materials):
    m.name = "was " + m.name
black, white, eye = (bpy.data.materials.new(n) for n in ("Black", "Outline", "Eye"))
for m, c in ((black, 0.0), (white, 1.0), (eye, 1.0)):
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.004, 0.004, 0.006, 1) if m == black else (1, 1, 1, 1)
    b.inputs["Roughness"].default_value = 1.0
    b.inputs["Emission Color"].default_value = (c, c, c, 1)
    b.inputs["Emission Strength"].default_value = c
    m.use_backface_culling = m != black
NEW = {"Black": black, "Outline": white, "Eye": eye}


def paint(o):
    for i, m in enumerate(o.data.materials):
        o.data.materials[i] = NEW[MATERIALS[m.name[4:]]]


def split(o, gone):
    """Leaves out the faces of a material."""
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.delete(b, geom=[f for f in b.faces if o.data.materials[f.material_index].name == gone], context="FACES")
    b.to_mesh(o.data)
    b.free()


def choose(*objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


for o in parts + [knife]:
    paint(o)

# Built like his sprites (the owner's wish: the same as in the game from the side): the head and its antlers bigger, the arms longer, the legs
# shorter, the spikes of the shoulders flatter. bone: [across, along].
BUILT = {"spine.004": (1.5, 1.5), "spine.002": (1.12, 1.0), "upper_arm": (0.95, 1.2), "forearm": (0.95, 1.2), "hand": (1.25, 1.25), "palm": (1.25, 1.25), "thumb": (1.25, 1.25), "f_": (1.25, 1.25),
         "thigh": (1.0, 0.9), "shin": (1.0, 0.92)}
FLATTER = 17  # Degrees.
for b in rig.data.bones:
    b.inherit_scale = "NONE"

# The arms go up, on every mesh, and then that is how it rests.
choose(rig)
bpy.ops.object.mode_set(mode="POSE")


def aim(name, want):
    pb = rig.pose.bones[name]
    have = (pb.tail - pb.head).normalized()
    r = have.rotation_difference(Vector(want)).to_matrix().to_4x4()
    at = Matrix.Translation(pb.head)
    pb.matrix = at @ r @ at.inverted() @ pb.matrix
    bpy.context.view_layer.update()


for pb in rig.pose.bones:
    for n, (across, along) in BUILT.items():
        if pb.name.startswith(n):
            pb.scale = (across, along, across)
bpy.context.view_layer.update()
for s, x in (("L", -1), ("R", 1)):
    pb = rig.pose.bones["shoulder." + s]
    at = Matrix.Translation(pb.head)
    pb.matrix = at @ Quaternion((0, 1, 0), math.radians(FLATTER * x)).to_matrix().to_4x4() @ at.inverted() @ pb.matrix
    bpy.context.view_layer.update()

for s, x in (("L", -1), ("R", 1)):  # Still facing +Y: its left is on -X.
    chain = rig.pose.bones["upper_arm." + s]
    straight = (rig.pose.bones["forearm." + s].tail - chain.head).normalized()
    at = Matrix.Translation(chain.head)
    chain.matrix = at @ Quaternion((0, 1, 0), math.radians(-90 * x) ).to_matrix().to_4x4() @ at.inverted() @ chain.matrix  # Turned as one, so the palms come out facing the floor.
    bpy.context.view_layer.update()
    for b in ("upper_arm.", "forearm.", "hand."):
        aim(b + s, (x, 0, 0))
    for b in ("thigh.", "shin."):
        aim(b + s, (0, 0, -1))
bpy.ops.object.mode_set(mode="OBJECT")
sword = next(o for o in parts if o.name == "Black Sword")
for o in parts:
    choose(o)
    for m in [m for m in o.modifiers if m.type == "ARMATURE"]:
        bpy.ops.object.modifier_apply(modifier=m.name)
choose(rig)
bpy.ops.object.mode_set(mode="POSE")
bpy.ops.pose.armature_apply()
bpy.ops.object.mode_set(mode="OBJECT")

# Turned round, to its size, points of the legs on the floor.
body = [o for o in parts if o != sword]
low = min((o.matrix_world @ v.co).z for o in body for v in o.data.vertices)
high = max((o.matrix_world @ v.co).z for o in body for v in o.data.vertices)
k = TALL / (high - low)
mid = rig.data.bones["spine"].head_local
fix = Matrix.Scale(k, 4) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Translation((-mid.x, -mid.y, -low))
for o in parts:
    o.parent = None
    o.data.transform(fix @ o.matrix_world)
    o.matrix_world = Matrix()
choose(rig)
rig.data.transform(fix @ rig.matrix_world)
rig.matrix_world = Matrix()
for b in rig.data.bones:
    if b.name in NAMES:
        b.name = NAMES[b.name]
print("INFO scale", round(k, 4), "low", round(low, 2), "high", round(high, 2))


def save(path, *objects):
    choose(*objects)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_animations=False, export_morph=True, export_morph_normal=True, export_morph_animation=False, export_skins=True, export_yup=True)


# The sword, held at the origin, blade ahead (+Z over there), flat side up. The one of the model is a pole with a wide point; his sprites show one
# broad blade with a slanted point and a hilt that forks at the end, so this one is cut out after them. [ahead, across], metres.
def cut_out(name, shapes, thick):
    b = bmesh.new()
    for shell in (False, True):
        for shape in shapes:
            grow = 0.004 if shell else 0.0
            rings = [[b.verts.new((x, -y, z)) for y, x in shape] for z in (-thick / 2 - grow, thick / 2 + grow)]
            n = len(shape)
            faces = [b.faces.new(rings[0][::-1]), b.faces.new(rings[1])] + [b.faces.new((rings[0][i], rings[0][(i + 1) % n], rings[1][(i + 1) % n], rings[1][i])) for i in range(n)]
            bmesh.ops.recalc_face_normals(b, faces=faces)
            if shell:
                bmesh.ops.reverse_faces(b, faces=faces)
            for f in faces:
                f.material_index = int(shell)
                f.smooth = shell  # One normal for each corner, or the line would come apart there.
    me = bpy.data.meshes.new(name)
    b.to_mesh(me)
    b.free()
    me.materials.append(black)
    me.materials.append(white)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


bpy.data.objects.remove(sword)
sword = cut_out("Sword", [
    [(0.04, -0.045), (0.04, 0.045), (0.3, 0.095), (1.3, 0.13), (1.78, 0.135), (1.9, 0.12), (1.72, 0.0), (1.5, -0.08), (1.2, -0.11), (0.3, -0.085)],
    [(0.06, 0.022), (0.06, -0.022), (-0.36, -0.022), (-0.36, 0.022)],
    [(-0.3, 0.02), (-0.33, 0.055), (-0.5, 0.075), (-0.43, 0.02), (-0.43, -0.02), (-0.5, -0.075), (-0.33, -0.055), (-0.3, -0.02)]], 0.035)

# The other one, which flies: the hilt up at the origin's end, its point ahead, 1.6 m long.
knife.parent = None
knife.data = knife.data.copy()
Q = [v.co for v in knife.data.vertices]
size = [max(q[i] for q in Q) - min(q[i] for q in Q) for i in range(3)]
print("INFO knife", [(round(min(q[i] for q in Q), 1), round(max(q[i] for q in Q), 1)) for i in range(3)])
long = max(range(3), key=lambda i: size[i])
centre = Vector([(max(q[i] for q in Q) + min(q[i] for q in Q)) / 2 for i in range(3)])
knife.data.transform(Matrix.Scale(1.6 / size[long], 4) @ Matrix.Translation(-centre))
knife.matrix_world = Matrix()
knife.name = knife.data.name = "Knife"

choose(*body)
bpy.ops.object.join()
one = bpy.context.view_layer.objects.active
one.name = one.data.name = "Body"
for v in one.vertex_groups:
    v.name = NAMES.get(v.name, v.name)
one.parent = rig
one.modifiers.new("Armature", "ARMATURE").object = rig
rig.name = rig.data.name = "Rig"
# Measured against the sprites once more (tools/check/knight_frames.gd, 2026-12-29): there the head is a wide, flat diamond, the antlers are
# large and lean back, the chest is a deep V under broader spikes, and the belt sticks out on both sides.
def islands(me):
    """The loose parts, as lists of vertices. Corners in the same place count as one."""
    first = {}
    rep = [first.setdefault(tuple(round(x, 5) for x in v.co), v.index) for v in me.vertices]
    up = list(range(len(rep)))

    def top(x):
        while up[x] != x:
            up[x] = up[up[x]]
            x = up[x]
        return x
    for e in me.edges:
        up[top(rep[e.vertices[0]])] = top(rep[e.vertices[1]])
    out = {}
    for v in me.vertices:
        out.setdefault(top(rep[v.index]), []).append(v)
    return out.values()


WIDE = 1.38  # The head.
gone = []
for part in islands(one.data):
    lo, hi = ([f(v.co[i] for v in part) for i in range(3)] for f in (min, max))
    mid = [(a + b) / 2 for a, b in zip(lo, hi)]
    if lo[2] > 1.8 and hi[2] > 2.2:  # An antler.
        x = 1 if mid[0] > 0 else -1
        foot = Vector((lo[0] if x > 0 else hi[0], mid[1], lo[2]))
        lean = Matrix.Rotation(math.radians(-24), 3, "X") @ Matrix.Diagonal((1.3, 1.25, 1.18))
        for v in part:
            v.co = lean @ (v.co - foot) + Vector((foot.x * WIDE, foot.y + 0.02, foot.z - 0.02))
    elif abs(hi[0] - lo[0]) < 0.08 and lo[2] > 1.8:  # An eye. His sprites have none.
        gone += [v.index for v in part]
    elif lo[2] > 1.55 and hi[2] > 1.85:  # The head.
        for v in part:
            v.co.x *= WIDE
    elif hi[0] - lo[0] > 1.3 and lo[2] > 1.3 and lo[0] < 0:  # The chest with the spikes of the shoulders.
        for v in part:
            v.co.x *= 1.12
            deep = max(0.0, 1.0 - abs(v.co.x) / 0.42)
            if v.co.z < 1.56:
                v.co.z = 1.56 - (1.56 - v.co.z) * (1.0 + 0.75 * deep)
    elif abs(mid[0]) < 0.05 and 1.0 < lo[2] < 1.2:  # The belt.
        for v in part:
            if v.co.z < 1.27:
                v.co.x *= 1.35

b = bmesh.new()
b.from_mesh(one.data)
b.verts.ensure_lookup_table()
bmesh.ops.delete(b, geom=[b.verts[i] for i in gone], context="VERTS")
b.to_mesh(one.data)
b.free()


# What comes out of the Knight in a roar, as in "Roaring" and "Front roar" of the sheet: the face comes apart along the line of the mouth into
# shards that peel back, there is nothing but white in the hollow behind them, black strands hang into it, a mane stands up, the ribs open like
# blades and in the chest is an eye with a slit. A mesh of its own ("Wild") on the same bones, with a shape "open": without it the shards lie
# together as the face and everything else is folded away inside. While it shows, "Face", the head of every day, doesn't. See knight_frames.gd.
CHEST, HEAD = 0, 1
NOSE_UP, NOSE_LOW = Vector((0.013, -0.306, 1.782)), Vector((0.014, -0.3, 1.748))
TOP, CHIN = Vector((0.02, -0.066, 2.053)), Vector((0.019, -0.066, 1.625))
CHEEK = {1: Vector((0.3, -0.084, 1.843)), -1: Vector((-0.262, -0.078, 1.843))}
CHEEK_LOW = {1: Vector((0.3, -0.088, 1.822)), -1: Vector((-0.262, -0.082, 1.822))}


class Maker:
    def __init__(self):
        self.b = bmesh.new()
        self.layer = self.b.verts.layers.deform.verify()
        self.shut = {}  # vertex -> where it is with the mouth shut
        self.dark, self.light = [], []

    def vert(self, at, shut, group):
        v = self.b.verts.new(at)
        v[self.layer][group] = 1.0
        self.shut[v] = Vector(shut)
        return v

    def skin(self, rows, tip=None, foot=None):
        n = len(rows[0])
        faces = []
        for i in range(len(rows) - 1):
            faces += [self.b.faces.new((rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k])) for k in range(n)]
        if tip:
            faces += [self.b.faces.new((rows[-1][k], rows[-1][(k + 1) % n], tip)) for k in range(n)]
        if foot:
            faces += [self.b.faces.new((rows[0][(k + 1) % n], rows[0][k], foot)) for k in range(n)]
        else:
            faces.append(self.b.faces.new(rows[0][::-1]))
        return faces

    def spike(self, group, way, fat, flat=0.45, rings=5, fold=0.06, to=None):
        """way: three points it goes through, root first. It ends in a point. fold: how small it is with the mouth shut, to: and where."""
        p = [Vector(q) for q in way]
        to = Vector(to) if to else p[0]
        away = lambda q: to + (q - p[0]) * fold
        path = [p[0] * (1 - t) ** 2 + p[1] * 2 * t * (1 - t) + p[2] * t * t for t in (i / rings for i in range(rings + 1))]
        rows = []
        for i, q in enumerate(path[:-1]):
            d = (path[i + 1] - q).normalized()
            u = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((0, 0, 1))).normalized()
            w = u.cross(d)
            r = fat * (1 - i / rings) ** 0.8 * min(1.0, 0.3 + 2.8 * i / rings)  # Slim at the root, too.
            ring = [q + u * r * math.cos(a) + w * r * flat * math.sin(a) for a in (k * math.tau / 6 for k in range(6))]
            rows.append([self.vert(x, away(x), group) for x in ring])
        self.dark += self.skin(rows, self.vert(path[-1], away(path[-1]), group), self.vert(path[0], away(path[0]), group))

    def shard(self, a, b, nose, root, curl, long, rows=6):
        """A strip of the face from its edge a-b to the nose. root, curl: how far it peels back there and on the way to its point, in degrees."""
        mid = (a + b) / 2
        out = (b - a).cross(nose - a).normalized()
        if out.y > 0:
            out = -out
        axis = (nose - mid).cross(out).normalized()
        across = b - a
        at_shut, at_open, made = mid.copy(), mid.copy(), []
        for i in range(rows):
            t = i / rows
            turn = Matrix.Rotation(math.radians(root * min(1.0, 0.35 + t * 2.0) + curl * t * t), 3, axis)
            now = mid.lerp(nose, t)
            at_open = at_open + turn @ (now - at_shut) * long
            at_shut = now
            half = across * (1 - t) * 0.5
            deep = -out * (0.03 * (1 - t) ** 0.7 + 0.004)
            sec = [-half, half, half * 0.35 + deep, -half * 0.35 + deep]
            made.append([self.vert(at_open + turn @ q, now + q, HEAD) for q in sec])
        self.dark += self.skin(made, self.vert(at_open + turn @ (nose - at_shut) * long, nose, HEAD))

    def bowl(self, group, rim, deep, shut):
        """White, seen from the front only."""
        mid = sum(rim, Vector()) / len(rim)
        rows = []
        for t in (0.0, 0.35, 0.65, 0.88):
            rows.append([mid + (q - mid) * math.cos(t * math.pi / 2) + (deep - mid) * math.sin(t * math.pi / 2) for q in rim])
        made = [[self.vert(q, shut(q), group) for q in r] for r in rows]
        end = self.vert(deep, shut(deep), group)
        n = len(rim)
        for i in range(len(made) - 1):
            self.light += [self.b.faces.new((made[i][k], made[i][(k + 1) % n], made[i + 1][(k + 1) % n], made[i + 1][k])) for k in range(n)]
        self.light += [self.b.faces.new((made[-1][k], made[-1][(k + 1) % n], end)) for k in range(n)]


def wild(face):
    m = Maker()
    # The back of the head, as it is.
    old = {}
    me = face.data
    front = -0.095  # Everything that reaches further ahead belongs to the face.
    for p in me.polygons:
        q = [me.vertices[i].co for i in p.vertices]
        if me.materials[p.material_index].name != "Black" or min(v.y for v in q) < front:
            continue
        vs = [old.setdefault(tuple(round(x, 4) for x in v), None) or old.__setitem__(tuple(round(x, 4) for x in v), m.vert(v, v, HEAD)) or old[tuple(round(x, 4) for x in v)] for v in q]
        if len(set(vs)) == 3 and not m.b.faces.get(vs):
            m.dark.append(m.b.faces.new(vs))
    # The face. [the edge from the middle to a cheek, the nose, for each shard: how far along, how it peels, how much longer it gets]
    for x in (1, -1):
        for a, b, nose, cuts in (
                (TOP, CHEEK[x], NOSE_UP, ((0.0, 0.3, 64, 46, 0.86), (0.3, 0.52, 86, 34, 0.6), (0.52, 0.8, 70, 44, 0.82), (0.8, 1.0, 92, 24, 0.6))),
                (CHIN, CHEEK_LOW[x], NOSE_LOW, ((0.0, 0.42, 84, -46, 0.5), (0.42, 0.72, 92, -30, 0.62), (0.72, 1.0, 98, -8, 0.8)))):
            for lo, hi, root, curl, long in cuts:
                m.shard(a.lerp(b, lo), a.lerp(b, hi), nose, root + 4 * x, curl, long)
    # The white behind it. No deeper than that: the roots of the antlers are at y = 0.03.
    corners = [TOP, CHEEK[1], CHIN, CHEEK[-1]]
    rim = []
    for i in range(4):
        rim += [corners[i].lerp(corners[(i + 1) % 4], k / 6) for k in range(6)]
    mid = sum(corners, Vector()) / 4
    m.bowl(HEAD, [mid + (q - mid) * 0.97 + Vector((0, 0.012, 0)) for q in rim], Vector((0.02, 0.012, 1.86)), lambda q: q + Vector((0, 0.01, 0)))
    # Strands that hang into it, long ones from above, teeth from below. [how far round from the top, how near the middle, how thick]
    for r, near, fat in ((0.0, 0.7, 0.024), (0.03, 0.34, 0.018), (0.065, 0.56, 0.024), (0.1, 0.3, 0.02), (0.13, 0.46, 0.022), (0.165, 0.28, 0.018), (0.2, 0.36, 0.018), (0.232, 0.24, 0.014), (0.3, 0.2, 0.016), (0.35, 0.3, 0.02), (0.4, 0.2, 0.018), (0.45, 0.32, 0.022),
            (0.5, 0.18, 0.018), (0.55, 0.34, 0.022), (0.61, 0.22, 0.018), (0.66, 0.28, 0.02), (0.71, 0.18, 0.016), (0.768, 0.26, 0.014), (0.8, 0.34, 0.018), (0.838, 0.3, 0.018), (0.87, 0.5, 0.022), (0.902, 0.28, 0.02), (0.936, 0.62, 0.024), (0.97, 0.38, 0.018)):
        i = int(r * 4) % 4
        root = corners[i].lerp(corners[(i + 1) % 4], r * 4 - int(r * 4))
        to = mid - root
        down = Vector((0, 0, -0.03 if root.z > mid.z else 0.012))
        m.spike(HEAD, [root - to * 0.05, root + to * near * 0.5 + Vector((0, -0.03, 0)), root + to * near + down + Vector((0, -0.012, 0))], fat, 0.6, 4, 0.04, root + to * 0.1 + Vector((0, 0.03, 0)))
    # The mane: a comb from the forehead down the back of the neck, and tufts beside it.
    for y, z, long, a in ((-0.03, 2.03, 0.17, 78), (0.04, 2.03, 0.25, 62), (0.12, 2.01, 0.2, 50), (0.19, 1.99, 0.3, 36), (0.22, 1.93, 0.22, 20), (0.2, 1.87, 0.28, 6), (0.17, 1.79, 0.2, -10), (0.1, 1.72, 0.24, -20)):
        c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.spike(HEAD, [(0.022, y, z - 0.03), (0.022, y + c * long * 0.45, z + s_ * long * 0.75), (0.022, y + c * long * 1.05, z + s_ * long * 0.8)], 0.04, 0.5, 5, 0.05, (0.022, y - 0.02, z - 0.08))
    for x in (1, -1):
        for y, z, w, long, a in ((0.02, 1.97, 0.12, 0.2, 48), (0.08, 1.92, 0.15, 0.26, 26), (0.1, 1.85, 0.17, 0.2, 6), (0.08, 1.76, 0.12, 0.22, -18)):
            c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
            m.spike(HEAD, [(0.02 + w * x * 0.8, y, z), (0.02 + (w + long * 0.35) * x, y + c * long * 0.4, z + s_ * long * 0.7), (0.02 + (w + long * 0.5) * x, y + c * long, z + s_ * long)], 0.038, 0.5, 5, 0.05, (0.02 + w * 0.4 * x, y, z))
        # The ribs: up, out and down, each bent forwards. (He looks towards -Y.)
        for a, long, z, out in ((58, 0.4, 1.6, -0.17), (38, 0.6, 1.57, -0.23), (17, 0.72, 1.53, -0.27), (-3, 0.62, 1.47, -0.3), (-24, 0.46, 1.41, -0.28)):
            c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
            m.spike(CHEST, [(0.1 * x, -0.1, z), (x * c * long * 0.55, out, z + s_ * long * 0.35), (x * c * long, out * 1.25, z + s_ * long)], 0.05, 0.45, 6, 0.06, (0.05 * x, -0.02, z))
        for i in range(3):  # Off the back.
            m.spike(CHEST, [(0.05 * x, 0.06, 1.6 - 0.1 * i), (0.12 * x, 0.24, 1.66 - 0.1 * i), (0.16 * x, 0.46, 1.74 - 0.13 * i)], 0.045, 0.45, 5, 0.06)
    # The eye in the chest: a white almond in the hollow between the ribs, its lids torn, a slit in it.
    at = Vector((0.0, -0.235, 1.455))
    ring = [at + Vector((0.1 * math.sin(a), 0.03 * abs(math.sin(a)), 0.115 * math.cos(a))) for a in (k * math.tau / 20 for k in range(20))]
    away = lambda q: Vector((0, 0.0, 1.5)) + (q - at) * 0.05
    m.bowl(CHEST, ring, at + Vector((0, 0.03, 0)), away)
    for k in range(14):
        a = k * math.tau / 14
        d = Vector((math.sin(a), 0, math.cos(a)))
        root = at + Vector((d.x * 0.15, 0.13, d.z * 0.16))
        m.spike(CHEST, [root, at + Vector((d.x * 0.13, -0.03, d.z * 0.15)), at + Vector((d.x * 0.074, -0.012, d.z * (0.075 if k % 2 else 0.095)))], 0.036, 0.6, 4, 0.05, (0, 0, 1.5))
    m.spike(CHEST, [at + Vector((0, 0.0, 0.0)), at + Vector((0.004, -0.008, 0.045)), at + Vector((0, -0.004, 0.085))], 0.022, 0.4, 4, 0.05, (0, 0, 1.5))
    m.spike(CHEST, [at + Vector((0, 0.0, 0.004)), at + Vector((-0.004, -0.008, -0.045)), at + Vector((0, -0.004, -0.085))], 0.022, 0.4, 4, 0.05, (0, 0, 1.5))

    b = m.b
    bmesh.ops.recalc_face_normals(b, faces=m.dark)
    for f in m.light:
        f.material_index = 2
        f.smooth = True
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
    b.normal_update()
    # The line: the same again, a hair bigger and inside out. Its corners are shared, or it would come apart there.
    made = bmesh.ops.duplicate(b, geom=list({v for f in m.dark for v in f.verts}) + list({e for f in m.dark for e in f.edges}) + m.dark)
    for v, c in made["vert_map"].items():
        if v in m.shut and c not in m.shut:
            m.shut[c] = m.shut[v] + v.normal * 0.002
            c.co = v.co + v.normal * 0.004
    shell = [f for f in made["geom"] if isinstance(f, bmesh.types.BMFace)]
    bmesh.ops.reverse_faces(b, faces=shell)
    for f in shell:
        f.material_index = 1
        f.smooth = True
    b.verts.index_update()
    b.verts.ensure_lookup_table()
    opened = [v.co.copy() for v in b.verts]
    shut = [m.shut[v].copy() for v in b.verts]
    b.loops.layers.uv.new()  # Godot complains about a shape without one.
    me = bpy.data.meshes.new("Wild")
    b.to_mesh(me)
    b.free()
    for mat in (black, white, eye):
        me.materials.append(mat)
    o = bpy.data.objects.new("Wild", me)
    bpy.context.scene.collection.objects.link(o)
    for v, q in zip(me.vertices, shut):
        v.co = q
    o.shape_key_add(name="shut", from_mix=False)
    key = o.shape_key_add(name="open", from_mix=False)
    for d, q in zip(key.data, opened):
        d.co = q
    for g in ("DEF-spine.003", "DEF-head"):
        o.vertex_groups.new(name=g)
    o.parent = rig
    o.modifiers.new("Armature", "ARMATURE").object = rig
    return o


def take_face():
    """The head without its antlers becomes a mesh of its own."""
    ids = {v.index for part in islands(one.data) if 1.55 < min(v.co.z for v in part) and 1.85 < max(v.co.z for v in part) < 2.2 for v in part}
    for v in one.data.vertices:
        v.select = v.index in ids
    for x in list(one.data.edges) + list(one.data.polygons):
        x.select = all(i in ids for i in x.vertices)
    choose(one)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    face = next(o for o in bpy.context.selected_objects if o != one)
    face.name = face.data.name = "Face"
    return face


face = take_face()
print("INFO face", len(face.data.polygons), "of", len(face.data.polygons) + len(one.data.polygons))
loose = wild(face)
print("INFO materials", [m.name for m in one.data.materials], len(one.data.polygons), "groups", [g.name for g in one.vertex_groups])
for b in rig.data.bones:
    print("INFO bone", b.name, [round(x, 3) for x in b.head_local], [round(x, 3) for x in b.tail_local])
save(OUT, rig, one, face, loose)
save(WEAPONS + "/knight_sword.glb", sword)
save(WEAPONS + "/knight_knife.glb", knife)

if PICS:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.25, .25, .3, 1)
    sc.render.resolution_x = sc.render.resolution_y = 900
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 3.4
    for n, d in (("front", (0, -1, 0)), ("side", (1, 0, 0)), ("top", (0, -.01, 1))):
        for o, c in ((one, (0, 0, 1.2)), (sword, (0, 0, 0)), (knife, (0, 0, 0))):
            for p in (one, sword, knife):
                p.hide_render = p != o
            cam.location = Vector(c) + Vector(d).normalized() * 10
            cam.rotation_euler = (-Vector(d)).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = "%s/fit_%s_%s.png" % (PICS[0], o.name, n)
            bpy.ops.render.render(write_still=True)
