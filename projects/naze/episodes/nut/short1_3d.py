"""ゆるまないナットの場面。しくみは、たてに切った板の形(手前が切り口)で見せる。すきま・ずれは大きく描いた想像図。会社の印・商品の名前は出さない。"""
kit()
SP = RNG.random((300, 6))
boltm, nutm, nut2, platem = flat("boltm", (.62, .65, .68), .3, .7), flat("nutm", (1, .42, .05), .35, .2), flat("nut2", (.05, .36, .85), .35, .2), flat("platem", (.30, .33, .36), .5, .5)
vermil, dwood, lwood = flat("vermil", (.80, .10, .02), .45), flat("dwood", (.07, .035, .02), .7), flat("lwood", (.62, .40, .18), .6)
trainw, stripe, winm = flat("trainw", (.88, .90, .92), .2), flat("stripe", (.02, .14, .55), .25), flat("winm", (.03, .04, .06), .1)
conc = pbr("concrete_wall_008", .25, (.9, .9, .88), .3)
seam, cabm = flat("seam", (.02, .16, .26), .15), flat("cabm", (.78, .80, .82), .4)
gapm, hotr = glowm("gapm", (1, .75, .05), 2.5), glowm("hotr", (1, .08, .02), 1.5)


# ---- 切り口の形 ----
def ext(name, pts, y0, y1, m, parent=None):
    """(x, z) の輪郭を、y0〜y1 の厚みで。"""
    n = len(pts)
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    if area < 0:
        pts = pts[::-1]
    o = mesh(name, [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts],
             [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], m, False)
    o.parent = parent
    return o


R, AM, PT = 1.0, .30, .56                                        # ねじの谷の半径・山の高さ・間かく
Y0, Y1 = 0, 1.5


def zig(z0, z1, sgn=1, r=R):
    """z0 から z1 へのぼる、ねじの山なみ。"""
    P, k = [], math.ceil(z0 / (PT / 2))
    P.append((sgn * (r + AM * abs(((z0 / PT) % 1) * 2 - 1)), z0))
    while k * PT / 2 < z1 - 1e-6:
        z = k * PT / 2
        if z > z0 + 1e-6:
            P.append((sgn * (r + (AM if k % 2 == 0 else 0)), z))
        k += 1
    P.append((sgn * (r + AM * abs(((z1 / PT) % 1) * 2 - 1)), z1))
    return P


BOLT = reg(empty("bolt"))
ext("bs", zig(-2.0, 6.0) + zig(-2.0, 6.0, -1)[::-1], Y0, Y1, boltm, BOLT)
ext("bh", [(-2.1, -3.2), (2.1, -3.2), (2.1, -2.0), (-2.1, -2.0)], Y0, Y1, boltm, BOLT)
SLAB = [reg(empty("slab")) for _ in range(2)]
for e, z in zip(SLAB, (-2.0, -1.0)):
    for q in (-1, 1):
        ext("sl", [(q * 1.42, z), (q * 5.5, z), (q * 5.5, z + 1.0), (q * 1.42, z + 1.0)], Y0, Y1, platem, e)


def half(sgn, kind):
    """ナットの切り口の片側。plain=ふつう、low=出っぱりつき(右が大きい)、up=へこみつき。底が z=0。"""
    if kind == "plain":
        return zig(0, 2.24, sgn) + [(sgn * 2.7, 2.24), (sgn * 2.7, 0)]
    e = .22 * sgn
    if kind == "low":
        return zig(0, 2.52, sgn) + [(sgn * 1.55 + e, 2.52), (sgn * 1.85 + e, 1.68), (sgn * 2.7, 1.68), (sgn * 2.7, 0)]
    return zig(1.12, 2.24, sgn) + [(sgn * 2.7, 2.24), (sgn * 2.7, 0), (sgn * 1.92, 0), (sgn * 1.60, .90), (sgn * 1.45, 1.12)]


NUTS = {}
for _k, _m in (("plain", nutm), ("low", nutm), ("up", nut2)):
    NUTS[_k] = [reg(ext("n" + _k, half(q, _k), Y0 - .02, Y1, _m)) for q in (-1, 1)]


def nut(kind, z, gap=.12, dx=0.0, x=0.0):
    """z=底の高さ。gap=ねじとのすきま(両側)。dx=横へのずれ。高さは山の間かくの倍数に合わせると、みぞがかみあう。"""
    for o, q in zip(NUTS[kind], (-1, 1)):
        show(o, True)
        o.location, o.rotation_euler, o.scale = (x + q * gap + dx, 0, z + Z0), (0, 0, 0), (1, 1, 1)


Z0 = 3.6                                                         # ボルトの原点の高さ


def cutbolt(slab=True, stretch=1.0, x=0.0, sx=(0.0, 0.0), sq=0.0):
    show(BOLT, True)
    BOLT.location, BOLT.scale = (x, 0, Z0), (1, 1, stretch)
    for i, e in enumerate(SLAB):
        show(e, slab)
        e.location, e.scale = (x + sx[i], .01, Z0 - sq * (i + .5)), (1, 1, 1)


# ---- 立体のナットとボルト ----
def hexring(name, r, ri, h, m):
    n = 72
    A = [2 * PI * k / n for k in range(n)]
    hx = [r / math.cos((a + PI / 6) % (PI / 3) - PI / 6) * math.cos(PI / 6) for a in A]
    v = [(hx[k] * math.cos(a), hx[k] * math.sin(a), z) for z in (0, h) for k, a in enumerate(A)] + [(ri * math.cos(a), ri * math.sin(a), z) for z in (0, h) for a in A]
    f = []
    for k in range(n):
        j = (k + 1) % n
        f += [(k, j, n + j, n + k), (n + k, n + j, 3 * n + j, 3 * n + k), (2 * n + k, 3 * n + k, 3 * n + j, 2 * n + j), (k, 2 * n + k, 2 * n + j, j)]
    o = mesh(name, v, f, m)
    o.data.set_sharp_from_angle(angle=.4)
    return o


HEXN = [reg(empty("hexn")) for _ in range(9)]
for i, e in enumerate(HEXN):
    hexring("hx", 1.75, 1.0, 1.5, nut2 if i in (2, 5) else nutm).parent = e
    lathe("hxt", [(1.02 - .10 * (k % 2), .02 + 1.46 * k / 14) for k in range(15)], blackm, 48).parent = e
LOW3, UP3 = reg(empty("low3")), reg(empty("up3"))
hexring("l3", 1.75, 1.0, 1.1, nutm).parent = LOW3
lathe("l3t", [(1.02 - .10 * (k % 2), .02 + 1.86 * k / 18) for k in range(19)], blackm, 48).parent = LOW3
_o = lathe("l3b", [(1.37, 1.05), (1.20, 1.9), (1.0, 1.9)], nutm, 64)
_o.parent, _o.location = LOW3, (.12, 0, 0)
hexring("u3", 1.75, 1.42, 1.0, nut2).parent = UP3
_o = hexring("u3b", 1.75, 1.0, .5, nut2)
_o.parent, _o.location = UP3, (0, 0, 1.0)
lathe("u3i", [(1.42, .01), (1.30, .85), (1.30, .98), (1.0, .98)], blackm, 64).parent = UP3
BOLT3 = reg(empty("bolt3"))
cyl((0, 0, -.6), 1.75, 1.2, boltm, 6, None, BOLT3)
lathe("b3", [(0.0, 0)] + [(.97 - .11 * (k % 2), .02 + .11 * k) for k in range(60)] + [(.8, 6.75), (0, 6.75)], boltm, 48).parent = BOLT3
SPRG = [reg(tube("spr", [(1.15 * math.cos(a), 1.15 * math.sin(a), .12 * math.sin(a * 3)) for a in np.linspace(0, 1.9 * PI, 60)], .14, m, 3)) for m in (alu, red)]


def bolt3(p, rot=(0, 0, 0), k=1.0):
    show(BOLT3, True)
    BOLT3.location, BOLT3.rotation_euler, BOLT3.scale = p, rot, (k, k, k)


def on3(o, z, spin=0.0):
    """BOLT3 の軸の上に、ナットを通す。"""
    show(o, True)
    bpy.context.view_layer.update()
    o.location = BOLT3.matrix_world @ Vector((0, 0, z))
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = BOLT3.rotation_euler.to_quaternion() @ Vector((0, 0, 1)).rotation_difference(Vector((0, 0, 1))) @ __import__("mathutils").Quaternion((0, 0, 1), spin)
    o.scale = BOLT3.scale


# ---- くさび・鳥居・ハンマー ----
WEDGE = [reg(ext("wd", [(-.42, 2.2), (.42, 2.2), (.10, 0), (-.10, 0)], -.55, .55, lwood)) for _ in range(4)]
TORII = reg(empty("torii"))
for q in (-1, 1):
    cyl((q * 2.6, 0, 3.6), .36, 7.2, vermil, 40, .30, TORII)
    cyl((q * 2.6, 0, .25), .46, .5, blackm, 40, None, TORII)
box((0, 0, 5.3), (7.0, .34, .52), vermil, .04).parent = TORII
box((0, 0, 6.25), (.42, .30, 1.4), vermil, .03).parent = TORII
_v, _f = grid(40, 5, lambda i, j: ((i / 39 - .5) * 8.6, ((-.5, -.5, .5, .5, -.5)[j]) * .95, 7.15 + .45 * abs(i / 39 - .5) ** 2 * 4 + (0, .52, .52, 0, 0)[j]))
mesh("kasa", _v, _f, vermil, False).parent = TORII
_v, _f = grid(40, 5, lambda i, j: ((i / 39 - .5) * 9.0, ((-.5, -.5, .5, .5, -.5)[j]) * 1.15, 7.67 + .45 * abs(i / 39 - .5) ** 2 * 4 + (0, .20, .20, 0, 0)[j]))
mesh("kasa2", _v, _f, dwood, False).parent = TORII
for q in (-1, 1):                                                # 柱と横木のつなぎ目のくさび
    for w_ in (-1, 1):
        _o = ext("tw", [(-.16, .34), (.16, .34), (.07, -.10), (-.07, -.10)], -.20, .20, lwood, TORII)
        _o.location = (q * 2.6 + w_ * .46, 0, 5.60)
HAM = reg(empty("ham"))
cyl((0, 0, 0), .62, 2.0, steel, 40, None, HAM)
box((2.6, 0, 0), (4.6, .42, .34), wood, .1).parent = HAM

# ---- 電車・橋・塔・機械 ----
RAIL = reg(empty("rail"))
for x in (-.72, .72):
    box((x, 20, .30), (.13, 80, .26), steel, .02).parent = RAIL
for i in range(44):
    box((0, -18 + 1.6 * i, .08), (2.5, .5, .16), conc, .03).parent = RAIL
TRAIN = reg(empty("train"))                                      # 鼻が -y
_S = [(-6.0, .05, .05, .75), (-5.6, .45, .30, .85), (-4.6, .85, .62, 1.0), (-3.2, 1.12, 1.0, 1.25), (-1.6, 1.28, 1.30, 1.5), (0, 1.32, 1.36, 1.55), (26, 1.32, 1.36, 1.55)]


def _hull(i, j):
    y, w_, h, c = _S[j]
    a = 2 * PI * i / 47
    ca, sa = math.cos(a), math.sin(a)
    return (w_ * math.copysign(abs(ca) ** .6, ca), y, c + h * math.copysign(abs(sa) ** .7, sa) * (1 if sa > 0 else .75))


_v, _f = grid(48, 7, _hull)
mesh("hull", _v, [q[::-1] for q in _f], trainw).parent = TRAIN
for q in (-1, 1):
    box((q * 1.31, 12.5, 1.15), (.06, 25, .16), stripe, 0).parent = TRAIN
    for i in range(16):
        box((q * 1.29, 1.6 + 1.5 * i, 1.95), (.08, .85, .5), winm, .02).parent = TRAIN
_o = ball(1, winm, 4, TRAIN, (0, -2.35, 1.95), (.80, .9, .40))
_o.rotation_euler = (.42, 0, 0)
for q in (-1, 1):
    ball(.13, glowm("hl", (1, .95, .8), 8), 3, TRAIN, (q * .52, -5.05, 1.12), (1, .7, .6))
BRI = reg(empty("bri"))
_cz = lambda x: 1.7 + 5.6 * (x / 7) ** 2 if abs(x) <= 7 else 7.3 - (abs(x) - 7) * .95
box((0, 0, 1.2), (30, 1.7, .32), cabm, .04).parent = BRI
for x in (-7, 7):
    for y in (-.8, .8):
        box((x, y, 3.4), (.42, .32, 8.2), cabm, .05).parent = BRI
    for z in (3.2, 5.2, 7.3):
        box((x, 0, z), (.36, 1.7, .32), cabm, .04).parent = BRI
for y in (-.8, .8):
    tube("cab", [(x, y, _cz(x)) for x in np.linspace(-13, 13, 90)], .075, cabm, 2).parent = BRI
    prisms("hang", [((x, y, 1.3), (x, y, _cz(x)), .018) for x in np.linspace(-12.5, 12.5, 56)], cabm).parent = BRI
SEA = reg(mesh("sea", *grid(90, 60, lambda i, j: (-40 + 80 * i / 89, -18 + 70 * j / 59, .10 * math.sin(i * 1.1 + j * .7) + .07 * math.sin(j * 1.7 - i * .4))), seam))
TOW = reg(empty("tow"))
_tr = lambda z: 1.75 * (1 - z / 13) ** 1.25 + .22
_T = []
for i in range(26):
    z0, z1 = i * .40, (i + 1) * .40
    for k in range(12):
        a, b = 2 * PI * k / 12, 2 * PI * (k + 1) / 12
        p = lambda t, z: (_tr(z) * math.cos(t), _tr(z) * math.sin(t), z)
        _T += [(p(a, z0), p(b, z1), .035), (p(b, z0), p(a, z1), .035), (p(a, z1), p(b, z1), .025)]
prisms("tw", _T, cabm).parent = TOW
for z, r in ((6.3, 1.25), (8.2, .85)):
    lathe("deck", [(r * .55, z - .35), (r, z + .1), (r * .95, z + .5), (0, z + .55)], glassm, 48).parent = TOW
cyl((0, 0, 11.4), .16, 2.4, cabm, 20, .05, TOW)
MACH = reg(empty("mach"))
box((0, 0, 1.6), (4.4, 2.6, 2.4), flat("machm", (.05, .34, .30), .4), .15).parent = MACH
box((0, 0, .25), (5.4, 3.2, .5), platem, .06).parent = MACH
FLY = empty("fly", MACH, (0, -1.55, 1.9))
_o = cyl((0, 0, 0), 1.15, .35, steel, 56, None, FLY)
_o.rotation_euler = (PI / 2, 0, 0)
prisms("arm", [((0, -.25, 0), (math.cos(a), -.25, math.sin(a)), .09) for a in np.linspace(0, 2 * PI, 6)[:-1]], blackm).parent = FLY
ball(.24, red, 3, FLY, (.8, -.3, 0))
MAIL = []
for i in range(26):
    e = reg(empty("mail"))
    box((0, 0, 0), (1.7, 1.1, .05), white, .01).parent = e
    prisms("fl", [((-.83, .53, .04), (0, -.10, .04), .018), ((.83, .53, .04), (0, -.10, .04), .018)], red).parent = e
    MAIL.append(e)
DESK = reg(box((0, 0, .9), (8, 5, .25), wood, .05))
SHEETP = reg(box((0, 0, 0), (4.6, 3.4, .03), white, 0))
DRAW = reg(prisms("draw", [((1.1 * math.cos(a), 1.1 * math.sin(a), 0), (1.1 * math.cos(a + PI / 3), 1.1 * math.sin(a + PI / 3), 0), .02) for a in np.linspace(0, 2 * PI, 7)[:-1]]
                  + [((.6 * math.cos(a), .6 * math.sin(a), 0), (.6 * math.cos(a + .2), .6 * math.sin(a + .2), 0), .02) for a in np.arange(0, 2 * PI, .2)]
                  + [((-1.9, 0, 0), (1.9, 0, 0), .010), ((0, -1.4, 0), (0, 1.4, 0), .010)], stripe))
PENCIL = reg(empty("pencil"))
cyl((0, 0, 1.6), .11, 2.6, yel, 6, None, PENCIL)
cyl((0, 0, .15), .02, .3, lwood, 16, .11, PENCIL)
STAND = reg(empty("stand"))
cyl((0, 0, .9), 1.5, 1.8, white, 64, None, STAND)
cyl((0, 0, 1.85), 1.6, .1, red, 64, None, STAND)
RINGY = reg(tube("ringy", [(math.cos(a), math.sin(a), 0) for a in np.linspace(0, 2 * PI, 70)], .05, gapm, 2))
RINGB = reg(tube("ringb", [(math.cos(a), math.sin(a), 0) for a in np.linspace(0, 2 * PI, 70)], .05, blu, 2))


def before(k, s):
    sun.data.color = (1, .93, .82)
    for o in HEXN + [LOW3, UP3]:
        o.rotation_mode, o.scale = "XYZ", (1, 1, 1)


def hexn(i, p, rot=(0, 0, 0), k=1.0):
    o = HEXN[i]
    show(o, True)
    o.location, o.rotation_euler, o.scale = p, rot, (k, k, k)


def cam3(u, x=1.6, y=-13.0, z=6.6, q=3.6, pw=420, dx=-.9):
    look((x + dx * u, y, z), (0, 0, q), 34, pw)


def bridge(s, yaw=.42, z=.4, k=1.0):
    show(SEA, True)
    show(BRI, True)
    BRI.location, BRI.rotation_euler, BRI.scale = (0, 9, z), (0, 0, yaw), (k, k, k)
    SEA.location = (0, 0, .10 * math.sin(s * 1.5))


# ================ 場面 ================
@sh("n1a")
def _(u, s, d, at):                                              # 電車が向かってくる → 大きな橋
    if s < at["大きな"]:
        show(RAIL, True)
        studio(TEAL, back=40)
        show(TRAIN, True)
        TRAIN.location = (.02 * math.sin(s * 40), 16 - 13 * s, .42 + .02 * math.sin(s * 47))
        look((2.6, -9.0, 2.2), (.2, 4, 1.5), 34, 420)
    else:
        bridge(s)
        look((-2.0, -17, 5.4), (0, 6, 4.2), 34, 300)


@sh("n1b")
def _(u, s, d, at):                                              # 2 段のナットが、くるくる下りてきてしまる
    studio(BLUE)
    bolt3((0, 0, 1.6), (0, .0, 0), 1.0)
    a = 1 - ease(s / 1.1)
    on3(LOW3, .9 + 5 * a, -9 * a)
    on3(UP3, 2.05 + 6.5 * (1 - ease((s - .3) / 1.2)), -11 * (1 - ease((s - .3) / 1.2)))
    cam3(u, 2.0, -13.5, 8.2, 3.7)


@sh("n2a")
def _(u, s, d, at):                                              # はげしくゆらしても、動かない
    studio(BLUE)
    k = .10 * math.sin(s * 38)
    bolt3((k, 0, 1.6), (0, k * .5, .5))
    on3(LOW3, .9)
    on3(UP3, 2.05)
    look((1.4 - .8 * u, -11.6 + 1.0 * u, 7.6), (0, 0, 3.7), 34, 380)


@sh("n3a")
def _(u, s, d, at):                                              # ふつうのナット。ゆれるたびに、上へもどる
    studio(RED)
    t = max(0, s - at["なぜ"])
    k = .10 * math.sin(s * 38) * (t > 0)
    bolt3((k, 0, 1.6), (0, k * .5, 0))
    on3(HEXN[0], .9 + 1.5 * t, 5 * t)
    cam3(u, 1.8, -13.0, 7.6, 3.7)


@sh("n4a")
def _(u, s, d, at):                                              # 回すと、みぞにそって下りる
    studio(TEAL)
    bolt3((0, 0, 1.4), (0, 0, 0), 1.1)
    on3(HEXN[0], 5.0 - 3.6 * u, -14 * u)
    look((2.0 - 1.2 * u, -11.0, 8.6 - .8 * u), (0, 0, 4.2), 34, 380)


@sh("n5a")
def _(u, s, d, at):                                              # まん中で、すぱっと切れる
    studio(BLUE)
    if s < at["切って"] + .1:
        bolt3((0, 0, 1.6))
        on3(HEXN[0], 1.4, 0)
        look((1.0, -12.6, 6.0), (0, 0, 3.7), 34, 380)
    else:
        cutbolt()
        nut("plain", 0)
        look((1.6 - 1.0 * u, -13.0, 5.6), (0, 0, 3.9), 34, 380)


def gaps(g=1.0, z=0.0, x=0.0):
    """ねじのすきまを、光る線でなぞる。"""
    for q in (-1, 1):
        P = zig(.02, 2.20)
        for a, b in list(zip(P, P[1:]))[:max(1, int(len(P) * g))]:
            bar(gapm, (x + q * (a[0] + .06), -.05, Z0 + z + a[1]), (x + q * (b[0] + .06), -.05, Z0 + z + b[1]), .045)


@sh("n5b")
def _(u, s, d, at):                                              # みぞに寄る。すきまが光る
    studio(BLUE)
    cutbolt()
    nut("plain", 0)
    gaps(ease((s - .3) / .8))
    e = ease(s / 1.0)
    look(lerp((.6, -13.0, 5.6), (1.0, -6.6, 5.2), e), lerp((0, 0, 3.9), (.7, 0, 4.2), e), 34, 380 - 240 * e)


@sh("n6a")
def _(u, s, d, at):                                              # すきま無しだと、がちっと止まる → あれば回って下りる
    if s < at["回せない"]:
        studio(TEAL)
        z, g = 0, .12
    else:
        studio(RED)
        z, g = 0, 0
    k = .03 * math.sin(s * 50) * (g == 0)
    cutbolt(x=k)
    nut("plain", z, g if s >= at["回せない"] else .12 * (1 - ease((s - .2) / .4)), 0, k)
    look((.8 - .6 * u, -9.4, 5.4), (.2, 0, 4.0), 34, 260)


@sh("n7a")
def _(u, s, d, at):                                              # しめると、ボルトがのびる(大げさに描く)
    studio(CREAM)
    e = ease((s - .5) / .9)
    cutbolt(True, 1, 0, (0, 0), 0)
    nut("plain", 0, .06)
    arrow((3.6, -.3, Z0 + 1.2), (3.6, -.3, Z0 + 1.2 + 2.0 * e + .01), .13, red)
    arrow((3.6, -.3, Z0 - 1.6), (3.6, -.3, Z0 - 1.6 - 1.7 * e - .01), .13, red)
    look((1.2 - .6 * u, -14.4, 5.4), (.5, 0, 3.7), 34, 450)


COIL = [reg(tube("coil", [(.8 * math.cos(a), .8 * math.sin(a), a / 14 - 1.57) for a in np.linspace(0, 44, 200)], .13, steel, 3))]


@sh("n7b")
def _(u, s, d, at):                                              # のびたばねが、板をはさみこむ
    studio(CREAM)
    show(COIL[0], True)
    st_ = 1.25 - .22 * ease((s - at["もどろうとして"]) / .5)
    COIL[0].location, COIL[0].scale = (0, 0, 4.4), (1, 1, st_)
    for q in (-1, 1):
        o = SHPL[0 if q < 0 else 1]
        show(o, True)
        o.location = (0, 0, 4.4 + q * (1.62 * st_ + .18))
        g = ease((s - at["もどろうとして"]) / .4)
        arrow((2.4, 0, 4.4 + q * 3.3), (2.4, 0, 4.4 + q * (3.3 - 1.5 * g - .01)), .13, red)
    look((1.6 - 1.0 * u, -12.6, 6.0), (0, 0, 3.8), 34, 400)


SHPL = [reg(box((0, 0, 0), (3.6, 2.6, .34), m, .05)) for m in (platem, platem)]


@sh("n8a")
def _(u, s, d, at):                                              # 板が横にゆれる
    studio(RED)
    k = .30 * math.sin(s * 16) * (s > at["横に"] - .1)
    cutbolt(True, 1, 0, (0, k))
    nut("plain", 0, .12, .4 * k)
    if s > at["横に"]:
        arrow((-4.6, -.4, Z0 - .5), (-2.9, -.4, Z0 - .5), .14, yel)
    look((1.0 - .6 * u, -13.4, 5.4), (0, 0, 3.8), 34, 420)


@sh("n8b")
def _(u, s, d, at):                                              # みぞの大写し。右へ左へ、すべる
    studio(RED)
    k = .12 * math.sin(s * 14)
    cutbolt(True, 1, 0, (0, 2 * k))
    nut("plain", 0, .12, k)
    look((.9 - .3 * u, -6.8, 5.2), (.6, 0, 4.15), 34, 150)


@sh("n9a")
def _(u, s, d, at):                                              # すべるたび、少しずつ上へ
    studio(RED)
    k = .12 * math.sin(s * 18)
    cutbolt(True, 1, 0, (0, 2 * k))
    nut("plain", .35 * u, .12, k)
    look((.6, -10.6, 5.4), (.2, 0, 4.0), 34, 310)


@sh("n9b")
def _(u, s, d, at):                                              # くるくると、もどっていく
    studio(RED)
    k = .06 * math.sin(s * 40)
    bolt3((k, 0, 1.6))
    on3(HEXN[0], .9 + 3.4 * u, 9 * u)
    a = 9 * u
    arrow((2.6, -.6, 3.6), (2.6, -.6, 5.6), .14, yel)
    look((1.8 - 1.0 * u, -12.4, 7.8), (0, 0, 3.9), 34, 400)


@sh("n10a")
def _(u, s, d, at):                                              # 机の上の図面。えんぴつが動く
    studio(TEAL)
    show(DESK, True)
    show(SHEETP, True)
    SHEETP.location, SHEETP.rotation_euler = (-.2, -.2, 1.05), (0, 0, .1)
    show(DRAW, True)
    DRAW.location, DRAW.rotation_euler = (-.2, -.2, 1.08), (0, 0, .1)
    a = s * 2.6
    show(PENCIL, True)
    PENCIL.location, PENCIL.rotation_euler = (-.2 + .9 * math.cos(a), -.2 + .9 * math.sin(a), 1.08), (-.35, .5, 0)
    hexn(0, (2.7, .9, 1.05), (0, 0, .4), .5)
    hexn(1, (2.6, -1.3, 1.05), (0, 0, .1), .5)
    look((1.6 - 1.6 * u, -9.6, 9.0), (0, 0, .7), 34, 330)


@sh("n11a")
def _(u, s, d, at):                                              # 見本市。台がならぶ間を進む
    studio(GOLD, back=20)
    for i in range(8):
        hexn(i, ((-2.5 if i % 2 else 2.5), -3 + 3.0 * (i // 2 * 2) * .9, 1.95), (0, 0, s + i), .7)
    for i, o in enumerate(STANDS):
        show(o, True)
        o.location = ((-2.5 if i % 2 else 2.5), -3 + 3.0 * (i // 2 * 2) * .9, 0)
    look((0, -15.5 + 5.5 * u, 5.8), (0, 2 + 3 * u, 1.4), 34, 420)


STANDS = [STAND]
for _ in range(7):
    e = reg(empty("stand2"))
    for q in STAND.children:
        copy(q, q.location, e)
    STANDS.append(e)


@sh("n11b")
def _(u, s, d, at):                                              # 台の上で、ばねのついたナットが光をあびて回る
    studio(GOLD)
    sun.data.energy = 1.6
    show(STAND, True)
    STAND.location = (0, 0, 0)
    hexn(1, (0, 0, 2.0), (0, 0, 1.2 * s), 1.0)
    show(SPRG[0], True)
    SPRG[0].location, SPRG[0].rotation_euler, SPRG[0].scale = (0, 0, 3.72), (0, 0, 1.2 * s), (1.1, 1.1, 1)
    glow.location, glow.data.energy, glow.data.color = (0, -2.5, 6.0), 420, (1, .9, .7)
    look((1.0 - .8 * u, -9.6, 6.4), (0, 0, 2.4), 34, 330)


@sh("n12a")
def _(u, s, d, at):                                              # ばねが外れ、かんたんな板のばねに替わる
    studio(TEAL)
    hexn(1, (0, 0, 2.6), (0, 0, .8 * s), 1.1)
    e = ease((s - .4) / .5)
    show(SPRG[0], e < .98)
    SPRG[0].location, SPRG[0].rotation_euler, SPRG[0].scale = (-5 * e, 0, 4.5 + 2.0 * e), (0, 0, 0), (1.2, 1.2, 1)
    show(SPRG[1], s > .5)
    SPRG[1].location, SPRG[1].rotation_euler, SPRG[1].scale = (0, 0, 4.42 + 5 * (1 - ease((s - .6) / .5))), (0, 0, .8 * s), (1.2, 1.2, .35)
    look((.8, -10.6, 7.6), (0, 0, 3.1), 34, 340)


@sh("n12b")
def _(u, s, d, at):                                              # つぎつぎ箱が出ていく
    studio(TEAL)
    for i in range(9):
        t = (s - .16 * i) / .35
        if t > 0:
            hexn(i, ((i % 3 - 1) * 2.0, (i // 3 - 1) * 2.0, .4 + 6 * (1 - ease(t))), (0, 0, i + 3 * (1 - ease(t))), .55)
    look((1.6 - 1.0 * u, -10.6, 8.6), (0, 0, .4), 34, 360)


@sh("n13a")
def _(u, s, d, at):                                              # はげしくゆれる機械
    studio(GRAY)
    show(MACH, True)
    k = .10 * math.sin(s * 44)
    MACH.location, MACH.rotation_euler = (k, 0, .5 + .5 * abs(k)), (0, k * .25, .32)
    FLY.rotation_euler = (0, s * 16, 0)
    look((1.6 - .8 * u, -12.6, 5.6), (0, 0, 1.9), 34, 420)


@sh("n13b")
def _(u, s, d, at):                                              # 板のばねが、はじけ飛ぶ
    studio(RED)
    k = .08 * math.sin(s * 44)
    bolt3((k, 0, 1.6))
    on3(HEXN[1], .9 + 1.2 * max(0, s - .4), 3 * max(0, s - .4))
    t = max(0, s - .25)
    show(SPRG[1], True)
    SPRG[1].location = (k + 3.2 * t, -2.0 * t, 4.1 + 5.0 * t - 5.5 * t * t)
    SPRG[1].rotation_euler, SPRG[1].scale = (6 * t, 5 * t, 0), (1.1, 1.1, .5)
    look((.8, -12.4, 7.4), (0, 0, 3.7), 34, 400)


@sh("n14a")
def _(u, s, d, at):                                              # 手紙がつみ上がる
    studio(BLUE)
    sun.data.energy = 2.0
    show(DESK, True)
    for i, e in enumerate(MAIL):
        t = (s - .045 * i) / .25
        show(e, t > 0)
        e.location = ((SP[i, 0] - .5) * 2.4, (SP[i, 1] - .5) * 1.6, 1.08 + .085 * i + 6 * (1 - ease(t)))
        e.rotation_euler = (.06 * (SP[i, 2] - .5), .06 * (SP[i, 3] - .5), (SP[i, 4] - .5) * 1.4)
    look((.8 - .6 * u, -9.4, 6.6), (0, 0, 1.5), 34, 280)


GRND = reg(mesh("grnd", *grid(40, 40, lambda i, j: (-40 + 80 * i / 39, -20 + 90 * j / 39, 0)), pbr("dry_ground_rocks", .16, (.85, .80, .72), .6)))
TREE = [reg(empty("tree")) for _ in range(16)]
leaf = flat("leaf", (.035, .16, .05), .8)
for i, e in enumerate(TREE):
    cyl((0, 0, 1.2), .22, 2.4, dwood, 16, .14, e)
    for z, r in ((2.2, 1.5), (3.5, 1.15), (4.7, .75)):
        cyl((0, 0, z + .8), r, 2.0, leaf, 18, .03, e)


def shrine(y=2.0):
    show(GRND, True)
    show(TORII, True)
    TORII.location = (0, y, 0)
    for i, e in enumerate(TREE):
        show(e, True)
        q = -1 if i % 2 else 1
        e.location, e.scale = (q * (5.6 + 3.2 * SP[i, 0]), y - 2 + 2.6 * (i // 2) + SP[i, 1], 0), (1.3 + .5 * SP[i, 2],) * 3


@sh("n14b")
def _(u, s, d, at):                                              # 鳥居へ歩いていく
    shrine(4)
    look((.12 * math.sin(s * 5), -15.0 + 6.0 * u, 2.6 + .06 * abs(math.sin(s * 5))), (0, 4, 4.2), 34, 300)


@sh("n15a")
def _(u, s, d, at):                                              # 見上げる
    shrine(2)
    look((-.6, -5.2 + .6 * u, 1.9), (-1.0 - 1.2 * ease(u), 2, 5.2), 30, 260)


@sh("n15b")
def _(u, s, d, at):                                              # 柱と横木のつなぎ目。くさびに寄る
    shrine(2)
    e = ease(s / 1.3)
    look(lerp((-1.6, -4.2, 5.0), (-1.9, -1.5, 5.9), e), lerp((-2.4, 2, 5.2), (-2.6, 2, 5.42), e), 34, 150 - 90 * e)


@sh("n16a")
def _(u, s, d, at):                                              # くさびの形
    studio(TEAL)
    o = WEDGE[0]
    show(o, True)
    o.location, o.rotation_euler, o.scale = (0, 0, 2.2), (0, 0, .7 - .9 * u), (1.7, 1.7, 1.7)
    look((.8, -10.0, 5.4), (0, 0, 3.4), 34, 300)


@sh("n16b")
def _(u, s, d, at):                                              # ハンマーで打つと、両側のブロックが広がり、すきまが消える
    studio(TEAL)
    hit = [.12, .75, 1.35]
    e = sum(ease((s - h) / .12) for h in hit) / 3
    w_ = .16 + .30 * e
    for q in (-1, 1):
        o = BLK[0 if q < 0 else 1]
        show(o, True)
        o.location = (q * (1.62 + w_), 0, 2.6)
        arrow((q * .9, -1.2, 2.7), (q * (1.0 + 1.6 * e), -1.2, 2.7), .13, yel)
    o = WEDGE[0]
    show(o, True)
    o.location, o.rotation_euler, o.scale = (0, 0, 3.6 - 1.7 * e), (0, 0, 0), (1.15, 1, 1.35)
    show(HAM, True)
    k = min([abs(s - h) if s <= h + .05 else 9 for h in hit] + [.5])
    HAM.location, HAM.rotation_euler, HAM.scale = (0, 0, 3.6 - 1.7 * e + 2.97 + 1.0 + 3.2 * min(.5, k)), (0, -.9 * min(.5, k), 0), (1, 1, 1)
    look((.8 - .6 * u, -12.8, 5.8), (.2, 0, 3.7), 34, 400)


BLK = [reg(box((0, 0, 0), (2.4, 1.8, 3.4), m, .06)) for m in (dwood, dwood)]


@sh("n17a")
def _(u, s, d, at):
    shrine(2)
    look((-1.9, -1.4 + .3 * u, 5.9), (-2.6, 2, 5.42), 38, 60)


@sh("n17b")
def _(u, s, d, at):                                              # ボルトのすきまに、小さなくさびが入っていく
    studio(BLUE)
    cutbolt()
    e = ease((s - .5) / .9)
    nut("plain", 0, .22 * 1)
    for q, o in zip((-1, 1), WEDGE[1:3]):
        show(o, True)
        o.location, o.rotation_euler, o.scale = (q * 1.28, -.12, Z0 + 3.4 - 2.4 * e), (0, 0, 0), (.62, .5, .95)
    look((1.0 - .6 * u, -11.6, 5.8), (.1, 0, 4.0), 34, 350)


@sh("n18a")
def _(u, s, d, at):                                              # ハンマーで、がつんと打ちこむ
    studio(CREAM)
    cutbolt()
    nut("plain", 0, .22)
    t = s - at["うつと"]
    e = ease((t + .02) / .10)
    for q, o in zip((-1, 1), WEDGE[1:3]):
        show(o, True)
        o.location, o.rotation_euler, o.scale = (q * 1.28, -.12, Z0 + 1.6 - .9 * e), (0, 0, 0), (.62, .5, .95)
    show(HAM, True)
    h = 2.2 * (1 - ease((t + .28) / .28))
    HAM.location, HAM.rotation_euler, HAM.scale = (1.4, .2, Z0 + 4.7 - .9 * e + h), (0, -.30 * h, 0), (.9, .9, .9)
    look((1.0, -13.0, 6.2), (.4, 0, 4.4), 34, 420)


@sh("n18b")
def _(u, s, d, at):                                              # 回そうとしても、びくともしない
    studio(RED)
    k = .05 * math.sin(s * 46)
    cutbolt(x=k)
    nut("plain", 0, .22, 0, k)
    for q, o in zip((-1, 1), WEDGE[1:3]):
        show(o, True)
        o.location, o.rotation_euler, o.scale = (k + q * 1.28, -.12, Z0 + .7), (0, 0, 0), (.62, .5, .95)
    look((.8 - .6 * u, -10.6, 5.8), (.1, 0, 4.1), 34, 310)


@sh("n19a")
def _(u, s, d, at):                                              # 図面が、つぎつぎ捨てられる
    studio(TEAL)
    show(DESK, True)
    for i in range(9):
        t = s - .22 * i
        o = MAILP[i]
        show(o, t > -.1)
        e = ease(t / .35)
        o.location = ((SP[i, 0] - .5) * 5.0 * e, (SP[i, 1] - .5) * 3.2 * e, 1.1 + .04 * i + 1.8 * math.sin(PI * min(1, max(0, t / .35))))
        o.rotation_euler = (0, 0, (SP[i, 2] - .5) * 3 * e)
    hexn(0, (0, 0, 1.9), (0, 0, 1.5 * s), .6)
    look((.8 - .6 * u, -9.8, 8.6), (0, 0, .8), 34, 330)


MAILP = []
for i in range(9):
    e = reg(empty("mp"))
    box((0, 0, 0), (2.2, 1.6, .03), white, 0).parent = e
    prisms("mx", [((-.7, -.5, .03), (.7, .5, .03), .035), ((-.7, .5, .03), (.7, -.5, .03), .035)], red).parent = e
    prisms("mh", [((.5 * math.cos(a), .5 * math.sin(a), .02), (.5 * math.cos(a + PI / 3), .5 * math.sin(a + PI / 3), .02), .014) for a in np.linspace(0, 2 * PI, 7)[:-1]], stripe).parent = e
    MAILP.append(e)


@sh("n19b")
def _(u, s, d, at):                                              # 1 つが、上下 2 つに分かれる
    studio(GOLD)
    e = ease((s - at["2つに"] + .1) / .5)
    if e < .03:
        hexn(0, (0, 0, 3.4), (0, 0, .5 * s), 1.1)
    else:
        for o, z in ((LOW3, 3.2 - 1.3 * e), (UP3, 3.9 + 1.5 * e)):
            show(o, True)
            o.location, o.rotation_euler, o.scale = (0, 0, z), (0, 0, .5 * s), (1.1,) * 3
    look((1.0, -11.0, 7.6), (0, 0, 3.6), 34, 360)


@sh("n20a")
def _(u, s, d, at):                                              # 下のナットの、出っぱり
    studio(TEAL)
    show(LOW3, True)
    LOW3.location, LOW3.rotation_euler, LOW3.scale = (0, 0, 2.6), (.30, 0, .7 * s), (1.45,) * 3
    look((.8, -9.6, 7.6), (0, 0, 3.0), 34, 320)


@sh("n20b")
def _(u, s, d, at):                                              # 真上から。穴の中心と、出っぱりの中心のずれ
    studio(TEAL)
    show(LOW3, True)
    LOW3.location, LOW3.rotation_euler, LOW3.scale = (0, 0, 2.0), (0, 0, 0), (1.6,) * 3
    g, h = ease((s - .3) / .4), ease((s - at["ほんの少し"]) / .5)
    show(RINGB, g > .02)
    RINGB.location, RINGB.scale = (0, 0, 5.15), (1.62 * g + .01, 1.62 * g + .01, 1)
    show(RINGY, h > .02)
    RINGY.location, RINGY.scale = (.19 * h, 0, 5.18), (1.93, 1.93, 1)
    if s > at["ずれて"]:
        arrow((0, 0, 5.3), (1.5, 0, 5.3), .10, red)
    look((.0, -5.4, 12.4), (0, -.9, 2.6), 34, 330)


@sh("n21a")
def _(u, s, d, at):                                              # 上のナットを裏返して、へこみを見せる
    studio(BLUE)
    show(UP3, True)
    e = ease((s - .5) / .7)
    UP3.location, UP3.rotation_euler, UP3.scale = (0, 0, 3.0 + 1.8 * e), (-PI * .76 * e, 0, .3 * s), (1.5,) * 3
    look((.6, -10.6, 6.8), (0, 0, 3.3), 34, 340)


def pair(e, slip=0.0, x=0.0):
    """下と上のナット。e=しめぐあい(0〜1)。しめるほど、下が左へ、上が右へ押されて、すきまが消える。"""
    cutbolt(x=x)
    nut("low", 0, .12 * (1 - e) if e else .12, -.10 * e * (1 - e) * 4, x)
    nut("up", 1.74 + 1.5 * (1 - min(1, e * 1.6)), .12 * (1 - e), .08 * e * (1 - e) * 4, x)


@sh("n22a")
def _(u, s, d, at):                                              # 上のナットが下りてくる
    studio(CREAM)
    pair(.45 * ease(s / .9))
    look((1.0 - .4 * u, -13.0, 6.2), (0, 0, 4.3), 34, 410)


@sh("n22b")
def _(u, s, d, at):                                              # ななめの面が当たり、横へおす
    studio(CREAM)
    pair(.45 + .35 * ease(s / 1.0))
    g = ease((s - .5) / .5)
    arrow((3.9, -.3, Z0 + 2.15), (3.9 - 1.7 * g - .01, -.3, Z0 + 2.15), .14, red)
    look((1.4 - .6 * u, -9.2, 6.4), (.9, 0, 4.9), 34, 260)


@sh("n23a")
def _(u, s, d, at):                                              # 上のナットを回す力が、くさびの形に重なる
    studio(GOLD)
    pair(.8)
    show(WEDGE[0], True)
    g = ease((s - at["くさびに"] + .1) / .4)
    show(WEDGE[0], g > .02)
    WEDGE[0].location, WEDGE[0].rotation_euler, WEDGE[0].scale = (1.92, -.75, Z0 + 1.05 + 2.4 * (1 - g)), (0, 0, 0), (.75, .5, .75)
    arrow((-3.4, -.3, Z0 + 5.4), (-3.4, -.3, Z0 + 3.6), .13, yel)
    look((1.2 - .8 * u, -11.0, 6.2), (.2, 0, 4.6), 34, 330)


@sh("n24a")
def _(u, s, d, at):                                              # すきまの光る線が、消える
    studio(BLUE)
    e = ease(s / 1.0)
    pair(.8 + .2 * e)
    if e < .9:
        for q in (-1, 1):
            P = zig(.02, 1.6)
            for a, b in zip(P, P[1:]):
                bar(gapm, (q * (a[0] + .03), -.05, Z0 + a[1]), (q * (b[0] + .03), -.05, Z0 + b[1]), .05 * (1 - e) + .003)
    for q in (-1, 1):
        arrow((q * 4.2, -.3, Z0 + 1.0), (q * (4.2 - 1.2 * e - .01), -.3, Z0 + 1.0), .13, red)
    look((.5, -9.8, 5.8), (0, 0, 4.4), 34, 290)


@sh("n24b")
def _(u, s, d, at):                                              # ゆらしても、ひとかたまり
    studio(BLUE)
    k = .22 * math.sin(s * 13)
    cutbolt(True, 1, k, (-k, 0))
    nut("low", 0, 0, 0, k)
    nut("up", 1.74, 0, 0, k)
    look((.8 - .6 * u, -13.0, 5.8), (0, 0, 4.0), 34, 410)


@sh("n25a")
def _(u, s, d, at):                                              # 上から順に、くるくる外れる
    studio(TEAL)
    bolt3((0, 0, 1.4))
    a, b = ease((s - .4) / 1.0), ease((s - 1.3) / 1.0)
    on3(UP3, 2.05 + 6.0 * a, 9 * a)
    on3(LOW3, .9 + 5.6 * b, 9 * b)
    look((1.6 - .8 * u, -13.4, 8.4), (0, 0, 4.0), 34, 430)


@sh("n26a")
def _(u, s, d, at):                                              # 電車が目の前を走りぬける
    studio(TEAL, back=40)
    show(RAIL, True)
    show(TRAIN, True)
    TRAIN.location = (0, 12 - 15 * s, .42 + .015 * math.sin(s * 47))
    look((3.4, -9.5, 2.6), (-.2, 2, 1.6), 30, 420)


@sh("n26b")
def _(u, s, d, at):
    bridge(s, .30)
    look((-1.0 + .6 * u, -18, 6.2), (0, 6, 4.4), 34, 300)


@sh("n26c")
def _(u, s, d, at):                                              # 塔を、下から上へ
    show(GRND, True)
    show(TOW, True)
    TOW.location, TOW.scale, TOW.rotation_euler = (0, 6, 0), (1.25,) * 3, (0, 0, .2 * s)
    look((-1.0 + .8 * u, -12.0, 1.6 + 1.0 * u), (0, 6, 3.6 + 4.6 * ease(u)), 32, 300)


@sh("n27a")
def _(u, s, d, at):                                              # 強くしめたナットも、ゆれるともどる
    studio(RED if s > at["強く"] else BLUE)
    if s > at["強く"]:
        t = s - at["強く"]
        k = .07 * math.sin(s * 42)
        bolt3((k, 0, 1.6))
        on3(HEXN[0], .9 + 1.4 * max(0, t - .5), 4 * max(0, t - .5))
    else:
        bolt3((.07 * math.sin(s * 42), 0, 1.6))
        on3(LOW3, .9)
        on3(UP3, 2.05)
    look((1.4 - .8 * u, -12.4, 7.6), (0, 0, 3.7), 34, 400)


@sh("n27b")
def _(u, s, d, at):                                              # すきまの無い切り口に寄る
    studio(BLUE)
    cutbolt()
    nut("low", 0, 0)
    nut("up", 1.74, 0)
    look((1.2 - .6 * u, -10.0 + 2.8 * ease(u), 5.8), (.5 * u, 0, 4.5), 34, 300 - 110 * u)


@sh("n28a")
def _(u, s, d, at):                                              # 鳥居 → つなぎ目へ
    shrine(3)
    e = ease((s - at["柱の"] + .2) / 1.4)
    look(lerp((.6, -11.5, 2.8), (-1.9, -.4, 5.8), e), lerp((0, 3, 4.2), (-2.6, 3, 5.42), e), 34, 300 - 230 * e)


@sh("n29a")
def _(u, s, d, at):                                              # くさびが 1 つ
    studio(GOLD)
    o = WEDGE[0]
    show(o, True)
    o.location, o.rotation_euler, o.scale = (0, 0, 2.6), (0, 0, .5 - .5 * u), (1.3, 1.3, 1.3)
    look((.6, -9.6, 5.4), (0, 0, 3.4), 34, 300)


@sh("n29b")
def _(u, s, d, at):                                              # 夕方の橋
    bridge(s, .42 - .10 * u)
    sun.data.energy, sun.data.color = 3.0, (1, .62, .34)
    look((-2.4 + 1.6 * u, -17.5, 5.6), (0, 6, 4.3), 34, 300)
