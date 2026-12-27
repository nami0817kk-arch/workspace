"""電車の車輪の場面。輪軸(左右の車輪と軸)は、軸が x、進む向きが +y、レールの上の面が z=0。車輪の傾きとずれは大きくした想像図。"""
kit()
SP = RNG.random((400, 6))
stl, stld, axm = flat("stl", (.62, .65, .68), .25, .9), flat("stld", (.30, .32, .35), .4, .8), flat("axm", (.45, .47, .50), .35, .8)
trm, inr, outr = glowm("trm", (.62, .65, .68), 0, .3), flat("inr", (.05, .38, 1), .35, 0, .7), flat("outr", (1, .14, .04), .35, 0, .7)
bodyw, bodyb, winm, dark = flat("bodyw", (.86, .87, .86), .25), flat("bodyb", (.05, .35, .22), .3), flat("winm", (.03, .04, .06), .1), flat("dark", (.05, .055, .06), .6)
cupm, cupd, cupr = flat("cupm", (.90, .89, .84), .7), flat("cupd", (.70, .69, .64), .8), flat("cupr", (.80, .12, .06), .6)
sleep, gravel, silver = flat("sleep", (.38, .33, .27), .85), flat("gravel", (.30, .27, .24), .95), flat("silver", (.72, .74, .76), .3, .6)
skinp, carr = flat("skinp", (.85, .56, .38), .6), flat("carr", (.75, .09, .04), .25)
G, W2, R0, TPR, FL = 1.05, .42, .86, .30, .16                    # 車輪の内がわの位置・幅・内がわの半径・傾き(大げさ)・出っぱり


# ---- 輪軸 ----
class Axle:
    def __init__(self, tpr=TPR, split=False):
        self.tpr = tpr
        e = self.e = reg(empty("ax"))
        s = self.s = empty("spin", e)
        for q in (-1, 1):
            # 断面 (半径, 外へ向かう位置)
            pr = [(0, -.02), (R0 + FL, -.02), (R0 + FL, .08), (R0 + .02, .13), (R0, .15), (R0 - tpr * W2, .15 + W2), (R0 - tpr * W2 - .10, .17 + W2), (.36, .10 + W2), (.34, .22 + W2), (0, .22 + W2)]
            w = lathe("wl", pr, stl, 64)
            w.parent, w.location, w.rotation_euler = s, (q * G, 0, 0), (0, q * PI / 2, 0)
            t = lathe("wt", [(R0 + .004, .16), (R0 - tpr * W2 + .004, .14 + W2)], trm, 64)
            t.parent, t.location, t.rotation_euler = s, (q * G, 0, 0), (0, q * PI / 2, 0)
            for k in range(5):                                   # 回っているのが分かる穴の印
                a = 2 * PI * k / 5
                o = cyl((q * (G + .16 + W2), .56 * math.cos(a), .56 * math.sin(a)), .10, .06, stld, 18, None, s)
                o.rotation_euler = (0, PI / 2, 0)
        o = cyl((0, 0, 0), .15, 2 * G + .2, axm, 32, None, s)
        o.rotation_euler = (0, PI / 2, 0)
        self.band = box((0, 0, .155), (1.1, .07, .03), yel, 0)
        self.band.parent = s

    def rt(self, y):
        """内がわから y の所の半径。"""
        return R0 - self.tpr * (y - .15)

    def put(self, p=(0, 0, 0), yaw=0.0, roll=0.0, spin=0.0, k=1.0, z=None):
        """p は軸の中心の真下のレールの面。"""
        show(self.e, True)
        zc = self.rt(.15 + W2 / 2) if z is None else z
        self.e.location, self.e.rotation_euler, self.e.scale = (p[0], p[1], p[2] + zc * k), (0, roll, yaw), (k, k, k)
        self.s.rotation_euler = (-spin, 0, 0)


AX, AX2 = Axle(), Axle(TPR / 2)
RX = G + .15 + W2 / 2                                            # まっすぐのときのレールの位置


def rail(name, pts, off, m=stld, w=.075, h=.30, dz=0.0):
    """中心線 pts [(x, y)] から横に off ずらしたレール。"""
    P = [np.array(p) for p in pts]
    v, f = [], []
    n = len(P)
    for i in range(n):
        d = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]
        d = d / np.linalg.norm(d)
        c = P[i] + off * np.array([d[1], -d[0]])
        for s_, z in ((-w, 0), (w, 0), (w, -h), (-w, -h)):
            v.append((c[0] + s_ * d[1], c[1] - s_ * d[0], z + dz))
    for i in range(n - 1):
        for k in range(4):
            a, b = 4 * i + k, 4 * i + (k + 1) % 4
            f.append((a, a + 4, b + 4, b))
    f += [(0, 1, 2, 3), (4 * n - 1, 4 * n - 2, 4 * n - 3, 4 * n - 4)]
    return reg(mesh(name, v, f, m, False))


def ties(name, pts, step, w=2.1):
    s_, acc = [], 0
    for i in range(1, len(pts)):
        a, b = np.array(pts[i - 1]), np.array(pts[i])
        acc += np.linalg.norm(b - a)
        if acc >= step:
            acc = 0
            d = (b - a) / np.linalg.norm(b - a)
            c = w * np.array([d[1], -d[0]])
            s_.append(((b[0] - c[0], b[1] - c[1], -.42), (b[0] + c[0], b[1] + c[1], -.42), .16))
    return reg(prisms(name, s_, sleep))


STR = [(0, y) for y in np.linspace(-30, 60, 90)]
RS = [rail("rs", STR, q * RX) for q in (-1, 1)]
TS = ties("ts", STR, 1.0)
RC = 8.0                                                         # カーブの半径(中心は (RC, 0)、左へ入って右に曲がる)
arc_ = lambda a0, a1, n=80: [(RC - RC * math.cos(a), RC * math.sin(a)) for a in np.linspace(a0, a1, n)]
CUR = [(0, y) for y in np.linspace(-24, -.3, 40)] + arc_(0, PI * .75, 110)
RCV = [rail("rcv", CUR, q * RX) for q in (-1, 1)]
TC = ties("tc", CUR, 1.0)
GRV = reg(box((0, 0, -.72), (200, 200, .3), gravel, 0))


def on_curve(d):
    """道のり d の (x, y, 向き)。d<0 はまっすぐ。"""
    if d < 0:
        return 0, d, 0
    a = d / RC
    return RC - RC * math.cos(a), RC * math.sin(a), -a


# ---- 電車(箱) ----
class Tram:
    def __init__(self, m=None):
        e = self.e = reg(empty("tram"))
        m = m or bodyb
        box((0, 0, 1.95), (2.9, 7.0, 2.9), silver, .22).parent = e
        box((0, 0, 1.15), (2.94, 6.8, .34), m, .04).parent = e
        for q in (-1, 1):
            for i in range(4):
                box((q * 1.455, -2.4 + 1.6 * i, 2.35), (.04, 1.05, .95), winm, .03).parent = e
        for q in (-1, 1):
            box((0, q * 3.49, 2.35), (2.2, .06, 1.05), winm, .05).parent = e
            for x in (-.95, .95):
                ball(.14, flat("hdl", (1, .92, .7), .3, 0, 4), 3, e, (x, q * 3.5, 1.2))
        self.ax = []
        for y in (-2.3, 2.3):
            for q in (-1, 1):
                c = cyl((q * 1.2, y, .45), .45, .22, stld, 28, None, e)
                c.rotation_euler = (0, PI / 2, 0)

    def put(self, p, yaw=0.0, k=1.0, roll=0.0):
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, roll, yaw), (k, k, k)


TR = [Tram() for _ in range(3)]
STEERW = reg(empty("steerw"))
tube("sw", [(1.0 * math.cos(a), 0, 1.0 * math.sin(a)) for a in np.linspace(0, 2 * PI, 60)], .11, dark, 5).parent = STEERW
prisms("sp", [((0, 0, 0), (math.cos(a), 0, math.sin(a)), .09) for a in (PI / 2 * 0 + .15, PI - .15, -PI / 2)], dark).parent = STEERW
ball(.26, dark, 4, STEERW, (0, 0, 0), (1, .6, 1))
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.9, .16, .34), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS

# ---- 紙コップ(軸が x。底が -x、口が +x) ----
CL, CA, CB = 2.0, .55, .85                                       # 長さ・底の半径・口の半径
CUP = reg(empty("cup"))
CS = empty("cs", CUP)
o = lathe("cu", [(0, 0), (CA, 0), (CB, CL), (CB + .05, CL + .02), (CB + .05, CL - .06), (CB - .03, CL - .08), (CB - .04, CL - .02), (CA - .04, .06), (0, .06)], cupm, 72)
o.parent, o.rotation_euler, o.location = CS, (0, PI / 2, 0), (-CL / 2, 0, 0)
for k in range(8):
    a = 2 * PI * k / 8
    r0, r1 = CA + (CB - CA) * .22, CA + (CB - CA) * .78
    v = [(-CL / 2 + CL * t, (CA + (CB - CA) * t + .006) * math.cos(a + d), (CA + (CB - CA) * t + .006) * math.sin(a + d)) for t in (.2, .8) for d in np.linspace(-.13, .13, 5)]
    m = mesh("cst", v, [(i, i + 1, 6 + i, 5 + i) for i in range(4)], cupr if k % 2 else bodyb, False)
    m.parent = CS
RB = CB / (CB - CA) * CL                                         # 円すいの頂点から口までの長さ
SLP = math.atan2(CB - CA, CL)
TRA = [reg(tube("tra", [(0, 0, 0)] * 90, .05, m, 2)) for m in (inr, outr)]


def cup(a, c=(0, 0), k=1.0, trail=True):
    """頂点 c のまわりに a だけ回った紙コップ。床は z=0。"""
    show(CUP, True)
    Lm = (RB - CL / 2) * math.cos(SLP)                           # 頂点からコップのまん中までの、床に落とした長さ
    h = (RB - CL / 2) * math.sin(SLP)
    CUP.location = (c[0] + k * Lm * math.cos(a), c[1] + k * Lm * math.sin(a), k * h)
    CUP.rotation_euler, CUP.scale = (0, -SLP, a), (k, k, k)
    CS.rotation_euler = (a * RB * math.cos(SLP) / CB * -1, 0, 0)
    if trail:
        for o, r in zip(TRA, ((RB - CL) * math.cos(SLP) + .05, RB / math.cos(SLP) - .12)):
            show(o, abs(a - A0) > .02)
            o.data.splines[0].points.foreach_set("co", [q for t in np.linspace(A0, a, 90) for q in (c[0] + k * r * math.cos(t), c[1] + k * r * math.sin(t), .03, 1)])


A0 = 0.0
# ---- ほどいた長さの棒・小物 ----
DIFF = reg(empty("diff"))                                        # 車の差動の歯車


def cog(r, n, m, th=.16):
    e = empty("cog", DIFF)
    cyl((0, 0, 0), r, th, m, 48, None, e)
    for i in range(n):
        a = 2 * PI * i / n
        o = box((r * 1.06 * math.cos(a), r * 1.06 * math.sin(a), 0), (r * .22, 2.4 * r / n, th), m, .01)
        o.rotation_euler, o.parent = (0, 0, a), e
    return e


CG = [cog(.55, 14, flat("cgr", (.85, .55, .12), .3, .9)), cog(.40, 10, stl), cog(.40, 10, stl)]
CG[0].rotation_euler = (0, 0, 0)
CG[1].location, CG[2].location = (-.62, 0, .0), (.62, 0, .0)
CWH = []
for q in (-1, 1):
    e = empty("cw", DIFF, (q * 1.75, 0, 0))
    c = cyl((0, 0, 0), .72, .40, flat("tirem", (.03, .03, .033), .8), 44, None, e)
    h = cyl((q * .02, 0, 0), .40, .42, stl, 32, None, e)
    c.rotation_euler = h.rotation_euler = (0, PI / 2, 0)
    for k in range(5):
        a = 2 * PI * k / 5
        o = box((q * .22, .30 * math.cos(a), .30 * math.sin(a)), (.04, .10, .10), dark, 0)
        o.parent = e
    CWH.append(e)
o = cyl((0, 0, 0), .10, 3.2, axm, 24, None, DIFF)
o.rotation_euler = (0, PI / 2, 0)
HANDP = reg(empty("handp"))                                      # 小指
tube("fg", [(0, 0, -1.6), (0, 0, -.4), (.02, 0, .55)], .30, skinp, 8).parent = HANDP
ball(1, skinp, 5, HANDP, (.02, 0, .60), (.30, .30, .36))
ball(1, flat("nail", (.95, .72, .62), .3), 4, HANDP, (.02, -.21, .62), (.19, .12, .24))
PLANE = reg(empty("plane"))
tube("pf", [(-2.3, 0, .10), (-1.2, 0, .02), (1.0, 0, 0), (1.55, 0, 0)], .32, silver, 8).parent = PLANE
ball(1, silver, 4, PLANE, (-2.2, 0, .08), (.6, .22, .24))
ball(1, winm, 4, PLANE, (.15, 0, .34), (.55, .22, .24))
WNG = []
for q in (-1, 1):
    v = [(.75, 0, 0), (-.35, 0, 0), (.45, q * 3.0, .22), (-.10, q * 3.0, .22), (.75, 0, -.09), (-.35, 0, -.09), (.45, q * 3.0, .17), (-.10, q * 3.0, .17)]
    e = empty("wng", PLANE, (.15, q * .22, -.05))
    mesh("wn", v, [(0, 1, 3, 2), (6, 7, 5, 4), (0, 2, 6, 4), (1, 5, 7, 3), (2, 3, 7, 6)], silver, False).parent = e
    WNG.append(e)
mesh("tl", [(-2.6, -1.0, .1), (-2.1, 0, .1), (-2.6, 1.0, .1), (-2.75, 0, .1)], [(0, 1, 2, 3)], silver, False).parent = PLANE
mesh("fn", [(-2.75, 0, .1), (-1.9, 0, .2), (-2.75, 0, 1.0), (-2.5, 0, 1.0)], [(0, 1, 3, 2)], bodyb, False).parent = PLANE
PROP = empty("prop", PLANE, (1.62, 0, 0))
for a in (0, 2 * PI / 3, 4 * PI / 3):
    o = box((0, .62 * math.sin(a), .62 * math.cos(a)), (.05, .16, 1.2), dark, .02)
    o.rotation_euler, o.parent = (-a, 0, 0), PROP
ball(.20, bodyb, 4, PROP)
MAN = Man(flat("coatw", (.78, .80, .80), .7), flat("capm", (.10, .14, .28), .6), False)
SHN = reg(empty("shn"))                                          # 新幹線(-x へ進む)
box((4.2, 0, 1.6), (9, 2.9, 2.6), bodyw, .4).parent = SHN
ball(1, bodyw, 5, SHN, (-.4, 0, 1.55), (3.4, 1.43, 1.30))
ball(1, winm, 4, SHN, (-1.35, 0, 2.18), (.9, .72, .42))
box((4.2, -1.46, 1.35), (9, .03, .36), flat("shb", (.02, .16, .55), .3), 0).parent = SHN
for i in range(9):
    box((.5 + .9 * i, -1.46, 2.02), (.5, .03, .42), winm, 0).parent = SHN
SHR = reg(box((0, 0, -.10), (80, 1.6, .2), stld, 0))
WAVY = reg(tube("wavy", [(0, 0, 0)] * 140, .05, yel, 3))
ARW = pool(1, yel)
LINEP = reg(prisms("lnp", [((x, 0, 0), (x + .7, 0, 0), .03) for x in np.arange(-20, 20, 1.6)], white))


def before(k, s):
    lit(trm, 0, (.62, .65, .68))


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def straight(ground=True):
    for o in RS + [TS]:
        show(o, True)
    show(GRV, ground)
    for o in RS + [TS]:
        o.location.y = 0


def curve():
    for o in RCV + [TC, GRV]:
        show(o, True)


def cross(p, t, k=1.0):
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (p[0], p[1] - 2 * (1 - t), p[2]), (k * (1 + .8 * (1 - t)),) * 3


# ================ 場面 ================
@sh("w1a")
def _(u, s, d, at):                                              # ハンドルに、ばつ
    studio(TEAL, back=6)
    show(STEERW, True)
    STEERW.location, STEERW.rotation_euler, STEERW.scale = (0, 0, 2.0), (0, .5 * math.sin(s * 4), 0), (1.15,) * 3
    cross((0, -.8, 2.0), ease((s - at["ありません"] + .1) / .2), .95)
    cap((.9 - .6 * u, -8.2, 2.6), (0, 0, 2.0), 420)


@sh("w1b")
def _(u, s, d, at):                                              # 電車がカーブを曲がる
    curve()
    d0 = -3 + 6.0 * s
    for i, t in enumerate(TR):
        x, y, a = on_curve(d0 - 7.6 * i)
        t.put((x, y, 0), a)
    cap((-6.5 + 1.0 * u, -13.0, 11.5), (2.6, 2.6, .5), 1700)


@sh("w2a")
def _(u, s, d, at):                                              # 輪軸。1 本の軸
    studio(BLUE, back=6)
    AX.put((0, 0, .8), .45 - .3 * u, spin=0, k=1.15)
    g = ease((s - at["1本の"] + .1) / .4)
    if g > .05:
        arrow2((-.95 * g * 1.15, -.55, 2.45), (.95 * g * 1.15 + .01, -.55, 2.45), .06, yel)
    cap((1.0 - .5 * u, -8.8, 3.6), (0, 0, 1.75), 440)


@sh("w2b")
def _(u, s, d, at):                                              # 同じ速さで回る
    studio(BLUE, back=6)
    AX.put((0, 0, .8), .35, spin=s * 4, k=1.15)
    cap((.9 - .4 * u, -8.4, 3.4), (0, 0, 1.75), 430)


@sh("w3a")
def _(u, s, d, at):
    curve()
    x, y, a = on_curve(-2.5 + 2.5 * s)
    AX.put((x, y, 0), a, spin=2.5 * s / R0)
    cap((-3.6 + .6 * u, -10.0, 7.0), (.8, .6, .4), 1000)


OUTL, INNL = reg(tube("outl", [(0, 0, 0)] * 80, .16, outr, 4)), reg(tube("innl", [(0, 0, 0)] * 80, .16, inr, 4))


def lines(e, strt=0.0):
    """外(赤)と内(青)のレールの線。strt=1 でまっすぐにほどく。"""
    for o, r, x0 in ((OUTL, RC + RX, -1.0), (INNL, RC - RX, 1.0)):
        show(o, e > .02)
        P = []
        L = r * PI / 2
        for t in np.linspace(0, max(.01, e), 80):
            a = t * PI / 2
            p = Vector((RC - r * math.cos(a), r * math.sin(a), .12))
            q = Vector((x0, -4.2 + L * t * .82, .12))
            P.append(p.lerp(q, strt))
        o.data.splines[0].points.foreach_set("co", [c for v in P for c in (*v, 1)])


@sh("w3b")
def _(u, s, d, at):                                              # 上から。外が長い
    curve()
    lines(ease((s - .2) / (d * .7)))
    cap((2.0, -5.0 + .5 * u, 21.0), (2.4, 2.6, 0), 2600)


@sh("w4a")
def _(u, s, d, at):                                              # 直角に曲がる線を、ほどく
    studio(GOLD, back=20)
    lines(1, ease((s - .3) / .6))
    e = ease((s - .3) / .6)
    cap((2.0 * (1 - e), -5.0 - 4 * e, 21.0 - 3 * e), (2.4 * (1 - e), 2.6 - .4 * e, 0), 2300)


@sh("w4b")
def _(u, s, d, at):                                              # 差の所に矢
    studio(GOLD, back=20)
    lines(1, 1)
    y1, y2 = -4.2 + (RC - RX) * PI / 2 * .82, -4.2 + (RC + RX) * PI / 2 * .82
    g = ease((s - .15) / .5)
    arrow2((1.0, y1 + .2, .3), (1.0, y1 + .2 + max(.1, (y2 - y1 - .2) * g), .3), .11, yel)
    cap((.4, -8.6 + 1.5 * u, 17.4 - 1.5 * u), (0, 3.2, 0), 2000)


@sh("w5a")
def _(u, s, d, at):                                              # 車の歯車。左右で回る速さがちがう
    studio(CREAM, back=6)
    show(DIFF, True)
    DIFF.location, DIFF.rotation_euler = (0, 0, 1.8), (.45, 0, .2)
    CWH[0].rotation_euler, CWH[1].rotation_euler = (-s * 2, 0, 0), (-s * 6, 0, 0)
    CG[1].rotation_euler, CG[2].rotation_euler, CG[0].rotation_euler = (0, 0, s * 2), (0, 0, s * 2.6), (0, 0, -s * 2)
    cap((1.0 - .6 * u, -8.8, 3.4), (0, 0, 1.75), 440)


@sh("w5b")
def _(u, s, d, at):
    studio(RED, back=6)
    AX.put((0, 0, .8), .35, spin=s * 3, k=1.15)
    cross((0, -1.6, 1.8), ease((s - at["ありません"] + .1) / .2), .9)
    cap((.8 - .4 * u, -8.8, 3.2), (0, 0, 1.75), 440)


def roll(a, s=0):
    cup(a, (-3.55, 0), .72)


@sh("w6a")
def _(u, s, d, at):                                              # 立っているコップが、横にたおれる
    studio(BLUE, back=6)
    e = ease((s - at["紙コップを"] + .05) / .5)
    show(CUP, True)
    CUP.scale = (1, 1, 1)
    CS.rotation_euler = (0, 0, 0)
    h = (RB - CL / 2) * math.sin(SLP)
    CUP.location, CUP.rotation_euler = (.0, 0, 1.0 * (1 - e) + h * e), (0, -PI / 2 * (1 - e) - SLP * e, -.35 * e)
    cap((.8 - .5 * u, -7.8, 3.4), (0, 0, .85), 420)


@sh("w7a")
def _(u, s, d, at):                                              # ぐるっと曲がって転がる
    studio(BLUE, back=9)
    e = ease(s / (d * .95))
    cup(-1.35 + 2.6 * e, (-2.6, .6), .80, False)
    trail(-1.35, -1.35 + 2.6 * e, (-2.6, .6), .80)
    cap((.6 - .5 * u, -8.6, 9.4), (-.1, .5, 0), 760)


def trail(a0, a, c, k):
    for o, r in zip(TRA, ((RB - CL) * math.cos(SLP) + .05, RB / math.cos(SLP) - .12)):
        show(o, a - a0 > .02)
        o.data.splines[0].points.foreach_set("co", [q for t in np.linspace(a0, a, 90) for q in (c[0] + k * r * math.cos(t), c[1] + k * r * math.sin(t), .03, 1)])


@sh("w7b")
def _(u, s, d, at):                                              # 口の太さ
    studio(BLUE, back=6)
    cup(0, (-5.0, 0), 1.25, False)
    x = -5.0 + 1.25 * RB * math.cos(SLP)
    x0 = -5.0 + 1.25 * (RB - CL) * math.cos(SLP)
    CUP.location.x -= (x + x0) / 2
    x, x0 = x - (x + x0) / 2, x0 - (x + x0) / 2
    g = ease((s - .1) / .4)
    arrow2((x + .32, -.3, .05), (x + .32, -.3, .05 + max(.05, 2.12 * g)), .055, outr)
    arrow2((x0 - .32, -.3, .05), (x0 - .32, -.3, .05 + max(.05, 1.38 * g)), .055, inr)
    cap((.5 - .4 * u, -7.8, 2.6), (0, 0, 1.0), 410)


def disc(m, x, r, y0, s_, z=0.0):
    """1 回転して進む輪。"""
    c = _next("disc" + m.name, lambda: cyl((0, 0, 0), 1, .30, m, 56))
    show(c, True)
    c.rotation_mode = "XYZ"
    c.location, c.scale, c.rotation_euler = (x, y0, z + r), (r, r, 1), (0, PI / 2, 0)
    a = s_ / r
    for k in range(4):
        b = a + PI / 2 * k
        bar(white, (x - .17 if x > 0 else x - .17, y0 + .2 * r * math.sin(b), z + r + .2 * r * math.cos(b)), (x - .17, y0 + .85 * r * math.sin(b), z + r + .85 * r * math.cos(b)), .05 * r)


@sh("w8a")
def _(u, s, d, at):                                              # 大きい輪が 1 回転
    studio(GOLD, back=9)
    e = ease(s / (d * .9))
    L = 2 * PI * .85
    roll2(.85, outr, L * e, 0)
    cap((.2, -12.8, 3.0), (-.1, 0, 1.1), 580)


def roll2(r, m, p, z, x0=-2.9):
    """横から見て、左から右へ転がる輪と、通ったあと。"""
    c = _next("dk" + m.name, lambda: cyl((0, 0, 0), 1, .36, m, 56))
    show(c, True)
    c.rotation_mode = "XYZ"
    c.location, c.scale, c.rotation_euler = (x0 + p, 0, z + r), (r, r, 1), (PI / 2, 0, 0)
    a = p / r
    for k in range(4):
        b = PI / 2 * k + a
        bar(white, (x0 + p + .15 * r * math.sin(b), -.2, z + r + .15 * r * math.cos(b)), (x0 + p + .85 * r * math.sin(b), -.2, z + r + .85 * r * math.cos(b)), (.09 if k == 0 else .045) * r)
    if p > .05:
        bar(m, (x0, -.1, z - .02), (x0 + p, -.1, z - .02), .07)


@sh("w8b")
def _(u, s, d, at):                                              # 小さい輪は、短い
    studio(GOLD, back=9)
    e = ease(s / (d * .8))
    roll2(.85, outr, 2 * PI * .85, 2.3)
    roll2(.55, inr, 2 * PI * .55 * e, 0)
    cap((.2, -13.2, 3.0), (-.1, 0, 1.75), 600)


@sh("w9a")
def _(u, s, d, at):                                              # コップ 2 つが、車輪に
    studio(TEAL, back=6)
    c = at["じつは"]
    e = ease((s - c + .15) / .4)
    if e < .5:
        show(CUP, True)
        show(CUP2, True)
        for o, q in ((CUP, -1), (CUP2, 1)):
            o.location, o.rotation_euler, o.scale = (q * 1.05, 0, 1.8), (0, 0, 0 if q < 0 else PI), (.80,) * 3
        CS.rotation_euler = (s, 0, 0)
    else:
        AX.put((0, 0, .95), .30, spin=s * 2, k=1.1)
    cap((.8 - .5 * u, -8.8, 2.9), (0, 0, 1.8), 440)


CUP2 = reg(empty("cup2"))
for c in list(CS.children):
    o = copy(c, tuple(c.location), CUP2)
    o.rotation_euler = c.rotation_euler


@sh("w9b")
def _(u, s, d, at):                                              # 傾きを、色の面で
    studio(TEAL, back=6)
    lit(trm, 1.4, (1, .55, .05))
    AX.put((0, 0, .8), 0, spin=0, k=1.5)
    e = ease(s / .6)
    k, zc = 1.5, .8 + 1.5 * AX.rt(.15 + W2 / 2)
    x0, x1 = k * (G + .15), k * (G + .15 + W2)
    g = ease((s - .3) / .4)
    if g > .05:
        arrow2((x0, -1.8, zc - .02), (x0, -1.8, zc + k * R0 * g), .05, outr)
        arrow2((x1, -1.8, zc - .02), (x1, -1.8, zc + k * (R0 - TPR * W2) * g), .05, inr)
    cap((1.2 + .4 * e, -10.5 + 4.0 * e, 3.2 - .3 * e), (1.3 * e, 0, 2.0 + .5 * e), 470 - 90 * e)


def front(s, dx=0.0, spin=0.0, yaw=0.0, wide=False):
    """正面から。dx=横のずれ。左の車輪が外。"""
    y = .15 + W2 / 2
    r1, r2 = AX.rt(y - dx), AX.rt(y + dx)                        # 左(外)・右(内)のレールに当たる半径。左へずれると左は内がわ(太い所)で当たる
    AX.put((-dx, 0, 0), yaw, math.atan2(r1 - r2, 2 * RX) * 1.0, spin, 1, z=(r1 + r2) / 2)


@sh("w10a")
def _(u, s, d, at):                                              # 外(左)へずれる
    straight()
    c = at["外へ"]
    e = ease((s - c + .1) / .5)
    front(s, .15 * e, s * 5)
    if e > .1:
        arrow((-.1, -1.2, 2.35), (-.1 - 1.2 * e, -1.2, 2.35), .08, yel)
    cap((.4 - .3 * u, -7.4, 2.2), (0, 0, .85), 640)


def spot(q, m):
    """レールと当たっている所の輪。"""
    y = .15 + W2 / 2
    r = AX.rt(y - .15 * q)
    P = [(-q * RX * 1.0, r * math.sin(a), r * (1 + math.cos(a)) + 0) for a in np.linspace(0, 2 * PI, 60)]
    o = RNG_[0 if q > 0 else 1]
    show(o, True)
    o.data.splines[0].points.foreach_set("co", [c for v in P for c in (*v, 1)])


RNG_ = [reg(tube("rg", [(0, 0, 0)] * 60, .035, m, 3)) for m in (outr, inr)]


@sh("w10b")
def _(u, s, d, at):                                              # 外の車輪は太い所
    straight()
    front(s, .15, s * 5)
    spot(1, outr)
    e = ease(s / .5)
    cap((.3 - 1.9 * e, -7.2 + 2.2 * e, 2.2), (-1.2 * e, 0, .85), 560)


@sh("w10c")
def _(u, s, d, at):                                              # 内の車輪は細い所
    straight()
    front(s, .15, s * 5 + 3)
    spot(1, outr)
    spot(-1, inr)
    e = ease(s / .5)
    cap((-1.6 + 3.2 * e, -5.0 - .4 * e, 2.2), (-1.2 + 2.3 * e, 0, .85), 560)


@sh("w11a")
def _(u, s, d, at):                                              # ずれの矢
    straight()
    e = ease((s - .3) / .5)
    front(s, .15 * e, 0)
    x = -(G + .15 + W2 + .02)
    for q, m in ((0, white), (1, yel)):
        bar(m, (x - .15 * e * q, -1.05, .95), (x - .15 * e * q, -1.05, 1.95), .018)
    if e > .5:
        arrow((x - .75, -1.05, 1.6), (x - .17, -1.05, 1.6), .05, red)
        arrow((x + .60, -1.05, 1.6), (x + .02, -1.05, 1.6), .05, red)
    cap((-1.4 + .2 * u, -5.4, 1.9), (-1.65, 0, 1.15), 460)


@sh("w11b")
def _(u, s, d, at):                                              # 小指
    studio(CREAM, back=6)
    show(HANDP, True)
    e = ease(s / .4)
    HANDP.location, HANDP.scale, HANDP.rotation_euler = (0, 0, 1.6 - 2.4 * (1 - e)), (1.6,) * 3, (0, 0, .15 * math.sin(s * 2))
    g = ease((s - .4) / .3)
    if g > .05:
        arrow2((-.50 * g, -.8, 3.35), (.50 * g + .01, -.8, 3.35), .055, red)
    cap((.7 - .5 * u, -8.0, 2.6), (0, 0, 2.0), 420)


@sh("w12a")
def _(u, s, d, at):                                              # まっすぐな線路を、速く
    straight()
    v = (s * 18) % 1.02
    TS.location.y = -v
    front(s, 0, s * 18)
    cap((2.6 - .8 * u, -8.6, 3.4), (0, 1.2, .7), 760)


@sh("w12b")
def _(u, s, d, at):                                              # 右へ左へ
    straight()
    TS.location.y = -((s * 18) % 1.02)
    w = -math.sin(s * 11)
    front(s, .15 * w, s * 18, -.16 * math.cos(s * 11))
    if abs(w) > .3:
        q = -1 if w > 0 else 1
        arrow((q * .1, -1.2, 2.3), (q * (.1 + 1.1 * abs(w)), -1.2, 2.3), .08, yel)
    cap((.5 - .3 * u, -7.6, 2.6), (0, .4, .85), 640)


@sh("w12c")
def _(u, s, d, at):                                              # 上から。ヘビのような跡
    straight()
    y0 = -7 + 7.5 * s
    X = lambda y: .55 * math.sin(y * 1.1) * min(1, (y + 8) / 5)
    show(WAVY, True)
    WAVY.data.splines[0].points.foreach_set("co", [c for t in np.linspace(0, 1, 140) for c in (X(-8 + (y0 + 8) * t), -8 + (y0 + 8) * t, .25, 1)])
    y = .15 + W2 / 2
    AX.put((X(y0) * .27, y0, 0), -.30 * math.cos(y0 * 1.1), 0, s * 9)
    cap((1.0, y0 - 6.0, 10.0), (0, y0 + .6, 0), 1200)


@sh("w13a")
def _(u, s, d, at):                                              # 車輪を前に考える人
    studio(BLUE, back=6)
    AX.put((.55, .6, 0), .5, spin=s * 2 + .4 * math.sin(s * 9), k=.9)
    MAN.put((-1.25, -.3, 0), .75, 1.55, ((.2, .3), (1.2, 2.0)), head=(.15, .1 * math.sin(s * 2)))
    cap((.9 - .6 * u, -9.0, 2.8), (-.1, 0, 1.3), 440)


@sh("w13b")
def _(u, s, d, at):                                              # つばさがふるえる飛行機
    studio((.10, .24, .42), back=8, z=-3)
    show(PLANE, True)
    PLANE.location, PLANE.rotation_euler, PLANE.scale = (0, 0, 2.0), (.30, 0, -2.3 + .15 * u), (.85,) * 3
    PROP.rotation_euler = (s * 40, 0, 0)
    for e, q in zip(WNG, (-1, 1)):
        e.rotation_euler = (q * .13 * math.sin(s * 34), .04 * math.sin(s * 34 + 1), 0)
    cap((.6 - .4 * u, -9.6, 4.6), (0, 0, 1.95), 520)


@sh("w14a")
def _(u, s, d, at):
    studio(GOLD, back=6)
    lit(trm, 1.4, (1, .55, .05))
    AX.put((0, 0, .8), .25 - .2 * u, spin=s * 1.5, k=1.2)
    cap((.9 - .5 * u, -8.6, 3.0), (0, 0, 1.8), 430)


@sh("w14b")
def _(u, s, d, at):                                              # 上がふつう、下が半分。最後に走りだす
    c = at["走り始めます"]
    if s < c - .05:
        studio(GOLD, back=6)
        lit(trm, 1.4, (1, .55, .05))
        AX.put((0, 0, 2.7), 0, k=.95)
        AX2.put((0, 0, .3), 0, k=.95)
        for a, z in ((AX, 2.7), (AX2, .3)):
            k, zc = .95, z + .95 * a.rt(.15 + W2 / 2)
            for q in (-1, 1):
                bar(red, (q * k * (G + .02), -1.05, zc + k * (R0 + .14 * a.tpr) + .06), (q * k * (G + .75), -1.05, zc + k * (R0 - .60 * a.tpr) + .06), .022)
        cap((.5 - .4 * u, -9.4, 2.9), (0, 0, 2.35), 460)
    else:
        studio(TEAL, back=9)
        show(SHN, True)
        show(SHR, True)
        SHN.location = (3.2 - 9.0 * (s - c + .05) ** 1.4, 0, 0)
        cap((.8, -14.5, 3.2), (0, 0, 1.5), 640)


@sh("w15a")
def _(u, s, d, at):                                              # 出っぱりを矢で
    straight()
    front(s, 0, s * 2)
    g = ease((s - at["出っぱりは"] + .15) / .3)
    if g > .05:
        for q in (-1, 1):
            arrow((q * .35, -1.15, 2.35), (q * (.35 + .55 * g), -1.15, 2.35 - .52 * g), .06, red)
    cap((.4 - .3 * u, -7.0, 2.4), (0, 0, .95), 600)


@sh("w15b")
def _(u, s, d, at):                                              # レールの横に当たって止まる
    straight()
    e = ease((s - .15) / .35)
    h = .02 * math.exp(-max(0, s - .5) * 5) * math.sin((s - .5) * 40) if s > .5 else 0
    front(s, .235 * e + h, s * 4)
    cap((-2.4 + .3 * u, -4.6, 1.6), (-1.35, 0, .45), 420)


@sh("w16a")
def _(u, s, d, at):
    curve()
    d0 = 1 + 5.0 * s
    for i, t in enumerate(TR):
        x, y, a = on_curve(d0 - 7.6 * i)
        t.put((x, y, 0), a)
    cap((-7.5, -11.0 + 1.0 * u, 7.5), (2.2, 3.0, 1.0), 1500)


@sh("w16b")
def _(u, s, d, at):                                              # 輪軸だけで曲がっていく
    curve()
    lit(trm, 1.4, (1, .55, .05))
    x, y, a = on_curve(-1.0 + 3.2 * s)
    nx, ny = math.cos(a), math.sin(a)
    AX.put((x - .12 * nx, y - .12 * ny, 0), a, .02, 3.2 * s / R0)
    cap((-4.4 + .5 * u, -7.4 + 1.2 * u, 5.4), (.9 + .3 * u, 1.4 + 1.2 * u, .5), 900)


@sh("w17a")
def _(u, s, d, at):                                              # つくえの上の紙コップ
    studio(CREAM, back=6)
    show(CUP, True)
    CUP.location, CUP.rotation_euler, CUP.scale = (0, 0, 1.0), (0, -PI / 2, 0), (1, 1, 1)
    CS.rotation_euler = (.3 * s, 0, 0)
    cap((.8 - .5 * u, -7.4, 3.2), (0, 0, 1.0), 410)


@sh("w17b")
def _(u, s, d, at):
    studio(CREAM, back=9)
    e = ease(s / d)
    cup(-1.5 + 3.0 * e, (-2.4, .6), .80, False)
    trail(-1.5, -1.5 + 3.0 * e, (-2.4, .6), .80)
    cap((.6 - .5 * u, -8.4, 9.0), (-.1, .5, 0), 740)
