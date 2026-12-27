"""服を布として落とし、たるみとしわを形にする。
  blender -b --factory-startup --python tool/match3d/tailor.py -- <tailor_in.py の出力フォルダ>
腕を下ろした姿で布を落ち着かせ、骨の重みで素の姿勢（腕を横に上げた姿）へ戻して書き出す。
"""
import sys, time
from pathlib import Path
import bpy, bmesh, numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector

D = Path(sys.argv[sys.argv.index('--') + 1]); I = np.load(D / 'in.npz'); NAMES = list(I['names']); POS, PAR = I['pos'], I['par']
to = lambda p: np.c_[p[:, 0], -p[:, 2], p[:, 1]]; back = lambda p: np.c_[p[:, 0], p[:, 2], -p[:, 1]]
bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene

def rot(axis, a):
    x, y, z = axis; c, s = np.cos(a), np.sin(a); K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]); return np.eye(3) + s * K + (1 - c) * K @ K
def pose(u):
    """u=0 素の姿勢、1 腕を下ろした姿。骨ごとの 3x4（素の場所から動いた先へ）"""
    L = {}
    for S, k in (('L', 1), ('R', -1)):
        L[f'J_Bip_{S}_Shoulder'] = rot((0, 0, 1), -k * .10 * u); L[f'J_Bip_{S}_UpperArm'] = rot((0, 0, 1), -k * 1.02 * u); L[f'J_Bip_{S}_LowerArm'] = rot((0, 1, 0), -k * .35 * u)
        L[f'J_Bip_{S}_UpperLeg'] = rot((0, 0, 1), k * .07 * u)
    R, T = np.zeros((len(NAMES), 3, 3)), np.zeros((len(NAMES), 3))
    for i, n in enumerate(NAMES):
        l = L.get(n, np.eye(3))
        if PAR[i] < 0: R[i], T[i] = l, POS[i]
        else: R[i] = R[PAR[i]] @ l; T[i] = T[PAR[i]] + R[PAR[i]] @ (POS[i] - POS[PAR[i]])
    return R, T
def blend(W, u):
    R, T = pose(u); W = W / W.sum(1, keepdims=True); return np.einsum('vb,bij->vij', W, R), W @ (T - np.einsum('bij,bj->bi', R, POS))
def skin(p, W, u): M, t = blend(W, u); return np.einsum('vij,vj->vi', M, p) + t

def obj(name, p, f):
    m = bpy.data.meshes.new(name); m.from_pydata(to(p).tolist(), [], [list(map(int, x)) for x in f]); m.update(); o = bpy.data.objects.new(name, m); scene.collection.objects.link(o); return o
def verts(m): a = np.empty(len(m.vertices) * 3, np.float32); m.vertices.foreach_get('co', a); return back(a.reshape(-1, 3).astype(float))
def spread(p, src, tri, W):
    """いちばん近い面から値を写す"""
    t = BVHTree.FromPolygons([Vector(x) for x in src], [tuple(map(int, x)) for x in tri]); out = np.zeros((len(p), W.shape[1]))
    for i, x in enumerate(p):
        q, _, k, _ = t.find_nearest(Vector(x)); a, b, c = src[tri[k]]; q = np.array(q); v0, v1, v2 = b - a, c - a, q - a; d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1; e = d00 * d11 - d01 * d01 or 1e-12
        v, w = (d11 * d20 - d01 * d21) / e, (d00 * d21 - d01 * d20) / e; out[i] = W[tri[k]].T @ [1 - v - w, v, w]
    return np.maximum(out, 0)

def clean(o):
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=.0015); bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=.0005)
    for _ in range(6):     # 1本の辺に3面以上、または1点でつながる所を消す
        bad = {f for e in b.edges if len(e.link_faces) > 2 for f in sorted(e.link_faces, key=lambda f: f.calc_area())[:len(e.link_faces) - 2]} | {min(v.link_faces, key=lambda f: f.calc_area()) for v in b.verts if v.link_faces and not v.is_manifold and sum(e.is_boundary for e in v.link_edges) != 2}
        if not bad: break
        print('clean', o.name, len(bad)); bmesh.ops.delete(b, geom=list(bad), context='FACES')
    left = set(b.faces); best = []
    while left:
        stack = [left.pop()]; got = list(stack)
        while stack:
            for e in stack.pop().edges:
                for f in e.link_faces:
                    if f in left: left.discard(f); stack.append(f); got.append(f)
        best = max(best, got, key=len)
    keep = set(best); bmesh.ops.delete(b, geom=[f for f in b.faces if f not in keep], context='FACES'); bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context='VERTS')
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); return o

# 縁。正の側だけ残す。首は前を深く、後ろを浅く
def hem(p, y): return p[:, 1] - y
CUT = {'shirt': [lambda p: hem(p, .885), lambda p: .300 - np.abs(p[:, 0]), lambda p: np.where(np.abs(p[:, 0]) > .15, 1, 1.462 - p[:, 1] - .65 * p[:, 2])], 'shorts': [lambda p: hem(p, .648), lambda p: 1.048 - p[:, 1]]}
def cut(o, sides):
    """三角にして縁で切り、細い三角をまとめて四角に戻す"""
    o.data.calc_loop_triangles(); P, T = list(verts(o.data)), np.array([t.vertices for t in o.data.loop_triangles])
    for side in sides:
        d, new, mids = side(np.array(P)), [], {}
        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in mids: u = d[k[0]] / (d[k[0]] - d[k[1]]); mids[k] = len(P); P.append(P[k[0]] * (1 - u) + P[k[1]] * u)
            return mids[k]
        for t in T:
            q = []
            for a, b in zip(t, np.roll(t, -1)):
                if d[a] > 0: q.append(a)
                if (d[a] > 0) != (d[b] > 0): q.append(mid(a, b))
            new += [[q[0], q[i], q[i + 1]] for i in range(1, len(q) - 1)]
        T = np.array(new)
    u, i = np.unique(T, return_inverse=True); n = obj('cut', np.array(P)[u], i.reshape(-1, 3)); b = bmesh.new(); b.from_mesh(n.data)
    rim = [v for v in b.verts if v.is_boundary]; near = [v for v in b.verts if not v.is_boundary and any(e.other_vert(v).is_boundary and e.calc_length() < .0035 for e in v.link_edges)]
    bmesh.ops.weld_verts(b, targetmap={v: min((e.other_vert(v) for e in v.link_edges if e.other_vert(v).is_boundary), key=lambda w: (w.co - v.co).length) for v in near})
    short = [e for e in b.edges if e.is_boundary and e.calc_length() < .003]; bmesh.ops.collapse(b, edges=short); bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=.0003)
    bmesh.ops.join_triangles(b, faces=b.faces, angle_face_threshold=.6, angle_shape_threshold=.9); b.to_mesh(n.data); b.free(); bpy.data.objects.remove(o); return n

START, MOVE, REST = float(sys.argv[sys.argv.index('start') + 1]) if 'start' in sys.argv else .5, 30, 60     # 腕を少し下げた姿から始め、下ろし、落ち着くまで待つ
def tailor(name, faces, pin, grow, stiff, mass, over=None):
    t0 = time.time(); p, W, tri = (I[f'{name}_{k}'] for k in ('p', 'W', 'tri')); g = clean(obj(name, p, tri)); bpy.context.view_layer.objects.active = g; g.select_set(True)
    r = bpy.ops.object.quadriflow_remesh(mode='FACES', target_faces=faces, use_preserve_boundary=True, use_mesh_symmetry=False, seed=1); assert r == {'FINISHED'}, r; print(name, len(g.data.vertices), 'verts', len(g.data.polygons), 'faces')
    g = cut(g, CUT[name]); P = verts(g.data); w = spread(P, p, tri, W); w /= w.sum(1, keepdims=True)
    body = obj('body_' + name, I['body_p'], I['body_tri']); body.shape_key_add(name='Basis'); N = 9
    for i in range(N):
        k = body.shape_key_add(name=f'k{i}'); u = START + (1 - START) * i / (N - 1); k.data.foreach_set('co', to(skin(I['body_p'], I['body_W'], u)).ravel()); f = 1 + MOVE * i / (N - 1); step = MOVE / (N - 1)
        for fr, v in ((f - step, 0), (f, 1), (f + step, 0 if i < N - 1 else 1)): k.value = v; k.keyframe_insert('value', frame=fr)
    A = body.data.shape_keys.animation_data.action
    curves = A.fcurves if hasattr(A, 'fcurves') else [c for l in A.layers for s in l.strips for b in s.channelbags for c in b.fcurves]
    for c in curves:
        for q in c.keyframe_points: q.interpolation = 'LINEAR'
    m = body.modifiers.new('c', 'COLLISION'); body.collision.thickness_outer = .003; body.collision.thickness_inner = .02; body.collision.cloth_friction = 3
    if over:     # 先に仕立てた服の上に重ねる
        d = np.load(D / f'{over}.npz'); q = obj('under', d['x'], d['faces']); q.modifiers.new('c', 'COLLISION'); q.collision.thickness_outer = .002; q.collision.thickness_inner = .01
    g.data.vertices.foreach_set('co', to(skin(P, w, START)).ravel()); g.data.update()
    vg = g.vertex_groups.new(name='pin'); weight = pin(P)
    for i in np.nonzero(weight > 0)[0]: vg.add([int(i)], float(weight[i]), 'REPLACE')
    c = g.modifiers.new('cloth', 'CLOTH'); s = c.settings; s.quality = 9; s.mass = mass; s.air_damping = 1.5; s.tension_stiffness = s.compression_stiffness = 18; s.shear_stiffness = 6; s.bending_stiffness = stiff; s.tension_damping = s.compression_damping = 8; s.shear_damping = 6; s.bending_damping = .5
    s.vertex_group_mass = 'pin'; s.pin_stiffness = 1; s.shrink_min = -grow; q = c.collision_settings; q.distance_min = .003; q.collision_quality = 4; q.use_self_collision = True; q.self_distance_min = .002
    scene.frame_end = MOVE + REST + 5; c.point_cache.frame_end = scene.frame_end
    for f in range(1, MOVE + REST): scene.frame_set(f)
    e = g.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; X = verts(e); print(name, 'sim', round(time.time() - t0), 's', X.min(0).round(3), X.max(0).round(3), 'nan', np.isnan(X).any())
    g.data.calc_loop_triangles(); np.savez(D / f'{name}.npz', pat=P, W=w, x=X, faces=np.array([list(t.vertices) for t in g.data.loop_triangles]))
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)

if __name__ == '__main__':
    s = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1)
    fine = 2 if 'rough' in sys.argv else 1
    if sys.argv[-1] != 'shirt': tailor('shorts', 6500, lambda p: s(p[:, 1], 1.0, 1.02), .015, 2.0, .3)
    if sys.argv[-1] != 'shorts': tailor('shirt', 11000 // fine, lambda p: s(p[:, 1] + .65 * p[:, 2], 1.432, 1.448) * (np.abs(p[:, 0]) < .12), .02, float(sys.argv[sys.argv.index('bend') + 1]) if 'bend' in sys.argv else 1.2, .25, 'shorts')
