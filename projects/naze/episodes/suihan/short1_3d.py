"""炊飯器の場面。三重の釜は、手前半分を切った断面(lathe の 0〜PI = 奥半分)。釜の底が z=0。形は想像図。"""
kit()
SP = RNG.random((400, 6))
shell, innr, midm = flat("shell", (.88, .87, .82), .25), flat("innr", (.70, .73, .76), .28, .9), flat("midm", (.52, .55, .58), .3, .9)
knob, wat, wats = flat("knob", (.03, .03, .035), .4), flat("wat", (.02, .28, .62), .08, 0, .25), alpha("wats", (.05, .35, .70), .80, .15, .08)
rice, grain, rawr = flat("rice", (.93, .92, .88), .7), flat("grain", (.96, .95, .92), .6), flat("rawr", (.80, .74, .58), .6)
heat = glowm("heat", (1, .20, .02), 0)
ma, mb = flat("ma", (.90, .50, .16), .3, .8), flat("mb", (.62, .66, .70), .3, .8)
airm, tubeg, redl = alpha("airm", (1, .85, .45), .28, .5), alpha("tubeg", (.85, .95, 1), .22, .25, .05), flat("redm", (1, .07, .03), .3, 0, .9)
modc, modk = flat("modc", (.86, .87, .88), .2), flat("modk", (.05, .055, .06), .25)
wood2, snowm, nightm = flat("wood2", (.42, .25, .12), .75), flat("snowm", (.80, .86, .95), .9), flat("nightm", (.006, .012, .035), 1, 0, .5)
apron, dress, hairb, boxm = flat("apron", (.92, .90, .85), .8), flat("dress", (.55, .12, .12), .8), flat("hairb", (.03, .02, .015), .7), flat("boxm", (.62, .42, .22), .85)
lampm = flat("lampm", (1, .75, .35), .4, 0, 7)
bulbm = glowm("bulbm", (1, .25, .04), 0)
flake = flat("flake", (.95, .97, 1), .9, 0, .4)

# ---- いまの炊飯器(どの製品でもない形) ----
MOD = reg(empty("mod"))
lathe("mb", [(0, .05), (1.15, .05), (1.32, .20), (1.36, .9), (1.30, 1.35), (0, 1.35)], modc, 72).parent = MOD
LID = empty("lid", MOD, (0, 0, 1.36))
lathe("ml", [(1.30, 0), (1.28, .22), (1.05, .42), (.5, .50), (0, .52)], modc, 72).parent = LID
cyl((0, 0, .55), .16, .10, modk, 32, None, LID)
o = box((0, -1.31, .72), (.85, .16, .50), modk, .06)
o.parent = MOD
MLED = ball(.07, bulbm, 3, MOD, (.26, -1.41, .60))
box((-.12, -1.40, .80), (.42, .02, .16), flat("lcd", (.45, .62, .50), .4, 0, .4), 0).parent = MOD

# ---- 三重の釜(断面) ----
KAMA = reg(empty("kama"))
R1, R2, R3 = 1.05, 1.34, 1.74                                    # ご飯の釜・水の釜・外がわ


def pot(r, z0, z1, t, m, rim=.10):
    """半分に切った釜。"""
    return lathe("pot", [(0, z0), (r - .25, z0), (r - .06, z0 + .10), (r, z0 + .32), (r, z1), (r + rim, z1), (r + rim, z1 + .05), (r - t, z1 + .05), (r - t, z0 + .34), (r - .10, z0 + .10 + t), (r - .27, z0 + t), (0, z0 + t)], m, 72, 0, PI)


INN, MID = pot(R1, .62, 2.30, .06, innr, .12), pot(R2, .40, 2.18, .06, midm, .02)
OUT = lathe("out", [(0, -.45), (R3 - .20, -.45), (R3, -.25), (R3, 2.12), (R3 - .04, 2.22), (R2 + .02, 2.24), (R2 + .02, 2.18), (R3 - .07, 2.16), (R3 - .07, -.22), (R3 - .23, -.38), (0, -.38)], shell, 72, 0, PI)
COVER = lathe("cov", [(R1 + .18, 2.36), (R1 + .15, 2.48), (.75, 2.72), (.20, 2.82), (0, 2.83), (0, 2.77), (.20, 2.76), (.72, 2.66), (R1 + .08, 2.42), (R1 + .08, 2.36)], innr, 72, 0, PI)
KN = cyl((0, 0, 2.93), .16, .20, knob, 32)
for o in (INN, MID, OUT, COVER, KN):
    o.parent = KAMA
COILH = tube("coilh", [((.28 + .62 * t) * math.cos(t * 5 * PI), .02 + (.28 + .62 * t) * abs(math.sin(t * 5 * PI)), .26) for t in np.linspace(0, 1, 120)], .055, heat, 3)
COILH.parent = KAMA
GAPW = lathe("gapw", [(0, 0), (1, 0), (1, 1), (0, 1)], wats, 64, 0, PI)       # すきまの水。形は毎コマ決める
GAPW.parent = KAMA
RICE = lathe("rice", [(0, .70), (R1 - .32, .70), (R1 - .12, .82), (R1 - .075, 1.05), (R1 - .08, 1.62), (.6, 1.74), (0, 1.78)], rice, 64, 0, PI)
RICE.parent = KAMA
RAW = lathe("raw", [(0, .70), (R1 - .32, .70), (R1 - .12, .82), (R1 - .075, 1.02), (0, 1.05)], rawr, 64, 0, PI)
RAWW = lathe("raww", [(0, 1.05), (R1 - .075, 1.05), (R1 - .08, 1.50), (0, 1.50)], wats, 64, 0, PI)
RAW.parent = RAWW.parent = KAMA
GR = [ball(1, grain, 2, KAMA, (0, 0, 0), (.05, .03, .03)) for _ in range(150)]
for i, o in enumerate(GR):
    a, r = PI * SP[i, 0], (R1 - .14) * math.sqrt(SP[i, 1])
    if i < 70:                                                   # 切り口に見える粒
        o.location = ((SP[i, 1] * 2 - 1) * (R1 - .16), -.005, .78 + .90 * SP[i, 2])
    else:
        o.location = (r * math.cos(a), r * math.sin(a), 1.76 - .14 * (r / R1) ** 2)
    o.rotation_euler = (SP[i, 3] * 3, SP[i, 4] * 3, SP[i, 5] * 3)
AIRL = lathe("airl", [(R2 + .06, -.05), (R3 - .10, -.05), (R3 - .10, 2.10), (R2 + .06, 2.10), (R2 + .06, -.05)], airm, 64, 0, PI)
AIRL.parent = KAMA
_strip = 24


def strip_pts(b, L=1.0, n=_strip):
    """b だけ反った板のまん中の線。左はしが固定、右が下がる。"""
    if abs(b) < 1e-3:
        return [(L * t, 0, 1.0 * 0, 0.0) for t in np.linspace(0, 1, n)]
    R = L / b
    return [(R * math.sin(b * t), 0, -R * (1 - math.cos(b * t)), b * t) for t in np.linspace(0, 1, n)]


class Bimetal:
    """上が銅色(よくのびる)、下が銀色。"""

    def __init__(self, parent=None, w=.36, th=.07, L=1.1):
        self.L, self.w, self.th = L, w, th
        self.e = reg(empty("bim", parent)) if parent is None else empty("bim", parent)
        f = []
        for i in range(_strip - 1):
            a, b = 4 * i, 4 * i + 4
            f += [(a, b, b + 1, a + 1), (a + 2, a + 3, b + 3, b + 2), (a, a + 2, b + 2, b), (a + 1, b + 1, b + 3, a + 3)]
        f += [(0, 1, 3, 2), (4 * _strip - 4, 4 * _strip - 2, 4 * _strip - 1, 4 * _strip - 3)]
        self.o = [mesh("bs", [(0, 0, 0)] * (4 * _strip), f, m, False) for m in (ma, mb)]
        for o in self.o:
            o.parent = self.e

    def put(self, b, gap=0.0, L2=0.0):
        """b=反り(ラジアン)。gap=はり合わせる前のすきま。L2=上の板だけのびた量。"""
        for k, o in enumerate(self.o):
            q = 1 if k == 0 else -1
            v = []
            for x, _, z, a in strip_pts(b, self.L * (1 + (L2 if k == 0 else 0))):
                nx, nz = math.sin(a), math.cos(a)
                for y in (-self.w / 2, self.w / 2):
                    for h in (q * (gap / 2), q * (gap / 2 + self.th)):
                        v += [x + nx * h, y, z + nz * h]
            v = np.array(v).reshape(-1, 4, 3)[:, [0, 2, 1, 3]].reshape(-1)
            o.data.vertices.foreach_set("co", v)
            o.data.update()


BK = Bimetal(KAMA, .30, .035, .85)
BK.e.location = (-.42, .10, -.02)
BM = Bimetal(None, .60, .10, 2.4)


def kama(wl=1.0, hot=1.0, bend=0.0, food="rice", lid=True, air=False, s=0.0, p=(0, 0, 0), k=1.0, boil=True, yaw=0.0):
    """wl=すきまの水の量(0〜1)、hot=電熱の明るさ、bend=板の反り。"""
    show(KAMA, True)
    KAMA.location, KAMA.scale, KAMA.rotation_euler = p, (k, k, k), (0, 0, yaw)
    show(COVER, lid)
    show(KN, lid)
    show(AIRL, air)
    show(RICE, food == "rice")
    for o in GR:
        show(o, food == "rice")
    show(RAW, food == "raw")
    show(RAWW, food == "raw")
    lit(heat, 6 * hot, (1, .20, .02) if hot > .05 else (.10, .08, .08))
    BK.put(bend)
    show(GAPW, wl > .02)
    if wl > .02:
        z = .46 + .92 * wl                                       # 水面の高さ
        r_in = lambda h: 0 if h < .62 else R1 - .02 if h > .94 else R1 - .25 + .23 * (h - .62) / .32
        pr = [(0, .47), (R2 - .30, .47), (R2 - .07, z), (r_in(z), z)] if z > .62 else [(0, .47), (R2 - .34, .47), (R2 - .20, z), (0, z)]
        GAPW.data.vertices.foreach_set("co", [q for r, h in pr for j in range(65) for q in (r * math.cos(PI * j / 64), r * math.sin(PI * j / 64), h)])
        GAPW.data.update()
        if boil:
            for i in range(26):
                q = SP[i]
                t = (q[0] + s * 1.5) % 1
                x = (q[1] * 2 - 1) * (R2 - .28)
                zz = .50 + (min(z, .60 if abs(x) < R1 - .2 else z) - .50) * t
                put(BUB[i], (p[0] + k * x, p[1] - .03, p[2] + k * zz), k * (.025 + .035 * q[2]))


# ---- 温度計。目もりの 100 が z=2.0 ----
THER = reg(empty("ther"))
cyl((0, 0, 1.75), .16, 3.3, tubeg, 32, None, THER)
ball(.30, redl, 4, THER, (0, 0, 0))
for i in range(14):
    box((.26, 0, .4 + .2 * i), (.12 if i != 8 else .34, .03, .03 if i != 8 else .055), white if i != 8 else yel, 0).parent = THER
MERC = reg(cyl((0, 0, 0), .085, 1, redl, 24))


def thermo(t, p, k=1.0):
    """t=度。"""
    show(THER, True)
    show(MERC, True)
    THER.location, THER.scale = p, (k, k, k)
    h = .4 + .016 * t
    MERC.location, MERC.scale = (p[0], p[1], p[2] + k * h / 2), (k, k, k * h)


# ---- なべ・火・小物 ----
PAN = reg(empty("pan"))
lathe("pn", [(0, 0), (1.05, 0), (1.15, .12), (1.15, 1.15), (1.22, 1.17), (1.22, 1.22), (1.08, 1.22), (1.08, .14), (0, .06)], innr, 64, 0, PI).parent = PAN
PANW = reg(lathe("pw", [(0, 0), (1.07, 0), (1.07, 1), (0, 1)], wats, 64, 0, PI))
FLM = [reg(cyl((0, 0, 0), .13, .55, glowm(f"fl{i % 3}", (.08 + .1 * (i % 3), .30, 1), 4), 18, .01)) for i in range(14)]
WAVE = [reg(tube("wv", [(0, 0, 0)] * 24, .04, flat("wvm", (1, .20, .03), .5, 0, 2.5), 2)) for _ in range(6)]


def waves(p, s, k=1.0, n=5, w=.40, h=1.4, q=(0, 0, 1)):
    for i, o in enumerate(WAVE[:n]):
        show(o, k > .05)
        x0 = (i - (n - 1) / 2) * w
        P = []
        for t in np.linspace(0, 1, 24):
            f = .09 * math.sin(t * 9 - s * 7 + i)
            P.append((p[0] + x0 + f, p[1], p[2] + h * k * t) if q[2] else (p[0] + q[0] * h * k * t, p[1], p[2] + x0 + f))
        o.data.splines[0].points.foreach_set("co", [c for v in P for c in (*v, 1)])


SW = reg(empty("sw"))                                            # 電気の接点
box((-1.5, 0, 0), (.5, .5, .9), knob, .05).parent = SW
box((1.35, 0, -.42), (.60, .5, .16), midm, .02).parent = SW
box((1.62, 0, -.75), (.12, .5, .7), midm, .02).parent = SW
BULBL = reg(empty("bulbl"))
ball(.42, bulbm, 4, BULBL)
cyl((0, 0, -.50), .20, .32, midm, 28, None, BULBL)
CLK = reg(empty("clk"))
lathe("ck", [(0, 0), (1.45, 0), (1.55, .06), (1.55, .22), (1.42, .22), (1.42, .12), (0, .12)], white, 72).parent = CLK
for i in range(12):
    a = PI / 2 - i * PI / 6
    o = box((1.22 * math.cos(a), 1.22 * math.sin(a), .13), (.22, .06, .02), knob, 0)
    o.parent, o.rotation_euler = CLK, (0, 0, a)
CH = empty("ch", CLK, (0, 0, .17))
box((0, .55, 0), (.08, 1.15, .03), red, .01).parent = CH
CLK.rotation_euler = (PI / 2, 0, 0)
_n = 60
SEC = reg(mesh("sec", [(0, 0, 0)] * (_n + 2), [(0, i + 1, i + 2) for i in range(_n)], yel, False))
WIFE = Man(dress, hairb, False)
cyl((0, -.06, .02), .245, .34, apron, 28, .26, WIFE.b)
box((0, -.20, .32), (.30, .06, .34), apron, .02).parent = WIFE.b
ball(.13, hairb, 3, WIFE.h, (0, .20, .14))
MEN = [Man(flat(f"wk{i}", ((.16, .24, .30), (.30, .30, .26), (.12, .20, .34))[i], .8), flat(f"wc{i}", ((.10, .14, .18), (.16, .15, .13), (.08, .12, .2))[i], .7), False) for i in range(3)]


def cooker(name, k=1.0):
    """昔の電気釜(外から見た形)。"""
    e = reg(empty(name))
    lathe("ek", [(0, 0), (.80, 0), (.90, .10), (.92, 1.05), (.86, 1.16), (0, 1.16)], shell, 48).parent = e
    lathe("ec", [(.86, 1.16), (.84, 1.22), (.55, 1.40), (.12, 1.47), (0, 1.47)], innr, 48).parent = e
    cyl((0, 0, 1.53), .11, .13, knob, 24, None, e)
    for q in (-1, 1):
        box((q * .98, 0, .85), (.20, .34, .10), knob, .03).parent = e
    box((0, -.93, .22), (.26, .10, .18), knob, .02).parent = e
    return e


EK = [cooker(f"ek{i}") for i in range(3)]
_src = [c for c in EK[0].children]
MINI = []
for i in range(231):                                             # 小さい電気釜の群れ(形を共有)
    e = reg(empty("mk"))
    for c in _src:
        o = copy(c, tuple(c.location), e)
    MINI.append(e)
BOWL = reg(empty("bowl"))
lathe("bw", [(0, 0), (.30, 0), (.32, .10), (.62, .42), (.70, .66), (.66, .66), (.58, .44), (.28, .16), (0, .14)], flat("bowlm", (.10, .20, .45), .3), 48).parent = BOWL
lathe("br", [(.62, .60), (.50, .82), (.25, .98), (0, 1.02)], rice, 48).parent = BOWL
GR2 = [ball(1, grain, 2, BOWL, (0, 0, 0), (.045, .028, .028)) for _ in range(60)]
for i, o in enumerate(GR2):
    a, r = 2 * PI * SP[i, 0], .58 * math.sqrt(SP[i, 1])
    o.location, o.rotation_euler = (r * math.cos(a), r * math.sin(a), 1.03 - .40 * (r / .6) ** 2 + .01), (SP[i, 2] * 3, SP[i, 3] * 3, SP[i, 4] * 3)
RG = pool(60, rawr, 2)
YARD = reg(empty("yard"))
box((0, 6, -.15), (60, 40, .3), snowm, 0).parent = YARD
box((-3.2, 6.5, 1.6), (6, 4, 3.2), wood2, .02).parent = YARD
mesh("yr", [(-6.6, 4.2, 3.1), (.2, 4.2, 3.1), (.2, 8.8, 3.1), (-6.6, 8.8, 3.1), (-6.6, 6.5, 4.7), (.2, 6.5, 4.7)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], snowm, False).parent = YARD
box((-2.0, 4.46, 1.7), (1.2, .08, 1.1), lampm, 0).parent = YARD
SKYN = reg(mesh("skyn", [(-200, 40, -40), (200, 40, -40), (200, 40, 120), (-200, 40, 120)], [(0, 1, 2, 3)], nightm, False))
MOON = reg(ball(1.6, flat("moon", (1, .93, .72), 1, 0, 2.5), 4, None, (6, 36, 21)))
STAR = [reg(ball(.10, flat("star", (1, 1, .9), 1, 0, 4) if i == 0 else bpy.data.materials["star"], 1, None, (-22 + 44 * SP[i, 0], 38, 9 + 24 * SP[i, 1]))) for i in range(50)]
FLK = pool(120, flake, 1, False)
LAMPP = reg(empty("lampp"))
prisms("lp", [((0, 0, 0), (0, 0, 2.5), .05), ((0, 0, 2.5), (.5, 0, 2.5), .04)], knob).parent = LAMPP
ball(.16, lampm, 3, LAMPP, (.5, 0, 2.34))
NOTE = reg(empty("note"))
box((0, 0, 0), (1.5, .04, 1.1), apron, .01).parent = NOTE
prisms("nl", [((-.62, -.03, -.42), (-.62, -.03, .42), .012), ((-.62, -.03, -.42), (.62, -.03, -.42), .012)], knob).parent = NOTE
tube("ng", [(-.60 + 1.15 * t, -.035, -.38 + .62 * min(1, t * 2.6) + (.18 * max(0, t - .82) / .18)) for t in np.linspace(0, 1, 50)], .018, red, 2).parent = NOTE


def before(k, s):
    lit(heat, 0, (.10, .08, .08))
    lit(bulbm, 0, (.25, .05, .02))
    LID.rotation_euler = (0, 0, 0)
    for e in EK:
        e.scale = (1, 1, 1)
    BM.e.rotation_euler, BM.e.scale = (0, 0, 0), (1, 1, 1)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


# ================ 場面 ================
@sh("c1a")
def _(u, s, d, at):                                              # ふたの閉まった炊飯器。湯気
    studio(TEAL, back=6)
    show(MOD, True)
    MOD.location, MOD.rotation_euler = (0, 0, 0), (0, 0, .35 - .25 * u)
    lit(bulbm, 4, (1, .25, .04))
    steam(s, 0, 1.95, .5, 2.4, 22, .5, 0)
    cap((1.2 - .7 * u, -9.0 + .8 * u, 3.6), (0, 0, 1.15), 460)


@sh("c1b")
def _(u, s, d, at):                                              # ぴかっと灯が緑に
    studio(TEAL, back=6)
    show(MOD, True)
    MOD.location, MOD.rotation_euler = (0, 0, 0), (0, 0, .10)
    e = s > .3
    lit(bulbm, 6 if e else 4, (.05, 1, .30) if e else (1, .25, .04))
    k = ease(s / .8)
    cap((.7, -7.6 + 1.9 * k, 2.6 - .6 * k), (.08, 0, 1.0), 400 - 60 * k)


@sh("c2a")
def _(u, s, d, at):                                              # ぱかっと、ふたが開く
    studio(CREAM, back=6)
    show(MOD, True)
    MOD.location, MOD.rotation_euler = (0, 0, 0), (0, 0, -.2)
    cap((-1.0 + .4 * u, -8.2, 3.4), (0, 0, 1.0), 440)


@sh("c2b")
def _(u, s, d, at):                                              # なべの水
    studio(BLUE, back=6)
    c = at["水でした"]
    show(PAN, True)
    PAN.location = (0, 0, .5)
    h = .95 * ease((s - c + .35) / .5)
    if h > .02:
        show(PANW, True)
        PANW.location, PANW.scale = (0, 0, .58), (1, 1, h)
    for i in range(24):
        q = SP[i]
        t = (s - c + .45) * 1.5 - q[0] * .5
        put(BUB[i], ((q[1] - .5) * .5, (q[2] - .3) * .3, 3.6 - 3.0 * t * t), .10 if 0 < t < 1 else 0)
    cap((1.0 - .6 * u, -8.0, 2.8), (0, 0, 1.2), 420)


def stove(s, w, t, fire=1.0):
    show(PAN, True)
    PAN.location = (-.55, 0, .95)
    if w > .02:
        show(PANW, True)
        PANW.location, PANW.scale = (-.55, 0, 1.03), (1, 1, w)
        for i in range(60):
            q = SP[i]
            v = (q[0] + s * 1.6) % 1
            put(BUB[i], (-.55 + (q[1] - .5) * 1.9, -.03 + .6 * q[2], 1.05 + w * v), .04 + .06 * q[3])
    for i, o in enumerate(FLM):
        show(o, True)
        f = fire * (.8 + .35 * math.sin(s * 17 + i * 2.1))
        o.location, o.scale = (-.55 + (i - 6.5) * .14, .1 + .25 * (i % 2), .36 + .22 * f), (1, 1, f)
    thermo(t, (1.35, -.2, .5), 1.05)


@sh("c3a")
def _(u, s, d, at):                                              # 火を強くしても
    studio(RED, back=6)
    stove(s, .95, 40 + 60 * ease(s / (d * .9)), .7 + .7 * ease(s / d))
    steam(s, -.55, 2.1, 1.2, 2.0, 24, .6, 0)
    cap((1.2 - .6 * u, -9.4, 3.2), (.15, 0, 1.9), 460)


@sh("c3b")
def _(u, s, d, at):                                              # 100 の目もりでぴたり
    studio(RED, back=6)
    stove(s, .95 - .1 * u, 100 + .6 * math.sin(s * 20), 1.4)
    steam(s + 2, -.55, 2.1, 1.2, 2.0, 24, .6, 0)
    e = ease(s / .7)
    if s > at["100度で"]:
        arrow((2.6, -.6, 2.60), (1.95, -.6, 2.60), .08, yel)
    cap((1.0, -9.2 + 1.6 * e, 3.2), (.5 * e + .15, 0, 1.9 + .3 * e), 450 - 60 * e)


@sh("c4a")
def _(u, s, d, at):                                              # 水がへって、なくなる
    studio(GOLD, back=6)
    c = at["なくなった"]
    stove(s, .60 * (1 - ease(s / (c + .15))), 100, 1.3)
    steam(s, -.55, 1.9, 1.2, 2.0, 24, .6 * (1 - ease((s - c) / .3)) + .01, 0)
    cap((1.0 - .5 * u, -9.2, 3.2), (.15, 0, 1.8), 460)


@sh("c4b")
def _(u, s, d, at):                                              # 温度がぐんぐん
    studio(RED, back=6)
    stove(s, 0, 100 + 75 * ease(s / (d * .85)), 1.4)
    cap((1.2 - .4 * u, -8.4, 3.2), (.5, 0, 2.1), 430)


@sh("c5a")
def _(u, s, d, at):                                              # 温度計だけ。上がる瞬間に矢
    studio(BLUE, back=6)
    c = .45
    thermo(100 + 45 * ease((s - c) / .5), (0, 0, .5), 1.15)
    g = ease((s - c) / .4)
    if g > .05:
        arrow((-1.0, -.4, 2.6), (-1.0, -.4, 2.6 + 1.2 * g), .13, yel)
    cap((.8 - .5 * u, -8.6, 2.8), (0, 0, 2.3), 430)


@sh("c5b")
def _(u, s, d, at):                                              # 灯がともる
    studio(BLUE, back=6)
    c = at["合図に"] + .12
    show(BULBL, True)
    BULBL.location, BULBL.scale = (0, 0, 2.0), (1.8,) * 3
    lit(bulbm, 9 if s > c else 0, (1, .55, .08) if s > c else (.25, .10, .03))
    if s > c:
        for i in range(12):
            a = 2 * PI * i / 12
            g = ease((s - c) / .2)
            bar(yel, (1.1 * math.cos(a), 0, 2.0 + 1.1 * math.sin(a)), ((1.1 + .5 * g) * math.cos(a), 0, 2.0 + (1.1 + .5 * g) * math.sin(a)), .045)
    cap((.7 - .5 * u, -8.2, 2.4), (0, 0, 2.0), 410)


@sh("c6a")
def _(u, s, d, at):                                              # 町工場の人たちと電気釜
    studio(GOLD, back=8)
    show(EK[0], True)
    EK[0].location, EK[0].rotation_euler, EK[0].scale = (0, -.4, .80), (0, 0, .2), (1.05,) * 3
    show(TBL, True)
    TBL.location = (0, -.3, 0)
    for i, x in enumerate((-1.75, 0, 1.75)):
        MEN[i].put((x, .95 - .5 * abs(x) / 1.75, 0), -.35 * x, 1.4, ((.7, .9), (.7, .9)), head=(.15, .12 * math.sin(s * 3 + i)))
    cap((1.2 - .7 * u, -10.4, 3.4), (0, 0, 1.6), 500)


TBL = reg(empty("tbl"))
box((0, 0, .72), (3.0, 1.5, .14), wood2, .02).parent = TBL
for x in (-1.3, 1.3):
    for y in (-.6, .6):
        box((x, y, .33), (.14, .14, .66), wood2, 0).parent = TBL


@sh("c6b")
def _(u, s, d, at):                                              # 断面。3 つの釜を矢で
    studio(TEAL, back=6, z=-.45)
    kama(0, 0, 0, None, boil=False)
    c = at["3重に"] - .15
    for i, x in enumerate((-R1 + .03, -R2 + .03, -R3 + .03)):
        g = ease((s - c - .16 * i) / .2)
        if g > .05:
            arrow((x, -.4, 3.75 - .25 * (2 - i)), (x, -.4, 3.75 - .25 * (2 - i) - (.95 + .22 * i - .25 * (2 - i) * 0) * g + .22 * 0), .07, (yel, red, blu)[i])
    cap((1.0 - .6 * u, -8.8, 3.0), (0, 0, 1.45), 450)


@sh("c7a")
def _(u, s, d, at):                                              # すきまの水がわく
    studio(RED, back=6, z=-.45)
    kama(1, 1, 0, "raw", s=s)
    steam(s, 0, 2.5, 2.0, 1.6, 20, .4, 0)
    cap((.9 - .4 * u, -7.4, 2.6), (0, 0, 1.2), 410)


@sh("c7b")
def _(u, s, d, at):                                              # 温度計は 100
    studio(RED, back=6, z=-.45)
    kama(.85, 1, 0, "raw", s=s + 1, p=(-.55, 0, 0), k=.9)
    thermo(100, (1.65, -.2, .05), .95)
    cap((1.0 - .5 * u, -9.6, 2.8), (.05, 0, 1.4), 460)


@sh("c8a")
def _(u, s, d, at):                                              # 時計が 20 分ぶん進む
    studio(BLUE, back=6)
    show(CLK, True)
    show(SEC, True)
    CLK.location = (0, 0, 2.2)
    a = 2 * PI / 3 * ease((s - .1) / .7)
    CH.rotation_euler = (0, 0, -a)
    SEC.data.vertices.foreach_set("co", [q for v in [(0, -.14, 2.2)] + [(1.05 * math.sin(a * i / _n), -.14, 2.2 + 1.05 * math.cos(a * i / _n)) for i in range(_n + 1)] for q in v])
    SEC.data.update()
    cap((.7 - .5 * u, -8.2, 2.6), (0, 0, 2.2), 410)


@sh("c8b")
def _(u, s, d, at):                                              # 米が、茶わんのご飯に
    studio(CREAM, back=6)
    e = ease((s - .45) / .4)
    for i in range(60):
        q = SP[i]
        r = .75 * math.sqrt(q[1])
        put(RG[i], (r * math.cos(q[0] * 6.28), r * math.sin(q[0] * 6.28), 1.0 + .16 * q[2]), (.09 * (1 - e), .045 * (1 - e), .045 * (1 - e)) if e < .98 else 0)
    show(BOWL, e > .05)
    BOWL.location, BOWL.scale = (0, 0, .5), (1.7 * max(.05, e),) * 3
    if e > .8:
        steam(s, 0, 2.1, .9, 1.8, 18, .4, 0)
    cap((.8 - .5 * u, -7.6, 3.2), (0, 0, 1.25), 410)


@sh("c9a")
def _(u, s, d, at):                                              # 水がへっていく
    studio(GOLD, back=6, z=-.45)
    c = at["なくなると"]
    kama(.80 * (1 - ease(s / (c + .2))), 1, 0, "rice", s=s)
    steam(s, 0, 2.5, 2.0, 1.6, 20, .4, 0)
    e = ease(s / d)
    cap((.8, -7.6 + 1.2 * e, 2.2 - .4 * e), (0, 0, 1.1 - .4 * e), 410 - 60 * e)


@sh("c9b")
def _(u, s, d, at):                                              # 下の板が反る
    studio(GOLD, back=6, z=-.45)
    c = at["くいっと"]
    b = .55 * ease((s - c + .05) / .2)
    kama(0, 1, b, "rice", boil=False)
    cap((.5 - .2 * u, -4.6, .9), (0, 0, .30), 300)


@sh("c10a")
def _(u, s, d, at):                                              # 2 枚の金属をはり合わせる
    studio(TEAL, back=6)
    c = at["2枚"]
    show(BM.e, True)
    BM.e.location, BM.e.rotation_euler = (-1.2, 0, 1.9), (0, 0, 0)
    BM.put(0, 1.4 * (1 - ease((s - c + .1) / .3)))
    cap((1.0 - .5 * u, -7.8, 3.0), (0, 0, 1.9), 410)


@sh("c10b")
def _(u, s, d, at):                                              # 熱すると、銅色だけのびて曲がる
    studio(TEAL, back=6)
    c = at["片方だけ"]
    e = ease((s - c) / .7)
    show(BM.e, True)
    BM.e.location = (-1.2, 0, 2.2)
    BM.put(.95 * e, 0, .05 * e)
    for i, o in enumerate(FLM[:9]):
        show(o, True)
        f = .9 + .35 * math.sin(s * 17 + i * 2.1)
        o.location, o.scale = (-.9 + i * .24, 0, .45 + .25 * f), (1.3, 1.3, 1.2 * f)
    cap((1.0 - .5 * u, -7.8, 2.8), (0, 0, 1.65), 410)


def contact(b, on):
    show(SW, True)
    show(BM.e, True)
    SW.location = (0, 0, 2.0)
    BM.e.location, BM.e.rotation_euler = (-1.28, 0, 1.76), (PI, 0, 0)       # よくのびる銅色を下にして、上へ反らせる
    BM.put(b)
    show(BULBL, True)
    BULBL.location, BULBL.scale = (0, 0, 3.55), (1, 1, 1)
    lit(bulbm, 8 if on else 0, (1, .35, .05) if on else (.16, .07, .03))


@sh("c11a")
def _(u, s, d, at):
    studio(CREAM, back=6)
    contact(0, True)
    cap((.9 - .4 * u, -8.8, 3.0), (0, 0, 2.3), 430)


@sh("c11b")
def _(u, s, d, at):                                              # 反って離れ、灯が消える
    studio(CREAM, back=6)
    c = at["パチン"]
    contact(.42 * ease((s - c + .02) / .10), s < c)
    if c < s < c + .18:
        arc((1.15, -.2, 1.85), (1.25, -.2, 1.68), s, .12, .02)
    cap((.7 - .3 * u, -7.8, 2.8), (.15, 0, 2.3), 410)


@sh("c12a")
def _(u, s, d, at):                                              # 夜の雪の庭
    yard(s)
    show(EK[0], True)
    EK[0].location, EK[0].rotation_euler = (.3, 0, 0), (0, 0, .2)
    cap((2.0 - .8 * u, -12.0, 3.0), (0, 0, 1.8), 420)


def yard(s, n=120):
    for o in [YARD, SKYN, MOON] + STAR:
        show(o, True)
    sun.data.energy, SKY.default_value = .7, .25
    for i in range(n):
        q = SP[i]
        t = (q[0] + s * .28 * (.7 + .6 * q[1])) % 1
        put(FLK[i], ((q[2] - .5) * 9 + .2 * math.sin(s * 2 + i), -4 + 8 * q[3], 7.5 * (1 - t)), .035 + .03 * q[4])


@sh("c12b")
def _(u, s, d, at):                                              # 横から熱が逃げる
    studio((.03, .06, .13), back=6, z=-.45)
    kama(.5, .8, 0, "raw", s=s)
    for q in (-1, 1):
        for i in range(3):
            z = .4 + .7 * i
            g = (s * 1.2 + i * .3) % 1
            arrow((q * (1.85 + .2 * g), -.4, z), (q * (2.35 + .5 * g), -.4, z), .07, red)
    cap((.8 - .4 * u, -9.6, 2.8), (0, 0, 1.2), 450)


@sh("c13a")
def _(u, s, d, at):
    studio(BLUE, back=6, z=-.45)
    kama(.7, .9, 0, "raw", s=s)
    cap((1.6 - .8 * u, -8.4, 3.0), (0, 0, 1.2), 430)


@sh("c13b")
def _(u, s, d, at):                                              # 外と水の釜のあいだが、空気の色に
    studio(BLUE, back=6, z=-.45)
    on = s > at["空気の"]
    kama(.65, .9, 0, "raw", s=s + 1, air=on)
    g = ease((s - at["空気の"]) / .3)
    if g > .05:
        for q in (-1, 1):
            arrow((q * 2.6, -.4, 3.2), (q * (2.6 - 1.02 * g), -.4, 3.2 - .95 * g), .08, yel)
    cap((.8 - .5 * u, -8.6, 2.8), (0, 0, 1.25), 430)


@sh("c14a")
def _(u, s, d, at):                                              # 温度を書きとめる人
    studio(CREAM, back=7)
    show(TBL, True)
    TBL.location = (.6, -.2, 0)
    for i in range(2):
        show(EK[i], True)
        EK[i].location, EK[i].rotation_euler, EK[i].scale = (-.05 + 1.35 * i, -.2, .79), (0, 0, .2), (.62,) * 3
        steam(s + i, -.05 + 1.35 * i, 1.75, .3, 1.6, 12, .35, -.2, .45, 12 * i)
    WIFE.put((-1.35, -.1, 0), .55, 1.45, ((1.2, .8), (1.0 + .1 * math.sin(s * 9), 1.0)), head=(.15, .1 * math.sin(s * 2)))
    show(NOTE, True)
    NOTE.location, NOTE.rotation_euler, NOTE.scale = (-1.05, -.72, 1.70), (-.75, 0, .5), (.42,) * 3
    cap((1.0 - .6 * u, -9.4, 3.0), (-.1, 0, 1.45), 460)


@sh("c14b")
def _(u, s, d, at):                                              # 釜が 20 個、ならんでいく
    studio(CREAM, back=8)
    c = at["1日に"]
    for i in range(20):
        t = ease((s - .055 * i) / .15)
        e = MINI[i]
        show(e, t > .02)
        e.location, e.scale, e.rotation_euler = ((i % 4 - 1.5) * 1.15, 3.6 - 1.25 * (i // 4), 0), (.50 * t,) * 3, (0, 0, .2)
    cap((.9 - .6 * u, -9.6, 7.6), (0, 1.0, .3), 560)


@sh("c15a")
def _(u, s, d, at):                                              # 真夜中の雪の庭へ寄る
    yard(s + 3)
    e = ease(s / 1.3)
    cap((-1.5, -14 + 2.0 * e, 5.2 - 1.4 * e), (.2, 6 * (1 - e), 5.0 - 2.6 * e), 420)


@sh("c15b")
def _(u, s, d, at):                                              # 外で炊く人
    yard(s + 5)
    show(EK[0], True)
    EK[0].location, EK[0].rotation_euler, EK[0].scale = (.75, -.2, 0), (0, 0, .2), (.8,) * 3
    steam(s, .75, 1.25, .5, 2.2, 22, .5, -.2)
    WIFE.put((-.75, 0, 0), .75, 1.4, ((.9, 1.3), (.9, 1.3)), head=(.25, 0), tilt=(.08, 0))
    show(LAMPP, True)
    LAMPP.location = (-1.75, .5, 0)
    glow.location, glow.data.energy, glow.data.color = (-1.1, -.6, 2.3), 120, (1, .70, .35)
    cap((1.3 - .8 * u, -9.6, 2.8), (0, 0, 1.45), 380)


@sh("c16a")
def _(u, s, d, at):                                              # 少しだけの釜
    studio(TEAL, back=8)
    for i in range(12):
        e = MINI[i]
        t = ease((s - .05 * i) / .15)
        show(e, t > .02)
        e.location, e.scale, e.rotation_euler = ((i % 4 - 1.5) * 1.15, 1.6 - 1.25 * (i // 4), 0), (.50 * t,) * 3, (0, 0, .2)
    cap((.9 - .6 * u, -10.0, 6.6), (0, .3, .4), 520)


@sh("c16b")
def _(u, s, d, at):                                              # 首をふる人たち
    studio(TEAL, back=8)
    for i, x in enumerate((-1.3, 0, 1.3)):
        MEN[i].put((x, .1 * abs(x), 0), -.25 * x, 1.4, ((.5, 1.9), (.5, 1.9)), spread=-.25, head=(0, .45 * math.sin(s * 7 + i)))
    cap((.8 - .6 * u, -9.0, 2.4), (0, 0, 1.4), 450)


@sh("c17a")
def _(u, s, d, at):
    studio(GOLD, back=8)
    show(EK[0], True)
    EK[0].location, EK[0].rotation_euler = (0, 0, .3), (0, 0, s * 1.5)
    cap((.8, -8.2, 3.0), (0, 0, 1.05), 430)


@sh("c17b")
def _(u, s, d, at):                                              # 見わたすかぎりの釜
    studio(GOLD, back=26)
    n = 24 + 219 * ease(s / (d * .75))
    for i, e in enumerate(MINI):
        t = ease((n - i) / 12)
        show(e, t > .02)
        e.location, e.scale, e.rotation_euler = ((i % 11 - 5) * 1.15, -2.0 + 1.2 * (i // 11), 0), (.50 * max(.02, t),) * 3, (0, 0, .2)
    e = ease(s / d)
    cap((.5, -8.0 - 5.0 * e, 4.0 + 5.5 * e), (0, .6 + 5.5 * e, .3), 600 + 900 * e)


@sh("c17c")
def _(u, s, d, at):                                              # 低い棒と、つきぬける棒
    studio(RED, back=8)
    g = ease(s / .5)
    bar(blu, (-.9, 0, 0), (-.9, 0, .12), .42)
    bar(yel, (.9, 0, 0), (.9, 0, .12 + 9.0 * g), .42)
    cap((.7 - .5 * u, -10.4, 2.8), (0, 0, 2.2), 480)


@sh("c18a")
def _(u, s, d, at):
    studio(TEAL, back=6, z=-.45)
    kama(.35 * (1 - .5 * u), 1, 0, "rice", s=s)
    steam(s, 0, 2.5, 2.0, 1.6, 20, .4, 0)
    cap((.9 - .4 * u, -8.0, 2.6), (0, 0, 1.2), 420)


@sh("c18b")
def _(u, s, d, at):                                              # 水が消え、反り、灯が消える
    studio(TEAL, back=6, z=-.45)
    c = at["なくなること"]
    k = ease(s / c)
    kama(.17 * (1 - k), 1 if s < c + .15 else 0, .55 * ease((s - c) / .15), "rice", boil=s < c, s=s)
    e = ease(s / d)
    cap((.7, -7.2 + 1.4 * e, 2.0 - .4 * e), (0, 0, 1.0 - .3 * e), 400 - 50 * e)


@sh("c19a")
def _(u, s, d, at):
    studio(BLUE, back=6)
    show(MOD, True)
    MOD.location, MOD.rotation_euler = (0, 0, 0), (0, 0, .2)
    lit(bulbm, 4, (1, .25, .04))
    cap((1.0 - .5 * u, -8.4, 3.2), (0, 0, 1.2), 440)


@sh("c19b")
def _(u, s, d, at):                                              # 湯気を見上げる
    studio(BLUE, back=6)
    show(MOD, True)
    MOD.location, MOD.rotation_euler = (0, 0, 0), (0, 0, .2)
    lit(bulbm, 4, (1, .25, .04))
    steam(s + 1, 0, 1.95, .7, 3.6, 34, .7, 0)
    e = ease(s / d)
    cap((.7, -8.4, 2.8 + .6 * e), (0, 0, 1.3 + 1.3 * e), 440)


@sh("c19c")
def _(u, s, d, at):                                              # 時計と湯気
    studio(BLUE, back=6)
    show(CLK, True)
    CLK.location = (0, .4, 2.3)
    CH.rotation_euler = (0, 0, -s * 2.2)
    steam(s, 0, .3, 1.6, 4.0, 30, .45, -.5)
    cap((.6 - .4 * u, -8.4, 2.6), (0, 0, 2.2), 420)
