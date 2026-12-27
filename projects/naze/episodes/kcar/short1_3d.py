"""ケーブルカーの場面。線路は y の向きに上っていく(ROOT を傾けると坂になる)。中央だけ 2 本。1 号車(赤)は右(+x)、2 号車(青)は左。
RX=左右のレールまで。off(y)=中央で横へ離れる量。外のレールは端から端まで 1 本、内のレールは切れ目がある。"""
kit()
SP = RNG.random((400, 6))
stl, stld, sleep = flat("stl", (.62, .65, .68), .25, .9), flat("stld", (.33, .35, .38), .4, .8), flat("sleep", (.40, .34, .27), .85)
gravel, grass, rockm = flat("gravel", (.36, .33, .29), .95), flat("grass", (.12, .30, .08), .95), flat("rockm", (.40, .36, .30), .95)
redc, bluc, creamc, winm, dark = flat("redc", (.72, .07, .03), .3), flat("bluc", (.03, .20, .60), .3), flat("creamc", (.90, .85, .70), .4), flat("winm", (.03, .04, .06), .1), flat("dark", (.05, .055, .06), .6)
orail, rope, treem, trunk = glowm("orail", (.33, .35, .38), 0, .35), flat("rope", (.85, .80, .62), .5, .2), flat("treem", (.05, .20, .07), .95), flat("trunk", (.25, .14, .07), .9)
skyc, lakem, snowm, hotel = flat("skyc", (.42, .62, .88), 1, 0, .6), flat("lakem", (.02, .22, .42), .1), flat("snowm", (.90, .93, .97), .8), flat("hotel", (.85, .72, .50), .7)
rulm = flat("rulm", (.90, .70, .22), .5)
RX, DM, Y0, Y1, YT = 1.0, 1.95, 3.0, 8.5, 27.0                   # 半分の幅・中央の離れ・平行な所の終わり・分かれ目の始まり・端


def off(y):
    y = abs(y)
    return DM if y < Y0 else 0.0 if y > Y1 else DM * ease((Y1 - y) / (Y1 - Y0))


ROOT = empty("root")                                             # 線路ごと傾ける台
YS = np.concatenate([np.linspace(-YT, -Y1, 14)[:-1], np.linspace(-Y1, -Y0, 60)[:-1], np.linspace(-Y0, Y0, 8)[:-1], np.linspace(Y0, Y1, 60)[:-1], np.linspace(Y1, YT, 14)])


def rail(name, pts, m, w=.065, h=.26):
    P = [np.array(p) for p in pts]
    n = len(P)
    v, f = [], []
    for i in range(n):
        d = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]
        d = d / np.linalg.norm(d)
        for s_, z in ((-w, 0), (w, 0), (w, -h), (-w, -h)):
            v.append((P[i][0] + s_ * d[1], P[i][1] - s_ * d[0], z))
    for i in range(n - 1):
        for k in range(4):
            a, b = 4 * i + k, 4 * i + (k + 1) % 4
            f.append((a, a + 4, b + 4, b))
    f += [(0, 1, 2, 3), (4 * n - 1, 4 * n - 2, 4 * n - 3, 4 * n - 4)]
    o = reg(mesh(name, v, f, m, False))
    o.parent = ROOT
    return o


OUTR = [rail("outr", [(q * (RX + off(y)), y) for y in YS], orail) for q in (-1, 1)]
# 1 号車が使う右の線路の内のレール x = -RX + off、2 号車の x = RX - off。切れ目は off が .5(ロープ)と 1.0(相手のレール)の所
INNR = []
for q in (1, -1):
    for sg in (-1, 1):
        for a, b in ((.17, .39), (.61, .88), (1.12, 9)):
            ys = [y for y in np.linspace(Y1, 0, 260) if a <= off(y) <= b]
            if a > 1:
                ys = ys if sg > 0 else ys
            INNR.append(rail("innr", [(q * (-RX + off(y)), sg * y) for y in ys], stld))
_t = []
for y in np.arange(-YT, YT, .85):
    w = off(y)
    if w < .75:
        _t.append(((-RX - w - .5, y, -.38), (RX + w + .5, y, -.38), .15))
    else:
        for q in (-1, 1):
            _t.append(((q * w - RX - .4, y, -.38), (q * w + RX + .4, y, -.38), .15))
TIES = reg(prisms("ties", _t, sleep))
TIES.parent = ROOT
BED = reg(mesh("bed", [(q * (RX + off(y) + 1.0), y, -.52) for y in YS for q in (-1, 1)], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(YS) - 1)], gravel, False))
BED.parent = ROOT
SLOPE = reg(mesh("slope", [(-60, -YT - 30, -.60), (60, -YT - 30, -.60), (60, YT + 6, -.60), (-60, YT + 6, -.60)], [(0, 1, 2, 3)], grass, False))
SLOPE.parent = ROOT
TREES = []
for i in range(46):
    e = reg(empty("tree"))
    q = -1 if i % 2 else 1
    e.parent, e.location = ROOT, (q * (5.6 + 8 * SP[i, 0]), -YT + (2 * YT) * SP[i, 1], -.6)
    k = .8 + .8 * SP[i, 2]
    e.scale = (k, k, k)
    cyl((0, 0, .4), .16, .9, trunk, 10, None, e)
    for j in range(3):
        cyl((0, 0, 1.2 + .75 * j), 1.0 - .24 * j, 1.2, treem, 14, .02, e)
    TREES.append(e)
SKYW = reg(mesh("skyw", [(-300, 90, -100), (300, 90, -100), (300, 90, 250), (-300, 90, 250)], [(0, 1, 2, 3)], skyc, False))


# ---- 車輪(軸が x)。groove=+1 なら右がみぞ、左が平ら ----
class Axle:
    def __init__(self, groove=1, old=False):
        e = self.e = reg(empty("ax"))
        s = self.s = empty("sp", e)
        R = self.R = .55
        for q in (-1, 1):
            if old:                                              # はじめの形: ふつうの出っぱり 1 つの車輪
                pr = [(0, -.16), (R + .10, -.16), (R + .10, -.08), (R, -.05), (R, .16), (0, .16)]
            elif q == groove:
                pr = [(0, -.21), (R + .15, -.21), (R + .15, -.13), (R, -.09), (R, .09), (R + .15, .13), (R + .15, .21), (0, .21)]
            else:
                pr = [(0, -.33), (R, -.33), (R, .33), (0, .33)]
            o = lathe("wh", pr, stl, 56)
            o.parent, o.location, o.rotation_euler = s, (q * RX, 0, 0), (0, q * PI / 2, 0)
            w = .16 if old else .21 if q == groove else .33
            for k in range(5):
                a = 2 * PI * k / 5
                for d in (-1, 1):
                    c = cyl((q * RX + d * w, .32 * math.cos(a), .32 * math.sin(a)), .075, .03, dark, 16, None, s)
                    c.rotation_euler = (0, PI / 2, 0)
        c = cyl((0, 0, 0), .10, 2 * RX, stld, 24, None, s)
        c.rotation_euler = (0, PI / 2, 0)

    def put(self, p=(0, 0, 0), yaw=0.0, spin=0.0, k=1.0, root=False, bump=0.0):
        show(self.e, True)
        self.e.parent = ROOT if root else None
        self.e.location, self.e.rotation_euler, self.e.scale = (p[0], p[1], p[2] + self.R * k + bump), (0, 0, yaw), (k, k, k)
        self.s.rotation_euler = (-spin, 0, 0)


A1, A2, AO = Axle(1), Axle(-1), Axle(1, True)


class Car:
    """段になった車体。原点はレールの面、まん中。"""

    def __init__(self, m, groove, num):
        e = self.e = reg(empty("car"))
        e.parent = ROOT
        L = 5.6
        box((0, 0, .95), (2.3, L, .35), dark, .05).parent = e
        for i in range(4):
            y = (i - 1.5) * 1.36
            box((0, y, 2.05), (2.35, 1.40, 1.95), m, .10).parent = e
            box((0, y, 2.35), (2.40, 1.05, .85), winm, .05).parent = e
            box((0, y, 3.08), (2.45, 1.42, .16), creamc, .05).parent = e
        for q in (-1, 1):
            box((0, q * (L / 2 - .02), 2.4), (1.75, .06, .95), winm, .05).parent = e
            for x in (-.8, .8):
                ball(.11, flat("hl", (1, .92, .7), .3, 0, 4), 3, e, (x, q * (L / 2 + .0), 1.45))
        box((0, 0, 1.45), (2.42, L * .97, .16), creamc, .02).parent = e
        for i in range(num):
            box(((i - (num - 1) / 2) * .28, -L / 2 - .02, 1.80), (.12, .05, .42), creamc, 0).parent = e
        self.w = []
        for y in (-1.9, 1.9):
            for q in (-1, 1):
                c = cyl((q * RX, y, .48), .48, .30 if q == groove else .60, stl, 32, None, e)
                c.rotation_euler = (0, PI / 2, 0)

    def put(self, y, side):
        show(self.e, True)
        x = side * off(y)
        dx = side * (off(y + .4) - off(y - .4)) / .8
        self.e.location, self.e.rotation_euler = (x, y, 0), (0, 0, -math.atan(dx))
        return x


C1, C2 = Car(redc, 1, 1), Car(bluc, -1, 2)
DECK = reg(empty("deck"))                                        # いちばん前の、手すりの付いた台
DECK.parent = ROOT
box((0, 0, 1.05), (2.3, 1.2, .14), dark, .02).parent = DECK
prisms("dk", [((-1.1, -.55, z), (1.1, -.55, z), .035) for z in (1.55, 1.95)] + [((x, -.55, 1.1), (x, -.55, 1.95), .03) for x in np.linspace(-1.1, 1.1, 8)] + [((q * 1.1, -.55, 1.95), (q * 1.1, .55, 1.95), .035) for q in (-1, 1)], creamc).parent = DECK
ROPE = [reg(tube("rope", [(0, 0, 0)] * 80, .045, rope, 3)) for _ in range(2)]
for o in ROPE:
    o.parent = ROOT
PUL = reg(empty("pul"))                                          # 山の上の滑車
PUL.parent = ROOT
PULS = empty("puls", PUL)
lathe("pu", [(0, -.14), (.95, -.14), (.98, -.10), (.88, 0), (.98, .10), (.95, .14), (0, .14)], stl, 64).parent = PULS
for k in range(6):
    a = PI / 3 * k
    cyl((.55 * math.cos(a), .55 * math.sin(a), .15), .13, .04, dark, 18, None, PULS)


def ropes(y1, y2, top=YT - 3):
    """両方の車から、山の上の滑車へ。"""
    for o, y, side in ((ROPE[0], y1, 1), (ROPE[1], y2, -1)):
        show(o, True)
        P = []
        for t in np.linspace(0, 1, 80):
            v = y + 2.6 + (top - y - 2.6) * t
            P += [side * max(off(v), .10 if v < top - 2 else .10 + .80 * ease((v - top + 2) / 2)), v, .16, 1]
        o.data.splines[0].points.foreach_set("co", P)
    show(PUL, True)
    PUL.location = (0, top, .16)


def track(tilt=0.0, trees=True, sky=True):
    ROOT.rotation_euler = (tilt, 0, 0)
    for o in OUTR + INNR + [TIES, BED, SLOPE]:
        show(o, True)
    if trees:
        for e in TREES:
            show(e, True)
    show(SKYW, sky)


# ---- 小物 ----
SW = [reg(empty("sw")) for _ in range(2)]                        # ふつうの電車の分かれ目
def swrail(pts, m=stld, parent=None):
    o = rail("swr", pts, m)
    o.parent = parent
    return o


SWF = []
_cv = lambda y: 0 if y < 0 else .030 * y * y
for x0, f in ((-RX, lambda y: 0), (RX, _cv)):
    SWF.append(swrail([(x0 + f(y), y) for y in np.linspace(-9, 14, 60)]))
SWF.append(swrail([(-RX + _cv(y), y) for y in np.linspace(3.2, 7.2, 24)]))
SWF.append(swrail([(-RX + _cv(y), y) for y in np.linspace(8.6, 14, 24)]))
SWF.append(swrail([(RX, y) for y in np.linspace(3.2, 7.2, 12)]))
SWF.append(swrail([(RX, y) for y in np.linspace(8.6, 14, 12)]))
SWT = [swrail([(RX, y) for y in np.linspace(0, 3.2, 12)], yel, None), swrail([(-RX + _cv(y), y) for y in np.linspace(0, 3.2, 20)], yel, None)]
SWTIE = reg(prisms("swt", [((-1.7, y, -.38), (1.7 + _cv(y), y, -.38), .15) for y in np.arange(-9, 14, .85)], sleep))
GRV = reg(box((0, 0, -.70), (200, 200, .3), gravel, 0))
RULER = reg(empty("ruler"))
box((0, 0, 0), (3.0, .05, .36), rulm, .01).parent = RULER
prisms("rt", [((-1.45 + .1 * i, -.03, .18), (-1.45 + .1 * i, -.03, .18 - (.15 if i % 5 == 0 else .08)), .008) for i in range(30)], dark).parent = RULER
MAN = Man(flat("coatt", (.16, .10, .06), .75), flat("hatt", (.05, .035, .02), .7), False)
COND = Man(flat("coatc", (.05, .08, .20), .7), flat("capc", (.04, .06, .16), .5), False)
DRV = Man(flat("coatd", (.05, .08, .20), .7), flat("capd", (.04, .06, .16), .5), False)
BOLT = [reg(empty("bolt")) for _ in range(4)]
for e in BOLT:
    cyl((0, 0, .10), .20, .18, stl, 6, None, e)
    cyl((0, 0, -.35), .10, .8, stl, 20, None, e)
PLATE = reg(empty("plate"))
box((-1.02, 0, 0), (2.0, .34, .5), stld, .02).parent = PLATE
box((1.02, 0, 0), (2.0, .34, .5), stld, .02).parent = PLATE
box((0, -.25, -.02), (2.0, .14, .30), stl, .02).parent = PLATE
LAKE = reg(empty("lake"))
box((0, -14, -.2), (90, 40, .3), lakem, 0).parent = LAKE
mesh("mt", [(-30, 40, -1), (-14, 42, 17), (-6, 40, 8), (4, 44, 24), (14, 41, 10), (24, 43, 19), (40, 40, -1)], [(0, 1, 2), (0, 2, 4, 6), (2, 3, 4), (4, 5, 6)], flat("mtm", (.24, .32, .40), .95), False).parent = LAKE
mesh("ms", [(-16.7, 41.6, 14), (-14, 41.8, 17), (-12.0, 41.4, 14.6), (1.6, 43.0, 20), (4, 43.6, 24), (6.0, 43.0, 20.4)], [(0, 1, 2), (3, 4, 5)], snowm, False).parent = LAKE
mesh("hl", [(-20, 6, -.2), (20, 6, -.2), (20, 34, 9.5), (-20, 34, 9.5)], [(0, 1, 2, 3)], grass, False).parent = LAKE
box((0, 27, 9.2), (9, 3, 3.6), hotel, .05).parent = LAKE
mesh("hr", [(-5, 25.3, 11), (5, 25.3, 11), (5, 28.8, 11), (-5, 28.8, 11), (-5, 27, 12.8), (5, 27, 12.8)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], redc, False).parent = LAKE
for i in range(7):
    for j in range(2):
        box((-3.6 + 1.2 * i, 25.45, 8.5 + 1.4 * j), (.6, .08, .8), winm, 0).parent = LAKE
prisms("lr", [((x, 6, .12), (x, 25, 6.75), .10) for x in (-.7, .7)], stld).parent = LAKE
SMC = []
for m, y in ((redc, 11), (bluc, 20)):
    o = box((0, y, .2 + (y - 6) * .349 + .9), (1.7, 2.6, 1.6), m, .1)
    o.parent, o.rotation_euler = LAKE, (.335, 0, 0)
    SMC.append(o)
GLOBE = reg(ball(2.0, flat("globem", (.03, .22, .48), .3), 5))
LAND = [ball(1, flat("landm", (.16, .38, .12), .8) if i == 0 else bpy.data.materials["landm"], 3, GLOBE, tuple(1.72 * np.array(v)), (.62, .62, .62)) for i, v in enumerate(((.7, -.6, .4), (-.2, -.85, .5), (-.75, -.5, -.3), (.3, -.8, -.5), (.1, -.5, .85), (-.6, -.3, .75), (.9, .2, -.4), (-.4, .8, .3), (.5, .7, .5)))]
PINS = []
for i in range(60):
    e = reg(empty("pin", GLOBE))
    a, b = 2 * PI * SP[i, 0], math.asin(1.7 * SP[i, 1] - .85)
    n = Vector((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), math.sin(b)))
    e.location, e.rotation_mode, e.rotation_quaternion = n * 2.0, "QUATERNION", n.to_track_quat("Z", "Y")
    cyl((0, 0, .12), .02, .24, red, 10, None, e)
    ball(.075, red, 2, e, (0, 0, .27))
    PINS.append(e)
CAB = reg(empty("cab"))                                          # 山の上の運転室
box((0, .9, .5), (3.6, .2, 1.0), creamc, .02).parent = CAB
box((0, 2.6, 1.6), (3.6, .2, 3.2), creamc, .02).parent = CAB
for q in (-1, 1):
    box((q * 1.8, 1.7, 1.6), (.2, 2.0, 3.2), creamc, .02).parent = CAB
box((0, 1.6, 3.3), (4.4, 3.0, .24), redc, .03).parent = CAB
box((0, 1.15, 1.10), (2.2, .5, .16), dark, .03).parent = CAB
for i in range(5):
    ball(.07, (red, yel, blu)[i % 3], 3, CAB, (-.8 + .4 * i, 1.0, 1.22))


def before(k, s):
    lit(orail, 0, (.33, .35, .38))
    ROOT.rotation_euler = (0, 0, 0)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def cars(y, rope_=True):
    """y=1 号車の位置。2 号車はいつも反対。"""
    x1 = C1.put(y, 1)
    x2 = C2.put(-y, -1)
    if rope_:
        ropes(y, -y)
    return x1, x2


T_ = .42                                                         # 坂の傾き


def onhill(x, y, z):
    c, s_ = math.cos(T_), math.sin(T_)
    return (x, y * c - z * s_, y * s_ + z * c)


# ================ 場面 ================
@sh("k1a")
def _(u, s, d, at):                                              # 山の 1 本の線路を上る
    track(T_)
    cars(-22 + 4.5 * s)
    cap((-6.5 + 1.0 * u, -38.0 + 3 * u, 2.5), onhill(0, -13, 2), 1500)


@sh("k1b")
def _(u, s, d, at):                                              # まん中ですれちがう
    track(T_)
    y = -7.5 + 15 * ease(s / (d * 1.15))
    cars(y)
    cap((-7.0 + 1.5 * u, -20.0, 12.5), onhill(0, 0, .5), 1700)


@sh("k2a")
def _(u, s, d, at):                                              # 正面から近づく 2 台
    track(T_)
    cars(-15 + 6.0 * s)
    cap((2.2 - 1.0 * u, -30.0 + 2 * u, -3.5), onhill(0, -2, 1.5), 1300)


@sh("k2b")
def _(u, s, d, at):                                              # 上から。線路が分かれる
    track(0, False, False)
    e = ease((s - .2) / .8)
    lit(orail, 2.2 * e, (1, .45, .03))
    cap((.0, -4.0 + 1.0 * u, 27.0 - 3 * u), (0, .5, 0), 3200)


def switch(e, r=0.0):
    """ふつうの分かれ目。e=動くレールの位置(0〜1)。"""
    for o in SWF + SWT + [SWTIE, GRV]:
        show(o, True)
    a = .11
    SWT[0].location = (-.24 * e, 0, 0)
    SWT[1].location = (.24 * (1 - e), 0, 0)


@sh("k3a")
def _(u, s, d, at):                                              # 黄色いレールが、かちゃんと動く
    switch(ease((s - at["動いて"] + .05) / .25))
    cap((2.6 - .8 * u, -8.5, 6.5), (.2, 1.6, 0), 900)


@sh("k3b")
def _(u, s, d, at):                                              # ケーブルカーの分かれ目へ寄る
    track(0, False)
    lit(orail, .0, (.33, .35, .38))
    e = ease(s / d)
    cap((1.6 - 1.0 * u, -16.5 + 3.0 * e, 6.5 - .8 * e), (0, -6.0 + .6 * e, 0), 1000)


@sh("k4a")
def _(u, s, d, at):                                              # 1 号車は右へ
    track(T_)
    y = -11.5 + 8.5 * ease(s / d)
    C1.put(y, 1)
    c = at["かならず右へ"]
    g = ease((s - c) / .4)
    if g > .05:
        p, q = onhill(2.6, -2.0, 4.0), onhill(2.6 + 1.7 * g, -2.0, 4.0)
        arrow(p, q, .20, red)
    cap((-3.5, -23.5 + 2 * u, 7.0), onhill(.8, -5, 1), 1500)


@sh("k4b")
def _(u, s, d, at):                                              # 2 号車は左へ
    track(T_)
    y = 11.5 - 8.5 * ease(s / d)
    C2.put(y, -1)
    g = ease((s - at["かならず左へ"]) / .4)
    if g > .05:
        p, q = onhill(-2.6, 2.0, 4.0), onhill(-2.6 - 1.7 * g, 2.0, 4.0)
        arrow(p, q, .20, blu)
    cap((3.5, -17.5 + 2 * u, 12.0), onhill(-.8, 5, 1), 1600)


@sh("k5a")
def _(u, s, d, at):                                              # 車の下へもぐる
    track(0, False)
    C1.put(-18, 1)
    e = ease(s / d)
    cap((2.2 - 1.4 * e, -27.5 + 1.0 * e, 2.6 - 1.9 * e), (0, -18, 1.7 - 1.0 * e), 900)


@sh("k5b")
def _(u, s, d, at):                                              # 左右でちがう車輪
    studio(BLUE, back=6)
    A1.put((0, 0, .75), .30 - .25 * u, s * 2, 1.35)
    cap((.7 - .4 * u, -8.2, 2.9), (0, 0, 1.45), 430)


def pair(s, spin=0.0):
    """レール 2 本と輪軸。"""
    for o in OUTR + [TIES, BED]:
        show(o, True)


@sh("k6a")
def _(u, s, d, at):                                              # みぞの車輪へ寄る
    studio(TEAL, back=6)
    A1.put((0, 0, .75), 0, s * 2, 1.35)
    e = ease(s / .7)
    cap((.5 + 1.0 * e, -8.2 + 3.0 * e, 2.6 - .3 * e), (1.25 * e, 0, 1.45), 430 - 90 * e)


@sh("k6b")
def _(u, s, d, at):                                              # レールをはさむ
    track(0, False)
    c = at["はさみます"]
    A1.put((0, -18, 1.0 * (1 - ease((s - c + .35) / .35))), 0, 0, 1)
    g = ease((s - c) / .3)
    if g > .05:
        for q in (-1, 1):
            arrow((RX + q * .95, -18.75, .10), (RX + q * (.95 - .62 * g), -18.75, .10), .05, yel)
    cap((1.5 - .3 * u, -22.4, 1.5), (RX - .05, -18, .45), 420)


@sh("k7a")
def _(u, s, d, at):                                              # まっ平らな車輪
    studio(GOLD, back=6)
    A1.put((0, 0, .75), 0, s * 2, 1.35)
    e = ease(s / .7)
    cap((-.5 - 1.0 * e, -8.2 + 3.0 * e, 2.6 - .3 * e), (-1.25 * e, 0, 1.45), 430 - 90 * e)


@sh("k7b")
def _(u, s, d, at):                                              # ものさしを当てる
    studio(GOLD, back=6)
    k = 4.4
    A1.put((RX * k, .6, -1.0), 0, 0, k)
    show(RULER, True)
    e = ease(s / .4)
    RULER.location, RULER.rotation_euler = (0, -2.5, 2.05 + 3 * (1 - e)), (0, 0, 0)
    cap((.5 - .4 * u, -9.4, 2.4), (0, 0, 1.75), 440)


@sh("k8a")
def _(u, s, d, at):                                              # 外のレールが、端から端まで光る
    track(T_)
    e = ease(s / .7)
    lit(orail, 2.2 * e, (1, .45, .03))
    cap((-7.0 + 1.5 * u, -34.0, 13.0), onhill(0, -1, 0), 2000)


@sh("k8b")
def _(u, s, d, at):                                              # みぞの車輪が、曲がる外のレールについていく
    track(0, False)
    lit(orail, 1.6, (1, .45, .03))
    y = -9.4 + 4.6 * ease(s / (d * 1.05))
    x = off(y)
    dx = (off(y + .2) - off(y - .2)) / .4
    A1.put((x, y, 0), -math.atan(dx), (y + 9) / .55)
    cap((3.2, y - 5.2, 2.6), (x + .9, y, .35), 620)


@sh("k9a")
def _(u, s, d, at):                                              # 上から見て、右のみぞの輪に印
    track(0, False, False)
    lit(orail, 1.0, (1, .45, .03))
    A1.put((0, -11.0 + .6 * u, 0), 0, s * 1.2)
    g = ease((s - at["右に"]) / .3)
    if g > .05:
        arrow((RX, -12.6, 2.2), (RX, -12.6 + .75 * g, 2.2 - 1.0 * g), .07, red)
    cap((.4, -18.0, 7.0), (.1, -9.4, 0), 1000)


@sh("k9b")
def _(u, s, d, at):                                              # そのまま右へ入っていく
    track(0, False, False)
    lit(orail, 1.0, (1, .45, .03))
    y = -9.8 + 6.4 * ease(s / d)
    x = off(y)
    dx = (off(y + .2) - off(y - .2)) / .4
    A1.put((x, y, 0), -math.atan(dx), (y + 9) / .55)
    cap((.6, -15.5 + 2.0 * u, 11.5), (.7, -5.4, 0), 1400)


@sh("k10a")
def _(u, s, d, at):
    studio(BLUE, back=6)
    A1.put((0, 0, .75), -.35 + .2 * u, s * 2, 1.35)
    g = ease((s - .3) / .4)
    arrow((-1.35, -1.0, 4.0), (-1.35, -1.0, 4.0 - 1.15 * g), .09, yel)
    cap((-.7 + .3 * u, -8.2, 2.9), (0, 0, 1.75), 430)


YC = -next(y for y in np.linspace(Y0, Y1, 2000) if off(y) < .5)     # ロープの切れ目の y


@sh("k10b")
def _(u, s, d, at):                                              # 平らな車輪が、切れ目をまたぐ
    track(0, False)
    y = YC - 2.0 + 4.6 * ease(s / d)
    x = off(y)
    dx = (off(y + .2) - off(y - .2)) / .4
    A1.put((x, y, 0), -math.atan(dx), y / .55)
    cap((-2.2, YC - 5.0 + 1.2 * u, 3.0), (-.45, YC + .4, .15), 620)


@sh("k11a")
def _(u, s, d, at):                                              # 切れ目に矢
    track(0, False)
    y = YC
    g = ease((s - .2) / .4)
    if g > .05:
        for sg in (1, -1):
            x = sg * (-RX + off(y))
            arrow((x, y, 1.9), (x, y, 1.9 - 1.6 * g), .07, red)
    cap((.7 - .5 * u, YC - 5.6, 4.6), (0, YC + .3, 0), 700)


@sh("k11b")
def _(u, s, d, at):                                              # ロープがすっと通る
    track(0, False)
    e = ease((s - .1) / .7)
    top = -YT + (2 * YT) * e
    for o, side in ((ROPE[0], 1), (ROPE[1], -1)):
        show(o, e > .02)
        P = []
        for t in np.linspace(0, 1, 80):
            v = -YT + (-1.0 + YT) * t * e
            P += [side * max(off(v), .10), v, .13, 1]
        o.data.splines[0].points.foreach_set("co", P)
    cap((.4 - .3 * u, YC - 5.6, 4.6), (0, YC + .3, 0), 700)


@sh("k12a")
def _(u, s, d, at):                                              # 滑車と 2 台(横からの模型)
    model(0)
    e = ease(s / d)
    cap((1.2 - .6 * e, -14.5, 5.0), (0, 0, 3.4), 600)


CM = []
for m in (redc, bluc):
    e = reg(empty("cm"))
    box((0, 0, .55), (1.5, .9, .95), m, .08).parent = e
    box((0, -.02, .68), (1.52, .92, .40), winm, .03).parent = e
    box((0, 0, 1.06), (1.6, .98, .10), creamc, .03).parent = e
    for x in (-.45, .45):
        for y in (-.42, .42):
            cyl((x, y, .06), .16, .10, dark, 20, None, e).rotation_euler = (PI / 2, 0, 0)
    CM.append(e)
RMP = reg(mesh("rmp", [(x, y, z) for y in (-1.5, 1.5) for x, z in ((-3.4, 0), (3.4, 5.4), (3.4, 0))], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], rockm, False))
RMR = reg(prisms("rmr", [((-3.4, y, .06), (3.4, y, 5.46), .05) for y in (-1.05, -.45, .45, 1.05)], stld))


def model(t):
    """坂の模型。t=-1〜1 で赤が下から上へ。滑車でつながった 2 台。"""
    studio(TEAL, back=8)
    show(RMP, True)
    show(RMR, True)
    show(PUL, True)
    PUL.parent = None
    a = math.atan2(5.4, 6.8)
    PUL.location, PUL.rotation_euler, PUL.scale = (2.75, 0, 5.05 + .30), (0, -a, 0), (.80,) * 3
    PULS.rotation_euler = (0, 0, t * 4)
    for e, q, y in ((CM[0], 1, -.75), (CM[1], -1, .75)):
        show(e, True)
        v = q * t * .62                                          # -.62(下)〜.62(上)
        x, z = 3.4 * v - .45, 2.7 + 2.7 * v - .36
        e.location, e.rotation_euler = (x, y, z + .10), (0, -a, 0)
        n = (-.55 * math.sin(a), .55 * math.cos(a))
        bar(rope, (x + .75 * math.cos(a) + n[0] * .55, y, z + .10 + .75 * math.sin(a) + n[1] * .55), (2.75, y, 5.40), .035)


@sh("k12b")
def _(u, s, d, at):                                              # 片方が下り、片方が上がる
    model(-.9 * math.cos(ease(s / d) * PI))
    cap((.6 - .4 * u, -14.0, 5.0), (0, 0, 3.4), 590)


@sh("k13a")
def _(u, s, d, at):                                              # まん中で会う。両方から同じ長さの矢
    c = at["ちょうど"]
    model(-.9 + .9 * ease(s / (c + .1)))
    cap((.2 - .3 * u, -13.4 + .8 * u, 5.0), (0, 0, 3.4), 580)


@sh("k14a")
def _(u, s, d, at):                                              # 湖と山のホテル
    PUL.parent, PUL.rotation_euler, PUL.scale = ROOT, (0, 0, 0), (1, 1, 1)
    show(LAKE, True)
    show(SKYW, True)
    e = ease(s / d)
    cap((-4.0 + 4.0 * e, -17.0 + 3.0 * e, 6.0), (0, 14, 5.2), 1500)


@sh("k14b")
def _(u, s, d, at):                                              # 頭をかかえる技術者と、ふつうの車輪
    studio(RED, back=6)
    AO.put((.75, .6, 0), .5, .2 * math.sin(s * 3), 1.15)
    e = ease((s - at["失敗"] + .1) / .3)
    MAN.put((-1.25, -.2, 0), .4, 1.6, ((.3 + 2.1 * e, .4 + 1.5 * e), (.3 + 2.1 * e, .4 + 1.5 * e)), spread=.12 - .45 * e, head=(.3 * e, .15 * math.sin(s * 6) * e))
    cap((.8 - .5 * u, -8.8, 2.8), (0, 0, 1.4), 440)


@sh("k15a")
def _(u, s, d, at):                                              # 切れ目でガタガタ
    track(0, False)
    y = YC - 1.6 + 3.6 * s / d
    x = off(y)
    b = .16 * abs(math.sin(s * 19)) if s > .25 else 0
    AO.put((x, y, 0), -.1 + .07 * math.sin(s * 23), y / .55, 1, False, b)
    j = .05 * math.sin(s * 41)
    cap((-2.6, YC - 5.2, 2.8 + j), (-.1, YC + .4, .35 + j), 640)


@sh("k15b")
def _(u, s, d, at):                                              # ボルトがくるくるゆるむ
    studio(RED, back=6)
    show(PLATE, True)
    j = .04 * math.sin(s * 50)
    PLATE.location, PLATE.rotation_euler, PLATE.scale = (0, 0, 1.7 + j), (0, 0, 0), (1.1,) * 3
    for i, e in enumerate(BOLT):
        show(e, True)
        t = max(0, s - .15 - .1 * i)
        e.location = ((i - 1.5) * .50, -.42 - .55 * min(1.2, t), 1.68 + j)
        e.rotation_euler, e.scale = (PI / 2, 0, t * 9), (.85,) * 3
    cap((1.4 - .6 * u, -6.6, 2.9), (0, 0, 1.65), 380)


@sh("k16a")
def _(u, s, d, at):                                              # ふつうの車輪が、みぞの車輪に
    studio(GOLD, back=6)
    c = at["みぞの"] + .1
    e = ease((s - c) / .3)
    (AO if e < .5 else A1).put((0, 0, .75), .25, s * 3, 1.35 * (1 - .25 * math.sin(PI * e)))
    cap((.7 - .4 * u, -8.2, 2.9), (0, 0, 1.45), 430)


@sh("k16b")
def _(u, s, d, at):                                              # 地球に、赤い印がふえる
    studio(BLUE, back=8)
    show(GLOBE, True)
    GLOBE.location, GLOBE.rotation_euler = (0, 0, 2.6), (.15, 0, s * .8)
    n = 60 * ease(s / (d * .7))
    for i, e in enumerate(PINS):
        t = ease((n - i) / 4)
        show(e, t > .02)
        e.scale = (max(.01, t),) * 3
    cap((.6 - .4 * u, -10.4, 3.2), (0, 0, 2.5), 520)


@sh("k17a")
def _(u, s, d, at):
    track(T_)
    cars(-8.5 + 8.0 * ease(s / (d * 1.1)))
    cap((-7.5 + 1.0 * u, -20.0, 12.5), onhill(0, 0, .5), 1700)


@sh("k17b")
def _(u, s, d, at):                                              # 車輪がレールをつかんで曲がる
    track(0, False)
    lit(orail, 1.6, (1, .45, .03))
    y = -9.0 + 5.4 * ease(s / (d * 1.05))
    x = off(y)
    dx = (off(y + .2) - off(y - .2)) / .4
    A1.put((x, y, 0), -math.atan(dx), (y + 9) / .55)
    cap((2.6, y - 5.8, 3.4), (x + .4, y + .2, .35), 700)


@sh("k18a")
def _(u, s, d, at):                                              # 車内のいちばん前の車掌
    track(T_)
    C1.put(-16 + 1.0 * s, 1)
    show(DECK, True)
    DECK.location = (0, -19.4 + 1.0 * s, 0)
    p = onhill(0, -19.35 + 1.0 * s, 1.12)
    COND.put((p[0], p[1], p[2]), 0, 1.0, ((.5, .8), (.4 + 1.2 * ease(s / .5), .5)), head=(0, .2 * math.sin(s * 3)))
    q = onhill(0, -18, 2.2)
    cap((1.8 - .6 * u, q[1] - 7.5, q[2] + 1.4), q, 900)


@sh("k18b")
def _(u, s, d, at):                                              # 山の上の運転室の人
    studio((.10, .24, .42), back=8)
    show(CAB, True)
    w = ease((s - at["運転士を"]) / .3) if "運転士を" in at else 0
    DRV.put((0, 1.75, 0), 0, 1.35, ((1.1, .5), (1.1 + 1.5 * w, .5 - .3 * w + .3 * w * math.sin(s * 11))), spread=.10, head=(0, .12 * math.sin(s * 2)))
    e = ease(s / d)
    cap((1.6 - 1.0 * e, -9.6 + 2.0 * e, 2.6), (0, 1, 1.75), 500)
