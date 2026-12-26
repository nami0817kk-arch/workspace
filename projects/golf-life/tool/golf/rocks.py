# 岩を軽くして、形と絵を出す（Poly Haven の CC0）。  blender -b -P tool/golf/rocks.py -- <素材の置き場> <出す所>
import bpy, sys, os, json, numpy as np
A = sys.argv[sys.argv.index('--') + 1:]; SRC, OUT = map(os.path.abspath, A); res = {}
for name, src, on, goal in (('stone', 'boulder_01', 'boulder_01_LOD3', 900), ('crag', 'namaqualand_cliff_02', 'namaqualand_cliff_02_LOD3', 3200)):
    with bpy.data.libraries.load(f'{SRC}/{src}/{src}.blend') as (a, b): b.objects = [on]
    o = b.objects[0]; bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True); o.modifiers.clear()
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = goal / len(o.data.polygons) / 2 * (2 if len(o.data.polygons[0].vertices) == 3 else 1); bpy.ops.object.modifier_apply(modifier='d')
    t = o.modifiers.new('t', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t'); me = o.data; n = len(me.loops)
    P = np.array([me.vertices[l.vertex_index].co[:] for l in me.loops]); N = np.array([me.vertices[l.vertex_index].normal[:] for l in me.loops]); U = np.empty(n * 2); me.uv_layers.active.data.foreach_get('uv', U); U = U.reshape(-1, 2)
    P -= [(P[:, 0].min() + P[:, 0].max()) / 2, (P[:, 1].min() + P[:, 1].max()) / 2, P[:, 2].min()]; k = np.round(np.c_[P, U], 4); _, ia, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    sw = lambda a: np.c_[a[:, 0], a[:, 2], -a[:, 1]]; res[name] = dict(p=np.round(sw(P[ia]), 3).ravel().tolist(), n=np.round(sw(N[ia]), 2).ravel().tolist(), u=np.round(U[ia], 4).ravel().tolist(), i=inv.ravel().tolist()); print('ROCK', name, len(ia), n // 3)
json.dump(res, open(OUT + '/rocks.json', 'w'))
