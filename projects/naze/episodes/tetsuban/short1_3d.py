"""スポット溶接の場面。鉄板 2 枚と銅の棒を、まん中で切った形で見せる(切り口は手前 y=0)。車は名前のない形。"""
kit()
SP = RNG.random((400, 6))
Z = 4.2                                                          # 合わせ目の高さ
paint, paint2, glassb = flat("paint", (.03, .22, .60), .22, .1), flat("paint2", (.55, .04, .03), .25, .1), flat("glassb", (.05, .09, .13), .08)
sheetm, sheet2 = flat("sheet1", (.50, .53, .56), .35, .75), flat("sheet2", (.36, .40, .44), .4, .75)
zincm, nugm, dirtm = flat("zinc", (.45, .72, .95), .25, .3), glowm("nug", (1, .3, .04), 0, .35), flat("dirt", (.80, .74, .35), .5, .4)
OUTC, REDH, WHITEH = (.55, .57, .60), (1, .10, .02), (1, .62, .28)

# ---- 鉄板(切り口が見える 2 枚)と、とけた所 ----
SH = [reg(box((0, 0, 0), (9, 5, .42), m, .03)) for m in (sheetm, sheet2)]
NUG = reg(ball(1, nugm, 5))
ZINC = [reg(box((0, 0, 0), (9, 5, .07), zincm, 0)) for _ in range(2)]


def sheets(gap=0.0, x=0.0, spread=0.0):
    """y=0 を切り口にして、奥へ置く。gap=すきま、spread=横へのずれ。"""
    for i, o in enumerate(SH):
        q = 1 if i else -1
        show(o, True)
        o.location, o.rotation_euler, o.scale = (x + q * spread, 2.5, Z + q * (.21 + gap / 2)), (0, 0, 0), (1, 1, 1)


def nugget(heat, size=1.0, x=0.0):
    """heat 0〜1 で赤 → 白。冷えたら灰色。"""
    show(NUG, size > .02)
    NUG.location, NUG.scale, NUG.rotation_euler = (x, .02, Z), (.78 * size, .12, .30 * size), (0, 0, 0)
    c = lerp(OUTC, REDH, min(1, heat * 3)) if heat < .34 else lerp(REDH, WHITEH, (heat - .34) / .66)
    lit(nugm, 7 * heat, c)
    glow.location, glow.data.energy, glow.data.color = (x, -.9, Z), 140 * heat, (1, .45, .15)


# ---- 銅の棒(先が原点、+z へのびる) ----
P_N = [(0, 0), (.34, 0), (.46, .08), (.82, .62), (.88, 1.0), (.88, 5.2)]
P_F = [(0, 0), (.72, 0), (.80, .10), (.86, .55), (.88, 1.0), (.88, 5.2)]
P_R = [(0, 0), (.20, .02), (.44, .10), (.70, .34), (.86, .80), (.88, 1.2), (.88, 5.2)]
ELE = {k: [reg(empty("e" + k)) for _ in range(2)] for k in "nfrc"}
for k, prof in (("n", P_N), ("f", P_F), ("r", P_R)):
    for e in ELE[k]:
        lathe("el" + k, prof, copper, 56).parent = e
for e in ELE["c"]:                                               # たてに切って、中の水が見える棒
    lathe("elc", P_N + [(.50, 5.2), (.50, 1.15), (0, .85)], copper, 48, 0, PI).parent = e
    lathe("elw", [(0, 1.0), (.42, 1.25), (.42, 5.2), (0, 5.2)], alpha("wat", (.10, .50, 1), .55, .25), 40, 0, PI).parent = e


def poles(gap=0.0, kind="n", x=0.0, tilt=0.0):
    """上と下の棒。gap=鉄板からの離れ。"""
    for i, e in enumerate(ELE[kind]):
        q = 1 if i == 0 else -1
        show(e, True)
        e.location, e.rotation_euler, e.scale = (x, .45, Z + q * (.43 + gap)), (0 if q > 0 else PI, tilt, 0), (1, 1, 1)


SPK, WAT = pool(90, spark), pool(60, flat("watd", (.05, .40, 1), .05, 0, .6))


def current(s, n=30, spread=0.0, r=.075, x=0.0, sp=1.3):
    """上の棒から下の棒へ、電気の粒。spread=鉄板の所での広がり。"""
    for i in range(n):
        t = (i / n + s * sp) % 1
        z = 3.6 - 7.2 * t
        w_ = .55 if abs(z) > 1 else .16 + spread + (.39 - spread) * abs(z)
        a = SP[i, 0] * 2 - 1
        put(SPK[i], (x + a * w_, -.62 if abs(z) > .45 else -.16, Z + z), r)


# ---- 車(板の集まり) ----
CAR = reg(empty("car"))
PARTS = []                                                       # (物, もとの場所, ばらけたときの場所)


def part(c, s, m, ex, bev=.10, rot=(0, 0, 0)):
    o = box((0, 0, 0), s, m, bev)
    o.parent, o.rotation_euler = CAR, rot
    PARTS.append((o, Vector(c), Vector(ex)))


part((0, 0, 1.0), (8.6, 3.5, .25), sheet2, (0, 0, -.9))
for q in (-1, 1):
    part((-2.9, q * 1.8, 1.7), (2.4, .16, 1.3), paint, (-1.3, q * 2.0, 0))
    part((-.85, q * 1.8, 1.7), (1.6, .16, 1.3), paint, (-.4, q * 2.6, .3))
    part((.85, q * 1.8, 1.7), (1.7, .16, 1.3), paint, (.4, q * 2.6, .3))
    part((3.0, q * 1.8, 1.7), (2.4, .16, 1.3), paint, (1.3, q * 2.0, 0))
    part((-.85, q * 1.55, 2.85), (1.5, .10, .95), glassb, (-.4, q * 2.0, 1.5), .04, (q * .22, 0, 0))
    part((.90, q * 1.55, 2.85), (1.6, .10, .95), glassb, (.4, q * 2.0, 1.5), .04, (q * .22, 0, 0))
part((-3.0, 0, 2.38), (2.5, 3.5, .16), paint, (-1.7, 0, 1.9), .06, (0, -.06, 0))
part((3.4, 0, 2.38), (1.7, 3.5, .16), paint, (1.7, 0, 1.9), .06)
part((0, 0, 3.38), (3.3, 2.9, .16), paint, (0, 0, 3.0), .07)
part((-1.85, 0, 2.86), (.12, 2.9, 1.2), glassb, (-1.2, 0, 2.6), .04, (0, .62, 0))
part((2.05, 0, 2.86), (.12, 2.9, 1.2), glassb, (1.2, 0, 2.6), .04, (0, -.55, 0))
part((-4.25, 0, 1.55), (.22, 3.5, .95), paint, (-2.6, 0, 0))
part((4.3, 0, 1.55), (.22, 3.5, .95), paint, (2.6, 0, 0))
WH = [cyl((x, y, .85), .82, .5, blackm, 40, None, CAR) for x in (-2.75, 2.75) for y in (-1.75, 1.75)]
for o in WH:
    o.rotation_euler = (PI / 2, 0, 0)
    cyl((0, 0, 0), .45, .54, alu, 32, None, o)
_edge = [((x, -1.92, z), (0, -1, 0)) for x in np.linspace(-4.0, 4.1, 28) for z in (1.12, 2.28)] + [((x, -1.92, z), (0, -1, 0)) for x in (-1.68, 0, 1.72) for z in np.linspace(1.2, 2.2, 7)]
_edge += [((x, y, 3.50), (0, 0, 1)) for x in np.linspace(-1.5, 1.5, 12) for y in (-1.35, 1.35)] + [((x, -1.6, 2.50), (0, 0, 1)) for x in list(np.linspace(-4.1, -1.9, 9)) + list(np.linspace(2.7, 4.1, 6))]
DOTM = glowm("dotm", (1, .55, .06), 5)
DOTS = pool(len(_edge), DOTM, 2, False)


def car(p, yaw, k=1.0, ex=0.0, wheels=True, dots=0.0, r=.07, see=None):
    show(CAR, True)
    CAR.location, CAR.rotation_euler, CAR.scale = p, (0, 0, yaw), (k, k, k)
    for i, (o, h, e) in enumerate(PARTS):
        g = ease(ex * 1.4 - .4 * SP[i, 0]) if 0 < ex < 1 else ex
        o.location = h + e * g
    for o in WH:
        show(o, wheels)
    if dots:
        bpy.context.view_layer.update()
        for i, (q, _n) in enumerate(_edge):
            put(DOTS[i], CAR.matrix_world @ Vector(q), r * k * ease(dots * 1.6 - .6 * SP[i, 1]))


# ---- 小物 ----
DRY = reg(empty("dryer"))
cyl((0, 0, 0), 1.0, 2.6, paint2, 56, None, DRY).rotation_euler = (0, PI / 2, 0)
cyl((-1.75, 0, 0), .72, 1.0, blackm, 56, 1.0, DRY).rotation_euler = (0, PI / 2, 0)
cyl((.55, 0, -1.7), .42, 2.4, paint2, 40, None, DRY).rotation_euler = (0, -.16, 0)
ball(1.0, paint2, 4, DRY, (1.3, 0, 0), (.55, 1, 1))
PAWN = [reg(lathe("pawn", [(0, 0), (.62, 0), (.62, .16), (.40, .34), (.26, .95), (.30, 1.25), (0, 1.35)], m, 40)) for m in [paint, paint2, zincm, dirtm] * 2]
for o in PAWN:
    ball(.36, o.data.materials[0], 3, o, (0, 0, 1.55))
SCREW = [reg(empty("scr")) for _ in range(4)]
for e in SCREW:
    cyl((0, 0, .18), .42, .36, steel, 6, None, e)
    cyl((0, 0, -.6), .20, 1.3, steel, 24, None, e)
    tube("thr", [(.215 * math.cos(a), .215 * math.sin(a), -1.2 + .017 * a) for a in np.linspace(0, 2 * PI * 9, 150)], .03, alu, 1).parent = e
HOLE = [reg(cyl((0, 0, 0), .24, .9, blackm, 28)) for _ in range(4)]
BAR2 = [reg(box((0, 0, 0), (1.5, 1.5, 1), m, .05)) for m in (flat("b1", (.25, .30, .34), .5), flat("b2", (1, .42, .05), .4, 0, .5))]
GOLD_ = [reg(o) for o in [ball(.5, flat("goldm", (1, .60, .10), .22, 1.0), 3) for _ in range(9)]]
for i, o in enumerate(GOLD_):                                    # 金の粒。でこぼこに
    o.data.vertices.foreach_set("co", np.array([v.co * (1 + .35 * noise.noise(v.co * 3 + Vector((i * 5, 0, 0)))) for v in o.data.vertices], float).ravel())
# 合わせ目の大写し: でこぼこの面が向かい合う


def _prof(x, k):
    return .34 * noise.noise(Vector((x * 1.3, k * 7.0, 0))) + .20 * noise.noise(Vector((x * 3.1, k * 3.0, 4))) + .05 * noise.noise(Vector((x * 8, k, 9)))


_xs = np.linspace(-5.5, 5.5, 260)
_lo, _up = np.array([_prof(x, 1) for x in _xs]), np.array([_prof(x, 2) for x in _xs])
_up = np.maximum(_up + np.quantile(_lo - _up, .82), _lo)            # 高い所だけがふれて、少しつぶれる
_on = [i for i in range(260) if _up[i] - _lo[i] < 1e-6]
TOUCH = [i for i in _on if i - 1 not in _on or (i % 7 == 0)]


def _slab(name, e, sgn, m):
    v = [(x, y, z) for y in (0, 4) for x, z in zip(_xs, e)] + [(x, y, sgn * 2.6) for y in (0, 4) for x in _xs]
    n = len(_xs)
    f = [(i, i + 1, n * 2 + i + 1, n * 2 + i) for i in range(n - 1)] + [(i, n + i, n + i + 1, i + 1) for i in range(n - 1)]
    return reg(mesh(name, v, f, m, False))


ROUGH = [_slab("ro1", _lo, -1, sheetm), _slab("ro2", _up, 1, sheet2)]
HAIR = reg(tube("hair", [(0, 0, k * .3) for k in range(30)], 1, blackm, 5))
FLAKE = pool(16, dirtm, 1)
# ロボットの腕
ROB = reg(empty("rob"))
orange = flat("orange", (1, .30, .02), .4)
cyl((0, 0, .4), 1.2, .8, blackm, 48, None, ROB)
R1 = empty("r1", ROB, (0, 0, .8))
cyl((0, 0, .5), .85, 1.0, orange, 48, None, R1)
R2 = empty("r2", R1, (0, 0, 1.1))
box((0, 0, 1.6), (.8, .8, 3.6), orange, .18).parent = R2
ball(.62, blackm, 3, R2, (0, 0, 3.4))
R3 = empty("r3", R2, (0, 0, 3.4))
box((1.6, 0, 0), (3.4, .66, .66), orange, .16).parent = R3
R4 = empty("r4", R3, (3.4, 0, 0))
ball(.42, blackm, 3, R4)
prisms("gun", [((0, 0, 0), (0, 0, -.5), .16), ((-.1, 0, -.5), (1.6, 0, -.5), .13), ((-.1, 0, -.5), (-.1, 0, -2.3), .13), ((-.1, 0, -2.3), (1.6, 0, -2.3), .13)], steel).parent = R4
for z, a in ((-.95, 0), (-1.85, PI)):
    _o = cyl((1.55, 0, z), .13, .75, copper, 28, None, R4)


def robot(p, yaw, a, b, c=0.0, k=1.0):
    show(ROB, True)
    ROB.location, ROB.scale = p, (k, k, k)
    R1.rotation_euler, R2.rotation_euler, R3.rotation_euler, R4.rotation_euler = (0, 0, yaw), (0, a, 0), (0, b, 0), (0, c, 0)


def before(k, s):
    lit(nugm, 0, OUTC)
    NUG.rotation_euler = (0, 0, 0)


def cut_cam(u, x0=1.4, x1=.5, y=-11.5, z=5.0, q=3.5, pw=330):
    look((x0 + (x1 - x0) * u, y + .8 * u, z), (0, 0, q), 34, pw)


# ================ 場面 ================
@sh("s1a")
def _(u, s, d, at):                                              # 車が走ってきて、止まる
    studio(TEAL, back=6, z=1.42)
    car((-9 * (1 - ease(s / .8)), 2, 1.4), -.45, .82)
    look((1.4 - 1.0 * u, -15.5, 6.6), (0, 0, 2.7), 34, 700)


@sh("s1b")
def _(u, s, d, at):                                              # 2 枚の板が合わさり、一瞬で光ってくっつく
    studio(BLUE)
    t = s - at["一瞬で"]
    sheets(1.6 * (1 - ease(s / 1.2)), 0, 1.0 * (1 - ease(s / 1.2)))
    if t > -.3:
        poles(2.4 * (1 - ease((t + .3) / .25)) + 2.6 * ease((t - .55) / .4))
        nugget(max(0, 1 - abs(t - .22) / .28), min(1, max(0, t / .2)))
    cut_cam(u, 2.4, .8)


@sh("s2a")
def _(u, s, d, at):                                              # 棒と板の中を、電気がかけぬける
    studio(BLUE)
    sheets()
    poles()
    current(s, 34)
    nugget(.9 * ease((s - .5) / .5), ease((s - .4) / .5))
    cut_cam(u, -1.4, -.4, -10.5)


@sh("s3a")
def _(u, s, d, at):                                              # 平らな鉄板が、曲がって部品になる
    studio(GRAY)
    e = ease((s - at["曲げた"] + .7) / .7)
    for i, o in enumerate(SH):
        show(o, True)
        q = 1 if i else -1
        o.scale = (.42, .9, .8)
        o.location, o.rotation_euler = (q * 1.75 * math.cos(1.1 * e), 0, 3.4 + 1.75 * math.sin(1.1 * e)), (0, -q * 1.1 * e, 0)
    look((2.0 - 1.4 * u, -11.6, 7.2), (0, 0, 3.4), 34, 360)


@sh("s3b")
def _(u, s, d, at):                                              # 車が、部品にばらける
    studio(GRAY, back=6)
    car((0, 2, 2.4), -.5 + .35 * u, .72, ease((s - .1) / 1.1), False)
    look((0, -16.5, 7.8), (0, 0, 3.0), 34, 800)


@sh("s4a")
def _(u, s, d, at):
    studio(CREAM)
    sheets(2.2 * (1 - ease((s - .3) / .5)), 0, 1.4 * (1 - ease((s - .3) / .5)))
    look((2.8 - 1.0 * u, -12.0, 6.2), (0, 0, 3.6), 34, 360)


@sh("s4b")
def _(u, s, d, at):                                              # 銅の棒が、上と下から来てはさむ
    studio(CREAM)
    sheets()
    poles(3.0 * (1 - ease((s - .2) / .5)))
    look((1.8 - .8 * u, -12.0, 5.6), (0, 0, 3.6), 34, 360)


@sh("s5a")
def _(u, s, d, at):                                              # 上と下から、矢がおす
    studio(CREAM)
    sheets()
    poles()
    g = .35 * abs(math.sin(s * 7))
    arrow((1.9, -.5, Z + 3.3 - g), (1.9, -.5, Z + 1.0 - g), .17, red)
    arrow((1.9, -.5, Z - 3.1 + g), (1.9, -.5, Z - .9 + g), .17, red)
    look((.8, -11.6 + .8 * u, 5.0), (.2, 0, 3.6), 34, 340)


@sh("s5b")
def _(u, s, d, at):                                              # 8 つのこまが、つぎつぎのる
    studio(GOLD)
    show(SH[1], True)
    SH[1].location, SH[1].scale, SH[1].rotation_euler = (0, 0, 1.9), (.80, .75, .9), (0, 0, 0)
    for i, o in enumerate(PAWN):
        t = (s - .11 * i) / .28
        show(o, t > 0)
        o.location = ((i % 4 - 1.5) * 1.55, .9 - 1.8 * (i // 4), 2.1 + 5 * (1 - ease(t)))
    look((1.6 - 1.2 * u, -13.6, 7.6), (0, 0, 2.6), 34, 460)


@sh("s6a")
def _(u, s, d, at):                                              # 電気が流れ始める
    studio(BLUE)
    sheets()
    poles()
    if s > at["電気を"]:
        current(s, int(36 * ease((s - at["電気を"]) / .3)))
    cut_cam(u, 1.6, 1.0, -11.8)


@sh("s6b")
def _(u, s, d, at):                                              # ぐっと強くなり、中が光る
    studio(BLUE)
    sheets()
    poles()
    g = ease((s - .7) / .3)
    current(s, 60, 0, .07 + .05 * g, 0, 1.6)
    nugget(g, g)
    cut_cam(u, .8, .2, -10.6)


@sh("s7a")
def _(u, s, d, at):                                              # ドライヤー
    studio(TEAL)
    show(DRY, True)
    DRY.location, DRY.rotation_euler, DRY.scale = (.2, 0, 4.6), (0, .12, .5 - .5 * u), (1.15,) * 3
    look((0, -11.8, 5.2), (0, 0, 3.6), 34, 360)


@sh("s7b")
def _(u, s, d, at):                                              # 低い柱と、画面をこえてのびる柱
    studio(TEAL)
    e = ease((s - .15) / .9)
    for o, x, h in ((BAR2[0], -1.6, .06), (BAR2[1], 1.4, .06 + 11 * e)):
        show(o, True)
        o.location, o.scale = (x, 0, 1.0 + h / 2), (1, 1, h)
    show(DRY, True)
    DRY.location, DRY.rotation_euler, DRY.scale = (-1.6, 0, 2.3), (0, .12, .3), (.42,) * 3
    look((0, -13.0, 5.0 + 1.0 * e), (0, 0, 3.6 + 1.2 * e), 34, 430)


@sh("s8a")
def _(u, s, d, at):                                              # 光って、すぐ消える
    studio(BLUE)
    sheets()
    poles()
    t = s - .45
    if 0 < t < .5:
        current(s, 50)
    nugget(max(0, 1 - abs(t - .3) / .3), ease(t / .25))
    cut_cam(u, -1.2, -.2, -11.2)


@sh("s8b")
def _(u, s, d, at):                                              # 時計の針は、半分で止まる
    studio(GOLD)
    watch((0, 0, 4.4), (PI / 2 - .12, 0, 0), min(.5, s), 1.7)
    look((-.8 + .8 * u, -10.9, 4.8), (0, 0, 3.7), 34, 330)


@sh("s8ka")
def _(u, s, d, at):                                              # 穴を 4 つあけて、ねじを 1 本ずつ
    studio(CREAM)
    sheets()
    for i in range(4):
        x = (i - 1.5) * 1.5
        show(HOLE[i], s > .45 + .1 * i)
        HOLE[i].location = (x, .6, Z)
        t = (s - .95 - .27 * i) / .3
        show(SCREW[i], t > 0)
        SCREW[i].location, SCREW[i].rotation_euler, SCREW[i].scale = (x, .6, Z + .45 + 2.4 * (1 - ease(t))), (0, 0, -9 * ease(t)), (1, 1, 1)
    look((1.6 - .8 * u, -11.4, 7.4), (0, 0, 3.4), 34, 350)


@sh("s8kb")
def _(u, s, d, at):                                              # はさんで光る。横へずれて、もう 1 か所
    studio(BLUE)
    sheets()
    a, b = s - .15, s - 1.25
    x = -1.3 + 2.6 * ease((s - .85) / .3)
    t = a if s < .95 else b
    poles(1.2 * (1 - ease(t / .16)) + 1.4 * ease((t - .5) / .18), "n", x)
    nugget(max(0, 1 - abs(t - .3) / .22), min(1, max(0, t / .3)), x)
    look((.8 - 1.2 * u, -11.8, 5.4), (0, 0, 3.6), 34, 340)


@sh("s9a")
def _(u, s, d, at):
    studio(TEAL)
    sheets()
    poles(1.6)
    nugget(.5, 1)
    cut_cam(u, 1.6, .8, -11.6)


@sh("s9b")
def _(u, s, d, at):                                              # 鉄はとけ、銅の棒は、形がそのまま
    studio(TEAL)
    a = ease((s - at["銅の"]) / .5)
    sheets()
    poles(1.8 * a)
    nugget(1 - .3 * a, 1)
    z = Z + 2.2 * a
    look((.8, -9.4 + 1.0 * u, z + .9), (0, 0, z - .8), 34, 230)


@sh("s10a")
def _(u, s, d, at):                                              # 粒が、せまい所でつまる
    studio(BLUE)
    show(BAR2[0], True)
    show(BAR2[1], False)
    for q in (-1, 1):
        bar(copper, (q * 4.2, 0, 4.4), (q * 1.0, 0, 4.4), 1.0)
    bar(sheetm, (-1.05, 0, 4.4), (1.05, 0, 4.4), .30)
    show(BAR2[0], False)
    for i in range(60):
        t = (SP[i, 0] + s * .45) % 1
        x = -4 + 8 * t
        w_ = .8 if abs(x) > 1.1 else .22
        put(SPK[i], (x, -1.05 if abs(x) > 1.1 else -.36, 4.4 + w_ * (SP[i, 1] * 2 - 1)), .08)
    look((.6 - .6 * u, -11.4, 5.4), (0, 0, 3.7), 34, 320)


@sh("s10b")
def _(u, s, d, at):                                              # せまい所が、赤く光る
    studio(BLUE)
    for q in (-1, 1):
        bar(copper, (q * 4.2, 0, 4.4), (q * 1.0, 0, 4.4), 1.0)
    e = ease(s / .5)
    lit(nugm, 6 * e, lerp(OUTC, (1, .28, .05), e))
    bar(nugm, (-1.05, 0, 4.4), (1.05, 0, 4.4), .31)
    glow.location, glow.data.energy = (0, -1.2, 4.6), 160 * e
    look((0, -10.6 + .8 * u, 5.2), (0, 0, 3.8), 34, 300)


@sh("s11a")
def _(u, s, d, at):                                              # 銅の棒の中を、粒がすいすい流れる
    studio(CREAM)
    poles(-.43 + 2.2)
    for i in range(50):
        t = (SP[i, 0] + s * .9) % 1
        put(SPK[i], (.7 * (SP[i, 1] * 2 - 1), -.72, Z + 6.6 - 5 * t if i % 2 else Z - 1.7 - 5 * t), .07)
    look((1.4 - 1.0 * u, -11.0, 7.0), (0, 0, 5.6 - .6 * u), 34, 330)


@sh("s12a")
def _(u, s, d, at):                                              # 棒を切ると、中を水が回っている
    studio(TEAL)
    sheets()
    poles(0, "c")
    for i in range(48):
        t = (SP[i, 0] + s * .7) % 1
        x = .16 if t < .5 else .34 if SP[i, 1] > .5 else -.34
        h = 5.0 - 7.6 * t if t < .5 else 1.2 + 7.6 * (t - .5)
        q = 1 if i % 2 else -1
        put(WAT[i], (x * (1 if t >= .5 else (SP[i, 1] - .5)), .36, Z + q * (.43 + h)), .085)
    look((.9 - .6 * u, -10.4, 6.6), (0, 0, 5.0), 34, 300)


@sh("s13a")
def _(u, s, d, at):                                              # 合わせ目へ、寄っていく
    studio(BLUE)
    sheets()
    poles()
    e = ease(s / 1.2)
    look(lerp((1.4, -11.0, 5.2), (.4, -5.4, 4.6), e), lerp((0, 0, 3.6), (0, 0, 3.9), e), 34, 300 - 210 * e)


@sh("s13b")
def _(u, s, d, at):                                              # 合わせ目が、光の線で示される
    studio(BLUE)
    sheets(.06)
    poles()
    g = ease((s - .2) / .6)
    bar(yel, (-2.6 * g, -.06, Z), (2.6 * g + .01, -.06, Z), .055)
    look((.4 - .4 * u, -5.4, 4.6), (0, 0, 3.9), 34, 90)


def rough(gap=0.0):
    for o, q in zip(ROUGH, (-1, 1)):
        show(o, True)
        o.location = (0, 0, 4.4 + q * gap / 2)


@sh("s14a")
def _(u, s, d, at):                                              # でこぼこの面が、近づく
    studio(TEAL)
    rough(1.3 * (1 - ease((s - .2) / 1.2)))
    look((1.0 - .8 * u, -10.8, 5.0), (0, 0, 3.8), 34, 320)


@sh("s14b")
def _(u, s, d, at):                                              # ふれている所だけに、印がつく
    studio(TEAL)
    rough()
    for k, i in enumerate(TOUCH[:40]):
        put(DOTS[k], (_xs[i], -.10, 4.4 + float(_lo[i])), .17 * ease((s - .15 - .02 * k) / .3))
    look((.2 - .4 * u, -10.0 + .8 * u, 4.9), (0, 0, 3.8), 34, 300)


@sh("s15a")
def _(u, s, d, at):                                              # 電気が、ふれている所に集まる
    studio(BLUE)
    rough()
    T = [float(_xs[i]) for i in TOUCH if abs(_xs[i]) < 3.2] or [0.0]
    for i in range(80):
        t = (SP[i, 0] + s * 1.0) % 1
        x0, x1 = (SP[i, 1] - .5) * 7, T[i % len(T)]
        k = 1 - abs(2 * t - 1)
        put(SPK[i], (x0 + (x1 - x0) * ease(k * 1.2), -.12, 6.9 - 5.0 * t), .075)
    look((0, -9.6, 4.9), (0, 0, 3.8), 34, 280)


@sh("s15b")
def _(u, s, d, at):                                              # 赤 → 白。とけて広がる
    studio(BLUE)
    sheets()
    poles()
    h = .33 * ease(s / .3) + .67 * ease((s - at["白く"]) / .4)
    current(s, 50)
    nugget(h, .25 + .75 * ease(s / 1.3))
    look((.4, -7.2 + .8 * u, 4.9), (0, 0, 3.8), 34, 150)


@sh("s16a")
def _(u, s, d, at):                                              # 外側をなぞる矢
    studio(TEAL)
    sheets()
    poles(1.7)
    nugget(.8, 1)
    for q in (-1, 1):
        arrow((2.4, -.3, Z + q * 1.6), (1.5, -.3, Z + q * .5), .09, blu)
    look((.6, -7.8, 5.0), (.1, 0, 3.8), 34, 190)


@sh("s16b")
def _(u, s, d, at):                                              # 中だけが光っている
    studio(TEAL)
    sheets()
    poles(1.7)
    nugget(.75 + .25 * math.sin(s * 9), 1)
    look((.4 - .4 * u, -6.4 + .6 * u, 4.8), (0, 0, 3.85), 34, 130)


@sh("s17a")
def _(u, s, d, at):                                              # 電気が止まり、白 → 赤 → 灰色
    studio(BLUE)
    sheets()
    poles()
    if s < at["切ると"]:
        current(s, 50)
    nugget(1 - ease((s - at["切ると"]) / .7), 1)
    look((0, -7.4, 4.9), (0, 0, 3.8), 34, 160)


@sh("s17b")
def _(u, s, d, at):                                              # 持ち上げても、2 枚はいっしょ
    studio(TEAL)
    a = .28 * math.sin(s * 5)
    for i, o in enumerate(SH):
        q = 1 if i else -1
        show(o, True)
        o.scale, o.rotation_euler = (.62, .62, 1), (0, a, 0)
        o.location = (q * .21 * math.sin(a), 1.55, Z + .2 + q * .21 * math.cos(a))
    show(NUG, True)
    NUG.location, NUG.scale = (0, .02, Z + .2), (.78, .12, .30)
    look((1.0 - .6 * u, -9.6, 5.6), (0, 0, 3.7), 34, 260)


@sh("s17ka")
def _(u, s, d, at):                                              # 固まった粒が、板からぬけ出して見える
    studio(GOLD)
    e = ease((s - .4) / .8)
    sheets(2.6 * e)
    show(NUG, True)
    NUG.location, NUG.scale, NUG.rotation_euler = (0, -.4 * e, Z), (.78 + .5 * e, .12 + 1.1 * e, .30 + .22 * e), (0, 0, s)
    look((.6, -9.6, 5.8), (0, 0, 3.8), 34, 270)


@sh("s17kb")
def _(u, s, d, at):                                              # 金の粒が、ころころ落ちてくる
    studio(BLUE)
    for i, o in enumerate(GOLD_):
        t = (s - .09 * i) / .4
        show(o, t > 0)
        o.location, o.rotation_euler, o.scale = ((i % 3 - 1) * 1.35 + .3 * (i // 3 % 2), (i // 3 - 1) * 1.2, 2.0 + 6 * (1 - ease(t))), (4 * (1 - ease(t)) + i, i * 2, 0), (1.25,) * 3
    look((.8 - .8 * u, -10.4, 6.8), (0, 0, 1.9), 34, 330)


@sh("s18a")
def _(u, s, d, at):
    studio(TEAL, back=6, z=1.42)
    car((0, 2, 1.4), -.45 + .25 * u, .82)
    look((0, -15.0, 6.6), (0, 0, 2.7), 34, 700)


@sh("s18b")
def _(u, s, d, at):                                              # つなぎ目に、点がびっしりともる
    studio(BLUE, back=6, z=1.42)
    sun.data.energy, SKY.default_value = 1.4, .4
    car((0, 2, 1.4), -.20 + .30 * u, .82, 0, True, .001 + ease(s / 1.7), .085)
    look((0, -14.4 + 1.2 * u, 6.4), (0, 0, 2.7), 34, 330)


@sh("s19a")
def _(u, s, d, at):                                              # 点が多すぎる(近くで)
    studio(BLUE, back=6, z=1.42)
    sun.data.energy, SKY.default_value = 1.4, .4
    car((0, 2, 1.4), .1, 1.0, 0, True, 1, .075)
    look((-3.6 + 4.6 * u, -8.6, 5.2), (-2.6 + 4.6 * u, 0, 2.6), 34, 170)


@sh("s19b")
def _(u, s, d, at):                                              # ロボットの腕が 2 本、つぎつぎうつ
    studio(GRAY, back=8)
    car((.6, 3.4, 1.0), 0, .72, 0, False)
    b = s * 2.4
    j, g = int(b), ease((b % 1) / .45)
    for side in (0, 1):
        A = [(.30, .55), (.62, .28), (.45, .70), (.75, .15)]
        p, q = A[(j + side) % 4], A[(j + side + 1) % 4]
        robot_ = lerp(p, q, g)
        if side == 0:
            robot((-3.3, -.6, 0), .55 + .25 * math.sin(j * 2.1 + g), robot_[0], robot_[1] + .25, -robot_[0] - robot_[1] - .25, .95)
    if (b % 1) > .5:
        bpy.context.view_layer.update()
        c = R4.matrix_world @ Vector((1.55, -.1, -1.4))
        for i in range(26):
            a, r = SP[i, 0] * 2 * PI, 1.4 * ((b % 1) - .5) * 2 * SP[i, 1]
            put(SPK[i], (c.x + r * math.cos(a), c.y - .3, c.z + r * math.sin(a) - r * r * .5), .05 * (1 - (b % 1)) * 2)
        glow.location, glow.data.energy = c + Vector((0, -.6, .2)), 220
    look((2.2 - 1.8 * u, -14.6, 7.2), (-.2, 0, 3.2), 34, 620)


@sh("s20a")
def _(u, s, d, at):                                              # うっても光らない。赤い
    studio(RED if s > at["困ることが"] else TEAL)
    sheets()
    poles(1.2 * abs(math.sin(s * 4)))
    cut_cam(u, 1.4, .4, -11.6)


@sh("s21a")
def _(u, s, d, at):                                              # 続けて、どんどんうつ
    studio(BLUE)
    t = (s * 3.4) % 1
    j = int(s * 3.4)
    x = (j % 4 - 1.5) * 1.3
    sheets()
    poles(1.0 * abs(math.cos(PI * t)), "n", x)
    nugget(max(0, 1 - abs(t - .5) / .3), 1, x)
    look((1.0 - .6 * u, -11.8, 5.6), (0, 0, 3.6), 34, 340)


@sh("s21b")
def _(u, s, d, at):                                              # うったのに、2 枚が離れてしまう
    studio(RED)
    e = ease((s - .55) / .7)
    sheets(1.9 * e)
    poles(2.2 * ease((s - .3) / .5), "f")
    look((1.6 - .8 * u, -11.8, 5.8), (0, 0, 3.6), 34, 340)


@sh("s22a")
def _(u, s, d, at):
    studio(CREAM)
    sheets()
    poles(.8 * abs(math.sin(s * 9)))
    cut_cam(u, 1.6, 1.2, -11.4)


@sh("s22b")
def _(u, s, d, at):                                              # とけた粒の列が、だんだん小さくなり、消える
    studio(CREAM)
    for i in range(9):
        t = ease((s - .10 * i) / .25)
        z = 1 if i < 5 else (1, .8, .55, .25, 0)[i - 4]
        put(GR9[i], ((i % 3 - 1) * 1.7, 0, 6.2 - 1.7 * (i // 3)), (.66 * z * t, .30 * z * t + .001, .52 * z * t))
        show(RIN[i], t > .1)
        RIN[i].location = ((i % 3 - 1) * 1.7, .1, 6.2 - 1.7 * (i // 3))
    look((.6 - .6 * u, -11.0, 5.0), (0, 0, 3.7), 34, 330)


GR9 = pool(9, flat("ng", (1, .38, .05), .35, 0, .8), 4)
RIN = [reg(tube("rin", [(.72 * math.cos(a), 0, .60 * math.sin(a)) for a in np.linspace(0, 2 * PI, 40)], .035, blackm, 2)) for _ in range(9)]


def tips(k0, k1, gap=1.35, s=0.0):
    """新しい棒(左)と、使った棒(右)を下から見くらべる。"""
    for i, k in enumerate((k0, k1)):
        e = ELE[k][i]
        show(e, True)
        e.location, e.rotation_euler, e.scale = ((-1 if i == 0 else 1) * gap, 0, 3.4), (0, 0, 0), (1.15,) * 3


@sh("s23a")
def _(u, s, d, at):
    studio(TEAL)
    e = ELE["n"][0]
    show(e, True)
    e.location, e.rotation_euler, e.scale = (0, 0, 4.4 - .6 * ease(s / .8)), (.5 * ease(s / .8), 0, 0), (1.4,) * 3
    look((.6 - .4 * u, -10.0, 4.6), (0, 0, 4.0), 34, 270)


@sh("s23b")
def _(u, s, d, at):                                              # 丸い先と、平らな先
    studio(TEAL)
    tips("r", "f")
    look((.4 - .4 * u, -8.4 + .8 * u, 3.6), (0, 0, 3.5), 34, 200)


@sh("s23c")
def _(u, s, d, at):                                              # 先の大写しに、髪の毛をならべる
    studio(CREAM)
    e = ELE["f"][0]
    show(e, True)
    e.location, e.rotation_euler, e.scale = (0, 0, 3.6), (0, 0, 0), (3.0,) * 3
    show(HAIR, True)
    HAIR.location, HAIR.rotation_euler, HAIR.scale = (-5.5 + 1.2 * ease(s / .8), -3.0, 3.25), (0, PI / 2 - .08, 0), (.10, .10, 1.2)
    look((.4 - .4 * u, -11.6, 3.9), (0, 0, 3.6), 34, 340)


@sh("s24a")
def _(u, s, d, at):
    studio(TEAL, back=6, z=1.42)
    car((0, 2, 1.4), .35 - .25 * u, .82)
    look((0, -14.4, 6.2), (0, 0, 2.7), 34, 680)


@sh("s24b")
def _(u, s, d, at):                                              # 板の上に、青いうすい層がすべってくる
    studio(TEAL)
    sheets(.9)
    for i, o in enumerate(ZINC):
        q = 1 if i else -1
        show(o, True)
        o.location = (9.5 * (1 - ease((s - .05 - .15 * i) / .7)), 2.49, Z + q * .45 + .25)
    look((1.8 - 1.0 * u, -9.8, 6.4), (0, 0, 3.8), 34, 290)


@sh("s25a")
def _(u, s, d, at):                                              # 青い粒が、棒の先へまざっていく
    studio(CREAM)
    e = ELE["n"][0]
    show(e, True)
    e.location, e.rotation_euler, e.scale = (0, 0, 3.9), (0, 0, 0), (1.8,) * 3
    show(ZINC[0], True)
    ZINC[0].location = (0, 2.49, 3.5)
    for i in range(40):
        t = (SP[i, 0] + s * .9) % 1
        put(WAT[i], ((SP[i, 1] - .5) * (3.2 - 2.0 * t), -.2 - .7 * t, 3.55 + 1.5 * t), .09 * min(1, 4 * (1 - t)))
    look((.4, -8.4 + .5 * u, 4.6), (0, 0, 3.9), 34, 220)


@sh("s25b")
def _(u, s, d, at):                                              # かけらが、先からぽろぽろ落ちる
    studio(CREAM)
    e = ELE["n" if s < 1.0 else "f"][0]
    show(e, True)
    e.location, e.rotation_euler, e.scale = (0, 0, 4.4), (0, 0, 0), (1.8,) * 3
    for i, o in enumerate(FLAKE):
        t = s - .25 - .1 * i
        if t > -.2:
            a = SP[i, 0] * 2 * PI
            put(o, ((.5 + .5 * SP[i, 1]) * math.cos(a), -abs(math.sin(a)) * .7 - .2, max(.4, 4.5 - 6 * max(0, t) ** 2)), (.20, .16, .07))
    look((.4 - .4 * u, -9.0, 4.6), (0, 0, 3.6), 34, 250)


@sh("s26a")
def _(u, s, d, at):
    studio(TEAL)
    sheets()
    poles(1.6 * (1 - ease(s / .6)), "f")
    look((.8, -8.4, 5.0), (0, 0, 3.8), 34, 210)


@sh("s26b")
def _(u, s, d, at):                                              # 電気が広く散って、光らない
    studio(TEAL)
    sheets()
    poles(0, "f")
    current(s, 60, .62, .06)
    nugget(.10, .5)
    look((.6 - .4 * u, -8.0, 4.9), (0, 0, 3.8), 34, 200)


@sh("s27a")
def _(u, s, d, at):                                              # 先の丸い棒と、水の通る棒
    studio(GOLD)
    a, b = ELE["r"][0], ELE["c"][1]
    for e, x, t in ((a, -1.35, s - at["棒の"]), (b, 1.35, s - at["冷やし方を"])):
        show(e, True)
        e.location, e.rotation_euler, e.scale = (x, 0, 3.1 + 5 * (1 - ease((t + .3) / .4))), (0, 0, 0), (1.15,) * 3
    look((.4 - .4 * u, -10.8, 5.0), (0, 0, 4.0), 34, 330)


@sh("s27b")
def _(u, s, d, at):                                              # また、つぎつぎ光る
    studio(BLUE)
    t, j = (s * 2.6) % 1, int(s * 2.6)
    x = (j % 5 - 2) * 1.0
    sheets()
    poles(1.0 * abs(math.cos(PI * t)), "r", x)
    nugget(max(0, 1 - abs(t - .5) / .3), 1, x)
    look((-1.0 + .8 * u, -11.6, 5.4), (0, 0, 3.6), 34, 340)


@sh("s28a")
def _(u, s, d, at):                                              # くっついた 2 枚のまわりを回る
    studio(BLUE)
    sheets()
    show(NUG, True)
    NUG.location, NUG.scale = (0, .02, Z), (.78, .12, .30)
    lit(nugm, .6, (1, .42, .08))
    look((4.0 - 3.6 * u, -9.4, 6.0), (0, 0, 3.8), 34, 270)


@sh("s28b")
def _(u, s, d, at):                                              # 電気が一点に集まって、光る
    studio(BLUE)
    sheets()
    poles()
    current(s, 60, 0, .085)
    g = ease((s - at["電気が"]) / .4)
    nugget(g, .3 + .7 * g)
    look((.4 - .4 * u, -10.4 + 2.6 * u, 5.0), (0, 0, 3.7), 34, 290 - 100 * u)


@sh("s29a")
def _(u, s, d, at):
    studio(TEAL, back=6, z=1.42)
    car((-9 * (1 - ease(s / .9)), 2, 1.4), -.45, .82)
    look((.4, -15.0, 6.6), (0, 0, 2.7), 34, 700)


@sh("s29b")
def _(u, s, d, at):                                              # 夜。車じゅうの点が光って見える
    e = ease((s - .3) / .9)
    studio(BLUE, back=6, z=1.42)
    sun.data.energy, SKY.default_value = 3.6 - 3.1 * e, .75 - .55 * e
    car((0, 2, 1.4), -.45 + .75 * u, .82, 0, True, .001 + ease((s - .5) / 1.3), .10)
    look((0, -15.0 + 1.4 * u, 6.6), (0, 0, 2.7), 34, 700 - 520 * e)
