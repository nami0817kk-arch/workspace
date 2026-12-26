"""深海の熱水のショート 2 本で共通の舞台(three/vshort/base.py の中で exec される。bpy・box・cyl・pbr・flat・mesh・grid・fb・ease・lerp・empty・show・look・sun・glow・cam・key が使える)。
水の中の暗い青・海底・煙突・煙の粒・台所のなべ・泡と矢・海水のブロック・温度計・潜水艇。見せない物は毎回 show(…, False) から始める。
概念図。大きさ・流れは目安。"""
import math
import random

random.seed(11)

# ---- 水の中の世界 ----
_w = bpy.data.worlds["w"]
_bg = _w.node_tree.nodes["Background"]
for _l in list(_w.node_tree.links):
    if _l.to_node == _bg:
        _w.node_tree.links.remove(_l)


def sky(col, strength=1.0):
    _bg.inputs[0].default_value, _bg.inputs[1].default_value = (*col, 1), strength


sun.data.energy = 0
sky((.004, .02, .07))


def vol(name, col, dens):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = m.node_tree
    vs = n.nodes.new("ShaderNodeVolumePrincipled")
    vs.inputs["Density"].default_value, vs.inputs["Color"].default_value = dens, (*col, 1)
    n.links.new(vs.outputs[0], n.nodes["Material Output"].inputs["Volume"])
    n.nodes.remove(n.nodes["Principled BSDF"])
    return m


FOG = box((0, -14, 6), (70, 60, 30), vol("seafog", (.25, .55, 1.0), .018), 0)


def glassy(name, col, alpha, emit=0.0, rough=.2):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Alpha"].default_value, b.inputs["Roughness"].default_value = alpha, rough
    if emit:
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (*col, 1), emit
    for a, v in (("surface_render_method", "BLENDED"), ("blend_method", "BLEND")):
        try:
            setattr(m, a, v)
        except Exception:
            pass
    return m


M_BLK = flat("smoke", (.012, .012, .014), .6)                       # 黒い粒
M_CLR = glassy("clear", (.62, .82, 1.0), .35, 1.2)                 # すんだ熱い水
M_WHT = glassy("steam", (.95, .96, 1.0), .55, .4, .6)              # 水蒸気
M_SEA = glassy("seablk", (.16, .45, .95), .55, .5, .1)             # 海水のブロック
M_RED = flat("hot", (1, .22, .05), .4, 0, 3.0)
M_STEEL = flat("steel2", (.60, .62, .66), .3, 1.0)
M_POT = flat("potred", (.62, .08, .06), .35, .6)
M_ARW = flat("arrow", (1, .78, .1), .4, 0, 1.2)
M_WTR = glassy("water", (.35, .65, 1.0), .55, .3, .05)
ROCK = pbr("dark_rock", .35, (.55, .5, .46), .6)
CHM = pbr("rusty_metal_02", .5, (.42, .36, .32), .6, .2)

# ---- 海底・煙突 ----
_sb = lambda i, j: (-40 + 80 * i / 140, -45 + 70 * j / 100, .7 * fb(-40 + 80 * i / 140, -45 + 70 * j / 100, 0, .12) + .18 * fb(i, j, 3, .5) - (0 if abs(-40 + 80 * i / 140) > 3 or abs(-45 + 70 * j / 100) > 3 else .3))
_v, _f = grid(141, 101, _sb)
SEABED = mesh("seabed", _v, _f, ROCK)
CH_H = 6.0
CHIM = empty("chimney")
cyl((0, 0, CH_H / 2), 1.5, CH_H, CHM, 36, .62, CHIM)
for _k in range(9):
    _a = _k * 2.4
    _b = cyl((1.1 * math.cos(_a), 1.1 * math.sin(_a), .5 + 3.8 * _k / 9), .38 + .12 * (_k % 3), 1.1, CHM, 12, .2, CHIM)
ORIF = cyl((0, 0, CH_H + .02), .5, .06, M_RED, 24, None, CHIM)
SMK = []                                                          # 煙の粒
for _k in range(80):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
    _o = bpy.context.object
    for _p in _o.data.vertices:
        _p.co *= 1 + .22 * noise.noise(_p.co * 1.7 + Vector((_k, 0, 0)))
    _o.data.materials.append(M_BLK)
    SMK.append((_o, random.random(), random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(.8, 1.3)))


def smoke(s, amount=1.0, speed=.22, h=14.0, clear_h=0.0, wind=(3.0, 0.0), dark=1.0):
    """煙突の上へ昇る粒。clear_h の高さまではすんだ水(白青)、そこから黒く変わる。amount で本数、h で昇る高さ。"""
    n = int(len(SMK) * amount)
    for i, (o, ph, rx, ry, sz) in enumerate(SMK):
        if i >= n:
            o.hide_render = True
            continue
        u = (s * speed * sz + ph) % 1
        z = CH_H + h * u
        o.hide_render = False
        o.location = (rx * (.25 + 1.6 * u) + wind[0] * u * u, ry * (.25 + 1.6 * u) + wind[1] * u * u, z)
        r = (.28 + 1.5 * u) * (1 if clear_h <= 0 or z - CH_H > clear_h else .55)
        o.scale = (r, r, r)
        o.data.materials[0] = M_BLK if (clear_h <= 0 or z - CH_H > clear_h) else M_CLR
        if dark < 1 and z - CH_H > clear_h:
            o.data.materials[0] = M_CLR if (i * .618) % 1 > dark else M_BLK


def smoke_off():
    for o, *_ in SMK:
        o.hide_render = True


# ---- 台所 ----
TABLE = box((0, -1, -.5), (20, 14, 1), flat("table", (.25, .16, .10), .6), .06)


def potset(r, h, col, lid_col, with_lid=True):
    e = empty("pot")
    cyl((0, 0, h / 2), r, h, col, 48, None, e)
    cyl((0, 0, h * .55), r * .93, h * .9, M_WTR, 48, None, e)
    for sd in (-1, 1):
        box((sd * (r + .35), 0, h * .8), (.7, .28, .18), col, .03).parent = e
    lid = empty("lid", e)
    cyl((0, 0, h + .1), r * 1.04, .2, lid_col, 48, None, lid)
    cyl((0, 0, h + .55), .16, .7, M_STEEL, 16, None, lid)
    cyl((0, 0, h + 1.0), .3, .24, M_STEEL, 24, None, lid)
    return e, lid


POT1, LID1 = potset(1.9, 2.0, M_STEEL, M_STEEL)
POT2, LID2 = potset(1.9, 2.0, M_POT, M_STEEL)
VALVE = cyl((0, 0, 3.6), .32, .4, M_STEEL, 24)
VALVE.parent = LID2
STM = []
for _k in range(36):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
    _o = bpy.context.object
    _o.data.materials.append(M_WHT)
    STM.append((_o, random.random(), random.uniform(-1, 1), random.uniform(-1, 1)))
BUB = []                                                          # なべの中の泡
for _k in range(26):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
    _o = bpy.context.object
    _o.data.materials.append(M_WHT)
    BUB.append((_o, random.random(), random.uniform(-1, 1), random.uniform(-1, 1)))


def steam(base, s, amount=1.0, speed=.35, h=7.0, spread=1.0):
    n = int(len(STM) * amount)
    for i, (o, ph, rx, ry) in enumerate(STM):
        o.hide_render = i >= n
        if i < n:
            u = (s * speed + ph) % 1
            o.location = (base[0] + rx * (.3 + 1.3 * u) * spread, base[1] + ry * (.3 + 1.3 * u) * spread, base[2] + h * u)
            r = .12 + .62 * u
            o.scale = (r, r, r * .9)


def bubbles(base, s, n, grow, r0=1.5, rate=.5):
    """なべの中の泡。grow=1 で大きくふくらみ、0 に近いと小さく押さえられている。"""
    for i, (o, ph, rx, ry) in enumerate(BUB):
        o.hide_render = i >= n
        if i < n:
            u = (s * rate + ph) % 1
            r = (.06 + .30 * grow) * (.4 + .9 * u)
            o.location = (base[0] + rx * r0, base[1] + ry * r0, base[2] + 2.6 * u - 1.3)
            o.scale = (r, r, r)


def kitchen(on):
    for o in (TABLE, POT1, POT2):
        show(o, on)
    if not on:
        for o, *_ in STM + BUB:
            o.hide_render = True


# ---- 海水のブロックと板 ----
PLATE = box((0, 0, .1), (1.4, 1.4, .2), M_STEEL, .02)
BLK = [box((0, 0, 1.0 + 1.5 * k), (5.0, 5.0, 1.4), M_SEA, .1) for k in range(14)]
PPL = []                                                          # 大人 5 人ぶんの重さ(単純な人形)
_skin = flat("body", (.85, .6, .45), .6)
for _k in range(5):
    e = empty("p")
    cyl((0, 0, 1.2), .36, 1.7, flat("cloth%d" % _k, [(.2, .3, .8), (.8, .2, .2), (.2, .6, .3), (.9, .7, .1), (.5, .2, .6)][_k], .7), 16, None, e)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.3, location=(0, 0, 2.3))
    _h = bpy.context.object
    _h.data.materials.append(_skin)
    _h.parent = e
    PPL.append(e)


# ---- 温度計 ----
THERM = empty("therm")
cyl((0, 0, 3.0), .28, 6.0, glassy("glass", (.9, .95, 1.0), .25, 0, .05), 24, None, THERM)
LIQ = cyl((0, 0, 0), .16, 1.0, M_RED, 20, None, THERM)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.46, location=(0, 0, -.05))
BULB = bpy.context.object
BULB.data.materials.append(M_RED)
BULB.parent = THERM
DRIP = []
for _k in range(4):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=.2)
    _o = bpy.context.object
    _o.data.materials.append(M_RED)
    DRIP.append(_o)


def therm(base, level, melt=0.0, s=0.0):
    """level 0〜1(液の高さ)、melt 0〜1(とけてたれる)。"""
    show(THERM, True)
    THERM.location = base
    LIQ.scale = (1, 1, max(.02, 5.4 * level))
    LIQ.location = (0, 0, 2.7 * level + .1)
    THERM.scale = (1 - .4 * melt, 1 - .4 * melt, 1 - .5 * melt)
    THERM.rotation_euler = (0, .9 * melt * ease(melt), 0)
    for i, o in enumerate(DRIP):
        o.hide_render = melt < .05
        u = (s * 1.3 + i * .27) % 1
        o.location = (base[0] + .5 * melt, base[1], base[2] - .2 - 3.0 * u * melt)
        o.scale = (1 - u,) * 3


def therm_off():
    show(THERM, False)
    for o in DRIP:
        o.hide_render = True


# ---- 潜水艇 ----
SUB = empty("sub")
box((0, 0, 0), (3.6, 2.0, 1.6), flat("subw", (.92, .92, .9), .4, .2), .3).parent = SUB
bpy.ops.mesh.primitive_uv_sphere_add(radius=.85, location=(1.6, 0, .1))
_c = bpy.context.object
_c.data.materials.append(flat("subc", (.12, .16, .2), .1, .6))
_c.parent = SUB
LAMP = bpy.data.objects.new("lamp", bpy.data.lights.new("lamp", "SPOT"))
sc.collection.objects.link(LAMP)
LAMP.data.energy, LAMP.data.spot_size, LAMP.data.color = 0, 1.0, (1, .97, .9)
ARM = cyl((2.0, 0, -.6), .09, 2.4, M_STEEL, 12, None, SUB)
ARM.rotation_euler = (0, 1.3, 0)


def sub(base, yaw=0.0, lamp=1.0):
    show(SUB, True)
    SUB.location, SUB.rotation_euler = base, (0, 0, yaw)
    LAMP.location = (base[0] + 1.5 * math.cos(yaw), base[1] + 1.5 * math.sin(yaw), base[2])
    LAMP.rotation_euler = (math.radians(90 + 25), 0, yaw - math.pi / 2)
    LAMP.data.energy = 1500 * lamp


def sub_off():
    show(SUB, False)
    LAMP.data.energy = 0


# ---- 矢 ----
ARW = []
for _k in range(12):
    e = empty("arw")
    cyl((0, 0, .7), .09, 1.4, M_ARW, 12, None, e)
    cyl((0, 0, -.1), .30, .5, M_ARW, 16, .01, e)
    ARW.append(e)


def arrows_in(center, r, k, n=8, z0=0.0):
    """球のまわりから中心へ向かう矢(押す力)。k=0 で出さない。"""
    for i, e in enumerate(ARW):
        e.hide_render = False
        show(e, i < n and k > .02)
        if i < n and k > .02:
            a = 2 * math.pi * i / n
            d = r * (1.6 - .5 * k)
            e.location = (center[0] + d * math.cos(a), center[1] + d * math.sin(a), center[2] + z0)
            e.rotation_euler = (math.pi / 2, 0, a - math.pi / 2)
            e.scale = (1, 1, 1)


def arrows_off():
    for e in ARW:
        show(e, False)


# ---- 一括 ----
def reset_all():
    for o in (CHIM, SEABED, FOG, PLATE, LAMP, ORIF):
        show(o, False)
    for o in BLK + PPL:
        show(o, False)
    smoke_off()
    kitchen(False)
    therm_off()
    sub_off()
    arrows_off()
    glow.data.energy = 0
    for o in (TANK, BIGB):
        show(o, False)


def sea(on=True):
    for o in (CHIM, SEABED, FOG, ORIF):
        show(o, on)
    glow.location, glow.data.energy = (0, -1.2, CH_H + 1.5), 900 if on else 0


# ---- 水槽と大きな泡 ----
TANK = box((0, 0, 3.1), (5.6, 5.6, 5.8), M_WTR, .06)
M_BIG = glassy("bigbub", (.97, .98, 1.0), .7, .5, .2)
bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=48, ring_count=24, location=(0, 0, 3))
BIGB = bpy.context.object
BIGB.data.materials.append(M_BIG)
bpy.ops.object.shade_smooth()


def tank(on, s=0.0, size=1.0, alpha=.7, n=0, grow=1.0, base=(0, 0, 3.1)):
    show(TANK, on)
    show(BIGB, on and size > .01)
    if on:
        BIGB.location, BIGB.scale = (base[0], base[1], base[2] + .2 * math.sin(s * 3) * grow), (size, size, size * (.9 + .1 * math.sin(s * 4)))
        M_BIG.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = alpha
        bubbles(base, s, n, grow, 1.8, .45)


def column(n, z0=0.1, sx=5.0, pull=0.0):
    """海水のブロックを n 個(小数でつぎのブロックが降りてくる)積む。"""
    for k, o in enumerate(BLK):
        f = min(max(n - k, 0), 1)
        show(o, f > .02)
        if f > .02:
            o.scale = (sx / 5.0, sx / 5.0, 1)
            o.location = (0, 0, z0 + 1.4 * k + .7 + (1 - ease(f)) * 6)
