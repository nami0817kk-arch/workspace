"""靴ひもの場面。靴はつま先が +x、底が z=0。ちょう結びは、輪を小さく・先を長くすることで、ほどけていく様子を見せる(交差の細かい形は省いた想像図)。"""
kit()
SP = RNG.random((400, 6))
upper, uppd, solem = flat("upper", (.75, .09, .05), .6), flat("uppd", (.45, .04, .02), .7), flat("solem", (.88, .87, .82), .5)
lace, laced, jean, sock = flat("lace", (.95, .93, .86), .6), flat("laced", (.70, .68, .60), .7), flat("jean", (.04, .10, .26), .9), flat("sock", (.85, .85, .82), .9)
darkm, tipm, beltm = flat("darkm", (.02, .015, .015), .9), flat("tipm", (1, .62, .03), .35, 0, .5), flat("beltm", (.05, .055, .06), .8)
la, lb = flat("la", (1, .22, .06), .5), flat("lb", (.05, .38, 1), .5)
hand = flat("hand", (.72, .88, 1), .5, 0, .25)
card, woodl, dustm = flat("card", (.92, .92, .90), .5), flat("woodl", (.62, .36, .14), .7), soft("dust", (.55, .48, .38), .35)


def line(o, pts):
    o.data.splines[0].points.foreach_set("co", [q for p in pts for q in (*p, 1)])


# ---- 靴(足ごと) ----
_x = np.linspace(-2.2, 2.45, 60)
_wd = lambda x: (.62 + .20 * math.exp(-((x - 1.3) / .9) ** 2)) * math.sqrt(max(0, 1 - max(0, (x - 1.35) / 1.1) ** 2.4)) * math.sqrt(max(0, 1 - max(0, (-1.55 - x) / .66) ** 2.2))
_ht = lambda x: (1.72 if x < -.35 else 1.72 - .95 * ease((x + .35) / 2.0) if x < 1.35 else .77 * math.sqrt(max(0, 1 - ((x - 1.35) / 1.12) ** 2.2)))


class Shoe:
    def __init__(self, leg=True):
        e = self.e = reg(empty("shoe"))
        def up(i, j):
            x, a = float(_x[i]), PI * j / 30
            c, s_ = math.cos(a), math.sin(a)
            return (x, _wd(x) * math.copysign(abs(c) ** .62, c), .30 + _ht(x) * s_ ** .72)
        mesh("up", *grid(60, 31, up), upper).parent = e
        pts = [(x, _wd(x) + .07) for x in _x] + [(x, -_wd(x) - .07) for x in _x[::-1]]
        n = len(pts)
        for z0, z1, m in ((0, .30, solem), (.30, .40, uppd)):
            k = 1 if m is solem else .97
            mesh("so", [(x * k, y * k, z0) for x, y in pts] + [(x * k, y * k, z1) for x, y in pts], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], m, False).parent = e
        ball(1, darkm, 4, e, (-1.25, 0, 1.98), (.74, .52, .09))
        tube("col", [(-1.25 + .80 * math.cos(a), .57 * math.sin(a), 2.0) for a in np.linspace(0, 2 * PI, 40)], .11, uppd).parent = e
        for i in range(4):                                       # 上から 3 段はひもが横へわたる
            x, w, v = -.10 + .36 * i, .44, (.10 if i % 2 else -.10)
            top = lambda a, y: .33 + _ht(a) * (1 - (abs(y) / _wd(a)) ** (1 / .31)) ** .36      # 靴の表の高さ
            r = tube("ln", [(x - v * y / w, y, top(x - v * y / w, y)) for y in np.linspace(-w, w, 13)], .055, lace)
            r.parent = e
            for q in (-1, 1):
                ball(.075, alu, 3, e, (x - v * q, q * w, top(x - v * q, w)))
        if leg:
            cyl((-1.25, 0, 2.35), .46, .9, sock, 36, None, e)
            cyl((-1.25, 0, 4.9), .66, 4.6, jean, 40, .92, e)
            tube("hem", [(-1.25 + .67 * math.cos(a), .67 * math.sin(a), 2.66) for a in np.linspace(0, 2 * PI, 36)], .07, jean).parent = e


class Bow:
    """輪 2 つと先 2 本。loop=輪の大きさ(1 → 0 でほどける)、whip=先のしなり、spin=向き(0 で輪が x の向き)。"""

    def __init__(self, r=.062, m=None, kn=.17):
        self.e = reg(empty("bow"))
        self.t = empty("bt", self.e)
        m = m or lace
        self.L = [tube("bl", [(0, 0, 0)] * 26, r, m, 3) for _ in range(2)]
        self.T = [tube("bt", [(0, 0, 0)] * 22, r, m, 3) for _ in range(2)]
        self.K = ball(kn, m, 4, self.t, (0, 0, .08), (1, .8, .72))
        self.tip = [ball(r * 1.25, tipm, 3, self.t, (0, 0, 0), (1, 1, 1)) for _ in range(2)]
        for o in self.L + self.T:
            o.parent = self.t

    def put(self, p, k=1.0, loop=1.0, tail=None, whip=0.0, s=0.0, spin=0.0, rot=(0, 0, 0), drop=.45, kn=1.0, lift=0.0, parent=None):
        show(self.e, True)
        if self.e.parent is not parent:
            self.e.parent = parent
        self.e.location, self.e.rotation_euler, self.e.scale = p, rot, (k, k, k)
        self.t.rotation_euler = (0, 0, spin)
        tail = .95 + (1 - loop) * 1.2 if tail is None else tail
        for q, o in zip((-1, 1), self.L):
            show(o, loop > .06)
            R = 1.05 * loop
            line(o, [(q * R * math.sin(PI * t) * (1 - .08 * math.sin(2 * PI * t)), .36 * loop * math.sin(2 * PI * t) + .10 * math.sin(PI * t), .12 - drop * (R * math.sin(PI * t)) ** 2 + .16 * loop * math.sin(PI * t)) for t in np.linspace(.02, .98, 26)])
        for i, (q, o) in enumerate(zip((-1, 1), self.T)):
            P = []
            for t in np.linspace(0, 1, 22):
                r_ = tail * t
                w = whip * t ** 1.5
                P.append((q * .60 * r_ + w * .55 * math.sin(s * 15 - t * 3.2 + i), -.80 * r_ - w * .15, .10 - drop * .85 * r_ ** 1.6 * (1 - .8 * min(1, whip)) + w * (.45 + .5 * math.sin(s * 15 - t * 3.6 + i * .8)) + lift * t ** 2))
            line(o, P)
            self.tip[i].location = P[-1]
        self.K.scale = (kn, .8 * kn, .72 * kn)


SH, SH2, SH3, SH4 = Shoe(), Shoe(), Shoe(False), Shoe(False)
BW, BW2 = Bow(), Bow()
SLOPE = (0, .42, 0)


def foot(o, b, p=(0, 0, 0), rot=(0, 0, 0), k=1.0, **kw):
    show(o.e, True)
    o.e.location, o.e.rotation_euler, o.e.scale = p, rot, (k, k, k)
    kw.setdefault("spin", PI / 2)
    b.put((-.36, 0, 2.02), rot=SLOPE, parent=o.e, **kw)


# ---- ランニングマシン・いす ----
MILL = reg(empty("mill"))
box((0, 0, -.32), (9, 3.4, .5), blackm, .08).parent = MILL
box((0, 0, -.04), (8.6, 2.6, .08), beltm, 0).parent = MILL
for q in (-1, 1):
    box((0, q * 1.5, .0), (9, .34, .12), alu, .03).parent = MILL
    cyl((3.9, q * 1.5, 2.4), .11, 5, alu, 20, None, MILL)
STRP = [reg(box((0, 0, .005), (.10, 2.6, .02), flat("strp", (.45, .46, .48), .7), 0)) for _ in range(6)]
CHAIR = reg(empty("chair"))
box((0, 0, 0), (3.4, 3.2, .26), woodl, .08).parent = CHAIR
box((-1.7, 0, 2.3), (.24, 3.2, 4.4), woodl, .08).parent = CHAIR
for x in (-1.5, 1.5):
    for y in (-1.4, 1.4):
        box((x, y, -2.9), (.22, .22, 5.6), woodl, .03).parent = CHAIR
SHIN = reg(empty("shin"))
cyl((0, 0, 0), .80, 3.0, jean, 40, .66, SHIN)
THIGH = reg(cyl((0, 0, 0), .92, 3.4, jean, 40))
THIGH.rotation_euler = (0, PI / 2, 0)


def gait(s, f=1.5):
    """1 歩の動き。(前後, 高さ, 傾き, 着地からの秒の割合, ふれ)"""
    t = (s * f) % 1
    if t < .45:                                                  # 地面についたまま、うしろへ
        v = t / .45
        return 1.5 - 3.0 * v, 0, .0 + .35 * max(0, v - .75) * 2, v, .10
    v = (t - .45) / .55
    return -1.5 + 3.0 * ease(v), 1.15 * math.sin(PI * v) ** .8, .55 * math.cos(PI * v) * (1 - .3 * v), -1, .25 + .9 * math.sin(PI * v)


def mill(s, v=6.7):
    show(MILL, True)
    for i, o in enumerate(STRP):
        show(o, True)
        o.location.x = 4.2 - (i * 1.4 + s * v) % 8.4


def walk(s, f=1.5, loop=1.0, **kw):
    x, z, a, v, w = gait(s, f)
    foot(SH, BW, (x, 0, z), (0, a, 0), loop=loop, whip=w * kw.pop("wk", 1), s=s, **kw)
    return x, z, v


# ---- 撮影のカメラ・写真の札 ----
CAMO = reg(empty("camo"))
box((0, 0, 0), (1.9, 1.3, 1.4), blackm, .10).parent = CAMO
lathe("lens", [(0, 0), (.50, 0), (.55, .1), (.55, .9), (.45, .95), (.40, .8), (0, .75)], blackm, 48).parent = CAMO
CAMO.children[-1].rotation_euler, CAMO.children[-1].location = (0, PI / 2, 0), (.95, 0, 0)
_g = ball(.40, flat("lensg", (.03, .10, .30), .05, .3, .4), 4, CAMO, (1.72, 0, 0), (.25, 1, 1))
box((-.2, 0, .82), (.9, .3, .25), blackm, .04).parent = CAMO
ball(.07, red, 3, CAMO, (.3, -.67, .45))
for a in (0, 2.1, 4.2):
    prisms("tri", [((0, 0, -.7), (1.3 * math.cos(a), 1.3 * math.sin(a), -4.2), .07)], alu).parent = CAMO
CARDS = [reg(box((0, 0, 0), (1.15, .03, .78), card, .01)) for _ in range(1)]
for _ in range(89):
    CARDS.append(reg(copy(CARDS[0])))
CARDP = reg(box((0, 0, 0), (1.0, .03, .62), flat("cardp", (.05, .30, .42), .4, 0, .3), .01))
CP = [CARDP] + [reg(copy(CARDP)) for _ in range(89)]

# ---- 太いひもの、結び目のまん中 ----
RA, RB = reg(tube("ra", [(0, 0, 0)] * 40, .24, la, 5)), reg(tube("rb", [(0, 0, 0)] * 40, .24, lb, 5))
RING = reg(tube("ring", [(0, 0, 0)] * 48, .24, lace, 5))
TIPB = reg(cyl((0, 0, 0), .26, .7, tipm, 32))


def core(g, slide=0.0, wig=0.0, s=0.0, sag=0.0):
    """2 本のひもを、1 本の輪がしめている。g=輪のすきま、slide=赤いひもが右へ抜けた長さ。"""
    show(RING, True)
    line(RING, [(.10 * math.sin(a * 2), (.40 + g) * math.cos(a), 1.8 + (.62 + g) * math.sin(a)) for a in np.linspace(0, 2 * PI, 48)])
    for o, q in ((RA, 1), (RB, -1)):
        show(o, True)
        P = []
        for t in np.linspace(0, 1, 40):
            x = -4.5 + (4.5 + (2.0 + slide if q > 0 else 4.6)) * t
            f = max(0, x) if q > 0 else 0
            P.append((x, -.04 * q, 1.8 + q * .26 + wig * f * .42 * math.sin(s * 13 - f * 1.4) - sag * f * f))
        line(o, P)
        if q > 0:
            show(TIPB, True)
            a, b = Vector(P[-2]), Vector(P[-1])
            TIPB.location, TIPB.rotation_euler = b, (0, PI / 2 - math.atan2(b.z - a.z, b.x - a.x), 0)
    return P


WGT = [reg(empty("wgt")) for _ in range(7)]
for e in WGT:
    lathe("wg", [(0, 0), (.50, 0), (.50, .34), (.44, .40), (0, .40)], blackm, 40).parent = e
    tube("wb", [(.505 * math.cos(a), .505 * math.sin(a), .20) for a in np.linspace(0, 2 * PI, 36)], .02, yel).parent = e
KNOB = reg(ball(.62, lace, 5))
COIN = [reg(cyl((0, 0, 0), .34, .07, alu, 48)) for _ in range(3)]
for o in COIN:
    ring_ = tube("cr", [(.30 * math.cos(a), .30 * math.sin(a), .035) for a in np.linspace(0, 2 * PI, 40)], .02, alu)
    ring_.parent = o
MINI = [Bow(.075, lace if i % 2 else lace, .19) for i in range(15)]
MINR = [Bow(.075, la, .19) for i in range(15)]
BIG = Bow(.085, None, .22)
DUST = pool(40, dustm, 2)
BEADS = [reg(ball(.30, glowm(f"bd{i}", (1, .55, .05), 0), 4)) for i in range(2)]

# 引く手(右から先をつまむ)
HAND = reg(empty("hand"))
ball(1, hand, 4, HAND, (1.15, 0, 0), (.72, .34, .58))
cyl((2.4, 0, .05), .38, 1.6, hand, 28, .46, HAND).rotation_euler = (0, PI / 2, 0)
for i, (z, l) in enumerate(((.36, .8), (.12, .9), (-.12, .85), (-.34, .7))):
    tube("fi", [(1.0, -.10, z), (.55, -.22, z * .9), (.55 - l * .45, -.18, z * .55), (.02, -.05, z * .25)], .125, hand, 4).parent = HAND
tube("th", [(1.1, .12, .42), (.6, .26, .42), (.12, .14, .16)], .14, hand, 4).parent = HAND


def before(k, s):
    pass


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


# ================ 場面 ================
@sh("h1a")
def _(u, s, d, at):                                              # ちょう結びが、きゅっとしまる
    studio(TEAL, back=6)
    e = ease(s / .9)
    foot(SH, BW, rot=(0, 0, -.75), loop=.70 + .30 * e, tail=1.35 - .4 * e, kn=1.35 - .35 * e)
    cap((2.6 - .6 * u, -8.2, 5.6), (0, 0, 1.7), 420)


@sh("h1b")
def _(u, s, d, at):                                              # 歩く足。手はどこにも無い
    studio(TEAL, back=7)
    walk(s, 1.5)
    cap((2.6 - 1.0 * u, -12.8, 3.8), (0, 0, 1.9), 540)


@sh("h1c")
def _(u, s, d, at):                                              # 歩くうちに、ほどける
    studio(CREAM, back=7)
    walk(s + .2, 1.7, 1 - ease((s - .1) / max(.5, d - .5)))
    cap((3.0 - 1.0 * u, -11.8, 4.8), (0, 0, 1.7), 520)


@sh("h2a")
def _(u, s, d, at):                                              # 先が、ひとりでに引かれていく
    studio(BLUE, back=6)
    e = ease((s - .3) / max(.6, d - .6))
    foot(SH, BW, rot=(0, 0, -.95), loop=1 - .55 * e, whip=.25, s=s)
    cap((1.8 - .8 * u, -6.6, 4.8), (.3, -.2, 1.5), 380)


@sh("h3a")
def _(u, s, d, at):                                              # 撮影のカメラが下りてくる
    studio(GOLD, back=8)
    show(CAMO, True)
    e = ease(s / .9)
    CAMO.location, CAMO.rotation_euler = (0, 0, 4.2 + 2.5 * (1 - e)), (0, 0, -.95 + .3 * u)
    cap((1.4 - .8 * u, -13.0, 5.2), (0, 0, 2.6), 540)


@sh("h3b")
def _(u, s, d, at):                                              # ランニングマシンの靴と、カメラ
    studio(GOLD, back=8, z=-.6)
    mill(s)
    walk(s, 1.8)
    show(CAMO, True)
    CAMO.location, CAMO.rotation_euler = (-1.9, -3.6, 1.0), (0, 0, 1.0)
    CAMO.scale = (.7,) * 3
    cap((4.6 - 1.2 * u, -14.6, 5.4), (0, -.4, 1.5), 640)


@sh("h4a")
def _(u, s, d, at):                                              # レンズに寄る
    CAMO.scale = (1, 1, 1)
    studio(BLUE, back=7, z=-4.2)
    show(CAMO, True)
    CAMO.location, CAMO.rotation_euler = (0, 0, 1.6), (0, 0, -1.1)
    cap((.9 - .5 * u, -7.2 + .8 * u, 2.3), (.15, 0, 1.6), 380)


@sh("h4b")
def _(u, s, d, at):                                              # 写真が、ものすごい数でふえる
    studio(BLUE, back=12, z=-9)
    n = 90 * ease(s / max(.5, d * .75))
    for i in range(90):
        on = i < n
        show(CARDS[i], on)
        show(CP[i], on)
        if on:
            x, z = (i % 6 - 2.5) * 1.22, 6.2 - (i // 6) * .86
            k = ease((n - i) / 6)
            CARDS[i].location, CP[i].location = (x, 1.5 - 3 * (1 - k), z), (x, 1.47 - 3 * (1 - k), z)
    cap((.8 - .8 * u, -17.0 - 1.5 * u, .6), (0, 0, -.4), 800)


@sh("h5a")
def _(u, s, d, at):                                              # 走り続けても、輪は同じ大きさ
    studio(TEAL, back=8, z=-.6)
    mill(s)
    walk(s, 1.8, wk=.6)
    watch((2.3, -1.0, 6.2), (PI / 2, 0, 0), (s * .33) % .6, .45)
    cap((3.0 - 1.0 * u, -13.4, 4.8), (0, 0, 2.2), 600)


@sh("h6a")
def _(u, s, d, at):                                              # すこし、ずれ始める
    studio(CREAM, back=6)
    e = ease(s / d)
    foot(SH, BW, rot=(0, 0, -.9), loop=1 - .28 * e, whip=.35, s=s)
    cap((1.6 - .4 * u, -6.0, 4.9), (.3, -.2, 1.7), 370)


@sh("h6b")
def _(u, s, d, at):                                              # 1 歩、2 歩でほどけきる
    studio(RED, back=8, z=-.6)
    mill(s)
    t = min(s, 1.72)
    walk(t, 1.3, max(0, .72 - .72 * ease(s / 1.25)))
    for i, o in enumerate(BEADS):
        show(o, True)
        o.location = (1.5 + .95 * i, -1.0, 5.9)
        on = s > .12 + .66 * i
        lit(o.data.materials[0], 2.4 if on else 0, (1, .55, .05) if on else (.10, .06, .05))
    cap((2.6 - 1.0 * u, -13.0, 4.8), (0, 0, 2.4), 600)


def seat(s, amp=.55, loop=1.0):
    """いすにすわって、ひざから下だけふる。"""
    show(CHAIR, True)
    show(THIGH, True)
    CHAIR.location, THIGH.location = (-2.7, .0, 5.9), (-1.6, 0, 6.9)
    a = amp * math.sin(s * 5.2)
    q = Vector((.1, 0, 6.8))                                     # ひざ
    R = lambda x, z: (q.x + x * math.cos(a) + z * math.sin(a), 0, q.z - x * math.sin(a) + z * math.cos(a))
    foot(SH, BW, R(1.25, -6.0), (0, a, 0), loop=loop, whip=.7 * abs(math.cos(s * 5.2)), s=s)


@sh("h7a")
def _(u, s, d, at):                                              # スポットライトの中のちょう結び
    studio((.01, .015, .03), back=6)
    BIG.put((0, 0, 1.6), 1.9, rot=(.9, 0, .3 * math.sin(s * 1.2)), drop=.15)
    glow.location, glow.data.color, glow.data.energy = (0, -2.6, 4.6), (1, .85, .6), 700
    sun.data.energy, SKY.default_value = .6, .2
    cap((.8 - .8 * u, -8.4, 3.2), (0, 0, 1.6), 60)


@sh("h7b")
def _(u, s, d, at):                                              # いすで足をふる
    studio(BLUE, back=9)
    seat(s)
    cap((4.0 - 1.4 * u, -18.5, 5.4), (-.5, 0, 4.6), 820)


@sh("h7c")
def _(u, s, d, at):                                              # ほどけていない
    studio(BLUE, back=9)
    seat(s + .4, .35)
    cap((3.8, -13.0 + 1.0 * u, 4.4), (.7, 0, 2.6), 600)


def stomp(s, o=None, b=None, x=0.0, loop=1.0):
    t = (s * 2.1) % 1
    z = 1.1 * math.sin(PI * min(1, t / .8)) ** 1.2
    foot(o or SH, b or BW, (x, 0, z), (0, 0, 0), loop=loop, whip=.10, s=s)
    return t


@sh("h8a")
def _(u, s, d, at):                                              # その場で足ぶみ
    studio(CREAM, back=7)
    t = stomp(s)
    if s > .3:
        k = (t + .2) % 1
        for i in range(24):
            a = 2 * PI * i / 24
            put(DUST[i], (.1 + 2.6 * math.cos(a) * (1 + .5 * k), 1.1 * math.sin(a) * (1 + .8 * k), .15 + .3 * k), .60 * (1 - k))
    cap((3.0 - 1.2 * u, -12.0, 4.0), (0, 0, 2.0), 540)


@sh("h8b")
def _(u, s, d, at):
    studio(CREAM, back=7)
    stomp(s)
    cap((2.6, -8.6 + .8 * u, 5.2), (.1, 0, 2.0), 450)


@sh("h9a")
def _(u, s, d, at):                                              # ふる足と、ふむ足が、1 つに重なる
    studio(GOLD, back=9)
    e = ease((s - at["そろうと"] + .1) / .45)
    if e < .97:
        a = .5 * math.sin(s * 6)
        x = -2.3 * (1 - e)
        foot(SH, BW, (x + 1.8 * math.sin(a) * .6, 0, 4.6), (0, -a, 0), .72, whip=.6, s=s)
        t = (s * 2.1) % 1
        foot(SH2, BW2, (1.0 * (1 - e), 0, .1 + .8 * math.sin(PI * t) * (1 - e)), (0, 0, 0), .72, whip=.1, s=s)
        if e > .02:
            SH.e.location.z = 4.6 - 4.5 * e
    else:
        walk(s, 1.8, 1 - ease((s - at["ほどけるのです"]) / .8), k=.9)
    cap((2.2 - 1.0 * u, -15.6, 5.4), (0, 0, 3.5), 700)


@sh("h10a")
def _(u, s, d, at):                                              # かかとから、どんと着地
    studio(RED, back=6)
    c = at["着地"]
    t = s - c
    z = 2.2 * (1 - ease(s / c)) if t < 0 else 0
    foot(SH, BW, (0, 0, z), (0, -.28 * (1 - ease((s - c + .05) / .15)), 0), whip=.5 * math.exp(-max(0, t) * 4) if t > 0 else .1, s=s, kn=1 + (.25 * math.exp(-t * 6) if t > 0 else 0))
    if t > 0:
        for i in range(30):
            a = 2 * PI * i / 30
            k = min(1, t / .8)
            put(DUST[i], (.1 + 2.6 * math.cos(a) * (1 + .7 * k), 1.1 * math.sin(a) * (1 + 1.2 * k), .15 + .4 * k), .65 * (1 - k))
    sh_ = .05 * math.exp(-t * 7) * math.sin(t * 60) if t > 0 else 0
    cap((2.6 - .8 * u, -10.4, 3.6 + sh_), (0, 0, 1.6 + sh_), 500)


@sh("h10b")
def _(u, s, d, at):                                              # 結び目に、おもりが 7 つ
    studio(RED, back=6)
    c = at["重さの"]
    n = sum(s > c + .11 * i + .28 for i in range(7))
    show(KNOB, True)
    q = 1 - .035 * n
    KNOB.location, KNOB.scale = (0, 0, .62 * q), (1.15 + .05 * n, 1, q)
    for a, o in ((-1, RA), (1, RB)):
        show(o, True)
        line(o, [(a * (.3 + 4.4 * t), 0, .55 - .30 * min(1, t * 2)) for t in np.linspace(0, 1, 40)])
    for i, e in enumerate(WGT):
        t = s - c - .11 * i
        show(e, t > 0)
        e.location = (0, 0, 1.24 * q + .41 * i + 3.5 * max(0, 1 - (t / .28) ** 2) - .03)
    cap((1.8 - 1.2 * u, -9.6, 3.4), (0, 0, 2.1), 460)


@sh("h11a")
def _(u, s, d, at):                                              # 着地のたびに、まん中のすきまが広がる
    studio(TEAL, back=6)
    n = s * 2.2
    g = .26 * min(1, (int(n) + ease((n % 1) / .3)) / max(1, d * 2.2 - .5))
    j = .10 * math.exp(-(n % 1) * 6)
    core(g, 0, 0, s, .03)
    cap((2.2 - 1.6 * u, -7.4 + .8 * u, 2.9 + j), (0, 0, 1.75 + j), 400)


@sh("h12a")
def _(u, s, d, at):                                              # 光る、ひもの先
    studio(BLUE, back=6)
    foot(SH, BW, rot=(0, 0, -.85), whip=.12, s=s)
    e = ease(s / .9)
    cap((2.2 + .2 * e, -7.6 + 2.6 * e, 5.0 - .9 * e), (.2 + .4 * e, -.3 * e, 1.7 - .1 * e), 390 - 60 * e)


@sh("h12b")
def _(u, s, d, at):                                              # 足がふれて、先がむちのようにはねる
    studio(BLUE, back=7)
    a = .55 * math.sin(s * 6)
    foot(SH, BW, (2.2 * math.sin(a), 0, .5 + 1.6 * (1 - math.cos(a))), (0, -a, 0), whip=1.35, s=s * 1.2, tail=1.4)
    cap((3.0 - .8 * u, -10.0, 4.6), (.2, 0, 2.2), 490)


@sh("h13a")
def _(u, s, d, at):                                              # はねた先が、輪から引き出される
    studio(CREAM, back=6)
    e = ease((s - .3) / max(.5, d - .5))
    core(.26, 1.0 * e, .5, s)
    if s > at["外へ"]:
        arrow((1.0, -.7, 3.2), (1.0 + 1.5 * ease((s - at["外へ"]) / .4), -.7, 3.2), .13, red)
    cap((1.2 - .4 * u, -9.6, 3.2), (.5, 0, 1.9), 450)


@sh("h14a")
def _(u, s, d, at):                                              # 白い手が、ぐい、ぐいと引く
    studio(CREAM, back=6)
    n = s * 1.8
    e = (int(n) + ease((n % 1) / .4)) * .26
    P = core(.26, .2 + e, .0, s)
    show(HAND, True)
    HAND.location, HAND.scale = (2.25 + e, -.10, 2.06), (.95,) * 3
    cap((2.0 - .4 * u, -12.4, 3.4), (1.7, 0, 1.9), 540)


@sh("h15a")
def _(u, s, d, at):                                              # 先が、長くなっていく
    studio(TEAL, back=6)
    e = ease(s / d)
    foot(SH, BW, rot=(0, 0, -.85), loop=1 - .62 * e, tail=.95 + 1.15 * e, whip=.4, s=s)
    cap((2.0 - .4 * u, -7.0, 5.0), (.4, -.3, 1.5), 390)


@sh("h15b")
def _(u, s, d, at):                                              # 引く力の矢が、どんどん太く長く
    studio(TEAL, back=6)
    e = ease(s / d)
    core(.28, .4 + 2.0 * e, .45 + .3 * e, s)
    arrow((-.4, -.8, 3.4), (.4 + 1.9 * e, -.8, 3.4), .09 + .13 * e, red)
    cap((1.2 - .4 * u, -10.4, 3.3), (.7, 0, 2.0), 480)


@sh("h16a")
def _(u, s, d, at):                                              # ぱっと、ほどける
    studio(RED, back=6)
    c = at["一瞬です"]
    e = ease((s - c) / .22)
    foot(SH, BW, rot=(0, 0, -.85), loop=.38 * (1 - e), tail=1.65 + .55 * e, whip=.35 + 1.0 * math.exp(-max(0, s - c) * 3) * (s > c), s=s)
    cap((2.0 - .4 * u, -6.8, 5.0), (.3, -.2, 1.6), 380)


@sh("h17a")
def _(u, s, d, at):                                              # ひもの先に、白い硬貨 3 枚
    studio(GOLD, back=6)
    c = at["1円玉"]
    P = core(.02, .6, 0, s, .045)
    for i, o in enumerate(COIN):
        t = ease((s - c - .22 * i) / .35)
        show(o, t > .01)
        o.location = (2.62 + .02 * i, -.16 - .09 * i, 1.35 - .20 * i + 2.4 * (1 - t))
        o.rotation_euler, o.scale = (PI / 2 - .12, 0, .1), (1.5,) * 3
    cap((2.2 - .6 * u, -8.6, 3.0), (.9, 0, 1.65), 430)


def rack(s, bad, t0, m=None):
    """15 個のちょう結び。bad 個がほどける。"""
    for i in range(15):
        x, z = (i % 3 - 1) * 1.62, 5.2 - (i // 3) * 1.18
        j = (i * 7) % 15
        e = ease((s - t0 - .05 * j) / .35) if j < bad else 0
        L = MINR if e > .5 else MINI
        L[i].put((x, 0, z), .66, loop=1 - e, rot=(1.15, 0, 0), drop=.12, tail=.85 + .5 * e)


@sh("h17b")
def _(u, s, d, at):                                              # 15 回のうち 8 回
    studio(GOLD, back=7, z=-1)
    rack(s, 8, .25)
    cap((.8 - .8 * u, -13.2, 3.4), (0, 0, 2.7), 560)


@sh("h18a")
def _(u, s, d, at):                                              # ぜんぶ、ほどける
    studio(BLUE, back=7, z=-1)
    rack(s, 15, at["全部"])
    cap((-.8 + .8 * u, -13.2, 3.4), (0, 0, 2.7), 560)


def cross(z, q, e, a, b, w=2.0):
    """2 本のひもが、z の高さで 1 回からむ。q=からむ向き。"""
    for k, o in enumerate((a, b)):
        P = []
        for t in np.linspace(-1, 1, 40):
            f = PI * (.5 + .5 * math.tanh(t * 3.2)) * e
            r = .30 * math.exp(-(t * 1.7) ** 4)
            y = (1 if k else -1) * (.30 * math.cos(f))
            P.append((w * t, -r * math.sin(f) * q * (1 if k else -1), z + y + (.25 * t * t * (1 if k else 1))))
        show(o, True)
        line(o, P)


RC, RD = reg(tube("rc", [(0, 0, 0)] * 40, .17, la, 5)), reg(tube("rd", [(0, 0, 0)] * 40, .17, lb, 5))
RE, RF = reg(tube("re", [(0, 0, 0)] * 40, .17, la, 5)), reg(tube("rf", [(0, 0, 0)] * 40, .17, lb, 5))


@sh("h19a")
def _(u, s, d, at):                                              # 1 回めと 2 回め。矢が同じ向き
    studio(CREAM, back=6)
    a, b, c = ease(s / .5), ease((s - at["2回めを"]) / .5), at["同じ"]
    cross(1.0, 1, a, RC, RD)
    if s > at["2回めを"] - .05:
        cross(3.0, 1, b, RE, RF)
    for z in (1.0, 3.0):
        g = ease((s - c) / .4)
        if g > .02:
            arrow((-.9, -.9, z + .85), (-.9 + 1.8 * g, -.9, z + .85), .10, yel)
    cap((1.4 - .9 * u, -10.0, 3.4), (0, 0, 2.3), 470)


@sh("h20a")
def _(u, s, d, at):                                              # 上から見た、ふつうの結び
    studio(TEAL, back=6)
    foot(SH2, BW2, rot=(0, 0, -PI / 2))
    show(SH2.e, True)
    e = ease(s / .9)
    cap((.4 * (1 - e), -7.8 + 1.2 * e, 7.0 + 1.6 * e), (0, -.3, 1.4), 440)


@sh("h20b")
def _(u, s, d, at):                                              # 羽が、くるりとたてを向く
    studio(TEAL, back=6)
    e = ease((s - at["たてを"] + .35) / .5)
    foot(SH2, BW2, rot=(0, 0, -PI / 2), spin=PI / 2 - (PI / 2 - .12) * e, drop=.45 - .30 * e, lift=.0)
    cap((.4 * u, -6.6, 8.6), (0, -.3, 1.4), 440)


@sh("h21a")
def _(u, s, d, at):                                              # 暗い部屋で、ゆっくり回る
    studio((.006, .012, .03), back=6)
    BIG.put((0, 0, 1.7), 1.9, rot=(.8, 0, .5 - .9 * u), spin=.0, drop=.2)
    glow.location, glow.data.color, glow.data.energy = (-1.5, -2.4, 4.4), (.6, .8, 1), 620
    sun.data.energy, SKY.default_value = .5, .2
    cap((-.6 + .6 * u, -8.8, 3.6), (0, 0, 1.6), 50)


@sh("h22a")
def _(u, s, d, at):
    studio(GOLD, back=6)
    core(.26, 1.2 * ease(s / d), .4, s)
    cap((1.2 - .6 * u, -9.4, 3.3), (.5, 0, 1.9), 450)


@sh("h22b")
def _(u, s, d, at):                                              # 足の、ひとふり
    studio(GOLD, back=8)
    c = at["ひとふり"]
    a = -.6 + 1.25 * ease((s - c + .1) / .55)
    foot(SH, BW, (3.0 * math.sin(a), 0, .4 + 2.6 * (1 - math.cos(a))), (0, -a, 0), whip=.3 + 1.1 * (s > c), s=s, tail=1.3, loop=1 - .4 * ease((s - c) / .8))
    cap((3.4 - 1.0 * u, -13.6, 4.2), (.2, 0, 2.6), 600)


@sh("h23a")
def _(u, s, d, at):                                              # 自分の足もとを見おろす
    studio(BLUE, back=8)
    for o, b, x in ((SH3, BW, -1.05), (SH4, BW2, 1.05)):
        foot(o, b, (x, 0, 0), (0, 0, PI / 2 + (.10 if x < 0 else -.10)), spin=.12, drop=.15)
    e = ease(s / 1.0)
    cap((0, -4.6, 9.4 + 1.2 * (1 - e)), (0, .25, 1.0), 480)


@sh("h23b")
def _(u, s, d, at):                                              # かけ直すと、羽が横を向く
    studio(BLUE, back=6)
    e = ease((s - at["逆に"] + .1) / .5)
    foot(SH2, BW2, rot=(0, 0, -PI / 2), spin=.12 + (PI / 2 - .12) * e, drop=.15 + .30 * e, kn=1.2 - .2 * e)
    cap((.4 - .4 * u, -6.6, 8.4), (0, -.3, 1.4), 440)
