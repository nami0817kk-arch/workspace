"""パンタグラフの場面。横から見る場面は x が進む向き、正面から見る場面は y が進む向き。屋根が z=0、電線が z=WZ。ずれの大きさは分かりやすく大きくした想像図。"""
kit()
SP = RNG.random((400, 6))
WZ, SL = 3.0, 2.6                                                # 電線の高さ・板の長さ
bodym, bodyb, winm = flat("bodym", (.86, .88, .90), .22), flat("bodyb", (.02, .14, .50), .25), flat("winm", (.03, .04, .06), .1)
armm, roofm, polem = flat("armm", (.72, .10, .04), .35), flat("roofm", (.55, .57, .60), .4), flat("polem", (.50, .52, .54), .6)
stripm, stripg = flat("stripm", (.16, .15, .15), .45, .5), glowm("stripg", (.13, .125, .13), 0, .4)
gravel, railm, sleeper = flat("gravel", (.30, .27, .24), .95), flat("railm", (.55, .55, .57), .25, .9), flat("sleeper", (.45, .43, .40), .8)
iron, powd, soot = flat("iron", (.30, .31, .33), .35, .8), flat("powd", (.34, .35, .38), .6, .5), flat("soot", (.03, .025, .02), .9)
locom, goldp, lubm = flat("locom", (.02, .20, .24), .3), flat("goldp", (.85, .58, .12), .35, .8), flat("lubm", (.02, .22, .70), .4, 0, .3)
owlb, owlw, beak = flat("owlb", (.36, .20, .09), .85), flat("owlw", (.80, .70, .54), .85), flat("beak", (.90, .50, .04), .4)
wind = alpha("wind", (.70, .92, 1), .55, .9)
skyb = flat("skyb", (.16, .42, .78), 1, 0, .55)


def setv(o, v):
    o.data.vertices.foreach_set("co", [q for p in v for q in p])
    o.data.update()


def line(o, pts):
    sp = o.data.splines[0]
    sp.points.foreach_set("co", [q for p in pts for q in (*p, 1)])


# ---- 電車(屋根が z=0) ----
CAR = reg(empty("car"))
box((0, 0, -1.7), (30, 3.2, 3.4), bodym, .55).parent = CAR
for q in (-1, 1):
    box((0, q * 1.61, -2.35), (29, .03, .34), bodyb, 0).parent = CAR
    for i in range(22):
        box((-13.6 + 1.3 * i, q * 1.61, -1.45), (.72, .03, .62), winm, 0).parent = CAR
_sq = lambda v, n: math.copysign(abs(v) ** n, v)
_nr = lambda t: math.sqrt(max(0, 1 - t ** 2.2))                  # 先頭の細くなり方
mesh("nose", *grid(41, 33, lambda i, j: (14.2 + 6.2 * i / 40, -1.605 * _nr(i / 40) ** .8 * _sq(math.cos(2 * PI * j / 32), .32), -3.0 + (1.30 if math.sin(2 * PI * j / 32) < 0 else -.35 + 3.36 * _nr(i / 40)) * _sq(math.sin(2 * PI * j / 32), .32) + .35 * (math.sin(2 * PI * j / 32) > 0))), bodym).parent = CAR
ball(1, winm, 4, CAR, (17.6, 0, -.92), (1.2, .70, .42))
LOCO = reg(empty("loco"))
box((0, 0, -1.5), (9, 3.0, 3.0), locom, .25).parent = LOCO
for i in range(5):
    box((-3 + 1.5 * i, -1.51, -1.0), (.8, .04, .7), winm, .02).parent = LOCO
box((0, -1.51, -2.3), (9, .04, .16), yel, 0).parent = LOCO
for x in (-3.2, -1.4, 1.4, 3.2):
    cyl((x, -1.3, -3.2), .62, .3, blackm, 36, None, LOCO).rotation_euler = (PI / 2, 0, 0)

# ---- パンタグラフ ----
HEAD, HEADR = reg(empty("head")), reg(empty("headr"))            # すり板の頭と、ローラーの頭
STRIPS = [box((q * .24, 0, .02), (.24, SL, .16), stripm, .02) for q in (-1, 1)]
for o in STRIPS:
    o.parent = HEAD
for q in (-1, 1):
    tube("horn", [(x * .24, q * (SL / 2 + a), -.02 - b) for x, a, b in ((-1, 0, 0), (-.7, .32, .05), (-.3, .60, .22), (0, .72, .46), (.3, .60, .22), (.7, .32, .05), (1, 0, 0))], .05, armm).parent = HEAD
box((0, 0, -.12), (.62, .9, .10), armm, .02).parent = HEAD
ROLL = cyl((0, 0, -.07), .17, SL, copper, 40, None, HEADR)
ROLL.rotation_euler = (PI / 2, 0, 0)
MARK = [box((.15 * math.cos(a), 0, .15 * math.sin(a)), (.06, SL * .9, .06), blackm, 0) for a in np.arange(3) * PI * 2 / 3]
SPIN = empty("spin", HEADR, (0, 0, -.07))
for o in MARK:
    o.parent = SPIN
BASE = reg(empty("base"))
box((0, 0, .10), (1.5, 1.1, .20), roofm, .05).parent = BASE
for x in (-.5, .5):
    lathe("ins", [(0, 0), (.16, 0), (.16, .06), (.09, .08), (.16, .14), (.09, .18), (.16, .24), (.09, .30), (0, .30)], white, 24).parent = BASE
    BASE.children[-1].location = (x, 0, .16)


def panta(h=WZ, p=(0, 0, 0), yaw=0.0, head=None, tilt=0.0, m=None, tip=None):
    """h=頭の上の面の高さ。yaw=PI/2 で正面向き(板が x にのびる)。"""
    m, head = m or armm, HEAD if head is None else head
    c, s_ = math.cos(yaw), math.sin(yaw)
    P = lambda x, y, z: (p[0] + x * c - y * s_, p[1] + x * s_ + y * c, p[2] + z)
    show(BASE, True)
    BASE.location, BASE.rotation_euler = p, (0, 0, yaw)
    H, a, b = h - .30 - .42, 1.65, 1.85
    H = min(H, a + b - .02)
    v = (a * a - b * b + H * H) / (2 * H)
    k = math.sqrt(max(0, a * a - v * v))
    z0 = .42
    for q in (-.16, .16):
        bar(m, P(.1, q, z0), P(-k, q * .7, z0 + v), .075)
        bar(m, P(-k, q * .7, z0 + v), P(0, q * 1.6, z0 + H), .055)
    bar(m, P(-k, -.3, z0 + v), P(-k, .3, z0 + v), .11)
    bar(steel, P(-.45, 0, z0 - .02), P(-k * .8, 0, z0 + v * .84), .03)
    if head:
        show(head, True)
        head.location, head.rotation_euler = P(0, 0, h - .10) if tip is None else tip, (0, tilt, yaw)


# ---- 電線と柱(横から) ----
WIRE = reg(cyl((0, 0, 0), .055, 90, copper, 16))
WIRE.rotation_euler = (0, PI / 2, 0)
MESS = reg(tube("mess", [(x, 0, WZ + 1.15 + .55 * (1 - math.cos((x % 12) / 12 * 2 * PI + PI)) / 2) for x in np.arange(-48, 48.1, .5)], .035, blackm, 2))
DROP = reg(prisms("drop", [((x, 0, WZ), (x, 0, WZ + 1.15 + .55 * (1 - math.cos((x % 12) / 12 * 2 * PI + PI)) / 2), .015) for x in np.arange(-48, 48.1, 2)], blackm))
POLE = reg(prisms("pole", [b for x in np.arange(-48, 49, 12) for b in (((x, 3.4, -6), (x, 3.4, WZ + 2.4), .16), ((x, 3.4, WZ + 1.9), (x, 0, WZ + 1.75), .06), ((x, 3.4, WZ + .3), (x, .1, WZ + .1), .045))], polem))
SKYW = reg(mesh("skyw", [(-300, 40, -40), (300, 40, -40), (300, 40, 200), (-300, 40, 200)], [(0, 1, 2, 3)], skyb, False))
HILL = reg(mesh("hill", *grid(160, 2, lambda i, j: (-80 + i, 30, -30 if j == 0 else -2.4 + 1.6 * math.sin(i * .21) + .9 * math.sin(i * .53 + 1))), flat("hillm", (.07, .22, .10), 1), False))
GRND = reg(box((0, 10, -5.2), (180, 60, .6), gravel, 0))


def run(s, v=26.0, ground=True):
    """外の景色ごと、後ろへ流れる。"""
    for o in (WIRE, MESS, DROP, POLE, SKYW, HILL) + ((GRND,) if ground else ()):
        show(o, True)
    WIRE.location = (0, 0, WZ + .055)
    x = -((s * v) % 12)
    for o in (MESS, DROP, POLE):
        o.location.x = x
    HILL.location.x = -(s * 1.2)


def wire():
    show(WIRE, True)
    WIRE.location = (0, 0, WZ + .055)


# ---- ジグザグの電線(正面・上から。y が進む向き) ----
PIT, AMP = 9.0, .95
ZY = np.linspace(-9, 90, 199)
ZW = reg(tube("zw", [(0, y, 0) for y in ZY], .055, copper, 3))
ZP = [reg(empty("zp")) for _ in range(12)]
for e in ZP:
    prisms("zpp", [((2.9, 0, -5), (2.9, 0, 4.6), .13), ((2.9, 0, 3.5), (0, 0, WZ + .22), .05)], polem).parent = e
RAILS = reg(empty("rails"))
for q in (-1, 1):
    box((q * .95, 40, -4.2), (.13, 110, .24), railm, 0).parent = RAILS
SLP = reg(prisms("slp", [((-1.6, y, -4.42), (1.6, y, -4.42), .16) for y in np.arange(-12, 92, 1.2)], sleeper))


def zig(y):
    t = (y / PIT) % 2
    return AMP * (1 - 2 * abs(1 - t))


def zigzag(off, amp=1.0, poles=True, z=WZ + .055):
    show(ZW, True)
    line(ZW, [(zig(y + off) * amp, y, z) for y in ZY])
    if poles:
        for i, e in enumerate(ZP):
            y = i * PIT - off % PIT
            if y < 88:
                show(e, True)
                e.location = (0, y, 0)


def track(off):
    show(RAILS, True)
    show(SLP, True)
    show(GRND, True)
    SLP.location.y = -(off % 1.2)


# ---- 減っていく板(正面から。x が板の長さ) ----
NX = 121
XS = np.linspace(-SL / 2, SL / 2, NX)
_f = []
for i in range(NX - 1):
    a, b = 4 * i, 4 * i + 4
    _f += [(a, b, b + 2, a + 2), (b + 1, a + 1, a + 3, b + 3), (a + 2, b + 2, b + 3, a + 3)]
_f += [(0, 2, 3, 1), (4 * NX - 4, 4 * NX - 3, 4 * NX - 1, 4 * NX - 2)]
WEAR = reg(mesh("wear", [(0, 0, 0)] * (4 * NX), _f, stripg, False))
WEARC = reg(mesh("wearc", [(0, 0, 0)] * (4 * NX), _f, copper, False))
HOLD = reg(box((0, 0, 0), (SL + .1, .46, .16), armm, .03))


def worn(h, z=0.0, o=None, hold=True):
    """h(x)=残っている厚み。"""
    o = o or WEAR
    show(o, True)
    setv(o, [(x, y, z + (t and h(x))) for x in XS for y, t in ((-.18, 0), (.18, 0), (-.18, 1), (.18, 1))])
    if hold:
        show(HOLD, True)
        HOLD.location = (0, 0, z - .08)


CHIP = pool(60, stripm, 1)
CHIPC = pool(70, copper, 1)
SPK = pool(50, spark, 1)


def spray(L, s, p, n=40, v=2.4, r=.05, dx=1.0, rate=1.6, up=1.0):
    """1 点から飛び散って落ちる粒。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * rate) % 1
        k = t / rate
        put(L[i], (p[0] + dx * (a[1] - .5) * v * k * 2, p[1] - a[2] * v * k * .8, p[2] + (a[3] * 2.4 * up) * k - 4.9 * k * k), r * (.5 + a[4]) * (1 - t * .6))


# ---- 小物 ----
DIAL = reg(empty("dial"))
lathe("dl", [(0, 0), (2.0, 0), (2.15, .1), (2.15, .3), (2.0, .3), (2.0, .16), (0, .16)], blackm, 80).parent = DIAL
for i in range(9):
    a = math.radians(220 - 32.5 * i)
    m_ = box((1.68 * math.cos(a), 1.68 * math.sin(a), .19), (.34, .07, .04), white if i < 7 else red, 0)
    m_.rotation_euler, m_.parent = (0, 0, a), DIAL
NEED = empty("need", DIAL, (0, 0, .24))
box((.72, 0, 0), (1.5, .09, .05), yel, .01).parent = NEED
cyl((0, 0, .26), .2, .12, steel, 32, None, DIAL)
MOLD = reg(empty("mold"))
for y, h in ((-.62, .55), (.62, 1.0)):
    box((0, y, h / 2), (3.2, .22, h), steel, .03).parent = MOLD
for q in (-1, 1):
    box((q * 1.7, 0, .5), (.24, 1.46, 1.0), steel, .03).parent = MOLD
box((0, 0, -.1), (3.8, 1.7, .24), iron, .04).parent = MOLD
PRESS = reg(empty("press"))
box((0, 0, .4), (3.1, 1.0, .8), steel, .03).parent = PRESS
cyl((0, 0, 2.6), .42, 3.6, alu, 40, None, PRESS)
HEAP = reg(box((0, 0, .5), (3.1, 1.0, 1), powd, .04))
HOT = reg(box((0, 0, 0), (3.0, .9, .34), glowm("hotm", (.30, .30, .32), 0, .4), .03))
hotm = HOT.data.materials[0]
PDR = pool(110, powd, 1)
CAND = [reg(box((0, 0, 0), (1.5, .55, .30), m, .03)) for m in (copper, goldp, iron)]
STAND = [reg(cyl((0, 0, 0), .80, .5, white, 48)) for _ in range(3)]
PINS = []
for m in (red, blu):
    e = reg(empty("pin"))
    cyl((0, 0, .55), .02, 1.1, m, 24, .24, e)
    ball(.34, m, 4, e, (0, 0, 1.25))
    PINS.append(e)
TOYT = reg(empty("toyt"))
box((0, 0, .26), (1.5, .42, .44), bodym, .12).parent = TOYT
box((0, -.215, .30), (1.3, .02, .12), winm, 0).parent = TOYT
box((0, -.215, .14), (1.4, .02, .06), bodyb, 0).parent = TOYT
BEAD = [reg(ball(.26, glowm(f"bead{i}", (1, .55, .05), 0), 4)) for i in range(3)]
_wy = lambda t: (-2.3 + 4.6 * t, 1.1 * math.sin(t * PI), .04)
ROUTE = reg(tube("route", [_wy(t) for t in np.linspace(0, 1, 40)], .06, white, 3))
GRAIN = pool(130, lubm, 2)
GRAIN2 = pool(60, goldp, 2)
WND = pool(150, wind, 2)

# フクロウ
OWL = reg(empty("owl"))
ball(1, owlb, 5, OWL, (0, 0, 1.35), (.95, .82, 1.32))
ball(1, owlw, 5, OWL, (0, -.22, 1.15), (.72, .70, 1.0))
OH = empty("oh", OWL, (0, 0, 2.75))
ball(1, owlb, 5, OH, (0, 0, 0), (.95, .82, .78))
for q in (-1, 1):
    ball(1, owlw, 4, OH, (q * .36, -.50, .02), (.44, .34, .48))
    ball(.20, yel, 4, OH, (q * .36, -.80, .06))
    ball(.12, blackm, 4, OH, (q * .36, -.93, .06))
    ball(1, owlb, 5, OWL, (q * .92, .05, 1.4), (.26, .62, 1.12))
    for k in range(3):
        cyl((q * .34 + (k - 1) * .13, -.55, .06), .05, .34, beak, 12, .02, OWL).rotation_euler = (PI / 2, 0, 0)
cyl((0, -.92, -.14), .11, .30, beak, 16, .01, OH).rotation_euler = (PI * .82, 0, 0)
BRAN = reg(cyl((0, 0, -.12), .16, 8, wood, 20))
BRAN.rotation_euler = (0, PI / 2, .1)
# 羽(ふちにギザギザ)
_n = 90
_w = lambda t: .62 * math.sin(min(1, t * 1.25 + .08) * PI * .5) * (1 - max(0, t - .72) ** 2 * 11)
_pt = [(-3 + 6 * k / _n, max(.03, _w(k / _n)) * .62) for k in range(_n + 1)]
_lo = [(-3 + 6 * k / _n, -max(.03, _w(k / _n)) * 1.15) for k in range(_n + 1)]
FEA = reg(empty("fea"))
mesh("fv", [(x, -.02, z) for x, z in _pt] + [(x, -.02, z) for x, z in _lo], [(i, _n + 1 + i, _n + 2 + i, i + 1) for i in range(_n)], owlb, False).parent = FEA
for j in range(6):
    x = -2.3 + j * .95
    mesh("fs", [(x, -.035, _w((x + 3) / 6) * .56), (x + .26, -.035, _w((x + 3.26) / 6) * .56), (x + .12, -.035, -_w((x + 3.1) / 6) * 1.05), (x - .16, -.035, -_w((x + 2.84) / 6) * 1.05)], [(0, 3, 2, 1)], owlw, False).parent = FEA
tube("fq", [(-3.7, -.05, 0), (-3, -.05, 0), (2.9, -.05, .02)], .05, owlw, 3).parent = FEA
COMB = prisms("comb", [((x, -.03, _w((x + 3) / 6) * .60), (x + .10, -.03, _w((x + 3) / 6) * .60 + .30), .022) for x in np.arange(-2.7, 2.2, .11)], owlw)
COMB.parent = FEA
# ギザギザを付けた柱(1 本足)
TP = reg(empty("tp"))
ext_ = [(-.55, 0), (-.30, .16), (.10, .20), (.48, .10), (.62, 0), (.48, -.10), (.10, -.20), (-.30, -.16)]
mesh("tpc", [(x, y, z) for z in (0, 2.62) for x, y in ext_], [tuple(range(7, -1, -1)), tuple(range(8, 16))] + [(i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i) for i in range(8)], bodym, False).parent = TP
TEETH = []
for k in range(12):
    for q in (-1, 1):
        o = mesh("tt", [(.34, q * .13, 0), (.02, q * .19, .07), (.02, q * .19, -.07), (.02, q * .38, 0)], [(0, 1, 3), (0, 3, 2), (1, 2, 3), (0, 2, 1)], yel, False)
        o.parent, o.location = TP, (0, 0, .30 + .19 * k)
        TEETH.append((o, k))


def before(k, s):
    ZW.data.bevel_depth = .055
    lit(stripg, 0, (.13, .125, .13))
    lit(hotm, 0, (.30, .30, .32))
    CAR.location = (0, 0, 0)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


# ================ 場面 ================
@sh("p1a")
def _(u, s, d, at):                                              # 走る新幹線。横から前へ
    show(CAR, True)
    run(s, 34)
    CAR.location = (-17.4, 0, .012 * math.sin(s * 40))
    panta(WZ, (-3.2, 0, 0))
    cap((9.0 - 3.0 * u, -16.5, 1.8), (-.5, 0, .1), 950)


@sh("p1b")
def _(u, s, d, at):                                              # カメラが屋根の上へ上がる
    show(CAR, True)
    run(s + 1, 34)
    e = ease(s / 1.1)
    panta()
    cap((3.6 - 1.2 * e, -14 + 4.5 * e, .4 + 4.0 * e), (0, 0, -.6 + 3.0 * e), 700)


@sh("p1c")
def _(u, s, d, at):                                              # 線と板がふれる所
    show(CAR, True)
    run(s + 2, 34)
    panta()
    if s > .2:
        spray(SPK, s, (-.1, -.2, WZ), 14, 1.6, .03, 2.0)
    e = ease(s / 1.4)
    cap((2.2 - .8 * e, -8.5 + 2.5 * e, 4.5 - .5 * e), (0, 0, WZ - .25), 380)


@sh("p2a")
def _(u, s, d, at):                                              # こすれ続ける
    run(s, 34, False)
    panta()
    spray(SPK, s, (-.3, -.1, WZ), 30, 2.2, .035, 2.0)
    cap((1.9 - 1.1 * u, -5.4, 4.0), (0, 0, WZ - .1), 330)


@sh("p3a")
def _(u, s, d, at):                                              # ひざを曲げてのびちぢみ
    studio(BLUE, back=6, z=-.02)
    panta(2.35 + .75 * (.5 - .5 * math.cos(s * 4.2)))
    cap((2.6 - 1.2 * u, -8.4, 3.2), (-.2, 0, 1.45), 430)


@sh("p3b")
def _(u, s, d, at):
    studio(BLUE, back=6, z=-.02)
    panta(3.0)
    e = ease(s / .5)
    cap((2.2 - .4 * e, -7.8 + .9 * e, 3.8), (-.1, 0, 1.6), 410)


@sh("p4a")
def _(u, s, d, at):                                              # たたんだ形から起き上がって、線にふれる
    studio(TEAL, back=6, z=-.02)
    wire()
    e = ease((s - .15) / 1.0)
    panta(1.25 + (WZ - 1.25) * e)
    if e > .98:
        for q in (-1, 1):
            arrow((q * .95, -.6, 1.5), (q * .95, -.6, 1.5 + .95 * ease((s - 1.2) / .5)), .10)
    cap((2.2 - 1.2 * u, -8.8, 3.4), (-.1, 0, 1.7), 440)


@sh("p5a")
def _(u, s, d, at):                                              # てっぺんの板だけ
    studio(GOLD, back=6, z=-.02)
    wire()
    panta()
    e = ease((s - .2) / .9)
    if s > at["板だけ"]:
        for q in (-1, 1):
            arrow((q * 1.5, -1.0, WZ + 1.0), (q * .45, -1.0, WZ + .15), .10, red)
    cap((2.8 - .8 * e, -10 + 3.2 * e, 4.6), (0, 0, 2.2 + .7 * e), 440)


@sh("p5b")
def _(u, s, d, at):                                              # 板を 1 枚取り出して、長さを見せる
    studio(GOLD, back=6)
    worn(lambda x: .32, 1.6, hold=False)
    g = ease((s - .3) / .7)
    arrow2((-SL / 2, -.3, 2.35), (-SL / 2 + max(.02, SL * g), -.3, 2.35), .07, red)
    cap((1.6 - 1.6 * u, -7.2, 3.6), (0, 0, 1.7), 380)


def front(s, amp, off=0.0, v=16.0):
    """正面から。線が奥へのびる。"""
    show(SKYW, True)
    SKYW.location = (0, 60, 0)
    zigzag(off + s * v, amp)
    panta(WZ, (0, 0, 0), PI / 2)


@sh("p6a")
def _(u, s, d, at):                                              # まっすぐな線。いつも板のまん中
    SKYW.location = (0, 60, 0)
    front(s, 0)
    track(s * 16)
    cap((.5 - .5 * u, -7.4, 5.2), (0, 1.5, 2.6), 420)


def bigwire(x, z, y=0.0):
    """切り口がこちらを向いた太い線。"""
    bar(copper, (x, -1.2, z), (x, 2.4, z), .17)


@sh("p6b")
def _(u, s, d, at):                                              # 同じ所だけ、みぞになっていく
    studio(RED, back=6)
    g = .02 + .30 * ease((s - .1) / max(.5, d - .5))
    worn(lambda x: .46 - g * (math.exp(-(x / .20) ** 4)), 1.4)
    bigwire(0, 1.4 + .46 - g + .17)
    spray(CHIP, s, (0, -.3, 1.8), 34, 2.0, .05, 1.6)
    cap((.9 - .9 * u, -6.2, 3.3), (0, 0, 1.65), 360)


@sh("p7a")
def _(u, s, d, at):                                              # ふつうの目の高さ
    front(s, 1)
    track(s * 16)
    cap((.5, -8.0, 3.6), (0, 2, 2.7), 420)


@sh("p7b")
def _(u, s, d, at):                                              # 上へ上がって、見おろす
    zigzag(4.5)
    track(0)
    e = ease(s / 1.3)
    ZW.data.bevel_depth = .055 + .09 * e
    cap((.2, -12 + 21 * e, 5 + 17 * e), (.3, 4 + 6.0 * e, 2 - 2 * e), 1100 + 900 * e)


@sh("p8a")
def _(u, s, d, at):                                              # ふれる所が、右へ左へ
    v = 9.0
    front(s, 1, 4.5, v)
    track(s * v + 4.5)
    x = zig(4.5 + s * v)
    show(glow, True)
    put(SPK[0], (x, -.36, WZ - .02), .11)
    cap((.9 - .6 * u, -6.4, 4.7), (0, .8, 2.75), 400)


@sh("p8b")
def _(u, s, d, at):                                              # 板がまんべんなくへる
    studio(TEAL, back=6)
    g = .26 * ease(s / d)
    x = 1.12 * math.sin(s * 5)
    worn(lambda q: .46 - g, 1.4)
    bigwire(x, 1.4 + .46 - g + .17)
    spray(CHIP, s, (x, -.3, 1.8), 26, 1.8, .045, 1.6)
    cap((-.9 + .9 * u, -6.2, 3.3), (0, 0, 1.65), 360)


@sh("p9a")
def _(u, s, d, at):                                              # 回るローラー
    studio(CREAM, back=6, z=-.02)
    wire()
    panta(WZ, head=HEADR)
    SPIN.rotation_euler = (0, s * 9, 0)
    ROLL.rotation_euler = (PI / 2, 0, 0)
    cap((2.6 - 1.4 * u, -8.2, 4.4), (0, 0, 2.3), 420)


@sh("p9b")
def _(u, s, d, at):                                              # ローラーが外れて落ちる
    studio(RED, back=6, z=-.02)
    wire()
    t = max(0, s - .15)
    z = max(.2, WZ - .10 - 5.5 * t * t)
    panta(WZ - .15 * ease(t * 4), head=HEADR, tip=(.9 * min(t, 1.1), -1.9 * min(t, 1.1), z), tilt=t * 2)
    spray(SPK, s, (0, 0, WZ), 26, 2.6, .04, 2.0)
    cap((1.6 - .6 * u, -8.8, 3.8), (0, 0, 1.75), 440)


@sh("p10a")
def _(u, s, d, at):                                              # 板の頭が、上から乗る
    studio(BLUE, back=6, z=-.02)
    e = ease(s / .8)
    panta(WZ, tip=(0, 0, WZ - .10 + 1.7 * (1 - e)))
    cap((2.6 - 1.2 * u, -8.2, 4.6), (0, 0, 2.4), 420)


@sh("p10b")
def _(u, s, d, at):                                              # 線も板も、同じ銅
    studio(BLUE, back=6)
    worn(lambda x: .46, 1.4, WEARC)
    e = ease(s / .6)
    bigwire(0, 1.4 + .46 + .17 + 1.0 * (1 - e))
    cap((1.4 - 1.0 * u, -6.0, 3.5), (0, 0, 1.75), 360)


BLOB = [reg(ball(1, copper, 4)) for _ in range(9)]


@sh("p11a")
def _(u, s, d, at):                                              # ふれた所が、くっつく
    studio(GOLD, back=6)
    worn(lambda x: .46, 1.4, WEARC)
    e = ease((s - .2) / .9)
    bigwire(0, 1.4 + .46 + .17)
    for i, o in enumerate(BLOB):
        put(o, ((SP[i, 0] - .5) * .36, -.18 - .02 * i % 3, 1.84 + SP[i, 1] * .10), max(.002, e * (.09 + .06 * SP[i, 2])))
    k = ease(s / d)
    cap((.7 - .4 * k, -5.4 + 1.9 * k, 2.7 - .4 * k), (0, 0, 1.80), 300)


@sh("p11b")
def _(u, s, d, at):                                              # 引きはがされて、けずれる
    studio(RED, back=6)
    g = .28 * ease(s / d)
    x = .9 * math.sin(s * 6)
    worn(lambda q: .46 - g * (.75 + .25 * math.sin(q * 17) * math.sin(q * 41 + 1)), 1.4, WEARC)
    bigwire(x, 1.4 + .46 - g + .19)
    spray(CHIPC, s, (x, -.3, 1.8), 60, 3.2, .07, 1.8, 1.5, 1.4)
    cap((.8 - .8 * u, -6.0, 3.2), (0, 0, 1.7), 360)


@sh("p12a")
def _(u, s, d, at):                                              # 板と線のあいだが、あく
    studio(TEAL, back=6)
    worn(lambda x: .46, 1.4)
    e = ease((s - at["離れた"]) / .45)
    bigwire(0, 1.4 + .46 + .17 + .52 * e)
    if e > .5:
        arrow2((.55, -.3, 1.88), (.55, -.3, 2.36), .05, yel)
    cap((.9 - .5 * u, -5.6, 3.2), (0, 0, 1.95), 340)


@sh("p12b")
def _(u, s, d, at):                                              # 火花
    studio((.006, .02, .05), back=6)
    worn(lambda x: .46, 1.4)
    bigwire(0, 1.4 + .46 + .17 + .52)
    x = .16 * math.sin(s * 17)
    arc((x, -.2, 1.88), (0, -.2, 2.36), s, .32, .035)
    glow.location, glow.data.color, glow.data.energy = (0, -1.0, 2.1), (.45, .65, 1), 130 + 90 * math.sin(s * 50)
    spray(SPK, s, (0, -.3, 2.0), 40, 3.0, .04, 1.8)
    cap((.5 - .5 * u, -5.0 + .4 * u, 3.0), (0, 0, 1.95), 190)


@sh("p13a")
def _(u, s, d, at):                                              # 昔の電気機関車
    show(LOCO, True)
    run(s, 34)
    panta(WZ, (1.6, 0, 0))
    cap((5.2 - 3 * u, -15.0, 2.4), (.5, 0, .1), 820)


@sh("p13b")
def _(u, s, d, at):                                              # 針がふりきれる
    studio(GOLD, back=6)
    show(DIAL, True)
    DIAL.location, DIAL.rotation_euler = (0, 0, 2.3), (PI / 2, 0, 0)
    e = ease(s / 1.0)
    NEED.rotation_euler = (0, 0, math.radians(220 - 32.5 * 7.3 * e + (1.6 * math.sin(s * 40) if e > .95 else 0)))
    cap((1.6 - 1.2 * u, -8.6, 2.9), (0, 0, 2.2), 420)


@sh("p13c")
def _(u, s, d, at):                                              # こげて曲がった姿
    studio(RED, back=6, z=-.02)
    panta(1.95, m=soot, tilt=.5, tip=(.25, -.2, 1.78))
    steam(s, .3, 1.7, .7, 2.8, 16, .45, .3)
    cap((2.8 - 1.8 * u, -8.8, 3.4), (0, 0, 1.4), 400)


@sh("p14a")
def _(u, s, d, at):
    show(CAR, True)
    run(s, 34)
    CAR.location = (-15.5, 0, 0)
    panta(WZ, (-4.0, 0, 0))
    cap((11 - 1.5 * u, -14.5, .8), (.8, 0, -.4), 850)


@sh("p14b")
def _(u, s, d, at):                                              # 粉 → 押す → 焼けて赤い
    studio(BLUE, back=6)
    a, b = at["おし固め"], at["焼いた"]
    if s < b:
        show(MOLD, True)
        f, p = ease(s / a), ease((s - a) / .45)
        h = (.08 + .80 * f) * (1 - .55 * p)
        show(HEAP, True)
        HEAP.location, HEAP.scale = (0, 0, h / 2), (1, 1, h)
        show(PRESS, True)
        PRESS.location = (0, 0, 3.6 - (3.6 - h) * p)
        if s < a + .1:
            for i in range(110):
                t = (SP[i, 0] + s * 1.5) % 1
                put(PDR[i], ((SP[i, 1] - .5) * 2.4, (SP[i, 2] - .5) * .7, 4.6 - (4.6 - h) * t * t), .05 + .05 * SP[i, 3])
    else:
        show(HOT, True)
        HOT.location = (0, 0, 1.2)
        lit(hotm, 5 * max(.05, 1 - ease((s - b) / max(.8, d - b))), (1, .22, .03))
        steam(s, 0, 1.4, 2.4, 2.2, 22, .42, .3)
    cap((2.0 - 1.4 * u, -9.0, 4.6), (0, 0, 1.3), 430)


@sh("p15a")
def _(u, s, d, at):
    studio(TEAL, back=8)
    show(ROUTE, True)
    for o, x in zip(PINS, (-2.3, 2.3)):
        show(o, True)
        o.location = (x, 0, 0)
    cap((0, -10.6, 5.4), (0, 0, 1.0), 470)


@sh("p15b")
def _(u, s, d, at):                                              # 3 往復
    S["p15a"](u, s, d, at)
    show(TOYT, True)
    n = 3 * ease(s / (d - .25)) * .9999
    t = n % 1
    q = 1 - abs(1 - 2 * t)
    p, r = _wy(q), _wy(min(1, q + .01))
    TOYT.location, TOYT.scale = (p[0], p[1] - .05, .05), (.8,) * 3
    TOYT.rotation_euler = (0, 0, math.atan2(r[1] - p[1], r[0] - p[0]) if q < .99 else -.5)
    for i, o in enumerate(BEAD):
        show(o, True)
        o.location = ((i - 1) * .85, 0, 3.0)
        lit(o.data.materials[0], 2.2 if n > i + .92 else 0, (1, .55, .05) if n > i + .92 else (.10, .14, .15))


@sh("p16a")
def _(u, s, d, at):                                              # 3 つのうち、2 つが沈む
    studio(CREAM, back=6)
    e = ease((s - at["1つだけ"] + .1) / .5)
    for i, (o, c) in enumerate(zip(CAND, STAND)):
        z = 1.2 if i == 2 else 1.2 - 2.0 * e
        x = (i - 1) * 1.75
        show(o, True)
        show(c, z > -.6)
        o.location, c.location = (x + (0 - x) * e if i == 2 else x, 0, z + .16), (x + (0 - x) * e if i == 2 else x, 0, z - .25)
        o.scale = (1.0 + .5 * e if i == 2 else .92,) * 3
    cap((.8 - .8 * u, -9.4, 4.2), (0, 0, 1.2), 430)


@sh("p16b")
def _(u, s, d, at):                                              # 鉄の粉と、焼けた板
    studio(CREAM, back=6)
    show(HOT, True)
    HOT.location = (0, 0, 1.3)
    e = ease((s - at["焼いた"]) / .5)
    lit(hotm, 3.5 * (1 - e), (1, .22, .03) if e < .5 else (.30, .30, .32))
    for i in range(110):
        a = SP[i]
        t = ease((s - a[0] * .5) / .6)
        put(PDR[i], ((a[1] - .5) * (4.5 - 2.0 * t), -.1 + (a[2] - .5) * .7, 4.4 - 2.95 * t), (.06 + .06 * a[3]) * (1 - ease((t - .85) / .15)))
    cap((1.2 - 1.0 * u, -7.8, 3.6), (0, 0, 1.6), 390)


@sh("p17a")
def _(u, s, d, at):                                              # 板の中に、すべりをよくする粒
    studio(TEAL, back=6)
    worn(lambda x: 1.25, 1.0, hold=False)
    for i in range(130):
        a = SP[i]
        e = ease((s - .2 - a[0] * .8) / .5)
        x, z = (a[1] - .5) * 2.45, 1.08 + a[2] * 1.08
        put(GRAIN[i], (x, -.19 - 2.2 * (1 - e), z + 2.0 * (1 - e)), (.045 + .05 * a[3]) * min(1, e * 4))
    bigwire(1.0 * math.sin(s * 2.4), 2.42)
    cap((1.0 - 1.0 * u, -6.4, 3.0), (0, 0, 1.75), 380)


@sh("p18a")
def _(u, s, d, at):                                              # どこまでも続く線
    zigzag(4.5)
    track(0)
    show(SKYW, True)
    SKYW.location = (0, 60, 0)
    e = ease(s / 2.0)
    cap((-3.4, -10 + 4 * e, 4.4 + 2.2 * e), (.9, 16, 1.6), 900)


@sh("p18b")
def _(u, s, d, at):                                              # 板だけ、すっと取りかわる
    studio(GOLD, back=6, z=-.02)
    panta(head=None, tip=(3.4 * ease(s / .5), 0, WZ - .10 + .6 * ease(s / .5)) if s < .55 else (0, 0, WZ - .10 + 1.8 * (1 - ease((s - .55) / .45))))
    cap((2.2 - .8 * u, -8.8, 4.6), (0, 0, 2.3), 420)


def breeze(s, z0=.3, z1=3.4, swirl=1.0, n=150):
    """前から来た風が、うしろでうずをまく。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * 1.1) % 1
        x = 4.0 - 8.0 * t
        w = max(0, min(1, (.4 - x) / 1.6)) * swirl
        z = z0 + (z1 - z0) * a[1] + w * .42 * math.sin(x * 3.2 + a[2] * 6 + s * 9)
        y = -.9 + 1.4 * a[3] + w * .35 * math.cos(x * 3.2 + a[2] * 6 + s * 9)
        put(WND[i], (x, y, z), (.16 * (1 - .5 * w), .028, .028))


@sh("p19a")
def _(u, s, d, at):
    studio(BLUE, back=6, z=-.02)
    panta(p=(.02 * math.sin(s * 70), 0, 0))
    cap((2.2 - .8 * u, -8.2, 3.6), (-.1, 0, 1.65), 430)


@sh("p19b")
def _(u, s, d, at):                                              # 風がうずをまく
    studio(BLUE, back=6, z=-.02)
    panta(p=(.02 * math.sin(s * 70), 0, 0))
    breeze(s)
    cap((1.0 - 1.4 * u, -9.8, 3.4), (-.2, 0, 1.9), 460)


@sh("p20a")
def _(u, s, d, at):                                              # 枝のフクロウ。首が回る
    studio((.02, .05, .10), back=7, z=-3)
    show(OWL, True)
    show(BRAN, True)
    OH.rotation_euler = (0, .10 * math.sin(s * 3), 1.3 * (1 - ease((s - .2) / .6)))
    cap((1.4 - .8 * u, -9.4, 2.6), (0, 0, 1.75), 460)


@sh("p20b")
def _(u, s, d, at):                                              # 羽のふちへ寄る
    studio((.02, .05, .10), back=7, z=-3)
    show(FEA, True)
    e = ease(s / (d * .8))
    FEA.location, FEA.rotation_euler = (0, 0, 1.8), (0, -.18, 0)
    cap((-.2 - .5 * e, -9.6 + 6.0 * e, 2.6), (-.5 * e, 0, 1.8 + .45 * e), 440 - 150 * e)


@sh("p21a")
def _(u, s, d, at):                                              # ギザギザの付いた柱 → 引くと新幹線
    show(CAR, True)
    show(TP, True)
    show(HEAD, True)
    run(s, 34)
    CAR.location = (-9.5, 0, 0)
    HEAD.location, HEAD.rotation_euler = (0, 0, WZ - .10), (0, 0, 0)
    for o, k in TEETH:
        e = ease((s - at["まねした"] - .05 * k) / .3)
        o.scale = (max(.01, e),) * 3
    a = ease((s - at["新幹線が"] + .3) / 1.0)
    cap((3.0 + 5.0 * a, -6.8 - 9.0 * a, 3.0 - .6 * a), (0 + 1.2 * a, 0, 1.6 - 1.7 * a), 420 + 480 * a)


@sh("p22a")
def _(u, s, d, at):
    v = 9.0
    front(s, 1, 4.5, v)
    track(s * v + 4.5)
    cap((1.6 - .8 * u, -7.0, 4.9), (0, 1.2, 2.7), 420)


@sh("p22b")
def _(u, s, d, at):                                              # 線は同じ太さのまま、板がへる
    studio(GOLD, back=6)
    g = .36 * ease(s / d)
    x = 1.05 * math.sin(s * 4.5)
    worn(lambda q: .50 - g, 1.4)
    bigwire(x, 1.4 + .50 - g + .17)
    spray(CHIP, s, (x, -.3, 1.8), 30, 2.0, .05, 1.6)
    cap((.9 - .9 * u, -5.8, 3.3), (0, 0, 1.65), 350)


PLAT = reg(box((-5.2, 40, -3.2), (4.0, 110, 2.6), flat("plat", (.62, .60, .56), .8), .05))
PLL = reg(box((-3.55, 40, -1.88), (.35, 110, .03), yel, 0))


@sh("p23a")
def _(u, s, d, at):                                              # ホームから見上げる
    zigzag(4.5)
    track(0)
    show(SKYW, True)
    SKYW.location = (0, 60, 0)
    show(PLAT, True)
    show(PLL, True)
    e = ease(s / 1.3)
    cap((-4.2, -5, -.2), (-1.6 + 1.2 * e, 9, -1.6 + 5.2 * e), 700)


@sh("p23b")
def _(u, s, d, at):                                              # 線の下を、進みながら見上げる
    zigzag(4.5 + s * 3)
    show(SKYW, True)
    SKYW.location = (0, 60, 0)
    cap((-.5, -5.5, -1.0), (.4, 14, 4.6), 700)
