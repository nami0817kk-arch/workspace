"""雪国の信号の場面。信号は、灯が 3 つ(赤・黄・青)。原点は灯器のまん中、-y を向く。雪は lay(つもった量)で見せる。"""
kit()
SP = RNG.random((400, 6))
bodyg, bodyd, snowm = flat("bodyg", (.42, .45, .47), .5), flat("bodyd", (.16, .17, .18), .6), flat("snowm", (.92, .95, 1), .85, 0, .10)
polem, roadm, linem = flat("polem", (.45, .47, .50), .5, .4), flat("roadm", (.10, .10, .11), .9), flat("linem", (.85, .85, .82), .7)
flake = flat("flake", (.95, .97, 1), .9, 0, .5)
filam, bulbg = glowm("filam", (1, .55, .15), 6), alpha("bulbg", (1, .82, .50), .28, .7)
chipm, boardm = glowm("chipm", (1, .9, .5), 3), flat("boardm", (.02, .16, .07), .6)
heatm, icem = soft("heatm", (1, .22, .04), .34, .9), alpha("icem", (.55, .80, .95), .60, .15, .08)
coilm, clear = glowm("coilm", (1, .15, .02), 0), alpha("clear", (.75, .90, 1), .20, .05, .05)
SKYN, SKYD = flat("skyn", (.20, .26, .36), 1, 0, .5), flat("skyd", (.30, .52, .82), 1, 0, .6)
COLS = ((1, .02, .01), (1, .42, .01), (.01, .75, .42))
watt = glowm("watt", (1, .70, .10), 3)


# ---- 信号 ----
class Sig:
    """vert=縦長、thin=板のように平ら。lay(k, f) で上に k、灯の面に f だけ雪がつく(0〜1)。"""

    def __init__(self, vert=True, thin=False, hood=True, cover=False):
        n = self.n = len(Sig.ALL)
        Sig.ALL.append(self)
        e = self.e = reg(empty("sig"))
        self.b = empty("sb", e)
        self.vert, self.thin = vert, thin
        dp = self.dp = .16 if thin else .62
        w, h = (1.25, 3.5) if vert else (3.5, 1.25)
        P = [(0, 1.12 - 1.12 * i) if vert else (1.12 - 1.12 * i, 0) for i in range(3)]      # 横向きは、右が赤
        self.P = P
        box((0, 0, 0), (w, dp, h), bodyg, .10 if not thin else .05).parent = self.b
        self.m, self.snow, self.hood = [], [], []
        for i, (x, z) in enumerate(P):
            m = glowm(f"lp{n}{i}", COLS[i], .15, .3)
            self.m.append(m)
            o = lathe("lm", [(0, .05), (.26, .035), (.44, 0), (.47, -.02)], m, 40)
            o.parent, o.location, o.rotation_euler = self.b, (x, -dp / 2 - .01, z), (PI / 2, 0, 0)
            tube("lr", [(x + .48 * math.cos(a), -dp / 2 - .02, z + .48 * math.sin(a)) for a in np.linspace(0, 2 * PI, 40)], .035, bodyd).parent = self.b
            if hood:
                a0, a1, N = -.15, PI + .15, 24
                v = [(x + .54 * math.cos(a), y, z + .54 * math.sin(a)) for y in (-dp / 2, -dp / 2 - .62) for a in np.linspace(a0, a1, N)]
                v += [(x + .50 * math.cos(a), y, z + .50 * math.sin(a)) for y in (-dp / 2, -dp / 2 - .62) for a in np.linspace(a0, a1, N)]
                f = [(k, k + 1, N + k + 1, N + k) for k in range(N - 1)] + [(2 * N + k + 1, 2 * N + k, 3 * N + k, 3 * N + k + 1) for k in range(N - 1)] + [(N + k, N + k + 1, 3 * N + k + 1, 3 * N + k) for k in range(N - 1)]
                o = mesh("hd", v, f, bodyd, False)
                o.parent = self.b
                self.hood.append(o)
            s_ = ball(1, snowm, 4, self.b, (x, -dp / 2 - .02, z), (.50, .16, .50))
            self.snow.append(s_)
        self.cap = [ball(1, snowm, 4, self.b, (x, y, z), (.1,) * 3) for x, y, z in ([(-.30, 0, h / 2), (.28, .05, h / 2), (0, -.08, h / 2)] if vert else [(-1.35 + .54 * k, (.05, -.06)[k % 2], h / 2) for k in range(6)])]
        self.hs = [ball(1, snowm, 4, self.b, (x, -dp / 2 - .34, z + .54), (.1,) * 3) for x, z in P] if hood else []
        if cover:
            o = self.cov = mesh("cv", *grid(17, 2, lambda i, j: ((-.66 + 1.32 * i / 16), -dp / 2 - .02 - .50 * math.sin(PI * i / 16) ** .6, -1.72 + 3.44 * j)), clear)
            o.parent = self.b

    ALL = []

    def put(self, p=(0, 0, 0), yaw=0.0, k=1.0, tilt=0.0, on=0, lay=0.0, face=0.0, glow_=1.7, faces=None, hood=True):
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, 0, yaw), (k, k, k)
        self.b.rotation_euler = (-tilt, 0, 0)
        for i, m in enumerate(self.m):
            lit(m, glow_ if i == on else .12, COLS[i] if i == on else tuple(c * .25 + .01 for c in COLS[i]))
        for i, o in enumerate(self.snow):
            f = face if faces is None else faces[i]
            show(o, f > .02)
            o.scale = (.50 * min(1, .35 + f * .75), .05 + .13 * f, .50 * min(1, .35 + f * .75))
        for i, o in enumerate(self.cap):
            show(o, lay > .02)
            o.scale = (.40 * min(1, .5 + lay), max(.05, self.dp / 2 + .08) * min(1, .5 + lay), .33 * lay * (.85 + .3 * SP[i, 0]))
        for o in self.hs:
            show(o, lay > .02 and hood)
            o.scale = (.46 * min(1, .5 + lay), .36 * min(1, .5 + lay), .34 * lay)
        for o in self.hood:
            show(o, hood)


V, HZ, FL, CV = Sig(True), Sig(False), Sig(True, True, False), Sig(True, True, False, True)
FL2 = Sig(True, True, False)

# ---- 柱と腕 ----
POST = reg(prisms("post", [((2.6, .5, -9), (2.6, .5, 2.6), .16)], polem))


def post(arm=0.0):
    show(POST, True)
    bar(polem, (2.6, .5, 1.6), (0, .30, 1.6 - arm), .075)
    bar(polem, (2.6, .5, -.6), (0, .30, -.6 - arm), .06)


# ---- 町・雪 ----
GRD = reg(box((0, 20, -9.15), (240, 120, .3), snowm, 0))
RD = reg(box((0, 40, -8.98), (9, 160, .04), roadm, 0))
WALLN = reg(mesh("walln", [(-300, 90, -60), (300, 90, -60), (300, 90, 200), (-300, 90, 200)], [(0, 1, 2, 3)], SKYN, False))
HS = []
for i in range(10):
    e = reg(empty("hs"))
    q = -1 if i % 2 else 1
    m_ = (flat(f"h{i}", ((.45, .16, .08), (.30, .32, .36), (.55, .42, .25), (.12, .22, .34))[i % 4], .8))
    box((0, 0, 2.2), (6, 6, 4.4), m_, .05).parent = e
    mesh("rf", [(-3.5, -3.4, 4.3), (3.5, -3.4, 4.3), (3.5, 3.4, 4.3), (-3.5, 3.4, 4.3), (0, -3.4, 6.6), (0, 3.4, 6.6)], [(0, 1, 4), (2, 3, 5), (1, 2, 5, 4), (3, 0, 4, 5)], snowm, False).parent = e
    for x in (-1.4, 1.4):
        box((x, -3.02, 2.4), (1.1, .08, 1.3), glowm(f"hw{i}{x}", (1, .62, .20), 3), 0).parent = e
    e.location = (q * (9.5 + 2 * SP[i, 0]), 6 + 9 * (i // 2), -9)
    HS.append(e)
SNOW = pool(260, flake, 1, False)


def town(road=True):
    show(GRD, True)
    show(WALLN, True)
    show(RD, road)
    for e in HS:
        show(e, True)
    sun.data.energy, SKY.default_value = 1.6, .45


def fall(s, n=200, wind=0.0, box_=(6.5, 5, 12), z0=-6.0, front_=0.0, r=.045, sp=2.6):
    """雪。wind=横の速さ、front_=手前から奥へ吹く速さ。"""
    for i in range(n):
        a = SP[i % 400]
        t = (a[0] + s * sp * (.7 + .6 * a[1]) / box_[2]) % 1
        x = ((a[2] + s * wind / box_[0]) % 1 - .5) * box_[0] + .15 * math.sin(s * 2 + i)
        y = ((a[3] + s * front_ / box_[1]) % 1) * box_[1] - box_[1] * .85
        put(SNOW[i], (x, y, z0 + box_[2] * (1 - t)), r * (.5 + a[4]))


# ---- 電球・LED・熱 ----
BULB = reg(empty("bulb"))
lathe("bg", [(.22, -.75), (.24, -.55), (.42, -.25), (.60, .12), (.62, .35), (.50, .66), (.28, .84), (0, .90)], bulbg, 48).parent = BULB
lathe("bs", [(0, -1.35), (.12, -1.33), (.20, -1.2), (.23, -1.15), (.20, -1.1), (.24, -1.05), (.20, -1.0), (.24, -.95), (.20, -.9), (.24, -.75), (0, -.75)], alu, 40).parent = BULB
prisms("bw", [((-.08, 0, -.75), (-.26, 0, .22), .018), ((.08, 0, -.75), (.26, 0, .22), .018)], steel).parent = BULB
tube("fl", [(-.26 + .52 * t, .05 * math.cos(t * 50), .24 + .06 * math.sin(t * 50)) for t in np.linspace(0, 1, 120)], .022, filam, 2).parent = BULB
LEDB = reg(empty("ledb"))
cyl((0, 0, 0), 1.05, .10, boardm, 64, None, LEDB).rotation_euler = (PI / 2, 0, 0)
for k in range(61):
    a, rr = k * 2.39996, .125 * math.sqrt(k)
    ball(.055, chipm, 2, LEDB, (rr * math.cos(a), -.08, rr * math.sin(a)), (1, .7, 1))
HEAT = [reg(ball(1, heatm, 4)) for _ in range(3)]
for o in HEAT:
    o.visible_shadow = False
WAVE = [reg(tube("wv", [(0, 0, 0)] * 24, .045, flat("wvm", (1, .16, .02), .5, 0, 2.5), 2)) for _ in range(5)]


def waves(p, s, k=1.0, n=5, w=.42, h=1.8):
    """ゆらゆら昇る熱。"""
    for i, o in enumerate(WAVE[:n]):
        show(o, k > .05)
        x0 = p[0] + (i - (n - 1) / 2) * w
        o.data.splines[0].points.foreach_set("co", [q for t in np.linspace(0, 1, 24) for q in (x0 + .11 * math.sin(t * 9 - s * 7 + i), p[1], p[2] + h * k * t, 1)])
        o.data.update_tag()


DROP = pool(40, alpha("dropm", (.45, .75, 1), .65, .2, .05), 2)
LUMP = pool(30, snowm, 2)
METER = [reg(box((0, 0, 0), (.62, .3, 1), watt, .03)) for _ in range(2)]
ICE = reg(empty("ice"))
for i in range(7):
    o = cyl(((i - 3) * .19, 0, -.40 - .25 * SP[i, 0]), .015, .8 + .5 * SP[i, 0], icem, 14, .11, ICE)
ball(1, icem, 3, ICE, (0, 0, .10), (.72, .28, .22))
COIL = reg(tube("coil", [(.44 if i % 4 in (1, 2) else -.44, -.13, 1.6 - .2 * (i // 2)) for i in range(32)], .035, coilm, 3))
MAN = Man(flat("polc", (.03, .07, .22), .7), flat("polh", (.03, .06, .18), .5), False)
MANV = [cyl((0, 0, .30), .262, .30, flat("vest", (.75, 1, .05), .5, 0, .5), 28, .24, MAN.b)]
CAR = reg(empty("car"))
box((0, 0, .62), (1.9, 4.2, .62), red, .18).parent = CAR
box((0, .2, 1.12), (1.65, 2.2, .60), winb := flat("winb", (.03, .04, .06), .1), .22).parent = CAR
for x in (-.62, .62):
    ball(.16, flat("hl", (1, .9, .6), .3, 0, 6), 3, CAR, (x, -2.08, .66))
    ball(.13, red, 3, CAR, (x, 2.08, .72))
for x in (-.9, .9):
    for y in (-1.3, 1.35):
        cyl((x, y, .36), .36, .24, blackm, 32, None, CAR).rotation_euler = (0, PI / 2, 0)


def before(k, s):
    lit(coilm, 0, (.35, .10, .06))
    lit(filam, 6, (1, .55, .15))
    lit(chipm, 3, (1, .9, .5))
    POST.location = (0, 0, 0)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


# ================ 場面 ================
@sh("t1a")
def _(u, s, d, at):                                              # 電球の信号が、くるりと新しい信号に
    studio(TEAL, back=6, z=-3.2)
    e = ease((s - .35) / .55)
    (V if e < .5 else FL).put((0, 0, 0), PI * (e if e < .5 else e - 1), 1.05, 0, 2)
    cap((1.6 - .8 * u, -9.6, .8), (0, 0, 0), 470)


@sh("t1b")
def _(u, s, d, at):                                              # 吹雪の町。灯が雪で消えていく
    town()
    post()
    e = ease(s / (d * .85))
    FL.put((0, 0, 0), 0, 1, 0, 0, .8 * e, 1.05 * e)
    fall(s, 260, 3.0, front_=3.5)
    cap((2.4 - .8 * u, -11.0, -1.6), (.5, 0, .3), 420)


@sh("t2a")
def _(u, s, d, at):                                              # 近くで。まっ白
    town()
    post()
    c = at["まっ白"]
    FL.put((0, 0, 0), 0, 1, 0, 0 if s < at["青も"] else 2, .8, 1.05, faces=[1.05 if s > .0 else 0, 1.05, 1.05])
    fall(s, 200, 2.0, front_=3)
    cap((-1.4 + .9 * u, -7.2 + .8 * u, .4), (0, 0, .1), 330)


@sh("t2b")
def _(u, s, d, at):
    town()
    post()
    FL.put((0, 0, 0), 0, 1, 0, 0, .8, 1.05)
    fall(s + 1, 200, 2.0, front_=3)
    cap((-.5, -6.4 - 1.6 * u, .4 - 1.4 * u), (0, 0, .1), 330)


@sh("t3a")
def _(u, s, d, at):                                              # 灯の中から、電球が出てくる
    studio(GOLD, back=6, z=-3.2)
    c = at["電球です"]
    e = ease((s - c + .35) / .5)
    V.put((0, .8, 0), 0, 1.0, 0, 0, 0, 0)
    show(BULB, e > .02)
    BULB.location, BULB.scale, BULB.rotation_euler = (0, -.3 - 2.2 * e, 1.12 - 1.1 * e), (.25 + 1.25 * e,) * 3, (0, 0, 0)
    cap((1.4 - .8 * u, -9.6, .7), (0, 0, .1), 460)


@sh("t3b")
def _(u, s, d, at):                                              # 光って、熱を出す
    studio(GOLD, back=6, z=-3.2)
    show(BULB, True)
    BULB.location, BULB.scale = (0, 0, -.4), (1.75,) * 3
    glow.location, glow.data.energy, glow.data.color = (0, -1.2, 0), 160, (1, .6, .25)
    c = at["熱を"]
    waves((0, -.2, 1.5), s, ease((s - c + .15) / .5), 5, .44, 1.7)
    cap((1.0 - .8 * u, -8.4, .9), (0, 0, .35), 400)


@sh("t4a")
def _(u, s, d, at):                                              # むだに出ていく熱
    studio(RED, back=6, z=-3.2)
    V.put((0, 0, -.4), 0, 1, 0, 0, 0, 0, 2.4)
    waves((0, -.9, .9), s, 1, 5, .30, 1.7)
    cap((1.6 - .8 * u, -9.2, .8), (0, 0, .15), 450)


def melt(s, e, n=26):
    """雪のかたまりが小さくなり、しずくが落ちる。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * 1.1) % 1
        put(DROP[i], (.38 * (a[1] - .5) * 2, -.72 - .06 * a[2], .85 - 3.4 * t * t), (.05 * (1 - .3 * t), .05, .085) if e > .05 else 0)


@sh("t4b")
def _(u, s, d, at):                                              # 雪がとけて、赤が出てくる
    town()
    post()
    e = ease((s - .3) / max(.6, d - .7))
    V.put((0, 0, 0), 0, 1, 0, 0, .75, 0, 2.2, faces=[1.05 * (1 - e), 1.0, 1.0])
    melt(s, e)
    fall(s, 160, 1.5)
    cap((1.2 - .8 * u, -6.6, 1.0), (0, 0, .75), 330)


@sh("t5a")
def _(u, s, d, at):                                              # LED の板
    studio(BLUE, back=6, z=-3.2)
    show(LEDB, True)
    e = ease(s / .45)
    LEDB.location, LEDB.scale, LEDB.rotation_euler = (0, 0, .3), (1.5 * e + .01,) * 3, (0, 0, .5 - .5 * e)
    cap((1.2 - .8 * u, -7.6, .9), (0, 0, .2), 380)


@sh("t5b")
def _(u, s, d, at):                                              # 使う電気。左(電球)が高く、右(LED)が低い
    studio(BLUE, back=6, z=-2.0)
    show(BULB, True)
    show(LEDB, True)
    BULB.location, BULB.scale = (-1.15, 0, 2.6), (.62,) * 3
    LEDB.location, LEDB.scale, LEDB.rotation_euler = (1.15, 0, 2.6), (.62,) * 3, (0, 0, 0)
    g = ease((s - .1) / .6)
    for o, x, h in zip(METER, (-1.15, 1.15), (3.2, .75)):
        show(o, True)
        o.location, o.scale = (x, 0, -2.0 + h * g / 2), (1, 1, max(.01, h * g))
    cap((.8 - .6 * u, -10.6, 1.4), (0, 0, .5), 470)


@sh("t5c")
def _(u, s, d, at):                                              # 熱が消える
    studio(BLUE, back=6, z=-3.2)
    show(LEDB, True)
    LEDB.location, LEDB.scale = (0, 0, -.5), (1.5,) * 3
    waves((0, -.2, 1.2), s, 1 - ease((s - .2) / .6), 5, .44, 1.6)
    cap((.8 - .6 * u, -8.0, .8), (0, 0, .2), 390)


@sh("t6a")
def _(u, s, d, at):                                              # 吹雪がぶつかる
    town()
    post()
    FL.put((0, 0, 0), 0, 1, 0, 0, .3, .30 * ease(s / d))
    fall(s, 260, 4.5, front_=7, sp=3)
    cap((3.0 - .8 * u, -8.6, -.4), (.2, 0, .2), 380)


@sh("t6b")
def _(u, s, d, at):                                              # はりつく(横から寄る)
    town()
    post()
    FL.put((0, 0, 0), 0, 1, 0, 0, .6, .30 + .8 * ease(s / (d * .8)))
    fall(s + 2, 200, 3, front_=6)
    cap((3.2 - .8 * u, -4.8, .9), (0, 0, .6), 280)


@sh("t7a")
def _(u, s, d, at):                                              # 横向きが、くるっと縦へ
    studio(CREAM, back=6, z=-3.2)
    e = ease((s - at["たて長"] + .45) / .5)
    if e < .99:
        HZ.put((0, 0, 0), 0, 1, 0, 0)
        HZ.e.rotation_euler = (0, -PI / 2 * e, 0)
    else:
        V.put((0, 0, 0), 0, 1, 0, 0)
    cap((1.6 - .8 * u, -10.4, .8), (0, 0, 0), 480)


@sh("t8a")
def _(u, s, d, at):                                              # 横向きの、広い屋根
    studio(CREAM, back=6, z=-3.2)
    HZ.put((0, 0, 0), 0, 1, 0, 0)
    g = ease((s - at["屋根が"] + .1) / .5)
    if g > .02:
        arrow2((-1.75, -.2, 1.05), (-1.75 + 3.5 * g, -.2, 1.05), .07, yel)
    cap((.9 - .7 * u, -10.4, 2.8), (0, 0, .15), 480)


@sh("t8b")
def _(u, s, d, at):                                              # どっさり積もる。縦は少し
    studio(CREAM, back=6, z=-3.6)
    e = ease(s / (d * .8))
    HZ.put((0, 0, 1.5), 0, .95, 0, 0, 1.55 * e)
    V.put((0, 0, -1.65), 0, .72, 0, 0, .9 * e)
    fall(s, 200, 0, z0=-4, box_=(6, 2.4, 9), sp=3.5)
    cap((.8 - .6 * u, -12.2, 1.4), (0, 0, .1), 540)


@sh("t9a")
def _(u, s, d, at):                                              # 腕がたわむ
    town()
    c = at["いたむ"]
    w = .25 * ease(s / c) + .55 * ease((s - c + .1) / .3)
    post(w)
    HZ.put((-.6, 0, .5 - w), 0, .95, 0, 0, 1.6)
    HZ.e.rotation_euler = (0, .22 * w, 0)
    fall(s, 160, .5)
    cap((1.6 - .8 * u, -11.6, .2), (.5, 0, .1), 440)


@sh("t10a")
def _(u, s, d, at):
    studio(TEAL, back=6, z=-3.2)
    V.put((0, 0, 0), .9 - .5 * u, 1, 0, 2)
    cap((1.0, -9.6, .9), (0, 0, 0), 460)


@sh("t10b")
def _(u, s, d, at):                                              # 横から見ると、板。くるりと回る
    studio(TEAL, back=6, z=-3.2)
    e = ease(s / (d * .8))
    FL.put((0, 0, 0), 1.75 - 1.45 * e, 1.05, 0, 2)
    cap((.8 - .6 * u, -9.4, .7), (0, 0, 0), 460)


@sh("t11a")
def _(u, s, d, at):                                              # 真横。厚さをくらべる
    studio(GOLD, back=6, z=-3.2)
    V.put((-.9, 0, 0), PI / 2, .92, 0, 0)
    FL.put((1.1, 0, 0), PI / 2, .92, 0, 0)
    g = ease((s - .2) / .4)
    if g > .5:
        arrow((2.1, -.7, 1.0), (1.35, -.7, 1.0), .08, red)
        arrow((.10, -.7, 1.0), (.85, -.7, 1.0), .08, red)
    cap((.9 - .7 * u, -10.4, .8), (0, 0, 0), 480)


@sh("t11b")
def _(u, s, d, at):                                              # ひさしが、ぽろぽろ落ちる
    studio(GOLD, back=6, z=-3.2)
    V.put((0, 0, 0), -.45, 1.05, 0, 0)
    for i, o in enumerate(V.hood):
        t = max(0, s - .25 - .12 * i)
        o.location = (0, -1.2 * t, -5.5 * t * t)
    cap((1.2 - .8 * u, -9.6, .9), (0, 0, 0), 460)


@sh("t11c")
def _(u, s, d, at):                                              # 雪が、乗れずに落ちる
    for o in V.hood:
        o.location = (0, 0, 0)
    studio(GOLD, back=6, z=-3.2)
    FL.put((0, 0, 0), .5, 1.05, 0, 2, .12)
    fall(s, 150, 0, z0=-3, box_=(4, 2.6, 7), sp=3.5, r=.06)
    cap((1.2 - .8 * u, -9.0, 1.6), (0, 0, .2), 450)


@sh("t12a")
def _(u, s, d, at):                                              # 横から。下へかたむく
    studio(BLUE, back=6, z=-3.2)
    e = ease((s - at["下を"] + .1) / .5)
    FL.put((.3, 0, 0), -PI / 2 + .25, 1.05, -.35 * e, 0)
    if e > .1:
        arrow((-.35, -.4, 0), (-.35 - 1.5 * e, -.4, -.62 * e), .08, yel)
    cap((-.6 + .5 * u, -9.6, .7), (0, 0, 0), 460)


@sh("t13a")
def _(u, s, d, at):                                              # 手前から吹きつける
    town()
    post()
    FL.put((0, 0, 0), 0, 1, .30, 0, .1, .35 * ease(s / d))
    fall(s, 260, 1.0, front_=11, sp=1.6, r=.06)
    cap((-2.2 + .6 * u, -9.6, .2), (.2, 0, .1), 400)


@sh("t13b")
def _(u, s, d, at):
    town()
    post()
    FL.put((0, 0, 0), 0, 1, .30, 0, .2, .35 + .75 * ease(s / (d * .7)))
    fall(s + 2, 220, 1.0, front_=10, sp=1.6, r=.05)
    cap((-1.4 + .6 * u, -6.8, .4), (0, 0, .1), 330)


@sh("t14a")
def _(u, s, d, at):                                              # 透明なカバーがかぶさる
    studio(TEAL, back=6, z=-3.2)
    e = ease((s - .1) / .6)
    CV.put((0, 0, 0), -.4, 1.05, 0, 2)
    CV.cov.location = (0, -2.2 * (1 - e), 0)
    cap((1.2 - .8 * u, -9.4, .8), (0, 0, 0), 460)


@sh("t14b")
def _(u, s, d, at):                                              # 雪が、つるんと落ちる
    CV.cov.location = (0, 0, 0)
    studio(TEAL, back=6, z=-3.2)
    CV.put((0, 0, 0), -.4, 1.05, 0, 2)
    for i in range(24):
        a = SP[i]
        t = (a[0] + s * .9) % 1
        x = (a[1] - .5) * .9
        c, n = math.cos(-.4), math.sin(-.4)
        y = -.72 - .1 * a[2]
        put(LUMP[i], (x * c - y * n, x * n + y * c, 1.8 - 4.8 * t * t), (.13, .08, .13))
    cap((1.0 - .8 * u, -9.0, .8), (0, 0, 0), 450)


@sh("t15a")
def _(u, s, d, at):
    town()
    post()
    CV.put((0, 0, 0), 0, 1, 0, 0, .5 + .6 * ease(s / d))
    fall(s, 200, .8)
    cap((1.8 - .6 * u, -9.0, .8), (.2, 0, .3), 380)


@sh("t15b")
def _(u, s, d, at):                                              # 氷のかたまりが落ちる
    town()
    post()
    c = at["なって"]
    t = max(0, s - c)
    e = ease(s / c)
    CV.put((0, 0, 0), 0, 1, 0, 0, 1.1 if t < .01 else .4)
    show(ICE, e > .05)
    ICE.location, ICE.scale, ICE.rotation_euler = (0, -.55 - .8 * t, 1.55 - 6.5 * t * t), (1.0 * max(.05, e),) * 3, (.9 * t, .4 * t, 0)
    fall(s + 2, 160, .8)
    cap((1.5 - .5 * u, -8.4, .4), (.1, 0, .1), 370)


@sh("t16a")
def _(u, s, d, at):                                              # 灯の前に、赤くなる電熱線
    studio(RED, back=6, z=-3.2)
    FL.put((0, 0, 0), 0, 1.05, 0, 2, 0, 0, 1.2)
    show(COIL, True)
    e = ease((s - at["あたためる"] + .25) / .6)
    lit(coilm, 5 * e, (1, .16, .02) if e > .05 else (.35, .10, .06))
    waves((0, -.5, 1.7), s, e * .9, 5, .30, 1.0)
    cap((1.2 - .8 * u, -8.6, .8), (0, 0, .25), 420)


@sh("t17a")
def _(u, s, d, at):                                              # 熱が消える
    studio(BLUE, back=6, z=-3.2)
    e = ease((s - at["なくして"] + .1) / .45)
    show(BULB, e < .5)
    show(LEDB, e >= .5)
    k = abs(1 - 2 * e)
    BULB.location, BULB.scale = (0, 0, -.5), (1.6 * k + .01, 1.6, 1.6)
    LEDB.location, LEDB.scale = (0, 0, -.5), (1.4 * k + .01, 1.4, 1.4)
    waves((0, -.2, 1.2), s, 1 - e, 5, .44, 1.6)
    cap((.8 - .6 * u, -8.4, .8), (0, 0, .3), 400)


@sh("t17b")
def _(u, s, d, at):                                              # LED のうしろで、また熱がともる
    studio(GOLD, back=6, z=-3.2)
    show(LEDB, True)
    LEDB.location, LEDB.scale = (0, 0, -.5), (1.4,) * 3
    c = at["また"]
    e = ease((s - c) / .4)
    show(COIL, True)
    COIL.location, COIL.scale = (0, -.10, -.5), (1.9, 1, .62)
    lit(coilm, 5 * e, (1, .16, .02) if e > .05 else (.35, .10, .06))
    waves((0, -.4, 1.2), s, e, 5, .44, 1.6)
    cap((.8 - .6 * u, -8.4, .8), (0, 0, .3), 400)


@sh("t18a")
def _(u, s, d, at):                                              # 4 つならべる。どれも雪が少しつく
    COIL.location, COIL.scale = (0, 0, 0), (1, 1, 1)
    studio(BLUE, back=6, z=-3.4)
    for o, x, z, f in ((V, -1.05, 1.45, 1), (FL, 1.05, 1.45, .9), (CV, -1.05, -1.45, .0), (FL2, 1.05, -1.45, .55)):
        o.put((x, 0, z), 0, .68, 0, 0, .7 * ease(s / d), 0, 1.7, faces=[.2 * f, f * ease(s / d), f * ease(s / d)])
    fall(s, 200, 0, z0=-4, box_=(6, 2.4, 9), sp=3)
    cap((.8 - .7 * u, -11.4, .7), (0, 0, 0), 520)


def man(s, hit=0.0):
    p = (-.9, -1.3, -4.35)
    MAN.put(p, PI + .35, 1.45, ((2.35, .2), (2.05, .3)), ((.1, .1), (-.1, .1)), .05, (-.05, 0), (-.5, 0))
    x = .55 * math.sin(s * 6) * hit
    bar(woodp, (-1.05, -.95, -2.6), (-.25 + x, -.62, .35), .045)
    bar(blackm, (-.62 + x, -.62, .38), (.15 + x, -.62, .32), .06)


woodp = flat("woodp", (.70, .45, .18), .6)
FLOORS = reg(box((0, 0, -4.5), (60, 40, .3), snowm, 0))


@sh("t19a")
def _(u, s, d, at):                                              # 見上げる人
    show(FLOORS, True)
    show(WALLN, True)
    sun.data.energy, SKY.default_value = 2.0, .5
    post()
    FL.put((0, 0, .6), 0, 1, 0, 0, .8, 1.05)
    MAN.put((-.9, -1.6, -4.35), PI + .4, 1.45, ((.2, .2), (.2, .2)), head=(-.5, 0))
    fall(s, 160, .8, z0=-4.5)
    cap((3.0 - .8 * u, -13.5, -1.2), (0, 0, -1.2), 560)


@sh("t19b")
def _(u, s, d, at):                                              # 長い棒で、雪を落とす
    show(FLOORS, True)
    show(WALLN, True)
    sun.data.energy, SKY.default_value = 2.0, .5
    post()
    e = ease((s - .5) / max(.5, d - .9))
    FL.put((0, 0, .6), 0, 1, 0, 0, .8 * (1 - e), 0, 2, faces=[1.05 * (1 - ease(e * 3 - 1.2)), 1.05 * (1 - ease(e * 3 - .4)), 1.05 * (1 - ease(e * 3))])
    man(s, 1)
    if .05 < e < .98:
        for i in range(30):
            a = SP[i]
            t = (a[0] + s * 1.3) % 1
            put(LUMP[i], ((a[1] - .5) * 1.3, -.5 - .7 * a[2] - .3 * t, .6 - 1.0 * a[3] - 4.2 * t * t), .07 + .11 * a[4])
    cap((2.8 - .8 * u, -13.0, -1.2), (0, 0, -1.0), 550)


@sh("t20a")
def _(u, s, d, at):                                              # 電球と、ゆらめく熱
    studio(GOLD, back=6, z=-3.2)
    show(BULB, True)
    BULB.location, BULB.scale = (0, 0, -.5), (1.7,) * 3
    glow.location, glow.data.energy, glow.data.color = (0, -1.2, 0), 160, (1, .6, .25)
    waves((0, -.2, 1.3), s, 1, 5, .44, 1.6)
    cap((-.9 + .8 * u, -8.6, .8), (0, 0, .3), 400)


@sh("t20b")
def _(u, s, d, at):                                              # 吹雪の中で、赤くともる古い信号
    town()
    post()
    V.put((0, 0, 0), 0, 1, 0, 0, .8, 0, 3, faces=[0, .15, .15])
    glow.location, glow.data.energy, glow.data.color = (0, -1.6, 1.1), 90, (1, .08, .02)
    fall(s, 240, 2.0, front_=2)
    cap((2.0 - .8 * u, -9.4 + 1.0 * u, -.4), (.2, 0, .4), 360)


@sh("t21a")
def _(u, s, d, at):                                              # 車から見える、白い信号
    town()
    post()
    FL.put((0, 0, 0), 0, 1, 0, 0, .8, 1.05)
    fall(s, 260, 1.0, front_=4, box_=(9, 12, 14), z0=-8)
    cap((-1.0 + .5 * u, -19 + 2.0 * u, -6.8), (.6, 0, -2.4), 700)


@sh("t21b")
def _(u, s, d, at):                                              # 車が、ゆっくり止まる
    town()
    post()
    FL.put((0, 0, 0), 0, 1, 0, 0, .8, 1.05)
    show(CAR, True)
    CAR.location, CAR.rotation_euler = (-1.8, -10.5 + 3.2 * ease(s / (d * .7)), -9.0), (0, 0, PI)
    CAR.scale = (1.15,) * 3
    fall(s, 260, .6, box_=(12, 14, 15), z0=-9)
    cap((4.6 - .8 * u, -22.0, -2.6), (-.1, -2, -4.2), 900)
