# 葉・針葉・芝の絵を Blender で焼く。  blender -b -P tool/golf/tex.py -- build/tex
import bpy, math, os, random, sys
from mathutils import Vector, Matrix, Euler
OUT = os.path.abspath(sys.argv[sys.argv.index('--') + 1]); random.seed(5); R = random.random

def reset(size, ortho, clear=True):
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.samples = 48; s.cycles.use_denoising = False; s.cycles.device = 'CPU'
    s.render.resolution_x = s.render.resolution_y = size; s.render.film_transparent = clear; s.view_settings.view_transform = 'Standard'; s.render.image_settings.color_mode = 'RGBA' if clear else 'RGB'
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = ortho; o = bpy.data.objects.new('c', c); o.location = (0, 0, 10); s.collection.objects.link(o); s.camera = o
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .75; s.world = w
    l = bpy.data.lights.new('l', 'SUN'); l.energy = 2.2; l.angle = .2; lo = bpy.data.objects.new('l', l); lo.rotation_euler = (math.radians(35), math.radians(-25), 0); s.collection.objects.link(lo)

def mat(col, trans=.3):
    m = bpy.data.materials.new('m'); m.use_nodes = True; n = m.node_tree.nodes; b = n['Principled BSDF']; b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = .55
    return m

def obj(verts, faces, mats, idx):
    me = bpy.data.meshes.new('x'); me.from_pydata(verts, [], faces); [me.materials.append(m) for m in mats]
    for p, i in zip(me.polygons, idx): p.material_index = i; p.use_smooth = True
    o = bpy.data.objects.new('x', me); bpy.context.scene.collection.objects.link(o)

def render(name): bpy.context.scene.render.filepath = f'{OUT}/{name}.png'; bpy.ops.render.render(write_still=True)

# 色は灰色で焼き、ゲームの側で木ごとの色を掛ける。黄みと青みの差だけ少し残す
GREY = [(.42, .5, .3), (.5, .56, .34), (.58, .62, .36), (.66, .7, .42), (.36, .45, .32)]

# 広葉樹の葉の束
reset(512, 2.0); V, F, I = [], [], []
def leaf(p, ang, L, tilt, roll, mi):
    M = Matrix.Translation(p) @ Euler((0, 0, ang)).to_matrix().to_4x4() @ Euler((roll, tilt, 0)).to_matrix().to_4x4(); b = len(V); n = 6
    for i in range(n + 1):
        t = i / n; w = L * .3 * math.sin(math.pi * t ** .75) * (1 - .15 * t)
        for s in (-1, 0, 1): V.append(M @ Vector((t * L, s * w, -abs(s) * -w * .35 - t * t * L * .18)))
    for i in range(n):
        for s in (0, 1): a = b + i * 3 + s; F.append((a, a + 1, a + 4, a + 3)); I.append(mi)
for k in range(190):
    r = .78 * R() ** .62; a = R() * 6.283; L = .24 + R() * .12
    leaf(Vector((math.cos(a) * r * .86, math.sin(a) * r * .86, (1 - r) * .7 + R() * .25)), a + (R() - .5) * 1.9, L * (1 - .25 * r), (R() - .5) * .9, (R() - .5) * 1.2, int(R() * 5))
obj(V, F, [mat(c) for c in GREY], I); render('leaf')

# 針葉樹の枝
reset(512, 2.0); V, F, I = [], [], []
def needle(p, d, L, mi):
    s = Vector((-d.y, d.x, 0)).normalized() * .011; b = len(V); V.extend([p - s, p + s, p + d * L + s * .2, p + d * L - s * .2]); F.append((b, b + 1, b + 2, b + 3)); I.append(mi)
def twig(p, a, L, n):
    d = Vector((math.cos(a), math.sin(a), 0))
    for i in range(n):
        t = i / n; q = p + d * L * t; q.z = .1 + R() * .2
        for s in (-1, 1): b = a + s * (.75 + R() * .5 - t * .3); needle(q, Vector((math.cos(b), math.sin(b), (R() - .3) * .5)), .13 + R() * .07, int(R() * 5))
twig(Vector((-.93, 0, 0)), 0, 1.75, 95)
for i in range(11):
    t = i / 11
    for s in (-1, 1): twig(Vector((-.8 + t * 1.45, 0, 0)), s * (.95 - t * .25) + (R() - .5) * .2, .78 * (1 - t * .72), 44)
obj(V, F, [mat(c) for c in GREY], I); render('pine')

# 真上から見た芝。端と端がつながる
reset(1024, 2.0, False); V, F, I = [], [], []
for k in range(15000):
    x, y = R() * 2 - 1, R() * 2 - 1; a = R() * 6.283; L = .07 + R() * .09; w = .0065 + R() * .003; d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0)) * w; mi = int(R() * 5); h = R() * .12
    for ox in ((0,) if abs(x) < .8 else (0, -2 if x > 0 else 2)):
        for oy in ((0,) if abs(y) < .8 else (0, -2 if y > 0 else 2)):
            p = Vector((x + ox, y + oy, 0)); b = len(V)
            for t, z in ((0, 0), (.45, .06 + h), (1, .05 + h * .8)): V.extend([p + d * L * t - s * (1 - t * .85) + Vector((0, 0, z)), p + d * L * t + s * (1 - t * .85) + Vector((0, 0, z))])
            for j in (0, 2): F.append((b + j, b + j + 1, b + j + 3, b + j + 2)); I.append(mi)
b = len(V); V.extend([(-2, -2, -.02), (2, -2, -.02), (2, 2, -.02), (-2, 2, -.02)]); F.append((b, b + 1, b + 2, b + 3)); I.append(5)
obj(V, F, [mat(c) for c in GREY] + [mat((.10, .13, .07))], I); render('grass')

