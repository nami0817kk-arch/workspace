# 木・茂み・花・岩を、Poly Haven（CC0）の素材から、まわり8方向の絵に焼く。太陽の向きはゲームと同じ（nature.js の SUN）
#   blender -b -P tool/golf/trees.py -- <素材の置き場> <出す所> [名前…]
import bpy, sys, os, math, numpy as np
from mathutils import Vector, Matrix
A = sys.argv[sys.argv.index('--') + 1:]; SRC, OUT, only = os.path.abspath(A[0]), os.path.abspath(A[1]), A[2:]; os.makedirs(OUT, exist_ok=True)
SUN = Vector((-26, -16, 34)).normalized()  # ゲームの (x, y, z) は、ここの (x, z, -y)
# 名前: [(素材, 物, 位置, 大きさ, 回し)], 絵の幅, 高さ, 方向の数
def ring(src, names, n, r, s, seed):
    q = np.random.default_rng(seed); out = []
    for i in range(n): a, d = q.random() * 6.283, r * math.sqrt(q.random()); out.append((src, names[i % len(names)], (math.cos(a) * d, math.sin(a) * d, 0), s * (.75 + q.random() * .5), q.random() * 6.283))
    return out
one = lambda k, o, more=(): [(k, o, (0, 0, 0), 1, 0)] + [(k, o, (0, 0, 0), s, a) for s, a in more]  # 向きを変えて重ね、葉を厚くする
SETS = {
    'oak0': (one('island_tree_01', 'island_tree_01_LOD1', [(.93, 2.2), (.85, 4.1)]), 512, 512, 8), 'oak1': (one('island_tree_02', 'island_tree_02_LOD1', [(.95, 1.9), (.88, 3.9)]), 512, 512, 8), 'oak2': (one('tree_small_02', 'tree_small_02_LOD1', [(.96, 2.5), (.85, 4.4)]), 512, 512, 8),
    'fir0': (one('fir_tree_01', 'fir_tree_01_a_LOD1', [(.97, 2.4)]), 256, 640, 8), 'fir1': (one('fir_tree_01', 'fir_tree_01_b_LOD1', [(.97, 2.4)]), 256, 640, 8), 'fir2': (one('fir_tree_01', 'fir_tree_01_c_LOD1', [(.97, 2.4)]), 256, 640, 8),
    'bush0': (ring('shrub_01', [f'shrub_01_{c}_LOD1' for c in 'abcdh'], 34, .42, 1.1, 1), 512, 320, 1), 'bush1': (ring('shrub_03', [f'shrub_03_{c}_LOD0' for c in 'abcd'], 40, .4, 1, 2), 512, 320, 1),
    'bloom': (ring('flower_gazania', [f'flower_gazania_{c}_LOD0' for c in 'cdefgh'], 60, .42, 1, 3), 512, 320, 1), 'reed': (ring('grass_medium_01', ['grass_medium_01_geonodes_tall_a_LOD0', 'grass_medium_01_geonodes_tall_b_LOD0'], 60, .3, 1, 4), 512, 320, 1),
}
hdr = bpy.data.images.load(SRC + '/sky_4k.hdr'); w, h = hdr.size; px = np.empty(w * h * 4, np.float32); hdr.pixels.foreach_get(px); L = px.reshape(h, w, 4)[..., :3].sum(2); j, i = np.unravel_index(L.argmax(), L.shape)
skyaz = math.pi - (i + .5) / w * 2 * math.pi  # 絵の真ん中が +x？ → 焼いて影の向きで確かめる
print('SUNPIX', i, j, w, h, 'elev', (j + .5) / h * 180 - 90, 'max', L.max())
def scene():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    S = bpy.context.scene; S.render.engine = 'CYCLES'; S.cycles.samples = 64; S.cycles.use_denoising = True; S.cycles.transparent_max_bounces = 24; S.cycles.max_bounces = 6; S.render.film_transparent = True; S.view_settings.view_transform = 'Standard'; S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'
    P = bpy.context.preferences.addons['cycles'].preferences
    for t in ('OPTIX', 'CUDA'):
        try: P.compute_device_type = t; P.get_devices(); [setattr(d, 'use', d.type == t) for d in P.devices]; S.cycles.device = 'GPU'; break
        except Exception as e: print(t, e)
    W = bpy.data.worlds.new('w'); S.world = W; W.use_nodes = True; n = W.node_tree; n.nodes['Background'].inputs[0].default_value = (.42, .60, .90, 1); n.nodes['Background'].inputs[1].default_value = 1.05
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = 6.2; l.color = (1, .95, .86); l.angle = .01; o = bpy.data.objects.new('sun', l); o.rotation_euler = SUN.to_track_quat('Z', 'Y').to_euler(); S.collection.objects.link(o)
    return S
for name, (parts, W, H, N) in SETS.items():
    if only and name not in only: continue
    S = scene(); got = {}; obs = []
    for src, on, at, s, r in parts:
        if on not in got:
            with bpy.data.libraries.load(f'{SRC}/{src}/{src}.blend') as (a, b): b.objects = [on]
            got[on] = b.objects[0]; o = b.objects[0]; o.hide_render = False
            for m in o.data.materials:
                if m: m.surface_render_method = 'DITHERED'
        o = got[on].copy(); o.location = at; o.scale = (s,) * 3; o.rotation_euler = (0, 0, r); o.parent = None; S.collection.objects.link(o); obs.append(o)
    bpy.context.view_layer.update(); pts = np.concatenate([np.array([o.matrix_world @ Vector(c) for c in o.bound_box]) for o in obs])
    if N > 1:  # 幹の根元を真ん中に
        o = obs[0]; v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3); low = v[v[:, 2] < v[:, 2].min() + .15 * np.ptp(v[:, 2]) * .3].mean(0); [setattr(q, 'location', Matrix.Rotation(q.rotation_euler.z, 3, 'Z') @ Vector((-low[0], -low[1], 0)) * q.scale.x) for q in obs]; v = v - [low[0], low[1], 0]; R = np.hypot(v[:, 0], v[:, 1]).max(); top = v[:, 2].max()
    else: R = np.abs(pts[:, :2]).max(); top = pts[:, 2].max()
    high = max(top * 1.05, 2 * R * 1.02 * H / W); c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = high * max(1, W / H); cam = bpy.data.objects.new('c', c); S.collection.objects.link(cam); S.camera = cam; S.render.resolution_x, S.render.resolution_y = W, H
    print('SIZE', name, 'height', round(high, 3), 'top', round(top, 3), 'R', round(R, 3))
    for k in range(N):
        p = k / N * 2 * math.pi if N > 1 else -math.pi / 2; e = .1; d = Vector((math.cos(p) * math.cos(e), math.sin(p) * math.cos(e), math.sin(e))); cam.location = Vector((0, 0, high / 2)) + d * 60; cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); S.render.filepath = f'{OUT}/{name}_{k}.png'; bpy.ops.render.render(write_still=True)
