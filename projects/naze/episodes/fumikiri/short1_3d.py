"""踏切の場面。線路は y の向き、レールの上の面が z=0.30、レールの位置は x=±GA。電車は奥(+y)から手前へ来る。形は想像図。"""
kit()
SP = RNG.random((500, 6))
GA = .92
stl, tie, gravel = flat("stl", (.55, .57, .60), .25, .9), flat("tie", (.30, .22, .15), .9), flat("gravel", (.30, .28, .26), .95)
rust, silv = flat("rust", (.36, .13, .05), .95), flat("silv", (.92, .94, .97), .08, 1, .15)
road, yelm, blk = flat("road", (.10, .105, .115), .95), flat("yelm", (1, .62, .02), .45), flat("blk", (.03, .032, .036), .5)
bodyw, bodyr, winm = flat("bodyw", (.86, .87, .88), .25), flat("bodyr", (.75, .10, .06), .3), flat("winm", (.03, .045, .06), .1)
lampa, lampb, okm = glowm("lampa", (.25, .02, .015), 0), glowm("lampb", (.25, .02, .015), 0), glowm("okm", (.05, .08, .05), 0)
elec = flat("elec", (1, .85, .10), .4, 0, 3)
grass, skyl = flat("grass", (.20, .38, .12), .95), flat("skyl", (.36, .58, .88), 1, 0, .6)
carm, carg, tyre = flat("carm", (.06, .28, .62), .25), flat("carg", (.04, .06, .08), .1), flat("tyre", (.03, .03, .03), .8)
boxm, boxd, wirem = flat("boxm", (.70, .72, .70), .4), flat("boxd", (.12, .13, .14), .5), flat("wirem", (.75, .10, .06), .4)
face, handm = flat("face", (.92, .91, .86), .4), flat("handm", (.04, .04, .05), .4)
housem, roofm = flat("housem", (.80, .74, .62), .8), flat("roofm", (.45, .12, .07), .8)


def track(y0, y1, ties=True, m=stl, w=.075):
    """線路をひとそろい。親の empty を返す。"""
    e = reg(empty("trk"))
    if ties:
        for i in range(int((y1 - y0) / .62)):
            box((0, y0 + .3 + .62 * i, .06), (2.75, .26, .13), tie, .01).parent = e
    for q in (-1, 1):
        box((q * GA, (y0 + y1) / 2, .285), (w * 2, y1 - y0, .05), m, .01).parent = e
        box((q * GA, (y0 + y1) / 2, .20), (w * .7, y1 - y0, .14), m, 0).parent = e
        box((q * GA, (y0 + y1) / 2, .13), (w * 3.2, y1 - y0, .03), m, 0).parent = e
    return e


LONG = track(-6, 60)
SHORT = track(-3.4, 5.2)
SKYP = reg(mesh("skyp", [(-300, 95, -20), (300, 95, -20), (300, 95, 260), (-300, 95, 260)], [(0, 1, 2, 3)], skyl, False))
LAND = reg(empty("land"))
box((0, 45, -.16), (260, 130, .2), grass, 0).parent = LAND
box((0, 27, -.05), (3.7, 66, .16), gravel, .02).parent = LAND
ROADP = reg(empty("roadp"))
box((0, 0, .10), (30, 2.7, .30), road, 0).parent = ROADP
for q in (-1, 1):
    box((0, q * 1.25, .253), (30, .07, .01), white, 0).parent = ROADP
LANDR = reg(empty("landr"))                                      # 道から見た踏切。道が y、線路が x の向き
box((0, 45, -.16), (260, 130, .2), grass, 0).parent = LANDR
box((8, 0, -.05), (90, 3.7, .16), gravel, .02).parent = LANDR
box((0, 14, .10), (3.6, 50, .40), road, 0).parent = LANDR
for q in (-1, 1):
    box((q * 1.62, 14, .303), (.08, 50, .01), white, 0).parent = LANDR
HOUS = reg(empty("hous"))
for i in range(12):
    q = -1 if i % 2 else 1
    x, y = q * (4.6 + 3 * SP[i, 0]), 9 + 4.6 * (i // 2)
    box((x, y, .85), (2.0, 1.8, 1.7), housem, .02).parent = HOUS
    mesh("rf", [(x - 1.2, y - 1.1, 1.7), (x + 1.2, y - 1.1, 1.7), (x + 1.2, y + 1.1, 1.7), (x - 1.2, y + 1.1, 1.7), (x - 1.2, y, 2.6), (x + 1.2, y, 2.6)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], roofm, False).parent = HOUS


# ---- 警報機と遮断機 ----
class Gate:
    def __init__(self, arm=3.4):
        e = self.e = reg(empty("gate"))
        for i in range(8):
            cyl((0, 0, .2 + .4 * i), .085, .40, yelm if i % 2 else blk, 24, None, e)
        for q in (-1, 1):
            for i in range(6):
                t = (i - 2.5) * .26
                o = box((q * t * .707, -.10, 3.55 + t * .707), (.262, .05, .17), yelm if i % 2 else blk, 0)
                o.rotation_euler, o.parent = (0, -q * PI / 4, 0), e
        box((0, -.06, 2.55), (1.25, .08, .10), blk, .01).parent = e
        for q, m in ((-1, lampa), (1, lampb)):
            o = cyl((q * .46, -.10, 2.55), .27, .08, blk, 40, None, e)
            o.rotation_euler = (PI / 2, 0, 0)
            o = cyl((q * .46, -.17, 2.55), .19, .08, m, 40, None, e)
            o.rotation_euler = (PI / 2, 0, 0)
        box((0, .30, .55), (.42, .36, 1.1), boxm, .04).parent = e
        self.a = empty("arm", e, (0, .06, 1.0))
        n = 9
        for i in range(n):
            o = cyl((.25 + arm * (i + .5) / n, 0, 0), .045, arm / n, yelm if i % 2 else blk, 16, None, self.a)
            o.rotation_euler = (0, PI / 2, 0)

    def put(self, p, yaw=0.0, up=0.0, k=1.0):
        """up=0 で下りた形、1 で上がった形。"""
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, 0, yaw), (k, k, k)
        self.a.rotation_euler = (0, -up * 1.45, 0)


GT = Gate()


def blink(s, on=1.0):
    """左右の赤い灯が交互に。"""
    f = int(s * 2.6) % 2
    for m, q in ((lampa, f == 0), (lampb, f == 1)):
        lit(m, 5 * on if q else 0, (1, .05, .02) if q and on > .1 else (.25, .02, .015))


# ---- 輪軸・電車・車 ----
AXL = reg(empty("axl"))
ROLL = empty("roll", AXL, (0, 0, .72))
for q in (-1, 1):
    o = lathe("wh", [(0, -.05), (.48, -.05), (.48, .02), (.415, .05), (.405, .20), (.33, .20), (.30, .13), (0, .13)], stl, 56)
    o.parent, o.rotation_euler, o.location = ROLL, (0, q * PI / 2, 0), (q * (GA - .10), 0, 0)
    for k in range(4):
        a = 2 * PI * k / 4
        o = cyl((q * (GA + .04), .22 * math.cos(a), .22 * math.sin(a)), .05, .03, blk, 14, None, ROLL)
        o.rotation_euler = (0, PI / 2, 0)
o = cyl((0, 0, 0), .085, 2 * GA, stl, 28, None, ROLL)
o.rotation_euler = (0, PI / 2, 0)


def axle(y, sp=0.0, z=0.0):
    show(AXL, True)
    AXL.location, ROLL.rotation_euler = (0, y, z), (sp, 0, 0)


TRN = reg(empty("trn"))                                          # 正面が -y
box((0, 7.2, 2.05), (2.7, 14.4, 2.6), bodyw, .18).parent = TRN
box((0, 7.2, 1.35), (2.74, 14.42, .35), bodyr, .02).parent = TRN
box((0, -.02, 2.55), (2.1, .06, 1.0), winm, .03).parent = TRN
for q in (-1, 1):
    o = cyl((q * .95, -.04, 1.35), .15, .06, flat("hl", (1, .95, .75), .3, 0, 7), 24, None, TRN)
    o.rotation_euler = (PI / 2, 0, 0)
    for i in range(7):
        box((q * 1.355, 1.4 + 1.95 * i, 2.45), (.04, 1.25, .9), winm, .01).parent = TRN
box((0, 7.2, .62), (2.2, 13.6, .35), blk, .02).parent = TRN
CAR = reg(empty("car"))                                          # 前が +x
box((0, 0, .52), (2.5, 1.15, .55), carm, .12).parent = CAR
box((-.12, 0, .98), (1.35, 1.02, .52), carg, .12).parent = CAR
box((-.12, 0, 1.23), (1.20, .95, .06), carm, .03).parent = CAR
for x in (-.8, .8):
    for q in (-1, 1):
        o = cyl((x, q * .55, .27), .27, .20, tyre, 28, None, CAR)
        o.rotation_euler = (PI / 2, 0, 0)
FOLK = Man(flat("fc", (.10, .35, .60), .8), flat("fh", (.05, .04, .03), .7), False)

# ---- 電気の回り道 ----
YT, YR = 4.6, -2.6                                               # 送る機械と、受け取る機械の位置
SEND = reg(empty("send"))
box((0, YT + .75, .45), (1.0, .6, .7), boxm, .05).parent = SEND
RECV = reg(empty("recv"))
box((0, YR - .75, .45), (1.0, .6, .7), boxm, .05).parent = RECV
ball(.19, okm, 4, RECV, (0, YR - .75, .92))
WIR = []
for q in (-1, 1):
    WIR.append((reg(tube("w1", [(q * .5, YT + .75, .40), (q * GA, YT + .75, .36), (q * GA, YT, .34)], .04, wirem, 4)),
                reg(tube("w2", [(q * .5, YR - .75, .40), (q * GA, YR - .75, .36), (q * GA, YR, .34)], .04, wirem, 4))))
BLT = pool(150, elec, 2, False)
LOOP = [(.5, YT + .75), (GA, YT + .75), (GA, YR - .75), (.5, YR - .75), (-.5, YR - .75), (-GA, YR - .75), (-GA, YT + .75), (-.5, YT + .75)]


def along(P, t):
    L = [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(P, P[1:])]
    d = (t % 1) * sum(L)
    for a, b, l in zip(P, P[1:], L):
        if d <= l:
            return a[0] + (b[0] - a[0]) * d / l, a[1] + (b[1] - a[1]) * d / l
        d -= l
    return P[-1]


def circuit(s, y=None, cut=None, n=110, box_=True):
    """y=輪軸の位置(そこで近道)。cut=線が切れた y。"""
    show(SHORT, True)
    if box_:
        show(SEND, True)
        show(RECV, True)
        for a, b in WIR:
            show(a, True)
            show(b, True)
    P = LOOP
    if y is not None:
        P = [(.5, YT + .75), (GA, YT + .75), (GA, y), (-GA, y), (-GA, YT + .75), (-.5, YT + .75)]
    ok = y is None and cut is None
    if cut is None:
        for i in range(n):
            x, yy = along(P, i / n + s * .16)
            put(BLT[i], (x, yy, .38 if y is None or abs(yy - y) > .04 or abs(x) > .85 else .82), .062)
    lit(okm, 4 if ok else 0, (.10, 1, .20) if ok else (.05, .08, .05))


NOISE = pool(12, flat("snd", (1, .75, .10), .4, 0, 2), 2, False)
RUSTR, RAILB = [], []
RBIG = reg(empty("rbig"))                                        # 大きなレール(1 本。y 方向)
_pr = [(-.42, .0), (.42, .0), (.42, .07), (.09, .16), (.09, .62), (.24, .70), (.25, .92), (.18, 1.0), (-.18, 1.0), (-.25, .92), (-.24, .70), (-.09, .62), (-.09, .16), (-.42, .07)]
_n = len(_pr)


def railbig(m, y0, y1):
    v = [(x, y0, z) for x, z in _pr] + [(x, y1, z) for x, z in _pr]
    f = [(i, (i + 1) % _n, _n + (i + 1) % _n, _n + i) for i in range(_n)] + [tuple(range(_n))[::-1], tuple(range(_n, 2 * _n))]
    return mesh("rb", v, f, m, False)


RB1, RB2 = reg(railbig(stl, -2.4, 8)), reg(railbig(rust, -2.4, 8))
GRV, SLV = reg(box((0, 2.8, 1.0), (.13, 10.4, .012), blk, 0)), reg(box((0, 2.8, 1.004), (.15, 10.4, .03), silv, .005))
CUTT = reg(empty("cutt"))
o = cyl((0, 0, .42), .42, .12, flat("disk", (.60, .62, .66), .2, .9), 48, None, CUTT)
o.rotation_euler = (0, PI / 2, 0)
WHB = reg(empty("whb"))
o = lathe("whbl", [(0, -.35), (1.75, -.35), (1.75, -.24), (1.50, -.16), (1.47, .42), (1.2, .42), (1.1, .2), (0, .2)], stl, 80)
o.parent, o.rotation_euler = WHB, (0, PI / 2, 0)
FLK = pool(60, rust, 1)
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.6, .15, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
CLK = reg(empty("clk"))
o = cyl((0, 0, 0), 1.45, .16, blk, 72, None, CLK)
o.rotation_euler = (PI / 2, 0, 0)
o = cyl((0, -.05, 0), 1.33, .12, face, 72, None, CLK)
o.rotation_euler = (PI / 2, 0, 0)
for i in range(12):
    a = PI / 6 * i
    o = box((1.13 * math.sin(a), -.13, 1.13 * math.cos(a)), (.07, .03, .22), handm, 0)
    o.rotation_euler, o.parent = (0, a, 0), CLK
PIEV = flat("piev", (1, .60, .05), .5, 0, .6)
PIE = [reg(mesh("pie", [(0, -.125, 0), (1.0 * math.sin(PI / 30 * i), -.125, 1.0 * math.cos(PI / 30 * i)), (1.0 * math.sin(PI / 30 * (i + 1)), -.125, 1.0 * math.cos(PI / 30 * (i + 1)))], [(0, 2, 1)], PIEV, False)) for i in range(30)]
HANDC = reg(box((0, 0, 0), (.06, .04, 1.05), red, 0))


def before(k, s):
    lit(lampa, 0, (.25, .02, .015))
    lit(lampb, 0, (.25, .02, .015))
    lit(okm, 0, (.05, .08, .05))
    LONG.location, LONG.rotation_euler, TRN.rotation_euler = (0, 0, 0), (0, 0, 0), (0, 0, 0)
    SHORT.location = RECV.location = (0, 0, 0)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def town(train=None):
    for o in (SKYP, LAND, LONG, HOUS, ROADP):
        show(o, True)
    if train is not None:
        show(TRN, True)
        TRN.location = (0, train, -.02)


def street(s, x=None, up=0.0, on=True):
    """道に立って見た踏切。x=電車の先頭(右から左へ走る)。up=棒の上がり。"""
    for o in (SKYP, LANDR, LONG, HOUS):
        show(o, True)
    LONG.location, LONG.rotation_euler = (-25, 0, 0), (0, 0, -PI / 2)
    if x is not None:
        show(TRN, True)
        TRN.location, TRN.rotation_euler = (x, 0, -.02), (0, 0, -PI / 2)
    GT.put((2.05, -2.3, .1), 0, 0)
    GT.a.rotation_euler = (0, PI + 1.45 * up, 0)
    if on:
        blink(s)


def ring(s, p, k=1.0):
    """鳴っている印。"""
    for i in range(12):
        a = 2 * PI * i / 12
        t = (s * 1.8 + (i % 2) * .5) % 1
        r = (.85 + .75 * t) * k
        put(NOISE[i], (p[0] + r * math.cos(a), p[1], p[2] + r * math.sin(a)), .075 * (1 - t) * k)


# ================ 場面 ================
@sh("f1a")
def _(u, s, d, at):                                              # 線路はからっぽ。鳴り始める
    c = at["鳴り"]
    street(s, None, 1 - ease((s - c - .2) / 1.0), s > c - .1)
    if s > c - .1:
        ring(s, (2.05, -2.5, 2.65), .8)
    cap((-.7 + .5 * u, -12.4, 3.2), (.15, 0, 2.0), 800)


@sh("f2a")
def _(u, s, d, at):                                              # ずっと奥に、小さな電車
    town(62 - 13 * s)
    e = ease(s / d)
    cap((2.4, -7.5 + 3 * e, 4.6 + 1.6 * e), (0, 14, 1.0), 800)


@sh("f2b")
def _(u, s, d, at):                                              # 線路のわきを歩く人
    for o in (SKYP, LAND, LONG, HOUS):
        show(o, True)
    w = math.sin(s * 9)
    FOLK.put((-3.3, 7 - 1.2 * s, -.04 + .04 * abs(w)), 0, 1.35, ((.5 * w, .4), (-.5 * w, .4)), ((-.5 * w, .2), (.5 * w, .2)))
    cap((-1.9 - .3 * u, -4.2, 3.0), (-2.4, 6, 1.4), 800)


@sh("f3a")
def _(u, s, d, at):                                              # だれが見つけた?
    street(s)
    FOLK.put((-.6, -4.0, .30), PI + .3, 1.0, ((.2, .3), (2.2, 1.6)), head=(0, .5 * math.sin(s * 3)))
    cap((-.5 + .5 * u, -11.8, 3.2), (.2, 0, 1.95), 800)


@sh("f3b")
def _(u, s, d, at):                                              # レールが光る
    studio(BLUE, back=8)
    show(SHORT, True)
    e = ease((s - at["レール"] + .1) / .4)
    for i in range(110):
        q = -1 if i % 2 else 1
        put(BLT[i], (q * GA, -3.2 + 8.2 * ((SP[i, 0] + s * .5 * q) % 1), .37), .07 * e)
    cap((1.2 - .6 * u, -7.8, 4.6), (0, .4, .5), 460)


@sh("f4a")
def _(u, s, d, at):                                              # 上から。電気がぐるっと
    studio(TEAL, back=8)
    circuit(s)
    cap((.8 - .5 * u, -8.6, 8.4), (0, -.7, .2), 520, 32)


@sh("f4b")
def _(u, s, d, at):                                              # 受け取る機械が、緑に
    studio(TEAL, back=8)
    circuit(s + 2)
    cap((.9 - .5 * u, -9.6, 3.6), (0, -2.4, .75), 420)


@sh("f5a")
def _(u, s, d, at):                                              # 電車が来る
    studio(GOLD, back=20)
    show(SHORT, True)
    show(TRN, True)
    TRN.location = (0, 9 - 8.4 * ease(s / d), -.02)
    for i in range(70):
        q = -1 if i % 2 else 1
        put(BLT[i], (q * GA, -3.2 + 8.2 * ((SP[i, 0] + s * .25 * q) % 1), .37), .06)
    cap((-2.6 + .8 * u, -8.8, 3.6), (0, 0, 1.35), 520)


@sh("f5b")
def _(u, s, d, at):                                              # 輪軸が 2 本のレールを渡す
    studio(GOLD, back=8)
    c = at["つないで"]
    e = ease(s / max(.4, c))
    y = 4.2 - 3.9 * e
    circuit(s + 3, y)
    axle(y, y / .41)
    cap((1.5 - .6 * u, -6.0, 3.6), (0, .5, .5), 440)


@sh("f6a")
def _(u, s, d, at):                                              # 近道。機械の緑が消える
    studio(BLUE, back=8)
    circuit(s + 1, 1.2)
    axle(1.2)
    t = ease((s - at["届きません"] + .1) / .25) if "届きません" in at else 0
    if t > .05:
        arrow((1.75, YR - .75, .6), (1.75 - .95 * t, YR - .75, .6), .08, red)
    cap((.8 - .5 * u, -8.6, 8.2), (0, -.8, .2), 520, 32)


@sh("f6b")
def _(u, s, d, at):                                              # 鳴る
    studio(RED, back=6)
    c = at["鳴る"]
    GT.put((.0, 0, 0), 0, 1)
    if s > c - .1:
        blink(s + .1)
        ring(s, (0, -.25, 2.55), 1.0)
    cap((-.5 + .4 * u, -8.0, 2.9), (0, 0, 2.35), 440)


@sh("f7a")
def _(u, s, d, at):                                              # 届いたら鳴る、にばつ
    studio(TEAL, back=8)
    circuit(s)
    t = ease((s - at["ではなく"] + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.rotation_euler, CROSS.scale = (0, -4.0, 2.2), (-.75, 0, 0), (.75 + .6 * (1 - t),) * 3
    cap((.9 - .5 * u, -9.4, 5.2), (0, -1.5, .75), 460)


@sh("f7b")
def _(u, s, d, at):                                              # 首をかしげる人
    studio(TEAL, back=6)
    GT.put((1.0, .3, 0), 0, 1)
    blink(s)
    FOLK.put((-.75, -.3, 0), .4, 1.55, ((.2, .3), (2.3, 1.7)), head=(0, .25 + .1 * math.sin(s * 4)), tilt=(0, .06))
    cap((.4 - .4 * u, -9.0, 2.7), (.1, 0, 2.05), 440)


@sh("f8a")
def _(u, s, d, at):                                              # 線が切れる
    studio(RED, back=8)
    c = at["切れたら"]
    circuit(s, None, None if s < c else 1)
    show(WIR[1][0], False)
    g = .42 * ease((s - c) / .15)
    span(CUTA, (.5, YT + .75, .42), (.71 - g * .3, YT + .75 - .15 * g, .40 + g * .5), .045)
    span(CUTB, (.71 + g * .3, YT + .75 + .1 * g, .40 + g * .5), (GA, YT + .75, .40), .045)
    span(CUTC, (GA, YT + .75, .40), (GA, YT, .36), .045)
    for o in (CUTA, CUTB, CUTC):
        show(o, True)
    if c - .05 < s < c + .3:
        for i in range(12):
            a = 2 * PI * i / 12
            t = (s - c) / .3
            put(NOISE[i], (.71 + .7 * t * math.cos(a), YT + .75, .5 + .7 * t * math.sin(a)), .06 * (1 - t))
    cap((2.6 - .5 * u, .4, 3.6), (.45, YT + .5, .5), 400)


CUTA, CUTB, CUTC = [reg(cyl((0, 0, 0), 1, 1, wirem, 16)) for _ in range(3)]


@sh("f8b")
def _(u, s, d, at):                                              # 届かず、鳴る
    studio(RED, back=6)
    show(RECV, True)
    RECV.location = (-1.0, 2.7 - YR - 2.4, .0)
    lit(okm, 0, (.05, .08, .05))
    c = at["鳴ります"]
    GT.put((.75, .3, 0), 0, 1)
    if s > c - .1:
        blink(s)
        ring(s, (.75, 0, 2.55), .85)
    cap((-.5 + .4 * u, -8.8, 3.0), (0, 0, 2.05), 440)


@sh("f9a")
def _(u, s, d, at):                                              # 静かな踏切に、ばつ
    studio((.10, .12, .18), back=6)
    GT.put((0, 0, 0), 0, 1)
    t = ease((s - at["静かに"]) / .25)
    show(CROSS, t > .02)
    CROSS.location, CROSS.rotation_euler, CROSS.scale = (0, -1.0, 2.4), (0, 0, 0), (.95 + .6 * (1 - t),) * 3
    cap((-.5 + .4 * u, -8.6, 2.9), (0, 0, 2.2), 420)


@sh("f9b")
def _(u, s, d, at):                                              # 鳴りっぱなしなら、だれも入らない
    street(s)
    ring(s, (2.05, -2.5, 2.65), .8)
    show(CAR, True)
    CAR.location, CAR.rotation_euler = (-.35, -4.4, .30), (0, 0, PI / 2)
    cap((-1.5 + .5 * u, -13.0, 4.6), (.2, 0, 1.6), 800)


@sh("f10a")
def _(u, s, d, at):                                              # レールがさびる
    studio(TEAL, back=6)
    e = s > at["さびです"]
    show(RB2 if e else RB1, True)
    for i in range(60):
        a = SP[i]
        put(FLK[i], ((a[0] - .5) * .42, -2.3 + 5.5 * a[1], 1.0 + .01), (.05 * a[2] + .02, .06, .02) if e else 0)
    cap((2.3 - .6 * u, -5.4, 3.6), (0, .4, .75), 420)


def rbolts(s, on, x=0.0):
    for i in range(34):
        t = (SP[i, 0] + s * .7) % 1
        if on:
            put(BLT[i], (x + .10 * (SP[i, 1] - .5), 1.0, 2.4 - 2.0 * t), .055)
        else:
            put(BLT[i], (x + .25 * (SP[i, 1] - .5) + .25 * math.sin(i + s * 5) * t, .55 - .5 * t, 1.32 + .8 * (1 - t)), .055)


@sh("f10b")
def _(u, s, d, at):                                              # 車輪が乗っても、さびで止まる
    studio(TEAL, back=6)
    show(RB2, True)
    show(WHB, True)
    WHB.location, WHB.rotation_euler = (.05, 1.2, 2.50), (0, 0, 0)
    for i in range(40):
        t = (SP[i, 0] + s * .8) % 1
        put(BLT[i], (.46, 1.2 - .5 + 1.0 * SP[i, 1], 3.6 - 2.45 * t if t < .8 else 1.64), .06)
    t = ease((s - at["電気が"]) / .25)
    show(CROSS, t > .02)
    CROSS.location, CROSS.rotation_euler, CROSS.scale = (.35, -1.4, 1.15), (0, 0, 0), (.42 + .4 * (1 - t),) * 3
    cap((2.2 - .5 * u, -7.4, 2.9), (.15, 0, 1.6), 440)


@sh("f11a")
def _(u, s, d, at):                                              # みぞをほる
    studio(GOLD, back=6)
    show(RB1, True)
    show(GRV, True)
    y = -2.2 + 4.2 * ease(s / d)
    GRV.location, GRV.scale = (0, -2.4 + (y + 2.4) / 2, 1.0), (1, max(.01, (y + 2.4) / 10.4), 1)
    show(CUTT, True)
    CUTT.location, CUTT.rotation_euler = (0, y, .96), (s * 20, 0, 0)
    CUTT.location = (0, y, 1.0)
    CUTT.rotation_euler = (0, 0, 0)
    for i in range(12):
        t = (SP[i, 0] + s * 2.5) % 1
        put(NOISE[i], ((SP[i, 1] - .5) * .5, y - .3 - 1.2 * t, 1.05 + 1.4 * t - 1.6 * t * t), .035)
    cap((1.9 - .5 * u, -5.4, 3.7), (0, 0, .85), 420)


@sh("f11b")
def _(u, s, d, at):                                              # 銀が入る
    studio(GOLD, back=6)
    show(RB1, True)
    c = at["銀を"]
    e = ease((s - c + .15) / .7)
    show(GRV, True)
    GRV.location, GRV.scale = (0, 2.8, 1.0), (1, 1, 1)
    show(SLV, e > .01)
    SLV.location, SLV.scale = (0, -2.4 + 5.2 * e, 1.004), (1, max(.01, e), 1)
    cap((1.3 - .5 * u, -5.0, 3.1), (0, .2, .85), 420)


@sh("f12a")
def _(u, s, d, at):                                              # 30 秒の時計
    studio(BLUE, back=6)
    show(CLK, True)
    CLK.location = (0, 0, 2.05)
    n = int(30 * ease(s / (at["30秒"] + .3)))
    for i in range(30):
        show(PIE[i], i < n)
        PIE[i].location = (0, 0, 2.05)
    show(HANDC, True)
    a = PI / 30 * n
    HANDC.location, HANDC.rotation_euler = (.5 * math.sin(a), -.17, 2.05 + .5 * math.cos(a)), (0, a, 0)
    cap((.5 - .4 * u, -7.6, 2.5), (0, 0, 2.0), 420)


@sh("f12b")
def _(u, s, d, at):                                              # くぐろうとする人に、ばつ
    studio(RED, back=6)
    GT.put((1.75, .4, 0), 0, 0)
    GT.a.rotation_euler = (0, PI, 0)
    blink(s)
    c = at["くぐる"]
    e = ease((s - c + .3) / .5)
    FOLK.put((-.55, -.35 + .2 * e, 0), PI, 1.25, ((.4, .5), (.4, .5)), ((.6 * e, .9 * e), (.3 * e, .9 * e)), tilt=(.75 * e, 0))
    t = ease((s - c - .25) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.rotation_euler, CROSS.scale = (-.5, -1.6, 1.35), (0, 0, 0), (.7 + .5 * (1 - t),) * 3
    cap((.4 - .4 * u, -9.6, 2.9), (.15, 0, 1.85), 460)


def xing(s, x, up):
    """横から見た踏切。車は +x へ。"""
    studio(TEAL, back=8)
    show(SHORT, True)
    SHORT.location = (-1.6, 0, 0)
    show(BOARD, True)
    show(CAR, True)
    CAR.location, CAR.rotation_euler = (x, 0, .34), (0, 0, 0)
    GT.put((1.45, 1.35, 0), PI / 2, 0, .85)
    GT.a.rotation_euler = (0, PI + 1.2 * up, 0)
    blink(s)


BOARD = reg(box((-.3, 0, .20), (6.4, 2.3, .26), road, .01))


@sh("f13a")
def _(u, s, d, at):                                              # 中に取り残された車。ゆっくり前へ
    c = at["ゆっくり"] if "ゆっくり" in at else .8
    xing(s, -1.75 + .9 * ease((s - c + .1) / .8), 0)
    cap((-.6 + .4 * u, -9.6, 4.0), (-.1, 0, 1.25), 460)


@sh("f13b")
def _(u, s, d, at):                                              # 棒がはね上がる
    c = at["はね"]
    e = ease((s - .1) / max(.4, c + .4))
    x = -.85 + 2.3 * e
    xing(s + 2, x, ease((x + .15) / 1.0))
    cap((-.4 + .4 * u, -9.4, 3.6), (.2, 0, 1.45), 460)


@sh("f14a")
def _(u, s, d, at):                                              # 電車が通る
    street(s, 6 - 9 * s)
    cap((-.9 + .5 * u, -12.4, 3.3), (.15, 0, 2.0), 800)


@sh("f14b")
def _(u, s, d, at):                                              # レールの中の電気
    studio(GOLD, back=8)
    circuit(s + 2, 1.4)
    axle(1.4)
    cap((1.6 - .7 * u, -6.6, 5.4), (0, .7, .4), 460)


@sh("f15a")
def _(u, s, d, at):                                              # 棒の手前で待つ人
    street(s)
    FOLK.put((-.6, -4.0, .30), PI, 1.0, ((.1, .2), (.1, .2)))
    cap((-.5 + .5 * u, -11.8, 3.2), (.2, 0, 1.95), 800)


@sh("f15b")
def _(u, s, d, at):                                              # 数えているうちに、電車が来る
    street(s, 6.5 - 9 * max(0, s - d * .55))
    ring(s, (2.05, -2.5, 2.65), .7)
    FOLK.put((-.6, -4.0, .30), PI, 1.0, ((.1, .2), (1.9 + .25 * math.sin(s * 7), 1.2)))
    cap((-.3 - .4 * u, -11.6 + .4 * u, 3.2), (.2, 0, 1.95), 800)