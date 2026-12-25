"""Paints PBR textures (base colour, roughness + metal, normal) for a joined model, straight from its surface:
every texel knows its place on the body, how sheltered it is and how sharp the edge is, and a recipe per material does the rest."""
import bpy, bmesh, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from kit_b import RECIPE, gm, points, srgb
F32 = np.float32
def noise(P, seed=0):
    """Smooth value noise, -1..1."""
    i = np.floor(P).astype(np.int64); f = (P - i).astype(F32); f = f * f * f * (f * (f * 6 - 15) + 10); r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1): r = r + hsh(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed) * (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
    return r * 2 - 1
def hsh(x, y, z, s):
    n = (x * 73856093 ^ y * 19349663 ^ z * 83492791 ^ (s * 2654435 + 12345)) & 0xffffffff; n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff; n = ((n ^ (n >> 16)) * 2246822519) & 0xffffffff
    return ((n >> 8) & 0xffff).astype(F32) / 65535
def fbm(P, o=3, seed=0): return sum(noise(P * 2.03 ** i, seed + i) * .5 ** i for i in range(o)) / (2 - .5 ** (o - 1))
def cells(P, seed=0):
    """Distance to the nearest and second nearest random point, and the nearest one's random number."""
    i = np.floor(P).astype(np.int64); f = P - i; a = np.full(len(P), 9, F32); b = a.copy(); c = a.copy() * 0
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                x, y, z = i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz
                d = np.sqrt((dx + .15 + .7 * hsh(x, y, z, seed) - f[:, 0]) ** 2 + (dy + .15 + .7 * hsh(x, y, z, seed + 1) - f[:, 1]) ** 2 + (dz + .15 + .7 * hsh(x, y, z, seed + 2) - f[:, 2]) ** 2)
                n = d < a; b = np.where(n, a, np.minimum(b, d)); c = np.where(n, hsh(x, y, z, seed + 3), c); a = np.where(n, d, a)
    return a, b, c
def st(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * np.asarray(t)[..., None]
def plane(P, N):
    """Two coordinates lying roughly in the surface."""
    k = np.abs(N).argmax(1); return np.where(k == 0, P[:, 2], P[:, 0]), np.where(k == 1, P[:, 2], P[:, 1])
AX = {'x': (1, 2, 0), 'y': (0, 2, 1), 'z': (0, 1, 2)}
def stretch(P, axis, across, along): i, j, k = AX[axis]; return np.stack([P[:, i] * across, P[:, j] * across, P[:, k] * along], 1)

# Recipes: (P, N, shelter 0..1 open, edge -1..1 sharp, r) -> colour (sRGB), roughness, metal, height in metres
def cloth(P, N, ao, ed, r):
    p = r.get('weave', .005); a, b = plane(P, N); t = np.sin(a * 6.283 / p) * np.cos(b * 6.283 / p); f = r.get('fold', 1.) ; fr = r.get('freq', 1.)
    n1 = noise(P * [9 * fr, 13 * fr, 9 * fr], 3); n2 = noise(P * [21 * fr, 17 * fr, 21 * fr], 7); ridge = (1 - np.abs(n1)) ** 3 * .009 + (1 - np.abs(n2)) ** 4 * .0035; w = fbm(P * 5, 3, 11)
    c = mix(r['col'][None], r['col'][None] * .62, st(.1, .9, .5 + w * .7) * .55); c = c * (1 + .07 * t + .06 * noise(P * 420, 5))[:, None]; c = mix(c, c * 1.35 + .03, st(.12, .5, ed) * .5)
    return c, .86 + .08 * w, 0, ridge * f + t * p * .045 * r.get('thread', 1)
def leather(P, N, ao, ed, r):
    p = r.get('grain', .007); a, b, k = cells(P / p, 2); w = fbm(P * 9, 3, 4); cr = (1 - np.abs(noise(P * [26, 40, 26], 8))) ** 8; e = np.clip(st(.08, .45, ed + w * .12), 0, 1)
    c = mix(r['col'][None], r['col'][None] * .55, st(-.2, .8, w)); c = c * (.9 + .2 * k)[:, None]; c = mix(c, r['col'][None] * 1.5 + .1, e * .6); c = mix(c, c * .6, cr * .6)
    return c, .5 + .14 * w + .15 * e, 0, st(0, .35, b - a) * p * .06 - cr * .0012
def metal(P, N, ao, ed, r):
    ax = r.get('axis', 'z'); s = noise(stretch(P, ax, 700, 25), 3); w = fbm(P * 11, 3, 6); e = st(.1, .45, ed + w * .1); g = st(.75, .25, ao + w * .12) * r.get('grime', .8); c = np.repeat(r['col'][None], len(P), 0) * (1 + .06 * s + .1 * w)[:, None]
    c = mix(c, np.minimum(c * 1.35 + .06, 1), e * .7); c = mix(c, r['col'][None] * .25 + [.04, .03, .02], g); h = s * .00006; k = r.get('hammer', 0)
    if k: a, b, q = cells(P / k, 5); h = h + np.minimum(a, .6) ** 2 * k * .12
    return c, np.clip(r.get('rough', .32) + .08 * s + .16 * w * r.get('blot', 1) + .4 * g - .1 * e, .12, .95), np.clip(1 - g * .8, 0, 1), h
def iron(P, N, ao, ed, r):
    w = fbm(P * 14, 4, 6); a, b, k = cells(P / .016, 9); e = st(.12, .4, ed + w * .15); ru = st(.25, .7, w + .35 * (1 - ao)) * r.get('rust', .6); c = r['col'][None] * (1 + .25 * w)[:, None]
    c = mix(c, r['col'][None] * 1.7 + .12, e * .75); c = mix(c, A3(.36, .17, .08) * (.8 + .5 * k)[:, None], ru); return c, np.clip(.55 + .15 * w - .2 * e + .3 * ru, .2, .95), np.clip(.9 - ru, 0, 1), np.minimum(a, .5) * .0016 + w * .0007
def paint(P, N, ao, ed, r):
    """Painted wood or metal: chips on the edges show what is below."""
    w = fbm(P * 17, 4, 2); q = st(.16, .3, ed * 1.1 + w * .3); d = noise(P * 260, 4); c = r['col'][None] * (1 + .12 * w + .03 * d)[:, None]; c = mix(c, c * .55, st(.7, .2, ao)); c = mix(c, r.get('under', A3(.45, .43, .42)) * (1 + .3 * d)[:, None], q * r.get('chip', .8))
    return c, np.clip(r.get('rough', .42) + .12 * w + .2 * q, .1, .95), q * .7 * r.get('chip', .8) * (0 if 'under' in r else 1), -q * .0006 + d * .00005
def wood(P, N, ao, ed, r):
    ax = r.get('axis', 'z'); i, j, k = AX[ax]; s = r.get('scale', 1.); w = fbm(stretch(P, ax, 14 / s, 2.4 / s), 2, 3); rr = np.hypot(P[:, i] - .03, P[:, j] + .02) / (.014 * s) + w * 3.2 + P[:, k] * .8 / s
    ring = .5 + .5 * np.sin(rr * 6.283); fine = noise(stretch(P, ax, 330 / s, 9 / s), 5); pore = st(.45, .9, noise(stretch(P, ax, 520 / s, 22 / s), 9)); d = r.get('col2', r['col'] * .5)
    t = np.clip(.62 * ring ** 2 + .22 * fine + .25 * w, 0, 1); c = mix(r['col'][None], d[None], t); c = c * (1 - .4 * pore)[:, None]; c = mix(c, c * .5, st(.7, .2, ao)); c = mix(c, r['col'][None] * 1.25 + .06, st(.12, .4, ed) * .5)
    return c, .62 + .14 * t - .1 * st(.1, .4, ed), 0, -t * .0008 * s - pore * .0006
def bark(P, N, ao, ed, r):
    ax = r.get('axis', 'y'); s = r.get('scale', 1.); q = stretch(P, ax, 26 / s, 5 / s) + noise(P * 9, 1)[:, None] * .5; a, b, k = cells(q, 3); g = st(.02, .3, b - a); f = fbm(stretch(P, ax, 160 / s, 30 / s), 3, 6); d = r.get('col2', r['col'] * .4)
    c = mix(d[None], r['col'][None] * (.85 + .3 * k)[:, None], g); c = c * (1 + .22 * f)[:, None]; mo = r.get('moss', 0) * st(.0, .5, fbm(P * 7, 3, 9) + N[:, 1] * .4 - .1); c = mix(c, A3(.36, .45, .14) * (1 + .4 * f)[:, None], mo)
    return c, .85 + .1 * f, 0, g * .007 * s + f * .0016 * s
def bonem(P, N, ao, ed, r):
    w = fbm(P * 12, 4, 3); a, b, k = cells(P / .09 + noise(P * 30, 2)[:, None] * .25, 6); cr = st(.035, .0, b - a) * st(.1, .5, fbm(P * 5, 2, 8) + .15); pit = st(.35, .8, noise(P * 170, 3)); c = mix(r['col'][None], r.get('col2', A3(.55, .4, .24))[None] if 0 else A3(.62, .46, .28), np.clip(st(.85, .25, ao) * .85 + st(.1, .8, w) * .35, 0, 1))
    c = mix(c, A3(.2, .13, .09), cr * .8); c = mix(c, np.minimum(r['col'][None] * 1.08, 1), st(.1, .4, ed) * .6); return c * (1 - .16 * pit)[:, None], np.clip(.5 + .14 * w + .2 * cr, .2, .9), 0, w * .0012 - cr * .0016 - pit * .0005
def skinm(P, N, ao, ed, r):
    w = fbm(P * 13, 3, 2); po = noise(P * 480, 6); wr = (1 - np.abs(noise(P * [55, 130, 55], 4))) ** 6; c = mix(r['col'][None], r.get('blood', A3(.78, .3, .25))[None] if np.ndim(r.get('blood', A3(1, 1, 1))) == 1 else r['blood'], np.clip(.1 + .16 * w + .22 * st(.85, .35, ao), 0, 1))
    return c * (1 + .03 * po - .05 * wr)[:, None], np.clip(r.get('rough', .5) + .07 * w + .05 * po, .2, .9), 0, po * .00014 - wr * r.get('wrinkle', .3) * .001
def fur(P, N, ao, ed, r):
    s = r.get('scale', 1.); ax = r.get('axis', 'y'); q = P + .012 * s * np.stack([noise(P * 14 / s, 1), noise(P * 14 / s, 2), noise(P * 14 / s, 3)], 1); a = noise(stretch(q, ax, 330 / s, 16 / s), 4); b = noise(stretch(q, ax, 120 / s, 9 / s), 5); w = fbm(P * 8, 2, 7); t = .5 + .5 * (.6 * a + .4 * b)
    c = mix(r.get('col2', r['col'] * .5)[None], np.minimum(r['col'] * 1.12, 1)[None], np.clip(t * 1.3 - .15 + .2 * w, 0, 1)); return mix(c, c * .5, st(.75, .2, ao) * .8), r.get('rough', .62) + .15 * (1 - t), 0, (a * .0011 + b * .0022) * s
def glaze(P, N, ao, ed, r):
    w = fbm(P * 10, 3, 3); a, b, k = cells(P / .03, 4); cr = st(.03, .0, b - a) * r.get('crackle', 1); c = r['col'][None] * (1 + .14 * w)[:, None]; c = mix(c, r['col'][None] * .55, cr * .45); c = mix(c, np.minimum(r['col'][None] * 1.2 + .12, 1), st(.12, .4, ed) * .5); return mix(c, c * .55, st(.7, .2, ao)), np.clip(r.get('rough', .16) + .07 * w + .25 * cr, .05, .9), 0, w * .0006 - cr * .0002
def rubber(P, N, ao, ed, r):
    w = fbm(P * 16, 3, 3); d = noise(P * 300, 5); return r['col'][None] * (1 + .14 * w + .05 * d)[:, None] + (st(.12, .4, ed) * .07)[:, None], .7 + .1 * w, 0, d * .00015
def stone(P, N, ao, ed, r):
    w = fbm(P * 10, 4, 3); d = fbm(P * 90, 2, 5); c = r['col'][None] * (1 + .2 * w + .16 * d)[:, None]; return mix(c, r['col'][None] * 1.4 + .05, st(.1, .4, ed) * .6), .85 + .06 * d, 0, w * .002 + d * .0012
KINDS = dict(cloth=cloth, leather=leather, metal=metal, iron=iron, paint=paint, wood=wood, bark=bark, bone=bonem, skin=skinm, fur=fur, glaze=glaze, rubber=rubber, stone=stone)
def A3(*a): return np.array(a, F32)

def shelter(o, me, P, N, rays=14, reach=.22):
    """How open each vertex is (1 = nothing near), by casting rays."""
    from kit_b import bl
    t = BVHTree.FromPolygons([tuple(x) for x in bl(P)], [tuple(p.vertices) for p in me.polygons]); g = np.random.default_rng(2); D = g.normal(size=(rays, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; out = np.zeros(len(P), F32); B, M = bl(P), bl(N)
    for i in range(len(P)):
        n = M[i]; q = Vector(B[i] + n * .003); s = 0
        for d in D:
            if d @ n < 0: d = -d
            h = t.ray_cast(q, Vector(d + n * .35), reach)[3]; s += 1 if h is None else min(1, h / reach)
        out[i] = s / rays
    return out
def bake(o, size=1024, reach=None):
    """Unwrap, paint and swap the recipe materials for one textured material; glowing ones stay by themselves."""
    me = o.data; bpy.context.view_layer.objects.active = o
    for x in bpy.context.view_layer.objects: x.select_set(x is o)
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    with bpy.context.temp_override(object=o, active_object=o, edit_object=o):
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=2.2 / size, area_weight=0, scale_to_bounds=False, correct_aspect=False); bpy.ops.object.mode_set(mode='OBJECT')
    me = o.data; P = points(o).astype(F32); n = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('normal', n); N = gm(n.reshape(-1, 3)).astype(F32)
    ext = float(np.ptp(P, axis=0).max()); ao = shelter(o, me, P, N, reach=reach or min(.22, ext * .16)); E = np.zeros(len(me.edges) * 2, int); me.edges.foreach_get('vertices', E); E = E.reshape(-1, 2); s = np.zeros((len(P), 1)); k = np.zeros((len(P), 1))
    for a, b in ((0, 1), (1, 0)): d = P[E[:, a]] - P[E[:, b]]; np.add.at(s, E[:, a], (d * N[E[:, a]]).sum(1, keepdims=True) / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)); np.add.at(k, E[:, a], 1)
    ed = (s / np.maximum(k, 1))[:, 0].astype(F32); me.calc_loop_triangles(); L = np.zeros(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get('loops', L); L = L.reshape(-1, 3); V = np.zeros(len(L) * 3, int); me.loop_triangles.foreach_get('vertices', V); V = V.reshape(-1, 3)
    mi = np.zeros(len(L), int); me.loop_triangles.foreach_get('material_index', mi); uv = np.zeros(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2) * size - .5
    T = np.full((size, size), -1, np.int32); W = np.zeros((size, size, 3), F32); order = np.argsort([RECIPE[me.materials[i].name.split('.')[0]]['glow'] > 0 for i in mi]) if 0 else range(len(L))
    for t in order:
        a, b, c = uv[L[t]]; x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c) - 1.5), 0).astype(int); x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c) + 2.5), size).astype(int); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d; w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d; u = 1 - v - w; m = np.minimum(np.minimum(u, v), w); sc = 1.6 / max(math.sqrt(abs(d)), 1.6)
        sub = T[y0:y1, x0:x1]; ws = W[y0:y1, x0:x1]; ins = m >= -1e-4; sel = ins | ((m > -sc) & (sub < 0)); sub[sel] = t; ws[sel] = np.stack([u, v, w], -1)[sel]
    yy, xx = np.nonzero(T >= 0); t = T[yy, xx]; w = np.clip(W[yy, xx], 0, 1); w /= w.sum(1, keepdims=True); I = V[t]
    ip = lambda a: (a[I] * (w[..., None] if a.ndim > 1 else w)).sum(1); p, nn, aa, ee = ip(P), ip(N), ip(ao), ip(ed); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-6)[:, None]
    col = np.full((len(p), 3), .5, F32); ro = np.full(len(p), .5, F32); mt = np.zeros(len(p), F32); hh = np.zeros(len(p), F32); q = mi[t]
    for i, m in enumerate(me.materials):
        r = RECIPE[m.name]; z = np.nonzero(q == i)[0]
        if r['glow'] or not len(z): continue
        for ch in np.array_split(z, len(z) // 400000 + 1):
            c, a, b, h = KINDS[r['kind']](p[ch], nn[ch], aa[ch], ee[ch], r)
            if 'tint' in r: c, a = r['tint'](p[ch], nn[ch], np.asarray(c, F32), a * np.ones(len(ch), F32))
            for f in r.get('seams', ()):   # f(P) -> distance across, distance along
                x, y = f(p[ch]); g = np.exp(-(x / .0022) ** 2); s2 = np.exp(-((np.abs(x) - .007) / .0016) ** 2) * (np.mod(y, .011) < .007); h = h - g * .002 + s2 * .0011; c = mix(c, c * .5, g * .8); c = mix(c, np.minimum(r['col'][None] * 1.4 + .12, 1), s2 * .7)
            c = c * (.6 + .4 * st(.1, .8, aa[ch]))[:, None]; col[ch] = c; ro[ch] = a; mt[ch] = b; hh[ch] = h
    H = np.zeros((size, size), F32); H[yy, xx] = hh; Q = np.full((size, size, 3), 1e3, F32); Q[yy, xx] = p; M = np.full((size, size), -1); M[yy, xx] = q; G = []
    for ax in (1, 0):
        g = np.zeros((size, size), F32); c = g.copy()
        for s in (1, -1): d = np.linalg.norm(np.roll(Q, -s, ax) - Q, axis=-1); ok = (np.roll(M, -s, ax) == M) & (d < .02 * max(1, ext)) & (d > 1e-7); g += np.where(ok, (np.roll(H, -s, ax) - H) * s / np.maximum(d, 1e-7), 0); c += ok
        G.append(np.clip(g / np.maximum(c, 1), -1.6, 1.6))
    nm = np.stack([-G[0], -G[1], np.ones_like(G[0])], -1); nm /= np.linalg.norm(nm, axis=-1, keepdims=True); B = np.full((size, size, 3), .5, F32); B[yy, xx] = np.clip(col, 0, 1); O = np.zeros((size, size, 3), F32); O[..., 0] = 1; O[..., 1] = .6; O[yy, xx, 1] = np.clip(ro, .04, 1); O[yy, xx, 2] = np.clip(mt, 0, 1)
    def img(tag, a, data):
        im = bpy.data.images.new(o.name + tag, size, size, alpha=False); im.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; px = np.ones((size, size, 4), F32); px[..., :3] = a; im.pixels.foreach_set(px.ravel()); im.pack(); return im
    m = bpy.data.materials.new(o.name + '_mat'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; tex = []
    for im in (img('_color', B, 0), img('_orm', O, 1), img('_normal', nm * .5 + .5, 1)): x = nt.nodes.new('ShaderNodeTexImage'); x.image = im; tex.append(x)
    nt.links.new(tex[0].outputs[0], b.inputs['Base Color']); sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(tex[1].outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs['Roughness']); nt.links.new(sp.outputs[2], b.inputs['Metallic'])
    nx = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tex[2].outputs[0], nx.inputs['Color']); nt.links.new(nx.outputs[0], b.inputs['Normal'])
    keep = [x for x in me.materials if RECIPE[x.name]['glow']]; new = {x.name: j + 1 for j, x in enumerate(keep)}; pi = np.zeros(len(me.polygons), int); me.polygons.foreach_get('material_index', pi); old = [x.name for x in me.materials]; ni = np.array([new.get(x, 0) for x in old])[pi]
    ms = [m] + keep; me.materials.clear()
    for x in ms: me.materials.append(x)
    me.polygons.foreach_set('material_index', ni.astype(np.int32)); me.update()
    if len(keep) and not (ni == 0).any(): pass
    return m
