"""曲がるエスカレーターの場面。らせんは中心が原点。角度 A0(手前の右・下の乗り口)から反時計回りに A1(手前の左・上の降り口)へ上がる。
上から見た道の図では、曲がり方のちがいを大きくしてある。形は想像図。"""
kit()
SP = RNG.random((400, 6))
RI, RO, A0, A1, RISE, DA = 1.55, 2.55, math.radians(-62), math.radians(182), 3.0, .135
treadm, risem, sidem = flat("treadm", (.42, .44, .47), .35, .7), flat("risem", (.16, .17, .19), .4, .6), flat("sidem", (.82, .83, .85), .3)
railm, glassm, yell = flat("railm", (.03, .03, .035), .4), alpha("glassm", (.7, .88, .95), .22, .12, .05), flat("yell", (1, .66, .03), .5)
inm, outm, pin = flat("inm", (1, .36, .03), .35, 0, .5), flat("outm", (.05, .40, 1), .35, 0, .5), flat("pin", (.85, .87, .90), .2, .9)
badm, okm = flat("badm", (1, .05, .03), .4, 0, 1.6), flat("okm", (.10, .85, .20), .4, 0, .8)
rust, brick, irond = flat("rust", (.34, .13, .05), .95), flat("brick", (.30, .16, .11), .9), flat("irond", (.12, .11, .10), .6, .5)
pathm, ghostm = flat("pathm", (.92, .93, .95), .4, 0, .3), flat("ghostm", (1, .75, .10), .4, 0, .6)
FOLK = [Man(flat(f"fk{i % 5}", ((.45, .10, .08), (.08, .22, .45), (.12, .30, .16), (.50, .34, .10), (.30, .14, .36))[i % 5], .8), flat(f"fh{i % 3}", ((.06, .05, .04), (.12, .08, .05), (.05, .06, .09))[i % 3], .7), False) for i in range(6)]


def stepz(a):
    """角度 a の所の、段の面の高さ。両はしは平ら。"""
    t = (a - A0) / (A1 - A0)
    t = max(0, min(1, (t - .10) / .80))
    w = .10
    if t < w:
        v = t * t / (2 * w)
    elif t > 1 - w:
        v = (1 - w) - (1 - t) ** 2 / (2 * w)
    else:
        v = t - w / 2
    return .25 + RISE * v / (1 - w)


def fan(name, r0, r1, da, h, m1, m2, n=6):
    """扇の形の段。角度 0 を中心に、上の面が z=0。"""
    v, f = [], []
    for i in range(n + 1):
        a = da * (i / n - .5)
        for r, z in ((r0, 0), (r1, 0), (r1, -h), (r0, -h)):
            v.append((r * math.cos(a), r * math.sin(a), z))
    for i in range(n):
        for k in range(4):
            f.append((4 * i + k, 4 * i + (k + 1) % 4, 4 * i + 4 + (k + 1) % 4, 4 * i + 4 + k))
    f += [(0, 3, 2, 1), (4 * n, 4 * n + 1, 4 * n + 2, 4 * n + 3)]
    o = mesh(name, v, f, m2, False)
    e = empty(name + "e")
    o.parent = e
    t = []
    q = []
    for i in range(n + 1):
        a = da * (i / n - .5) * .985
        t += [(r * math.cos(a), r * math.sin(a), .004) for r in (r0 + .02, r1 - .02)]
    for i in range(n):
        q.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    mesh(name + "t", t, q, m1, False).parent = e
    b = tube(name + "y", [(r * math.cos(-da * .47), r * math.sin(-da * .47), .008) for r in (r0 + .03, r1 - .03)], .018, yell, 2)
    b.parent = e
    return e


NS = int((A1 - A0) / DA) + 1
STEP = []
_f0 = fan("fan", RI, RO, DA * .985, .24, treadm, risem)
for i in range(NS):
    e = reg(empty("st"))
    if i == 0:
        _f0.parent = e
    else:
        for c0 in _f0.children:
            c = copy(c0)
            c.parent = e
    STEP.append(e)


def band(name, r, z0, z1, m, a0=A0, a1=A1, n=90):
    v, f = [], []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        v += [(r * math.cos(a), r * math.sin(a), stepz(a) + z0), (r * math.cos(a), r * math.sin(a), stepz(a) + z1)]
    for i in range(n):
        f.append((2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1))
    return mesh(name, v, f, m, True)


SPI = reg(empty("spi"))                                          # らせんの本体
for r in (RI - .05, RO + .05):
    band("sk", r, -.62, .03, sidem).parent = SPI
    band("gl", r, .03, .72, glassm).parent = SPI
    tube("hr", [(r * math.cos(a), r * math.sin(a), stepz(a) + .76) for a in np.linspace(A0, A1, 100)], .055, railm, 4).parent = SPI
v, f = [], []
for i in range(91):
    a = A0 + (A1 - A0) * i / 90
    v += [(r * math.cos(a), r * math.sin(a), stepz(a) - .60) for r in (RI - .05, RO + .05)]
mesh("bt", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(90)], sidem, True).parent = SPI
FLR = reg(empty("flr"))                                          # 上の床と柱
for a, z in ((A1, RISE + .25),):
    c, s_ = math.cos(a + .24), math.sin(a + .24)
    o = box((2.05 * c, 2.05 * s_, z - .10), (1.5, 1.0, .2), sidem, .02)
    o.rotation_euler, o.parent = (0, 0, a + .24), FLR
    cyl((2.05 * c, 2.05 * s_, (z - .2) / 2), .11, z - .2, sidem, 28, None, FLR)
SPR = reg(empty("spr"))                                          # さびた昔のらせん(手すりだけ残る)
for r in (RI - .05, RO + .05):
    band("sr", r, -.50, -.04, irond).parent = SPR
    tube("sh", [(r * math.cos(a), r * math.sin(a), stepz(a) + .70) for a in np.linspace(A0, A1, 90)], .035, rust, 3).parent = SPR
    for i in range(24):
        a = A0 + (A1 - A0) * i / 23
        cyl((r * math.cos(a), r * math.sin(a), stepz(a) + .32), .022, .76, irond, 10, None, SPR)


def spiral(s, sp=.30, old=False, z=0.0, rot=0.0, people=()):
    e = SPR if old else SPI
    show(e, True)
    e.location, e.rotation_euler = (0, 0, z), (0, 0, rot)
    if not old:
        show(FLR, True)
        FLR.location, FLR.rotation_euler = (0, 0, z), (0, 0, rot)
    ph = (s * sp / DA) % 1
    for i in range(NS):
        a = A0 + (i + ph) * DA
        if a > A1 - .05:
            show(STEP[i], False)
            continue
        show(STEP[i], True)
        STEP[i].location, STEP[i].rotation_euler = (0, 0, z + stepz(a)), (0, 0, a + rot)
    for j, (k, r) in enumerate(people):                          # k=何段目に乗るか
        n = k + s * sp / DA
        a = A0 + n * DA
        if a < A1 - .1:
            p = (r * math.cos(a + rot), r * math.sin(a + rot), z + stepz(a))
            FOLK[j].put(p, a + rot + PI, .62, ((.1, .3), (.1, .3)))


# ---- まっすぐな段(横から見た図) ----
SQ = []
for i in range(16):
    e = reg(empty("sq"))
    box((0, 0, -.14), (.50, 1.3, .28), risem, .01).parent = e
    box((0, 0, .005), (.49, 1.28, .02), treadm, 0).parent = e
    box((-.23, 0, .017), (.03, 1.28, .01), yell, 0).parent = e
    SQ.append(e)
LNK = [reg(cyl((0, 0, 0), 1, 1, pin, 18)) for _ in range(70)]
PINS = pool(70, pin, 3)
FANB = [reg(fan(f"fb{i}", 3.0, 4.6, .20, .16, treadm, risem)) for i in range(9)]
BOXS = reg(empty("boxs"))
box((0, 0, 0), (1.9, 1.9, .30), risem, .02).parent = BOXS
box((0, 0, .155), (1.86, 1.86, .012), treadm, 0).parent = BOXS
FANL = reg(fan("fl", 1.2, 3.3, .62, .30, treadm, risem, 12))


def wedge(name, L, H, w, m):
    v = [(0, -w / 2, 0), (L, -w / 2, 0), (L, -w / 2, H), (0, w / 2, 0), (L, w / 2, 0), (L, w / 2, H)]
    return mesh(name, v, [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (0, 2, 5, 3)], m, False)


WI, WO_ = reg(wedge("wi", 1, 1, .8, inm)), reg(wedge("wo", 1, 1, .8, outm))
BALL = [reg(ball(.16, pin, 4)) for _ in range(4)]
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.6, .15, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS

# ---- 上から見た道(平らな所=ゆるい、坂=きつい) ----


def planpath(k=1.0, n=240):
    """k=1 で大げさなちがい、0 で円。(x, y, 坂の度合い) を返す。長さはそろえる。"""
    S = np.linspace(0, 1, n)
    sl = np.array([ease((t - .20) / .10) * (1 - ease((t - .70) / .10)) for t in S])
    kap = 1 + k * (1.55 * sl - .62)
    th = np.cumsum(kap) / np.sum(kap) * math.radians(215)
    x, y = np.cumsum(-np.sin(th)), np.cumsum(np.cos(th))
    c = (n / math.radians(215))
    x, y = x / c, y / c
    x, y = x - (x.max() + x.min()) / 2, y - (y.max() + y.min()) / 2
    a = math.radians(-17)
    return [(math.cos(a) * p - math.sin(a) * q, math.sin(a) * p + math.cos(a) * q, w) for p, q, w in zip(x, y, sl)]


PP, PC = planpath(1), planpath(0)
SC_ = 1.65
_i0, _i1 = 60, 180
PA = reg(tube("pa", [(SC_ * p[0], SC_ * p[1], .2) for p in PP[:_i0 + 1]], .13, outm, 5))
PB = reg(tube("pb", [(SC_ * p[0], SC_ * p[1], .2) for p in PP[_i0:_i1 + 1]], .13, inm, 5))
PC_ = reg(tube("pc", [(SC_ * p[0], SC_ * p[1], .2) for p in PP[_i1:]], .13, outm, 5))
CIR = reg(tube("cir", [(SC_ * math.cos(a), SC_ * math.sin(a), .2) for a in np.linspace(0, 2 * PI, 120)], .10, ghostm, 5))
CIR2 = reg(tube("cir2", [(SC_ * math.cos(a), SC_ * math.sin(a), .2) for a in np.linspace(0, 2 * PI, 120)], .035, ghostm, 4))
TBL = reg(box((0, 0, -.02), (5.4, 5.4, .06), pathm, .02))
SHAFT = reg(empty("shaft"))
for x, y, w, d_ in ((-2.2, 1.2, .2, 4.6), (2.2, 1.2, .2, 4.6), (0, 3.4, 4.6, .2)):
    box((x, y, 4.0), (w, d_, 8), brick, 0).parent = SHAFT
for i in range(20):
    box((0, 3.29, .2 + .4 * i), (4.3, .02, .03), irond, 0).parent = SHAFT
    for q in (-1, 1):
        box((q * 2.09, 1.2, .2 + .4 * i), (.02, 4.5, .03), irond, 0).parent = SHAFT
JUNK = []
for i in range(12):
    e = reg(empty("junk"))
    c = copy(_f0.children[0])
    c.data = c.data.copy()
    c.data.materials.clear()
    c.data.materials.append(rust)
    c.parent, c.location = e, (-2.05, 0, 0)
    JUNK.append(e)
RINGS = [reg(tube("rg", [(.55 * math.cos(a), .55 * math.sin(a), 0) for a in np.linspace(0, 2 * PI, 40)], .05, rust, 3)) for _ in range(4)]
GATEB = reg(empty("gateb"))
for q in (-1, 1):
    cyl((q * 1.0, 0, .55), .06, 1.1, irond, 20, None, GATEB)
for z in (.45, .85):
    box((0, 0, z), (2.0, .05, .16), red, .01).parent = GATEB


def before(k, s):
    JUNK[0].scale = (1, 1, 1)
    for m in FOLK:
        m.e.scale = (1, 1, 1)


def cap(p, q, pw=430, lens=34):
    look(p, q, lens, pw)


# ================ 場面 ================
@sh("e1a")
def _(u, s, d, at):
    studio(BLUE, back=8)
    spiral(s, .34, False, 0, .10 * s, ((2, 2.3), (6, 1.85), (9, 2.3), (13, 2.05)))
    cap((1.0 - .8 * u, -13.0, 5.2), (0, 0, 1.75), 560)


@sh("e1b")
def _(u, s, d, at):                                              # 上から
    studio(BLUE, back=8)
    spiral(s + 2, .34, False, 0, .2, ((2, 2.3), (6, 1.85), (9, 2.3)))
    cap((.8 - .5 * u, -8.8, 11.0 - .8 * u), (0, -.2, 1.0), 640)


def straight(s, y=0.0, chain=False):
    ph = (s * 1.3) % 1
    for i in range(16):
        n = i + ph - 4
        x, z = -2.6 + .52 * n, .35 + .30 * n
        show(SQ[i], True)
        SQ[i].location = (x, y, z)
        if chain:
            put(PINS[i], (x, y - .80, z - .16), .075)
            show(LNK[i], True)
            span(LNK[i], (x, y - .80, z - .16), (x + .52, y - .80, z + .14), .035)


@sh("e2a")
def _(u, s, d, at):
    studio(TEAL, back=8)
    straight(s)
    for j, k in enumerate((5, 8, 11)):
        n = k + s * 1.3 - 4
        FOLK[j].put((-2.6 + .52 * n, -.1 + .3 * (j % 2), .36 + .30 * n), PI / 2, .85, ((.1, .3), (.1, .3)))
    cap((.7 - .4 * u, -10.4, 3.0), (.1, 0, 2.2), 480)


@sh("e2b")
def _(u, s, d, at):                                              # くさりが見える
    studio(TEAL, back=8)
    straight(s + 1, 0, True)
    e = ease((s - at["引くだけ"] + .3) / .4)
    if e > .05:
        arrow((-1.5, -1.5, 1.35), (-1.5 + 1.75 * e, -1.5, 1.35 + 1.0 * e), .09, yel)
    cap((.7 - .4 * u, -8.4, 2.9), (.1, 0, 2.0), 460)


@sh("e3a")
def _(u, s, d, at):                                              # 四角が、扇に
    studio(GOLD, back=6)
    c = at["扇の"]
    if s < c:
        show(BOXS, True)
        BOXS.location, BOXS.rotation_euler = (0, 0, 1.6), (.70, 0, .25 * math.sin(s * 2))
    else:
        show(FANL, True)
        k = .8 + .2 * ease((s - c) / .15)
        FANL.scale = (k, k, k)
        a = PI / 2
        FANL.rotation_mode = "ZYX"
        FANL.rotation_euler = (.70, 0, a + .22 * math.sin(s * 2))
        FANL.location = (0, -2.05 * math.cos(.70), 1.6 - 2.05 * math.sin(.70))
        t = ease((s - c - .3) / .3)
        if t > .05:
            arrow2((-.50 * t, -2.2, .72), (.50 * t, -2.2, .72), .055, inm)
            arrow2((-1.15 * t, .2, 2.85), (1.15 * t, .2, 2.85), .055, outm)
    cap((.4 - .4 * u, -7.8, 3.0), (0, 0, 1.75), 430)


@sh("e4a")
def _(u, s, d, at):                                              # 坂の所をさす
    studio(RED, back=8)
    spiral(s, .20, False, 0, .15)
    t = ease((s - at["坂です"] + .15) / .3)
    if t > .05:
        arrow((-1.2, -1.0, 4.9), (-1.2 - .55 * t, .2, 4.9 - 1.9 * t), .12, yel)
    cap((.9 - .5 * u, -12.0, 4.4), (0, 0, 1.75), 540)


def slopes(s, H, t2):
    studio(RED, back=6)
    show(WO_, True)
    show(WI, True)
    WO_.location, WO_.scale = (-1.85, 1.3, .3), (3.7, 1, H)
    WI.location, WI.scale = (-.1, -.5, .3), (1.95, 1, H)
    for i in range(2):
        L, x0, y, m = ((3.7, -1.85, 1.3), (1.95, -.1, -.5))[i] + (None,)
        p = (s * .55 + .2) % 1
        ball_ = BALL[i]
        show(ball_, True)
        ball_.location = (x0 + L * p, y, .3 + H * p + .17)
    if H > 1.2:
        for z in (.33, .30 + H):
            bar(yel, (-1.95, -.95, z), (1.95, -.95, z), .025)
    if t2 > .05:
        arrow((-.75, -1.0, 2.75), (-.75 + .75 * t2, -1.0, 2.75 - .95 * t2), .09, yel)


@sh("e4b")
def _(u, s, d, at):                                              # 同じ高さ・短い道のり
    slopes(s, 1.7 * ease((s - at["同じ"] + .2) / .5) + .02, 0)
    cap((.4 - .3 * u, -8.8, 3.4), (0, 0, 1.45), 440)


@sh("e4c")
def _(u, s, d, at):                                              # だから急
    slopes(s + 3, 1.72, ease((s - at["急な"] + .3) / .25))
    cap((.3 - .3 * u, -8.2, 2.9), (.15, 0, 1.45), 440)


def fans(s, slope, bad, z=.5, n=7):
    """扇の段の列。内(だいだい)と外(青)のくさり。bad=ずれの量。"""
    c0 = (0, -3.55)
    for i in range(n):
        a = PI / 2 + (i - (n - 1) / 2) * -.205
        zz = z + slope * .24 * i
        show(FANB[i], True)
        FANB[i].location, FANB[i].rotation_euler = (c0[0], c0[1], zz), (0, 0, a)
        for r, m, k in ((2.88, inm, 0), (4.72, outm, 1)):
            off = bad * .115 * (i - 3) * (1 if k == 0 else -.0)
            a2 = a - off
            p = (c0[0] + r * math.cos(a2), c0[1] + r * math.sin(a2), zz - .02)
            q = (c0[0] + r * math.cos(a), c0[1] + r * math.sin(a), zz - .02)
            put(PINS[2 * i + k], q, .075)
            if i < n - 1:
                b = a - .205
                b2 = b - bad * .115 * (i + 1 - 3) * (1 if k == 0 else 0)
                w = (c0[0] + r * math.cos(b2), c0[1] + r * math.sin(b2), zz + slope * .24 - .02)
                bar(m, p, w, .05)
            if bad > .05 and k == 0 and abs(i - 3) > 0:
                bar(badm, p, q, .035)


@sh("e5a")
def _(u, s, d, at):                                              # 平らな所。ぴったり
    studio(TEAL, back=8)
    fans(s, 0, 0, .7)
    cap((.5 - .4 * u, -8.2, 7.4), (0, .15, .5), 480)


@sh("e5b")
def _(u, s, d, at):                                              # 坂へ。内がわがずれる
    studio(TEAL, back=8)
    c = at["ずれて"]
    fans(s, ease(s / .8), ease((s - c + .3) / .5), .5)
    cap((.4 - .3 * u, -9.0, 6.6), (0, .15, 1.05), 480)


@sh("e6a")
def _(u, s, d, at):                                              # 昔のらせん
    studio((.13, .10, .08), back=8)
    spiral(s, .16, True, 0, .1 + .05 * s)
    glow.location, glow.data.color, glow.data.energy = (0, -2.5, 4.5), (1, .72, .40), 320
    cap((-.9 + .5 * u, -12.6, 4.6), (0, 0, 1.75), 520)


@sh("e6b")
def _(u, s, d, at):                                              # 入り口はふさがれ、だれも乗れない
    studio((.13, .10, .08), back=8)
    spiral(3, 0, True, 0, .1)
    show(GATEB, True)
    GATEB.location = (1.35, -2.3, 0)
    for j in range(3):
        FOLK[j].put((-.25 - .85 * j, -3.3 - .15 * (j % 2), 0), PI - .7, .95, ((.1, .3), (.1, .3)), head=(.1, .25 * math.sin(s * 2 + j)))
    glow.location, glow.data.color, glow.data.energy = (0, -4.0, 4.5), (1, .72, .40), 320
    cap((.4 - .4 * u, -12.8, 3.8), (0, 0, 1.70), 520)


@sh("e7a")
def _(u, s, d, at):                                              # さびた段が 1 つ、灯りに浮かぶ
    studio((.10, .08, .07), back=6)
    show(JUNK[0], True)
    JUNK[0].location, JUNK[0].rotation_euler, JUNK[0].scale = (0, 0, 1.6), (.75, .1, .5 * s + .2), (2.0, 2.0, 2.0)
    for i in (0, 1):
        show(RINGS[i], True)
        RINGS[i].location, RINGS[i].rotation_euler = (-.75 + 1.5 * i, .5, 2.2 - .5 * i), (1.0 + .3 * s, .4 + i, 0)
    glow.location, glow.data.color, glow.data.energy = (.8, -2.6, 3.4), (1, .80, .50), 200 * ease(s / .7)
    cap((.5 - .4 * u, -7.4, 2.9), (0, 0, 1.7), 300)


@sh("e7b")
def _(u, s, d, at):                                              # 穴の底に、さびた段
    studio((.07, .06, .06), back=10)
    show(SHAFT, True)
    for i, e in enumerate(JUNK):
        a = SP[i]
        show(e, True)
        e.location, e.rotation_euler = (-1.4 + 2.8 * a[0], .2 + 2.1 * a[1], .22 + .55 * a[2]), (.9 * (a[3] - .5), .9 * (a[4] - .5), 6.28 * a[5])
    for i, e in enumerate(RINGS):
        a = SP[20 + i]
        show(e, True)
        e.location, e.rotation_euler = (-1.1 + 2.2 * a[0], .4 + 1.4 * a[1], .55 + .4 * a[2]), (1.2 * a[3], .8 * a[4], 0)
    e = ease((s - .1) / max(.5, d - .5))
    glow.location, glow.data.color, glow.data.energy = (0, -.6, 2.0), (1, .80, .50), 260 * ease(s / .8)
    cap((.3, -7.6 + 1.6 * e, 6.6 - 3.0 * e), (0, 1.0, 3.6 - 2.8 * e), 330)


@sh("e8a")
def _(u, s, d, at):                                              # 考える人と、円
    studio(GOLD, back=8)
    show(CIR, True)
    CIR.location, CIR.rotation_euler, CIR.scale = (.55, .8, 2.7), (PI / 2, 0, .35 * math.sin(s * 1.6)), (.75, .75, .75)
    FOLK[1].put((-1.0, -.6, 0), .5, 1.30, ((.2, .3), (2.3, 1.7)), head=(0, .25 + .1 * math.sin(s * 4)), tilt=(0, .06))
    cap((.4 - .4 * u, -9.4, 2.8), (.05, 0, 2.05), 440)


@sh("e8b")
def _(u, s, d, at):                                              # 円に、ばつ
    studio(GOLD, back=6)
    show(CIR, True)
    CIR.location, CIR.rotation_euler, CIR.scale = (0, 0, 2.05), (PI / 2, 0, 0), (.9, .9, .9)
    t = ease((s - at["やめました"] + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -.5, 2.05), (1.0 + .8 * (1 - t),) * 3
    cap((.5 - .4 * u, -8.8, 2.5), (0, 0, 2.05), 430)


def plan(s, up=0.0, hot=None):
    """上から見た道。立てて見せる。"""
    for o in (PA, PB, PC_):
        show(o, True)
        o.rotation_euler, o.location = (.85, 0, 0), (0, 0, 2.0)


def onplan(t, dz=.0):
    i = min(len(PP) - 1, int(t * (len(PP) - 1)))
    x, y = SC_ * PP[i][0], SC_ * PP[i][1]
    z = .2 + dz
    return (x, y * math.cos(.85) - z * math.sin(.85), 2.0 + y * math.sin(.85) + z * math.cos(.85))


@sh("e9a")
def _(u, s, d, at):                                              # 平らな所=青。ゆるい
    studio(BLUE, back=8)
    plan(s)
    p = onplan(.19 * ease(s / d), .28)
    put(PINS[0], p, .20)
    p = onplan(1 - .19 * ease(s / d), .28)
    put(PINS[1], p, .20)
    cap((.4 - .3 * u, -9.2, 2.8), (0, 0, 2.0), 450)


@sh("e9b")
def _(u, s, d, at):                                              # 坂=だいだい。きつい
    studio(BLUE, back=8)
    plan(s)
    put(PINS[0], onplan(.25 + .50 * ease(s / d), .28), .22)
    cap((.2 - .3 * u, -8.8 + .6 * u, 2.7), (0, 0, 2.05), 450)


@sh("e10a")
def _(u, s, d, at):                                              # 坂でも、ぴったり
    studio(TEAL, back=8)
    c = at["ぴったり"]
    fans(s, 1, 1 - ease((s - c + .35) / .5), .5)
    if s > c + .1:
        for i in range(7):
            a = PI / 2 + (i - 3) * -.205
            t = ease((s - c - .1 - .05 * i) / .15)
            for k, r in enumerate((2.88, 4.72)):
                put(OKB[2 * i + k], (r * math.cos(a), -3.55 + r * math.sin(a), .5 + .24 * i + .06), .115 * t)
    cap((.3 - .3 * u, -9.0, 6.6), (0, .15, 1.05), 480)


OKB = pool(14, okm, 3)


@sh("e11a")
def _(u, s, d, at):                                              # 真上に近い所から。円に見える
    studio(RED, back=8)
    spiral(s, .30, False, 0, .15, ((3, 2.3), (7, 1.85), (11, 2.3)))
    cap((.8 - .5 * u, -7.4, 12.2), (0, -.1, .9), 640)


@sh("e11b")
def _(u, s, d, at):                                              # 円と重ねると、ちがう
    studio(RED, back=8)
    plan(s)
    show(CIR2, True)
    CIR2.rotation_euler, CIR2.location, CIR2.scale = (.85, 0, 0), (0, -.10, 2.08), (.74, .74, .74)
    cap((.4 - .3 * u, -9.0, 2.8), (0, 0, 2.0), 450)


@sh("e12a")
def _(u, s, d, at):                                              # 人が次々と乗る
    studio(GOLD, back=8)
    spiral(s, .34, False, 0, .15, ((0, 2.3), (4, 1.85), (7, 2.3), (10, 2.05), (14, 1.85), (17, 2.3)))
    cap((-.9 + .6 * u, -12.8, 4.4), (0, 0, 1.75), 560)


@sh("e12b")
def _(u, s, d, at):                                              # 近くから
    studio(GOLD, back=8)
    spiral(s + 3, .34, False, 0, .15, ((1, 2.3), (5, 1.85), (8, 2.3)))
    e = ease(s / d)
    cap((2.6 - .8 * e, -10.6 + 1.4 * e, 4.8), (.4 + .3 * e, 0, 1.55), 540)


@sh("e12c")
def _(u, s, d, at):                                              # 上から見た道。青からだいだいに変わる所
    studio(GOLD, back=8)
    plan(s)
    for t in (_i0, _i1):
        p = onplan(t / (len(PP) - 1), .30)
        k = .24 + .05 * math.sin(s * 8)
        put(PINS[t // 60], p, k)
    cap((.4 - .4 * u, -9.0 + .4 * u, 2.8), (0, 0, 2.0), 450)
