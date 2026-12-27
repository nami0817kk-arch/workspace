"""消防署のすべり棒の場面。1 目もり = 1m。建物は手前の壁を外した断面(床は z=0・3・6)。人は大きめの頭の人形。"""
kit()
SP = RNG.random((400, 6))
brick, brickd, floorm = flat("brick", (.42, .11, .06), .85), flat("brickd", (.26, .07, .04), .9), flat("floorm", (.42, .25, .12), .7)
wallm, wallr = flat("wallm", (.62, .52, .38), .9), flat("wallr", (.60, .06, .03), .4)
coat, pants, skin, helm = flat("coat", (.05, .08, .16), .75), flat("pants", (.03, .035, .05), .8), flat("skin", (.80, .50, .32), .6), flat("helm", (.75, .05, .03), .3)
coat2, helmw = flat("coat2", (.45, .30, .10), .75), flat("helmw", (.90, .88, .82), .3)
horsem, maned, hay, pine = flat("horsem", (.33, .15, .06), .6), flat("maned", (.04, .02, .01), .9), flat("hay", (.78, .56, .16), .95), flat("pine", (.68, .42, .18), .6)
brass, ironm, padm = flat("brass", (.95, .62, .12), .16, 1), flat("ironm", (.05, .05, .055), .5, .6), flat("padm", (.30, .10, .06), .8)
bedm, sheet = flat("bedm", (.20, .11, .05), .7), flat("sheet", (.80, .82, .84), .9)
lampm, skyn, darkm = flat("lampm", (1, .75, .35), .4, 0, 6), flat("skyn", (.30, .50, .78), 1, 0, .5), flat("darkm", (.01, .01, .012), 1)
hurt = glowm("hurt", (1, .08, .02), 0)
ghost = flat("ghost", (.45, .47, .50), .7)
H = 3.0                                                          # 1 階ぶんの高さ


MEN = [Man() for _ in range(6)]
BOSS = Man(coat2, helmw)
RIV = [Man(flat("rivc", (.06, .20, .10), .75), flat("rivh", (.75, .55, .06), .35)) for _ in range(3)]


# ---- 馬(頭は -x) ----
class Horse:
    def __init__(self):
        e = self.e = reg(empty("horse"))
        ball(1, horsem, 5, e, (0, 0, 1.32), (.88, .36, .42))
        ball(1, horsem, 4, e, (.62, 0, 1.38), (.40, .37, .42))
        n = self.n = empty("neck", e, (-.66, 0, 1.52))
        tube("nk", [(.12, 0, -.18), (-.16, 0, .25), (-.36, 0, .62)], .20, horsem, 6).parent = n
        ball(1, horsem, 4, n, (-.52, 0, .62), (.34, .15, .17))
        ball(1, maned, 4, n, (-.76, 0, .55), (.13, .13, .13))
        for q in (-1, 1):
            cyl((-.30, q * .09, .88), .05, .22, horsem, 12, .01, n)
            ball(.03, blackm, 3, n, (-.56, q * .145, .69))
        for k in range(8):
            t = k / 7
            ball(1, maned, 3, n, (.14 - .46 * t, 0, .02 + .80 * t), (.12, .055, .15))
        tube("tail", [(.98, 0, 1.5), (1.16, 0, 1.3), (1.20, 0, .85), (1.16, 0, .55)], .07, maned, 4).parent = e
        self.g = []
        for x in (-.52, .60):
            for y in (-.19, .19):
                a = empty("hl", e, (x, y, 1.12))
                tube("h1", [(0, 0, .05), (0, 0, -.52)], .10, horsem, 4).parent = a
                f = empty("hk", a, (0, 0, -.52))
                tube("h2", [(0, 0, 0), (0, 0, -.48)], .065, horsem, 4).parent = f
                cyl((0, 0, -.54), .095, .13, maned, 20, .07, f)
                self.g.append((a, f))

    def put(self, p, yaw=0.0, k=1.0, s=None, nod=0.0, pitch=0.0):
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, pitch, yaw), (k, k, k)
        self.n.rotation_euler = (0, nod, 0)
        for i, (a, f) in enumerate(self.g):
            w = 0 if s is None else math.sin(s * 15 + (0, .6, 3.2, 3.8)[i])
            a.rotation_euler, f.rotation_euler = (0, .7 * w, 0), (0, -.9 * max(0, w), 0)


HO = [Horse() for _ in range(2)]

# ---- 消防馬車(ポンプの釜) ----
CART = reg(empty("cart"))
box((0, 0, .80), (2.6, .95, .16), wallr, .03).parent = CART
lathe("boil", [(0, 0), (.42, 0), (.46, .1), (.46, .95), (.36, 1.15), (.16, 1.25), (.16, 1.75), (.24, 1.85)], brass, 48).parent = CART
CART.children[-1].location = (.55, 0, .88)
box((-.95, 0, 1.12), (.5, .9, .5), wallr, .04).parent = CART
WH = []
for x, r in ((-.95, .50), (.85, .62)):
    for y in (-.58, .58):
        w_ = empty("wh", CART, (x, y, r))
        tube("ty", [(r * math.cos(a), 0, r * math.sin(a)) for a in np.linspace(0, 2 * PI, 40)], .05, ironm).parent = w_
        prisms("sp", [((0, 0, 0), (r * math.cos(a), 0, r * math.sin(a)), .025) for a in np.arange(10) * PI / 5], wallr).parent = w_
        ball(.09, brass, 3, w_)
        WH.append(w_)
prisms("tg", [((-1.2, 0, .85), (-3.4, 0, .95), .04)], pine).parent = CART


def team(x, s=None, y=0.0, z=0.0, k=1.0, yaw=0.0):
    """馬 2 頭と馬車。-x へ進む。"""
    show(CART, True)
    CART.location, CART.rotation_euler, CART.scale = (x, y, z), (0, 0, yaw), (k, k, k)
    for w_ in WH:
        w_.rotation_euler = (0, 0 if s is None else -s * 9, 0)
    for h_, q in zip(HO, (-1, 1)):
        c, n = math.cos(yaw), math.sin(yaw)
        dx, dy = -2.6 * k, q * .48 * k
        h_.put((x + dx * c - dy * n, y + dx * n + dy * c, z + (0 if s is None else .05 * abs(math.sin(s * 15)))), yaw, k * .95, s, .06 * math.sin((s or 0) * 15))


# ---- 建物(断面)。穴は (HX, HY) ----
HX, HY, HR = 1.15, .55, .48
W0, D0 = 2.9, 3.2                                                # 半分の幅・奥行き


def slab(name, z, hole=True, m=None):
    """床。hole なら丸い穴。"""
    n = 40
    ring_ = [(HX + HR * math.cos(2 * PI * i / n), HY + HR * math.sin(2 * PI * i / n)) for i in range(n)]
    def edge(a):
        c, s_ = math.cos(a), math.sin(a)
        t = min((W0 - HX) / c if c > 1e-6 else 1e9, (-W0 - HX) / c if c < -1e-6 else 1e9, (D0 - HY) / s_ if s_ > 1e-6 else 1e9, (-.35 - HY) / s_ if s_ < -1e-6 else 1e9)
        return (HX + t * c, HY + t * s_)
    A = sorted([2 * PI * i / n for i in range(n)] + [math.atan2(y - HY, x - HX) % (2 * PI) for x in (-W0, W0) for y in (-.35, D0)])
    r = HR if hole else .004
    v, f, N = [], [], len(A)
    for a in A:
        x, y = edge(a)
        v += [(HX + r * math.cos(a), HY + r * math.sin(a), z), (x, y, z), (HX + r * math.cos(a), HY + r * math.sin(a), z - .20), (x, y, z - .20)]
    for i in range(N):
        a, b = 4 * i, 4 * ((i + 1) % N)
        f += [(a, a + 1, b + 1, b), (b + 2, b + 3, a + 3, a + 2), (a + 1, a + 3, b + 3, b + 1), (b, b + 2, a + 2, a)]
    return reg(mesh(name, v, f, m or floorm, False))


SLH = [slab("slh", H), slab("slh2", 2 * H)]
SLN = [slab("sln", H, False), slab("sln2", 2 * H, False)]
SHELL = reg(empty("shell"))
box((0, D0 + .1, 4.5), (2 * W0 + .4, .2, 9.4), wallm, 0).parent = SHELL
for q in (-1, 1):
    box((q * (W0 + .12), D0 / 2 - .1, 4.5), (.24, D0 + .6, 9.4), brick, 0).parent = SHELL
box((0, D0 / 2 - .1, 9.25), (2 * W0 + .7, D0 + .8, .3), brickd, .03).parent = SHELL
box((0, D0 / 2, -.1), (2 * W0 + .4, D0 + .6, .2), brickd, 0).parent = SHELL
for z in (4.6, 7.6):
    for x in (-1.0, 1.9):
        box((x, D0 - .02, z), (.8, .06, 1.1), skyn, 0).parent = SHELL
        prisms("wf", [((x - .42, D0 - .06, z), (x + .42, D0 - .06, z), .025), ((x, D0 - .06, z - .55), (x, D0 - .06, z + .55), .025)], sheet).parent = SHELL
for z in (2.55, 5.5, 8.5):
    ball(.10, lampm, 3, SHELL, (0, 1.4, z))
# らせん階段
SX, SY, SR = -1.95, 1.1, .78
SPIR = reg(empty("spir"))
cyl((SX, SY, 3.4), .06, 7.4, ironm, 20, None, SPIR)
NS = 15
_sa = lambda t: -PI / 2 + t * 2 * PI                             # t = 何階ぶん上ったか
for i in range(2 * NS):
    a = _sa(i / NS)
    o = mesh("st", [(SX, SY, 0), (SX + SR * math.cos(a - .22), SY + SR * math.sin(a - .22), 0), (SX + SR * math.cos(a + .22), SY + SR * math.sin(a + .22), 0),
                    (SX, SY, -.06), (SX + SR * math.cos(a - .22), SY + SR * math.sin(a - .22), -.06), (SX + SR * math.cos(a + .22), SY + SR * math.sin(a + .22), -.06)],
             [(0, 1, 2), (5, 4, 3), (1, 4, 5, 2), (0, 3, 4, 1), (2, 5, 3, 0)], ironm, False)
    o.location, o.parent = (0, 0, (i + 1) * H / NS), SPIR
tube("rl", [(SX + SR * math.cos(_sa(t)), SY + SR * math.sin(_sa(t)), t * H + .95) for t in np.linspace(0, 2, 90)], .025, ironm, 3).parent = SPIR
BEDS = []
for x in (-.2, 1.9):
    e = reg(empty("bed"))
    box((0, 0, .32), (.95, 1.9, .14), bedm, .02).parent = e
    box((0, 0, .46), (.90, 1.85, .16), sheet, .06).parent = e
    box((0, .72, .60), (.6, .34, .14), sheet, .06).parent = e
    box((0, -.25, .56), (.93, 1.25, .16), wallr, .06).parent = e
    box((0, .97, .6), (.95, .08, .9), bedm, .02).parent = e
    e.location = (x, 1.9, H)
    BEDS.append(e)
BALE = [reg(box((0, 0, 0), (.85, .55, .48), hay, .05)) for _ in range(9)]
for o in BALE:
    prisms("bs", [((x, -.285, -.25), (x, -.285, .25), .012) for x in (-.22, .22)] + [((x, -.28, .245), (x, .28, .245), .012) for x in (-.22, .22)], bedm).parent = o
POLEP = reg(cyl((0, 0, 4.4), .045, 8.8, pine, 28))
POLEB = reg(cyl((0, 0, 4.4), .045, 8.8, brass, 28))
PAD = reg(cyl((HX, HY, .09), .62, .18, padm, 48))
BELL = reg(empty("bell"))
lathe("bl", [(0, .52), (.10, .52), (.17, .42), (.22, .15), (.34, .0), (.31, .0), (.19, .15)], brass, 48).parent = BELL
CLAP = empty("clap", BELL, (0, 0, .40))
ball(.07, ironm, 3, CLAP, (0, 0, -.40))
prisms("be", [((0, 0, .5), (0, 0, .95), .03)], ironm).parent = BELL


def house(hole=False, pole=None, beds=True, stair=True):
    show(SHELL, True)
    for o in (SLH if hole else SLN):
        show(o, True)
    show(SPIR, stair)
    for b in BEDS:
        show(b, beds)
    if pole:
        show(pole, True)
        pole.location, pole.scale = (HX, HY, 4.4), (1, 1, 1)
        show(PAD, True)


def bales(k=9, z=2 * H):
    for i, o in enumerate(BALE[:k]):
        show(o, True)
        o.location, o.rotation_euler, o.scale = (-.35 + .92 * (i % 3) + .2 * (i // 3 == 1), 2.35, z + .25 + .49 * (i // 3)), (0, 0, .04 * (i % 3 - 1)), (1, 1, 1)


def stairman(m, t, s):
    """らせん階段を下りている人。t = 階(2 → 0)。"""
    a = _sa(t)
    m.run((SX + .50 * math.cos(a), SY + .50 * math.sin(a), t * H + .10), a, s, 2.4, .92)


def bell(p, s, k=1.0):
    show(BELL, True)
    w = .5 * math.sin(s * 16)
    BELL.location, BELL.rotation_euler, BELL.scale = p, (0, w, 0), (k, k, k)
    CLAP.rotation_euler = (0, -w * 1.3, 0)


# ---- 町・小物 ----
TOWN = reg(empty("town"))
for i in range(16):
    h_ = 5 + 5 * SP[i, 0]
    m_ = (brick, wallm, brickd)[i % 3]
    box((-40 + 5.2 * i, 9 + SP[i, 1], h_ / 2), (4.9, 4, h_), m_, .05).parent = TOWN
    for a in range(2):
        for b in range(int(h_ / 1.9)):
            box((-41.2 + 5.2 * i + 2.4 * a, 6.95 + SP[i, 1], 1.4 + 1.8 * b), (.9, .08, 1.1), lampm if (i + a + b) % 4 == 0 else darkm, 0).parent = TOWN
ROAD = reg(box((0, -8, -.15), (160, 44, .3), flat("road", (.30, .24, .18), .95), 0))
SKYB = reg(mesh("skyb", [(-200, 40, -40), (200, 40, -40), (200, 40, 120), (-200, 40, 120)], [(0, 1, 2, 3)], flat("skyc", (.55, .42, .36), 1, 0, .55), False))
FIRE = pool(60, glowm("firem", (1, .16, .01), 1.6), 3, False)
BURN = reg(empty("burn"))
box((0, 1.5, 2.2), (3.4, 3, 4.4), brickd, .05).parent = BURN
for x in (-.8, .8):
    for z in (1.4, 3.2):
        box((x, -.02, z), (.9, .08, 1.0), glowm("fw", (1, .45, .08), 4), 0).parent = BURN
MINIH = []
for i in range(15):
    e = reg(empty("mh"))
    box((0, 0, .5), (.95, .8, 1.0), brick, .02).parent = e
    prisms("rf", [((0, -.45, 1.12), (0, .45, 1.12), .36)], brickd).parent = e
    box((0, -.41, .33), (.5, .03, .62), wallr, .01).parent = e
    cyl((.36, -.55, .9), .035, 1.8, brass, 14, None, e)
    MINIH.append(e)
CARN = reg(empty("carn"))
box((0, 0, .55), (3.6, 1.55, .55), yel, .16).parent = CARN
box((.15, 0, 1.02), (1.9, 1.35, .55), darkm, .20).parent = CARN
for x in (-1.15, 1.15):
    for y in (-.72, .72):
        cyl((x, y, .32), .32, .22, blackm, 32, None, CARN).rotation_euler = (PI / 2, 0, 0)
DUMMY = Man(ghost, ghost, False)
HDOT = [reg(ball(.15, hurt, 4)) for _ in range(3)]
OFF = reg(empty("off"))                                          # 役所の建物
box((0, 0, .2), (5.0, 2.6, .4), white, .02).parent = OFF
for i in range(6):
    cyl((-1.9 + .76 * i, -1.0, 1.7), .16, 2.6, white, 28, .14, OFF)
box((0, .3, 1.7), (4.2, 1.6, 2.6), wallm, .02).parent = OFF
box((0, 0, 3.12), (4.8, 2.5, .28), white, .02).parent = OFF
mesh("ped", [(x * 2.4, y, z) for y in (-1.25, 1.25) for x, z in ((-1, 3.26), (1, 3.26), (0, 4.2))], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], white, False).parent = OFF
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.9, .16, .34), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
FLAT = reg(empty("flat"))                                        # 平屋の消防署
box((0, 1.6, 1.5), (7.2, 3.2, 3.0), wallm, .05).parent = FLAT
box((0, 1.5, 3.08), (7.6, 3.6, .22), brickd, .03).parent = FLAT
box((-1.0, -.02, 1.25), (3.6, .1, 2.5), darkm, 0).parent = FLAT
box((2.4, -.02, 1.05), (.95, .1, 2.1), brick, .02).parent = FLAT
TRUCK = reg(empty("truck"))
box((.5, 0, 1.15), (3.6, 1.6, 1.5), wallr, .08).parent = TRUCK
box((-1.8, 0, 1.1), (1.1, 1.6, 1.6), wallr, .16).parent = TRUCK
box((-1.95, 0, 1.45), (.95, 1.63, .55), darkm, .05).parent = TRUCK
box((.5, -.82, 1.1), (3.4, .03, .16), sheet, 0).parent = TRUCK
prisms("lad", [((-1.0, y, 2.05), (2.2, y, 2.05), .05) for y in (-.4, .4)] + [((x, -.4, 2.05), (x, .4, 2.05), .035) for x in np.arange(-.8, 2.2, .4)], alu).parent = TRUCK
for x in (-1.6, 1.4):
    for y in (-.75, .75):
        cyl((x, y, .42), .42, .26, blackm, 32, None, TRUCK).rotation_euler = (PI / 2, 0, 0)
box((-1.8, 0, 2.0), (.3, 1.0, .18), glowm("beac", (1, .1, .02), 5), .04).parent = TRUCK


def before(k, s):
    lit(hurt, 0, (1, .08, .02))
    POLEP.scale = POLEB.scale = FLAT.scale = (1, 1, 1)
    POLEP.rotation_euler = (0, 0, 0)
    PAD.location = (HX, HY, .09)
    CARN.scale = TRUCK.scale = (1, 1, 1)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def street(s=0.0, v=0.0):
    for o in (TOWN, ROAD, SKYB):
        show(o, True)
    TOWN.location.x = (s * v) % 15.6


def section(s, u=0.0, dz=4.5, y=-17.5, x=1.8):
    """建物の断面を、全部見せるカメラ。"""
    studio((.03, .05, .09), back=8, z=-.2)
    cap((x - .8 * u, y, dz + 1.0), (0, 0, dz), 900)


# ================ 場面 ================
@sh("b1a")
def _(u, s, d, at):                                              # しんちゅうの棒を、上からすべり下りる
    house(True, POLEB)
    z = 6.2 - 6.0 * ease(s / max(.8, d * .9))
    MEN[0].slide((HX, HY, z), .5)
    studio((.03, .05, .09), back=8, z=-.2)
    cap((2.6 - .6 * u, -9.4, z + 2.4), (HX - .3, HY, z + 1.0), 560)


@sh("b1b")
def _(u, s, d, at):                                              # 古い木の棒に替わる
    studio(GOLD, back=6)
    e = ease(s / .5)
    show(POLEB, e < .5)
    show(POLEP, e >= .5)
    for o in (POLEB, POLEP):
        o.location, o.scale = (0, 0, 4.0), (2.6, 2.6, 1)
        o.scale.x = o.scale.y = 2.6 * abs(1 - 2 * e) + .02 if e < 1 else 2.6
    cap((1.2 - .6 * u, -8.2, 2.8), (0, 0, 2.0), 430)


@sh("b1c")
def _(u, s, d, at):                                              # ほし草の山と棒と馬
    studio(GOLD, back=7)
    bales(9, 0)
    for o in BALE:
        o.location.x -= .5
    HO[0].put((1.3, .2, 0), .35, 1.0, None, .25 * math.sin(s * 3))
    show(POLEP, True)
    POLEP.location, POLEP.rotation_euler = (-1.2, 1.2, 2.6), (0, .22, 0)
    POLEP.scale = (1.5, 1.5, .62)
    cap((1.6 - .8 * u, -10.6, 3.0), (.05, .6, 1.35), 500)


@sh("b2a")
def _(u, s, d, at):                                              # 昔の町
    POLEP.rotation_euler = (0, 0, 0)
    street()
    e = ease(s / 1.4)
    cap((-6 + 3 * e, -13, 3.0 + 1.2 * e), (-2 + 2 * e, 6, 3.6), 1100)


@sh("b2b")
def _(u, s, d, at):                                              # 馬が消防車を引いて走る
    street(s, 7)
    team(1.4, s)
    MEN[0].put((.45, 0, .88), -PI / 2, 1, ((1.0, .4), (1.0, .4)), ((1.2, 1.3), (1.2, 1.3)))
    steam(s, 2.0, 2.7, .8, 3.0, 18, .5, 0)
    cap((-1.6 + .8 * u, -10.6, 2.6), (.1, 0, 1.5), 760)


@sh("b3a")
def _(u, s, d, at):                                              # 1 階の馬
    house()
    team(1.25, None, 1.5, 0, .72)
    HO[0].n.rotation_euler = (0, .25 * math.sin(s * 2.4), 0)
    studio((.03, .05, .09), back=8, z=-.2)
    cap((1.6 - .8 * u, -9.0, 2.4), (-.2, .8, 1.5), 480)


def sleep(m, b, s, i=0):
    p = b.location
    m.put((p.x, p.y - .95, p.z + .56 + .015 * math.sin(s * 2 + i)), 0, .95)
    m.e.rotation_euler = (-PI / 2, 0, 0)


@sh("b3b")
def _(u, s, d, at):                                              # カメラが上の階へ。寝ている人
    house()
    team(1.25, None, 1.5, 0, .72)
    for i in range(2):
        sleep(MEN[i], BEDS[i], s, i)
    studio((.03, .05, .09), back=8, z=-.2)
    e = ease(s / 1.0)
    cap((1.2, -9.0 - .4 * e, 2.4 + 3.6 * e), (.1, .8, 1.5 + 2.7 * e), 480)


@sh("b4a")
def _(u, s, d, at):                                              # らせん階段
    studio(CREAM, back=8)
    show(SPIR, True)
    a = .5 - .9 * u
    cap((SX + 9.6 * math.sin(a), SY - 9.6 * math.cos(a), 4.2 + .8 * u), (SX, SY, 2.9), 520)


@sh("b4b")
def _(u, s, d, at):                                              # 馬が見上げて、上がれない
    studio(CREAM, back=8)
    show(SPIR, True)
    k = max(0, math.sin(s * 5)) * .16
    HO[0].put((SX + 2.05, SY - 1.2, 0), .45, 1.0, None, .10 + .35 * k)
    HO[0].e.rotation_euler = (0, k, .45)
    HO[0].e.location.z = .10 * k
    cap((SX + 2.6 - .5 * u, SY - 10.4, 3.2), (SX + .9, SY, 1.65), 500)


@sh("b5a")
def _(u, s, d, at):                                              # 鐘
    studio(RED, back=6)
    bell((0, 0, 1.2), s, 2.6)
    cap((.9 - .6 * u, -7.8, 2.4), (0, 0, 2.1), 420)


@sh("b5b")
def _(u, s, d, at):                                              # ぐるぐる下りる
    studio(RED, back=8)
    show(SPIR, True)
    for i in range(5):
        stairman(MEN[i], max(0, 1.95 - i * .30 - s * .20 + .0) % 2.0, s + i * .13)
    cap((SX + 2.6 - 1.2 * u, SY - 10.4, 5.0), (SX, SY, 3.1), 540)


def loft(s):
    """3 階。ほし草を積む 2 人。"""
    house(False, None)
    bales(8)
    MEN[0].put((-.55, 1.0, 2 * H), PI + .4, 1, ((1.4 + .2 * math.sin(s * 5), .3), (1.4 + .2 * math.sin(s * 5), .3)))
    BOSS.put((1.75, 1.1, 2 * H), PI - .5, 1, ((1.2 + .2 * math.sin(s * 5 + 2), .4), (1.2 + .2 * math.sin(s * 5 + 2), .4)))


FY = -1.15


def haypole():
    """床の外がわ(手前)に、3 階から下まで立っている棒。まだ床に穴は無い。"""
    show(POLEP, True)
    POLEP.location, POLEP.scale = (HX, FY, 4.3), (1.3, 1.3, .98)


@sh("b6a")
def _(u, s, d, at):
    studio((.03, .05, .09), back=8, z=-.2)
    loft(s)
    show(BALE[8], True)
    BALE[8].location = (.55, .75, 2 * H + 1.0 + .5 * ease(s / d))
    cap((1.4 - .8 * u, -8.6, 2 * H + 2.4), (.2, .9, 2 * H + 1.2), 470)


@sh("b7a")
def _(u, s, d, at):                                              # 知らせの鐘
    studio((.03, .05, .09), back=8, z=-.2)
    house(False, None)
    bales(8)
    MEN[0].put((-.35, .7, 2 * H), .3, 1, ((.5, .8), (.5, .8)), head=(0, .5))
    BOSS.put((1.75, .9, 2 * H), -.4, 1, ((.5, .8), (.5, .8)), head=(0, -.4))
    bell((.35, .2, 2 * H + 1.9), s, .95)
    cap((.8 - .4 * u, -7.6, 2 * H + 1.8), (.4, .5, 2 * H + 1.35), 440)


@sh("b7b")
def _(u, s, d, at):                                              # 棒にとびついて、下りていく
    studio((.03, .05, .09), back=8, z=-.2)
    house(False, None)
    bales(8)
    haypole()
    a, b = ease(s / .35), max(0, s - .45)
    if a < 1:
        p0, p1 = (-.35, .7), (HX, FY + .30)
        MEN[0].put((p0[0] + (p1[0] - p0[0]) * a, p0[1] + (p1[1] - p0[1]) * a, 2 * H + .5 * math.sin(PI * a)), 0, 1, ((2.1 * a, .5), (1.6 * a, .7)), ((.9 * a, 1.1 * a), (.7 * a, .9 * a)))
        z = 2 * H
    else:
        z = max(.2, 2 * H - 3.2 * b * b - .8 * b)
        MEN[0].slide((HX, FY, z))
    BOSS.put((1.95, 1.3, 2 * H), -.4, 1, ((.4, .9), (.4, .9)), head=(.3, 0))
    cap((1.6, -10.4, z + 1.9), (.4, -.2, z + .9), 540)


@sh("b8a")
def _(u, s, d, at):                                              # 階段の列を、棒の人が追いこす
    section(s, u, 4.4, -19.0)
    house(False, None)
    haypole()
    for i in range(4):
        stairman(MEN[i + 1], max(.05, 1.85 - i * .36 - s * .16), s + i * .13)
    MEN[0].slide((HX, FY, max(.2, 6.3 - 6.3 * (s / max(.8, d * .62)) ** 1.5)))


@sh("b9a")
def _(u, s, d, at):                                              # 隊長の、ひらめき
    studio(BLUE, back=6)
    c = at["ひらめきます"]
    e = ease((s - c) / .25)
    BOSS.put((0, 0, 0), .15 - .1 * u, 1.55, ((1.5 + .9 * e, 1.9 - 1.5 * e), (.1, .3)), head=(-.1 * e, 0))
    if e > .05:
        put(BEADL, (.0, -.1, 3.55), .30 * e)
        for i in range(8):
            a = PI * 2 * i / 8 + .2
            bar(yel, (.48 * math.cos(a), -.1, 3.55 + .48 * math.sin(a)), ((.48 + .26 * e) * math.cos(a), -.1, 3.55 + (.48 + .26 * e) * math.sin(a)), .035)
    cap((1.0 - .6 * u, -8.0, 2.6), (0, 0, 2.0), 430)


BEADL = reg(ball(1, glowm("idea", (1, .75, .15), 4), 4))
DISC = reg(cyl((0, 0, 0), HR - .01, .19, floorm, 48))


@sh("b9b")
def _(u, s, d, at):                                              # 床が丸くぬける
    studio(BLUE, back=8, z=-.2)
    show(SLH[0], True)
    c = at["穴を"]
    t = max(0, s - c - .25)
    show(DISC, True)
    DISC.location, DISC.rotation_euler = (HX, HY, H - .10 - 4.9 * t * t), (t * 1.2, t * .6, 0)
    BOSS.put((HX - 1.2, HY + .4, H), .7, 1, ((1.3, .3), (.3, .3)), head=(.3, 0))
    cap((2.2 - .6 * u, -8.0, H + 3.4), (HX - .3, HY, H + .3), 450)


@sh("b10a")
def _(u, s, d, at):
    section(s, u, 4.4, -18.0)
    house(True, None)
    e = ease(s / .55)
    show(POLEP, True)
    POLEP.location, POLEP.scale = (HX, HY, 4.4 + 7 * (1 - e)), (1.3, 1.3, 1)


@sh("b10b")
def _(u, s, d, at):                                              # 棒の太さ。手とくらべる
    studio(GOLD, back=6)
    show(POLEP, True)
    POLEP.location, POLEP.scale = (0, 0, 4.0), (6.5, 6.5, 1)
    g = ease((s - .15) / .5)
    arrow2((-.30, -.45, 2.9), (-.30 + .60 * g + .01, -.45, 2.9), .045, red)
    cap((1.0 - .6 * u, -5.8, 2.9), (0, 0, 2.3), 380)


@sh("b11a")
def _(u, s, d, at):                                              # よその隊が、首をかしげる
    studio(CREAM, back=6)
    for i, m in enumerate(RIV):
        w = math.sin(s * 5 + i * 1.4)
        m.put(((i - 1) * .95, .15 * abs(i - 1), 0), -.25 * (i - 1), 1.25, ((.3 + .8 * (i == 1), 1.7), (.3 + .5 * (i != 1), 1.5)), head=(0, .28 * w), tilt=(-.10 * abs(w), 0))
    cap((.9 - .8 * u, -8.6, 2.2), (0, 0, 1.25), 440)


@sh("b12a")
def _(u, s, d, at):
    street(s, 9)
    team(1.2, s + 1)
    cap((-5.4 + .8 * u, -8.2, 1.9), (-.8, 0, 1.3), 700)


def blaze(s, x=0.0, z=4.2, n=60, k=1.0):
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * (.7 + .5 * a[1])) % 1
        put(FIRE[i], (x + (a[2] - .5) * 2.6 * k * (1 - .6 * t), .4 + a[3], z + 2.6 * t * k), (.34 * k * (1 - t) ** .7,) * 3)


@sh("b12b")
def _(u, s, d, at):                                              # 火事の家に、最初の 1 台
    show(ROAD, True)
    show(SKYB, True)
    show(BURN, True)
    BURN.location = (-1.6, 2.4, 0)
    blaze(s, -1.6, 4.3)
    x = 1.9 + 6 * (1 - ease(s / .9))
    team(x + .9, s if s < .9 else None, 0, 0, .8)
    if s > .95:
        MEN[0].run((-.2 - .5 * (s - .95), -1.0, 0), -PI / 2, s)
    cap((1.6 - .8 * u, -13.6, 3.0), (-.2, 0, 2.5), 860)


@sh("b13a")
def _(u, s, d, at):                                              # 木の棒が、下から金色に
    studio(BLUE, back=6)
    e = ease((s - at["棒を"]) / .9)
    show(POLEP, e < .99)
    show(POLEB, e > .01)
    for o in (POLEP, POLEB):
        o.scale = (3.4, 3.4, 1)
    L = 8.8
    POLEB.location, POLEB.scale = (0, 0, L * e / 2), (3.45, 3.45, max(.001, e))
    POLEP.location = (0, 0, L / 2)
    if e > .1:
        for i in range(6):
            t = (SP[i, 0] + s * .9) % 1
            put(BEADS[i], ((SP[i, 1] - .5) * 1.0, -.4, .6 + 3.8 * SP[i, 2] * e), .07 * math.sin(PI * t))
    cap((1.2 - .8 * u, -7.4, 3.0), (0, 0, 2.2), 420)


BEADS = pool(6, glowm("tw", (1, .95, .7), 6), 3)


@sh("b14a")
def _(u, s, d, at):                                              # 小さな消防署が、次々にふえる
    studio(TEAL, back=9)
    for i, e in enumerate(MINIH):
        t = ease((s - .10 * i) / .25)
        show(e, t > .01)
        e.location, e.scale = ((i % 3 - 1) * 1.65 + .2 * (i // 3 % 2), 4.4 - 1.9 * (i // 3), 0), (t, t, t * (1 + .2 * math.sin(PI * t)))
    cap((1.2 - .8 * u, -11.6, 9.0), (.1, .5, .2), 620)


@sh("b15a")
def _(u, s, d, at):                                              # 6m の矢
    section(s, u, 4.4, -18.0)
    house(True, POLEB, False)
    g = ease((s - .2) / .7)
    arrow2((HX + .85, -.7, 0), (HX + .85, -.7, max(.02, 6.0 * g)), .09, yel)


@sh("b15b")
def _(u, s, d, at):                                              # 灰色の人形が、落ちる
    house(True, POLEB, False)
    c = at["落ちれば"]
    t = max(0, s - c)
    z = max(0.18, 6.0 - 4.9 * t * t)
    DUMMY.put((HX, HY + .28, z), 0, 1, ((2.6, .2), (2.6, .2)), ((.2, .3), (-.2, .3)))
    studio((.03, .05, .09), back=8, z=-.2)
    cap((2.2, -13.5, 4.6), (.5, .3, 3.9), 700)


@sh("b16a")
def _(u, s, d, at):
    house(True, POLEB, False)
    studio((.03, .05, .09), back=8, z=-.2)
    DUMMY.put((HX, HY + .28, .18), 0, 1, ((1.3, .4), (1.3, .4)), ((1.1, 1.5), (1.1, 1.5)))
    DUMMY.e.location.z = -.06
    cap((2.0 - .4 * u, -8.0 + .6 * u, 2.4), (HX - .3, HY, 1.0), 440)


@sh("b16b")
def _(u, s, d, at):                                              # 走る車とならぶ、灰色の人形
    show(ROAD, True)
    show(TOWN, True)
    show(SKYB, True)
    TOWN.location.x = (s * 9) % 15.6
    show(CARN, True)
    CARN.location = (.1, .4, 0)
    DUMMY.put((.1, -.3, 2.55), -PI / 2, 1, ((2.9, .1), (2.9, .1)), ((-.2, .2), (.1, .2)), tilt=(0, 0))
    DUMMY.e.rotation_euler = (0, -PI / 2, 0)
    DUMMY.e.location = (.9, -.3, 2.4 + .05 * math.sin(s * 9))
    cap((-2.4 + .8 * u, -10.6, 2.6), (0, 0, 1.6), 760)


@sh("b17a")
def _(u, s, d, at):                                              # 棒をしめて、ゆっくり
    studio(GOLD, back=6)
    show(POLEB, True)
    POLEB.location, POLEB.scale = (0, 0, 4.4), (1.2, 1.2, 1)
    MEN[0].slide((0, 0, 2.6 - 1.5 * ease(s / d)), .9, 1.35)
    cap((1.8 - .8 * u, -7.4, 3.4), (0, 0, 2.6), 420)


@sh("b18a")
def _(u, s, d, at):                                              # ころんだ人
    studio(RED, back=6)
    show(POLEB, True)
    POLEB.location = (.9, .5, 4.4)
    show(PAD, False)
    e = ease(s / .5)
    MEN[0].put((.1, 0, .12), .5, 1.35, ((.9, .4), (1.2, 1.4)), ((1.5, .3 + .2 * e), (1.2, 1.4)), tilt=(-.25 * e, 0), head=(.2, .1 * math.sin(s * 6)))
    MEN[0].e.location.z = -.78 * 1.35 + .30
    cap((1.8 - .8 * u, -7.2, 2.4), (.15, 0, 1.0), 400)


@sh("b18b")
def _(u, s, d, at):                                              # 足首・ひざ・背中が、順に赤く光る
    studio(RED, back=6)
    DUMMY.put((0, 0, 0), 2.35, 1.7, ((.2, .3), (.2, .3)))
    lit(hurt, 3.0 + 1.5 * math.sin(s * 9), (1, .06, .02))
    c, n = math.cos(2.35), math.sin(2.35)
    P = lambda x, y, z: (1.7 * (x * c - y * n), 1.7 * (x * n + y * c), 1.7 * z)
    for o, w, p in zip(HDOT, ("足首", "ひざ", "背中"), (P(-.12, .02, .13), P(-.12, .02, .42), P(0, .17, 1.10))):
        t = ease((s - at[w]) / .2)
        put(o, p, max(.001, 1.05 * t))
    cap((1.0 - .6 * u, -8.2, 2.4), (0, 0, 1.55), 420)


@sh("b19a")
def _(u, s, d, at):                                              # 上から、穴をのぞく
    studio((.02, .03, .05), back=8, z=-.2)
    house(True, POLEB, False, False)
    show(SHELL, True)
    e = ease(s / 1.2)
    cap((HX + .2 + 1.4 * (1 - e), HY - 5.4 + 3.4 * e, 2 * H + 2.6 + 1.2 * e), (HX, HY, 2 * H - .6 - 2 * e), 420)


@sh("b20a")
def _(u, s, d, at):
    studio(BLUE, back=8)
    show(OFF, True)
    OFF.location = (0, 0, 0)
    cap((2.4 - 1.4 * u, -12.6, 3.6), (0, 0, 2.0), 580)


@sh("b20b")
def _(u, s, d, at):                                              # 棒に、赤いばつ
    studio(BLUE, back=6)
    show(POLEB, True)
    POLEB.location, POLEB.scale = (0, 0, 4.4), (2.4, 2.4, 1)
    t = ease((s - at["危ないと"] + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -.5 - 2 * (1 - t), 2.3), (1 + .8 * (1 - t),) * 3
    cap((1.0 - .8 * u, -8.2, 2.8), (0, 0, 2.2), 430)


@sh("b21a")
def _(u, s, d, at):                                              # 平屋の消防署が、すとんと
    studio(TEAL, back=9)
    show(FLAT, True)
    FLAT.location = (0, 0, max(0, 6 - 16 * (s + .1) ** 2))
    cap((2.4 - 1.2 * u, -15.0, 4.2), (0, 0, 1.7), 680)


@sh("b21b")
def _(u, s, d, at):                                              # ドアから出て、そのまま車へ
    studio(TEAL, back=9)
    show(FLAT, True)
    FLAT.location = (0, 0, 0)
    show(TRUCK, True)
    TRUCK.location, TRUCK.scale = (-1.9, -1.5, 0), (.92,) * 3
    for i in range(3):
        x = 2.6 - 1.7 * s - .75 * i + 1.0
        if x > -.1 and x < 3.2:
            MEN[i].run((x, -2.0 - .1 * i, 0), -PI / 2, s + i * .2, 2.4, 1.05)
    cap((1.6 - .8 * u, -14.4, 3.6), (0, 0, 1.6), 660)


@sh("b22a")
def _(u, s, d, at):                                              # 棒が、すうっと消える
    studio(GOLD, back=6)
    e = ease((s - at["消えたのは"] + .2) / .6)
    show(POLEB, e < .99)
    POLEB.location, POLEB.scale = (0, 0, 4.4 + 8 * e), (2.0, 2.0, 1)
    show(PAD, True)
    PAD.location = (0, 0, .09)
    cap((1.2 - .8 * u, -8.6, 3.2), (0, 0, 2.0), 440)


@sh("b22b")
def _(u, s, d, at):                                              # 隊員たち
    PAD.location = (HX, HY, .09)
    studio(GOLD, back=6)
    for i in range(3):
        x = (i - 1) * 1.05
        if i == 1:
            MEN[1].put((x, -.2, -.0), .2, 1.3, ((.2, .3), (.9, 1.6)), ((.9, 1.3), (.1, .1)), tilt=(0, .12))
        else:
            MEN[i].put((x, .1, 0), -.3 * (i - 1), 1.3, ((.5, .5), (.5, .5)), head=(0, -.4 * (i - 1)))
    cap((1.0 - .8 * u, -8.4, 2.4), (0, 0, 1.3), 430)


@sh("b23a")
def _(u, s, d, at):                                              # 消防署の前
    show(ROAD, True)
    show(SKYB, True)
    show(TOWN, True)
    TOWN.location.x = 0
    show(FLAT, True)
    FLAT.location = (0, 2.2, 0)
    show(TRUCK, True)
    TRUCK.location, TRUCK.scale = (-1.0, .9, 0), (.9,) * 3
    cap((4.5 - 5.0 * u, -13.0, 2.4), (.4 - .6 * u, 1, 2.0), 900)


@sh("b23b")
def _(u, s, d, at):                                              # 3 階建てと平屋をならべる
    studio(BLUE, back=9)
    house(True, POLEB)
    show(FLAT, True)
    FLAT.location, FLAT.scale = (7.4, 0, 0), (.85,) * 3
    e = ease(s / 1.6)
    cap((3.4, -25 + 2 * e, 6.2), (3.4, 0, 3.6), 1300)
