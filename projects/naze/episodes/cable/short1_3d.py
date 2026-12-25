"""海底ケーブルのショート 1 の場面。1 つの海(z=0 が海面、z=ZB が海の底)の中で、線・船・かぎ・刃・光を毎コマ置きなおす。長さは縮め、太さは大きくしてある。"""
ZB, CR = -46.0, .26                                              # 海の底の深さ・線の太さ
P0 = Vector((0, 0, -24))                                         # 断面などの大きな模型を置く所(中ほどの水の中)
white, wire = flat("pe", (.80, .80, .76), .35), flat("wire", (.50, .53, .56), .28, 1.0)
copper, yel = flat("copper", (.90, .34, .10), .35, .55, .12), flat("yel", (.95, .52, .03), .38)
newc, dark, steel = flat("newc", (1, .42, .02), .35, 0, .25), flat("dark", (.03, .035, .04), .5), flat("steel", (.55, .57, .60), .3, 1.0)
lightm, redm = flat("light", (1, .36, .01), .5, 0, 1.9), flat("redm", (1, .015, .01), .5, 0, .9)
sandm = pbr("dry_ground_rocks", .16, (.40, .56, .72), .9)
rockm = pbr("dark_rock", .5, (2.6, 2.6, 2.6), .8)
SUN0 = tuple(sun.rotation_euler)
fill = bpy.data.objects.new("fill", bpy.data.lights.new("fill", "SUN"))
sc.collection.objects.link(fill)
fill.data.color, fill.data.use_shadow, fill.rotation_euler = (.70, .88, 1), False, (math.radians(68), 0, math.radians(18))
ROOT_ = "/".join(SCENE.replace("\\", "/").split("/")[:-3])


# ---- 海 ----
def ramp(m, lo, hi, cols, strength):
    """高さ(世界の z)で色が変わる、光る面。"""
    nt_ = m.node_tree
    b_ = nt_.nodes["Principled BSDF"]
    g, sp_, mr, rp = (nt_.nodes.new("ShaderNode" + x) for x in ("NewGeometry", "SeparateXYZ", "MapRange", "ValToRGB"))
    mr.inputs[1].default_value, mr.inputs[2].default_value = lo, hi
    nt_.links.new(g.outputs["Position"], sp_.inputs[0])
    nt_.links.new(sp_.outputs[2], mr.inputs[0])
    nt_.links.new(mr.outputs[0], rp.inputs[0])
    e = rp.color_ramp.elements
    e[0].position, e[0].color = cols[0][0], (*cols[0][1], 1)
    e[1].position, e[1].color = cols[-1][0], (*cols[-1][1], 1)
    for p_, c_ in cols[1:-1]:
        e.new(p_).color = (*c_, 1)
    b_.inputs["Base Color"].default_value = (0, 0, 0, 1)
    b_.inputs["Specular IOR Level"].default_value = 0
    nt_.links.new(rp.outputs[0], b_.inputs["Emission Color"])
    b_.inputs["Emission Strength"].default_value = strength


back = flat("backm", (0, 0, 0), 1)
ramp(back, -60, 0, ((0, (.012, .055, .12)), (.24, (.016, .085, .18)), (.6, (.025, .19, .33)), (.9, (.045, .32, .45)), (1, (.05, .38, .50))), 1.0)
_v, _f = grid(61, 2, lambda i, j: (-156 * math.cos(math.pi * i / 60), -60 + 156 * math.sin(math.pi * i / 60), -70 + 69.8 * j))
BACK = mesh("back", _v, _f, back)                                # ぐるりと丸い、水の奥の壁
BACK.visible_shadow = False


def fog(m, col, far):
    """水の中のかすみ。遠いほど col に近づく。"""
    nt_ = m.node_tree
    o_, b_ = nt_.nodes["Material Output"], nt_.nodes["Principled BSDF"]
    cd, ma, mx, em = (nt_.nodes.new("ShaderNode" + x) for x in ("CameraData", "MapRange", "MixShader", "Emission"))
    ma.inputs[1].default_value, ma.inputs[2].default_value, ma.inputs[4].default_value = 5, far, .94
    ma.interpolation_type = "SMOOTHERSTEP"
    em.inputs[0].default_value = (*col, 1)
    nt_.links.new(cd.outputs["View Distance"], ma.inputs[0])
    nt_.links.new(ma.outputs[0], mx.inputs[0])
    nt_.links.new(b_.outputs[0], mx.inputs[1])
    nt_.links.new(em.outputs[0], mx.inputs[2])
    nt_.links.new(mx.outputs[0], o_.inputs["Surface"])


fog(sandm, (.018, .085, .17), 95)
fog(rockm, (.018, .085, .17), 110)
surfm = flat("surf", (.02, .17, .25), .12)
_nt = surfm.node_tree
_b = _nt.nodes["Principled BSDF"]
_tc, _mp, _n1, _bp = (_nt.nodes.new("ShaderNode" + x) for x in ("TexCoord", "Mapping", "TexNoise", "Bump"))
_n1.inputs["Scale"].default_value, _n1.inputs["Detail"].default_value = .55, 5
_bp.inputs["Strength"].default_value, _bp.inputs["Distance"].default_value = .55, .6
_nt.links.new(_tc.outputs["Object"], _mp.inputs[0])
_nt.links.new(_mp.outputs[0], _n1.inputs["Vector"])
_nt.links.new(_n1.outputs[0], _bp.inputs["Height"])
_nt.links.new(_bp.outputs[0], _b.inputs["Normal"])
_b.inputs["Emission Color"].default_value, _b.inputs["Emission Strength"].default_value = (.03, .28, .36, 1), .35
SURFB = _b
_ys = np.concatenate([np.linspace(-9, 60, 60), np.linspace(66, 700, 24)])
_v, _f = grid(170, 84, lambda i, j: ((lambda t: 165 * (.42 * t + .58 * t ** 3))((i - 84.5) / 84.5) * (1 if j < 60 else 1 + (j - 59) * .25), float(_ys[j]), 0))
SEA = mesh("sea", _v, _f, surfm)
SEA.visible_shadow = False
SEAV = np.array(_v, float)


def wave(x, y, s):
    return .16 * np.sin(x * .55 + s * 1.7) + .12 * np.sin(y * .7 - s * 1.3 + x * .2) + .07 * np.sin(x * 1.3 - s * 2.3 + y)


ABOVE = ("c1a", "c18a", "c28a", "c29b", "c33a", "c37a")       # 水の上から見る場面。水面を手前まで広げる


def sea(s, front):
    """front = 水面の手前のふち。水の中が見える場面では、船のすぐ手前で切る。"""
    w_ = SEAV.copy()
    w_[:, 1] = np.where(w_[:, 1] <= 60, front + (w_[:, 1] + 9) * (60 - front) / 69, w_[:, 1])
    w_[:, 2] = wave(w_[:, 0], w_[:, 1], s) * np.clip((140 - w_[:, 1]) / 80, 0, 1)
    SEA.data.vertices.foreach_set("co", w_.ravel())
    SEA.data.update()
    _mp.inputs["Location"].default_value = (s * .25, s * .12, s * .1)


def bed(x, y):
    return ZB + .9 * fb(x, y, 3, .035) * min(1, max(0, abs(y) - 1) / 6) + .10 * fb(x, y, 1, .5, 3) + max(0, y - 50) ** 1.5 * .02


_xs = np.concatenate([np.linspace(-160, -36, 50), np.linspace(-35, 35, 190), np.linspace(36, 160, 50)])
_yb = np.concatenate([np.linspace(-46, -13, 24), np.linspace(-12, 14, 74), np.linspace(15, 95, 50)])
_v, _f = grid(290, 148, lambda i, j: (float(_xs[i]), float(_yb[j]), bed(float(_xs[i]), float(_yb[j]))))
BED = mesh("bed", _v, _f, sandm)


# ---- 線(毎コマ形を決める) ----
def cable(name, mat, r=CR, n=90):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", r, 5, True
    sp_ = cu.splines.new("POLY")
    sp_.points.add(n - 1)
    sp_.use_smooth = True
    cu.materials.append(mat)
    o = bpy.data.objects.new(name, cu)
    sc.collection.objects.link(o)
    return o


def put(o, pts, r=None):
    """折れ線 pts を等間隔に取り直して、線の形にする。通り道を返す。"""
    p = np.array([tuple(q) for q in pts], float)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    sp_ = o.data.splines[0].points
    t = np.linspace(0, L[-1], len(sp_))
    q = np.stack([np.interp(t, L, p[:, i]) for i in range(3)], 1)
    sp_.foreach_set("co", np.concatenate([q, np.ones((len(q), 1))], 1).ravel())
    o.data.update_tag()
    if r:
        o.data.bevel_depth = r
    o.hide_render = False
    return q


C1, C2, CN = cable("c1", white), cable("c2", white), cable("cn", newc)
ROPE, TETH = cable("rope", flat("rope", (.85, .33, .05), .6), .10), cable("teth", yel, .06)
LINES3 = [C1, C2, CN, ROPE, TETH]


def across(x, y0=-40, y1=60, f=None, r=.32, o=None, n=120):
    """手前から奥へのびる線。海の底のでこぼこにそわせる。f(y) = (横へのずれ, 上へのずれ)。"""
    q = [(y, *(f(y) if f else (.15 * math.sin(y * .25), 0))) for y in np.linspace(y0, y1, n)]
    return put(o or C1, [(x + dx, y, bed(x + dx, y) + CR * .8 + dz) for y, dx, dz in q], r)


def on(path, u):
    i = min(max(u, 0), 1) * (len(path) - 1)
    a = int(i)
    b_ = min(a + 1, len(path) - 1)
    return Vector(path[a] + (path[b_] - path[a]) * (i - a))


def flatline(x0, x1, y=0, n=40):
    return [(x, y, ZB + CR * .8 + .07 * math.sin(x * .5)) for x in np.linspace(x0, x1, n)]


def lift(xt, x1, z1, far, pw=2.2, n=60):
    """海の底を far から xt まではい、そこから (x1, z1) まで弓なりに上がる線。"""
    return flatline(far, xt, 0, 30) + [(xt + (x1 - xt) * t, 0, ZB + CR * .8 + (z1 - ZB) * t ** pw) for t in np.linspace(.02, 1, n)]


def instances(n, sub, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1)
    o = bpy.context.object
    o.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    r = [o]
    for k in range(n - 1):
        q = bpy.data.objects.new(o.name, o.data)
        sc.collection.objects.link(q)
        r.append(q)
    return r


PULSE = instances(26, 3, lightm)
SNOW = instances(150, 2, flat("snowm", (.55, .75, .85), .6, 0, .5))
SPARK = instances(60, 1, flat("sparkm", (1, .55, .12), .5, 0, 8))
BUBB = instances(70, 2, flat("bub", (.75, .92, 1), .1, 0, .35))
REDS = instances(24, 2, redm)
SUNB = instances(1, 4, flat("sunb", (1, .62, .22), .5, 0, 9))[0]
SUNB.visible_shadow = False
softm = flat("soft", (.36, .31, .24), 1)                         # 舞い上がる泥
softm.surface_render_method = "BLENDED"
_nt = softm.node_tree
_lw, _ma = _nt.nodes.new("ShaderNodeLayerWeight"), _nt.nodes.new("ShaderNodeMapRange")
_lw.inputs[0].default_value = .5
_ma.inputs[1].default_value, _ma.inputs[2].default_value, _ma.inputs[3].default_value, _ma.inputs[4].default_value = 0, .75, .15, 0
_nt.links.new(_lw.outputs["Facing"], _ma.inputs[0])
_nt.links.new(_ma.outputs[0], _nt.nodes["Principled BSDF"].inputs["Alpha"])
DUST = instances(34, 3, softm)
RNG = np.random.RandomState(5).rand(200, 6).tolist()


def pulses(path, s, n=6, sp_=.35, r=.42, back_=False):
    """光の粒が path を走る。"""
    for i, o in enumerate(PULSE[:n]):
        u = (s * sp_ + i / n) % 1
        o.hide_render, o.location, o.scale = False, on(path, 1 - u if back_ else u), (r,) * 3


def snow(c, s, w=22, r=.05):
    """ただよう粒。カメラの動きと深さが分かるように。"""
    for o, q in zip(SNOW, RNG):
        z = min(-.6, c[2] + ((q[2] - s * .03 * (1 + q[4])) % 1 - .5) * w * 1.7)
        o.hide_render, o.scale = z < ZB, (r * (.5 + q[3]),) * 3
        o.location = (c[0] + (q[0] - .5) * w, c[1] - w * .35 + q[1] * w, z)


def dust(c, t, size=2.2, n=34):
    if t <= 0:
        return
    for o, q in zip(DUST[:n], RNG):
        a, g = q[0] * 6.283, 1 - math.exp(-t * 1.6)
        o.hide_render = False
        o.location = (c[0] + math.cos(a) * size * g * (.4 + q[1]), c[1] + math.sin(a) * size * g * .7, c[2] + size * .6 * g * q[2])
        o.scale = (size * (.25 + .4 * q[3]) * min(1, t * 4) * (.6 + g * .6),) * 3


def sparks(c, t, v=6.0):
    if not 0 < t < .7:
        return
    for o, q in zip(SPARK, RNG[40:]):
        a, b_ = q[0] * 6.283, (q[1] - .3) * 2
        if t < .25 + q[2] * .45:
            o.hide_render, o.scale = False, (.07 * (1 - t),) * 3
            o.location = Vector(c) + Vector((math.cos(a), -abs(math.sin(a)) * .7, b_)) * v * (.3 + q[3]) * t


def bubbles(c, s, w=1.5, h=9, n=70, r=.10):
    for o, q in zip(BUBB[:n], RNG[60:]):
        u = (q[0] + s * (.25 + .2 * q[1])) % 1
        z = c[2] + u * h
        o.hide_render = z > -.2
        o.location, o.scale = (c[0] + (q[2] - .5) * w * (1 + u) + .15 * math.sin(s * 5 + q[3] * 9), c[1] + (q[4] - .5) * w, z), (r * (.4 + q[5]),) * 3


# ---- 船 ----
SHIP = empty("ship")
sw, glassm = flat("sw", (.82, .84, .85), .45), flat("glass", (.03, .08, .12), .08, .4)


def hull(z0, z1, mat, w0, w1, rake=1.0):
    v, f = [], []
    for i in range(41):
        x = -9 + 18.0 * i / 40
        t = max(0, (x - 3.5) / 5.5)
        k = math.sqrt(max(0, 1 - t ** 2.2))
        for z_, w_, rk in ((z0, w0, rake), (z1, w1, 1)):
            xx = x * rk if x > 0 else x
            v += [(xx, -w_ * k, z_), (xx, w_ * k, z_)]
    for i in range(40):
        a = i * 4
        f += [(a, a + 4, a + 6, a + 2), (a + 1, a + 3, a + 7, a + 5), (a + 2, a + 6, a + 7, a + 3)]
    f.append((0, 2, 3, 1))
    mesh("hull", v, f, mat, False).parent = SHIP


hull(-1.0, .35, flat("hullr", (.45, .05, .03), .5), 1.75, 1.95, .86)
hull(.35, 2.0, flat("hullb", (.03, .10, .24), .35), 1.95, 2.1, .92)
hull(2.0, 2.35, sw, 2.12, 2.14)
for c_, s_, m_ in (((1.6, 0, 3.1), (5.2, 3.4, 1.6), sw), ((1.9, 0, 4.4), (4.0, 3.0, 1.1), sw), ((2.5, 0, 5.4), (2.4, 3.3, .95), sw), ((3.72, 0, 5.5), (.05, 3.0, .42), glassm), ((2.5, -1.66, 5.5), (2.1, .05, .42), glassm),
                   ((.2, 0, 5.6), (1.0, 1.2, 1.7), yel), ((-4.2, 0, 2.42), (8.4, 3.5, .14), flat("deck", (.10, .30, .20), .7)),
                   ((-8.9, 1.2, 3.5), (.35, .35, 2.6), yel), ((-8.9, -1.2, 3.5), (.35, .35, 2.6), yel), ((-8.9, 0, 4.8), (.4, 2.8, .4), yel)):
    box(c_, s_, m_, .06).parent = SHIP
for k in range(6):
    box((-.6 + k * .85, -1.72, 3.3), (.42, .05, .42), glassm, .02).parent = SHIP
cyl((2.5, 0, 6.9), .05, 2.2, steel, 12, None, SHIP)
DRUM = empty("drum", SHIP, (-4.6, 0, 3.55))                      # 線をまく大きな輪
DRUM.rotation_euler = (math.pi / 2, 0, 0)
DR = empty("dr", DRUM)
for z_, r_, h_, m_ in ((0, .75, 2.0, white), (1.0, 1.15, .14, yel), (-1.0, 1.15, .14, yel)):
    cyl((0, 0, z_), r_, h_, m_, 48, None, DR)
for k in range(6):
    b_ = box((.62, 0, 1.09), (.62, .13, .06), dark, .02)
    b_.rotation_euler, b_.parent = (0, 0, k * math.pi / 3), DR
cyl((-9.35, 0, 2.7), .62, .5, steel, 40, None, SHIP).rotation_euler = (math.pi / 2, 0, 0)      # 船尾の輪


def ship(x, s, y=0, yaw=0.0, roll=1.0):
    """船を置いて、線が海へ出る所(船尾)を返す。"""
    show(SHIP, True)
    SHIP.location = (x, y, .12 * math.sin(s * 1.5) * roll)
    SHIP.rotation_euler = (.025 * math.sin(s * 1.1) * roll, .02 * math.sin(s * 1.4) * roll, yaw)
    for q, o in zip(RNG[20:], BUBB[:46]):                        # 船のまわりの白い泡
        o.hide_render = False
        o.location, o.scale = (x + (q[0] * 20 - 11), y + (q[1] - .5) * 5 - 1.6, .12), (.10 + .14 * q[2], .10 + .1 * q[3], .05)
    return Vector((x - 10 * math.cos(yaw), y - 10 * math.sin(yaw), 2.7 + SHIP.location.z))


# ---- かぎ ----
GR = empty("grap")
box((0, 0, 1.6), (.62, .62, 3.0), yel, .10).parent = GR
cyl((0, 0, 3.35), .16, .8, steel, 24, None, GR)
bpy.ops.mesh.primitive_torus_add(major_radius=.42, minor_radius=.11, location=(0, 0, 3.95), rotation=(math.pi / 2, 0, 0))
bpy.context.object.data.materials.append(steel)
bpy.context.object.parent = GR
for z_ in (.7, 2.4):
    box((0, 0, z_), (.74, .74, .16), dark, .03).parent = GR
_v, _f = [], []
for sd in range(4):                                              # 4 本のつめ。外へ開いて、上へ曲がる
    a_ = sd * math.pi / 2
    n0 = len(_v)
    for i in range(15):
        t = i / 14
        r_, z_ = .1 + 1.75 * math.sin(t * 1.9), .25 - .95 * math.sin(t * math.pi * .75) + 1.35 * t ** 2.6
        w_, h_ = .24 * (1 - t ** 3 * .85), .22 * (1 - t ** 3 * .85)
        for p_, q_ in ((-w_, -h_), (w_, -h_), (w_, h_), (-w_, h_)):
            rr = r_ - q_ * t
            _v.append((rr * math.cos(a_) - p_ * math.sin(a_), rr * math.sin(a_) + p_ * math.cos(a_), z_ + q_ * (1 - t * .6)))
    for i in range(14):
        _f += [(n0 + i * 4 + j, n0 + i * 4 + (j + 1) % 4, n0 + (i + 1) * 4 + (j + 1) % 4, n0 + (i + 1) * 4 + j) for j in range(4)]
    _f.append(tuple(n0 + 56 + j for j in range(4)))
_o = mesh("fluke", _v, _f, steel, False)
_o.modifiers.new("b", "BEVEL").width = .04
_o.parent = GR


def grap(p, tilt=0.0, sc_=1.0, yaw=0.0):
    """かぎを置いて、綱をつなぐ輪の位置を返す。"""
    show(GR, True)
    GR.location, GR.rotation_euler, GR.scale = p, (0, tilt, yaw), (sc_,) * 3
    return Vector(p) + Vector((math.sin(tilt) * math.cos(yaw), math.sin(tilt) * math.sin(yaw), math.cos(tilt))) * 4.2 * sc_


# ---- 切ってつかむ所の大写し ----
JAW = empty("jaw")
box((0, 1.05, .2), (5.6, .22, 3.6), yel, .10).parent = JAW
box((0, .4, 2.2), (5.6, 1.5, .5), yel, .1).parent = JAW
for x in (-2.3, 2.3):
    for z_ in (-1.2, 1.6):
        cyl((x, .92, z_), .22, .16, steel, 6, None, JAW).rotation_euler = (math.pi / 2, 0, 0)
BLADE = mesh("blade", [(-.55, -.30, 1.6), (.55, -.30, 1.6), (.55, -.30, .55), (-.55, -.30, 0), (-.55, .30, 1.6), (.55, .30, 1.6), (.55, .30, .55), (-.55, .30, 0)],
             [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], flat("blade", (.80, .82, .85), .15, 1.0), False)
GRIPS = [box((0, 0, 0), (1.5, 1.0, .6), dark, .08) for k in range(2)]
for g_, sd in zip(GRIPS, (1, -1)):
    for k in range(5):
        box((-.56 + .28 * k, 0, -.34 * sd), (.13, .9, .14), steel, .02).parent = g_

# ---- 断面の大きな模型(下から上へ、1 枚ずつはがれる) ----
XS = empty("xs", None, P0)
AXH = 13.0
LAY = []
for name, r_, m_ in (("pe", 1.9, white), ("cu", 1.22, copper), ("core", .42, flat("tube", (.10, .32, .55), .35))):
    e = empty(name, XS)
    h_ = AXH * 2
    cyl((0, 0, -h_ / 2), r_, h_, m_, 72, None, e)
    LAY.append(e)
WIR = empty("wir", XS)
for k in range(12):
    o_ = cable("w", wire, .17, 40)
    put(o_, [(.80 * math.cos(k * math.pi / 6 + z * .28), .80 * math.sin(k * math.pi / 6 + z * .28), z) for z in np.linspace(-AXH, 0, 40)])
    o_.parent = WIR
FIBC = [(.05, .35, 1), (1, .35, .03), (.05, .75, .15), (.9, .08, .05), (.95, .85, .1), (.55, .12, .8), (.9, .9, .9), (.1, .8, .8)]
FIB = [cable("fib", flat(f"fib{k}", c_, .2, 0, .9), .055, 60) for k, c_ in enumerate(FIBC)]
ARM = [cable("arm", wire, .2, 50) for k in range(20)]
FIBP = [None] * 8


def xsec(cut, s, sway=0.0, fan=1.0):
    """cut = 各層の上のはしの高さ(樹脂, 銅, 鉄の線, 中の管, ガラス)。"""
    show(XS, True)
    for e, z_ in zip(LAY, (cut[0], cut[1], cut[3])):
        e.location = (0, 0, z_)
    WIR.location = (0, 0, cut[2])
    for k, o in enumerate(FIB):
        a, top, z0 = k * math.pi / 4, cut[4], cut[3]
        pts = [P0 + Vector((.16 * math.cos(a), .16 * math.sin(a), z0 - 1))]
        for t in np.linspace(0, 1, 24):
            r_ = .16 + fan * 1.9 * t ** 1.8 * (.55 + .45 * abs(math.sin(k * 2.3)))
            pts.append(P0 + Vector((r_ * math.cos(a) + sway * t * t * math.sin(s * 1.6 + k), r_ * math.sin(a), z0 + (top - z0) * t * (1 - .06 * (k % 3)))))
        FIBP[k] = put(o, pts)


# ---- 光る画面・うき・ロボット・いかり・網・山・岸 ----
PH = empty("phone")
box((0, 0, 0), (5.0, .5, 9.6), dark, .22).parent = PH
scr = flat("scr", (0, 0, 0), .2)
ramp(scr, 2, 12, ((0, (.02, .10, .45)), (.45, (.55, .08, .45)), (.75, (1, .32, .10)), (1, (1, .75, .25))), 1.1)
box((0, -.24, 0), (4.6, .08, 9.1), scr, .03).parent = PH
mesh("play", [(-.8, -.34, -1.0), (-.8, -.34, 1.0), (1.0, -.34, 0)], [(0, 2, 1)], flat("play", (1, 1, 1), .4, 0, 2.2), False).parent = PH
box((0, -.33, -3.7), (3.8, .05, .16), flat("barb", (.4, .4, .45), .4, 0, .6), 0).parent = PH
BARF = box((0, 0, 0), (3.8, .05, .20), flat("barr", (1, .06, .04), .4, 0, 2.2), 0)
BARF.parent = PH


def phone(g, z, yaw):
    """g = 動画の進みぐあい。"""
    show(PH, True)
    PH.location, PH.rotation_euler = (0, 0, z), (0, 0, yaw)
    BARF.scale, BARF.location = (g, 1, 1), (-1.9 * (1 - g), -.37, -3.7)


BUOY = empty("buoy")
orange = flat("orange", (1, .20, .02), .4, 0, .15)
cyl((0, 0, .5), 1.5, 1.5, orange, 48, 1.1, BUOY)
cyl((0, 0, -.7), .9, 1.0, orange, 48, 1.5, BUOY)
cyl((0, 0, 2.6), .12, 3.0, steel, 16, None, BUOY)
box((0, 0, 3.6), (.9, .06, .6), yel, .02).parent = BUOY
cyl((0, 0, 4.3), .22, .35, lightm, 20, None, BUOY)
ROV = empty("rov")
box((0, 0, 1.0), (3.6, 2.2, 1.0), yel, .16).parent = ROV
box((0, 0, -.3), (3.2, 1.9, 1.3), dark, .1).parent = ROV
FANS = []
for x in (-1, 1):
    for y in (-1, 1):
        cyl((x * 1.5, y, -.4), .09, 1.9, steel, 12, None, ROV)
    cyl((x * 1.5, 0, -1.35), .10, 2.3, steel, 12, None, ROV).rotation_euler = (math.pi / 2, 0, 0)
    cyl((x * .9, -1.12, .1), .30, .3, lightm, 24, None, ROV).rotation_euler = (math.pi / 2, 0, 0)
    cyl((x, 0, 1.55), .55, .12, dark, 32, None, ROV)
    FANS.append(box((0, 0, 0), (.95, .16, .05), steel, .01))
    FANS[-1].parent, FANS[-1].location = ROV, (x, 0, 1.66)
ANC = empty("anchor")
cyl((0, 0, 2.6), .28, 5.0, steel, 24, None, ANC)
box((0, 0, 0), (1.5, 1.0, .9), steel, .15).parent = ANC
for sd in (-1, 1):
    mesh("af", [(sd * .5, -.35, -.2), (sd * .5, .35, -.2), (sd * 2.4, 0, 2.3), (sd * 1.5, -.35, -.2), (sd * 1.5, .35, -.2)], [(0, 2, 1), (0, 3, 2), (1, 2, 4), (3, 4, 2), (0, 1, 4, 3)], steel, False).parent = ANC
NET = empty("net")
_v, _f = grid(37, 22, lambda i, j: ((-j * .62), (3.6 * (1 - j / 21) ** .6 + .25) * math.cos(i * math.pi / 18), (3.1 * (1 - j / 21) ** .6 + .25) * (1 + math.sin(i * math.pi / 18))))
_o = mesh("netm", _v, _f, flat("netg", (.10, .62, .38), .6, 0, .12), False)
_o.modifiers.new("w", "WIREFRAME").thickness = .085
_m = bpy.data.meshes.new_from_object(_o.evaluated_get(bpy.context.evaluated_depsgraph_get()))   # 毎コマ計算し直さないように、形にしておく
_o.modifiers.clear()
_o.data = _m
_o.parent = NET
for y in (-3.8, 3.8):
    box((.5, y, 1.3), (.35, .5, 2.6), flat("door", (.40, .12, .05), .6), .08).parent = NET


def mountain():
    h = 3776 / 5000 * -ZB

    def f(i, j):
        a, q = 2 * math.pi * i / 179, j / 89
        x, y = q * math.cos(a), q * math.sin(a)
        n = noise.fractal(Vector((x * 2.6 + 8, y * 2.6, 8)), .9, 2.1, 6)
        return (x * 22, y * 10, max(0, h * (1 - q) ** 1.35 * (1 + .10 * n * min(1, q * 5)) if q > .035 else h * .955))
    v, fc = grid(180, 90, f)
    o = mesh("fuji", v, fc, flat("mrock", (.10, .17, .26), .9))
    o.data.materials.append(flat("snowcap", (.90, .93, .97), .7))
    for q in o.data.polygons:
        c = q.center
        q.material_index = int(c[2] > h * (.70 + .12 * noise.noise(Vector((c[0] * .7, c[1] * .7, 3)))))
    return o


FUJI = mountain()
LAND, LANDM = empty("land"), pbr("cliff_side", .13, (.62, .66, .66), 1.0)


def shore(i, j):
    x, y = -70 + i * .95, -1.4 + j * 2.0
    return (x, y, max(ZB - 3, min(1.6, 1.6 - (x + 34) * 2.6) + 1.6 * fb(x, y, 5, .12) * (x > -36) * min(1, j / 4)))


_v, _f = grid(60, 14, lambda i, j: (shore(i, 0)[0], -1.4, shore(i, 0)[2] + (ZB - 4 - shore(i, 0)[2]) * j / 13))
mesh("landf", _v, [q[::-1] for q in _f], LANDM).parent = LAND    # 手前の切り口
_v, _f = grid(60, 40, shore)
mesh("landm", _v, _f, LANDM).parent = LAND
box((-41, 3, 3.4), (6, 5, 3.6), sw, .1).parent = LAND
box((-41, 3, 5.4), (6.4, 5.4, .35), dark, .05).parent = LAND
for k in range(3):
    box((-43 + k * 2, .48, 3.8), (1.0, .06, 1.0), glassm, .02).parent = LAND
MARK = [box((0, 0, 0), (.22, .22, 2.6), yel, .03) for k in range(12)]
for o_ in MARK:
    cyl((0, 0, 1.45), .24, .3, yel, 20, None, o_)
CROSS = empty("cross")
for a_ in (-1, 1):
    b_ = box((0, 0, 0), (.6, .4, 4.2), redm, .05)
    b_.rotation_euler, b_.parent = (0, a_ * math.pi / 4, 0), CROSS

# ---- くずれる岩と、がけ ----
ROCK = []
for k in range(80):
    if k < 8:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1)
        o_ = bpy.context.object
        for p_ in o_.data.vertices:
            p_.co *= 1 + .6 * noise.noise(p_.co * 1.2 + Vector((k * 3.1, 0, 0)))
        o_.data.materials.append(rockm)
    else:
        o_ = bpy.data.objects.new("rock", ROCK[k % 8].data)
        sc.collection.objects.link(o_)
    ROCK.append(o_)


def cliff(i, j):
    x, y = -60 + i * .8, -20 + j * .9
    return (x, y, ZB - .6 + max(0, -8 + 2.5 * fb(0, y, 0, .15) - x) * .75 + .6 * fb(x, y, 7, .22) * (i < 63))


SLOPE = mesh("slope", *grid(70, 50, cliff), rockm)

# ---- 地球(陸と海は標高のデータから) ----
GLB, GR_ = empty("globe", None, P0), 7.6
_d = np.load(ROOT_ + "/cache/etopo/world_sur.npy").astype(float)


def ll(lon, lat, r):
    a, b_ = math.radians(lon), math.radians(lat)
    return Vector((r * math.cos(b_) * math.sin(a), -r * math.cos(b_) * math.cos(a), r * math.sin(b_)))


_lon, _lat = np.linspace(-180, 180, 721), np.linspace(-90, 90, 361)
_e = _d[np.clip(((90 - _lat) / 180 * _d.shape[0]).astype(int), 0, _d.shape[0] - 1)][:, np.clip(((_lon + 180) / 360 * _d.shape[1]).astype(int), 0, _d.shape[1] - 1)]
_v, _f = grid(721, 361, lambda i, j: ll(_lon[i], _lat[j], GR_ + (.08 if _e[j, i] > 0 else 0)))
_o = mesh("gl", _v, _f, flat("gocean", (.015, .12, .30), .6))
_o.data.materials.append(flat("gland", (.16, .30, .10), .8))
_o.data.materials.append(flat("gice", (.8, .85, .9), .6))
_o.data.polygons.foreach_set("material_index", [0 if _e[j, i] <= 0 else (2 if abs(_lat[j]) > 68 else 1) for j in range(360) for i in range(720)])
_o.parent = GLB
WAYS = [((140, 35), (180, 45), (-125, 40)), ((140, 34), (175, 28), (-157, 20), (-120, 34)), ((140, 34), (130, 24), (121, 21), (112, 12), (104, 1)), ((104, 1), (92, 6), (78, 6), (60, 14), (45, 12)),
        ((145, 34), (150, 12), (155, -15), (152, -33)), ((152, -34), (175, -30), (-160, 0), (-122, 34)), ((-74, 40), (-40, 46), (-6, 50)), ((-75, 38), (-50, 30), (-20, 38), (-9, 39)),
        ((-38, -4), (-55, 14), (-78, 28)), ((-10, 38), (-20, 15), (-10, 0), (8, -20), (17, -34)), ((20, -35), (50, -28), (75, -5), (100, 3)), ((-40, -8), (-25, 5), (-18, 14))]
ARC, arcm = [], flat("arcm", (1, .36, .01), .5, 0, .7)
for w_ in WAYS:
    o_ = cable("arc", arcm, .055, 70)
    c_ = [ll(a_, b_, 1) for a_, b_ in w_]
    ARC.append((o_, put(o_, [p_.slerp(q_, t) * (GR_ + .10) for p_, q_ in zip(c_, c_[1:]) for t in np.linspace(0, 1, 24)])))
    o_.parent = GLB
WRAP = cable("wrap", newc, .075, 1500)
PANEL = mesh("panel", [(-60, 12, -90), (60, 12, -90), (60, 12, 40), (-60, 12, 40)], [(0, 1, 2, 3)], flat("panelm", (.010, .022, .05), 1, 0, .5), False)
SAT = empty("sat")
box((0, 0, 0), (.5, .5, .7), flat("gold", (.85, .55, .15), .3, .8), .04).parent = SAT
for sd in (-1, 1):
    box((sd * 1.0, 0, 0), (1.3, .05, .6), flat("sol", (.03, .08, .35), .2, .3), .01).parent = SAT

# ---- ガラスの線をとかしてつなぐ所 ----
glas = flat("glas", (.45, .75, .95), .08, 0, .35)
G1, G2 = cable("g1", glas, .62, 40), cable("g2", glas, .62, 40)
CORE1, CORE2 = cable("co1", lightm, .10, 40), cable("co2", lightm, .10, 40)
SPL = empty("spl", None, P0)
for sd in (-1, 1):
    for z_ in (-8.0, 8.0):
        box((sd * 1.55, 0, z_), (1.7, 2.2, 5.4), steel, .15).parent = SPL
    cyl((sd * 3.6, 0, 0), .48, 2.6, steel, 32, .06, SPL).rotation_euler = (0, -sd * math.pi / 2, 0)
    cyl((sd * 6.4, 0, 0), .48, 3.2, dark, 32, None, SPL).rotation_euler = (0, math.pi / 2, 0)
ZAP = [cable("zap", flat("zap", (.62, .55, 1), .5, 0, 12), .05, 30) for k in range(4)]
JB = empty("jb")                                                 # つなぎ目を守る箱
cyl((0, 0, 0), .75, 5.0, steel, 48, None, JB).rotation_euler = (0, math.pi / 2, 0)
for sd in (-1, 1):
    cyl((sd * 3.3, 0, 0), .75, 1.7, dark, 40, .3, JB).rotation_euler = (0, sd * math.pi / 2, 0)
    cyl((sd * 1.6, 0, 0), .82, .3, yel, 48, None, JB).rotation_euler = (0, math.pi / 2, 0)
HOSE = cable("hose", flat("hosem", (.03, .42, .10), .35), .5)
NOZ = cyl((0, 0, 0), .34, 1.8, yel, 32, .62)
PLOW = empty("plow")
box((0, 0, 1.6), (4.2, 2.6, .5), yel, .1).parent = PLOW
for y in (-1.5, 1.5):
    box((0, y, .35), (5.4, .5, .4), dark, .1).parent = PLOW
    for x in (-1.6, 1.6):
        box((x, y, 1.0), (.3, .3, 1.2), steel, .03).parent = PLOW
mesh("share", [(-1.2, -.25, 1.4), (1.2, -.25, 1.4), (.2, -.25, -1.9), (-1.2, -.25, -1.9), (-1.2, .25, 1.4), (1.2, .25, 1.4), (.2, .25, -1.9), (-1.2, .25, -1.9)],
     [(0, 3, 2, 1), (4, 5, 6, 7), (1, 2, 6, 5), (0, 4, 7, 3), (3, 7, 6, 2)], steel, False).parent = PLOW
SH = empty("shallow")                                            # 浅い海の底を、手前で切った形
_xsS = np.linspace(-26, 26, 160)
_top = [P0.z + .12 * fb(float(x), 0, 0, .4) for x in _xsS]
_v, _f = grid(160, 26, lambda i, j: (float(_xsS[i]), -.7 - .22 * abs(fb(float(_xsS[i]), 0, j * .5, .5)) * (j > 0), P0.z - j * .7 if j else _top[i]))
mesh("shf", _v, [q[::-1] for q in _f], pbr("cliff_side", .20, (.95, .80, .62), .9)).parent = SH
_v, _f = grid(160, 60, lambda i, j: (float(_xsS[i]) * (1 + j * .03), -.7 + j * .9, P0.z + .12 * fb(float(_xsS[i]), j * .9, 0, .4) if j else _top[i]))
mesh("sht", _v, _f, pbr("dry_ground_rocks", .20, (.95, .92, .78), .8)).parent = SH

HIDE = [SHIP, GR, JAW, BLADE, XS, WIR, PH, BUOY, ROV, ANC, NET, FUJI, LAND, SLOPE, CROSS, GLB, PANEL, SAT, SPL, JB, HOSE, NOZ, PLOW, SH, SUNB, WRAP, G1, G2, CORE1, CORE2] + GRIPS + MARK
HIDE += LINES3 + PULSE + SNOW + SPARK + BUBB + REDS + DUST + FIB + ARM + ROCK + ZAP + [a[0] for a in ARC]
XM = 14.0                                                        # 切れ目の位置


def rope(top, ring, r=.13):
    return put(ROPE, [tuple(top), tuple(ring)], r)


def scale_(x, z0, z1, g, n=9):
    """黄色い物差し。z0 から z1 へ、g(0〜1)までのびる。"""
    if g > .02:
        put(TETH, [(x, 0, z0), (x, 0, z0 + (z1 - z0) * g)], .14)
        for i, o in enumerate(MARK[:n]):
            show(o, i / (n - 1) <= g)
            o.location, o.rotation_euler, o.scale = (x, 0, z0 + (z1 - z0) * i / (n - 1)), (0, math.pi / 2, 0), (1, 1, .8)


def tent(h, w=13):
    """かぎに引かれて、少しだけ持ち上がった線。"""
    return [(q, 0, ZB + CR * .8 + h * max(0, 1 - abs(q) / w) ** 1.5) for q in np.linspace(-70, 70, 141)]


def deep(v=1.0):
    """深い所の明かり。"""
    sun.data.energy, sun.data.color, fill.data.energy = 1.5 * v, (.62, .85, 1), 1.0 * v


def lamp(q, e):
    glow.location, glow.data.energy = Vector(q) + Vector((0, -2, 1)), e


NAMES, _c = [], {}
for q in SHOTS:
    _c[q["line"]] = _c.get(q["line"], 0) + 1
    NAMES.append(q["line"] + "abc"[_c[q["line"]] - 1])
S = {}


def sh(n):
    def deco(f):
        S[n] = f
        return f
    return deco


@sh("c1a")
def _(u, s, d, at):                                              # 海の上の画面。上を人工衛星が通る
    phone(.12 + .5 * u, 7.2 + .25 * math.sin(s * 2), .35 - .5 * u)
    show(SAT, True)
    SAT.location, SAT.rotation_euler, SAT.scale = (3.9 - 1.6 * u, 6, 17.5), (.3, .2, s * .6), (1.6,) * 3
    look((1.6 - 1.6 * ease(u), -21 + 4.5 * ease(u), 8.2 - 1.2 * u), (0, 0, 8.0), 34, 900)


@sh("c1b")
def _(u, s, d, at):                                              # 画面の下から、海の底まで一気に
    e = ease(u * 1.05)
    phone(.7, 7.2, -.15)
    p = put(C1, flatline(-60, 60))
    pulses(p, s, 9, .45, .5)
    z = 4 + (ZB + .5) * e
    snow((0, 0, z), s)
    deep(1.2)
    look((3 * math.sin(e * 2), -17 + 6.5 * e, z), (0, 0, z - 2.5 - 1.2 * e), 32, 900)


def globe(s, rot, part=1.0, r_=.12):
    show(GLB, True)
    show(PANEL, True)
    show(BED, False)
    GLB.rotation_euler = (math.radians(14), 0, math.radians(rot))
    bpy.context.view_layer.update()
    for i, (o, p) in enumerate(ARC):
        o.hide_render = i >= part * len(ARC)
        for q in range(2):
            b_ = PULSE[i * 2 + q]
            b_.hide_render, b_.scale = o.hide_render, (r_,) * 3
            b_.location = GLB.matrix_world @ on(p, (s * .55 + q * .5 + i * .13) % 1)


@sh("c2a")
def _(u, s, d, at):                                              # 地球をめぐる線を、光が走る
    globe(s, -150 + 34 * u)
    look((0, -27 + 5 * ease(u), P0.z + 5 - 2 * u), P0, 32, 2600)


@sh("c2b")
def _(u, s, d, at):                                              # 深い海の底を、光が次々に走る
    p = put(C1, flatline(-60, 60))
    pulses(p, s, 14, .30, .40)
    snow((0, 0, ZB + 4), s, 16)
    deep()
    look((-9 + 4 * u, -8.5, ZB + 3.6), (3 + 3 * u, 0, ZB + 1.5), 30, 420)


@sh("c3a")
def _(u, s, d, at):                                              # 海面から底まで、全部が見える
    ship(6, s)
    p = put(C1, flatline(-70, 70))
    pulses(p, s, 7, .3, .7)
    scale_(-9, 0, ZB + .4, ease(s / .95), 11)
    look((2, -58 - 6 * u, -20), (0, 0, -20.5), 34, 9000)


@sh("c3b")
def _(u, s, d, at):                                              # 富士山がまるごとしずむ
    ship(8.5, s)
    put(C1, flatline(-70, 70))
    show(FUJI, True)
    e = ease(s / (at["しずみます"] + .1))
    FUJI.location = (-2, 6, ZB - .5 + 42 * (1 - e))
    bubbles((-2, 2, -13), s, 9, 13, 70, .32 * e)
    look((2 + 1.5 * u, -64, -20 + 2 * (1 - e)), (0, 0, -20.0 + 6 * (1 - e)), 34, 9000)


@sh("c4a")
def _(u, s, d, at):                                              # 切れて、光が止まる
    q = s - at["切れたら"]
    k, h = ease(q * 2), ease(q * 3)
    a = put(C1, [(x - .9 * k * max(0, (x + 8) / 8) * 1.7, 0, z + .8 * h * max(0, (x + 5) / 5)) for x, _y, z in flatline(-60, 0, 0, 120)])
    put(C2, [(x + .9 * k * max(0, (8 - x) / 8) * 1.7, 0, z + .5 * h * max(0, (5 - x) / 5)) for x, _y, z in flatline(0, 60, 0, 120)])
    if q < .15:
        p = np.array(flatline(-60, 60))
        pulses(p, s, 20, .3, .36)
    else:
        pulses(a, s, 14, .15, .36)
        for o in PULSE[:14]:
            o.scale = (.36 * max(.01, 1 - q),) * 3
    sparks((0, 0, ZB + .6), q, 7)
    dust((0, 0, ZB + .3), q, 1.3, 9)
    snow((0, 0, ZB + 3), s, 12)
    deep()
    look((-3.4 + 3.6 * ease(u), -9.5 + 1.2 * ease(u), ZB + 3.6 + 1.2 * u), (0, 0, ZB + .8), 32, 420)


@sh("c5a")
def _(u, s, d, at):                                              # 水まきのホースとならべる
    q = ease((s - .3) / .7)
    c = put(C1, [(-1.7 + .35 * math.sin(z * .35), 0, P0.z + z) for z in np.linspace(-14, 14, 40)], .5)
    x = 1.7 + 9 * (1 - q)
    put(HOSE, [(x + .45 * math.sin(z * .4 + 1), 0, P0.z + z) for z in np.linspace(-14, 4.2, 40)])
    show(NOZ, True)
    NOZ.location = (x + .45 * math.sin(4.2 * .4 + 1), 0, P0.z + 4.9)
    for o, g in zip(BUBB, RNG):                                  # ふき出す水
        t = (g[0] + s * 1.6) % 1
        o.hide_render = q < .9
        o.location = (NOZ.location.x + (g[1] - .5) * 3.4 * t, (g[2] - .5) * 3 * t, P0.z + 5.8 + 9 * t - 5.5 * t * t)
        o.scale = (.05 + .07 * g[3],) * 3
    pulses(c, s, 5, .4, .3)
    snow(P0, s, 16)
    look((-1.5 + 3 * u, -20 + 3.5 * ease(u), P0.z + 1.5), P0, 34, 1900)


@sh("c6a")
def _(u, s, d, at):                                              # カバーが下へずれて、中のガラスの線が開く
    q = [ease((s - .15 - .28 * i) / .75) for i in range(4)]
    xsec([9 - 14.5 * q[0], 9 - 11.5 * q[1], 9 - 8.6 * q[2], 9 - 6.5 * q[3], 9.0], s, .15, ease((s - 1.0) / .8))
    snow(P0, s, 16)
    look((-7 + 9 * u, -16.5 + 1.5 * u, P0.z + 7 - 1.5 * u), (0, 0, P0.z + 2.6), 36, 1700)


@sh("c7a")
def _(u, s, d, at):                                              # ガラスの線の中を、光がかけ上がる
    xsec([-5.5, -2.5, .4, 2.5, 9.5], s, .25)
    for i, o in enumerate(PULSE[:24]):
        t = (s * .9 + i * .29) % 1
        o.hide_render, o.location, o.scale = s < .25, on(FIBP[i % 8], .12 + .88 * t), (.17,) * 3
    look((3.5 - 5 * u, -11.5 + 1.0 * u, P0.z + 8.5 - 1.0 * u), (0, 0, P0.z + 5.4 + 1.2 * u), 34, 900)


@sh("c8a")
def _(u, s, d, at):                                              # 鉄の線 → 銅 → 樹脂の順に、下からかぶさる
    a, b_, c = (ease((s - at[k] + .05) / .5) for k in ("鉄の線と", "銅の管と", "樹脂の"))
    xsec([-9 + 10.5 * c, -8 + 12.2 * b_, -7 + 13.6 * a, 8.0, 10.5], s, .1, .5)
    look((-6 + 10 * u, -18, P0.z + 6 - 2 * u), (0, 0, P0.z + 1.8), 36, 1700)


@sh("c9a")
def _(u, s, d, at):                                              # 鉄の線が 1 本ずつ巻きついて、太くなる
    put(C1, [(0, 0, P0.z + z) for z in np.linspace(-15, 15, 30)], .95)
    for k, o in enumerate(ARM):
        g = ease((s - at["海では"] - .055 * k) / .45)
        if g > .01:
            put(o, [(1.14 * math.cos(k * math.pi / 10 + z * .22), 1.14 * math.sin(k * math.pi / 10 + z * .22), P0.z + z) for z in np.linspace(-15, -15 + 30 * g, 50)])
    snow(P0, s, 16)
    look((-5 + 8 * u, -15 + 2 * u, P0.z + 4 - 4 * u), P0, 34, 1500)


@sh("c9b")
def _(u, s, d, at):                                              # 浅い海で、みぞをほりながらうめる
    show(SH, True)
    show(PLOW, True)
    x = -5 + 11 * ease(u * .9 + .05)
    PLOW.location = (x, -.2, P0.z + .1)
    p = [(q, -1.05, P0.z - 2.3 + .05 * math.sin(q)) for q in np.linspace(-30, x - 2.2, 40)] + [(x - 2.2 + 1.6 * t, -1.05 + .8 * t, P0.z - 2.3 + 3.9 * t ** 1.5) for t in np.linspace(.05, 1, 14)]
    put(C1, p + [(x - .6 + 12 * t, -.2, P0.z + 1.6 + 16 * t ** .8) for t in np.linspace(.05, 1, 16)], .30)
    dust((x + .4, -.8, P0.z + .1), .4 + .5 * u, 1.5, 18)
    bubbles((x, -.5, P0.z + 1.5), s, 3, 8, 30)
    snow(P0, s, 16)
    look((-1 + 3 * u, -17, P0.z + 5), (x * .7 - .5, 0, P0.z + .6), 32, 1400)


@sh("c10a")
def _(u, s, d, at):                                              # 船が進み、線がたれながら底に着く
    xs = -8 + 16 * u
    st = ship(xs + 10, s)
    p = put(C1, lift(st.x - 24, st.x, st.z, -70, 2.0), .30)
    DR.rotation_euler = (0, 0, s * 4)
    pulses(p, s, 6, .25, .55)
    dust((st.x - 24, 0, ZB + .2), .5, 1.8, 14)
    snow((0, 0, -22), s, 40, .09)
    look((xs - 2, -64 + 4 * u, -16), (xs + 2, 0, -19.5), 34, 8000)


@sh("c11a")
def _(u, s, d, at):                                              # 地球に、線がつぎつぎつながる
    globe(s, -170 + 60 * u, min(1, .1 + s / (d * .75)))
    look((0, -26 + 2 * u, P0.z + 4), P0, 32, 2600)


@sh("c11b")
def _(u, s, d, at):                                              # 地球に線を巻きつける
    show(GLB, True)
    show(PANEL, True)
    show(BED, False)
    GLB.rotation_euler = (math.radians(14), 0, math.radians(-150 - 120 * u))
    n = 1 + 41 * ease(u * 1.15)
    pts = []
    for t in np.linspace(0, 1, 1500):
        z, a = (1 - 2 * t * n / 42) * 6.6, t * n * 2 * math.pi
        r_ = math.sqrt((GR_ + .22) ** 2 - z * z)
        pts.append((r_ * math.cos(a), r_ * math.sin(a), P0.z + z))
    put(WRAP, pts)
    look((0, -27 + 2 * u, P0.z + 7 - 3 * u), P0, 32, 2600)


@sh("c12a")
def _(u, s, d, at):                                              # 引っぱられて切れる(大写し、中が見える)
    c = at["切れます"] - .1
    q, z = s - c, P0.z
    g = -.06 + .20 * ease(s / c) if q < 0 else .14 + 3.0 * ease(q * 2.2)
    k = .05 * math.sin(s * 70) * (q < 0) * s
    put(C1, [(k, 0, z - 16), (k, 0, z - g)], .9)
    put(C2, [(k, 0, z + g), (k, 0, z + 16)], .9)
    put(CORE1, [(k, 0, z - g - .3), (k + .1, 0, z - g * .55)], .25)
    put(CORE2, [(k, 0, z + g * .55), (k - .1, 0, z + g + .3)], .25)
    sparks((0, -.6, z), q, 12)
    if q > 0:
        bubbles((0, -.5, z), s, 2.5, 9, 40, .12)
    snow(P0, s, 14)
    look((2.5 - 2 * u, -13 - 1.5 * u, z + 1.5), (0, 0, z), 34, 1100)


@sh("c12b")
def _(u, s, d, at):                                              # 地球のあちこちで、線が切れて赤く光る
    globe(s, -140 - 70 * u, 1, .07)
    for i, o in enumerate(REDS):
        t = s - d * .8 * i / 24
        o.hide_render = t < 0
        o.location = GLB.matrix_world @ on(ARC[(i * 5) % 12][1], .12 + .76 * RNG[i][2])
        o.scale = (.20 + .30 * math.exp(-max(0, t) * 6),) * 3
    look((0, -27 + 3 * u, P0.z + 3), P0, 32, 2600)


@sh("c13a")
def _(u, s, d, at):                                              # 網が底を引かれてきて、線を持っていく
    x = -13 + 15.5 * ease(u * .95)
    show(NET, True)
    NET.location = (x, 0, ZB + .1)
    c = max(0, x + 1.5)
    across(0, f=lambda y: (c * math.exp(-(y / 5) ** 2), .6 * min(1, c) * math.exp(-(y / 4) ** 2)))
    rope((x + 30, 0, ZB + 24), (x + .6, 0, ZB + 3))
    dust((x, 0, ZB + .2), .5, 3.0)
    snow((0, 0, ZB + 4), s, 18)
    deep(1.4)
    look((10 - 2 * u, -15, ZB + 9), (x * .4 - 1, 0, ZB + 2.0), 32, 900)


@sh("c13b")
def _(u, s, d, at):                                              # いかりが落ちて、線に当たる
    t = at["いかり"] + .12
    z = ZB + .7 + 9 * max(0, 1 - s / t)
    show(ANC, True)
    ANC.location, ANC.rotation_euler = (0, 0, z), (0, .10 * math.sin(s * 4), .5)
    rope((0, 0, 0), (0, 0, z + 5), .14)
    put(C1, [(x, 0, ZB + .3 + .45 * (s > t) * math.exp(-((abs(x) - 3.2) / 1.6) ** 2)) for x in np.linspace(-40, 40, 160)])
    sparks((0, -.4, ZB + .5), s - t, 7)
    dust((0, 0, ZB + .2), s - t, 3.0, 12)
    snow((0, 0, ZB + 4), s, 18)
    deep(1.4)
    look((3 - 2 * u, -15, ZB + 6.5), (0, 0, ZB + 3.6), 32, 800)


def slide(s, v=17):
    show(SLOPE, True)
    for i, (o, q) in enumerate(zip(ROCK, RNG)):
        t = max(0, s - q[0] * .9)
        x = -17 - 9 * q[1] + v * (.6 + .5 * q[2]) * t
        r_ = .45 + 1.1 * q[4] ** 2
        o.hide_render = False
        o.location = (x, (q[5] - .5) * 13, ZB + max(0, -8 - x) * .75 + abs(math.sin(t * 5 + i)) * .9 * q[3] * (t > 0) + r_ * .4)
        o.rotation_euler, o.scale = (i, 3.2 * t * (1 + q[1]), i * 2), (r_, r_ * .8, r_ * .8)


@sh("c14a")
def _(u, s, d, at):                                              # ゆれて、がけがくずれ落ちる
    k = .16 * math.sin(s * 55) * (1 if s < at["土砂が"] else .5)
    slide(s - at["地震で"] - .1)
    across(5)
    dust((-13 + 9 * u, 0, ZB + 4), s - at["地震で"], 5, 13)
    snow((0, 0, ZB + 8), s, 26, .07)
    deep(1.4)
    look((15 - 2 * u + k, -21, ZB + 13 + k), (-8 + 5 * u, 0, ZB + 6.5), 32, 2600)


@sh("c14b")
def _(u, s, d, at):                                              # 岩の流れが線を引きちぎる
    slide(s + 1.25, 15)
    c = at["引きちぎる"]
    q = s - c
    b_ = 5.5 * ease(s / c) if q < 0 else 5.5 + 7 * ease(q * .8)
    if q < 0:
        put(C1, [(2 + b_ * math.exp(-(y / 6) ** 2), y, ZB + .5) for y in np.linspace(-50, 50, 120)])
    else:
        for o, sd in ((C1, -1), (C2, 1)):
            put(o, [(2 + b_ * math.exp(-(y / 6) ** 2), sd * (1.0 + 2.5 * ease(q * 2) + y), ZB + .5 + 1.2 * math.exp(-y / 2 - q)) for y in np.linspace(0, 45, 70)])
    sparks((2 + b_, -1, ZB + 1.4), q, 9)
    dust((1 + b_ * .6, 2, ZB + .5), .3 + s, 4.5, 12)
    deep(1.5)
    look((13 - 1.5 * u, -15, ZB + 11.5), (3.5 + u, 0, ZB + .8), 32, 1600)


def coast(land=True):
    """岸から XM の切れ目までの線と、その先の線。"""
    show(LAND, land)
    put(C2, [(XM + 2.2, 0, ZB + .9)] + flatline(XM + 4, 80, 0, 30), .32)
    return put(C1, [(-40, 0, 1.8), (-34.2, 0, 1.6), (-31, 0, -5), (-22, 0, -28), (-18, 0, -38), (-13, 0, ZB + 1.6), (-8, 0, ZB + .4)] + flatline(-6, XM, 0, 20), .32)


@sh("c15a")
def _(u, s, d, at):                                              # 岸から底へ、線にそって下りる
    a = coast()
    e = ease(u)
    q = on(a, .10 + .9 * e)
    PULSE[0].hide_render, PULSE[0].location, PULSE[0].scale = False, q + Vector((0, -.2, 0)), (.55,) * 3
    lamp(q, 700)
    snow((q.x, 0, q.z), s, 24, .07)
    deep(1.3)
    look((q.x + 6 - 5 * e, -22 + 9 * e, q.z + 4.5 - 1.5 * e), (q.x + 1, 0, q.z + .5), 32, 1500)


@sh("c16a")
def _(u, s, d, at):                                              # 岸の建物から、光の玉が出発する
    a = coast()
    g = max(0, s - at["光を"]) * .30
    for i, o in enumerate(PULSE[:6]):
        o.hide_render, o.location, o.scale = g <= 0, on(a, max(0, .02 + g - i * .014)), (.75 - .11 * i,) * 3
    lamp(on(a, .02 + g), 900 * (g > 0))
    look((-22 - 3 * u, -40, 4), (-31, 0, -6.5), 34, 6000)


@sh("c16b")
def _(u, s, d, at):                                              # 切れ目に着いて、はね返る
    a = coast()
    c = at["はね返って"] - .1
    g = .88 + .12 * s / c if s < c else 1 - .12 * (s - c) / (d - c)
    for i, o in enumerate(PULSE[:6]):
        o.hide_render = False
        o.location, o.scale = on(a, g + i * .012 * (-1 if s < c else 1)), ((.80 if s < c else .60) - .10 * i,) * 3
    sparks((XM, 0, ZB + .5), s - c, 6)
    show(CROSS, True)
    CROSS.location, CROSS.scale = (XM + 1.2, 0, ZB + 4.4 + .25 * math.sin(s * 5)), (.55,) * 3
    lamp(on(a, g), 700)
    snow((8, 0, ZB + 5), s, 26, .07)
    deep(1.2)
    look((9 - 2 * u, -21, ZB + 8), (11.5 - 2 * u, 0, ZB + 3.0), 32, 1500)


@sh("c17a")
def _(u, s, d, at):                                              # 岸から切れ目まで、目じるしが順に立つ
    a = coast()
    for i, o in enumerate(MARK):
        g = ease((s - .1 - i * .14) / .3)
        show(o, g > .02)
        o.location, o.rotation_euler, o.scale = on(a, .10 + .9 * i / 11) + Vector((0, -.3, 1.6 * g)), (0, 0, 0), (2.0, 2.0, max(.02, 1.4 * g))
    show(CROSS, s > at["距離が"] - .3)
    CROSS.location, CROSS.scale = (XM + .6, 0, ZB + 9), (1.0 + .15 * math.sin(s * 8),) * 3
    look((-5 + 2 * u, -86 + 3 * u, -17), (-9 + u, 0, -20.5), 34, 14000)


@sh("c18a")
def _(u, s, d, at):                                              # 船が波を切って来る
    x = -26 + 30 * ease(u * .85 + .06)
    ship(x, s, 0, 0, 1.6)
    for i, (o, q) in enumerate(zip(BUBB, RNG)):                  # 船首の波しぶき
        t = (q[0] + s * 1.3) % 1
        o.hide_render = False
        o.location = (x + 8.2 - 9 * t * (.5 + q[1]), (1 if i % 2 else -1) * (.6 + 3.2 * t * (.6 + q[2] * .7)), .15 + 1.6 * q[3] * math.sin(t * math.pi) * (1 - t))
        o.scale = (.12 + .16 * q[4], .10 + .1 * q[4], .05)
    look((x + 15 - 9 * u, -17, 4.6 + 1.5 * u), (x + 1.0, 0, 2.4), 34, 1800)


@sh("c19a")
def _(u, s, d, at):                                              # 船の下をのぞくと、底ははるか下
    ship(3, s)
    coast(False)
    e = ease(u * 1.1)
    z = 2 - 36 * e
    snow((0, 0, z), s, 34, .08)
    look((5 - 4 * e, -30, z + 3), (2 + 6 * e, 0, z - 3), 34, 3000)


@sh("c19b")
def _(u, s, d, at):                                              # ロボットは、半分の深さで止まる
    st = ship(8, s)
    c = at["2500メートル"]
    z = -4 - 19 * ease(s / c) + .25 * math.sin(max(0, s - c) * 5)
    show(ROV, True)
    ROV.location, ROV.rotation_euler, ROV.scale = (st.x, 0, z), (0, .06 * math.sin(s * 3), .3), (1.5,) * 3
    for f_ in FANS:
        f_.rotation_euler = (0, 0, s * 20)
    put(TETH, [(st.x, 0, st.z), (st.x + .5, 0, z / 2), (st.x, 0, z + 2.2)], .10)
    coast(False)
    bubbles((st.x, 0, z + 2), s, 4, 10, 60, .16)
    show(CROSS, s > c)
    CROSS.location, CROSS.scale = (st.x, -1.5, z - 5.5), (.8,) * 3
    look((3 - 3 * u, -56, -19), (1.5, 0, -20.5), 34, 8000)


@sh("c20a")
def _(u, s, d, at):                                              # かぎの道具の大写し
    rope((0, 0, P0.z + 40), grap((0, 0, P0.z - 3.6), .10 * math.sin(s * 2.2), 2.3, .5 + 1.3 * s), .16)
    bubbles((0, 0, P0.z - 4), s, 5, 14, 50, .13)
    snow(P0, s, 18)
    look((-4 + 5 * u, -21 + 4 * ease(u), P0.z - .5 + 2 * u), (0, 0, P0.z + .4), 34, 2300)


@sh("c21a")
def _(u, s, d, at):                                              # 船から底まで、かぎを追って下りる
    st = ship(10, s)
    c = at["下ろします"] + .35
    e = min(1, s / c) ** 1.15
    z = 1 + ZB * e
    rope(st, grap((st.x, 0, z), .05 * math.sin(s * 3), 1.3, s))
    dust((st.x, 0, ZB + .3), s - c, 4)
    across(5.5)
    bubbles((st.x, 0, z + 3), s, 2, 12, 60, .13)
    snow((0, 0, z), s, 34, .08)
    look((5 - 3 * e, -30 + 9 * e, min(z + 9 - 4 * e, 9)), (1.2 * e, 0, z + 3 - 1.4 * e), 34, 3000 - 1200 * e)


def drag(x, s):
    rope((x - 30, 0, ZB + 24), grap((x, 0, ZB + .55), -1.0, 1.35))
    dust((x + 1.2, 0, ZB + .1), .5, 2.4, 26)
    for i, (o, q) in enumerate(zip(ROCK[:44], RNG)):             # ひっかいて飛ぶ砂利
        k = (q[0] + s * 1.6) % 1
        o.hide_render = False
        o.location = (x + 1.0 + 4.5 * k * q[1], (q[2] - .5) * 4.5 * k - .6, ZB + .1 + 2.4 * k * (1 - k) * (.4 + q[3]))
        o.scale, o.rotation_euler = (.08 + .12 * q[4],) * 3, (s * 5, i, 0)
    snow((x, 0, ZB + 4), s, 18)
    deep(1.4)


@sh("c22a")
def _(u, s, d, at):                                              # 底をひっかいて進む。先に線が見える
    x = 9 - 12.5 * u
    across(-7.5)
    drag(x, s)
    look((x + 3 - 3 * u, -13.5, ZB + 7), (x - 2.2, 0, ZB + 1.3), 32, 900)


@sh("c22b")
def _(u, s, d, at):                                              # つめに線がかかって、くの字に曲がる
    x = -3.0 - 3.6 * min(1, s / .35) - 1.8 * ease((s - .35) / .7)
    c = max(0, -5.6 - x)
    across(-7.5, f=lambda y: (-c * math.exp(-abs(y) / 5), min(1, c) * math.exp(-abs(y) / 3)))
    drag(x, s)
    glow.location, glow.data.energy = (x - 2, -2, ZB + 2), 500 * math.exp(-max(0, s - .35) * 5) * (s > .35)
    look((x + 2.5, -10.5 + u, ZB + 6.0), (x - 1.0, 0, ZB + 1.1), 32, 700)


@sh("c23a")
def _(u, s, d, at):                                              # 引いても、少ししか上がらない
    st = ship(10, s, 0, 0, 1.8)
    c = at["上がりません"]
    h = 5.5 * ease(s / c) + .25 * math.sin(s * 22) * (s > c)
    put(C1, tent(h), .32)
    rope(st, grap((0, 0, ZB + h + .2), .02 * math.sin(s * 25), 1.3, .6))
    dust((0, 0, ZB + .3), s, 4, 9)
    snow((0, 0, ZB + 10), s, 34, .08)
    deep(1.4)
    look((6 - 5 * u, -27, ZB + 9), (0, 0, ZB + 6.8), 32, 3000)


@sh("c24a")
def _(u, s, d, at):                                              # まっすぐはった線にそって走る
    p = put(C1, flatline(-70, 70), .30)
    x = -16 + 26 * ease(u)
    snow((x, 0, ZB + 3), s, 18)
    deep(1.3)
    look((x - 5, -7.5, ZB + 3.4), (x + 5, 0, ZB + 1.0), 30, 420)


@sh("c24b")
def _(u, s, d, at):                                              # 上がった高さと、海面までの遠さ
    st = ship(10, s)
    h = 5.5 + .3 * math.sin(s * 14)
    put(C1, tent(h), .36)
    rope(st, grap((0, 0, ZB + h + .2), 0, 1.3, .6))
    scale_(4.5, ZB + 11, 0, ease((s - .3) / 1.4), 8)
    look((3 - 4 * u, -61, -18), (1, 0, -20), 34, 8500)


def bite(cut, apart, hold, s, drop=0.0):
    """刃の大写し。cut=刃の下りぐあい、apart=右のはしの離れ、hold=つかむぐあい。"""
    show(JAW, True)
    JAW.location = P0
    show(BLADE, True)
    BLADE.location, BLADE.scale = P0 + Vector((.9, 0, .55 - 1.15 * cut)), (1, 1.6, 1)
    for g_, sd in zip(GRIPS, (1, -1)):
        show(g_, True)
        g_.location = P0 + Vector((-1.35, 0, sd * (1.35 - .42 * hold)))
    w = .03 * math.sin(s * 60) * (cut < 1)
    z, x = P0.z, 1.05 + 2.4 * apart if apart else .62
    put(C1, [(-16, 0, z + w - 1.2), (-7, 0, z - .25 + w), (-3, 0, z + w), (.62, 0, z + w)] + ([] if apart else [(5, 0, z + w), (9, 0, z - .2 + w), (16, 0, z - 1.2 + w)]), .55)
    if apart:
        put(C2, [(x, 0, z - 6 * drop), (x + 3, 0, z - .2 - 7 * drop), (16, 0, z - 1.5 - 9 * drop)], .55)
        put(CORE1, [(.4, 0, z), (.80, 0, z)], .20)
        put(CORE2, [(x - .15, 0, z - 6 * drop), (x + .3, 0, z - 6 * drop - .01)], .20)
    snow(P0, s, 16)


@sh("c25a")
def _(u, s, d, at):                                              # かぎの中。線の上で、刃が待っている
    bite(-.25 + .08 * math.sin(s * 5), 0, .1, s)
    look((-4 + 3.5 * u, -13.5 + 1.5 * u, P0.z + 3.0 - u), (0, 0, P0.z + .5), 34, 1300)


@sh("c25b")
def _(u, s, d, at):                                              # 刃が下りて、切る
    c = at["切ります"] + .05
    q = s - c
    bite(-.25 + 1.25 * min(1, max(0, (q + .22) / .22)) ** 2, .35 * ease(q * 3), .2, s)
    sparks(P0 + Vector((.9, -.6, 0)), q, 7)
    glow.location, glow.data.energy = P0 + Vector((.9, -3, 1)), 160 * math.exp(-max(0, q) * 6) * (q > 0)
    k = .10 * math.sin(s * 80) * math.exp(-max(0, q) * 6) * (q > 0)
    look((2.5 - 2 * u + k, -10.5 + .8 * u, P0.z + 1.8 + k), (.4, 0, P0.z + .1), 34, 900)


@sh("c26a")
def _(u, s, d, at):                                              # 右は落ちていき、左はつかむ
    bite(1, .35 + .9 * ease((s - .2) / .8), ease((s - at["しっかり"] + .1) / .35), s, ease((s - at["はなし"] + .3) / 1.1))
    look((1.5 - 3.5 * ease(u), -13 + 1.5 * u, P0.z + 1.5), (.2 - 1.2 * ease(u), 0, P0.z - .6), 34, 1200)


def rise(g, s, sc_=1.3, r=.34):
    """はしが g(0〜1)まで上がった形。線が、底からはがれながらついてくる。はしの高さを返す。"""
    z1 = ZB + 1 + (-ZB - 1) * g
    put(C1, lift(-5 - 21 * g ** .8, 0, z1, -80), r)
    return z1, grap((0, 0, z1 - .4), .05 * math.sin(s * 4), sc_, .6)


@sh("c27a")
def _(u, s, d, at):                                              # 切ったので、はしがするする上がる
    st = ship(10, s)
    z1, t = rise(.06 + .80 * ease(u * 1.02), s)
    rope(st, t)
    put(C2, flatline(3.5, 80), .34)
    bubbles((0, 0, z1), s, 2.5, 8, 50, .15)
    look((3 - 5 * u, -62, -18), (-.5, 0, -20), 34, 8500)


@sh("c28a")
def _(u, s, d, at):                                              # 船の輪が回って、線をまき上げる
    st = ship(0, s, 0, 0, 1.6)
    DR.rotation_euler = (0, 0, -s * 5)
    put(ROPE, [(st.x + .3, 0, -30), (st.x + .02, 0, st.z), (st.x + .25, 0, st.z + .5), (st.x + .7, 0, st.z + .62), (-4.6, 0, 4.4)], .13)
    for o, q in zip(BUBB[:26], RNG):                             # 綱から落ちるしずく
        t = (q[0] + s * 1.5) % 1
        o.location, o.scale = (st.x + .1 + (q[1] - .5) * .5, (q[2] - .5) * .5, 2.6 - 2.6 * t * t), (.05 + .05 * q[3],) * 3
    look((-14 + 3 * u, -11.5 + u, 6.5 - 1.2 * u), (-7.0, 0, 2.7), 34, 900)


@sh("c28b")
def _(u, s, d, at):                                              # 線のはしといっしょに、暗い底から明るい方へ(山場)
    g = .10 + .74 * ease(u)
    z1, t = rise(g, s)
    rope((0, 0, 14), t, .14)
    bubbles((0, 0, z1 - 2), s * 1.6, 3.5, 14, 70, .17)
    snow((0, 0, z1), s * 8, 26, .07)
    sun.data.energy, fill.data.energy = 1.4 + 2.2 * g, 1.0 + .5 * g
    look((6 - 7 * ease(u), -17, z1 - 5.0 + 1.5 * u), (-1.5, 0, z1 + .4 + 1.2 * u), 32, 1500)


@sh("c28c")
def _(u, s, d, at):                                              # 水面を破って、船尾へ上がる
    st = ship(10, s, 0, 0, 1.4)
    z1 = -4.5 + 5.6 * ease(s / (at["上がります"] + .3))
    put(C1, lift(-24, 0, z1, -80), .36)
    rope((st.x + .5, 0, 4.7), grap((0, 0, z1 - .3), .06 * math.sin(s * 3), .72, .6))
    w = max(0, 1 - abs(z1 - .5) / 3)
    for o, q in zip(BUBB, RNG):                                  # しぶき
        k, a = (q[0] + s * 1.5) % 1, q[1] * 6.283
        o.hide_render = False
        o.location = ((.8 + 2.2 * k) * math.cos(a), (.8 + 2.2 * k) * math.sin(a), 5 * k * (1 - k) * w)
        o.scale = (.07 + .14 * q[2],) * 3
    look((-8 + 5 * u, -17, 3.2 + 1.8 * u), (1.6, 0, 1.6 + .6 * u), 34, 1500)


@sh("c29a")
def _(u, s, d, at):                                              # 船から岸へ光を流す。岸の明かりがつく
    show(LAND, True)
    st = ship(10, s)
    p = put(C1, [(-40, 0, 1.8), (-34.2, 0, 1.6), (-31, 0, -5), (-22, 0, -28), (-18, 0, -38), (-14.5, 0, ZB + 1)] + [(-12 + 12 * t, 0, ZB + .4 + (st.z - ZB) * t ** 2.6) for t in np.linspace(0, 1, 50)], .36)
    g = max(0, s - .1) / (d * .72)
    for i, o in enumerate(PULSE[:8]):
        o.hide_render, o.location, o.scale = g > 1.05, on(p, 1 - max(0, g - i * .015)), (1.0 - .1 * i,) * 3
    if g > .95:
        PULSE[9].hide_render, PULSE[9].location, PULSE[9].scale = False, (-41, -1, 7.2), (1.1 + .3 * math.sin(s * 12),) * 3
    look((-10, -88 + 4 * u, -14), (-12, 0, -19), 34, 14000)


@sh("c29b")
def _(u, s, d, at):                                              # うきが線を持って、波にゆれる
    show(BUOY, True)
    z = float(wave(0.0, 0.0, s)) * 2.2 + 6 * max(0, 1 - s / .35) ** 2
    BUOY.location, BUOY.rotation_euler, BUOY.scale = (0, 0, z), (.10 * math.sin(s * 2), .14 * math.sin(s * 1.7), 0), (1.15,) * 3
    put(C1, [(0, 0, z - 1.3)] + [(-14 * t ** 2.0, 0, -1.5 - 40 * t) for t in np.linspace(.05, 1, 30)], .30)
    ship(6 + 8 * u, s, 34, .2)
    look((4 - 3 * u, -17, 1.2 + 1.4 * u), (0, 0, .4), 34, 1500)


@sh("c30a")
def _(u, s, d, at):                                              # うきの線は待ち、反対の線が上がってくる
    show(BUOY, True)
    BUOY.location, BUOY.rotation_euler, BUOY.scale = (-10, 0, .2 * math.sin(s * 2)), (0, .1 * math.sin(s * 1.7), 0), (1.0,) * 3
    put(C1, lift(-30, -10, -1.4, -80), .34)
    st = ship(16, s)
    g = .02 + .9 * ease(u)
    z1 = ZB + 1 + (-ZB - 1) * g
    put(C2, [(-x, y, z) for x, y, z in lift(-11 - 21 * g ** .8, -6, z1, -80)], .34)
    rope(st, grap((6, 0, z1 - .4), .04 * math.sin(s * 4), 1.3, .6))
    bubbles((6, 0, z1), s, 2.5, 8, 50, .15)
    look((1 + 3 * u, -62, -18.5), (-.5, 0, -20.5), 34, 8500)


def twoends(z, gap, r_=.6):
    """上を向いた 2 本のはし。"""
    for o, sd in ((C1, -1), (C2, 1)):
        put(o, [(sd * (gap + 11 * t), 0, z - 13 * t ** 1.9) for t in np.linspace(0, 1, 40)], r_)


@sh("c31a")
def _(u, s, d, at):                                              # 2 つのはしが、よせても、とどかない
    c = at["とどきません"]
    twoends(P0.z + 1, 4.6 - 2.6 * ease(s / c) + .5 * ease((s - c) * 4) + .08 * math.sin(s * 30) * (s > c))
    bubbles(P0 + Vector((0, 0, -3)), s, 7, 14, 40, .12)
    snow(P0, s, 18)
    look((-2 + 3 * u, -20 + 2 * u, P0.z + 4), (0, 0, P0.z - 1), 34, 1900)


@sh("c31b")
def _(u, s, d, at):                                              # だいだい色の新しい線がのびて、間をうめる
    twoends(P0.z + 1, 2.8)
    g = ease((s - at["新しい"] + .2) / 1.5)
    p = put(CN, [(-2.8 + 5.6 * t, 0, P0.z + 1 + .5 * math.sin(t * math.pi) ** 2) for t in np.linspace(0, max(.02, g), 50)], .62)
    if g > .98:
        pulses(p, s, 4, .8, .68)
    snow(P0, s, 18)
    bubbles(P0 + Vector((0, 0, -3)), s, 7, 14, 40, .12)
    look((3 - 5 * u, -19 + 2.5 * u, P0.z + 4.5), (0, 0, P0.z + .6), 34, 1900)


def fuse(gap):
    show(SPL, True)
    show(PANEL, True)
    show(BED, False)
    put(G1, [P0 + Vector((0, 0, -16)), P0 + Vector((0, 0, -gap))])
    put(G2, [P0 + Vector((0, 0, gap)), P0 + Vector((0, 0, 16))])


@sh("c32a")
def _(u, s, d, at):                                              # 細いガラスの線が、上下から近づく(大きくした図)
    fuse(3.2 - 2.7 * ease(u))
    for k, o in enumerate(FIB[:6]):                              # 順番を待つ、色分けした線
        x = 4.4 + .5 * k if k < 3 else -4.4 - .5 * (k - 3)
        put(o, [(x + .15 * math.sin(z * .4 + s + k), 3, P0.z + z) for z in np.linspace(-18, 18, 60)], .13)
    look((-3.5 + 3.5 * ease(u), -20 + 5 * ease(u), P0.z + 2.5), P0, 34, 1500)


@sh("c32b")
def _(u, s, d, at):                                              # 放電で白く光り、1 本になる
    fuse(.5 * max(0, 1 - s / .8) + .001)
    for i, o in enumerate(ZAP):
        if s < .95:
            rg = random.Random(int(s * 30) * 7 + i)
            put(o, [P0 + Vector((x, -.7 + rg.uniform(-.3, .3), rg.uniform(-.45, .45) * (1 - abs(x) / 2.7))) for x in np.linspace(-2.6, 2.6, 14)], .05)
    h = math.exp(-max(0, s - .75) * 2.6)
    PULSE[25].hide_render, PULSE[25].location, PULSE[25].scale = False, P0, (.5 * h + .02, .5 * h + .02, .75 * h + .02)
    glow.data.color, glow.location, glow.data.energy = (.75, .65, 1), P0 + Vector((0, -2.5, 0)), 900 * h
    if s > .85:
        for i, o in enumerate(PULSE[:4]):
            o.hide_render, o.location, o.scale = False, P0 + Vector((0, -.55, -12 + 24 * (((s - .85) * 1.4 + i * .25) % 1))), (.28,) * 3
    look((1.6 - 1.6 * u, -13.5 + 1.0 * u, P0.z + 1.0), P0, 34, 900)


@sh("c33a")
def _(u, s, d, at):                                              # 船は動かず、日がのぼってしずむ
    st = ship(3, s * 1.5, 0, 0, 1.2)
    k = math.sin(math.pi * (.08 + .84 * u))
    sun.rotation_euler = (math.radians(78 - 35 * k), 0, math.radians(75 - 150 * u))
    sun.data.energy, sun.data.color = 3.8 * (.35 + .65 * k), (1, .55 + .40 * k, .25 + .60 * k)
    nt.nodes["Background"].inputs[1].default_value = .07 + .75 * k
    SURFB.inputs["Emission Strength"].default_value = .05 + .32 * k
    put(C1, [(st.x - 14, 0, -30), (st.x - 3, 0, -6), (st.x, 0, st.z), (st.x + .6, 0, st.z + .6), (st.x + 4, 0, 4)], .20)
    SUNB.hide_render, SUNB.location, SUNB.scale = False, (-40 + 80 * u, 130, 10 + 50 * k), (5.0,) * 3
    look((-3 + 2 * u, -25, 5.0), (0, 0, 7.5), 34, 900 * k)


@sh("c34a")
def _(u, s, d, at):                                              # つなぎ目の箱を、光が通りぬける
    p = put(C1, [(-20, 0, P0.z - 13), (-8, 0, P0.z - 4.6), P0], .45)
    q = put(CN, [P0, (8, 0, P0.z + 4.6), (20, 0, P0.z + 13)], .45)
    show(JB, True)
    JB.location, JB.rotation_euler, JB.scale = P0, (0, -.52, 0), (1.0 + .15 * math.exp(-s * 4),) * 3
    t = max(0, s - at["光が"] + .15) * .62
    for i, o in enumerate(PULSE[:8]):
        v = t - i * .02
        o.hide_render = not 0 < v < 1
        o.location, o.scale = (on(p, v * 2) if v < .5 else on(q, v * 2 - 1)) + Vector((0, -.35, 0)), (.75 - .07 * i,) * 3
    bubbles(P0 + Vector((0, 0, 1)), s, 5, 12, 40, .12)
    snow(P0, s, 18)
    look((-4 + 5 * u, -18 + 1.5 * u, P0.z + 3), P0, 34, 1700)


@sh("c34b")
def _(u, s, d, at):                                              # 船の下で、つないだ線が底へおりていく
    st = ship(10, s)
    z1, k = (ZB + 1.2) * ease(u * .84 + .13), 17 * (1 - .5 * u)
    for o, sd in ((C1, -1), (C2, 1)):
        put(o, [(sd * 80, 0, ZB + .3)] + [(sd * (9 + k * (1 - t)), 0, ZB + .3 + (z1 - ZB) * t ** 2.2) for t in np.linspace(0, 1, 40)], .36)
    top = 2.5 * (1 - .6 * u)
    p = put(CN, [(-9 * math.cos(a), 0, z1 + top * math.sin(a)) for a in np.linspace(0, math.pi, 40)], .40)
    pulses(p, s, 4, .6, .6)
    rope(st, (0, 0, z1 + top), .12)
    bubbles((0, 0, z1), s, 14, 9, 60, .16)
    look((3 - 3 * u, -62, -18.5), (0, 0, -20.5), 34, 8500)


@sh("c35a")
def _(u, s, d, at):                                              # 上から見て、横へふくらむ
    g = .08 + .92 * ease((s - at["長いので"]) / 1.3)
    w, z = 4.2, ZB + .35
    p = put(CN, [(-w + 2 * w * t / math.pi - .7 * g * math.sin(2 * t), 9.5 * g * math.sin(t) ** 2, z) for t in np.linspace(0, math.pi, 50)], .42)
    put(C1, [(-60, 0, z), (-w, 0, z)], .40)
    put(C2, [(w, 0, z), (60, 0, z)], .40)
    pulses(p, s, 5, .5, .55)
    dust((0, 9 * g, ZB + .2), s, 3, 8)
    snow((0, 4, ZB + 8), s, 18, .04)
    deep(1.5)
    look((-4 + 4 * u, -8 + 2 * u, ZB + 22), (0, 4.0, ZB), 34, 2000)


@sh("c36a")
def _(u, s, d, at):                                              # まとめ 1: かぎが底をさがす(引いた絵)
    st = ship(-22 - 9 * u, s, 0, math.pi)
    x = 5 - 9 * u
    rope(st, grap((x, 0, ZB + .7), -.75, 1.6))
    across(-6.5, -30, r=.42)
    dust((x + 1.5, 0, ZB + .2), .6, 3, 9)
    look((9 - 3 * u, -44, -22), (-2, 0, -26), 34, 7000)


@sh("c36b")
def _(u, s, d, at):                                              # まとめ 2: 切って上げる
    st = ship(10, s)
    z1, t = rise(.1 + .86 * ease(u * 1.05), s, 1.5, .4)
    rope(st, t)
    put(C2, flatline(3.5, 80), .40)
    sparks((1.5, -1, ZB + 1.5), s, 16)
    bubbles((0, 0, z1 - 2), s, 3, 9, 60, .2)
    look((-8 + 5 * u, -58, -14), (-1, 0, -20), 34, 8500)


@sh("c36c")
def _(u, s, d, at):                                              # まとめ 3: 新しい線が底にもどり、光が通る
    k = 1 - ease(u * 1.25)
    z1 = ZB + .6 + 24 * k
    ship(10, s)
    a = put(C1, [(-80, 0, ZB + .3)] + [(-8 - 10 * (1 - t), 0, ZB + .3 + (z1 - ZB) * t ** 2) for t in np.linspace(0, 1, 20)], .42)
    b_ = put(C2, [(8 + 10 * (1 - t), 0, ZB + .3 + (z1 - ZB) * t ** 2) for t in np.linspace(1, 0, 20)] + [(80, 0, ZB + .3)], .42)
    p = put(CN, [(-8 * math.cos(q), 5 * (1 - k) * math.sin(q), z1 + 1.5 * k * math.sin(q)) for q in np.linspace(0, math.pi, 40)], .46)
    pulses(np.concatenate([a[60:], p, b_[:30]]), s, 8, .45, .75)
    look((4 - 4 * u, -64 + 5 * u, -15), (0, 0, -20), 34, 8500)


@sh("c37a")
def _(u, s, d, at):                                              # また、あの画面。光が下から上がってくる
    phone(.35 + .6 * u, 7.0 + .25 * math.sin(s * 2), -.45 + .6 * u)
    pulses(put(C1, [(0, .4, 2.6), (0, .4, -14)], .30), s, 6, .8, .45, True)
    look((-3 + 4 * u, -23 + 3 * ease(u), 6.0), (0, 0, 5.6), 34, 1000)


@sh("c38a")
def _(u, s, d, at):                                              # 画面の下から、もう一度もぐる
    e = ease(u)
    phone(.96, 7.0, .15)
    pulses(put(C1, [(0, .4, 2.6), (0, .4, -30), (2, .3, -39), (8, .1, ZB + 1.2)] + flatline(13, 60), .32), s, 16, .5, .5, True)
    z = 3 - 35 * e
    snow((0, 0, z), s, 26, .06)
    look((3, -17, z), (0, 0, z - 2.5), 32, 1300)


@sh("c38b")
def _(u, s, d, at):                                              # 底の線にそって、光といっしょに走る
    pulses(put(C1, flatline(-70, 70), .34), s, 26, .16, .40)
    x, e = -30 + 44 * u, ease(u)
    snow((x + 4, 0, ZB + 4), s, 22, .05)
    deep(1.25)
    look((x - 4 - 3 * e, -7.5 - 5 * e, ZB + 2.8 + 5 * e), (x + 5, 0, ZB + 1.2 + 1.5 * e), 30, 420 + 500 * e)


assert set(NAMES) == set(S), set(NAMES) ^ set(S)                 # 台本の場面と、ここの場面が 1 対 1


def pose(k, u, s, d, at):
    for o in HIDE:
        show(o, False)
    glow.data.energy, glow.data.color = 0, (1, .62, .25)
    sun.rotation_euler, sun.data.energy, sun.data.color = SUN0, 3.4, (1, .95, .86)
    fill.data.energy = 1.0
    nt.nodes["Background"].inputs[1].default_value = .75
    SURFB.inputs["Emission Strength"].default_value = .35
    for o in LINES3:
        o.data.bevel_depth = CR if o in (C1, C2, CN) else .1
    for o in FIB:
        o.data.bevel_depth = .055
    sea(SHOTS[k]["t0"] + s, -48 if NAMES[k] in ABOVE else -2.4)
    show(BED, True)
    S[NAMES[k]](u, s, d, at)
