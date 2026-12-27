"""縦ショートの共通の道具(2026-12-25)。題材ごとの場面のファイルを読みこんで描く。ふだんは `python -m naze.vshort` から呼ばれる。
blender -b -P base.py -- 場面.py 出力フォルダ 幅 高さ コマ(1,60,… か 1-240 か @番号を書いたファイル) サンプル数 cues.json

場面のファイルに書くもの(import は要らない。ここの関数がそのまま使える):
    物を作る: box, cyl, ball, mesh, grid, empty, ground(地面と断面), pbr(写真の質感), flat(単色)
              bpy.ops.mesh.primitive_… は使わない(1 個 0.1〜0.2 秒。数百個で起動が 1 分以上のびる)
    ファイルの 1 行目に kit() と書くと、kit3d.py の部品(水そう・矢・湯気・泡・管・断面・場面の呼び分け)も使える
    def pose(k, u, s, d, at):   # k 番目の場面、u=0〜1 の進み、s=場面の頭からの秒、d=場面の長さ、at={字幕の言葉: 場面の頭からの秒}
        show(物, True/False) で出し入れし、位置・回転・大きさを決めて、最後に look(カメラの位置, 見る所, レンズ, 明かり)
        見せない物は毎回 show(…, False) から始める(前の場面の物が残る)
"""
import glob
import json
import math
import os
import random
import sys
import tempfile
import time

import bmesh
import bpy
import numpy as np
from mathutils import Vector, noise

SCENE, out, RW, RH, FR, SAMP, CUES = sys.argv[sys.argv.index("--") + 1:]
SHOTS = json.load(open(CUES, encoding="utf-8"))["shots"]
T = "C:/Users/なみ/dev/assets3d/polyhaven/"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
random.seed(4)
PI_ = math.pi


# ---- 質感 ----
def img(nt, name, kind, vec, color=False):
    n = nt.nodes.new("ShaderNodeTexImage")
    n.image = bpy.data.images.load(f"{T}tex/{name}_{kind}.jpg", check_existing=True)
    n.image.colorspace_settings.name = "sRGB" if color else "Non-Color"
    n.projection, n.projection_blend = "BOX", .3
    nt.links.new(vec, n.inputs[0])
    return n


def pbr(name, scale, tint=(1, 1, 1), bump=1.0, metal=0.0, rough=None):
    m = bpy.data.materials.new(name + str(scale))
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    co, mp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (scale,) * 3
    nt.links.new(co.outputs["Object"], mp.inputs[0])
    c = img(nt, name, "Diffuse", mp.outputs[0], True)
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value = 1
    mix.inputs[7].default_value = (*tint, 1)
    nt.links.new(c.outputs[0], mix.inputs[6])
    nt.links.new(mix.outputs[2], b.inputs["Base Color"])
    r, nm = img(nt, name, "Rough", mp.outputs[0]), nt.nodes.new("ShaderNodeBump")
    nt.links.new(r.outputs[0], b.inputs["Roughness"])
    h = img(nt, name, "Displacement", mp.outputs[0])
    nm.inputs["Strength"].default_value, nm.inputs["Distance"].default_value = min(1, bump), .25 * bump
    nt.links.new(h.outputs[0], nm.inputs["Height"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    b.inputs["Metallic"].default_value = metal
    if rough is not None:
        for l in list(b.inputs["Roughness"].links):
            nt.links.remove(l)
        b.inputs["Roughness"].default_value = rough
    return m


def flat(name, col, rough=.5, metal=0.0, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rough, metal
    if emit:
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (*col, 1), emit
    return m


def strata():
    """深さで岩が変わる切り口。"""
    m = pbr("cliff_side", .11, (1, .96, .9), 1.0)
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    old = b.inputs["Base Color"].links[0].from_socket
    co, sep = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(co.outputs["Object"], sep.inputs[0])
    ns = nt.nodes.new("ShaderNodeTexNoise")
    ns.inputs["Scale"].default_value, ns.inputs["Detail"].default_value = .22, 6
    nt.links.new(co.outputs["Object"], ns.inputs["Vector"])
    ad = nt.nodes.new("ShaderNodeMath")
    ad.operation = "MULTIPLY_ADD"
    ad.inputs[1].default_value = 5.0
    nt.links.new(ns.outputs[0], ad.inputs[0])
    nt.links.new(sep.outputs[2], ad.inputs[2])
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs[1].default_value, mr.inputs[2].default_value = -50, 3
    nt.links.new(ad.outputs[0], mr.inputs[0])
    rp = nt.nodes.new("ShaderNodeValToRGB")
    e = rp.color_ramp.elements
    e[0].position, e[0].color = 0, (.44, .36, .33, 1)
    e[1].position, e[1].color = 1, (.20, .15, .10, 1)
    for p, c in ((.18, (.58, .50, .46, 1)), (.36, (.47, .42, .40, 1)), (.465, (.62, .53, .48, 1)), (.49, (.36, .38, .36, 1)), (.66, (.45, .47, .44, 1)), (.80, (.54, .52, .47, 1)), (.93, (.48, .41, .33, 1)), (.965, (.22, .16, .11, 1))):
        x = e.new(p)
        x.color = c
    nt.links.new(mr.outputs[0], rp.inputs[0])
    wv = nt.nodes.new("ShaderNodeTexWave")                       # しま
    wv.bands_direction = "Z"
    wv.inputs["Scale"].default_value, wv.inputs["Distortion"].default_value, wv.inputs["Detail"].default_value = .30, 11, 5
    wv.inputs["Detail Scale"].default_value = .35
    nt.links.new(co.outputs["Object"], wv.inputs[0])
    m1, m2 = nt.nodes.new("ShaderNodeMix"), nt.nodes.new("ShaderNodeMix")
    for q, bt, f in ((m1, "OVERLAY", .85), (m2, "SOFT_LIGHT", .16)):
        q.data_type, q.blend_type = "RGBA", bt
        q.inputs[0].default_value = f
    nt.links.new(rp.outputs[0], m1.inputs[6])
    nt.links.new(old, m1.inputs[7])
    nt.links.new(m1.outputs[2], m2.inputs[6])
    nt.links.new(wv.outputs[0], m2.inputs[7])
    nt.links.new(m2.outputs[2], b.inputs["Base Color"])
    b.inputs["Specular IOR Level"].default_value = .25
    sat = nt.nodes.new("ShaderNodeHueSaturation")                # 赤くなりすぎないように
    sat.inputs["Saturation"].default_value = .62
    nt.links.new(m2.outputs[2], sat.inputs["Color"])
    nt.links.new(sat.outputs[0], b.inputs["Base Color"])
    return m


def mesh(name, v, f, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in v], [], f)
    me.materials.append(mat)
    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    return o


def grid(nx, ny, fn):
    v = [fn(i, j) for j in range(ny) for i in range(nx)]
    f = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(ny - 1) for i in range(nx - 1)]
    return v, f


def fb(x, y, z, s, o=4):
    return noise.fractal(Vector((x * s, y * s, z * s)), 1.0, 2.1, o)


def ground(r=1.15, deep=-47.0, grass="aerial_grass_rock", tint=(.62, .66, .50), flat_x=15):
    """地面(z=0、奥は +y)と、手前(y=0)で切った断面。真ん中に半径 r・深さ deep の穴。r=0 なら穴なし。flat_x より内は平ら。"""
    xs = np.concatenate([np.linspace(-34, -3, 90), np.linspace(-2.9, 2.9, 116), np.linspace(3, 34, 90)])
    zs = np.concatenate([np.linspace(0, deep + 3, 330), np.linspace(deep + 2.9, deep - 3, 90), np.linspace(deep - 3.3, deep - 15, 40)])

    def face(i, j):
        x, z = float(xs[i]), float(zs[j])
        rr = r * (1 + .10 * fb(0, 7, z, .8, 3) + .05 * fb(x, 3, z, 2.2, 2))
        if z < deep + 1.0:
            rr *= math.sqrt(max(0, 1 - ((deep + 1.0 - z) / 1.3) ** 2)) if z > deep - .3 else 0
        y = .55 * fb(x, 0, z, .16) + .16 * fb(x, 5, z, .9)
        y *= min(1, abs(abs(x) - rr) / .5 + .25)
        if abs(x) < rr:
            y += math.sqrt(rr * rr - x * x) * 1.15
        g = .5 * fb(x, 0, 0, .12) if j == 0 else 0
        return (x, y, z + (g if j == 0 else 0))

    v, f = grid(len(xs), len(zs), face)
    mesh("face", v, [q[::-1] for q in f], strata())

    # ---- 地上 ----
    def land(i, j):
        x = -160 + 320 * i / 259
        y = .0 + (j / 219) ** 1.9 * 300
        z = .5 * fb(x, 0, 0, .12) * (1 if j == 0 else math.exp(-y / 6)) + (.7 * fb(x, y, 2, .07) + .25 * fb(x, y, 4, .4)) * min(1, y / 8)
        h = max(0, y - 60) / 60
        z += h * (5 + 11 * fb(x, y, 9, .006, 6)) * min(1, h * .7)
        if abs(x) < flat_x and y < 22:
            z *= .15
        return (x, y if j else .1, z)

    v, f = grid(260, 220, land)
    mesh("land", v, f, pbr(grass, .13, tint, 1.0))


def prim(name, fn, c, mat, smooth=None):
    """bmesh で 1 つ作って置く。smooth=角度(ラジアン)より浅い角だけなめらかに。"""
    bm, me = bmesh.new(), bpy.data.meshes.new(name)
    fn(bm)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    if smooth is not None:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.set_sharp_from_angle(angle=smooth)
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    o.location = c
    return o


def box(c, s, mat, bev=.05):
    def f(bm):
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=s, verts=bm.verts)
    o = prim("box", f, c, mat)
    if bev:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments = bev, 2
    return o


def cyl(c, r, h, mat, n=40, r2=None, parent=None):
    o = prim("cyl", lambda bm: bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h), c, mat, .6)
    if parent:
        o.parent = parent
    return o


def ball(r, mat, sub=3, parent=None, loc=(0, 0, 0), scale=(1, 1, 1)):
    o = prim("ball", lambda bm: bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r), loc, mat, PI_)
    o.parent, o.scale = parent, scale
    return o


def ease(u):
    u = min(max(u, 0), 1)
    return u * u * (3 - 2 * u)


def lerp(a, b, u):
    return tuple(p + (q - p) * u for p, q in zip(a, b))


def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    sc.collection.objects.link(o)
    o.parent, o.location = parent, loc
    return o


def show(o, on):
    for q in [o] + list(o.children_recursive):
        q.hide_render = not on


# ---- 光 ----
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
nt = w.node_tree
env = nt.nodes.new("ShaderNodeTexEnvironment")
env.image = bpy.data.images.load(T + "partly_cloudy_2k.hdr")
mp, tc = nt.nodes.new("ShaderNodeMapping"), nt.nodes.new("ShaderNodeTexCoord")
mp.inputs["Rotation"].default_value = (0, 0, math.radians(200))
nt.links.new(tc.outputs["Generated"], mp.inputs[0])
nt.links.new(mp.outputs[0], env.inputs[0])
nt.links.new(env.outputs[0], nt.nodes["Background"].inputs[0])
nt.nodes["Background"].inputs[1].default_value = .75
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sc.collection.objects.link(sun)
sun.data.energy, sun.data.angle, sun.data.color = 3.6, .02, (1, .93, .82)
sun.rotation_euler = (math.radians(48), 0, math.radians(-38))
glow = bpy.data.objects.new("glow", bpy.data.lights.new("glow", "POINT"))
sc.collection.objects.link(glow)
glow.data.color, glow.data.energy, glow.data.shadow_soft_size = (1, .42, .12), 260, .5
glow.data.energy = 0                                             # 火花・熱の明かり。使う場面で glow.location と energy を決める
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.sensor_fit, cam.data.sensor_height, cam.data.lens = "VERTICAL", 36, 34
key = bpy.data.objects.new("key", bpy.data.lights.new("key", "AREA"))
sc.collection.objects.link(key)
key.data.size, key.data.color, key.parent, key.location = 5, (1, .95, .88), cam, (-5, 5, 0)
key.rotation_euler = (math.radians(-22), math.radians(-22), 0)
sc.view_settings.view_transform = "AgX"


def look(p, q, lens, power):
    cam.location = p
    cam.rotation_euler = (Vector(q) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens, key.data.energy = lens, power


def kit():
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kit3d.py")
    exec(compile(open(p, encoding="utf-8").read(), p, "exec"), globals())


# ---- 場面 ----
exec(compile(open(SCENE, encoding="utf-8").read(), SCENE, "exec"))

# ---- 書き出し ----
sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
ev = sc.eevee
ev.taa_render_samples = int(SAMP)
for a, v_ in (("use_raytracing", True), ("use_shadows", True), ("use_fast_gi", True)):
    if hasattr(ev, a):
        setattr(ev, a, v_)
sc.render.resolution_x, sc.render.resolution_y, sc.render.fps = int(RW), int(RH), 30
hz = bpy.data.materials.new("haze")                              # 遠くのかすみ
hz.use_nodes = True
hn = hz.node_tree
vs = hn.nodes.new("ShaderNodeVolumePrincipled")
vs.inputs["Density"].default_value, vs.inputs["Color"].default_value = .0022, (.75, .85, 1, 1)
hn.links.new(vs.outputs[0], hn.nodes["Material Output"].inputs["Volume"])
hn.nodes.remove(hn.nodes["Principled BSDF"])
box((0, 160, 25), (400, 300, 70), hz, 0)
if hasattr(ev, "volumetric_end"):
    ev.volumetric_end = 400
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.view_settings.exposure = .35
sc.render.image_settings.file_format = "JPEG"
sc.render.image_settings.quality = 94
if FR[0] == "@":                                                  # コマンドの長さに上限があるので、多いときはファイルで受け取る
    FR = open(FR[1:]).read()
fs = range(*[int(x) + i for i, x in enumerate(FR.split("-"))]) if "-" in FR else [int(x) for x in FR.split(",")]
PRE = os.path.join(tempfile.gettempdir(), "naze_vshort_pre.*")    # 下見が描いているあいだの目印(naze/vshort.py が置く)
for n in fs:
    while int(SAMP) > 4 and any(time.time() - os.path.getmtime(p) < 600 for p in glob.glob(PRE) if os.path.exists(p)):
        time.sleep(1)                                             # 本番は下見に譲る。重なると、どちらも 5〜10 倍遅い
    t0 = time.time()
    tm = (n - 1) / 30
    k = max(i for i, x in enumerate(SHOTS) if i == 0 or tm >= x["t0"] - 1e-6)
    a, b = SHOTS[k]["t0"], SHOTS[k]["t1"]
    pose(k, min(1, (tm - a) / (b - a)), tm - a, b - a, SHOTS[k]["at"])      # noqa: F821  場面のファイルが決める
    sc.render.filepath = f"{out}/{n:04d}.jpg"
    bpy.ops.render.render(write_still=True)
    print("KOMA", n, round(time.time() - t0, 2), flush=True)
