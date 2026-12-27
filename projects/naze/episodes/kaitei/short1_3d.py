"""沈める海底トンネルの場面。海を y=0 でたてに切った形で見せる(箱も手前の壁を外して中を見せる)。大きさの比は分かりやすく変えた想像図。"""
kit()
SP = RNG.random((400, 6))
conc, concd = flat("conc", (.60, .62, .62), .7), flat("concd", (.36, .39, .40), .75)
capm, rubm = flat("capm", (1, .38, .03), .4), flat("rubm", (.03, .03, .035), .6)
seaw, seat = alpha("seaw", (.03, .33, .62), .34, .05, .05), alpha("seat", (.10, .55, .80), .45, .05, .05)
inw, soil, soil2 = flat("inw", (.03, .30, .78), .06, 0, .12), flat("soil", (.34, .22, .11), .95), flat("soil2", (.50, .36, .20), .95)
hull, cabin, roadm, linem = flat("hull", (.62, .07, .03), .35), flat("cabin", (.90, .90, .86), .3), flat("roadm", (.10, .10, .11), .8), flat("linem", (.92, .90, .80), .5, 0, .4)
trainw, winm, stripe = flat("trainw", (.88, .90, .92), .2), flat("winm", (.03, .04, .06), .1), flat("stripe", (.02, .14, .55), .25)
tatami, lampm = flat("tatami", (.52, .58, .22), .85), flat("lampm", (1, .85, .55), .4, 0, 7)
SURF, BED, TB = 6.4, 2.7, .75                                    # 海面・海の底・みぞの底の高さ
LEN, HGT, DEP = 6.0, 1.75, 3.0                                   # 箱の長さ・高さ・奥行き


def ext(name, pts, y0, y1, m, parent=None):
    """(x, z) の輪郭を、y0〜y1 の厚みで。"""
    n = len(pts)
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])) < 0:
        pts = pts[::-1]
    o = mesh(name, [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts],
             [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], m, False)
    o.parent = parent
    return o


# ---- 箱(原点は底のまん中) ----
class Unit:
    def __init__(self, sl=0.0, sr=0.0):
        """sl, sr = 左と右のはしの傾き(上が広いとき正)。"""
        e = self.e = reg(empty("unit"))
        a, b, w = LEN / 2, LEN / 2, .16
        L, H = lambda z: -a - sl * z / HGT, lambda z: b + sr * z / HGT
        for z0, z1 in ((0, .24), (HGT - .24, HGT)):
            ext("u1", [(L(z0), z0), (H(z0), z0), (H(z1), z1), (L(z1), z1)], .3, .3 + DEP, conc, e)
        ext("u2", [(L(0), 0), (H(0), 0), (H(HGT), HGT), (L(HGT), HGT)], .3 + DEP - .2, .3 + DEP, concd, e)
        self.front = ext("u3", [(L(0), 0), (H(0), 0), (H(HGT), HGT), (L(HGT), HGT)], .27, .36, conc, e)
        self.caps = [ext("cap", [(X(z) + q * d, z) for z, d in ((.24, -.14), (.24, -.14 - w), (HGT - .24, -.14 - w), (HGT - .24, -.14))], .30, .3 + DEP - .2, capm, e) for q, X in ((-1, L), (1, H))]
        self.rub = []
        for q, X in ((-1, L), (1, H)):
            r = tube("rub", [(X(z), y, z) for y, z in ((.40, .12), (.3 + DEP - .1, .12), (.3 + DEP - .1, HGT - .12), (.40, HGT - .12), (.40, .10))], .10, rubm, 3)
            r.parent = e
            self.rub.append(r)
        self.water = box((0, .3 + DEP / 2 - .1, 0), (LEN - .6, DEP - .3, 1), inw, 0)
        self.water.parent = e
        self.road = box((0, .3 + DEP / 2 - .1, .27), (LEN, DEP - .4, .05), roadm, 0)
        self.road.parent = e
        self.dash = prisms("dash", [((x, .3 + DEP / 2 - .1, .31), (x + .55, .3 + DEP / 2 - .1, .31), .035) for x in np.arange(-LEN / 2 + .2, LEN / 2 - .4, 1.1)], linem)
        self.dash.parent = e
        self.lamp = [box((x, .3 + DEP - .3, HGT - .34), (.5, .1, .08), lampm, 0) for x in np.arange(-LEN / 2 + .6, LEN / 2, 1.2)]
        for o in self.lamp:
            o.parent = e

    def put(self, x, z, tilt=0.0, cut=True, caps=(1, 1), wet=0.0, road=False, rub=(0, 0), y=0.0, yaw=0.0):
        show(self.e, True)
        self.e.location, self.e.rotation_euler = (x, y, z), (0, tilt, yaw)
        show(self.front, not cut)
        for o, v in zip(self.caps, caps):
            show(o, v)
        for o, v in zip(self.rub, rub):
            show(o, v)
        show(self.water, wet > .02)
        self.water.location.z, self.water.scale = .25 + wet * (HGT - .5) / 2, (1, 1, max(.01, wet * (HGT - .5)))
        for o in [self.road, self.dash] + self.lamp:
            show(o, road)


UN = [Unit() for _ in range(3)]
KEY_, UL, UR = Unit(.55, .55), Unit(0, -.55), Unit(-.55, 0)     # 最後の箱と、その両どなり

# ---- 海(手前の切り口は y=0) ----
WATER = reg(box((0, 9.06, (SURF + TB + HGT) / 2), (60, 18, SURF - TB - HGT), seaw, 0))   # 底は沈めた箱の天井まで。箱の中は水の色にしない
WTOP = reg(mesh("wtop", *grid(120, 40, lambda i, j: (-30 + 60 * i / 119, 18 * j / 39, SURF + .05 * math.sin(i * .9 + j * .6) + .04 * math.sin(j * 1.3 - i * .35))), seat))
_tr = [(-30, BED), (-10.5, BED), (-9.2, TB), (9.2, TB), (10.5, BED), (30, BED), (30, -30), (-30, -30)]
GROUND = reg(ext("ground", _tr, 0, 18, soil))
FLAT = reg(ext("flat", [(-30, BED), (10.5, BED), (13, SURF + .2), (40, SURF + .2), (40, -30), (-30, -30)], 0, 18, soil))      # 右は岸
COVER = reg(ext("cover", [(-10.5, BED), (-9.2, TB), (9.2, TB), (10.5, BED)], .02, 17, soil2))
FISH = []
for i in range(9):
    e = reg(empty("fish"))
    ball(.16, (yel, blu, red)[i % 3], 3, e, (0, 0, 0), (1.7, .5, 1))
    mesh("ft", [(-.22, 0, 0), (-.46, 0, .15), (-.46, 0, -.15)], [(0, 1, 2)], (yel, blu, red)[i % 3], False).parent = e
    FISH.append(e)
BUBS = pool(70, alpha("bw", (.85, .97, 1), .55, .3), 2)


def sea(s, ground=True, fish=True):
    show(WATER, True)
    show(WTOP, True)
    WTOP.location.z = .05 * math.sin(s * 2)
    show(GROUND if ground else FLAT, True)
    if fish:
        for i, e in enumerate(FISH):
            show(e, True)
            q = 1 if i % 2 else -1
            x = ((SP[i, 0] * 16 + s * (.7 + SP[i, 1])) % 16 - 8) * q
            e.location, e.rotation_euler = (x, 3.6 + 3 * SP[i, 2], 3.6 + 2.2 * SP[i, 3] + .08 * math.sin(s * 4 + i)), (0, 0, 0 if q > 0 else PI)


# ---- ドック・船・小物 ----
DOCK = reg(empty("dock"))
box((0, 4, -.2), (14, 12, .4), concd, 0).parent = DOCK
for y in (8.2,):
    box((0, y, 1.6), (14, .5, 3.6), concd, .04).parent = DOCK
for q in (-1, 1):
    box((q * 6.8, 4, 1.6), (.5, 9, 3.6), concd, .04).parent = DOCK
CRANE = reg(empty("crane"))
for x in (-3.4, 3.4):
    prisms("cl", [((x, 7.4, 0), (x, 7.4, 6.4), .13), ((x, -.2, 0), (x, -.2, 6.4), .13), ((x, -.2, 6.4), (x, 7.4, 6.4), .13)], yel).parent = CRANE
prisms("cb", [((-3.6, 3.4, 6.6), (3.6, 3.4, 6.6), .22)], yel).parent = CRANE
HOOK = empty("hook", CRANE, (0, 3.4, 6.4))
prisms("hk", [((0, 0, 0), (0, 0, -1.6), .035), ((-.5, 0, -1.6), (.5, 0, -1.6), .07)], blackm).parent = HOOK
TUG = reg(empty("tug"))
ext("th", [(-1.6, 0), (1.3, 0), (2.0, .85), (-1.7, .75)], -.55, .55, hull, TUG)
box((-.3, 0, 1.15), (1.3, .8, .75), cabin, .06).parent = TUG
box((-.1, -.41, 1.25), (.8, .03, .28), winm, 0).parent = TUG
cyl((-.75, 0, 1.75), .16, .6, yel, 24, None, TUG)
PON = reg(empty("pon"))
for q in (-1, 1):
    box((q * 1.9, 1.8, .22), (1.5, 2.6, .55), yel, .06).parent = PON
    cyl((q * 1.9, 1.0, .72), .28, .8, steel, 28, None, PON).rotation_euler = (0, PI / 2, 0)
WIRE = [reg(cyl((0, 0, 0), .035, 1, blackm, 10)) for _ in range(2)]
SHIN = []
for i in range(5):
    e = reg(empty("shin"))
    box((0, 0, .62), (2.44, .9, .95), trainw, .16).parent = e
    box((0, -.46, .42), (2.44, .02, .12), stripe, 0).parent = e
    for k in range(6):
        box((-.95 + .38 * k, -.46, .78), (.22, .02, .22), winm, 0).parent = e
    SHIN.append(e)
NOSE = [reg(ball(1, trainw, 4)) for _ in range(2)]
POOLS = []
for i in range(9):
    e = reg(empty("pl"))
    box((0, 0, 0), (2.1, 1.15, .30), white, .03).parent = e
    box((0, 0, .06), (1.9, .95, .24), inw, 0).parent = e
    for y in (-.24, 0, .24):
        box((0, y, .185), (1.85, .02, .01), red, 0).parent = e
    POOLS.append(e)
CARS = []
for i, m in enumerate((red, yel, blu, white)):
    e = reg(empty("cr"))
    box((0, 0, .17), (.85, .42, .20), m, .05).parent = e
    box((-.04, 0, .34), (.44, .36, .18), winm, .05).parent = e
    for x in (-.26, .26):
        cyl((x, 0, .09), .09, .46, blackm, 20, None, e).rotation_euler = (PI / 2, 0, 0)
    CARS.append(e)
TAT = reg(empty("tat"))
box((0, 0, 0), (1.8, .9, .10), tatami, .01).parent = TAT
for q in (-1, 1):
    box((0, q * .42, .01), (1.8, .07, .10), flat("heri", (.03, .10, .05), .8), 0).parent = TAT
WGT = [reg(empty("wgt")) for _ in range(6)]
for e in WGT:
    lathe("wg", [(0, 0), (.42, 0), (.42, .55), (.30, .66), (0, .66)], blackm, 40).parent = e
    tube("wh", [(.16 * math.cos(a), 0, .74 + .13 * math.sin(a)) for a in np.linspace(-.3, PI + .3, 20)], .045, blackm, 2).parent = e
GAPW = reg(box((0, 0, 0), (1, DEP - .3, HGT - .3), inw, 0))
PUMP = reg(empty("pump"))
cyl((0, 0, .3), .34, .6, red, 32, None, PUMP)
box((0, 0, .02), (.9, .7, .08), blackm, .02).parent = PUMP
HOSE = reg(tube("hose", [(0, 0, 0)] * 24, .075, blackm, 3))
DEEP = reg(tube("deep", [(-30, .2, 1.4), (-6, .2, -3.1), (6, .2, -3.1), (25.4, .2, 6.6)], .75, concd, 6))
DEEPI = reg(tube("deepi", [(-30, -.35, 1.4), (-6, -.35, -3.1), (6, -.35, -3.1), (25.4, -.35, 6.6)], .42, lampm, 4))
SHAL = reg(tube("shal", [(-30, .2, 5.4), (-6, .2, 1.7), (6, .2, 1.7), (15.8, .2, 6.6)], .75, conc, 6))
SHALI = reg(tube("shali", [(-30, -.35, 5.4), (-6, -.35, 1.7), (6, -.35, 1.7), (15.8, -.35, 6.6)], .42, lampm, 4))
SAND = pool(120, soil2, 1)


def before(k, s):
    GAPW.scale = (1, 1, 1)
    COVER.scale = (1, 1, 1)


def wires(x, top, z):
    """ポンツーンから箱へ。"""
    show(PON, True)
    PON.location = (x, .2, top)
    for o, q in zip(WIRE, (-1, 1)):
        span(o, (x + q * 1.9, 1.2, top + .5), (x + q * 1.9, 1.2, z + HGT), 1)


def scam(u, x=0.0, y=-13.0, z=5.6, q=3.2, pw=430, dx=.5, tx=None):
    look((x + dx - 2 * dx * u, y, z), (x if tx is None else tx, 0, q), 34, pw)


# ================ 場面 ================
@sh("k1a")
def _(u, s, d, at):                                              # 海の中へ、ぐっともぐる。底にトンネル
    sea(s)
    for i, x in enumerate((-LEN, 0, LEN)):
        UN[i].put(x, TB, caps=(0, 0), road=True)
    drive(s, 3)
    e = ease(s / 1.2)
    look((.6, -15.5 + 3.5 * e, 9.6 - 4.6 * e), (0, 0, 5.4 - 2.6 * e), 34, 500)


def drive(s, n=4, z=TB, v=3.4):
    for i, e in enumerate(CARS[:n]):
        q = 1 if i % 2 else -1
        show(e, True)
        e.location, e.rotation_euler = (((SP[i, 0] * 14 + s * v) % 14 - 7) * q, 1.0 + (.9 if q > 0 else 0), z + .30), (0, 0, 0 if q > 0 else PI)


@sh("k1b")
def _(u, s, d, at):                                              # 箱が、上から下りてきて、おさまる
    sea(s)
    z = TB + 4.6 * (1 - ease(s / 1.5))
    UN[0].put(0, z, wet=.8)
    wires(0, SURF, z)
    scam(u, 0, -14.0, 6.6, 3.5, 460)


@sh("k2a")
def _(u, s, d, at):                                              # 地面の上に、大きな箱
    studio(GOLD, back=6)
    UN[0].put(0, .4, cut=False, y=1, yaw=.5 - .3 * u)
    look((1.0, -14.0, 7.0), (0, 0, 1.0), 34, 480)


@sh("k2b")
def _(u, s, d, at):                                              # ドックの中。クレーンが壁をつり下ろす
    studio(GOLD, back=10, z=-.4)
    show(DOCK, True)
    show(CRANE, True)
    e = ease(s / 1.5)
    HOOK.location = (-.6 + .6 * e, 3.4, 6.4 - 1.6 * e)
    UN[0].put(0, 0, cut=e < .98, y=1.6)
    look((3.0 - 1.4 * u, -14.4, 11.0), (0, 2.4, 1.4), 34, 620)


@sh("k3a")
def _(u, s, d, at):                                              # 長さの矢がのびる
    studio(TEAL, back=6)
    UN[0].put(0, 1.4, cut=False, y=1)
    g = ease((s - .5) / .9)
    arrow2((-LEN / 2, .4, 4.3), (-LEN / 2 + max(.02, LEN * g), .4, 4.3), .10)
    look((.8 - .8 * u, -14.4, 6.2), (0, 0, 2.6), 34, 500)


@sh("k3b")
def _(u, s, d, at):                                              # 新幹線が 5 両、すっとならぶ
    studio(TEAL, back=6)
    UN[0].put(0, 3.6, cut=False, y=1)
    e = ease((s - .1) / 1.0)
    for i, o in enumerate(SHIN):
        show(o, True)
        o.location, o.scale = ((i - 2) * 1.2 + 9 * (1 - e), 0, 1.5), (.485,) * 3
    for o, q in zip(NOSE, (-1, 1)):
        show(o, True)
        o.location, o.scale = (q * 3.0 + 9 * (1 - e), 0, 1.76), (.34, .20, .20)
    look((.6 - .6 * u, -14.4, 6.0), (0, 0, 2.9), 34, 500)


@sh("k4a")
def _(u, s, d, at):                                              # 海の底と、浮いている箱
    sea(s, False)
    z = SURF - 1.35 + .06 * math.sin(s * 2.4)
    UN[0].put(0, z, cut=False)
    scam(u, 0, -14.5, 7.2, 3.9, 480)


@sh("k5a")
def _(u, s, d, at):                                              # 掘るトンネルは、底のずっと下
    sea(s, False)
    show(DEEP, True)
    show(DEEPI, True)
    g = ease((s - at["ずっと"]) / .9)
    arrow2((2.2, -.7, BED), (2.2, -.7, BED - .02 - 4.9 * g), .11, yel)
    e = ease(s / 1.6)
    look((.6, -17.5, 5.8 - 2.6 * e), (0, 0, 3.4 - 3.6 * e), 34, 620)


@sh("k5b")
def _(u, s, d, at):                                              # 引くと、長い坂が見える
    sea(s, False, False)
    show(DEEP, True)
    show(DEEPI, True)
    e = ease(s / 1.8)
    look((15.5 * e, -17.5 - 19 * e, 2.6 + 4.4 * e), (15.5 * e, 0, -.6 + .4 * e), 34, 620 + 1600 * e)


@sh("k6a")
def _(u, s, d, at):                                              # 沈めるトンネルは、底のすぐ下
    sea(s, False)
    show(SHAL, True)
    show(SHALI, True)
    look((.8 - .8 * u, -16.0, 5.4), (0, 0, 2.2), 34, 560)


@sh("k6b")
def _(u, s, d, at):                                              # 深い方と、浅い方をくらべる
    sea(s, False, False)
    for o in (DEEP, DEEPI, SHAL, SHALI):
        show(o, True)
    g = ease((s - .4) / .8)
    for z, x, m in ((8.4, 15.8, yel), (10.2, 25.4, red)):
        arrow2((6, -.6, z), (6 + max(.1, (x - 6) * g), -.6, z), .20, m)
    look((15.8, -36.5 + 1.5 * u, 7.4), (15.8, 0, .8), 34, 2200)


@sh("k7a")
def _(u, s, d, at):                                              # 両はしに、だいだい色のふた
    studio(CREAM, back=6)
    a = ease((s - at["両はしに"]) / .35)
    UN[0].put(0, 1.6, caps=(s > at["両はしに"], s > at["両はしに"] + .15))
    for q, c in zip((-1, 1), UN[0].caps):
        c.location = (q * 3.2 * (1 - a), 0, 0)
    look((1.2 - .8 * u, -13.6, 6.0), (0, 0, 2.3), 34, 460)


@sh("k7b")
def _(u, s, d, at):                                              # 海へ。しずみかけて、ぷかりと浮く
    for c in UN[0].caps:
        c.location = (0, 0, 0)
    sea(s, False)
    t = max(0, s - .5)
    z = SURF - 1.35 + (2.6 * (1 - ease(s / .8)) if s < .8 else -.55 * math.sin((s - .8) * 4) * math.exp(-(s - .8) * 1.4))
    UN[0].put(0, z)
    scam(u, 0, -13.6, 7.0, 4.2, 450)


@sh("k8a")
def _(u, s, d, at):                                              # 船が、綱で引いていく
    sea(s, False)
    x = -2.6 + 1.5 * s
    z = SURF - 1.35 + .05 * math.sin(s * 3)
    UN[0].put(x - 2.6, z, cut=False)
    show(TUG, True)
    TUG.location, TUG.rotation_euler = (x + 4.2, 1.8, SURF - .25 + .06 * math.sin(s * 3 + 1)), (0, .04 * math.sin(s * 3), 0)
    span(WIRE[0], (x + 2.6, 1.8, SURF + .45), (x + .45, 1.8, z + HGT), 1.3)
    for i in range(26):
        t = (SP[i, 0] + s * 1.3) % 1
        put(BUBS[i], (x + 2.5 - 2.6 * t, 1.8 + (SP[i, 1] - .5) * (1 + 2 * t), SURF + .10), .13 * (1 - t))
    look((x + 1.2, -14.6, 9.4), (x + .8, 0, 4.9), 34, 520)


@sh("k9a")
def _(u, s, d, at):                                              # 底に、みぞ
    sea(s, True)
    for i in range(50):
        t = (SP[i, 0] + s * .5) % 1
        put(SAND[i], ((SP[i, 1] - .5) * 15, .3 + SP[i, 2] * 2, TB + .1 + 1.6 * t), .06 * (1 - t))
    e = ease(s / 1.6)
    look((-1.6 + 2.4 * u, -15.0, 6.6 - 1.4 * e), (0, 0, 3.6 - 1.4 * e), 34, 540)


@sh("k10a")
def _(u, s, d, at):                                              # みぞの真上で、待っている
    sea(s)
    z = SURF - 1.35 + .05 * math.sin(s * 3)
    UN[0].put(0, z)
    wires(0, SURF + .55, z)
    scam(u, 0, -14.4, 7.2, 3.6, 470)


@sh("k10b")
def _(u, s, d, at):                                              # 箱の中に、水がたまっていく
    sea(s)
    w_ = .85 * ease(s / 1.6)
    z = SURF - 1.35 - .35 * w_
    UN[0].put(0, z, wet=w_)
    wires(0, SURF + .55, z)
    for i in range(30):
        t = (SP[i, 0] + s * 2) % 1
        put(BUBS[i], (-1.0 + .3 * SP[i, 1], .8 + SP[i, 2], z + HGT - .3 - t * (HGT - .5) * (1 - w_)), .10)
    scam(u, 0, -11.6, 6.8, 5.0, 350)


@sh("k11a")
def _(u, s, d, at):                                              # 中の水が、ゆれる
    studio(BLUE, back=6)
    UN[0].put(0, 1.8, wet=.85 + .03 * math.sin(s * 5))
    look((1.0 - .8 * u, -13.2, 5.8), (0, 0, 2.4), 34, 440)


@sh("k11b")
def _(u, s, d, at):                                              # プールが 9 つ、ぱたぱたならぶ
    studio(BLUE, back=2)
    for i, e in enumerate(POOLS):
        t = (s - .10 * i) / .28
        show(e, t > 0)
        e.location, e.scale = ((i % 3 - 1) * 2.35, (1 - i // 3) * 1.9, 1.0 + 4 * (1 - ease(t))), (1, 1.2, 1)
    look((.8 - .8 * u, -9.6, 9.6), (0, 0, .7), 34, 400)


@sh("k12a")
def _(u, s, d, at):                                              # ワイヤーが、ぴんと張る
    sea(s)
    z = SURF - 1.75 - .25 * u
    UN[0].put(0, z, wet=.85)
    wires(0, SURF, z)
    scam(u, 0, -12.6, 7.2, 4.8, 400)


@sh("k12b")
def _(u, s, d, at):                                              # そろり、そろりと下りる
    sea(s)
    z = SURF - 2.0 - 3.1 * ease(s / 1.9)
    UN[0].put(0, z, wet=.85)
    wires(0, SURF, z)
    for i in range(24):
        t = (SP[i, 0] + s * .9) % 1
        put(BUBS[i], ((SP[i, 1] - .5) * 6, .5 + SP[i, 2] * 2, z + HGT + 2.6 * t), .08 * (1 - t))
    scam(u, 0, -14.4, 6.2, 3.4, 470)


def joint(gap, s, rub=1, wet=(0, .85), x=0.0, **kv):
    """x=つなぎ目の場所。左が先に沈めた箱、右が今の箱。"""
    UN[0].put(x - LEN / 2, TB, rub=(0, 0), wet=wet[0], **kv)
    UN[1].put(x + LEN / 2 + gap, TB, rub=(rub, 0), wet=wet[1], **kv)


@sh("k13a")
def _(u, s, d, at):                                              # 横から、よせていく
    sea(s)
    g = 2.6 * (1 - ease(s / 1.7)) + .5
    joint(g, s)
    wires(LEN / 2 + g, SURF, TB)
    scam(u, .6, -14.6, 5.6, 2.9, 480)


@sh("k13b")
def _(u, s, d, at):
    sea(s)
    joint(.5 - .32 * ease(s / .2), s)
    look((.3, -9.6, 4.2), (.1, 0, 2.0), 34, 260)


@sh("k14a")
def _(u, s, d, at):                                              # まわりは水と魚
    sea(s)
    joint(.18, s)
    look((1.4 - 1.4 * u, -14.6, 6.4), (0, 0, 3.6), 34, 490)


@sh("k14b")
def _(u, s, d, at):                                              # つなぎ目に、寄る。赤い矢が水の行き先
    sea(s)
    joint(.18, s)
    k = .16 * math.sin(s * 8)
    arrow((.09, -.1, TB + HGT + 1.9 + k), (.09, -.1, TB + HGT + .35 + k), .10, red)
    e = ease(s / 1.6)
    look((.4, -11.0 + 3.0 * e, 4.6), (.1, 0, 2.3), 34, 320 - 120 * e)


@sh("k15a")
def _(u, s, d, at):                                              # 箱のはしを正面から。ゴムの輪がぐるり
    studio(TEAL, back=8)
    UN[1].put(0, 1.2, cut=False, rub=(1, 0), y=0, yaw=.95)
    g = ease((s - at["ゴムの"]) / .8)
    UN[1].rub[0].scale = (1, 1, 1)
    UN[1].rub[0].location = (-3.0 * (1 - g), 0, 0)
    look((-1.8 + .6 * u, -11.6, 5.4), (-1.0, -.4, 1.9), 34, 380)


def seal(s, gap, full=1.0, press=0.0):
    """つなぎ目の大写し。full=間の水の量。"""
    sea(s, True, False)
    UN[1].rub[0].location = (0, 0, 0)
    joint(gap, s, 1, (0, .85))
    UN[1].rub[0].scale = (1, 1, 1)
    show(GAPW, full > .02)
    w_ = gap + .24
    h = (HGT - .34)
    GAPW.location, GAPW.scale = (gap / 2, .3 + DEP / 2, TB + .17 + h * full / 2), (w_, 1, max(.02, full * h / (HGT - .3)))


@sh("k16a")
def _(u, s, d, at):                                              # ふたとふたの間の、青い水
    seal(s, .42)
    k = .06 * math.sin(s * 9)
    if s > at["海水が"]:
        arrow((.2, -.5, TB + HGT + 1.6 + k), (.2, -.5, TB + HGT + .25 + k), .09, yel)
    look((.6 - .4 * u, -7.4, 3.2), (.2, 0, 1.75), 34, 190)


@sh("k16b")
def _(u, s, d, at):                                              # ポンプで吸い出す
    f = 1 - ease((s - .6) / 1.3)
    seal(s, .42, f)
    show(PUMP, True)
    PUMP.location, PUMP.scale = (-1.6, .9, TB + .33), (.8, .8, .8)
    show(HOSE, True)
    for i, p in enumerate(HOSE.data.splines[0].points):
        t = i / 23
        p.co = (*(Vector((-1.35, .8, TB + .65)).lerp(Vector((.02, .7, TB + .35)), t) + Vector((0, 0, .30 * math.sin(PI * t)))), 1)
    for i in range(24):
        t = (SP[i, 0] + s * 1.7) % 1
        if s > .5 and f > .05:
            put(BUBS[i], (-1.8 - 1.4 * t, .7 + .2 * SP[i, 1], TB + .7 + .7 * math.sin(PI * t) - .3 * t), .07)
    look((.0, -7.4, 3.2), (-.35, 0, 1.75), 34, 190)


@sh("k17a")
def _(u, s, d, at):                                              # 右の海から、矢が集まる
    sea(s)
    joint(.42, s)
    for i, z in enumerate((.35, .9, 1.45)):
        k = .5 * ((s * 1.6 + i * .3) % 1)
        arrow((LEN + 3.6 - k, -.2, TB + z), (LEN + 1.5 - k, -.2, TB + z), .11, red)
    look((4.6, -13.6, 5.2), (4.0 + .4 * u, 0, 2.5), 34, 450)


@sh("k17b")
def _(u, s, d, at):                                              # ぐいっ、ぐいっとおされる
    e = (ease((s - .25) / .2) + ease((s - .6) / .2) + ease((s - .95) / .2)) / 3
    seal(s, .42 - .30 * e, 0)
    for z in (.45, 1.25):
        arrow((3.6 - .3 * e, -.4, TB + z), (1.6 - .3 * e, -.4, TB + z), .14, red)
    look((.9, -8.6, 3.6), (.7, 0, 1.85), 34, 230)


@sh("k18a")
def _(u, s, d, at):                                              # たたみ 1 枚
    studio(GOLD)
    show(TAT, True)
    TAT.location, TAT.rotation_euler, TAT.scale = (0, 0, 1.2 + 4 * (1 - ease((s - 1.0) / .4))), (0, 0, .35 - .2 * u), (2.3, 2.3, 2.3)
    look((.4, -10.2, 6.6), (0, 0, 1.8), 34, 350)


@sh("k18b")
def _(u, s, d, at):                                              # おもりが、どすどすのる(1 つ 5 トン)
    studio(GOLD)
    show(TAT, True)
    q = .10 * abs(math.sin(s * 26)) * (s < .8)
    TAT.location, TAT.rotation_euler, TAT.scale = (0, 0, 1.2 - q), (0, 0, .15), (2.3, 2.3, 2.3)
    for i, e in enumerate(WGT):
        t = (s - .11 * i) / .16
        show(e, t > 0)
        e.location, e.scale = ((i % 3 - 1) * 1.25, .45 - .95 * (i // 3), 1.32 + 4 * (1 - ease(t))), (1.25,) * 3
    look((.4 - .4 * u, -10.2, 6.2), (0, 0, 1.9), 34, 350)


@sh("k19a")
def _(u, s, d, at):                                              # 黒いゴムが、つぶれる大写し
    e = ease((s - .3) / .6)
    sea(s, True, False)
    joint(.26 - .20 * e, s, 1, (0, .85))
    UN[1].rub[0].scale = (1, 1, 1)
    show(RBIG, True)
    RBIG.location, RBIG.scale = ((.26 - .20 * e) / 2, -.02, TB + HGT - .12), (.14 - .05 * e, .2, .13 + .06 * e)
    RBIG2.location, RBIG2.scale = ((.26 - .20 * e) / 2, -.02, TB + .12), (.14 - .05 * e, .2, .13 + .06 * e)
    show(RBIG2, True)
    look((.3, -5.6, 3.0), (.1, 0, 1.75), 34, 120)


RBIG, RBIG2 = reg(ball(1, rubm, 4)), reg(ball(1, rubm, 4))


@sh("k19b")
def _(u, s, d, at):                                              # 水のつぶが、はね返される
    sea(s, True, False)
    joint(.06, s, 1, (0, .85))
    for o, z in ((RBIG, HGT - .12), (RBIG2, .12)):
        show(o, True)
        o.location, o.scale = (.03, -.02, TB + z), (.09, .2, .19)
    for i in range(36):
        t = (SP[i, 0] + s * 1.2) % 1
        h = 1.7 * abs(2 * t - 1)
        put(BUBS[i], (.03 + (SP[i, 1] - .5) * (.3 + 1.6 * abs(2 * t - 1)), -.15, TB + HGT + .14 + h), .075)
    look((.4 - .5 * u, -6.8, 3.6), (.05, 0, 2.2), 34, 170)


@sh("k20a")
def _(u, s, d, at):                                              # ふたが外れ、明かりがつき、車が走る
    sea(s)
    e = ease((s - at["外せば"]) / .6)
    on = s > at["中は"]
    for i in (0, 1):
        UN[i].put((-LEN / 2, LEN / 2 + .06)[i], TB, caps=(0, 0) if e > .97 else (1, 1), road=on)
        for c in UN[i].caps:
            c.location = (0, 0, -1.6 * e)
    if on:
        drive(s, 4)
    look((.6 - .6 * u, -12.6, 4.8), (0, 0, 2.5), 34, 400)


@sh("k21a")
def _(u, s, d, at):                                              # 最後の箱が、上に来る
    for q in UN:
        for c in q.caps:
            c.location = (0, 0, 0)
    sea(s)
    z = SURF - 1.75
    UN[2].put(0, z, wet=.85)
    wires(0, SURF, z)
    scam(u, 0, -14.4, 7.0, 3.8, 480)


@sh("k21b")
def _(u, s, d, at):                                              # 右にも左にも箱。角がつかえる
    sea(s)
    UN[0].put(-LEN - .05, TB)
    UN[1].put(LEN + .05, TB)
    t = ease((s - .3) / 1.0)
    z = SURF - 1.75 - 2.05 * t + .10 * abs(math.sin(s * 11)) * (t > .97)
    UN[2].put(.22, z, wet=.85, tilt=.03 * (t > .97))
    wires(0, SURF, z)
    if t > .97:
        for q in (-1, 1):
            put(MARK[0 if q < 0 else 1], (q * LEN / 2 + .1, -.1, TB + HGT + .12), .22)
    scam(u, 0, -15.6, 6.2, 3.2, 540)


MARK = pool(2, flat("mark", (1, .06, .03), .4, 0, 4), 3, False)


@sh("k22a")
def _(u, s, d, at):                                              # まっすぐなはしが、ななめに変わる
    studio(CREAM, back=6)
    g = s > at["ななめに"]
    (KEY_ if g else UN[2]).put(0, 1.8)
    look((.6 - .6 * u, -13.4, 5.2), (0, 0, 2.4), 34, 450)


@sh("k22b")
def _(u, s, d, at):                                              # 木のくさびと、同じ形
    studio(CREAM, back=6)
    KEY_.put(0, 3.5)
    show(WDG, True)
    WDG.location = (0, .3, 1.0 + 3 * (1 - ease(s / .4)))
    look((.4 - .4 * u, -13.0, 5.4), (0, 0, 2.7), 34, 450)


WDG = reg(ext("wdg", [(-1.0, 0), (1.0, 0), (1.55, 1.75), (-1.55, 1.75)], 0, 1.2, wood))


@sh("k23a")
def _(u, s, d, at):                                              # くさび形の箱が、すっと入る
    sea(s)
    UL.put(-LEN - .10, TB)
    UR.put(LEN + .10, TB)
    z = TB + 3.4 * (1 - ease(s / 1.7))
    KEY_.put(0, z, wet=.85)
    wires(0, SURF, z)
    look((.6 - .6 * u, -15.2, 6.0), (0, 0, 3.1), 34, 520)


@sh("k23b")
def _(u, s, d, at):                                              # ななめの面が、左右をおす
    sea(s)
    UL.put(-LEN - .04, TB)
    UR.put(LEN + .04, TB)
    KEY_.put(0, TB, wet=.85)
    g = ease((s - .2) / .5)
    for q in (-1, 1):
        arrow((q * 1.2, -.3, TB + .9), (q * (1.3 + 1.7 * g), -.3, TB + .9), .15, red)
    arrow((0, -.3, TB + HGT + 2.2), (0, -.3, TB + HGT + 2.1 - 1.7 * g), .15, yel)
    look((.4 - .4 * u, -13.0, 5.0), (0, 0, 2.5), 34, 420)


@sh("k24a")
def _(u, s, d, at):                                              # 上から見た東京の海。船と、沈んでいく箱
    sea(s)
    UL.put(-LEN - .04, TB)
    UR.put(LEN + .04, TB)
    z = TB + 2.2 * (1 - ease((s - .4) / 1.9))
    KEY_.put(0, z, wet=.85)
    wires(0, SURF, z)
    show(TUG, True)
    TUG.location, TUG.rotation_euler = (4.4, 2.2, SURF - .25 + .05 * math.sin(s * 3)), (0, .03 * math.sin(s * 3), PI)
    e = ease(s / 2.6)
    look((2.4 - 2.0 * e, -17.0 + 2.0 * e, 11.0 - 4.4 * e), (0, 0, 4.4 - 1.0 * e), 34, 600)


@sh("k24b")
def _(u, s, d, at):                                              # つなぎ目の大写し。2 本の線のわずかなずれ
    sea(s, True, False)
    UL.put(-LEN - .04, TB)
    KEY_.put(0, TB + .05)
    for z, m, q in ((TB + HGT, blu, -1), (TB + HGT + .05, yel, 1)):
        x = -LEN / 2 - .55
        bar(m, (x + q * .05, -.05, z), (x + q * (.05 + 1.5 * ease(s / .5)), -.05, z), .022)
    look((-3.3, -4.8 + .4 * u, 3.7), (-3.5, 0, 2.35), 34, 90)


@sh("k25a")
def _(u, s, d, at):                                              # 土がふりつもる
    sea(s)
    for i, x in enumerate((-LEN, 0, LEN)):
        UN[i].put(x, TB, caps=(0, 0), road=True)
    e = ease((s - .5) / 1.0)
    show(COVER, e > .02)
    COVER.location, COVER.scale = (0, 3.0, TB * (1 - max(.02, e))), (1, .82, max(.02, e))
    for i, o in enumerate(SAND):
        t = (SP[i, 0] + s * 1.5) % 1
        if .2 < s < 1.7:
            put(o, ((SP[i, 1] - .5) * 16, .1 + SP[i, 2] * 3, SURF - (SURF - BED) * t), .09)
    scam(u, 0, -14.4, 5.8, 3.0, 480)


@sh("k26a")
def _(u, s, d, at):                                              # トンネルの上に、海
    sea(s)
    COVER.location = (0, 0, 0)
    for i, x in enumerate((-LEN, 0, LEN)):
        UN[i].put(x, TB, caps=(0, 0), road=True)
    drive(s, 4)
    look((-1.0 + 1.6 * u, -15.6, 6.2), (0, 0, 3.6), 34, 520)


@sh("k26b")
def _(u, s, d, at):                                              # 四方から、海の矢がおさえる
    sea(s, True, False)
    joint(.06, s, 1, (0, 0))
    k = .22 * abs(math.sin(s * 6))
    for x in (-2.0, 0, 2.0):
        arrow((x, -.2, TB + HGT + 2.3 - k), (x, -.2, TB + HGT + .5 - k), .14, blu)
    for q in (-1, 1):
        arrow((q * (4.6 - k), -.4, TB + .9), (q * (2.4 - k), -.4, TB + .9), .16, blu)
    look((.5 - .5 * u, -12.2 + 1.4 * u, 4.8), (0, 0, 2.7), 34, 380)


@sh("k27a")
def _(u, s, d, at):                                              # トンネルの中を走る(中から)
    sea(s, True, False)
    for i, x in enumerate((-LEN, 0, LEN)):
        UN[i].put(x, TB, caps=(0, 0), road=True, cut=True)
    drive(s, 4, TB, 6)
    look((-4.6 + 3.2 * s, -4.2, 2.4), (-3.4 + 3.2 * s, 1.4, 1.55), 30, 110)


@sh("k27b")
def _(u, s, d, at):                                              # 引いて、海全体。船が上を通る
    sea(s)
    for i, x in enumerate((-LEN, 0, LEN)):
        UN[i].put(x, TB, caps=(0, 0), road=True)
    drive(s + 2, 4)
    show(TUG, True)
    TUG.location, TUG.rotation_euler = (-4 + 1.6 * s, 2.0, SURF - .25 + .05 * math.sin(s * 3)), (0, .03 * math.sin(s * 3), 0)
    e = ease(s / 3.0)
    look((.2, -10.4 - 6.6 * e, 3.6 + 4.0 * e), (0, 0, 2.2 + 1.9 * e), 34, 330 + 300 * e)
