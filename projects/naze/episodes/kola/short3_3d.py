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


def tear(s, cut, z0):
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


def reset():
    for o in HIDE + [BALL]:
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


def turn(s, zb):
    """底で刃を回す。"""
    string(AL, 0)
    for o in AL:
        show(o, False)
    for k_, o in enumerate(AL[:5]):
        o.location, o.rotation_euler = (0, cy, zb + 3.4 + PL * (k_ + 1)), (0, 0, 0)
        show(o, True)
    show(BIT, True)
    BIT.location = (0, cy, zb)
    spin(s)


def new(k, u, s, d, at):
    zb, e = DEEP + .10, ease(u)
    if k == "why":                                               # 止まった刃から、カメラが離れて、下の岩を見せる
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
        t0 = at["上から"]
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
        h = ease((s - at["道具は"]) / .6)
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


ORDER = [0, "why", "place", "down", "ball", "bit", "add", 1, 2, "push", 3, 4, "heap", 6, "jerk", 7, "fall", "tall", "grab", "up", 9, 10, "bottom", 11, 12, "both", 13, "days", 14]


def pose(k, u, s, d, at):
    reset()
    sun.data.color = SUNC
    k = ORDER[k]
    if k == "bottom":                                            # 横の穴が底に着く。熱くなる前
        base(11, u * .5, s, d, {})
    elif isinstance(k, str):
        new(k, u, s, d, at)
    else:
        base(k, .5 + u * .5 if k == 11 else u, s, d, at)
