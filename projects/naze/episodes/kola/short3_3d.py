"""コラの穴のショート 3 の場面。塔・管・刃は見本(three/vshort/mihon_3d.py)の物を使う。"""
_p = "/".join(SCENE.replace("\\", "/").split("/")[:-3]) + "/three/vshort/mihon_3d.py"
exec(compile(open(_p, encoding="utf-8").read().split("def pose(")[0], _p, "exec"))
FACE = bpy.data.objects["face"]
iron = alu                                                       # ちぎれるのは、アルミの管
ATOP, ALOW = torn(0), torn(1)
aneck = empty("aneck")
cyl((0, 0, 0), .40, 2.6, alu, 44, None, aneck)
cliff = pbr("cliff_side", .5, (.46, .54, .62), .8)


def fy(x, z):
    return .55 * fb(x, 0, z, .16) + .16 * fb(x, 5, z, .9)


# ---- くずれる岩 ----
RUB = []
for k in range(90):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
    o = bpy.context.object
    for p in o.data.vertices:
        p.co *= 1 + .55 * noise.noise(p.co * 1.3 + Vector((k * 3.1, 0, 0)))
    o.data.materials.append(cliff)
    RUB.append((o, random.uniform(.10, .30) * (1.35 if k % 7 == 0 else 1), -1 if k % 2 else 1, random.uniform(-.1, .7), random.random(), random.uniform(-3, 3)))


def rubble(s, z0, z1, spread, t0=0.0, n=90, hold=0.0):
    """壁の z0 のあたりから外れて、z1 のあたりに積もる。hold なら、もう積もった形。"""
    for i, (o, r, sd, y, q, sp) in enumerate(RUB[:n]):
        t = 9 if hold else s - t0 - q * spread
        if t < 0:
            continue
        o.hide_render = False
        zt = z1 + (i / n) ** 1.5 * 2.4 * .8
        a = i * 2.4
        zz = z0 + 2.4 * math.sin(i * 1.7) - 4.9 * t * t
        land = max(0, zt - zz)
        m_ = min(1, t / .35)
        xr = (.72 + .22 * math.sin(a))
        o.location = (sd * (1.25 * (1 - m_) + xr * m_), y * (1 - m_) + (.45 + .35 * math.sin(a * 1.3)) * m_, max(zz, zt))
        tt = t if land == 0 else 1.2
        o.rotation_euler = (sp * tt, sp * .7 * tt, i)
        o.scale = (r, r * .8, r * .7)


# ---- 割れ目 ----
black = flat("crack", (.004, .003, .003), 1.0)
CRK = []
for k in range(26):
    rg = random.Random(100 + k)
    sd = -1 if k % 2 else 1
    x, z = sd * rg.uniform(1.25, 1.5), -33.5 + 14.5 * k / 26 - 6
    dx, dz, pts = sd * rg.uniform(.10, .17), rg.uniform(-.10, .10), []
    n = rg.randint(22, 44)
    for i in range(n):
        pts.append((x, z, .055 * (1 - i / n) * rg.uniform(.55, 1.3)))
        x += dx * rg.uniform(.4, 1.5)
        z += dz + rg.uniform(-.13, .13)
    v = []
    for x, z, w in pts:
        v += [(x, fy(x, z) - .03, z + w), (x, fy(x, z) - .03, z - w)]
    f = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n - 1)]
    o = mesh("crk", v, f, black, False)
    o.visible_shadow = False
    CRK.append((o, np.array(v), rg.random()))


def cracks(s, dur):
    for o, v, q in CRK:
        o.hide_render = False
        n = len(v) // 2
        i = int(n * ease((s - q * dur * .4) / (dur * .5)))
        w = v.copy()
        w[2 * i:] = w[max(0, 2 * i - 1)]
        o.data.vertices.foreach_set("co", w.ravel())
        o.data.update()


# ---- 泥水 ----
mudm = flat("mudm", (.17, .095, .045), .22)
MUD = empty("mud")
_v, _f = [], []
for z_ in np.linspace(0, -26, 40):
    for a in np.linspace(0, math.pi, 25):
        _v.append((1.32 * math.cos(a), .40 + 1.0 * math.sin(a), z_))
for j in range(39):
    _f += [(j * 25 + i, j * 25 + i + 1, (j + 1) * 25 + i + 1, (j + 1) * 25 + i) for i in range(24)]
    _f.append((j * 25 + 24, j * 25, (j + 1) * 25, (j + 1) * 25 + 24))
_f.append(tuple(range(25)))
mesh("mudb", _v, _f, mudm, False).parent = MUD
BUB = [(cyl((0, 0, 0), 1, .5, mudm, 16, .3, MUD), random.uniform(-.95, .95), random.random(), random.uniform(.03, .09)) for _ in range(46)]


def mud(top, s):
    show(MUD, True)
    MUD.location = (0, 0, top)
    for o, x, q, r in BUB:
        v = (q + s * .55) % 1
        o.location, o.scale = (x + .05 * math.sin(s * 5 + q * 9), .38, -9 * (1 - v)), (r, r * .5, r)


# ---- 押す矢 ----
red, blue = flat("red", (.85, .05, .02), .35, 0, .5), flat("blue", (.95, .62, .16), .35, 0, .35)


def arrow(ln, r, mat):
    """+x を向く矢。先が原点。"""
    e = empty("arrow")
    for x, h, r1, r2 in ((-r * 1.5, r * 3, r * 2.1, .01), (-(ln + r * 3) / 2, ln - r * 3, r, None)):
        cyl((x, 0, 0), r1, h, mat, 32, r2, e).rotation_euler = (0, math.pi / 2, 0)
    return e


ARW = [(arrow(3.3, .30, red), arrow(1.1, .16, blue), sd, z_) for sd in (-1, 1) for z_ in (-2.4, 0, 2.4)]

# ---- 上から見た穴(まる → だ円) ----
TV = empty("tv", None, (0, -70, 60))
NA, RG_ = 144, [1.0, 1.04, 1.12, 1.3, 1.6, 2.1, 3.0, 4.6, 7.5, 12.0]
tv_v = np.zeros(((len(RG_) + 24) * NA, 3))
_f = [(j * NA + i, j * NA + (i + 1) % NA, (j + 1) * NA + (i + 1) % NA, (j + 1) * NA + i) for j in range(len(RG_) + 23) for i in range(NA)]


def tvset(e):
    a = np.arange(NA) * 2 * math.pi / NA
    out_ = 1 + e * (.62 * np.abs(np.cos(a)) ** 5 * (1 + .16 * np.sin(a * 23) + .1 * np.sin(a * 41 + 1)))
    for j in range(24):                                          # 穴の壁(下から上)
        z = -9 * (1 - j / 23) ** 1.6
        rr = 1.3 * out_ * (1 + .03 * np.sin(a * 9 + z * 3) + .02 * np.sin(a * 17 - z * 5))
        tv_v[j * NA:(j + 1) * NA] = np.stack([rr * np.cos(a), rr * np.sin(a), np.full(NA, z)], 1)
    for j, g in enumerate(RG_):
        rr = 1.3 * (g + (out_ - 1) * max(0, 1 - (g - 1) / .9))
        tv_v[(24 + j) * NA:(25 + j) * NA] = np.stack([rr * np.cos(a), rr * np.sin(a), .10 * np.sin(a * 7 + g * 5) * min(1, g - 1) + .05 * np.sin(a * 19 + g * 11) * min(1, g - 1)], 1)
    return tv_v


TVM = mesh("tvm", tvset(0), _f, pbr("cliff_side", .22, (.60, .70, .80), 1.0))
TVM.parent = TV
box((0, 0, -9.4), (6, 6, .3), flat("deep", (.01, .008, .007), 1), 0).parent = TV
tvp = empty("tvp", TV)
cyl((0, 0, -3.6), .40, 9, alu, 48, None, tvp)
cyl((0, 0, .2), .54, .9, steel, 48, None, tvp)
for k in range(6):
    box((.5 * math.cos(k * math.pi / 3), .5 * math.sin(k * math.pi / 3), .2), (.12, .12, .7), jst, .02).parent = tvp

# ---- 横へ枝分かれした穴 ----
ZJ, XB = -17.0, 5.2


def bx(z):
    return XB * ease((ZJ - z) / 15)


_xs = np.concatenate([np.linspace(-34, -3, 60), np.linspace(-2.9, 8, 200), np.linspace(8.2, 34, 60)])
_zs = np.concatenate([np.linspace(0, -50, 400), np.linspace(-50.4, -62, 30)])
Y0, Y1 = np.zeros((len(_zs), len(_xs))), np.zeros((len(_zs), len(_xs)))
for j, z in enumerate(_zs):
    z = float(z)
    nr = R * (1 + .10 * fb(0, 7, z, .8, 3))
    slope = math.hypot(1, (bx(z - .1) - bx(z + .1)) / .2)
    for i, x in enumerate(_xs):
        x = float(x)
        b0 = fy(x, z)

        def dig(cx, rr, on):
            q = abs(x - cx)
            y = b0 * min(1, abs(q - rr) / .5 + .25)
            return y + math.sqrt(rr * rr - q * q) * 1.15 if on and q < rr else y

        Y0[j, i] = dig(0, nr, z > DEEP)
        Y1[j, i] = max(Y0[j, i], dig(bx(z), nr * slope * .95, ZJ > z > DEEP)) if ZJ > z else Y0[j, i]
_g, _f = grid(len(_xs), len(_zs), lambda i, j: (float(_xs[i]), 0, float(_zs[j])))
F2 = mesh("face2", _g, [q[::-1] for q in _f], FACE.data.materials[0])
F2V = np.array(_g)
cu = bpy.data.curves.new("bp", "CURVE")
cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", .36, 8, True
sp = cu.splines.new("POLY")
_pz = np.linspace(1, DEEP + 2.6, 160)
sp.points.add(159)
for q, z in zip(sp.points, _pz):
    q.co = (bx(z), cy, z, 1)
cu.materials.append(alu)
sp.use_smooth = True
BP = bpy.data.objects.new("bp", cu)
sc.collection.objects.link(BP)
cu.bevel_factor_mapping_end = "SPLINE"
_len = np.concatenate([[0], np.cumsum(np.hypot(np.diff(_pz), np.diff([bx(z) for z in _pz])))])
BJ = [cyl((0, 0, 0), .50, .8, steel, 40) for _ in range(11)]


def side(tip, s):
    """横の穴を、刃が tip の深さまで掘った形。"""
    FACE.hide_render, F2.hide_render, BP.hide_render = True, False, False
    F2V[:, 1] = np.where(_zs[:, None] > tip, Y1, Y0).ravel()
    F2.data.vertices.foreach_set("co", F2V.ravel())
    F2.data.update()
    zt = max(tip + 2.4, float(_pz[-1]))
    cu.bevel_factor_end = float(np.interp(-zt, -_pz, _len) / _len[-1])
    sl = (bx(tip + .1 + 1) - bx(tip - .1 + 1)) / -.2
    for i, o in enumerate(BJ):
        z = -2.5 - 4.2 * i
        o.hide_render = z < zt + .6
        o.location, o.rotation_euler = (bx(z), cy, z), (0, -math.atan((bx(z - .1) - bx(z + .1)) / .2), 0)
    show(BIT, True)
    BIT.location, BIT.rotation_euler, BIT.scale = (bx(tip), cy, tip), (0, -math.atan(sl), 0), (.92,) * 3
    spin(s)


def spin(s):
    ro.rotation_euler = (0, 0, 1.9 * s)
    for ax_ in AX:
        ax_.rotation_euler = (0, 0, -s * 10.5)


def chips(s, x, zb):
    for o, an, r0, per, ph in CHIP:
        v = (s / per + ph) % 1
        o.hide_render = False
        o.location = (x + r0 * math.cos(an) * (.7 + .5 * v), cy + r0 * .75 * math.sin(an) * (.7 + .6 * v), zb + .05 + 4.4 * v)
        o.rotation_euler, o.scale = (v * 9, v * 7, an), (min(1, (1 - v) * 5, v * 9),) * 3


# ---- ゴムの輪 ----
PRB = empty("probe")
cyl((0, 0, 0), .55, 9, alu, 64, None, PRB)
for z_ in (-1.5, 0, 1.5):
    for q in (-.32, .32):
        cyl((0, 0, z_ + q), .74, .16, steel, 64, None, PRB)
rub = flat("rubber", (.012, .012, .013), .42)
RING = []
for z_ in (-1.5, 0, 1.5):
    v, f = [], []
    for i in range(120):
        for j in range(24):
            a, b = 2 * math.pi * i / 120, 2 * math.pi * j / 24
            v.append(((.68 + .20 * math.cos(b)) * math.cos(a), (.68 + .20 * math.cos(b)) * math.sin(a), z_ + .22 * math.sin(b)))
            f.append((i * 24 + j, ((i + 1) % 120) * 24 + j, ((i + 1) % 120) * 24 + (j + 1) % 24, i * 24 + (j + 1) % 24))
    o = mesh("ring", v, f, rub)
    o.parent = PRB
    RING.append((o, np.array(v), z_))


def melt(e):
    for n_, (o, v, z_) in enumerate(RING):
        w = v.copy()
        a = np.arctan2(v[:, 1], v[:, 0])
        low = np.clip((z_ + .05 - v[:, 2]) / .27, 0, 1)
        drip = np.clip(np.sin(a * 6 + n_ * 2) + .6 * np.sin(a * 11 + n_), 0, 1.5)
        w[:, 2] -= e * (.10 + low * (.16 + .42 * drip))
        k_ = 1 + e * (.24 - .12 * low)
        w[:, 0] *= k_
        w[:, 1] *= k_
        o.data.vertices.foreach_set("co", w.ravel())
        o.data.update()


# ---- ふた ----
LID = empty("lid")
lm = pbr("rusty_metal_02", .8, (.7, .66, .62), .4, .7)
cyl((0, 0, .2), 1.75, .4, lm, 64, None, LID)
cyl((0, 0, .75), .75, .9, lm, 48, None, LID)
cyl((0, 0, 1.25), 1.0, .2, lm, 48, None, LID)
for k in range(12):
    cyl((1.45 * math.cos(k * math.pi / 6), 1.45 * math.sin(k * math.pi / 6), .48), .12, .22, steel, 6, None, LID)

HIDE = IR + AL + RACK + [TOP, LOW, neck, BIT, ATOP, ALOW, aneck, MUD, TV, PRB, LID] + [a for w in ARW for a in w[:2]]
SINGLE = [w[0] for w in SPK + CHIP + RUB + CRK] + [F2, BP] + BJ
SUN0, SUNC = tuple(sun.rotation_euler), tuple(sun.data.color)


def tear(s, cut, z0, parts=None):
    ATOP, ALOW, aneck = parts or PARTS
    q = max(0, s - cut)
    sh = .05 * math.sin(s * 71) * math.exp(-q * 5) if q else .03 * math.sin(s * 47) * min(1, s / cut)
    show(ATOP, True)
    show(ALOW, True)
    if not q:
        st = (s / cut) ** 2.2
        show(aneck, True)
        aneck.location, aneck.scale = (sh, cy, z0 - .28 * st), (1 - .3 * st, 1 - .3 * st, 1 + .22 * st)
        ATOP.location, ALOW.location, ALOW.rotation_euler = (sh, cy, z0 + 1.05), (sh, cy, z0 - 1.2 - .55 * st), (0, 0, 0)
    else:
        ATOP.location = (sh * 3, cy, z0 + .55 + .9 * math.exp(-q * 3) * abs(math.cos(q * 13)) + 2.2 * ease(q * 1.4))
        ALOW.location, ALOW.rotation_euler = (.1 * min(1, q * 2), cy - .05, z0 - 1.0 - 9 * q * q), (.015 * min(1, q * 3), .02 * min(1, q * 3), .25 * q)
        for o, an, v, vz, life in SPK:
            if .02 < q < life:
                o.hide_render = False
                o.location = (v * q * math.cos(an), cy - .4 - abs(v * q * math.sin(an)) * .8, z0 - .2 + vz * q - 4.9 * q * q)
                o.rotation_euler = Vector((v * math.cos(an), -abs(v * math.sin(an)) * .8, vz - 9.8 * q)).to_track_quat("Z", "Y").to_euler()
        glow.location, glow.data.energy = (0, -.9, z0 - .2), 500 * math.exp(-q * 7)
    return q


# ---- バレーボール(太さ 21cm の見当) ----
BALL = empty("ball")
bpy.ops.mesh.primitive_uv_sphere_add(segments=256, ring_count=128, radius=1.18)
_b = bpy.context.object
_b.parent = BALL
bpy.ops.object.shade_smooth()
for c in ((.86, .86, .82), (.85, .55, .03), (.03, .09, .38), (.05, .05, .06)):
    _b.data.materials.append(flat("ball" + str(c), c, .5))
for q in _b.data.polygons:                                       # 6 つの面に 3 本ずつの帯。境は黒いつなぎ目
    c = q.center
    ax_ = max(range(3), key=lambda i: abs(c[i]))
    w_, v_ = (c[(ax_ + 1) % 3] / abs(c[ax_]) + 1) * 1.5, abs(c[(ax_ + 2) % 3] / c[ax_])
    q.material_index = 3 if min(w_ % 1, 1 - w_ % 1) < .035 or v_ > .977 else (1, 0, 2)[min(2, int(w_))]


PARTS = (ATOP, ALOW, aneck)
FAR = Vector((0, -150, 190))                                      # 空の中の、別の置き場


# ---- 同じ縮尺の山(47 = 12,262m) ----
def mountain(h, w, p, snow, seed, z0):
    def f(i, j):
        a, q = 2 * math.pi * i / 179, (j / 89) ** 1.0
        x, y = q * math.cos(a), q * math.sin(a)
        n = noise.fractal(Vector((x * 2.6 + seed, y * 2.6, seed)), .9, 2.1, 6)
        rg = 1 - abs(noise.noise(Vector((math.cos(a) * 2.4 + seed, math.sin(a) * 2.4, q * 1.2))))
        z = h * (1 - q) ** p * (1 + .10 * n * min(1, q * 5)) - h * .16 * rg * q * (1 - q) * 2 * (p < 1.3)
        return (max(1.7, 2.2 + w * .62 + x * w), -2.6 + y * w * .15, z0 + max(0, z))
    v, fc = grid(180, 90, f)
    o = mesh("mount", v, fc, flat("mrock", (.13, .16, .22), .9))
    o.data.materials.append(flat("snow", (.86, .89, .95), .7))
    for q in o.data.polygons:
        c = q.center
        q.material_index = int(c[2] - z0 > h * (snow + .10 * noise.noise(Vector((c[0] * .7, c[1] * .7, seed)))) and abs(q.normal[2]) > .10)
    return o


UV = 47 / 12262
EV = mountain(8849 * UV, 15, 1.12, .58, 3.0, DEEP)
FJ = [mountain(3776 * UV, 15, 1.35, .72, 8.0 + k, -(k + 1) * 3776 * UV) for k in range(2)]
yel = flat("yel", (1, .62, .02), .4, 0, .8)
GAP = empty("gap")
_t, _b = -.4, DEEP + 8849 * UV + .3
cyl((11.5, -2.6, (_t + _b) / 2), .28, _t - _b - 2.4, yel, 24, None, GAP)
cyl((11.5, -2.6, _t - .7), .8, 1.4, yel, 32, .01, GAP)
cyl((11.5, -2.6, _b + .7), .01, 1.4, yel, 32, .8, GAP)
GOAL = [box((0, -.9, DEEP - 1.4 - 1.5 * k), (.42, .3, .9), yel, .05) for k in range(7)]
GOAL.append(box((0, -.9, DEEP - 11.7), (7, .3, .45), yel, .05))

# ---- 油のたる ----
blk, wht = flat("drum", (.03, .03, .035), .35, .6), flat("drumr", (.55, .06, .03), .4)
DRUM = []
for x, y, z in ((3.4, 1.5, .95), (5.2, 1.5, .95), (4.3, 1.5, 2.85)):
    e = empty("drum", None, (x, y, z))
    cyl((0, 0, 0), .62, 1.8, blk, 40, None, e)
    for q in (-.88, -.3, .3, .88):
        cyl((0, 0, q), .66, .08, blk, 40, None, e)
    cyl((0, 0, 0), .63, .34, wht, 40, None, e)
    DRUM.append((e, x, z))

# ---- 車 ----
CARS = []
_c = [flat("car" + str(k), c, .25, .2) for k, c in enumerate(((.75, .05, .04), (.85, .85, .87), (.05, .16, .55), (.9, .55, .04), (.12, .13, .15), (.10, .42, .22)))]
_g, _w = flat("carglass", (.02, .03, .05), .08, .3), flat("tyre", (.015, .015, .016), .7)


def carmesh(mt):
    parts = [box((0, 0, .62), (4.2, 1.75, .56), mt, .14), box((-.1, 0, 1.02), (2.5, 1.55, .34), mt, .12)]
    v = [(-1.45, -.74, 1.1), (1.0, -.74, 1.1), (1.0, .74, 1.1), (-1.45, .74, 1.1), (-1.0, -.6, 1.55), (.4, -.6, 1.55), (.4, .6, 1.55), (-1.0, .6, 1.55)]
    parts.append(mesh("cab", v, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], _g, False))
    parts.append(box((-.3, 0, 1.57), (1.36, 1.16, .06), mt, .02))
    for x in (-1.3, 1.3):
        for y in (-.8, .8):
            c = cyl((x, y, .36), .36, .24, _w, 24)
            c.rotation_euler = (math.pi / 2, 0, 0)
            parts.append(c)
    e = empty("carsrc")
    for q in parts:
        q.parent = e
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    V, F, M, mats = [], [], [], []
    for q in parts:
        eo = q.evaluated_get(dg)
        me = eo.to_mesh()
        n0 = len(V)
        V += [tuple(eo.matrix_world @ p.co) for p in me.vertices]
        mt_ = q.data.materials[0]
        if mt_ not in mats:
            mats.append(mt_)
        for f_ in me.polygons:
            F.append([n0 + i for i in f_.vertices])
            M.append(mats.index(mt_))
        eo.to_mesh_clear()
        q.hide_render = True
    o = mesh("car", V, F, mats[0], False)
    for q in mats[1:]:
        o.data.materials.append(q)
    o.data.polygons.foreach_set("material_index", M)
    o.hide_render = True
    return o.data


_cm = [carmesh(c) for c in _c]
for k in range(130):
    o = bpy.data.objects.new("carI", _cm[(k * 7 + k // 6) % 6])
    sc.collection.objects.link(o)
    a, ly = math.radians(k % 6 * 60 + k // 6 * 30), k // 6
    CARS.append((o, a, ly))
ROPE = empty("rope")
cyl(FAR + Vector((0, 0, 4)), .42, 62, alu, 48, None, ROPE)
for k in range(14):
    cyl(FAR + Vector((0, 0, 32 - 4.6 * k)), .56, .8, steel, 40, None, ROPE)
for k in range(22):
    cyl(FAR + Vector((0, 0, 1.15 - 1.75 * k)), 1.15, .10, steel, 40, None, ROPE)


def cars(s, n):
    show(ROPE, True)
    for i, (o, a, ly) in enumerate(CARS[:int(n)]):
        o.hide_render = False
        sw = .05 * math.sin(s * 2 + ly * .3)
        o.location = FAR + Vector((2.55 * math.cos(a + sw), 2.55 * math.sin(a + sw), -1.75 * ly))
        o.rotation_euler, o.scale = (0, .10 * math.sin(s * 3 + i), a + sw), (.66,) * 3


# ---- 地球の断面(半径 10 = 6,371km) ----
EARTH, EC = empty("earth"), FAR + Vector((60, 0, 0))
for r_, y_, m_ in ((10.0, 0, flat("crust", (.23, .15, .10), .9)), (9.937, -.002, flat("mantle", (.62, .13, .03), .8, 0, .25)), (8.0, -.004, flat("mantle2", (.78, .22, .03), .8, 0, .3)),
                   (5.46, -.006, flat("ocore", (.95, .45, .05), .8, 0, .5)), (1.92, -.008, flat("icore", (1, .78, .30), .8, 0, .9))):
    c = cyl(EC + Vector((0, y_, 0)), r_, .02, m_, 1440, None, EARTH)
    c.rotation_euler = (math.pi / 2, 0, 0)
NEED = box(EC + Vector((0, -.0115, 10 - 12.262 / 6371 * 5)), (.0022, .002, 12.262 / 6371 * 10), flat("need", (1, .95, .2), .5, 0, 3), 0)
NEED.parent = EARTH

# ---- 地震の波 ----
QK = []
for k in range(5):
    bpy.ops.mesh.primitive_torus_add(major_segments=160, minor_segments=10, major_radius=1, minor_radius=.022)
    o = bpy.context.object
    o.data.materials.append(flat("wave" + str(k), (1, .16, .03), .5, 0, 1.6))
    o.rotation_euler = (math.pi / 2, 0, 0)
    QK.append(o)
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=.8)
QC = bpy.context.object
QC.data.materials.append(flat("qc", (1, .30, .04), .5, 0, 4))
EXTRA = [EV, GAP, ROPE, EARTH, QC] + FJ + GOAL + QK + [e[0] for e in DRUM] + [c[0] for c in CARS]


def reset():
    for t in TEETH:
        t.scale = (1, 1, 1)
    for o in HIDE + [BALL] + EXTRA:
        show(o, False)
    for o in SINGLE:
        o.hide_render = True
    FACE.hide_render = False
    glow.data.energy, glow.data.color = 0, (1, .42, .12)
    sun.rotation_euler, sun.data.energy = SUN0, 3.6
    BIT.rotation_euler, BIT.scale = (0, 0, 0), (1, 1, 1)


def base(k, u, s, d, at):
    zb, e = DEEP + .10, ease(u)
    if k == 0:                                                   # 空から穴へ飛びこみ、底まで一気に下りる
        string(AL, 0)
        show(BIT, True)
        BIT.location = (0, cy, zb)
        spin(s)
        dz = ease(max(0, u - .18) / .82) ** 1.15
        z = 6 - 48.5 * dz
        look(lerp((20, -30, 20), (3.2, -10.5, 0), ease(u * 1.7))[:2] + (14 * (1 - ease(u * 1.7)) + z + 1.8,), (0, .5, z - 1.2 * dz), 32, 620 * ease(u * 2))
        chips(s, 0, zb)
    elif k == 1:                                                 # 割れ目が走る
        string(AL, 0)
        cracks(s + .15, d)
        z = -27 - 6.5 * u
        look((4.4 - 5.5 * u, -9.6 + 1.2 * e, z + 1.2), (0, .3, z - .3), 32, 520)
    elif k == 2:                                                 # 壁がくずれて、刃の上に落ちる
        for k_, o in enumerate(AL[:4]):
            o.location, o.rotation_euler = (0, cy, zb + 3.4 + PL * (k_ + 1)), (0, 0, s * 1.9)
            show(o, True)
        show(BIT, True)
        BIT.location = (0, cy, zb)
        spin(s)
        rubble(s, zb + 8.5, zb + 2.4, .9, at["壁が"] - .35)
        sh = .06 * math.sin(s * 60) * (s > at["壁が"]) * math.exp(-(s - at["壁が"]) * 2)
        glow.location, glow.data.energy = (0, -.8, zb + .2), 120
        look((-4.4 + 3 * e + sh, -10.6 + 1.6 * e, zb + 5.4 - 1.4 * e + sh), (0, .5, zb + 3.6 - .9 * e), 33, 460)
    elif k == 3:                                                 # 泥水が上がってくる
        string(AL, 0)
        top = -31 + 10.5 * ease(u * 1.05)
        mud(top, s)
        look((3.6 - 3 * u, -9.4, top + 4.0 - 1.2 * u), (0, .5, top - .6), 32, 520)
    elif k == 4:                                                 # 岩の押す力と、泥水の押す力
        string(AL, 0)
        mud(-14, s + 3)
        z = -26
        e1, e2 = ease(s / .5), ease((s - .35) / .4)
        for big_, sm, sd, dz in ARW:
            show(big_, True)
            show(sm, e2 > .02)
            big_.location, big_.rotation_euler = (sd * (1.25 + 4 * (1 - e1) + .10 * math.sin(s * 9)), -.55, z + dz), (0, 0, 0 if sd < 0 else math.pi)
            sm.location, sm.rotation_euler, sm.scale = (sd * (1.0 + .05 * math.sin(s * 9)), -.35, z + dz - .75), (0, 0, math.pi if sd < 0 else 0), (max(.01, e2),) * 3
        look((-2.6 + 3.4 * u, -14.6 + 1.2 * e, z + 2.0 - 1.4 * u), (0, .2, z), 32, 620)
    elif k == 5:                                                 # 上から見る。まる → だ円
        show(TV, True)
        g = ease((s - at["だ円に"] + .1) / .8)
        TVM.data.vertices.foreach_set("co", tvset(g).ravel())
        TVM.data.update()
        tvp.rotation_euler = (0, 0, s * 2.2)
        tvp.location = (.12 * math.sin(s * 2.2), .12 * math.cos(s * 2.2), 0)
        for i, (o, r, sd, y, q, sp_) in enumerate(RUB[:50]):
            t = s - at["だ円に"] - q * .8
            if t > 0:
                o.hide_render = False
                o.location = (sd * (1.75 - .5 * min(1, t * 2)), -70 + (y - .3) * .9, 60 - .1 - 4.9 * t * t)
                o.rotation_euler, o.scale = (sp_ * t * 2, sp_ * t, i), (r * .8,) * 3
        look((-2.2 + 1.6 * u, -70 - 4.6 + 1.4 * e, 60 + 9.8 - 2.0 * e), (0, -70, 59.6), 34, 260)
    elif k == 6:                                                 # 管が動かない
        z0 = MZ - 6
        rubble(9, z0 + 3, z0 - 1.2, 0, 0, 90, 1)
        pull = .16 * max(0, math.sin(s * 9)) ** 2
        for k_, o in enumerate(AL):
            o.location, o.rotation_euler = (.03 * math.sin(s * 50), cy, z0 + 4.2 + PL * (3 - k_) + pull), (0, 0, 0)
            show(o, k_ < 8)
        look((4.6 - 2.6 * u, -9.4 + 1.8 * e, z0 + 2.8 - .8 * u), (0, .5, z0 + .4), 33, 460)
    elif k == 7:                                                 # 引くと、ちぎれる
        z0 = MZ - 2
        rubble(9, z0 + 3, z0 - 6.2, 0, 0, 90, 1)
        q = tear(s, at["ちぎれて"], z0)
        look((-4.2 + 2.2 * u, -8.4 + 1.2 * e, z0 + 1.8 - 1.2 * u), (0, .5, z0 - .2), 34, 420)
    elif k == 8:                                                 # 落ちて、底に残る。長い管を、下から上へ見上げていく
        show(ALOW, True)
        t = min(s, .35)
        drop = 5 * (1 - (t / .35) ** 2)
        ALOW.location, ALOW.rotation_euler = (.05, cy, DEEP + 28.4 + drop), (.006, .01, .3)
        rubble(9, 0, DEEP + .4, 0, 0, 90, 1)
        sh = .10 * math.sin(s * 60) * (s > .35) * math.exp(-(s - .35) * 5)
        z = DEEP + 3.4 + 26 * ease((s - .75) / (d - .85))
        look((-3.8 + 6 * u + sh, -9.8, z + .8 + sh), (0, .5, z), 32, 520)
    elif k in (9, 10):                                           # 横から掘りなおす
        tip = ZJ - .8 - 11 * u if k == 9 else -28.8 + (DEEP + .5 + 28.8) * ease(u * 1.12)
        side(tip, s)
        show(ALOW, True)
        ALOW.location, ALOW.rotation_euler = (.05, cy, DEEP + 28.4 - 4.5), (.006, .01, .3)
        chips(s, bx(tip), tip)
        glow.location, glow.data.energy = (bx(tip), -.8, tip + .2), 120
        if k == 9:
            look((-1.5 + 4.5 * u, -15.5, -19.5 - 4 * u), (1.6 + 1.0 * u, .4, -21 - 4.5 * u), 32, 640)
        else:
            look((bx(tip) + 3.6 - 4.6 * u, -11.5 + 1.5 * e, tip + 3.2), (bx(tip) - .4, .5, tip + 1.0), 32, 560)
    elif k == 11:                                                # 底が熱い
        tip = DEEP + .5
        side(tip, s)
        chips(s, bx(tip), tip)
        h = ease((s - at.get("熱です", 9)) / .8)
        glow.location, glow.data.energy, glow.data.color = (bx(tip), -1.5, tip + .3), 120 + 1300 * h * (1 + .08 * math.sin(s * 17)), (1, .30, .07)
        sun.data.energy = 3.6 - 2.6 * h
        look((bx(tip) - 3.4 + 3.0 * u, -9.0 + 2.0 * e, tip + 3.4 - 1.0 * e), (bx(tip), .5, tip + 1.5), 34, 460 - 330 * h)
    elif k == 12:                                                # ゴムがとける
        show(PRB, True)
        PRB.location = (0, cy - .2, DEEP + 8)
        PRB.rotation_euler = (0, 0, .5 * s)
        melt(ease((s - .25) / (d - .3)))
        glow.location, glow.data.energy, glow.data.color = (1.8, -2.4, DEEP + 5.2), 700, (1, .30, .07)
        sun.data.energy = 1.4
        look((2.2 - 2.8 * u, -6.4 + 1.0 * e, DEEP + 9.2 - .5 * u), (0, .4, DEEP + 7.8), 36, 300)
    elif k == 13:                                                # 日がめぐり、管が何度も上がり下がりする
        c = u * 2.5
        ph = .5 - .5 * math.cos(c * 2 * math.pi)
        string(AL, 38 * ph)
        for k_, o in enumerate(RACK):
            w_ = ease(12.5 * ph - k_)
            if w_ > 0:
                show(o, True)
                o.scale, o.location, o.rotation_euler = (1, 1, 2.2), lerp((0, 1.4, 17), (3.1 + .58 * k_, .8, 10.0), w_), (0, -.06 - .5 * (1 - w_), 0)
        a = c * 2 * math.pi
        sun.rotation_euler = (math.radians(48), math.radians(62) * math.sin(a), math.radians(-38))
        sun.data.energy = 1.2 + 2.6 * (.5 + .5 * math.cos(a))
        look(lerp((12, -22, 4), (15.5, -29, 10), e), lerp((1.8, 1, 2.5), (2.4, 1, 4.6), e), 34, 420)
    else:                                                        # 底から地上へもどり、ふたがしまる
        tt = at["止まったのです"]
        w_ = ease(s / (tt - .1))
        show(LID, True)
        f_ = min(1, max(0, (s - tt + .35) / .35))
        LID.location = (0, cy, .15 + 9 * (1 - f_ * f_))
        sh = .10 * math.sin(s * 60) * (s > tt) * math.exp(-(s - tt) * 6)
        z = -40 * (1 - w_) + 1.0 * w_
        q = max(0, s - tt)
        look((-3.0 + 7 * w_ + sh, -10.5 - 2.5 * w_ - 2.4 * q, z + 2.2 * w_ + .9 * q + sh), (0, .8, z + .4 * w_ + .5 * q), 32, 560 - 200 * w_)


def turn(s, zb, n=5):
    """刃を zb の深さで回す。"""
    string(AL, 0)
    for o in AL:
        show(o, False)
    for k_, o in enumerate(AL[:n]):
        o.location, o.rotation_euler = (0, cy, zb + 3.4 + PL * (k_ + 1)), (0, 0, 0)
        show(o, o.location.z - PL < 1)
    show(BIT, True)
    BIT.location = (0, cy, zb)
    spin(s)


def new(k, u, s, d, at):
    zb, e = DEEP + .10, ease(u)
    if k == "lid":                                               # ふたのアップから、塔の前へ引く
        show(LID, True)
        LID.location = (0, cy, .15)
        look(lerp((1.6, -4.6, 3.0), (-3.4, -12.5, 3.4), e), lerp((0, .6, .6), (0, .8, 1.6), e), 32, 260 + 140 * e)
    elif k == "dive":
        string(AL, 0)
        show(BIT, True)
        BIT.location = (0, cy, zb)
        spin(s)
        z = 1 - 44 * ease(u) ** 1.1
        look((-3.4 + 5 * u, -12.5 + 1.8 * e, z + 1.6), (0, .6, z - .4), 32, 560)
    elif k in ("everest", "gap"):                                # 同じ縮尺で、穴の底からエベレストを立てる
        string(AL, 0)
        show(EV, True)
        if k == "everest":
            w_ = ease((s - at["エベレストを"]) / .9)
            EV.location = (0, 0, -38 * (1 - w_))
            show(EV, w_ > .01)
            look((5.5, -66 + 3 * e, -20), (5.5, 0, -22), 32, 900)
        else:
            show(GAP, s > .12)
            look(lerp((5.5, -60, -18), (6.5, -34, -7), ease(u * 1.5)), lerp((5.5, 0, -20), (6.5, 0, -8.5), ease(u * 1.5)), 32, 900)
    elif k == "goal":                                            # 計画の 15km は、まだずっと下
        turn(s, zb)
        for i, o in enumerate(GOAL):
            show(o, s > at["15キロまで"] + .10 * i)
        look((-2.4 + 2.4 * u, -24.5, -47.2), (0, 0, -47.7), 32, 760)
    elif k == "start":                                           # 塔の下で、最初の管が地面に入っていく
        dn = 9 * ease(u)
        for k_, o in enumerate(AL[:4]):
            o.location, o.rotation_euler = (0, cy, 8.5 - PL * -k_ - dn), (0, 0, 0)
            show(o, True)
        show(BIT, True)
        BIT.location, BIT.scale = (0, cy, 8.5 - PL - 3.2 - dn + .2), (1, 1, 1)
        spin(s)
        look((-8 + 3 * u, -17 + 1.5 * e, 5.6 - 2.4 * e), (0, .8, 4.0 - 3.0 * e), 32, 460)
    elif k == "barrel":                                          # 油のたるは、転がって消える
        string(AL, 0)
        q = max(0, s - at["ありません"] + .1)
        for i, (o, x, z) in enumerate(DRUM):
            show(o, True)
            t = max(0, q - .08 * i)
            o.location, o.rotation_euler = (x + 14 * t * t, 1.5, max(.66, z - 5 * t * t) if t else z), (0, min(math.pi / 2, t * 5) + max(0, t - .3) * 9, 0)
        look((6.5 - 2 * u, -11 + .8 * e, 3.0), (3.0, 1, 1.5), 32, 420)
    elif k in ("go1", "go2", "go3", "slow", "step", "close", "wear"):   # 刃が下へ進む。a から b まで
        a, b = dict(go1=(-6, -10), go2=(-10, -26), go3=(-30, -36), slow=(-27.8, -28.4), step=(-37, -38.6), close=(-31, -31.6), wear=(-32, -34))[k]
        z = a + (b - a) * (u if k != "go2" else ease(u) * .5 + u * .5)
        turn(s, z, 11)
        chips(s, 0, z)
        glow.location, glow.data.energy = (0, -.8, z + .2), 160
        if k == "wear":
            g = ease((s - .3) / (at["すりへって"] + .3))
            for t in TEETH:
                t.scale = (1 - .55 * g, 1 - .55 * g, 1 - .72 * g)
        x_ = dict(go1=3.4, go2=-3.8, go3=3.6, slow=-4.2, step=3.0, close=3.2, wear=-2.2)[k]
        if k in ("close", "wear"):
            look((x_ * (1 - 1.1 * u), -6.2 + 1.0 * e, z + 1.6 - 1.0 * u), (0, .5, z + 1.0), 34, 300)
        else:
            look((x_ * (1 - 1.2 * u), -10.6 + .8 * e, z + 3.4), (0, .5, z + 1.6), 32, 480)
    elif k == "arrive":                                          # 12km をこえる
        z = -38 + (zb + 38) * ease(u * 1.1)
        turn(s, z, 11)
        chips(s, 0, z)
        look((-6 + 7 * u, -19 + 7 * e, z + 4), (0, .5, z + 1.2), 32, 600)
    elif k == "fuji":                                            # 7,263m と、富士山 2 つ
        tip = -7263 * UV
        for k_, o in enumerate(AL):
            o.location, o.rotation_euler = (0, cy, tip + 3.4 + PL * (k_ + 1)), (0, 0, 0)
            show(o, o.location.z < 3)
        show(BIT, True)
        BIT.location = (0, cy, tip)
        spin(s)
        for i, o in enumerate(FJ):
            w_ = ease((s - at["富士山"] - .3 * (1 - i)) / .5)
            o.location = (26 * (1 - w_), 0, 0)
            show(o, w_ > .01)
        look((5.5, -50 + 3 * e, -9), (5.5, 0, -13), 32, 900)
    elif k in ("iron", "ironlong"):                              # 鉄の管を、上から下へ
        string(IR, 0)
        z = -4 - 5 * u if k == "iron" else -9 - 34 * ease(u)
        look((4 - 3 * u if k == "iron" else 1 - 4 * u, -9.5 if k == "iron" else -13, z + 1.2), (0, .5, z), 32, 520)
    elif k == "irontear":
        z0 = MZ - 2
        tear(s, at["ちぎれて"], z0, (TOP, LOW, neck))
        look((-4.2 + 2.2 * u, -8.6 + 1.2 * e, z0 + 1.8 - 1.2 * u), (0, .5, z0 - .2), 34, 420)
    elif k == "swap":                                            # 鉄の管が上がり、アルミの管が下りてくる
        t0 = at["アルミに"]
        a_, b_ = ease(s / t0), ease((s - t0 + .1) / (d - t0))
        zc = -16
        for k_ in range(4):
            for o, z in ((IR[k_], zc - 9 + PL * (k_ + 1) + 20 * a_), (AL[k_], zc - 6 + PL * (k_ + 1) + 18 * (1 - b_))):
                o.location, o.rotation_euler = (0, cy, z), (0, 0, 0)
                show(o, z - PL < 0)
        look((-3.6 + 4 * u, -10.4, zc + 1.4), (0, .5, zc), 32, 480)
    elif k == "hang":                                            # 1 本の長い管が、ぶら下がっている
        string(AL, .4 * math.sin(s * 2))
        z = -40 + 30 * ease(u * 1.05)
        look((2.4 - 4 * u, -12.5, z - 1.5), (0, .5, z + .5), 32, 540)
    elif k in ("cars", "cars2"):                                 # 1 本の管に、車が 130 台
        if k == "cars":
            cars(s, 130 * ease((s + .25) / (at["130台を"] + 1.3)))
            w_ = ease(u * 1.15)
            look(FAR + Vector(lerp((-4, -11, 3.5), (9, -47, -16), w_)), FAR + Vector(lerp((0, 0, .5), (0, 0, -17.5), w_)), 32, 500 + 700 * w_)
        else:
            cars(s, 130)
            look(FAR + Vector((-9 + 6 * u, -17 + 2 * e, -30 + 14 * u)), FAR + Vector((0, 0, -26 + 13 * u)), 32, 700)
    elif k == "rack":
        c = lerp((13, -23, 4), (15.5, -29, 10), e)
        ph = ease(u * 1.02)
        string(AL, 44 * ph)
        for k_, o in enumerate(RACK):
            w_ = ease(12.5 * ph - k_)
            if w_ > 0:
                show(o, True)
                o.scale, o.location, o.rotation_euler = (1, 1, 2.2), lerp((0, 1.4, 17), (3.1 + .58 * k_, .8, 10.0), w_), (0, -.06 - .5 * (1 - w_), 0)
        look(c, lerp((1.8, 1, 2.5), (2.4, 1, 4.6), e), 34, 420)
    elif k == "take":                                            # 1 本ずつ、回してはずす
        string(AL, 2.4)
        for o in AL:
            show(o, True)
        w_ = ease((s - .35) / (d - .4))
        o = RACK[0]
        show(o, True)
        o.scale, o.location, o.rotation_euler = (1.48, 1.48, 1), (4.5 * w_ ** 2, cy - .4 * w_, 3.0 + PL + 1.6 * w_), (0, .25 * w_, -9 * min(s, .5))
        look((-6 + 3 * u, -16 + 1.5 * e, 5.0), (.6, .8, 3.4), 32, 420)
    elif k in ("dusk", "stop", "place2"):
        if k == "dusk":
            string(AL, 0)
            sun.data.energy, sun.data.color = 2.4, (1, .72, .48)
            look(lerp((14, -27, 6), (6, -24, 7), e), (0, 2, 5.6), 32, 420)
        elif k == "stop":                                        # 管を抜いた塔。日が沈む
            sun.data.energy, sun.data.color = 3.0 - 1.9 * e, (1, .80 - .2 * e, .60 - .25 * e)
            look(lerp((-6, -20, 4), (-10, -33, 8), e), (0, 2, 4.6), 32, 420 - 200 * e)
        else:
            show(LID, True)
            LID.location = (0, cy, .15)
            sh = .12 * math.sin(s * 47) * ease((s - at["地震の"]) * 2)
            look((17 - 7 * u + sh, -28 + sh, 7), (sh, 2, 4.4 + sh), 32, 420)
    elif k == "rise":                                            # 空の穴を、ゆっくり下へ
        z = -8 - 14 * u
        look((-3 + 5 * u, -13, z + 1), (0, .5, z), 32, 540)
    elif k == "earth":                                           # 地球の断面から、点のような穴まで一気に寄る
        show(EARTH, True)
        w_ = ease((s - .5) / (d - 1.0))
        D = 40 * (.075 / 40) ** w_
        top = EC + Vector((0, -.01, 10 - .021))
        c = lerp(tuple(EC), tuple(top), 1 - (D - .075) / 40) if w_ > 0 else tuple(EC)
        cam.data.clip_start = max(.005, D * .1)
        look((c[0], c[1] - D, c[2]), c, 32, min(1500, 1.1 * D * D))
    elif k in ("quake", "last"):                                 # 深さ 10km から、波が広がる
        zq = -10000 * UV
        show(LID, True)
        LID.location = (0, cy, .15)
        show(QC, True)
        QC.location = (9, -.9, zq)
        QC.scale = (1 + .15 * math.sin(s * 12),) * 3
        for i, o in enumerate(QK):
            v = (s * .42 + i / 5) % 1
            show(o, k == "quake" and v > .04)
            o.location, o.scale = (9, -1.1, zq), (22 * v,) * 3
        if k == "quake":
            look((5.5, -66 + 4 * e, -20), (5.5, 0, -23), 32, 900)
        else:
            w_ = ease(u * 1.1)
            z = zq - 6 + (6 - zq + 3) * w_
            look((3 - 6 * w_, -19 + 5 * w_, z), (1.5 * (1 - w_), .6, z - .6), 32, 640)
    elif k == "hot":
        tip = DEEP + .5
        base(11, .5 + .5 * u, s + 2, d, {"熱です": 0})
    elif k == "why":                                               # 止まった刃から、カメラが離れて、下の岩を見せる
        turn(0, zb)
        look((2.6 - 2.2 * u, -8.6 - 3.4 * e, zb + 2.2 - 1.2 * e), (0, .5, zb + 1.0 - 2.0 * e), 32, 460)
    elif k == "place":                                           # 塔のまわりを回る
        string(AL, 0)
        look(lerp((-17, -25, 7), (-5, -28, 9), e), (0, 2, 6.6), 32, 420)
    elif k == "down":                                            # 地面の下へ
        string(AL, 0)
        z = 5 - 27 * e
        look((5 - 4 * u, -15, z + 1.5), (0, .5, z - .5), 32, 560)
    elif k == "ball":                                            # バレーボールが、穴にすっぽり入る
        show(TV, True)
        show(tvp, False)
        TVM.data.vertices.foreach_set("co", tvset(0).ravel())
        TVM.data.update()
        show(BALL, True)
        t0 = at["入るくらい"]
        h = 1.9 + .12 * math.sin(s * 3) if s < t0 else max(-1.0, 1.9 - 9 * (s - t0) ** 2)
        BALL.location, BALL.rotation_euler = (0, -70, 60 + h), (.5 + .5 * min(s, t0), .3, .4 * min(s, t0))
        look((-3.0 + 2.0 * u, -70 - 6.2 + 1.4 * e, 60 + 8.6 - .8 * e), (0, -70, 60.3), 34, 300)
    elif k == "bit":                                             # 刃が岩をけずって進む
        z = zb + 3.2 * (1 - u)
        turn(s, z)
        chips(s, 0, z)
        glow.location, glow.data.energy = (0, -.8, z + .2), 160
        look((-3.6 + 4.2 * u, -8.8 + 1.4 * e, z + 3.2 - 1.0 * e), (0, .5, z + 1.5), 33, 460)
    elif k == "add":                                             # 塔の下で、管が上からおりてきて、つながり、いっしょに下がる
        t0 = at.get("上から", .5)
        w_ = ease((s - t0 + .2) / .7)
        dn = PL * ease((s - t0 - .55) / (d - t0 - .6))
        string(AL, 2.4 + 0 - dn)
        for o in AL:
            show(o, True)
        o = RACK[0]
        show(o, True)
        o.scale, o.location, o.rotation_euler = (1.48, 1.48, 1), (0, cy, 3.0 + PL + 8 * (1 - w_) - dn), (0, 0, 0)
        look((7 - 3 * u, -16 + 1.5 * e, 4.6), (0, .8, 2.6 - .8 * e), 32, 420)
    elif k == "push":                                            # まわりの岩が、穴を押す
        string(AL, 0)
        z = -26
        e1 = ease(s / .5)
        for big_, _, sd, dz in ARW:
            show(big_, True)
            big_.location, big_.rotation_euler = (sd * (1.25 + 4 * (1 - e1) + .16 * math.sin(s * 9)), -.55, z + dz), (0, 0, 0 if sd < 0 else math.pi)
        look((3.0 - 3.0 * u, -15.6 + 1.6 * e, z + 1.6), (0, .2, z), 32, 620)
    elif k == "heap":                                            # かけらが、管のまわりにたまっていく
        z0 = MZ - 6
        for k_, o in enumerate(AL):
            o.location, o.rotation_euler = (0, cy, z0 + 4.2 + PL * (3 - k_)), (0, 0, 0)
            show(o, k_ < 8)
        rubble(s, z0 + 5.5, z0 - 1.2, d * .5)
        look((-4.0 + 2.6 * u, -9.6 + .8 * e, z0 + 3.4 - 1.4 * e), (0, .5, z0 + 1.6 - 1.0 * e), 33, 460)
    elif k == "jerk":                                            # 夕方の塔。引いても、管が上がってこない
        pull = .5 * max(0, math.sin(s * 7)) ** 2 * ease(s - .3)
        string(AL, 1.2 + pull)
        for o in AL:
            show(o, True)
        sun.data.energy, sun.data.color = 2.4, (1, .72, .48)
        look((-7 + 3 * u + .04 * math.sin(s * 40) * pull, -15.5 + 1.5 * e, 4.8), (0, .8, 1.6), 32, 420)
    elif k == "fall":                                            # ちぎれた管が底に落ちる
        show(ALOW, True)
        t = min(s, .35)
        ALOW.location, ALOW.rotation_euler = (.05, cy, DEEP + 28.4 + 5 * (1 - (t / .35) ** 2)), (.006, .01, .3)
        rubble(9, 0, DEEP + .4, 0, 0, 90, 1)
        sh = .10 * math.sin(s * 60) * (s > .35) * math.exp(-(s - .35) * 5)
        look((-3.8 + 2 * u + sh, -10.6, DEEP + 4.6 + sh), (0, .5, DEEP + 3.4), 32, 520)
    elif k == "tall":                                            # 長い管を、下から上へ
        show(ALOW, True)
        ALOW.location, ALOW.rotation_euler = (.05, cy, DEEP + 28.4), (.006, .01, .3)
        rubble(9, 0, DEEP + .4, 0, 0, 90, 1)
        z = DEEP + 3.4 + 26 * ease(u * 1.06)
        look((-1.8 + 4 * u, -10.6 - 2 * math.sin(u * math.pi), z + .8), (0, .5, z), 32, 540)
    elif k == "grab":                                            # 上から管を当てて、引っかけようとするが、すべる
        zt = DEEP + 28.4
        show(ALOW, True)
        ALOW.location, ALOW.rotation_euler = (.05, cy, zt), (.006, .01, .3)
        show(ATOP, True)
        hit = abs(math.sin(s * 2.6)) ** .7
        ATOP.location = (.06 * math.sin(s * 31) * (hit < .3), cy, zt + 2.5 + 2.0 * hit)
        look((3.4 - 3.0 * u, -9.2 + 1.0 * e, zt + 2.4), (0, .5, zt + 1.6), 33, 440)
    elif k == "up":                                              # 底から 7km へもどる
        show(ALOW, True)
        ALOW.location, ALOW.rotation_euler = (.05, cy, DEEP + 28.4 - 4.5), (.006, .01, .3)
        z = DEEP + 6 + (ZJ - 1 - DEEP - 6) * ease(u * 1.05)
        look((2.4 - 2 * u, -12, z - .8), (0, .5, z + .4), 32, 540)
    elif k == "both":                                            # くずれる壁と、熱
        turn(s, zb)
        rubble(s, zb + 8.5, zb + 2.4, d * .7, .25)
        h = ease((s - at["熱で"] + .3) / .6)
        glow.location, glow.data.energy, glow.data.color = (0, -1.5, zb + .3), 120 + 1000 * h, (1, .30, .07)
        sun.data.energy = 3.6 - 2.2 * h
        look((4.0 - 3.4 * u, -10.2 + 1.2 * e, zb + 4.6 - 1.2 * e), (0, .5, zb + 3.0 - .4 * e), 33, 460 - 260 * h)
    elif k == "days":                                            # 遠くから。日が何度もめぐり、管だけが上がり下がりする
        c = u * 3
        ph = .5 - .5 * math.cos(c * 2 * math.pi)
        string(AL, 30 * ph)
        a = c * 2 * math.pi
        sun.rotation_euler = (math.radians(50), math.radians(66) * math.sin(a), math.radians(-30))
        sun.data.energy = .9 + 2.9 * (.5 + .5 * math.cos(a))
        look(lerp((-9, -30, 7), (-15, -40, 9), e), lerp((0, 1, 1), (0, 1, -3), e), 32, 460)


ORDER = ["lid", "dive", "place", "ball", "everest", "gap", "goal", "why", "start", "barrel", "down", "bit", "add", "go1", "go2", "fuji", "slow", "iron", "ironlong", "irontear", "swap", "hang", "cars", "close", "wear", "rack", "take", "add", "days", "step", "go3", "arrive", "dusk", "jerk", "push", 1, 2, 7, "fall", "tall", "grab", "up", 9, 10, "bottom", 11, "hot", 12, "cars2", 2, "both", "rack", "add", "days", "stop", 14, "rise", "earth", "place2", "quake", "last"]
assert len(ORDER) == len(SHOTS), (len(ORDER), len(SHOTS))
AKA = {"ちぎれて": "ちぎれました", "止まったのです": "メートル", "壁が": "岩は"}      # 場面の部品が待つ言葉 → この台本の言葉


def pose(k, u, s, d, at):
    reset()
    sun.data.color, cam.data.clip_start = SUNC, .1
    k, at = ORDER[k], dict({a: at[b] for a, b in AKA.items() if b in at}, **at)
    if k == "bottom":                                            # 横の穴が底に着く。熱くなる前
        base(11, u * .5, s, d, {})
    elif isinstance(k, str):
        new(k, u, s, d, at)
    else:
        base(k, .5 * u if k == 11 else u, s, d, at)
