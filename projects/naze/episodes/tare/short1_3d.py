"""液だれの場面。大写しの注ぎ口は x-z の面で、先のふちが原点(0, 0, 0)。お茶は左上から右下へ。流れの形は 17 段階を先に作っておき、近いものを出す。想像図。"""
kit()
SP = RNG.random((400, 6))
clay, clayd, cutm = flat("clay", (.42, .12, .05), .55), flat("clayd", (.26, .07, .03), .6), flat("cutm", (.80, .42, .26), .7)
tea, teaf = alpha("tea", (.50, .68, .10), .78, .28, .06), flat("teaf", (.55, .70, .12), .15, 0, .25)
dropm, fleck = flat("dropm", (1, .62, .03), .12, 0, .7), flat("fleck", (.95, 1, .75), .4, 0, 1.2)
cupm, cloth, stain = flat("cupm", (.82, .84, .80), .3), flat("cloth", (.90, .90, .88), .9), flat("stain", (.60, .62, .20), .7)
paper, inkm, moonm = flat("paper", (.93, .91, .84), .8), flat("inkm", (.10, .10, .12), .7), flat("moonm", (.50, .50, .52), .95)
goldm, blackb, starm = flat("goldm", (1, .62, .10), .25, .9), flat("blackb", (.02, .025, .05), 1), flat("starm", (1, 1, 1), 1, 0, 4)
earthm, landm, repel = flat("earthm", (.04, .22, .65), .5, 0, .2), flat("landm", (.14, .42, .12), .7), flat("repel", (.30, .85, 1), .15, .1, .7)
robe = flat("robe", (.12, .28, .42), .8)

# ---- 大写しの注ぎ口(断面つき) ----
LIP = reg(empty("lip"))
_top = [(-4.2, 1.02), (-3.0, .74), (-1.8, .44), (-.8, .18), (-.18, .035), (-.04, 0)]
_bot = [(0, -.05), (-.03, -.12), (-.22, -.22), (-.8, -.42), (-1.8, -.80), (-3.0, -1.28), (-4.2, -1.75)]
_pr = _top + _bot


def slab(name, P, y0, y1, m, me):
    n = len(P)
    v = [(x, y0, z) for x, z in P] + [(x, y1, z) for x, z in P]
    e = empty(name + "e")
    mesh(name, v, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], m, True).parent = e
    mesh(name + "c", [(x, y0, z) for x, z in P], [tuple(range(n))[::-1]], me, False).parent = e
    return e


slab("sl", _pr, -.55, 1.6, clay, cutm).parent = LIP
LIPR = reg(empty("lipr"))                                        # 水をはじく膜をぬった口
slab("sl2", [(x + (.02 if i > 4 else 0), z + (.025 if i < 6 else -.025)) for i, (x, z) in enumerate(_pr) if x > -2.0], -.58, 1.62, repel, repel).parent = LIPR

# ---- 流れの形 ----
KS = 17


def flow_pts(e, fall=3.2, n=60):
    """e=0 勢いよく飛び出す、1=うらへ回りこむ。"""
    A, B = [], []
    film = [(-4.2, 1.20), (-3.0, .92), (-1.8, .62), (-.8, .35), (-.25, .20)]
    for t in np.linspace(0, 1, 40):                              # 飛び出す
        x = 2.0 * t
        A.append((x + .02, .13 - .42 * x - .60 * x * x * fall / 3.2))
    for t in np.linspace(0, 1, 40):                              # 回りこむ
        if t < .22:
            a = PI / 2 - PI * 1.10 * t / .22
            B.append((-.02 + .20 * math.cos(a), -.06 + .20 * math.sin(a)))
        elif t < .52:
            w = (t - .22) / .30
            B.append((-.08 - .95 * w, -.28 - .42 * w))
        else:
            w = (t - .52) / .48
            B.append((-1.03 - .10 * math.sin(w * 2), -.70 - (fall - .5) * w * (.35 + .65 * w)))
    return film + [(a[0] * (1 - e) + b[0] * e, a[1] * (1 - e) + b[1] * e) for a, b in zip(A, B)]


FP = [flow_pts(k / (KS - 1)) for k in range(KS)]
FLOW = []
for k in range(KS):
    o = reg(tube(f"fw{k}", [(x, 0, z) for x, z in FP[k]], .135, tea, 5))
    FLOW.append(o)
BLT = pool(60, fleck, 2, False)
DROPS = pool(40, teaf, 3)
SEED = reg(ball(1, dropm, 4))
SEEDG = reg(ball(1, alpha("seedg", (1, .75, .2), .25, 1.2), 4))


def along(P, t):
    L = [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(P, P[1:])]
    d = max(0, min(1, t)) * sum(L)
    for a, b, l in zip(P, P[1:], L):
        if d <= l:
            return a[0] + (b[0] - a[0]) * d / l, a[1] + (b[1] - a[1]) * d / l
        d -= l
    return P[-1]


def stream(e, s, o=(0, 0, 0), k=1.0, sp=.9, w=2.6, n=26, r=1.0):
    """流れ。o=ふちの位置、k=大きさ。"""
    i = int(round(max(0, min(1, e)) * (KS - 1)))
    f = FLOW[i]
    show(f, True)
    f.location, f.scale = o, (k * r, k * w, k * r) if r == 1.0 else (k, k * w * r, k)
    for j in range(n):
        x, z = along(FP[i], (SP[j, 0] + s * sp * .35) % 1)
        put(BLT[j], (o[0] + k * x, o[1] - k * .36 * (.9 + .1 * SP[j, 1]), o[2] + k * (z + .10 * (SP[j, 2] - .5))), k * .030)


LO = (.35, 0, 2.45)                                              # 大写しのふちの場所


def lip(rep=False):
    show(LIP, True)
    LIP.location = LO
    if rep:
        show(LIPR, True)
        LIPR.location = LO


def seed(r, s=0.0, glowk=0.0, d=(0, 0)):
    p = (LO[0] - .10 + d[0], LO[1] - .56, LO[2] - .27 + d[1])
    put(SEED, p, (r * 1.15, r * .8, r * (.95 + .05 * math.sin(s * 8))))
    put(SEEDG, p, r * (1.7 + .15 * math.sin(s * 6)) * glowk)


# ---- 急須(注ぎ口の先が原点) ----
POT = reg(empty("pot"))
BC = (-1.95, 0, -.38)
b = lathe("pb", [(0, -.62), (.55, -.62), (.88, -.38), (.98, 0), (.90, .34), (.62, .56), (.50, .60)], clay, 72)
b.parent, b.location = POT, BC
b = lathe("pl", [(.60, .58), (.50, .66), (.20, .74), (0, .76)], clayd, 64)
b.parent, b.location = POT, BC
ball(.13, clayd, 3, POT, (BC[0], 0, BC[2] + .86))
d_ = Vector((0, 0, -.04)) - Vector((BC[0] + .72, 0, BC[2] - .02))
c_ = lathe("ps", [(.33, 0), (.24, d_.length * .45), (.15, d_.length * .85), (.135, d_.length), (.105, d_.length), (.10, d_.length * .8)], clay, 40)
c_.parent, c_.location = POT, (BC[0] + .72, 0, BC[2] - .02)
c_.rotation_mode = "QUATERNION"
c_.rotation_quaternion = d_.to_track_quat("Z", "Y")
tube("ph", [(BC[0] - .62, 0, BC[2] + .46)] + [(BC[0] - .86 - .75 * math.sin(a), 0, BC[2] + .10 + .42 * math.cos(a)) for a in np.linspace(.15, PI - .15, 14)] + [(BC[0] - .80, 0, BC[2] - .30)], .095, clayd, 5).parent = POT
CUP = reg(empty("cup"))
lathe("cu", [(0, 0), (.38, 0), (.46, .08), (.52, .80), (.47, .80), (.42, .12), (0, .10)], cupm, 56).parent = CUP
TEAS = reg(cyl((0, 0, 0), .46, .02, teaf, 48))
TBL = reg(box((0, 0, -.05), (6.4, 4.4, .10), cloth, .03))
STN = [reg(cyl((0, 0, .004), 1, .008, stain, 32)) for _ in range(6)]


def pot(tip, tilt):
    show(POT, True)
    POT.location, POT.rotation_euler = tip, (0, tilt, 0)


def cup(p, lev):
    show(CUP, True)
    CUP.location = p
    show(TEAS, lev > .02)
    TEAS.location, TEAS.scale = (p[0], p[1], p[2] + .10 + .60 * lev), (.90 + .12 * lev, .90 + .12 * lev, 1)


def stains(k):
    for i, o in enumerate(STN):
        t = ease(k * 6 - i)
        show(o, t > .02)
        o.location = (-.55 - .28 * (i % 3) + .1 * SP[i, 0], -.25 + .30 * (i // 3) + .2 * SP[i, 1], .061 + .001 * i)
        o.scale = ((.16 + .13 * SP[i, 2]) * t, (.14 + .12 * SP[i, 3]) * t, 1)


# ---- 月・論文・賞 ----
MOON = reg(empty("moon"))
v, f = grid(60, 40, lambda i, j: (-9 + 18 * i / 59, -16 + 30 * j / 39, .16 * fb(i * .23, j * .23, 0, 3)))
mesh("mo", v, f, moonm).parent = MOON
for i in range(16):
    r = .25 + .6 * SP[i, 2]
    x, y = -6 + 12 * SP[i, 0], 1.6 + 7 * SP[i, 1]
    lathe("cr", [(r * .75, -.10), (r, .14), (r * 1.25, .0)], moonm, 28).parent = MOON
    MOON.children[-1].location = (x, y, .06)
STAR = [reg(ball(.05 + .05 * SP[i, 3], starm, 1)) for i in range(46)]
NIGHT = reg(mesh("night", [(-120, 40, -60), (120, 40, -60), (120, 40, 120), (-120, 40, 120)], [(0, 1, 2, 3)], blackb, False))
ERT = reg(empty("ert"))
ball(1.5, earthm, 5, ERT)
for i in range(7):
    a, b_ = SP[i, 0] * 6.28, (SP[i, 1] - .5) * 2.2
    ball(.55 + .35 * SP[i, 2], landm, 3, ERT, (1.12 * math.cos(a) * math.cos(b_), 1.12 * math.sin(a) * math.cos(b_), 1.12 * math.sin(b_)))
PAP = reg(empty("pap"))
box((0, 0, 0), (2.1, .06, 2.9), paper, .02).parent = PAP
box((0, -.04, 1.10), (1.3, .02, .14), inkm, 0).parent = PAP
for i in range(11):
    if i < 5 or i > 7:
        box((-.0 - (.12 if i % 4 == 3 else 0), -.04, .80 - .19 * i), (1.6 - (.24 if i % 4 == 3 else 0), .02, .045), inkm, 0).parent = PAP
tube("pt", [(-.35 + .06 * math.cos(a) * 5, -.05, -.32 + .22 * math.sin(a)) for a in np.linspace(0, 2 * PI, 30)], .02, clay, 2).parent = PAP
tube("pt2", [(-.08, -.05, -.36), (.25, -.05, -.14), (.42, -.05, -.18), (.46, -.05, -.50)], .02, clay, 2).parent = PAP
TRO = reg(empty("tro"))                                          # 急須の形のトロフィー
cyl((0, 0, .18), .62, .36, inkm, 48, None, TRO)
cyl((0, 0, .62), .12, .56, goldm, 28, None, TRO)
b = lathe("tb", [(0, 0), (.42, .02), (.66, .30), (.62, .62), (.38, .80), (.10, .88), (.10, .98), (0, 1.0)], goldm, 56)
b.parent, b.location = TRO, (0, 0, .86)
tube("ts", [(.55, 0, 1.12), (.82, 0, 1.30), (1.02, 0, 1.62)], .10, goldm, 4).parent = TRO
tube("th", [(-.58, 0, 1.52), (-.98, 0, 1.46), (-1.0, 0, 1.14), (-.60, 0, 1.05)], .065, goldm, 4).parent = TRO
SPK = pool(30, flat("spk", (1, .85, .3), .4, 0, 4), 2, False)
YRS = [reg(box((0, 0, 0), (.30, .10, .30), flat("yrm", (1, .66, .12), .5, 0, .5), .03)) for _ in range(65)]
KID = Man(flat("kid", (.80, .20, .15), .8), flat("kidh", (.95, .75, .15), .6), False)
OLD = Man(robe, flat("oldh", (.60, .60, .60), .9), False)
DESK = reg(empty("desk"))
box((0, -.5, 1.05), (2.9, 1.3, .10), cupm, .02).parent = DESK
for x in (-1.35, 1.35):
    for y in (-1.05, .05):
        box((x, y, .5), (.10, .10, 1.0), clayd, .01).parent = DESK
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.6, .15, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
WGT = reg(empty("wgt"))                                          # 重りの形
lathe("wg", [(0, 0), (.62, 0), (.66, .06), (.46, .86), (.20, .94), (0, .94)], inkm, 48).parent = WGT
tube("wr", [(.18 * math.cos(a), 0, 1.06 + .18 * math.sin(a)) for a in np.linspace(0, 2 * PI, 24)], .05, inkm, 4).parent = WGT


def before(k, s):
    TBL.location, TBL.scale, PAP.scale, POT.scale = (0, 0, .008), (1, 1, 1), (1, 1, 1), (1, 1, 1)
    for o in FALL:
        o.scale = (1, 1, 1)


def cap(p, q, pw=430, lens=34):
    look(p, q, lens, pw)


def serve(s, e, lev, tilt=.62, k=.34, tip=(.15, 0, 2.35), st=0.0):
    """食卓で注ぐ。e=垂れぐあい。"""
    show(TBL, True)
    pot(tip, tilt)
    cup((.62, 0, 0), lev)
    stains(st)


# 急須の先から落ちる流れ(全体の絵用)。ふちの向きに合わせて別に作る
FALL = []
for k in range(9):
    e = k / 8
    P = []
    for t in np.linspace(0, 1, 40):
        xa, za = .55 * t ** .8 if t else 0, .03 - .12 * t - 1.55 * t * t
        if t < .2:
            xb, zb = .02 - .16 * t / .2, -.02 - .16 * t / .2
        else:
            w = (t - .2) / .8
            xb, zb = -.14 - .42 * min(1, w * 1.7), -.18 - .10 * min(1, w * 1.7) - 3.3 * max(0, w - .30) ** 1.4
        P.append((xa * (1 - e) + xb * e, 0, za * (1 - e) + zb * e))
    FALL.append(reg(tube(f"fl{k}", P, .055, teaf, 4)))


def fall(e, tip=(.15, 0, 2.35), r=1.0):
    o = FALL[int(round(max(0, min(1, e)) * 8))]
    show(o, r > .02)
    o.location = tip


# ================ 場面 ================
@sh("t1a")
def _(u, s, d, at):                                              # 食卓。はじめはきれいに、終わりに垂れる
    studio(TEAL, back=6)
    c = at["なぜか"]
    e = ease((s - c + .25) / .5)
    serve(s, e, .25 + .55 * ease(s / d), st=max(0, (s - c - .1) / (d - c)))
    fall(e)
    cap((.8 - .5 * u, -9.0 + .9 * e, 3.4), (-.45 + .1 * e, 0, 1.55), 450)


@sh("t2a")
def _(u, s, d, at):                                              # 重さのせい?
    studio(GOLD, back=6)
    serve(s, 1, .7, st=.6)
    fall(1)
    t = ease((s - .15) / .35)
    show(WGT, True)
    WGT.location = (.75, -.9, 3.9 - .9 * t)
    arrow((1.55, -.9, 4.2), (1.55, -.9, 4.2 - 1.2 * t), .10, red)
    cap((.7 - .4 * u, -10.0, 3.0), (-.45, 0, 1.95), 470)


@sh("t2b")
def _(u, s, d, at):                                              # 月の上でも、垂れる
    show(NIGHT, True)
    show(MOON, True)
    show(ERT, True)
    ERT.location, ERT.rotation_euler = (2.3, 15, 7.2), (0, .3, s * .15)
    for i, o in enumerate(STAR):
        show(o, True)
        o.location = (-9 + 18 * SP[i, 0], 30, 2.5 + 16 * SP[i, 1])
    pot((.15, 0, 2.35), .62)
    cup((.62, 0, .10), .7)
    fall(1)
    cap((-.9 + .5 * u, -10.0, 2.5), (-.45, 0, 2.05), 520)


@sh("t3a")
def _(u, s, d, at):                                              # 口の裏へ寄る。だいだいのしずく
    studio(RED, back=6)
    lip()
    stream(1, s, LO)
    t = ease((s - at["1つぶの"] + .15) / .3)
    seed(.24 * t, s, t)
    e = ease(s / d)
    cap((-1.0 + .8 * e, -9.6 + 2.6 * e, .9 + .5 * e), (.0, 0, 2.3 - .05 * e), 430)


@sh("t4a")
def _(u, s, d, at):                                              # 断面
    studio(BLUE, back=6)
    lip()
    cap((2.4 - 2.0 * ease(s / .8), -7.6, 3.6), (-.5, 0, 2.35), 420)


@sh("t4b")
def _(u, s, d, at):                                              # ふちの下のしずく
    studio(BLUE, back=6)
    lip()
    stream(0, s, LO)
    c = at["いつも"]
    seed(.13 + .015 * math.sin(s * 5), s, .8)
    t = ease((s - .3) / .35)
    arrow((-.55, -1.1, .85), (-.55 + .62 * t, -1.1, .85 + .95 * t), .075, yel)
    e = ease(s / d)
    cap((.5 - .3 * u, -7.0 + .9 * e, 1.9), (.0, 0, 2.15), 410)


@sh("t5a")
def _(u, s, d, at):                                              # 勢いよく。飛び出す
    studio(TEAL, back=6)
    lip()
    stream(0, s, LO, sp=2.4)
    seed(.12, s, .5)
    t = ease((s - at["まっすぐ"] + .1) / .35)
    if t > .05:
        arrow((-.9, -1.0, 3.75), (-.9 + 1.8 * t, -1.0, 3.75 - .55 * t), .085, yel)
    cap((.7 - .4 * u, -8.2, 2.8), (.15, 0, 2.1), 430)


@sh("t6a")
def _(u, s, d, at):                                              # 遅くなる。しずくがふくらむ
    studio(RED, back=6)
    lip()
    e = ease(s / d)
    stream(.22 * e, s, LO, sp=1.6 - 1.3 * e)
    seed(.12 + .11 * e, s, .5 + .5 * e)
    cap((.5 - .3 * u, -7.6 + .5 * e, 2.2), (.1, 0, 2.15), 420)


@sh("t6b")
def _(u, s, d, at):                                              # つかまえて、裏へ
    studio(RED, back=6)
    lip()
    c = at["つかまえて"]
    e = ease((s - c + .1) / .55)
    stream(.22 + .78 * e, s, LO, sp=.5)
    seed(.23 + .04 * math.sin(s * 9), s, 1)
    if e > .5:
        t = ease((e - .5) * 2)
        arrow((.75, -1.1, 1.75), (.75 - 1.25 * t, -1.1, 1.75 - .50 * t), .075, yel)
    cap((.3 - .3 * u, -7.6, 1.9), (-.05, 0, 2.05), 420)


@sh("t7a")
def _(u, s, d, at):                                              # 論文
    studio(GOLD, back=6)
    show(PAP, True)
    PAP.location, PAP.rotation_euler = (0, 0, 2.05), (-.08, 0, -.45 + .7 * ease(s / d))
    cap((.4 - .4 * u, -8.2, 2.5), (0, 0, 2.05), 420)


@sh("t8a")
def _(u, s, d, at):                                              # 机で計算する人
    studio(BLUE, back=6)
    show(DESK, True)
    OLD.put((0, .45, .0), 0, 1.60, ((1.0 + .12 * math.sin(s * 11), .9), (1.0, .9)), tilt=(.18, 0), head=(.30, 0))
    show(PAP, True)
    PAP.location, PAP.rotation_euler, PAP.scale = (0, -.62, 1.14), (-PI / 2, 0, 0), (.40, .5, .40)
    cap((.6 - .4 * u, -8.4, 3.6), (0, 0, 1.55), 430)


@sh("t8b")
def _(u, s, d, at):                                              # 急須の形のトロフィー
    studio(BLUE, back=6)
    show(TRO, True)
    TRO.location, TRO.rotation_euler = (0, 0, .75), (0, 0, .9 * math.sin(s * 1.4) * .4)
    for i in range(30):
        t = max(0, s - .02 * i)
        a = SP[i, 0] * 6.28
        put(SPK[i], (1.9 * SP[i, 1] * math.cos(a) * min(1, 2 * t), -.4 + .8 * SP[i, 2], 2.0 + 1.9 * math.sin(a) * min(1, 2 * t) * SP[i, 1] - .5 * t * t), .045 * (1 - .5 * min(1, t)))
    cap((.5 - .4 * u, -7.8, 2.5), (0, 0, 1.75), 430)


@sh("t9a")
def _(u, s, d, at):                                              # 高速カメラの前で、流れの速さを変える
    studio(TEAL, back=6)
    lip()
    stream(.5 + .5 * math.sin(s * 3.2), s, LO, sp=1)
    seed(.17, s, .8)
    show(CAMB, True)
    CAMB.location = (1.15, -2.6, .55)
    cap((-1.6 + .5 * u, -9.6, 3.2), (.05, 0, 2.0), 450)


CAMB = reg(empty("camb"))
box((0, 0, 0), (.75, 1.0, .62), inkm, .05).parent = CAMB
o = cyl((0, .66, 0), .24, .40, goldm, 36, None, CAMB)
o.rotation_euler = (PI / 2, 0, 0)
cyl((0, 0, -.55), .05, .6, inkm, 16, None, CAMB)


@sh("t9b")
def _(u, s, d, at):                                              # 子どもと、65 年と、お年寄り
    studio(TEAL, back=6)
    n = int(65 * ease(s / (at["65年"] + .3)))
    for i in range(65):
        show(YRS[i], i < n)
        YRS[i].location = (-1.80 + .30 * (i % 13), .3, 3.75 - .34 * (i // 13))
        YRS[i].scale = (.82, 1, .82)
    KID.put((-1.05, -.2, 0), .35, .78, ((.1, .2), (2.6 + .2 * math.sin(s * 8), .3)))
    if s > at["65年"] - .5:
        OLD.put((1.0, -.2, 0), -.35, 1.20, ((.1, .2), (.8, .8)), tilt=(.14, 0))
    cap((.4 - .4 * u, -9.6, 2.8), (0, 0, 1.95), 460)


@sh("t10a")
def _(u, s, d, at):                                              # 水をはじく膜
    studio(GOLD, back=6)
    lip(ease(s / .3) > .5)
    for i in range(12):
        a = SP[i]
        x = -1.7 + 1.55 * ((a[0] + s * .5) % 1)
        z = np.interp(x, [p[0] for p in _top], [p[1] for p in _top])
        r = .09 + .06 * a[1]
        put(DROPS[i], (LO[0] + x, -.42 + 1.4 * a[2], LO[2] + float(z) + r + .02), r)
    cap((.9 - .4 * u, -7.8, 3.8), (-.35, 0, 2.35), 420)


@sh("t10b")
def _(u, s, d, at):                                              # ゆっくりでも、離れる
    studio(GOLD, back=6)
    lip(True)
    stream(.10, s, LO, sp=.6)
    t = max(0, s - .25)
    seed(.17 if t < .3 else 0, s, 0, (.15 * t, -3.2 * t * t))
    if t >= .3:
        put(SEED, (LO[0] - .10 + .15 * t, -.56, LO[2] - .27 - 3.2 * t * t), .13)
    cap((.5 - .4 * u, -7.6, 2.4), (.1, 0, 2.1), 420)


@sh("t11a")
def _(u, s, d, at):                                              # 最後まで勢いよく
    studio(TEAL, back=6)
    serve(s, 0, .30 + .55 * ease(s / d), .72)
    fall(0)
    t = ease((s - at["いきおいを"] + .1) / .3)
    if t > .05:
        arrow((1.75, -.6, 3.3), (1.75, -.6, 3.3 - 1.5 * t), .10, yel)
    cap((.8 - .5 * u, -9.0, 3.2), (-.30, 0, 1.6), 450)


@sh("t12a")
def _(u, s, d, at):                                              # がっかりする人の肩をたたくように、ばつが消える
    studio(BLUE, back=6)
    OLD.put((-1.25, .3, 0), .55, 1.45, ((.5, .9), (.5, .9)), head=(.25 - .35 * ease((s - at["ありません"]) / .3), .1))
    pot((1.05, -.5, 1.75), .55)
    POT.scale = (.62, .62, .62)
    show(TBL, True)
    TBL.location, TBL.scale = (.9, -.5, .35), (.36, .42, 1)
    cup((1.35, -.5, .38), .8)
    fall(1, (1.05, -.5, 1.75))
    FALL[8].scale = (.62, .62, .62)
    cap((.6 - .4 * u, -9.4, 3.0), (.0, 0, 1.55), 450)


@sh("t12b")
def _(u, s, d, at):                                              # しずくの大写し
    studio(RED, back=6)
    lip()
    stream(1, s, LO, sp=.5)
    e = ease(s / d)
    seed(.25 + .02 * math.sin(s * 7), s, 1)
    cap((.2 - .3 * u, -7.0 + 1.8 * e, 1.5 + .1 * e), (.1 + .1 * e, 0, 2.2), 400)


@sh("t13a")
def _(u, s, d, at):                                              # 下からのぞく
    studio(TEAL, back=6)
    pot((.45, 0, 2.25), .10 + .1 * math.sin(s))
    e = ease((s - .3) / .9)
    put(SEED, (.42, -.02, 2.25 - .17), (.055, .055, .06))
    put(SEEDG, (.42, -.02, 2.25 - .17), .10 * (1 + .2 * math.sin(s * 6)))
    if s > d * .55:
        t = ease((s - d * .55) / .5)
        put(SEED, (.42, -.02, 2.25 - .17 - 2.0 * t * t), (.055, .055, .07))
    cap((1.3 - .4 * u, -7.2 + 2.2 * e, 2.9 - 1.7 * e), (-.15 + .3 * e, 0, 1.95 + .15 * e), 410)
