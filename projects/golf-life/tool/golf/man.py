# man.js が書いた細かい網目を、滑らかにしてから面を減らす。  blender -b -P tool/golf/man.py -- build/man
import bpy, glob, os, sys
D = os.path.abspath(sys.argv[sys.argv.index('--') + 1])
GOAL = dict(face=5200, skin=5200, glove=1500, shirt=5200, trim=3600, pants=4600, legs=3200, skirt=5200, socks=700, shoes=2200, soles=2600, hairB=6500, hairG=7600, tie=400, cap=6000)
for p in sorted(glob.glob(D + '/*.obj')):
    name = os.path.basename(p)[:-4]; V, F = [], []
    for l in open(p):
        w = l.split()
        if w[0] == 'v': V.append(tuple(map(float, w[1:])))
        else: F.append(tuple(int(i) - 1 for i in w[1:]))
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    s = o.modifiers.new('s', 'LAPLACIANSMOOTH'); s.iterations = 3; s.lambda_factor = .35; s.use_volume_preserve = True
    c = o.modifiers.new('c', 'CORRECTIVE_SMOOTH'); c.iterations = 4; c.factor = .5; c.use_only_smooth = True
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, GOAL[name] / len(F))
    g = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); g.calc_loop_triangles()
    with open(f'{D}/{name}.txt', 'w') as f:
        for v in g.vertices: f.write('v %.5f %.5f %.5f %.4f %.4f %.4f\n' % (*v.co, *v.normal))
        for t in g.loop_triangles: f.write('f %d %d %d\n' % tuple(t.vertices))
    print('OUT', name, len(F), '->', len(g.loop_triangles))
