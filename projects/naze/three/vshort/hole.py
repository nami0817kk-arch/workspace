"""縦ショートの写実の見本: 地面を切った断面と、下りていく穴(2026-12-25)。
blender -b -P hole.py -- 出力フォルダ 幅 高さ コマ番号(1,60,…  か 1-240) [サンプル数]"""
import math
import random
import sys

import bpy
import numpy as np
from mathutils import Vector, noise

out, RW, RH, FR = sys.argv[sys.argv.index("--") + 1:][:4]
SAMP = int((sys.argv[sys.argv.index("--") + 1:] + ["32"])[4]) if len(sys.argv[sys.argv.index("--") + 1:]) > 4 else 32
T = "C:/Users/なみ/dev/assets3d/polyhaven/"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
random.seed(4)
R, DEEP = 1.15, -47.0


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


# ---- 断面 ----
xs = np.concatenate([np.linspace(-34, -3, 90), np.linspace(-2.9, 2.9, 116), np.linspace(3, 34, 90)])
zs = np.concatenate([np.linspace(0, -44, 330), np.linspace(-44.1, -50, 90), np.linspace(-50.3, -62, 40)])


def face(i, j):
    x, z = float(xs[i]), float(zs[j])
    rr = R * (1 + .10 * fb(0, 7, z, .8, 3) + .05 * fb(x, 3, z, 2.2, 2))
    if z < DEEP + 1.0:
        rr *= math.sqrt(max(0, 1 - ((DEEP + 1.0 - z) / 1.3) ** 2)) if z > DEEP - .3 else 0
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
    if abs(x) < 15 and y < 22:
        z *= .15
    return (x, y if j else .1, z)


v, f = grid(260, 220, land)
mesh("land", v, f, pbr("aerial_grass_rock", .13, (.62, .66, .50), 1.0))

conc = pbr("concrete_wall_008", .22, (.95, .93, .88), .5)
dark, glass = flat("dark", (.05, .06, .07), .5), flat("glass", (.10, .16, .2), .08, .6)
steel, alu, rust = flat("steel", (.42, .44, .46), .32, 1.0), flat("alu", (.74, .77, .80), .24, 1.0), pbr("rusty_metal_02", .5, (1, 1, 1), .5, .6)


def box(c, s, mat, bev=.05):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c)
    o = bpy.context.object
    o.scale = s
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(mat)
    if bev:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments = bev, 2
    return o


def cyl(c, r, h, mat, n=40, r2=None, parent=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=n, location=c)
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r2, depth=h, vertices=n, location=c)
    o = bpy.context.object
    bpy.ops.object.shade_auto_smooth(angle=.6)
    o.data.materials.append(mat)
    if parent:
        o.parent = parent
    return o


# やぐらの建物(写真の塔をもとにした形)
ty = 4.2
box((0, ty, 8.2), (5.0, 5.0, 16.4), conc, .12)
for k in range(8):
    box((0, ty, 1.6 + k * 2.0), (5.16, 5.16, .16), conc, .03)
for q in (-1.7, 1.7):                                            # 角の柱
    for w_ in (-1.7, 1.7):
        box((q * 1.5, ty + w_ * 1.5, 8.2), (.34, .34, 16.6), conc, .04)
for k in range(7):
    box((0, ty - 2.5, 3.1 + k * 2.0), (.55, .12, .75), glass, .02)
    box((2.5, ty, 3.1 + k * 2.0), (.12, .55, .75), glass, .02)
box((0, ty, 17.0), (3.7, 3.7, 1.4), conc, .1)
box((0, ty, 18.2), (2.2, 2.2, 1.2), conc, .1)
cyl((0, ty, 20.2), .07, 3.2, steel, 12)
box((-9.0, ty + 3, 1.9), (11, 6, 3.8), conc, .1)
box((9.5, ty + 5, 1.6), (12, 6, 3.2), conc, .1)
for k in range(5):
    box((-13 + k * 2.0, ty - .02, 2.2), (1.1, .12, 1.2), glass, .02)
    box((5 + k * 2.1, ty + 1.98, 1.9), (1.2, .12, 1.0), glass, .02)
box((0, ty - 2.55, 1.0), (1.9, .14, 2.0), dark, .02)
for k in range(9):                                               # 置いてある管
    cyl((-6.3 + .0 * k, 1.6 + .32 * (k % 5) + .16 * (k // 5), .22 + .27 * (k // 5)), .15, 7, alu, 18).rotation_euler = (0, math.pi / 2, 0)

stone = pbr("rocky_terrain_02", .35, (.9, .88, .84), .6)
for k in range(190):
    x, y_ = random.uniform(-60, 60), 1.2 + random.random() ** 1.6 * 75
    if abs(x) < 17 and y_ < 14:
        continue
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=random.uniform(.12, .42) * (1 + y_ / 30), location=(x, y_, .05))
    o = bpy.context.object
    for p in o.data.vertices:
        p.co *= 1 + .45 * noise.noise(p.co * 2.2 + Vector((k, 0, 0)))
    o.scale = (1.2, 1, .6)
    o.data.materials.append(stone)

# ---- 管と刃 ----
cy = .62
ro = bpy.data.objects.new("rot", None)
sc.collection.objects.link(ro)
ro.location = (0, cy, 0)
cyl((0, cy, (1 + DEEP + 2.9) / 2 + .2), .40, 1 - DEEP - 2.9, alu, 48)
z = -3.0
while z > DEEP + 5:
    cyl((0, cy, z), .54, .9, steel, 48)
    cyl((0, cy, z + .62), .54, .34, steel, 48, .41)
    cyl((0, cy, z - .62), .41, .34, steel, 48, .54)
    z -= 4.6
zb = DEEP + .15
yellow = flat("bitpaint", (.80, .46, .05), .38, .35)
cyl((0, 0, zb + 2.6), .62, 1.4, yellow, 48, None, ro)
cyl((0, 0, zb + 1.55), .62, .7, yellow, 48, .92, ro)
for k in range(3):                                               # 3 つの歯の車
    a = k * 2 * math.pi / 3
    e = bpy.data.objects.new("arm", None)
    sc.collection.objects.link(e)
    e.parent = ro
    e.rotation_euler = (0, 0, a)
    leg = box((0, 0, 0), (.62, .5, 1.3), yellow, .1)
    leg.parent = e
    leg.location = (.62, 0, zb + .95)
    leg.rotation_euler = (0, .12, 0)
    w = bpy.data.objects.new("wheel", None)
    sc.collection.objects.link(w)
    w.parent = e
    w.location = (.50, 0, zb + .42)
    w.rotation_euler = (0, math.radians(-62), 0)
    ax = bpy.data.objects.new("axle", None)
    sc.collection.objects.link(ax)
    ax.parent = w
    c = cyl((0, 0, 0), .52, .62, steel, 40, .16, ax)
    for row, (rr, zz, n) in enumerate(((.50, -.22, 15), (.38, .02, 12), (.25, .24, 8))):
        for q in range(n):
            an = 2 * math.pi * q / n + row * .2
            t = cyl((rr * math.cos(an), rr * math.sin(an), zz), .062, .2, flat("tooth", (.78, .79, .8), .22, 1) if q == 0 and row == 0 and k == 0 else bpy.data.materials["tooth"], 10, .028, ax)
            t.rotation_euler = (0, math.radians(72), an)
    for fr in (1, 401):
        ax.rotation_euler = (0, 0, -fr * .42)
        ax.keyframe_insert("rotation_euler", frame=fr)
for fr in (1, 401):
    ro.rotation_euler = (0, 0, fr * .13)
    ro.keyframe_insert("rotation_euler", frame=fr)

# けずれた岩のかけら
rockm = pbr("dark_rock", .9, (1.5, 1.25, 1.1), .6)
for k in range(150):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=random.uniform(.025, .10))
    o = bpy.context.object
    for p in o.data.vertices:
        p.co *= random.uniform(.6, 1.25)
    o.data.materials.append(rockm)
    a, r0, per, ph = random.uniform(math.pi, 2 * math.pi), random.uniform(.5, 1.0), random.randint(26, 60), random.random()
    for fr in range(150, 402, 3):
        u = (fr / per + ph) % 1
        o.location = (r0 * math.cos(a) * (.7 + .5 * u), cy + r0 * .75 * math.sin(a) * (.7 + .5 * u), zb + .05 + 4.4 * u * random.uniform(.96, 1.04))
        o.rotation_euler = (u * 9, u * 7, a)
        o.scale = (min(1, (1 - u) * 5, u * 9),) * 3
        for q in ("location", "rotation_euler", "scale"):
            o.keyframe_insert(q, frame=fr)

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
glow.location = (0, -.7, DEEP + .1)

# ---- カメラ ----
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
tgt = bpy.data.objects.new("tgt", None)
sc.collection.objects.link(tgt)
k = cam.constraints.new("TRACK_TO")
k.target, k.track_axis, k.up_axis = tgt, "TRACK_NEGATIVE_Z", "UP_Y"
cam.data.lens, cam.data.sensor_fit, cam.data.sensor_height = 34, "VERTICAL", 36
for fr, p, q in ((1, (24, -40, 20), (0, 3, 5)), (55, (13, -34, 7), (0, 2, -1)), (110, (4, -20, -12), (0, .5, -14)), (185, (-3.5, -14, -38), (0, .5, -41)), (240, (-4.2, -8.4, -43.2), (0, .5, -45.4)), (300, (2.6, -7.4, -43.6), (0, .5, -45.5))):
    cam.location, tgt.location = p, q
    cam.keyframe_insert("location", frame=fr)
    tgt.keyframe_insert("location", frame=fr)
key = bpy.data.objects.new("key", bpy.data.lights.new("key", "AREA"))     # カメラといっしょに動く明かり
sc.collection.objects.link(key)
key.data.energy, key.data.size, key.data.color = 620, 5, (1, .95, .88)
key.parent = cam
key.location = (-5, 5, 0)
key.rotation_euler = (math.radians(-22), math.radians(-22), 0)

# ---- 書き出し ----
sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
ev = sc.eevee
ev.taa_render_samples = SAMP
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
fs = range(*[int(x) + i for i, x in enumerate(FR.split("-"))]) if "-" in FR else [int(x) for x in FR.split(",")]
import time  # noqa: E402

for n in fs:
    t0 = time.time()
    sc.frame_set(n)
    sc.render.filepath = f"{out}/{n:04d}.jpg"
    bpy.ops.render.render(write_still=True)
    print("KOMA", n, round(time.time() - t0, 2), flush=True)
