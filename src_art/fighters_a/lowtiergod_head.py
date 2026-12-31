"""LowTierGod's head out of the owner's model: blender -b --factory-startup -P src_art/fighters_a/lowtiergod_head.py -- <LowTierGod_Reconstructed.glb>
Turns the face to the front (the bust looks 17 degrees to the side), cuts off everything below the collar and writes lowtiergod_head.npz:
v points, f triangles, c the colours of the points (sRGB, 0 to 255)."""
import bpy, math, os, sys
import numpy as np

TURN, ASIDE = 17.25, -.0215   # found by comparing the head with its mirror image
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index('--') + 1])
ob = next(o for o in bpy.data.objects if o.type == 'MESH'); me = ob.data; M = np.array(ob.matrix_world); at = me.color_attributes[0]
v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
f = np.empty(len(me.polygons) * 3, int); me.polygons.foreach_get('vertices', f); f = f.reshape(-1, 3)
c = np.empty(len(at.data) * 4); at.data.foreach_get('color', c); c = c.reshape(-1, 4)[:, :3]
if at.domain == 'CORNER': x = np.zeros((len(v), 3)); x[f.ravel()] = c; c = x
c = np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)
a = math.radians(TURN); v = v @ np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]).T; v[:, 0] -= ASIDE
keep = v[:, 2] > np.interp(v[:, 1], [-.125, -.115, 0, .1], [.30, .55, .605, .64]); f = f[keep[f].all(1)]
group = np.arange(len(v))     # only the piece that belongs to the head
while True:
    g = group[f].min(1); n = group.copy(); np.minimum.at(n, f.ravel(), np.repeat(g, 3)); n = n[n]
    if (n == group).all(): break
    group = n
f = f[group[f[:, 0]] == np.bincount(group[f[:, 0]]).argmax()]; used = np.unique(f); m = np.zeros(len(v), int); m[used] = np.arange(len(used))
np.savez_compressed(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lowtiergod_head.npz'), v=v[used].astype(np.float32), f=m[f].astype(np.uint32), c=np.clip(c[used] * 255 + .5, 0, 255).astype(np.uint8))
print('head', len(used), 'points', len(f), 'triangles', v[used].min(0), v[used].max(0)); s = v[used]; q = (s[:, 2] < .64) & (s[:, 1] > -.10); print('neck colour', c[used][q].mean(0) * 255)
