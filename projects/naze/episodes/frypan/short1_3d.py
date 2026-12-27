"""くっつかないフライパンの場面。台所・ガスのボンベ・釣りざお・表面の大写し(切り口は手前)。穴とくさりの形は想像図。会社の印は出さない。"""
kit()
SP = RNG.random((400, 6))
alum, film, primer = flat("alum", (.66, .68, .70), .32, .8), flat("film", (.035, .04, .05), .22), flat("primer", (.75, .16, .04), .5)
pans, handle, yolk, eggw = flat("pans", (.55, .57, .60), .25, .9), flat("handle", (.05, .05, .055), .5), flat("yolk", (1, .42, .02), .25), flat("eggw", (.93, .92, .88), .3)
bomb, powder, carb, fluo = flat("bomb", (.10, .30, .16), .35, .2), flat("powder", (.92, .92, .90), .95), flat("carb", (.05, .05, .06), .4), flat("fluo", (.16, .75, .30), .25, 0, .15)
acid, meltm = alpha("acid", (.75, .95, .10), .62, .35, .08), glowm("melt", (.035, .04, .05), 0, .2)
oilm, sandm, wood2 = alpha("oilm", (1, .72, .10), .75, .15, .05), flat("sandm", (.80, .66, .42), .8), flat("wood2", (.45, .26, .12), .6)
seam, rodm = flat("seam", (.02, .16, .26), .15), flat("rodm", (.45, .05, .03), .3)
BLACK, HOTC = (.035, .04, .05), (1, .20, .03)

# ---- フライパン(中心が原点、底が z=0) ----
PAN = reg(empty("pan"))
lathe("pout", [(0, 0), (2.35, 0), (2.9, .72), (2.98, .74), (2.95, .80)], pans, 72).parent = PAN
COAT = empty("coat", PAN)
lathe("pin", [(2.95, .80), (2.84, .72), (2.30, .10), (0, .10)], film, 72).parent = COAT
BARE = empty("bare", PAN)
lathe("pin2", [(2.95, .80), (2.84, .72), (2.30, .10), (0, .10)], alum, 72).parent = BARE
_o = box((4.4, 0, .95), (3.2, .62, .34), handle, .14)
_o.parent, _o.rotation_euler = PAN, (0, -.10, 0)


def pan(p, rot=(0, 0, 0), k=1.0, coat=True):
    show(PAN, True)
    PAN.location, PAN.rotation_euler, PAN.scale = p, rot, (k, k, k)
    show(COAT, coat)
    show(BARE, not coat)
    bpy.context.view_layer.update()


EGG = reg(empty("egg"))
_v, _f = grid(49, 9, lambda i, j: ((lambda r, a: (r * math.cos(a) * (1 + .13 * math.sin(3 * a) + .07 * math.sin(5 * a + 1)), r * math.sin(a) * (1 + .13 * math.sin(3 * a) + .07 * math.sin(5 * a + 1)), .16 * (1 - (r / 1.35) ** 4)))(1.35 * j / 8, 2 * PI * i / 48)))
mesh("ew", _v, _f, eggw).parent = EGG
ball(.50, yolk, 4, EGG, (.12, .05, .16), (1, 1, .62))
OIL = pool(26, oilm, 3)


def egg(q, spin=0.0, k=1.0):
    """フライパンの中の (x, y) に置く。"""
    show(EGG, True)
    m = PAN.matrix_world.to_quaternion().to_matrix() @ __import__("mathutils").Matrix.Rotation(spin, 3, "Z")
    EGG.location, EGG.rotation_euler, EGG.scale = PAN.matrix_world @ Vector((q[0], q[1], .12)), m.to_euler(), (k,) * 3


# ---- くさり(炭素)と、つつむつぶ(フッ素) ----
CB, FB = pool(26, carb, 3), pool(52, fluo, 3)


def chain(s, wrap=1.0, z=4.2, n=17, yaw=0.0, x=0.0):
    prev = None
    for i in range(n):
        px = (i - (n - 1) / 2) * .62 + x
        c = Vector((px, .22 * (-1) ** i, z + .18 * math.sin(i * .5 + s * 1.5)))
        put(CB[i], c, .30)
        if prev:
            bar(carb, prev, c, .13)
        prev = c
        for q in (0, 1):
            a = i * .42 + s * .6 + PI * q + yaw
            g = ease(wrap * 1.8 - .8 * SP[i + 30 * q, 0])
            r = .62 + 4.5 * (1 - g)
            put(FB[2 * i + q], c + Vector((0, r * math.cos(a), r * math.sin(a))), .43 * min(1, g * 3))


# ---- ボンベ ----
CYLP = [(0, 0), (1.1, 0), (1.22, .14), (1.22, 4.1), (1.05, 4.75), (.55, 5.15), (.34, 5.3), (.34, 5.7)]
BOM = reg(empty("bom"))
lathe("cyo", CYLP + [(0, 5.7)], bomb, 64).parent = BOM
BOMC = reg(empty("bomc"))
lathe("cyc", CYLP, bomb, 64, 0, PI).parent = BOMC
lathe("cyi", [(0, .12), (1.06, .12), (1.10, .2), (1.10, 4.05), (.95, 4.65), (.45, 5.05), (.22, 5.3), (.22, 5.7)], pans, 64, 0, PI).parent = BOMC
VAL = empty("val")
reg(VAL)
cyl((0, 0, .2), .26, .5, steel, 32, None, VAL)
_o = cyl((.45, 0, .25), .12, .7, steel, 24, None, VAL)
_o.rotation_euler = (0, PI / 2, 0)
WHL = empty("whl", VAL, (0, 0, .62))
tube("wh", [(.48 * math.cos(a), .48 * math.sin(a), 0) for a in np.linspace(0, 2 * PI, 40)], .08, red, 3).parent = WHL
prisms("whs", [((-.46, 0, 0), (.46, 0, 0), .05), ((0, -.46, 0), (0, .46, 0), .05)], red).parent = WHL
POW = reg(mesh("pow", *grid(60, 14, lambda i, j: ((1.06 * j / 13) * math.cos(PI * i / 59), (1.06 * j / 13) * math.sin(PI * i / 59), .15 + 1.5 * (.55 + .45 * (j / 13) ** 2) + .10 * noise.noise(Vector((i * .4, j * .6, 0))))), powder))
POWF = reg(mesh("powf", [(-1.06 + 2.12 * i / 40, 0, z) for z in (.14, 1) for i in range(41)] , [(i, i + 1, 42 + i, 41 + i) for i in range(40)], powder))
POWF.data.vertices.foreach_set("co", np.array([(-1.06 + 2.12 * i / 40, .002, .14) for i in range(41)] + [(-1.06 + 2.12 * i / 40, .002, .15 + 1.5 * (.55 + .45 * abs(-1 + i / 20) ** 2)) for i in range(41)], float).ravel())
GAS, CRUMB = pool(120, flat("gasm", (.55, .85, 1), .3, 0, .4), 2), pool(60, powder, 1)


def cylinder(p, turn=0.0, k=1.0, tilt=0.0):
    show(BOM, True)
    BOM.location, BOM.rotation_euler, BOM.scale = p, (0, tilt, 0), (k,) * 3
    show(VAL, True)
    VAL.location, VAL.rotation_euler, VAL.scale = Vector(p) + Vector((5.7 * k * math.sin(tilt), 0, 5.7 * k * math.cos(tilt))), (0, tilt, 0), (k,) * 3
    WHL.rotation_euler = (0, 0, turn)


def cutcyl(p, k=1.0, pw=1.0):
    show(BOMC, True)
    BOMC.location, BOMC.scale = p, (k,) * 3
    for o in (POW, POWF):
        show(o, pw > .02)
        o.location, o.scale = p, (k, k, k * pw)


FRI = reg(empty("fri"))
box((0, 0, 3.2), (3.4, 2.6, 6.4), flat("frim", (.80, .86, .86), .3), .3).parent = FRI
box((0, -1.36, 4.4), (3.0, .16, 3.4), flat("frid", (.88, .92, .92), .28), .16).parent = FRI
box((0, -1.36, 1.5), (3.0, .16, 2.0), flat("frie", (.88, .92, .92), .28), .16).parent = FRI
box((-1.15, -1.52, 4.0), (.14, .18, 1.3), steel, .05).parent = FRI
BAL = reg(empty("bal"))                                          # てんびん
cyl((0, 0, .15), 1.3, .3, steel, 48, None, BAL)
cyl((0, 0, 2.4), .13, 4.6, steel, 24, None, BAL)
BEAM = empty("beam", BAL, (0, 0, 4.7))
box((0, 0, 0), (5.4, .2, .22), copper, .04).parent = BEAM
DISHB = [empty("db%d" % i, BAL) for i in range(2)]
for e in DISHB:
    lathe("dbl", [(0, 0), (.95, .06), (1.2, .24), (1.24, .24), (.95, 0), (0, -.06)], copper, 48).parent = e
    prisms("dbs", [((1.15 * math.cos(a), 1.15 * math.sin(a), .22), (0, 0, 2.6), .018) for a in (0, 2.1, 4.2)], steel).parent = e
MINI = [reg(empty("mini")) for _ in range(2)]
for e, m in zip(MINI, (bomb, flat("bomb2", (.35, .37, .40), .35, .4))):
    lathe("mc", [(r * .55, z * .33) for r, z in CYLP] + [(0, 1.88)], m, 48).parent = e
BLADE = reg(empty("blade"))
box((0, 0, .45), (7.0, .05, .8), steel, 0).parent = BLADE
prisms("teeth", [((x, 0, .06), (x + .06, 0, -.10), .045) for x in np.linspace(-3.4, 3.4, 50)], steel).parent = BLADE
box((4.1, 0, .55), (1.6, .3, 1.3), wood2, .15).parent = BLADE
SHELF = reg(box((0, 1.0, 0), (9, 2.6, .25), wood2, .05))
SHELF2 = reg(box((0, 1.0, 0), (9, 2.6, .25), wood2, .05))
JAR = reg(empty("jar"))
lathe("jr", [(0, 0), (.95, 0), (1.05, .12), (1.05, 2.1), (.8, 2.4), (.8, 2.7)], alpha("jarm", (.80, .92, 1), .24), 56).parent = JAR
lathe("jp", [(0, .08), (.95, .08), (.98, .16), (.98, 1.45), (0, 1.55)], powder, 56).parent = JAR
cyl((0, 0, 2.8), .88, .3, wood2, 48, None, JAR)

# ---- 釣りざお ----
ROD = [reg(cyl((0, 0, 0), r, 1, rodm if i % 2 == 0 else blackm, 28)) for i, r in enumerate((.20, .15, .105, .065))]
GRIP = reg(cyl((0, 0, 0), .27, 1.7, wood2, 32))
LINE = reg(tube("line", [(0, 0, 0)] * 30, .014, white, 1))
FLO = reg(empty("flo"))
ball(.24, red, 3, FLO, (0, 0, .14))
ball(.24, white, 3, FLO, (0, 0, -.02), (1.01, 1.01, .8))
SEA = reg(mesh("sea", *grid(80, 50, lambda i, j: (-30 + 60 * i / 79, -14 + 50 * j / 49, .08 * math.sin(i * 1.1 + j * .7) + .05 * math.sin(j * 1.7 - i * .4))), seam))


def rod(p, d, ext_, L=2.5):
    """根元 p、向き d。ext_=0〜1 でのびる。先の位置を返す。"""
    p, d = Vector(p), Vector(d).normalized()
    span(GRIP, p - d * 1.5, p + d * .1, 1)
    GRIP.scale = (1, 1, 1)
    q = p
    for i, o in enumerate(ROD):
        a = q if i == 0 else q - d * (L * (1 - ext_) * .96)
        b = a + d * L
        show(o, True)
        o.location, o.scale = (a + b) / 2, (1, 1, L)
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = d.to_track_quat("Z", "Y")
        q = b
    return q


# ---- 表面の大写し(アルミの板と、穴と、膜)。y=0 が切り口 ----
def ext(name, pts, y0, y1, m):
    n = len(pts)
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])) < 0:
        pts = pts[::-1]
    return mesh(name, [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts],
                [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], m, False)


ZS = 3.6                                                         # 表面の高さ
HX = [-3.9, -2.75, -1.45, -.2, 1.05, 2.3, 3.6]                   # 穴の場所
HP = [(.20, 1.10), (.26, .85), (.18, 1.25), (.25, 1.0), (.20, 1.3), (.27, .9), (.20, 1.15)]   # (口の半分, 深さ)


def pit(x, w_, dp, k=1.0, g=0.0):
    """穴の輪郭。口がせまく、奥が広い。k=深さの進み、g=内がわへのすきま。左の口 → 奥 → 右の口。"""
    W = w_ * (1 + 1.1 * k)
    return [(x - w_ + g, 0), (x - w_ * .85 + g, -.22 * k * dp), (x - W + g, -.62 * dp * k), (x - W * .7 + g, -dp * k + g), (x + W * .5 - g, -dp * k * 1.04 + g), (x + W - g, -.66 * dp * k), (x + w_ * .9 - g, -.24 * k * dp), (x + w_ - g, 0)]


def slab(k):
    P = [(-6, 0)]
    for x, (w_, dp) in zip(HX, HP):
        P += pit(x, w_, dp, k) if k > 0 else []
    return ext("slab", P + [(6, 0), (6, -2.6), (-6, -2.6)], 0, 3.2, alum)


SLABS = [reg(slab(k)) for k in (0, .30, .65, 1.0)]
PLUG = [reg(ext("plug", [(px - x, pz) for px, pz in pit(x, w_, dp, 1, .012)], -.012, 3.1, meltm)) for x, (w_, dp) in zip(HX, HP)]
FILM = reg(ext("film", [(-6, 0), (6, 0), (6, .62), (-6, .62)], -.015, 3.2, meltm))
CURL = [reg(mesh("curl", *grid(60, 2, lambda i, j: (0, 0, 0)), film)) for _ in range(2)]
ACID, BB = reg(ext("acidl", [(-6, 0), (6, 0), (6, .9), (-6, .9)], -.02, 3.2, acid)), pool(60, alpha("bb", (1, 1, .9), .5, .3), 2)
ROUGH = []
for q in range(3):                                               # ふきつけで、ざらざらになる面
    r = np.random.default_rng(5)
    hs = [(x, (.0, .22, .42)[q] * r.uniform(-1, .25)) for x in np.linspace(-6, 6, 74)]
    ROUGH.append(reg(ext("rough", hs + [(6, -2.6), (-6, -2.6)], 0, 3.2, alum)))
    if q == 2:
        PRIM = reg(ext("prim", [(x, z - .02) for x, z in hs] + [(x, max(z, -.16) + .24) for x, z in hs[::-1]], -.012, 3.18, primer))
        TOPC = reg(ext("topc", [(x, max(z, -.16) + .22) for x, z in hs] + [(6, .95), (-6, .95)], -.006, 3.16, meltm))
GRIT = pool(150, sandm, 1)
NOZ = reg(empty("noz"))
cyl((0, 0, 1.1), .42, 2.2, steel, 40, None, NOZ)
cyl((0, 0, -.25), .20, .6, blackm, 40, .42, NOZ)


def surf(k=3, z=ZS):
    show(SLABS[k], True)
    SLABS[k].location = (0, 0, z)


def plugs(g, lift=0.0, z=ZS):
    """膜の足。g=奥まで入ったぐあい。"""
    for i, (o, x) in enumerate(zip(PLUG, HX)):
        show(o, g > .02)
        o.location, o.scale = (x, 0, z + lift), (1, 1, max(.01, min(1, g * 1.25 - .25 * SP[i, 0])))


def filmat(z, tilt=0.0, x=0.0, heat=0.0):
    show(FILM, True)
    FILM.location, FILM.rotation_euler = (x, 0, z), (0, tilt, 0)
    lit(meltm, 2.4 * heat, lerp(BLACK, HOTC, heat))


def scam(u, dx=.6, y=-9.6, z=5.4, q=3.0, pw=270):
    look((dx - 2 * dx * u, y, z), (0, 0, q), 34, pw)


def before(k, s):
    COAT.location, COAT.scale, TOPC.scale, PRIM.scale, sun.data.color = (0, 0, 0), (1, 1, 1), (1, 1, 1), (1, 1, 1), (1, .93, .82)
    lit(meltm, 0, BLACK)
    PAN.rotation_mode = "XYZ"
    FILM.rotation_euler = SEA.rotation_euler = (0, 0, 0)


# ================ 場面 ================
@sh("f1a")
def _(u, s, d, at):                                              # かたむけると、卵がすべる
    studio(TEAL)
    a = .30 * math.sin(s * 4.2)
    pan((-.5, 0, 2.4), (.18, a, .5), .95)
    egg((1.0 * math.sin(s * 4.2 - .5), .2 * math.sin(s * 3)), s * 1.2, .85)
    look((.4, -10.6, 8.2), (.1, 0, 2.2), 34, 350)


@sh("f1b")
def _(u, s, d, at):                                              # 黒い膜が、フライパンから浮き上がる
    studio(BLUE)
    e = ease((s - .4) / .9) * (1 - ease((s - at["くっつけたのか"]) / .5))
    pan((-.5, 0, 2.0), (.30, 0, .4 + .1 * u), .95)
    show(BARE, e > .02)
    COAT.location = (0, 0, 2.4 * e)
    look((.4, -11.4, 7.6), (.1, 0, 2.6), 34, 380)


@sh("f2a")
def _(u, s, d, at):                                              # 膜へ寄る
    studio(BLUE)
    pan((-.5, 0, 2.0), (.30, 0, .5), .95)
    e = ease(s / 1.6)
    look(lerp((.4, -10.4, 7.4), (-.3, -3.4, 4.0), e), lerp((.1, 0, 2.2), (-.3, .2, 2.2), e), 34, 350 - 280 * e)


@sh("f3a")
def _(u, s, d, at):                                              # くさりだけ
    studio(TEAL)
    chain(s, 0, 4.2)
    for o in FB:
        show(o, False)
    look((1.2 - .8 * u, -10.4, 5.4), (0, 0, 3.7), 34, 310)


@sh("f3b")
def _(u, s, d, at):                                              # 緑のつぶが飛んできて、びっしりつつむ
    studio(TEAL)
    chain(s + 1, ease(s / 1.5), 4.2)
    look((.4 - 1.0 * u, -10.4 + .8 * u, 5.4), (0, 0, 3.7), 34, 310)


@sh("f4a")
def _(u, s, d, at):                                              # ほかのつぶが来ても、はね返す
    studio(TEAL)
    chain(s + 4, 1, 3.4)
    for i in range(16):
        t = (SP[i, 0] + s * .75) % 1
        x = (SP[i, 1] - .5) * 7
        h = 1.15 + 3.6 * abs(2 * t - 1)
        put(OIL[i], (x + 1.4 * (t - .5), -.5 + SP[i, 2], 3.4 + h), .26)
    look((-.6 + 1.0 * u, -10.8, 5.6), (0, 0, 3.8), 34, 320)


@sh("f4b")
def _(u, s, d, at):                                              # 卵も油も、ふちからすべり落ちる
    studio(CREAM)
    a = .62 * ease(s / .6)
    pan((-.6, 0, 4.0), (.22, 0, 0), .95)
    PAN.rotation_euler = (.12, -a, PI)
    bpy.context.view_layer.update()
    t = s - .55
    x = -1.2 - 3.0 * max(0, t) ** 1.6
    if x > -2.9:
        show(EGG, True)
        EGG.location, EGG.rotation_euler, EGG.scale = PAN.matrix_world @ Vector((x, .1, .14)), PAN.rotation_euler, (.85,) * 3
    else:
        f = t - .7
        p = PAN.matrix_world @ Vector((-3.0, .1, .7))
        show(EGG, True)
        EGG.location, EGG.rotation_euler, EGG.scale = p + Vector((2.0 * f, 0, -4.5 * f * f - .6 * f)), (.12, -a - 1.4 * f, PI), (.85,) * 3
    for i in range(14):
        q = -(SP[i, 0] * 2) - 3.2 * max(0, s - .4 - .5 * SP[i, 1])
        if q > -2.8:
            put(OIL[i], PAN.matrix_world @ Vector((q, (SP[i, 2] - .5) * 2.8, .16)), (.13, .13, .07))
    look((6.6 - .6 * u, -9.6, 8.4), (.5, 0, 2.7), 34, 420)


@sh("f5a")
def _(u, s, d, at):                                              # 昔の冷蔵庫
    studio(CREAM)
    show(FRI, True)
    FRI.location, FRI.rotation_euler = (0, 0, .6), (0, 0, .5 - .3 * u)
    look((0, -13.0 + 1.0 * u, 5.4), (0, 0, 3.4), 34, 420)


@sh("f5b")
def _(u, s, d, at):                                              # ボンベから冷蔵庫へ、ガスが流れる
    studio(CREAM)
    show(FRI, True)
    FRI.location, FRI.rotation_euler = (2.0, 1.5, .6), (0, 0, .3)
    cylinder((-2.0, -.6, .6), s * 2, .8)
    flow(GAS, lambda t: (-1.4 + 3.2 * t, -.4 + 1.4 * t, 5.5 - .8 * t + .5 * math.sin(t * PI)), 40, s, .55, .10)
    look((.6 - .6 * u, -13.6, 6.0), (0, 0, 3.4), 34, 440)


@sh("f6a")
def _(u, s, d, at):                                              # 栓を回す
    studio(TEAL)
    cylinder((0, 0, .4), 7 * ease(s / 1.0))
    look((1.0, -6.4, 7.4), (.1, 0, 5.7), 34, 170)


@sh("f6b")
def _(u, s, d, at):                                              # 何も出ない。赤い
    studio(RED)
    cylinder((0, 0, .4), 7)
    look((1.4 - .8 * u, -12.4, 5.8), (0, 0, 3.7), 34, 400)


@sh("f7a")
def _(u, s, d, at):                                              # てんびんが、つり合う
    studio(GOLD)
    show(BAL, True)
    BAL.location = (0, 0, 1.0)
    a = .20 * math.cos(s * 4.6) * math.exp(-s * 2.4)
    BEAM.rotation_euler = (0, a, 0)
    for q, e, m in zip((-1, 1), DISHB, MINI):
        e.location = (q * 2.6 * math.cos(a), 0, 4.7 - q * 2.6 * math.sin(a) - 2.6)
        show(m, True)
        m.location, m.scale = (q * 2.6 * math.cos(a), 0, 1.0 + 4.7 - q * 2.6 * math.sin(a) - 2.54), (1, 1, 1)
    look((.8 - .8 * u, -12.8, 5.4), (0, 0, 3.6), 34, 420)


@sh("f7b")
def _(u, s, d, at):                                              # ボンベのまわりを、のぞきこむように回る
    studio(BLUE)
    cylinder((0, 0, .8), 7, 1, .10 * math.sin(s * 9) * math.exp(-s))
    a = -.7 + 1.0 * u
    look((11.0 * math.sin(a), -11.0 * math.cos(a), 6.2), (0, 0, 3.6), 34, 370)


@sh("f8a")
def _(u, s, d, at):                                              # のこぎりで切る
    studio(TEAL)
    cylinder((0, 0, .8), 7)
    show(BLADE, True)
    BLADE.location, BLADE.rotation_euler = (1.4 * math.sin(s * 22), -1.0 - .5 * u, 4.4), (PI / 2, 0, 0)
    for i in range(20):
        t = (SP[i, 0] + s * 2) % 1
        put(SPK2[i], (.9 * (SP[i, 1] - .5) + 1.6 * t * (SP[i, 2] - .5), -1.4 - 1.2 * t, 4.4 - 2.6 * t * t), .06 * (1 - t))
    look((1.2, -10.4, 6.8), (0, 0, 4.0), 34, 330)


SPK2 = pool(20, spark, 1)


@sh("f8b")
def _(u, s, d, at):                                              # 半分に開くと、底に白い粉
    studio(TEAL)
    cutcyl((0, 0, 1.4), 1.0)
    show(BOM, False)
    e = ease(s / 1.3)
    look(lerp((.8, -11.6, 6.6), (.2, -6.8, 5.0), e), lerp((0, 0, 3.9), (0, 0, 2.2), e), 34, 370 - 200 * e)


@sh("f9a")
def _(u, s, d, at):                                              # ばらばらのつぶが、つながって、固まる
    studio(BLUE)
    g, h = ease((s - 1.0) / .7), ease((s - 1.6) / .7)
    prev = None
    for i in range(110):
        r, k = i // 11, i % 11
        free = Vector(((SP[i, 0] - .5) * 6.6 + .6 * math.sin(s * 2.4 + i), (SP[i, 1] - .5) * 3, 1.0 + 6.6 * SP[i, 2] + .5 * math.cos(s * 2 + i * 2)))
        row = Vector(((k - 5) * .52, .5 * math.sin(r * 2.4) + .12 * math.sin(k + r), 1.4 + r * (.66 - .28 * h) + .10 * math.sin(k * 1.3 + r)))
        q = free.lerp(row, ease(g * 1.6 - .6 * SP[i, 3]))
        put(GAS[i] if h < .5 else CRUMB2[i], q, .17 + .10 * h)
        if g > .97 and k and r < 10:
            bar(blu if h < .5 else powder, prev, q, .06 + .05 * h)
        prev = q
    look((.8 - 1.0 * u, -11.6, 5.8), (0, 0, 3.4 - .4 * h), 34, 340)


CRUMB2 = pool(110, powder, 2)


@sh("f10a")
def _(u, s, d, at):                                              # 粉に火の色と、薬の液。変わらない
    studio(RED if s < at["薬にも"] else TEAL)
    show(JAR, False)
    show(DISHP, True)
    DISHP.location = (0, 0, 2.2)
    if s < at["薬にも"]:
        glow.location, glow.data.energy = (0, -.6, 2.0), 260
        for i in range(26):
            t = (SP[i, 0] + s * 1.6) % 1
            put(FLM[i], ((SP[i, 1] - .5) * 2.4 * (1 - .5 * t), (SP[i, 2] - .5) * 1.6, 1.0 + 1.5 * t), .30 * (1 - t))
    else:
        for i in range(18):
            t = (SP[i, 0] + s * 1.9) % 1
            put(ACD[i], ((SP[i, 1] - .5) * 1.8, (SP[i, 2] - .5) * 1.2, 6.6 - 3.7 * t), (.10, .10, .16))
    look((.6, -9.8, 5.8), (0, 0, 2.9), 34, 290)


DISHP = reg(empty("dishp"))
lathe("dpl", [(0, 0), (1.2, 0), (1.9, .35), (1.95, .42), (1.85, .42), (1.15, .10), (0, .10)], white, 64).parent = DISHP
_v, _f = grid(49, 9, lambda i, j: (1.35 * j / 8 * math.cos(2 * PI * i / 48), 1.35 * j / 8 * math.sin(2 * PI * i / 48), .14 + .85 * (1 - (j / 8) ** 1.4) + .05 * noise.noise(Vector((i * .7, j * .9, 2)))))
mesh("dpp", _v, _f, powder).parent = DISHP
FLM, ACD = pool(26, flat("flm", (1, .30, .03), .4, 0, 5), 2, False), pool(18, acid, 2)


@sh("f10b")
def _(u, s, d, at):                                              # びんが、棚の奥へ。暗くなる
    e = ease((s - at["しばらく"]) / 1.0)
    studio(BLUE)
    sun.data.energy, SKY.default_value = 3.6 - 3.0 * e, .75 - .52 * e
    for o, z in ((SHELF, 2.0), (SHELF2, 6.4)):
        show(o, True)
        o.location = (0, 0, z)
    show(JAR, True)
    JAR.location, JAR.rotation_euler, JAR.scale = (0, -2.2 + 3.2 * ease((s - .6) / 1.2), 2.13), (0, 0, 0), (1, 1, 1)
    look((.6 - .6 * u, -11.6, 5.2), (0, 0, 3.6), 34, 380 - 330 * e)


@sh("f11a")
def _(u, s, d, at):                                              # 棚のびんに、また光が当たる
    e = ease((s - .5) / .8)
    studio(GOLD)
    sun.data.energy, SKY.default_value = .8 + 2.8 * e, .25 + .5 * e
    show(SHELF, True)
    SHELF.location = (0, 0, 2.0)
    show(JAR, True)
    JAR.location, JAR.rotation_euler, JAR.scale = (0, 1.0 - 1.8 * e, 2.13), (0, 0, .5 * s), (1, 1, 1)
    look((-.6 + .6 * u, -10.6, 5.0), (0, 0, 3.2), 34, 60 + 300 * e)


@sh("f11b")
def _(u, s, d, at):                                              # 海辺で、さおをふる
    show(SEA, True)
    SEA.location = (0, 4, .2)
    a = .9 - .55 * ease((s - .4) / .4) + .12 * math.sin(s * 9) * math.exp(-max(0, s - .8) * 3)
    p = rod((-2.4, 0, 2.2), (math.cos(a) * .9, .5, math.sin(a)), 1, 1.6)
    f = Vector((3.2, 7.5, .35 + .06 * math.sin(s * 4)))
    show(FLO, True)
    FLO.location, FLO.scale = f, (1.4,) * 3
    line(p, f, .9)
    look((-1.0 + .5 * u, -10.4, 4.6), (.5, 3, 3.0), 34, 260)


def line(p, q, sag=.6):
    show(LINE, True)
    for i, o in enumerate(LINE.data.splines[0].points):
        t = i / 29
        o.co = (*(Vector(p).lerp(Vector(q), t) - Vector((0, 0, sag * 4 * t * (1 - t)))), 1)


@sh("f12a")
def _(u, s, d, at):                                              # さおが、するするのびて、ちぢむ
    studio(TEAL)
    e = .5 - .5 * math.cos(s * 4.4)
    rod((-2.2, 0, 1.9), (.52, .1, .85), e, 2.0)
    look((1.0 - .6 * u, -13.6, 5.4), (.1, 0, 4.0), 34, 440)


@sh("f13a")
def _(u, s, d, at):                                              # カウンターに、びんが置かれる
    studio(CREAM)
    show(SHELF, True)
    SHELF.location = (0, -1.0, 2.0)
    show(JAR, True)
    JAR.location, JAR.rotation_euler, JAR.scale = (0, -.4, 2.13 + 3 * (1 - ease(s / .4))), (0, 0, 0), (1, 1, 1)
    look((1.0 - .6 * u, -10.6, 5.2), (0, 0, 3.3), 34, 340)


@sh("f13b")
def _(u, s, d, at):                                              # 粉の上に、いろいろ落ちてもはじかれる
    studio(CREAM)
    show(DISHP, True)
    DISHP.location = (0, 0, 2.0)
    for i, (o, m) in enumerate(zip(TOY, range(4))):
        t = ((s - .28 * i) / 1.5)
        show(o, 0 < t < 1.4)
        q = 1 if i % 2 else -1
        x = q * (.3 + 2.9 * max(0, t - .3))
        z = 6.8 - 14 * t * t if t < .5 else 3.2 + 3.4 * (t - .5) - 7.5 * (t - .5) ** 2
        o.location, o.rotation_euler = (x, -.3 * i + .4, max(.6, z)), (5 * t, 4 * t * q, i)
    look((.8 - .8 * u, -10.8, 5.6), (0, 0, 3.0), 34, 340)


TOY = [reg(box((0, 0, 0), (.8, .8, .8), m, .08)) for m in (red, blu)] + [reg(ball(.45, yel, 3)), reg(cyl((0, 0, 0), .42, .7, wood2, 24))]


@sh("f14a")
def _(u, s, d, at):                                              # びんと、銀色のフライパンがならぶ
    studio(GOLD)
    show(JAR, True)
    JAR.location, JAR.rotation_euler, JAR.scale = (-1.9, .6, 1.4), (0, 0, 0), (.95,) * 3
    pan((1.2 + 5 * (1 - ease((s - .7) / .6)), -.8, 1.4), (.34, 0, -.9), .62, False)
    look((.6 - .6 * u, -11.2, 6.4), (0, 0, 2.4), 34, 360)


@sh("f14b")
def _(u, s, d, at):                                              # 銀のフライパンに、黒い膜がぬられていく
    studio(GOLD)
    pan((-.5, 0, 2.0), (.42, 0, .4 + .2 * u), .95, False)
    e = ease((s - .3) / 1.1)
    show(COAT, e > .03)
    COAT.location, COAT.scale = (0, 0, .025), (max(.03, e), max(.03, e), 1)
    look((.4, -10.8, 7.6), (.1, 0, 2.3), 34, 350)


@sh("f15a")
def _(u, s, d, at):                                              # 平らな面に、膜をのせる
    studio(TEAL)
    surf(0)
    filmat(ZS + 3.0 * (1 - ease(s / .7)))
    scam(u, .8)


@sh("f15b")
def _(u, s, d, at):                                              # するりと、横へはがれる
    studio(RED)
    surf(0)
    e = ease((s - .1) / 1.2)
    filmat(ZS + .02 + 1.6 * e, -.28 * e, 4.6 * e)
    scam(u, .6, -10.2)


@sh("f16a")
def _(u, s, d, at):                                              # 酸がかかり、しゅわしゅわ泡
    studio(CREAM)
    surf(0 if s < 1.9 else 1)
    e = ease((s - at["強い"]) / .6)
    for i in range(14):
        t = (SP[i, 0] + s * 1.6) % 1
        if at["強い"] - .4 < s < at["かけました"] + .5:
            put(ACD[i], ((SP[i, 1] - .5) * 5, .4, ZS + 4.4 - 3.8 * t), (.16, .16, .26))
    show(ACID, e > .02)
    ACID.location, ACID.scale = (0, 0, ZS), (1, 1, max(.02, e))
    bub(s, e)
    scam(u, .8)


def bub(s, e, n=60):
    for i in range(n):
        t = (SP[i, 0] + s * (.7 + .5 * SP[i, 3])) % 1
        put(BB[i], ((SP[i, 1] - .5) * 7, -.05 + .8 * SP[i, 2], ZS + .85 * t), .10 * e * (.5 + SP[i, 4]) * min(1, 6 * t))


@sh("f17a")
def _(u, s, d, at):                                              # 表面へ、ぐっと寄る
    studio(TEAL)
    surf(1)
    show(ACID, True)
    ACID.location, ACID.scale = (0, 0, ZS), (1, 1, 1)
    bub(s, 1)
    e = ease(s / 1.5)
    look(lerp((.6, -10.6, 6.0), (0, -7.4, 4.9), e), lerp((0, 0, 3.1), (0, 0, 2.8), e), 34, 300 - 130 * e)


@sh("f17b")
def _(u, s, d, at):                                              # 穴が、奥へ広がりながら深くなる
    studio(TEAL)
    surf(1 if s < .45 else 2 if s < .95 else 3)
    show(ACID, s < 1.45)
    ACID.location, ACID.scale = (0, 0, ZS), (1, 1, max(.02, 1 - ease((s - 1.0) / .4)))
    bub(s, 1 - ease((s - 1.0) / .4))
    look((0 - .3 * u, -7.4, 4.9), (0, 0, 2.8), 34, 170)


@sh("f18a")
def _(u, s, d, at):                                              # 熱でとけた膜が、上からかぶさる
    studio(BLUE)
    surf(3)
    h = ease((s - .4) / .6)
    filmat(ZS + 2.4 * (1 - ease(s / .8)), 0, 0, h)
    plugs(.25 * ease((s - 1.0) / .5))
    glow.location, glow.data.energy, glow.data.color = (0, -1.5, ZS + 1.6), 150 * h, (1, .4, .1)
    scam(u, .4, -8.6, 5.2, 2.8, 210)


@sh("f18b")
def _(u, s, d, at):                                              # 穴の奥まで、とろりと入る
    studio(BLUE)
    surf(3)
    filmat(ZS, 0, 0, 1)
    plugs(.25 + .75 * ease(s / 1.5))
    glow.location, glow.data.energy, glow.data.color = (0, -1.5, ZS + 1.6), 130, (1, .4, .1)
    look((-.4 + .5 * u, -7.4 + .8 * u, 4.6), (0, 0, 2.75), 34, 160)


@sh("f19a")
def _(u, s, d, at):                                              # 赤 → 黒。固まる
    studio(BLUE)
    surf(3)
    filmat(ZS, 0, 0, 1 - ease(s / .7))
    plugs(1)
    look((.1, -6.6, 4.5), (0, 0, 2.75), 34, 150)


@sh("f19b")
def _(u, s, d, at):                                              # 引っぱっても、足がひっかかる。いかりの絵
    studio(TEAL)
    if s < 1.0:
        show(ANC, True)
        ANC.location, ANC.rotation_euler, ANC.scale = (0, 0, 4.0 + 1.2 * (1 - ease(s / .4))), (0, 0, .5 * math.sin(s * 2)), (1.1,) * 3
        look((.6, -11.0, 5.0), (0, 0, 3.5), 34, 340)
    else:
        k = .05 * abs(math.sin(s * 9))
        surf(3)
        filmat(ZS + k)
        plugs(1, k)
        for x in (-2.1, 1.7):
            arrow((x, -.4, ZS + .9), (x, -.4, ZS + 2.5 + 3 * k), .15, red)
        look((.4 - .5 * u, -8.4, 5.2), (0, 0, 3.2), 34, 210)


ANC = reg(empty("anc"))
prisms("an", [((0, 0, 1.6), (0, 0, -1.5), .16), ((-.8, 0, 1.1), (.8, 0, 1.1), .12)], blackm).parent = ANC
tube("anr", [(.32 * math.cos(a), 0, 1.92 + .32 * math.sin(a)) for a in np.linspace(0, 2 * PI, 30)], .10, blackm, 3).parent = ANC
tube("ana", [(1.55 * math.sin(a), 0, .05 - 1.55 * math.cos(a)) for a in np.linspace(-1.35, 1.35, 40)], .17, blackm, 4).parent = ANC
for q in (-1, 1):
    _o = cyl((q * 1.62, 0, -.22), .34, .75, blackm, 4, .02, ANC)
    _o.rotation_euler = (0, q * -.35, 0)


@sh("f20a")
def _(u, s, d, at):                                              # 平らな面の膜は、浮いてしまう
    studio(RED)
    surf(0)
    e = ease((s - .2) / .7)
    filmat(ZS + 1.4 * e, .12 * e)
    scam(u, .3, -9.0, 5.2, 3.1, 230)


@sh("f20b")
def _(u, s, d, at):                                              # 穴の中の足が、がっちり
    studio(GOLD)
    surf(3)
    filmat(ZS)
    plugs(1)
    look((.4, -7.6 + 1.0 * u, 4.6), (0, 0, 2.8), 34, 180)


@sh("f21a")
def _(u, s, d, at):                                              # 店の棚に、つぎつぎかかる
    studio(GOLD, back=2)
    for i in range(6):
        t = (s - .35 - .28 * i) / .35
        e = PANS[i]
        show(e, t > 0)
        e.location = ((i % 2 - .5) * 4.0, 2.4, 6.6 - 2.5 * (i // 2) + 4 * (1 - ease(t)))
        e.rotation_euler, e.scale = (PI / 2 - .1, 1.0, 0), (.42,) * 3
    look((.8 - .8 * u, -12.8, 4.8), (0, 0, 3.6), 34, 430)


PANS = []
for _i in range(6):
    e = reg(empty("pans"))
    for g_ in (PAN, COAT):
        for q in g_.children:
            if q.type == "MESH":
                copy(q, q.location, e).rotation_euler = q.rotation_euler
    PANS.append(e)


@sh("f22a")
def _(u, s, d, at):                                              # 細かいつぶを、ふきつける
    studio(GRAY)
    e = u
    show(ROUGH[min(2, int(e * 3))], True)
    ROUGH[min(2, int(e * 3))].location = (0, 0, ZS)
    x0 = -2.2 + 4.4 * (.5 - .5 * math.cos(s * 2.6))
    show(NOZ, True)
    NOZ.location, NOZ.rotation_euler = (x0, .5, ZS + 3.4), (0, .15 * math.sin(s * 2.6), 0)
    for i, o in enumerate(GRIT):
        t = (SP[i, 0] + s * 2.4) % 1
        a = (SP[i, 1] - .5)
        if t < .7:
            put(o, (x0 + a * 1.5 * t, .3 + SP[i, 2] * .8 * t, ZS + 2.9 * (1 - t / .7)), .055)
        else:
            f = (t - .7) / .3
            put(o, (x0 + a * (1.05 + 4 * f), .3 - 1.2 * f * SP[i, 3], ZS + 1.5 * f * (1.2 - f)), .055 * (1 - f))
    scam(u, .6, -10.6, 6.0, 3.6, 320)


@sh("f22b")
def _(u, s, d, at):                                              # ざらざらの面を、なめるように見る
    studio(GRAY)
    show(ROUGH[2], True)
    ROUGH[2].location = (0, 0, ZS)
    look((-1.6 + 2.4 * u, -6.0, 5.4), (-.9 + 1.8 * u, .2, 3.1), 34, 120)


@sh("f23a")
def _(u, s, d, at):                                              # 赤い下ぬりが、広がる
    studio(TEAL)
    show(ROUGH[2], True)
    ROUGH[2].location = (0, 0, ZS)
    e = ease((s - at["のりの"]) / 1.0)
    show(PRIM, e > .02)
    PRIM.location, PRIM.scale = (0, 0, ZS), (1, 1, 1)
    PRIM.location.x = -9 * (1 - e)
    scam(u, .4, -8.6, 5.2, 3.1, 210)


@sh("f23b")
def _(u, s, d, at):                                              # 黒い膜が重なり、熱で焼きつく
    studio(TEAL)
    for o in (ROUGH[2], PRIM, TOPC):
        show(o, True)
        o.location = (0, 0, ZS)
    TOPC.location = (9 * (1 - ease((s - .5) / .7)), 0, ZS)
    h = ease((s - at["焼きます"] + .1) / .4)
    lit(meltm, 2.0 * h, lerp(BLACK, HOTC, .8 * h))
    glow.location, glow.data.energy, glow.data.color = (0, -1.6, ZS + 2.2), 170 * h, (1, .4, .1)
    scam(u, .4, -8.6, 5.2, 3.2, 210)


@sh("f24a")
def _(u, s, d, at):                                              # 金たわしで、ごしごし
    studio(RED if s > at["だめ"] - .1 else CREAM)
    pan((-.5, 0, 2.2), (.34, 0, .4), .95)
    p = PAN.matrix_world @ Vector((1.1 * math.sin(s * 13), .5 * math.cos(s * 6.5), .62))
    show(SCB, True)
    SCB.location, SCB.rotation_euler = p, (.34, 0, s * 3)
    look((.4, -9.8, 7.8), (.1, 0, 2.3), 34, 320)


SCB = reg(tube("scb", [[(.75 * math.sin(a * 1.0 + k) * math.cos(a * 7.3 + k * 2), .75 * math.sin(a * 1.0 + k) * math.sin(a * 7.3 + k * 2), .45 * math.cos(a * 1.9 + k)) for a in np.linspace(0, 6.2, 120)] for k in range(5)], .025, copper, 1))


@sh("f24b")
def _(u, s, d, at):                                              # 膜がけずれ、下の銀色が出てくる
    studio(RED)
    show(ROUGH[2], True)
    ROUGH[2].location = (0, 0, ZS)
    e = ease(s / 1.6)
    show(PRIM, e < .8)
    PRIM.location, PRIM.scale = (0, 0, ZS), (1, 1, max(.05, 1 - ease((e - .5) / .3)))
    show(TOPC, e < .6)
    TOPC.location, TOPC.scale = (0, 0, ZS), (1, 1, max(.25, 1 - 1.2 * e))
    show(SCB, True)
    SCB.location, SCB.rotation_euler = (2.0 * math.sin(s * 9), .4, ZS + 1.4 - .9 * e), (0, 0, s * 4)
    for i in range(24):
        t = (SP[i, 0] + s * 1.5) % 1
        put(CHP[i], (2.0 * math.sin(s * 9) + 2.4 * (SP[i, 1] - .5) * (1 + t), -.5 * t, ZS + .8 + 1.4 * t - 2.6 * t * t), (.10, .07, .04))
    scam(u, .4, -8.6, 5.4, 3.2, 210)


CHP = pool(24, film, 1)


@sh("f25a")
def _(u, s, d, at):                                              # フライパンの上を、卵がくるくる
    studio(BLUE)
    pan((-.5, 0, 2.2), (.32, 0, .4), .95)
    a = s * 2.6
    egg((1.0 * math.cos(a), .9 * math.sin(a)), a, .85)
    e = ease((s - 1.5) / .7)
    look(lerp((.4, -10.4, 7.8), (0, -4.6, 4.4), e), lerp((.1, 0, 2.2), (0, 0, 2.3), e), 34, 340 - 240 * e)


@sh("f25b")
def _(u, s, d, at):                                              # 膜の足が、穴をつかんでいる
    studio(BLUE)
    surf(3)
    filmat(ZS)
    plugs(1)
    for i, x in enumerate(HX[1:6]):
        g = ease((s - at["つかまって"] - .10 * i) / .25)
        if g > .02:
            put(PIN[i], (x, -.35, ZS - HP[i + 1][1] * .62), .13 * g)
    look((.6 - .9 * u, -8.0 + 1.0 * u, 4.8), (0, 0, 2.8), 34, 190)


PIN = pool(5, glowm("pin", (1, .55, .05), 4), 3, False)


@sh("f26a")
def _(u, s, d, at):                                              # 白い粉のびん
    studio(GOLD)
    show(JAR, True)
    JAR.location, JAR.rotation_euler, JAR.scale = (0, 0, 2.0), (0, 0, s), (1.25,) * 3
    look((.6 - .6 * u, -10.4, 5.4), (0, 0, 3.4), 34, 330)


@sh("f26b")
def _(u, s, d, at):                                              # 朝の台所。卵がすべって、皿へ
    studio(CREAM)
    sun.data.color = (1, .86, .66)
    show(DISH2, True)
    DISH2.location = (1.5, -.6, .7)
    a = .70 * ease((s - .7) / .7)
    pan((-1.6, .3, 4.0), (0, 0, 0), .72)
    PAN.rotation_euler = (.10, -a, PI)
    bpy.context.view_layer.update()
    t = s - 1.35
    x = -.6 - 3.2 * max(0, t) ** 1.5
    show(EGG, True)
    if x > -2.9:
        EGG.location, EGG.rotation_euler, EGG.scale = PAN.matrix_world @ Vector((x, 0, .14)), PAN.rotation_euler, (.66,) * 3
    else:
        f = min(1, (t - .8) / .35)
        p = PAN.matrix_world @ Vector((-2.95, 0, .6))
        q = p.lerp(Vector((1.5, -.6, .92)), f)
        EGG.location, EGG.rotation_euler, EGG.scale = q + Vector((0, 0, .3 * math.sin(PI * f))), (0, -a * (1 - f), PI), (.66,) * 3
    steam(s, 1.2, 1.4, .8, 3.2, 12, .35, 0, .4)
    look((5.0 - .6 * u, -10.2, 8.6), (.1, 0, 2.3), 34, 400)


DISH2 = reg(lathe("dish2", [(0, 0), (1.2, 0), (1.95, .30), (2.02, .36), (1.93, .37), (1.18, .10), (0, .09)], white, 72))
