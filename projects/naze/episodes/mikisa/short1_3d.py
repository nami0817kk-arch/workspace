"""ミキサー車の場面。車は -x へ走る(運転席が -x、ドラムの口が +x の上)。ドラムの軸は局所の z(0=奥、LD=口)。
後ろ(+x)から見て左回り = 軸のまわりに正の回転。羽根は φ=K*z のらせんなので、正に回すと中身は奥(z が小さい方)へ、負に回すと口へ動く。"""
kit()
SP = RNG.random((500, 6))
cabc, frame, tire, hubm = flat("cabc", (.05, .30, .58), .28), flat("frame", (.10, .105, .115), .6), flat("tire", (.02, .02, .022), .85), flat("hubm", (.62, .64, .66), .3, .8)
drumw, drumg, inner = flat("drumw", (.88, .88, .85), .3), flat("drumg", (.04, .40, .24), .35), flat("inner", (.42, .44, .46), .55, .4)
blade, winm = glowm("blade", (.95, .50, .06), .25, .45), flat("winm", (.03, .04, .06), .1)
conc, concd, stone, sand = flat("conc", (.46, .46, .44), .85), flat("concd", (.36, .36, .34), .9), flat("stone", (.30, .27, .24), .8), flat("sand", (.62, .54, .40), .9)
watr, steelm, roadm, linem = alpha("watr", (.10, .42, .75), .72, .2, .08), flat("steelm", (.66, .68, .71), .25, .9), flat("roadm", (.13, .13, .14), .9), flat("linem", (.85, .85, .80), .7)
truckc, woodb, skyc, factm = flat("truckc", (.22, .33, .20), .45), flat("woodb", (.48, .32, .17), .8), flat("skyc", (.45, .66, .90), 1, 0, .6), flat("factm", (.62, .60, .56), .8)
LD = 4.3
PZ = [0, .10, .55, 1.5, 2.5, 3.5, LD]
PR = [.55, .85, 1.18, 1.36, 1.18, .74, .60]
Rz = lambda z: float(np.interp(z, PZ, PR))
TLT = .27                                                        # 軸の上向きの角
AXR = (0, PI / 2 - TLT, 0)
K = 2 * PI * 1.9 / LD                                            # らせん


def ribbon(z0, z1, ph, w, m, parent, n=150, cut=None):
    """壁から w だけ内へ立つ、らせんの羽根。"""
    v, f = [], []
    for i in range(n + 1):
        z = z0 + (z1 - z0) * i / n
        a = ph + K * z
        r = Rz(z) - .015
        for rr, dz in ((r, 0), (r - w, .05), (r - w, .10), (r, .05)):
            v.append((rr * math.cos(a), rr * math.sin(a), z + dz))
    for i in range(n):
        for k in range(4):
            a, b = 4 * i + k, 4 * i + (k + 1) % 4
            f.append((a, b, b + 4, a + 4))
    o = mesh("rib", v, f, m, False)
    o.parent = parent
    return o


_zp = np.concatenate([np.linspace(0, .55, 7), np.linspace(.7, LD, 26)])


class Drum:
    """cut=True なら手前半分を切り、中の羽根を見せる(殻は回さない)。"""

    def __init__(self, cut=False):
        e = self.e = reg(empty("drum"))
        s = self.s = empty("ds", e)
        if cut:
            # 殻: 局所の角で「手前」を外す。軸を寝かせたあと、手前(-y)は局所の角 -PI/2
            pr = [(0, 0)] + [(Rz(z), z) for z in _zp]
            o = lathe("dc", pr, inner, 72, 0, PI)
            o.parent = e
            o = lathe("dc2", [(Rz(z) + .05, z) for z in _zp][::-1] + [(0, -.05)], drumw, 72, 0, PI)
            o.parent = e
            for q in (0, PI):                                    # 切り口のふち
                P = [(r * math.cos(q), 0, z) for r, z in pr[1:]]
                t = tube("dce", P, .045, drumw, 2)
                t.parent = e
        else:
            o = lathe("dw", [(0, 0)] + [(Rz(z), z) for z in _zp] + [(.50, LD), (.50, LD - .5)], drumw, 72)
            o.parent = s
            for k in range(2):                                   # 外から回転が分かる帯
                v, f = [], []
                n = 90
                for i in range(n + 1):
                    z = .5 + 3.0 * i / n
                    for w in (0, .5):
                        a = k * PI + K * .6 * z + w
                        r = Rz(z) + .05
                        v.append((r * math.cos(a), r * math.sin(a), z))
                    if i:
                        f.append((2 * i - 2, 2 * i - 1, 2 * i + 1, 2 * i))
                m_ = mesh("dst", v, f, drumg, False)
                m_.parent = s
        self.bl = [ribbon(.25, LD - .05, k * PI, .30, blade, s) for k in range(2)]

    def put(self, p, spin=0.0, k=1.0, rot=AXR, blades=True):
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, rot, (k, k, k)
        self.s.rotation_euler = (0, 0, spin)
        for b in self.bl:
            show(b, blades)


DR, DC = Drum(), Drum(True)


def wheel(x, y, e, r=.52, w=.34):
    c = cyl((x, y, r), r, w, tire, 40, None, e)
    c.rotation_euler = (PI / 2, 0, 0)
    h = empty("hb", e, (x, y, r))
    d = cyl((0, 0, 0), r * .55, w + .04, hubm, 28, None, h)
    d.rotation_euler = (PI / 2, 0, 0)
    for k in range(5):
        a = 2 * PI * k / 5
        b = cyl((r * .34 * math.cos(a), (-1 if y < 0 else 1) * (w / 2 + .03), r * .34 * math.sin(a)), .05, .04, frame, 12, None, h)
        b.rotation_euler = (PI / 2, 0, 0)
    return h


class Truck:
    def __init__(self, c, old=False):
        e = self.e = reg(empty("truck"))
        box((.4, 0, .82), (7.0, .95, .26), frame, .03).parent = e
        box((-2.75, 0, 1.75), (1.45, 2.05, 1.75), c, .16).parent = e
        box((-3.49, 0, 2.12), (.05, 1.75, .70), winm, .04).parent = e
        for q in (-1, 1):
            box((-2.85, q * 1.03, 2.12), (.85, .04, .62), winm, .04).parent = e
            ball(.13, flat("hdl", (1, .92, .7), .3, 0, 3), 3, e, (-3.47, q * .78, 1.12), (.5, 1, 1))
        box((-3.42, 0, .78), (.22, 2.05, .28), frame, .04).parent = e
        self.h = [wheel(x, y, e) for x in ((-2.6, 1.7, 2.9) if not old else (-2.6, 2.3)) for y in (-.88, .88)]

    def put(self, p, s=0.0, k=1.0, yaw=0.0):
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, 0, yaw), (k, k, k)
        for h in self.h:
            h.rotation_euler = (0, -s, 0)


TM, TO = Truck(cabc), Truck(truckc, True)
MIXP = reg(empty("mixp"))                                        # ドラムを支える台と、口の下の受けとシュート
prisms("mp", [((2.75, q * .70, .95), (2.35, q * .78, 2.75), .07) for q in (-1, 1)] + [((2.75, -.70, 1.9), (2.75, .70, 1.9), .06), ((-1.45, -.4, .95), (-1.45, -.3, 1.75), .09), ((-1.45, .4, .95), (-1.45, .3, 1.75), .09)], steelm).parent = MIXP
CHUTE = empty("chute", MIXP, (2.72, 0, 2.42))
_ch = [(-.30, 0), (-.27, -.16), (-.15, -.26), (0, -.30), (.15, -.26), (.27, -.16), (.30, 0)]
v, f = [], []
for i, t in enumerate((0, 1)):
    for y, z in _ch:
        v.append((2.0 * t, y, z - 1.05 * t))
f = [(i, i + 1, 8 + i, 7 + i) for i in range(6)]
mesh("cu", v, f, steelm, False).parent = CHUTE
DP = (-1.55, 0, 1.95)                                            # 車の上の、ドラムの奥の位置


def mixer(p=(0, 0, 0), spin=0.0, k=1.0, roll=0.0, yaw=0.0, cut=False):
    TM.put(p, roll, k, yaw)
    show(MIXP, True)
    MIXP.location, MIXP.rotation_euler, MIXP.scale = p, (0, 0, yaw), (k, k, k)
    c, n = math.cos(yaw), math.sin(yaw)
    q = (p[0] + k * (DP[0] * c - DP[1] * n), p[1] + k * (DP[0] * n + DP[1] * c), p[2] + k * DP[2])
    d = DC if cut else DR
    d.put(q, spin, k)
    if yaw:
        d.e.rotation_euler = (Euler3(yaw))


def Euler3(yaw):
    from mathutils import Euler, Matrix
    return (Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(PI / 2 - TLT, 3, "Y")).to_euler()


# ---- ドラムの中身。粒の群れで見せる ----
MUD = pool(330, conc, 2)
STN = pool(70, stone, 2)
AX_ = Vector((math.cos(TLT), 0, math.sin(TLT)))                  # 軸の向き(奥 → 口)
UP_ = Vector((-math.sin(TLT), 0, math.cos(TLT)))


def fill(p, k, zc, zw, lev, s, spin, amt=1.0, n=330):
    """軸にそって zc のまわり ±zw に、壁の下がわへたまった中身。lev=たまる高さ(-1〜1、半径の割合)。"""
    P0 = Vector(p)
    for i in range(n + 70):
        o = MUD[i] if i < n else STN[i - n]
        a = SP[i % 500]
        z = min(LD - .10, max(.12, zc + zw * (2 * a[0] - 1)))
        R = Rz(z) - .10
        # 円の下の部分(lev より下)から 1 点
        h = -1 + (lev + 1) * math.sqrt(a[1])
        w = math.sqrt(max(0, 1 - h * h))
        y = w * (2 * a[2] - 1)
        j = spin * .8 + a[3] * 6.28
        q = P0 + k * (AX_ * (z + .06 * math.sin(j)) + UP_ * (R * h + .05 * math.cos(j)) + Vector((0, 1, 0)) * R * (y * .5 + .32 if False else abs(y) * .9))
        q.y = P0.y + k * R * w * a[2] - .05 * k
        r = k * (.10 + .09 * a[4]) if i < n else k * (.07 + .05 * a[4])
        put(o, tuple(q), r * amt)


def pour(p, k, s, n=40, L=1.0):
    """シュートを流れて落ちる生コン。"""
    for i in range(n):
        a = SP[i + 100]
        t = (a[0] + s * .9) % 1
        if t < .55:
            u = t / .55
            x, z = 2.76 + 1.95 * u, 2.36 - 1.02 * u
        else:
            u = (t - .55) / .45
            x, z = 4.71 + .50 * u, 1.34 - 1.4 * u * u * L
        put(LUMP[i], (p[0] + k * (x + .05 * (a[1] - .5)), p[1] + k * .34 * (a[2] - .5), p[2] + k * (z + .10 * a[3])), k * (.10 + .08 * a[4]))


LUMP = pool(90, conc, 2)
HEAPC = reg(ball(1, conc, 4))
# ---- 小物 ----
SCR = reg(empty("scr"))                                          # 大きなねじ
SCS = empty("scs", SCR)
cyl((0, 0, 1.45), .62, .50, steelm, 6, None, SCS)
cyl((0, 0, -.35), .30, 3.2, steelm, 32, None, SCS)
_v, _f = [], []
_n = 260
for i in range(_n + 1):
    z = -1.85 + 2.8 * i / _n
    a = 2 * PI * z / .36
    for r, dz in ((.29, -.09), (.43, 0), (.29, .09)):
        _v.append((r * math.cos(a), r * math.sin(a), z + dz))
    if i:
        b = 3 * i
        _f += [(b - 3, b - 2, b + 1, b), (b - 2, b - 1, b + 2, b + 1)]
mesh("sct", _v, _f, steelm, False).parent = SCS
NUTB = reg(box((0, 0, 0), (2.8, 1.6, .8), woodb, .04))
TANK_ = reg(empty("jar"))
lathe("jr", [(0, 0), (1.10, 0), (1.16, .06), (1.16, 2.9), (1.22, 2.95), (1.10, 2.95), (1.08, .10), (0, .10)], alpha("jarm", (.85, .95, 1), .07, .1, .05), 56).parent = TANK_
LAYW = reg(cyl((0, 0, 0), 1.06, 1, watr, 56))
LAYS = reg(cyl((0, 0, 0), 1.06, 1, sand, 56))
GRV = pool(120, flat("stoned", (.20, .10, .045), .8), 2)
GRC = pool(170, flat("cemt", (.55, .55, .52), .9), 2)
ROAD = reg(box((0, 0, -.11), (160, 12, .2), roadm, 0))
DASHL = reg(prisms("dl", [((x, 0, 0), (x + 1.6, 0, 0), .05) for x in np.arange(-78, 78, 3.6)], linem))
SKYW = reg(mesh("skyw", [(-300, 60, -60), (300, 60, -60), (300, 60, 200), (-300, 60, 200)], [(0, 1, 2, 3)], skyc, False))
GRASS = reg(box((0, 40, -.30), (400, 100, .3), flat("grassm", (.16, .34, .10), .95), 0))
BLD = []
for i in range(14):
    h = 5 + 9 * SP[i, 0]
    e = reg(empty("bld"))
    box((0, 0, h / 2), (4.6, 4, h), (factm, flat("bl1", (.45, .50, .56), .7), flat("bl2", (.66, .50, .38), .8))[i % 3], .05).parent = e
    for a in range(3):
        for b in range(int(h / 1.7)):
            box((-1.4 + 1.4 * a, -2.02, 1.3 + 1.6 * b), (.8, .06, .9), winm, 0).parent = e
    BLD.append(e)
FACT = reg(empty("fact"))                                        # 生コン工場
box((0, 2.5, 3.4), (4.0, 3.4, 6.8), factm, .05).parent = FACT
for x in (-3.4, 3.4):
    cyl((x, 2.8, 3.6), 1.25, 7.2, hubm, 40, None, FACT)
    cyl((x, 2.8, 7.6), 1.25, .9, hubm, 40, .25, FACT)
box((0, .6, 5.6), (1.6, 1.4, .5), frame, .04).parent = FACT
cyl((0, .1, 4.9), .55, 1.1, steelm, 32, .95, FACT)
BEDT = reg(empty("bedt"))                                        # 昔のトラックの荷台
box((.95, 0, 1.12), (5.4, 2.3, .16), woodb, .02).parent = BEDT
for q in (-1, 1):
    box((.95, q * 1.12, 1.55), (5.4, .08, .75), woodb, .01).parent = BEDT
for x in (-1.72, 3.62):
    box((x, 0, 1.55), (.08, 2.3, .75), woodb, .01).parent = BEDT
NW = 44
SLSH = reg(mesh("slsh", [(0, 0, 0)] * (NW * 4), [q for i in range(NW - 1) for q in ((4 * i, 4 * i + 1, 4 * i + 5, 4 * i + 4), (4 * i + 1, 4 * i + 3, 4 * i + 7, 4 * i + 5), (4 * i, 4 * i + 4, 4 * i + 6, 4 * i + 2))] + [(0, 2, 3, 1), (4 * NW - 4, 4 * NW - 3, 4 * NW - 1, 4 * NW - 2)], conc, False))


def slosh(p, t, amp):
    """荷台の生コン。前後にかたよる水面。"""
    show(SLSH, True)
    v = []
    for i in range(NW):
        x = -1.66 + 5.24 * i / (NW - 1)
        u = i / (NW - 1) * 2 - 1
        z = 1.62 + amp * u * math.sin(t) + .30 * amp * math.sin(3 * u + 2 * t)
        for y, zz in ((-1.06, z), (1.06, z), (-1.06, 1.20), (1.06, 1.20)):
            v += [p[0] + x, p[1] + y, p[2] + zz]
    SLSH.data.vertices.foreach_set("co", v)
    SLSH.data.update()


HILO = reg(empty("hilo"))                                        # 上のあいた桶の中で、水車が回る車
lathe("hl", [(1.18, -1.9), (1.22, -1.9), (1.22, 1.9), (1.18, 1.9)], inner, 48, -PI / 2, PI / 2).parent = HILO
HILO.children[0].rotation_euler = (0, PI / 2, 0)        # ここまでで子は 1 つだけ
for x in (-1.9, 1.9):
    v = [(x, 0, 0)] + [(x, 1.2 * math.cos(a), 1.2 * math.sin(a)) for a in np.linspace(PI, 2 * PI, 25)]
    mesh("he", v, [(0, i + 1, i + 2) for i in range(24)], inner, False).parent = HILO
PAD = empty("pad", HILO)
cyl((0, 0, 0), .10, 4.0, steelm, 20, None, PAD).rotation_euler = (0, PI / 2, 0)
for k in range(6):
    a = 2 * PI * k / 6
    b = box((0, .58 * math.cos(a), .58 * math.sin(a)), (3.5, 1.0, .07), blade, .01)
    b.rotation_euler, b.parent = (a, 0, 0), PAD
CLK = reg(empty("clk"))
lathe("ck", [(0, 0), (1.45, 0), (1.55, .06), (1.55, .22), (1.42, .22), (1.42, .12), (0, .12)], white, 72).parent = CLK
for i in range(12):
    a = PI / 2 - i * PI / 6
    o = box((1.22 * math.cos(a), 1.22 * math.sin(a), .13), (.22, .06, .02), frame, 0)
    o.parent, o.rotation_euler = CLK, (0, 0, a)
CH = empty("ch", CLK, (0, 0, .17))
box((0, .55, 0), (.08, 1.15, .03), red, .01).parent = CH
CH2 = empty("ch2", CLK, (0, 0, .20))
box((0, .38, 0), (.11, .80, .03), frame, .01).parent = CH2
CLK.rotation_euler = (PI / 2, 0, 0)
SCRN = reg(empty("scrn"))                                        # 映画の画面と客席
box((0, 2.2, 2.6), (4.4, .1, 2.5), flat("scr1", (.80, .86, .95), .8, 0, 1.6), .02).parent = SCRN
SEATS = []
for r in range(3):
    for i in range(5):
        b = box(((i - 2) * .95 + (.3 if r % 2 else 0), -.3 - 1.0 * r, .55 - .0 * r), (.78, .30, .95), flat("seat", (.42, .04, .05), .8), .12)
        b.parent = SCRN
        h = ball(.24, flat("hd", (.06, .045, .04), .8), 3, SCRN, ((i - 2) * .95 + (.3 if r % 2 else 0), -.25 - 1.0 * r, 1.22))


def before(k, s):
    lit(blade, .25, (.95, .50, .06))
    CHUTE.rotation_euler = (0, 0, 0)
    HILO.scale = (1, 1, 1)
    SCS.rotation_euler = (0, 0, 0)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def road(s, v=9.0, blds=True):
    for o in (ROAD, DASHL, SKYW, GRASS):
        show(o, True)
    DASHL.location = ((s * v) % 3.6, -2.6, 0)
    if blds:
        for i, e in enumerate(BLD):
            show(e, True)
            e.location = (((i * 5.6 + s * v * .8) % 78) - 39, 14 + 3 * SP[i, 1], -.2)


def spinarrow(x, z, r, dirn, g, m=None, y=-1.9):
    """正面から見た回る向きの矢。dirn=+1 で左回り。"""
    A = [PI * .15 + PI * 1.35 * g * t for t in np.linspace(0, 1, 26)]
    if dirn < 0:
        A = [PI - a for a in A]
    P = [Vector((x + r * math.cos(a), y, z + r * math.sin(a))) for a in A]
    o = SPA
    show(o, g > .05)
    o.data.splines[0].points.foreach_set("co", [c for v in P for c in (*v, 1)])
    if g > .05:
        d = (P[-1] - P[-3]).normalized()
        _head(yel, P[-1] + d * .16, d, .24)


SPA = reg(tube("spa", [(0, 0, 0)] * 26, .085, yel, 4))


# ================ 場面 ================
@sh("m1a")
def _(u, s, d, at):                                              # 走るミキサー車。口は上を向く
    road(s)
    mixer((0, 0, .015 * math.sin(s * 30)), s * 1.6, 1, s * 16)
    g = ease((s - at["上を"]) / .4)
    if g > .05:
        arrow((2.9, -1.0, 3.5), (2.9 + .35 * g, -1.0, 3.5 + 1.25 * g), .11, red)
    cap((5.6 - 2.4 * u, -12.4, 3.6), (.5, 0, 1.7), 820)


@sh("m1b")
def _(u, s, d, at):                                              # シュートから出てくる
    studio(TEAL, back=9)
    mixer((-1.6, 0, 0), -s * 2.6)
    if s > .25:
        pour((-1.6, 0, 0), 1, s, 60 if s > 1 else int(60 * min(1, s)))
        show(HEAPC, True)
        HEAPC.location, HEAPC.scale = (3.60, 0, -.1), (.95, .8, .10 + .45 * ease(s / d))
    cap((4.8 - 1.2 * u, -10.4, 3.6), (1.5, 0, 1.6), 560)


@sh("m2a")
def _(u, s, d, at):
    studio(BLUE, back=9)
    mixer((0, 0, 0), s * 1.2)
    cap((3.0 - .8 * u, -13.0, 3.4), (.2, 0, 1.8), 600)


@sh("m2b")
def _(u, s, d, at):                                              # 手前半分が外れる
    studio(BLUE, back=9)
    c = at["切って"]
    mixer((0, 0, 0), s * 1.2, cut=s > c)
    e = ease(s / d)
    cap((2.2 - .8 * u, -13.0 + 2.6 * e, 3.4), (.4, 0, 1.8 + .5 * e), 600 - 60 * e)


KD, PD = 1.0, (-2.05, 0, 1.55)                                   # 大写しのドラムの置き場所


@sh("m3a")
def _(u, s, d, at):                                              # 2 本の羽根が光る
    studio(TEAL, back=7)
    DC.put(PD, .6 + s * .5)
    e = ease((s - .2) / .4)
    lit(blade, .25 + 1.6 * e, (1, .50, .04))
    cap((.9 - .5 * u, -9.4, 3.2), (.1, 0, 2.2), 470)


@sh("m3b")
def _(u, s, d, at):                                              # 口から、らせんにそって奥へ
    studio(TEAL, back=7)
    DC.put(PD, .9 + s * .9)
    lit(blade, 1.6, (1, .50, .04))
    e = ease(s / (d * .9))
    cap((3.6 - 3.4 * e, -8.0 + 1.4 * e, 3.8 - .8 * e), (1.4 - 2.2 * e, 0, 2.55 - .75 * e), 440)


@sh("m4a")
def _(u, s, d, at):                                              # 後ろから見る。左回り
    studio(GOLD, back=7)
    DR.put((0, 1.6, 2.1), s * 1.9, 1.05, (PI / 2 - .20, 0, 0))
    spinarrow(0, 2.35, 1.75, 1, ease((s - at["左回り"] + .15) / .5))
    cap((.5 - .4 * u, -8.8, 3.1), (0, 0, 2.3), 450)


@sh("m4b")
def _(u, s, d, at):                                              # 中身が奥へ集まる
    studio(GOLD, back=7)
    sp = s * 2.0
    DC.put(PD, sp)
    e = ease(s / (d * .8))
    fill(PD, 1, 2.1 - .75 * e, 1.6 - .35 * e, -.10 + .16 * e, s, sp)
    g = ease((s - at["奥へ"] + .2) / .5)
    if g > .05:
        a, b = Vector((1.6, -1.6, 4.35)), Vector((1.6 - 2.6 * g, -1.6, 4.35 - .72 * g))
        arrow(tuple(a), tuple(b), .11, yel)
    cap((.7 - .4 * u, -9.4, 3.2), (.05, 0, 2.2), 470)


@sh("m5a")
def _(u, s, d, at):                                              # 後ろから。止まって、逆へ
    studio(RED, back=7)
    c = at["逆に"]
    sp = s * 1.9 if s < c else c * 1.9 - (s - c) * 3.0
    DR.put((0, 1.6, 2.1), sp, 1.05, (PI / 2 - .20, 0, 0))
    spinarrow(0, 2.35, 1.75, -1, ease((s - c) / .4))
    cap((.4 - .3 * u, -8.8, 3.1), (0, 0, 2.3), 450)


@sh("m5b")
def _(u, s, d, at):                                              # 中身が口へ上がって、こぼれ出る
    studio(RED, back=7)
    sp = -s * 3.4
    DC.put(PD, sp)
    e = ease(s / (d * .75))
    fill(PD, 1, 1.35 + 1.35 * e, 1.25 + .20 * e, .06 - .30 * e, s, sp)
    if e > .6:
        m = Vector(PD) + AX_ * LD
        for i in range(60):
            a = SP[i + 100]
            t = (a[0] + s * 1.1) % 1
            put(LUMP[i], (m.x + .15 + .75 * t, -.35 * (a[1] - .3), m.z - .35 - .1 * a[2] - 3.4 * t * t), (.11 + .08 * a[4]) * min(1, (e - .6) * 5))
    g = ease((s - at["出口へ"] + .3) / .5)
    if g > .05:
        arrow((-1.2, -1.6, 3.55), (-1.2 + 2.6 * g, -1.6, 3.55 + .72 * g), .11, yel)
    cap((1.1 - .4 * u, -10.0, 3.2), (.35, 0, 2.1), 490)


@sh("m6a")
def _(u, s, d, at):                                              # 大きなねじ
    studio(CREAM, back=6)
    show(SCR, True)
    SCR.location, SCR.rotation_euler = (0, 0, 2.2), (0, .45, 0)
    SCS.rotation_euler = (0, 0, s * 2)
    cap((.8 - .5 * u, -8.2, 2.8), (0, 0, 2.05), 420)


@sh("m6b")
def _(u, s, d, at):                                              # 回すと沈み、逆に回すと上がる
    studio(CREAM, back=6)
    show(SCR, True)
    show(NUTB, True)
    NUTB.location = (0, 0, .75)
    h = d * .52
    a = ease(s / h) if s < h else 1 - ease((s - h) / (d - h))
    SCR.location, SCR.rotation_euler = (0, 0, 2.95 - .95 * a), (0, 0, 0)
    SCS.rotation_euler = (0, 0, -a * .95 / .36 * 2 * PI)
    q = -1 if s < h else 1
    arrow((1.35, -.6, 2.9 - q * .5), (1.35, -.6, 2.9 + q * .5), .09, red if q < 0 else blu)
    cap((.8 - .5 * u, -8.8, 3.2), (0, 0, 2.05), 430)


@sh("m7a")
def _(u, s, d, at):
    road(s + 3)
    mixer((0, 0, .015 * math.sin(s * 30)), s * 1.6, 1, s * 16)
    cap((-6.0 + 2.0 * u, -11.6, 2.6), (0, 0, 1.7), 800)


def jar(s, e, shake=0.0):
    """e=分かれた度合い(0 = まざっている、1 = 3 つの層)。"""
    show(TANK_, True)
    TANK_.location = (shake, 0, .5)
    for i in range(170):
        a = SP[i]
        r, t = .92 * math.sqrt(a[0]), a[1] * 6.28
        z0, z1 = .72 + 2.1 * a[2], 1.45 + .45 * a[2]
        put(GRC[i], (shake + r * math.cos(t), r * math.sin(t), z0 + (z1 - z0) * e), .17)
    for i in range(120):
        a = SP[i + 170]
        r, t = .94 * math.sqrt(a[0]), a[1] * 6.28
        z0, z1 = .72 + 2.1 * a[2], .70 + .60 * a[2]
        ee = ease(e * 1.4 - .4 * a[3])
        put(GRV[i], (shake + r * math.cos(t), r * math.sin(t), z0 + (z1 - z0) * ee), .10 + .07 * a[4])
    if e > .25:
        k = (e - .25) / .75
        show(LAYW, True)
        LAYW.location, LAYW.scale = (shake, 0, 2.02 + .42 * k), (1, 1, .84 * k)


@sh("m8a")
def _(u, s, d, at):
    studio(BLUE, back=6)
    jar(s, .35 * ease((s - .4) / d))
    cap((.8 - .5 * u, -8.0, 3.0), (0, 0, 1.9), 420)


@sh("m8b")
def _(u, s, d, at):                                              # 石は下、水は上
    studio(BLUE, back=6)
    jar(s, .35 + .65 * ease(s / (d * .55)))
    g1, g2 = ease((s - at["下へ"] + .2) / .4), ease((s - at["水は"]) / .4)
    if g1 > .05:
        arrow((-1.75, -.5, 2.2), (-1.75, -.5, 2.2 - 1.2 * g1), .09, red)
    if g2 > .05:
        arrow((1.75, -.5, 1.9), (1.75, -.5, 1.9 + 1.2 * g2), .09, blu)
    cap((.5 - .4 * u, -8.4, 3.0), (0, 0, 1.9), 430)


@sh("m9a")
def _(u, s, d, at):                                              # 針が 1 分で 1 周するあいだに、ドラムは 1 回半
    studio(TEAL, back=8)
    e = ease(s / (d * .95))
    DR.put((0, 1.6, 1.55), e * 3 * PI, .85, (PI / 2 - .20, 0, 0))
    show(CLK, True)
    CLK.location, CLK.scale = (0, 0, 4.75), (.72,) * 3
    CH.rotation_euler, CH2.rotation_euler = (0, 0, -e * 2 * PI), (0, 0, -.6)
    cap((.5 - .4 * u, -11.0, 3.6), (0, 0, 3.0), 510)


@sh("m9b")
def _(u, s, d, at):
    studio(TEAL, back=9)
    mixer((0, 0, 0), s * .5)
    cap((4.2 - .8 * u, -12.4, 3.4), (.3, 0, 1.8), 600)


@sh("m10a")
def _(u, s, d, at):                                              # 運転手さん
    CLK.scale = (1, 1, 1)
    studio(GOLD, back=6)
    show(CLK, True)
    CLK.location = (0, 0, 2.3)
    CH.rotation_euler, CH2.rotation_euler = (0, 0, -s * 5), (0, 0, -s * .42)
    cap((.6 - .4 * u, -8.4, 2.7), (0, 0, 2.3), 420)


@sh("m10b")
def _(u, s, d, at):                                              # 工場から出発
    for o in (ROAD, SKYW, GRASS, FACT):
        show(o, True)
    x = 1.2 - 8.0 * ease((s - .2) / (d * 1.05)) ** 1.3 if s > .2 else 1.2
    mixer((x, -.2, 0), s * 1.6, .95, -(x - 1.2) / .5)
    cap((-2.5, -17.0, 4.6), (-1.2, 0, 3.0), 1000)


@sh("m10c")
def _(u, s, d, at):                                              # 映画館
    studio((.015, .02, .04), back=8)
    show(SCRN, True)
    glow.location, glow.data.energy, glow.data.color = (0, 1.4, 2.6), 160, (.75, .85, 1)
    cap((.6 - .5 * u, -9.6, 3.6), (0, 0, 1.9), 180)


def oldtruck(p, s, t, amp):
    TO.put(p, s * 14)
    show(BEDT, True)
    BEDT.location = p
    slosh(p, t, amp)


@sh("m11a")
def _(u, s, d, at):                                              # 昔の町と、荷台のトラック
    road(s, 7)
    oldtruck((0, 0, .02 * math.sin(s * 28)), s, s * 6, .10)
    cap((-7.0 + 2.5 * u, -12.5, 3.4), (0, 0, 1.3), 820)


@sh("m11b")
def _(u, s, d, at):                                              # 荷台へ、どさっと
    studio(GOLD, back=8)
    c = at["そのまま"]
    TO.put((-.6, 0, 0))
    show(BEDT, True)
    BEDT.location = (-.6, 0, 0)
    e = ease((s - c) / .8)
    if e > .02:
        slosh((-.6, 0, -.42 * (1 - e)), s * 7, .10 * (1 - e) + .02)
    for i in range(90):
        a = SP[i + 100]
        t = (s - c + .45) * 1.5 - a[0] * .9
        z = 5.6 - 4.2 * t * t
        put(LUMP[i], (.35 + 1.9 * (a[1] - .5), 1.5 * (a[2] - .5), z), (.16 + .10 * a[4]) if 0 < t and z > 1.5 else 0)
    cap((3.2 - .8 * u, -11.4, 5.0), (.0, 0, 1.6), 560)


@sh("m12a")
def _(u, s, d, at):                                              # 前へ、後ろへ波うつ
    road(s + 4, 8)
    oldtruck((0, 0, .04 * math.sin(s * 25)), s, s * 6.5, .42)
    cap((2.4 - .8 * u, -10.4, 4.6), (.5, 0, 1.4), 780)


@sh("m12b")
def _(u, s, d, at):                                              # うしろへこぼれる
    road(s + 6, 8)
    oldtruck((0, 0, .04 * math.sin(s * 25)), s, PI / 2 + .3 * math.sin(s * 6), .50)
    for i in range(60):
        a = SP[i + 100]
        t = (a[0] + s * 1.3) % 1
        z = 1.95 + .5 * t - 3.4 * t * t
        put(LUMP[i], (3.6 + 1.5 * t + .3 * a[3], 1.8 * (a[1] - .5), z), (.11 + .10 * a[4]) if z > .02 else 0)
    cap((6.8 - .8 * u, -9.6, 3.6), (2.6, 0, 1.2), 780)


@sh("m13a")
def _(u, s, d, at):
    studio(RED, back=6)
    jar(s, .15 + .85 * ease((s - at["石と"]) / 1.0), .05 * math.sin(s * 30) * max(0, 1 - s / at["石と"]))
    cap((-.6 + .5 * u, -8.2, 3.0), (0, 0, 1.9), 420)


@sh("m14a")
def _(u, s, d, at):                                              # 水車でかきまぜる
    studio(TEAL, back=7)
    show(HILO, True)
    HILO.location, HILO.scale = (0, 0, 2.1), (1.15,) * 3
    PAD.rotation_euler = (s * 2.6, 0, 0)
    for i in range(150):
        a = SP[i]
        an = PI + PI * a[1]
        r = 1.05 * math.sqrt(.25 + .75 * a[2])
        z = r * math.sin(an)
        if z > -.05:
            z = -.05 - .30 * a[3]
        put(MUD[i], ((a[0] * 2 - 1) * 1.95, r * math.cos(an) * .85, 2.1 + .95 * z + .05 * math.sin(s * 6 + i)), .13 + .08 * a[4])
    cap((2.8 - 1.0 * u, -8.2, 5.4), (0, 0, 1.9), 470)


@sh("m14b")
def _(u, s, d, at):                                              # 力の棒。4 倍
    studio(RED, back=7)
    c = at["4倍も"]
    g = ease((s - c + .3) / .5)
    for i in range(4):
        e = ease(g * 4 - i)
        if e > .02:
            bar(yel, (-1.05, 0, .06 + .98 * i), (-1.05, 0, .06 + .98 * i + .90 * e), .42)
    bar(blu, (1.05, 0, .06), (1.05, 0, .06 + .90 * ease(s / .4)), .42)
    show(HILO, True)
    HILO.location, HILO.scale = (-1.05, 0, 4.75), (.36,) * 3
    PAD.rotation_euler = (s * 3, 0, 0)
    DR.put((.42, 0, 1.85), s * 2, .32)
    cap((.6 - .4 * u, -11.0, 3.4), (0, 0, 2.55), 490)


@sh("m15a")
def _(u, s, d, at):
    HILO.scale = (1, 1, 1)
    studio(GOLD, back=7)
    DR.put((-2.05, 0, 1.6), s * 2.2)
    cap((1.6 - .8 * u, -9.6, 3.4), (.1, 0, 2.2), 470)


@sh("m15b")
def _(u, s, d, at):                                              # まぜる → 出す
    studio(GOLD, back=7)
    c = at["出すのも"]
    sp = s * 2.4 if s < c else c * 2.4 - (s - c) * 3.4
    DC.put(PD, sp)
    e = ease((s - c) / 1.0)
    fill(PD, 1, 1.35 + 1.25 * e, 1.25 + .15 * e, .06 - .28 * e, s, sp)
    cap((.8 - .4 * u, -9.6, 3.2), (.1, 0, 2.15), 470)


@sh("m16a")
def _(u, s, d, at):
    road(s + 8)
    mixer((0, 0, .015 * math.sin(s * 30)), s * 1.6, 1, s * 16)
    cap((6.0 - 1.6 * u, -11.0, 3.4), (.6, 0, 1.8), 800)


@sh("m16b")
def _(u, s, d, at):                                              # ドラムがねじに重なる
    studio(BLUE, back=7)
    e = ease((s - at["ねじだったのです"] + .15) / .4)
    if e < .5:
        DC.put(PD, s * 2.0)
        lit(blade, 1.4, (1, .50, .04))
    else:
        show(SCR, True)
        SCR.location, SCR.rotation_euler, SCR.scale = (0, 0, 2.2), AXR, (1.15,) * 3
        SCS.rotation_euler = (0, 0, s * 2.0)
    cap((.8 - .4 * u, -9.0, 3.2), (.05, 0, 2.15), 450)


SIG = reg(empty("sig"))
prisms("sg", [((0, 0, 0), (0, 0, 5.2), .09), ((0, 0, 5.0), (-2.6, 0, 5.0), .06)], hubm).parent = SIG
box((-2.4, -.05, 5.0), (1.9, .25, .62), frame, .06).parent = SIG
for i, m in enumerate((flat("s1", (.02, .22, .14), .4), flat("s2", (.30, .20, .02), .4), flat("s3", (1, .03, .02), .4, 0, 4))):
    ball(.22, m, 3, SIG, (-3.0 + .6 * i, -.20, 5.0), (1, .4, 1))


@sh("m17a")
def _(u, s, d, at):                                              # 信号で止まっている
    SCR.scale = (1, 1, 1)
    road(0, 0)
    show(SIG, True)
    SIG.location = (-4.6, 2.6, 0)
    mixer((.4, 0, 0), s * 1.6)
    cap((3.6 - 1.4 * u, -14.4, 3.2), (-.6, 0, 2.3), 860)


@sh("m17b")
def _(u, s, d, at):                                              # 真後ろから。左回りの矢
    show(ROAD, True)
    show(SKYW, True)
    show(GRASS, True)
    SKYW.location = (0, 0, 0)
    # 車の後ろが手前に来るように、ドラムだけ正面向きで
    studio(TEAL, back=7)
    show(ROAD, False)
    show(SKYW, False)
    show(GRASS, False)
    DR.put((0, 1.6, 2.1), s * 1.9, 1.05, (PI / 2 - .20, 0, 0))
    spinarrow(0, 2.35, 1.75, 1, ease((s - at["左回りなら"] + .15) / .5))
    cap((-.5 + .4 * u, -8.8, 3.1), (0, 0, 2.3), 450)
