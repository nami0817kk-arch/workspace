"""新幹線のトイレの場面。中身は紙の玉と水だけで見せる。便器と管は手前を切るか、すきとおらせる。形は想像図。"""
kit()
SP = RNG.random((500, 6))
porc, steelm, dark = flat("porc", (.88, .90, .91), .14), flat("steelm", (.62, .65, .68), .25, .9), flat("dark", (.05, .055, .06), .6)
pipem, tankm, tankb = alpha("pipem", (.80, .92, 1), .18, .12, .06), alpha("tankm", (.80, .92, 1), .20, .12, .06), alpha("tankb", (.90, .92, .85), .24, .12, .08)
wat, bluew, dirtyw = flat("wat", (.03, .34, .70), .08, 0, .25), flat("bluew", (.01, .12, .75), .08, 0, .45), flat("dirtyw", (.20, .20, .06), .3, 0, .05)
paper, airm, wallm = flat("paper", (.93, .93, .90), .9), alpha("airm", (.75, .93, 1), .70, 1.0), flat("wallm", (.70, .72, .70), .5)
btn, bodyw, bodyb, winm = glowm("btn", (.05, .45, 1), .6), flat("bodyw", (.88, .90, .92), .22), flat("bodyb", (.02, .14, .50), .25), flat("winm", (.03, .04, .06), .1)
woodc, sleep, gravel, stl = flat("woodc", (.30, .10, .05), .6), flat("sleep", (.38, .33, .27), .85), flat("gravel", (.34, .31, .28), .95), flat("stl", (.45, .47, .50), .35, .8)
stink, skyc, grassm = soft("stink", (.42, .60, .06), .42, .8), flat("skyc", (.45, .66, .90), 1, 0, .6), flat("grassm", (.18, .36, .10), .95)
glassc, bathm, boardm = alpha("glassc", (.85, .95, 1), .25, .2, .05), flat("bathm", (.80, .86, .88), .2), flat("boardm", (.92, .91, .86), .6)
lakem = flat("lakem", (.03, .30, .62), .1)


# ---- 便器。原点は底の穴。前半分を切った形(cut)と、まるごと ----
_bw = [(.16, 0), (.20, .12), (.42, .40), (.66, .80), (.74, 1.15), (.90, 1.18), (.92, 1.28), (.86, 1.32), (.66, 1.30), (.60, 1.12), (.52, .82), (.30, .46), (.12, .20), (.10, 0)]


seatm = flat("seatm", (.70, .74, .78), .35)


def bowl(half):
    e = reg(empty("bowl"))
    o = lathe("bo", _bw, porc, 72, 0, PI if half else 2 * PI)
    o.parent, o.scale = e, (1, 1.18, 1)
    b = lathe("bs", [(.0, -.62), (.50, -.62), (.52, -.55), (.34, -.10), (.44, .30)], porc, 64, 0, PI if half else 2 * PI)
    b.parent, b.scale = e, (1, 1.18, 1)
    # 座面の輪と、うしろに立てたふた・箱
    r = lathe("seat", [(.62, 1.33), (.92, 1.33), (.95, 1.37), (.92, 1.42), (.62, 1.42), (.62, 1.33)], seatm, 64, 0, PI if half else 2 * PI)
    r.parent, r.scale = e, (1, 1.18, 1)
    f = cyl((0, 0, 0), .90, .08, seatm, 56, None, e)
    f.location, f.rotation_euler, f.scale = (0, 1.20, 2.28), (PI / 2 - .16, 0, 0), (1, 1.12, 1)
    k = box((0, 1.62, 1.75), (1.9, .55, 1.5), porc, .08)
    k.parent = e
    return e


BC, BF = bowl(True), bowl(False)
LID = reg(empty("lid"))
lathe("ld", [(0, 0), (.86, 0), (.90, .04), (.86, .08), (0, .08)], porc, 64).parent = LID
LID.children[0].scale = (1, 1.18, 1)
BWAT = reg(lathe("bwat", [(0, .16), (.12, .20), (.30, .46), (.36, .55), (0, .55)], wat, 56, 0, PI))
PAPER = pool(26, paper, 2, True)
AIRP = pool(170, airm, 2, False)

# ---- 管の道とタンク ----
BP = (-1.45, 0, 2.55)                                            # 便器の底
T1, T2 = (.30, 0, 1.45), (2.10, 0, 1.30)                         # 小さいタンク・大きいタンクの中心
PA = [(-1.45, 0, 2.55), (-1.45, 0, 1.85), (-1.40, 0, 1.62), (-1.25, 0, 1.50), (-1.0, 0, 1.45), (-.30, 0, 1.45)]
PB = [(.90, 0, 1.45), (1.05, 0, 1.45), (1.25, 0, 1.45)]
PIPE = reg(empty("pipe"))
for P in (PA, PB):
    o = tube("pp", P, .17, pipem, 5)
    o.data.use_fill_caps = False
    o.parent = PIPE
for p, d in ((PA[0], "z"), (PA[-1], "x"), (PB[0], "x"), (PB[-1], "x")):
    r = lathe("rg", [(.16, -.05), (.24, -.05), (.24, .05), (.16, .05)], steelm, 32)
    r.parent, r.location = PIPE, p
    if d == "x":
        r.rotation_euler = (0, PI / 2, 0)
TK1 = reg(empty("tk1"))
o = ball(1, tankm, 5, TK1, (0, 0, 0), (.62, .55, .55))
TK2 = reg(empty("tk2"))
lathe("t2", [(0, -.95), (.70, -.95), (.82, -.85), (.82, .85), (.70, .95), (0, .95)], tankb, 64).parent = TK2
TW = reg(cyl((0, 0, 0), .76, 1, dirtyw, 56))
GAUGE = reg(empty("gauge"))                                      # 小さいタンクの圧力計
lathe("gg", [(0, 0), (.34, 0), (.38, .03), (.38, .10), (.33, .10), (.33, .05), (0, .05)], white, 48).parent = GAUGE
ND = empty("nd", GAUGE, (0, 0, .07))
box((.13, 0, 0), (.28, .045, .02), red, 0).parent = ND
cyl((0, 0, -.18), .05, .34, steelm, 14, None, GAUGE)
GAUGE.rotation_euler = (PI / 2, 0, 0)
BUTTON = reg(empty("button"))
plate("bp", 1.5, 1.5, .10, .18, steelm).parent = BUTTON
BTN = cyl((0, 0, .10), .48, .16, btn, 48, None, BUTTON)
BUTTON.rotation_euler = (PI / 2, 0, 0)
FING = reg(empty("fing"))
tube("fg", [(0, 0, 0), (.35, -.8, -.25), (1.3, -2.0, -1.0), (3.6, -4.0, -3.4)], .22, flat("skinf", (.85, .56, .38), .6), 6).parent = FING


def along(P, t):
    """折れ線 P の、長さで測った t(0〜1)の点。"""
    V = [Vector(p) for p in P]
    L = [(b - a).length for a, b in zip(V, V[1:])]
    d = max(0, min(1, t)) * sum(L)
    for a, b, l in zip(V, V[1:], L):
        if d <= l:
            return a.lerp(b, d / l)
        d -= l
    return V[-1]


def unit(s, vac=0.0, big=.30, seat=True, tank2=True):
    """便器・管・タンク 2 つ。vac=小さいタンクの空気のぬけ具合(0〜1)。big=大きいタンクの水の高さ。"""
    show(BC, True)
    BC.location = BP
    show(PIPE, True)
    show(TK1, True)
    TK1.location = T1
    show(GAUGE, True)
    GAUGE.location = (T1[0], -.10, T1[2] + .95)
    ND.rotation_euler = (0, 0, math.radians(210 - 200 * (1 - vac)))
    if tank2:
        show(TK2, True)
        TK2.location = T2
        if big > .02:
            show(TW, True)
            h = 1.76 * big
            TW.location, TW.scale = (T2[0], 0, T2[2] - .88 + h / 2), (1, 1, h)


def papers(fn, n=12, r=.10):
    for i in range(n):
        p, k = fn(i)
        put(PAPER[i], p, r * k * (.8 + .5 * SP[i, 0]))


def rest(i):
    """便器の中にある紙。"""
    a = SP[i]
    return (BP[0] + .30 * (a[1] - .5), .10 + .25 * a[2], BP[2] + .42 + .22 * a[3]), 1


def suck(s, g, n=170, r=.035):
    """部屋の空気が、便器から管を通って小さいタンクへ走る。g=勢い。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * (.9 + .5 * a[1])) % 1
        if t < .42:                                              # まわりから便器の口へ
            u = t / .42
            an = 2 * PI * a[2]
            R = 1.9 * (1 - u) ** 1.2 + .18
            p = Vector((BP[0] + R * math.cos(an), .15 + .6 * R * math.sin(an) * .6, BP[2] + .25 + 2.6 * (1 - u) * (.35 + .65 * a[3])))
            sc = (r, r, r * 3.0)
        elif t < .86:
            p = along(PA, (t - .42) / .44) + Vector((0, 0, .16 * (a[4] - .5)))
            sc = (r * 3.5, r, r)
        else:
            u = (t - .86) / .14
            p = Vector((T1[0] - .5 + .9 * u, 0, T1[2] + .5 * (a[4] - .5)))
            sc = (r, r, r)
        put(AIRP[i], tuple(p), tuple(c * g for c in sc) if g > .02 else 0)


# ---- 列車・線路・飛行機 ----
SHN = reg(empty("shn"))
box((4.2, 0, 1.6), (9, 2.9, 2.6), bodyw, .4).parent = SHN
ball(1, bodyw, 5, SHN, (-.4, 0, 1.55), (3.0, 1.43, 1.30))
ball(1, winm, 4, SHN, (-1.0, 0, 2.18), (.8, .72, .42))
box((4.2, -1.46, 1.35), (9, .03, .36), bodyb, 0).parent = SHN
for i in range(9):
    box((.5 + .9 * i, -1.46, 2.02), (.5, .03, .42), winm, 0).parent = SHN
RL = reg(empty("rl"))
for q in (-1, 1):
    box((0, q * .75, -.10), (120, .13, .20), stl, 0).parent = RL
prisms("sl", [((x, -1.3, -.28), (x, 1.3, -.28), .14) for x in np.arange(-60, 60, .9)], sleep).parent = RL
GRV = reg(box((0, 0, -.52), (200, 200, .3), gravel, 0))
SKYW = reg(mesh("skyw", [(-300, 60, -60), (300, 60, -60), (300, 60, 200), (-300, 60, 200)], [(0, 1, 2, 3)], skyc, False))
HILLS = reg(mesh("hills", *grid(120, 2, lambda i, j: (-60 + i, 40, -10 if j == 0 else 3 + 2.0 * math.sin(i * .19) + 1.2 * math.sin(i * .47 + 1))), flat("hillm", (.10, .27, .12), 1), False))
OLD = reg(empty("old"))                                          # 昔の木の客車
box((0, 0, 2.05), (8.4, 2.5, 2.1), woodc, .06).parent = OLD
box((0, 0, 3.25), (8.8, 2.7, .30), dark, .10).parent = OLD
box((0, 0, .85), (8.2, 2.0, .22), dark, .03).parent = OLD
for i in range(7):
    box((-3.45 + 1.15 * i, -1.26, 2.35), (.70, .04, .85), winm, .02).parent = OLD
OWH = []
for x in (-3.1, -2.0, 2.0, 3.1):
    h = empty("ow", OLD, (x, 0, .42))
    for y in (-.75, .75):
        c = cyl((0, y, 0), .42, .16, stl, 32, None, h)
        c.rotation_euler = (PI / 2, 0, 0)
        for k in range(4):
            a = PI / 2 * k
            b = cyl((.24 * math.cos(a), y * 1.12, .24 * math.sin(a)), .06, .03, dark, 12, None, h)
            b.rotation_euler = (PI / 2, 0, 0)
    OWH.append(h)
box((.55, -.4, .72), (.42, .42, .30), dark, .02).parent = OLD    # 床の下へ開いた口
PLAT2 = reg(box((0, -3.9, .30), (60, 3.0, .90), flat("platm2", (.55, .52, .47), .9), .02))
PLAT = reg(empty("plat"))
box((0, 3.4, .45), (60, 3.2, 1.0), flat("platm", (.55, .52, .47), .9), .02).parent = PLAT
prisms("pr", [((x, 3.6, .9), (x, 3.6, 4.8), .10) for x in np.arange(-18, 19, 6)] + [((-24, 3.6, 4.8), (24, 3.6, 4.8), .12)], woodc).parent = PLAT
box((0, 3.4, 5.0), (50, 3.6, .16), dark, 0).parent = PLAT
FOLK = [Man(flat(f"ck{i}", ((.25, .10, .08), (.08, .14, .22), (.20, .20, .12))[i], .8), flat(f"hk{i}", ((.06, .05, .04), (.10, .08, .06), (.05, .06, .09))[i], .7), False) for i in range(3)]
SIGN = reg(empty("sign"))                                        # 便器の絵に、ばつ
plate("sg", 2.6, 3.0, .10, .16, boardm).parent = SIGN
for o_ in [cyl((0, -.28, .10), .58, .06, bodyb, 48, None, SIGN), cyl((0, -.28, .13), .38, .06, boardm, 48, None, SIGN), box((0, .62, .10), (1.0, .55, .06), bodyb, .04), box((0, -1.02, .10), (.50, .34, .06), bodyb, .04)]:
    o_.parent = SIGN
SIGN.rotation_euler = (PI / 2, 0, 0)
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.9, .16, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
PLANE = reg(empty("plane"))                                      # 旅客機(どの型でもない)。頭は -x
tube("pf", [(-2.6, 0, 0), (2.2, 0, 0), (3.3, 0, .22)], .42, bodyw, 8).parent = PLANE
ball(1, bodyw, 5, PLANE, (-2.6, 0, 0), (.75, .42, .42))
ball(1, bodyw, 4, PLANE, (3.25, 0, .22), (.6, .30, .28))
for q in (-1, 1):
    v = [(-.6, q * .3, -.12), (.7, q * .3, -.12), (1.7, q * 3.3, .20), (1.2, q * 3.3, .20), (-.6, q * .3, -.22), (.7, q * .3, -.22), (1.7, q * 3.3, .15), (1.2, q * 3.3, .15)]
    mesh("wg", v, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (2, 6, 7, 3)], steelm, False).parent = PLANE
    v = [(2.9, q * .15, .35), (3.5, q * .15, .35), (3.9, q * 1.2, .45), (3.6, q * 1.2, .45)]
    mesh("tw", v, [(0, 1, 2, 3)], steelm, False).parent = PLANE
    c = cyl((.05, q * 1.35, -.32), .22, .85, bodyb, 28, None, PLANE)
    c.rotation_euler = (0, PI / 2, 0)
mesh("fn", [(2.7, 0, .5), (3.6, 0, .5), (3.95, 0, 1.7), (3.55, 0, 1.7)], [(0, 1, 2, 3)], bodyb, False).parent = PLANE
for i in range(13):
    box((-2.0 + .33 * i, -.415, .10), (.13, .03, .15), winm, 0).parent = PLANE
CLOUD = pool(24, flat("cloudm", (.95, .96, .98), 1, 0, .4), 3, False)
TUBEL = reg(tube("tubel", [(-9, 0, 2.2), (9, 0, 2.2)], .55, pipem, 7))
TUBEL.data.use_fill_caps = False
BATH = []
for i in range(6):
    e = reg(empty("bath"))
    o = lathe("bt", [(0, 0), (.62, 0), (.74, .08), (.82, .70), (.90, .72), (.90, .78), (.76, .78), (.68, .14), (0, .10)], bathm, 48)
    o.parent, o.scale = e, (1.35, .85, 1)
    w = cyl((0, 0, .62), .77, .04, wat, 48, None, e)
    w.scale = (1.35, .85, 1)
    BATH.append(e)
PINS = []
for m in (red, blu):
    e = reg(empty("pin"))
    cyl((0, 0, .55), .02, 1.1, m, 24, .24, e)
    ball(.34, m, 4, e, (0, 0, 1.25))
    PINS.append(e)
_wy = lambda t: (-2.2 + 4.4 * t, .9 * math.sin(t * PI), .04)
ROUTE = reg(tube("route", [_wy(t) for t in np.linspace(0, 1, 40)], .06, white, 3))
TOY = reg(empty("toy"))
box((0, 0, .26), (1.3, .42, .44), bodyw, .12).parent = TOY
box((0, -.215, .30), (1.1, .02, .12), winm, 0).parent = TOY
GLASS = reg(empty("glass"))
lathe("gl", [(0, 0), (.62, 0), (.78, 1.9), (.72, 1.9), (.57, .08), (0, .08)], glassc, 56).parent = GLASS
GW = reg(lathe("gw", [(0, 0), (.57, 0), (.70, 1.55), (0, 1.55)], wat, 56))
TWB = reg(cyl((0, 0, 0), .76, 1, bluew, 56))
LOOP = reg(tube("loop", [(0, 0, 0)] * 90, .13, bluew, 4))
SMELL = pool(50, stink, 3, False)
HOSE = reg(tube("hose", [(2.9, 0, 1.0), (3.6, -.2, .5), (4.6, -.4, .35), (6.2, -.4, .4)], .14, dark, 4))
STREAM = reg(cyl((0, 0, 0), .05, 1, wat, 16))


def before(k, s):
    lit(btn, .6, (.05, .45, 1))
    BTN.location.z = .10
    for m in (TK2, TW):
        m.scale = (1, 1, 1)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def track(s=0.0, v=0.0, hills=True):
    for o in (RL, GRV, SKYW) + ((HILLS,) if hills else ()):
        show(o, True)
    RL.location.x = (s * v) % .9
    HILLS.location.x = s * v * .05


def cross(p, t, k=1.0):
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (p[0], p[1] - 2 * (1 - t), p[2]), (k * (1 + .8 * (1 - t)),) * 3


# ================ 場面 ================
@sh("q1a")
def _(u, s, d, at):                                              # 走る新幹線
    track(s, 40)
    SHN.location = (0, 0, .015 * math.sin(s * 40))
    show(SHN, True)
    cap((-3.5 + 2.0 * u, -14.5, 2.8), (1.0, 0, 1.5), 860)


@sh("q1b")
def _(u, s, d, at):                                              # コップ 1 杯
    studio(TEAL, back=6)
    show(GLASS, True)
    GLASS.location = (0, 0, .6)
    e = ease((s - .1) / .6)
    show(GW, e > .02)
    GW.location, GW.scale = (0, 0, .69), (1, 1, max(.02, e))
    for i in range(24):
        a = SP[i]
        t = (s + .2) * 1.7 - a[0] * .8
        put(BUB[i], (.25 * (a[1] - .5), .25 * (a[2] - .5), 4.4 - 3.6 * t * t), .10 if 0 < t < 1 else 0)
    cap((.8 - .5 * u, -7.6, 2.6), (0, 0, 1.6), 410)


@sh("q2a")
def _(u, s, d, at):                                              # 便器に、ちょろっと水
    studio(BLUE, back=6)
    show(BC, True)
    BC.location, BC.scale = (0, 0, .95), (1.25,) * 3
    show(BWAT, True)
    BWAT.location, BWAT.scale = (0, .02, .95), (1.22, 1.35, 1.0 * max(.05, ease(s / .7)))
    cap((.8 - .4 * u, -7.6, 3.4), (0, 0, 1.5), 410)


@sh("q2b")
def _(u, s, d, at):                                              # ボタンを押す指。輪が広がる
    BC.scale = (1, 1, 1)
    studio(BLUE, back=6)
    c = .45
    e = ease((s - .1) / .3)
    show(BUTTON, True)
    BUTTON.location = (0, 0, 2.0)
    BTN.location.z = .10 - .09 * ease((s - c + .06) / .06) + .09 * ease((s - c - .35) / .15)
    lit(btn, 5 if s > c else .6, (.05, .45, 1))
    show(FING, True)
    FING.location = (0, -.28 - 1.6 * (1 - e) - .8 * ease((s - c - .35) / .4), 2.0)
    if s > c:
        for i, o in enumerate(RING):
            t = ((s - c) * .9 - i * .2)
            if 0 < t < .95:
                show(o, True)
                o.location, o.scale = (0, .3, 2.0), (1.0 + 2.2 * t,) * 3
    cap((1.8 - .6 * u, -7.8, 2.8), (0, 0, 2.0), 410)


RING = [reg(tube("rn", [(math.cos(a), 0, math.sin(a)) for a in np.linspace(0, 2 * PI, 48)], .03, yel, 2)) for _ in range(4)]


@sh("q3a")
def _(u, s, d, at):                                              # 水のしずくに、ばつ
    studio(RED, back=6)
    show(DROPB, True)
    DROPB.location, DROPB.rotation_euler = (0, 0, 1.7 + .05 * math.sin(s * 4)), (0, 0, s)
    cross((0, -1.4, 2.0), ease((s - at["ありません"] + .15) / .2), .85)
    cap((.7 - .4 * u, -8.0, 2.4), (0, 0, 2.0), 410)


DROPB = reg(lathe("dropb", [(0, -.80)] + [(.80 * math.cos(a), .80 * math.sin(a)) for a in np.linspace(-1.4, .55, 14)] + [(.42, .85), (.16, 1.35), (0, 1.7)], wat, 48))


@sh("q3b")
def _(u, s, d, at):                                              # 空気が便器へ吸いこまれる
    studio(TEAL, back=6)
    unit(s, 1, .25)
    suck(s, min(1, s * 3))
    cap((-.5 - .3 * u, -11.0, 3.6), (.15, 0, 2.3), 500)


@sh("q4a")
def _(u, s, d, at):                                              # 小さなタンクに矢
    studio(GOLD, back=6)
    unit(s, 0, .25)
    papers(rest)
    g = ease((s - at["小さな"] + .1) / .3)
    if g > .05:
        arrow((T1[0], -.8, .05), (T1[0], -.8, .05 + .75 * g), .10, red)
    cap((.7 - .4 * u, -11.4, 3.2), (.30, 0, 2.0), 510)


@sh("q4b")
def _(u, s, d, at):                                              # 空気がぬける。針が下がる
    studio(GOLD, back=6)
    c = at["中の"]
    e = ease((s - c) / .8)
    unit(s, e, .25)
    papers(rest)
    for i in range(70):
        a = SP[i]
        r = .46 * a[0] ** .4
        an, b = 2 * PI * a[1], math.asin(2 * a[2] - 1)
        p = Vector((T1[0] + 1.05 * r * math.cos(an) * math.cos(b), -.1 + r * math.sin(an) * math.cos(b), T1[2] + r * math.sin(b)))
        t = ease((s - c - .6 * a[3]) / .35)
        q = Vector((T1[0] + .1 * (a[4] - .5), 0, T1[2] - 1.6 - .5 * a[5]))
        put(AIRP[i], tuple(p.lerp(q, t)), .045 * (1 - t))
    k = ease(s / d)
    cap((.9 - .4 * k, -9.6 + 2.0 * k, 2.8), (.25, 0, 1.75), 460)


@sh("q5a")
def _(u, s, d, at):                                              # 部屋の空気が、なだれこむ
    studio(BLUE, back=6)
    c = at["いっきに"]
    unit(s, 1, .25)
    suck(s, .25 + .75 * ease((s - c + .2) / .2))
    papers(rest)
    cap((-.9 + .3 * u, -9.6, 4.2), (-.75, 0, 2.7), 460)


@sh("q5b")
def _(u, s, d, at):                                              # 紙が管を走りぬける
    studio(BLUE, back=6)
    unit(s, 1 - .8 * ease(s / d), .25)
    suck(s + 1, 1)

    def fn(i):
        t = (s - .10 - .05 * i) / .45
        if t <= 0:
            return rest(i)
        if t < .35:
            a, b = Vector(rest(i)[0]), Vector(BP)
            return tuple(a.lerp(b, t / .35)), 1
        if t < 1:
            return tuple(along(PA, (t - .35) / .65)), 1
        a = SP[i + 40]
        return (T1[0] + .55 * (a[0] - .5), .1 * a[1], T1[2] - .28 + .22 * a[2]), 1
    papers(fn)
    cap((.4 - .3 * u, -10.4, 3.0), (-.3, 0, 2.0), 480)


@sh("q6a")
def _(u, s, d, at):                                              # 管の中を走る空気。大写し
    studio(TEAL, back=6)
    show(TUBEL, True)
    TUBEL.location.z = -.1
    for i in range(170):
        a = SP[i]
        t = (a[0] + s * (1.0 + .5 * a[1])) % 1
        an, r = 2 * PI * a[2], .46 * math.sqrt(a[3])
        put(AIRP[i], (-5.0 + 10 * t, r * math.cos(an), 2.1 + r * math.sin(an)), (.30, .032, .032))
    for i in range(3):
        x = 1.3 * (i - 1)
        k = .35 + .35 * abs(math.sin(s * 14 + i * 1.3))
        for q in (-1, 1):
            bar(yel, (x, -.3, 2.1 + q * .85), (x, -.3, 2.1 + q * (.85 + k)), .05)
    cap((.8 - .5 * u, -7.6, 2.5), (0, 0, 2.1), 410)


@sh("q7a")
def _(u, s, d, at):                                              # 空気をおしこむ
    studio(GOLD, back=6)
    c = at["おしこんで"]
    e = ease((s - c) / .5)
    unit(s, 1 - e, .25)
    papers(lambda i: ((T1[0] + .55 * (SP[i + 40][0] - .5), .1, T1[2] - .28 + .22 * SP[i + 40][2]), 1))
    if e > .05:
        for x in (-.45, 0, .45):
            arrow((T1[0] + x, -.7, T1[2] + 1.95), (T1[0] + x, -.7, T1[2] + 1.95 - .85 * e), .08, blu)
    cap((.9 - .4 * u, -9.4, 2.8), (.6, 0, 1.75), 460)


@sh("q7b")
def _(u, s, d, at):                                              # 大きなタンクへ
    studio(GOLD, back=6)
    unit(s, 0, .25 + .08 * ease((s - .4) / .8))

    def fn(i):
        a = SP[i + 40]
        p0 = Vector((T1[0] + .55 * (a[0] - .5), .1, T1[2] - .28 + .22 * a[2]))
        t = (s - .05 - .05 * i) / .5
        if t <= 0:
            return tuple(p0), 1
        if t < .7:
            return tuple(along([tuple(p0)] + PB, t / .7)), 1
        u_ = min(1, (t - .7) / .6)
        return (1.35 + .8 * u_ * (.4 + a[3]), -.15, 1.45 - .75 * u_ * u_), 1 if u_ < 1 else .001
    papers(fn)
    cap((1.3 - .4 * u, -9.8, 2.8), (1.0, 0, 1.65), 470)


@sh("q8a")
def _(u, s, d, at):                                              # 空の旅客機
    show(SKYW, True)
    show(PLANE, True)
    PLANE.location, PLANE.rotation_euler = (0, 0, 3.0 + .06 * math.sin(s * 3)), (.06 * math.sin(s * 2), -.04, 0)
    for i in range(24):
        a = SP[i]
        x = ((a[0] * 24 + s * (6 + 3 * a[1])) % 24) - 12
        put(CLOUD[i], (x, 5 + 8 * a[2], -1.5 + 7.5 * a[3]), (1.3 + 1.2 * a[4], .7, .5 + .3 * a[5]))
    cap((-3.0 + 1.6 * u, -11.5, 4.0), (.2, 0, 3.0), 760)


@sh("q8b")
def _(u, s, d, at):                                              # 管の中を紙の玉がびゅん
    studio(RED, back=6)
    show(TUBEL, True)
    TUBEL.location.z = -.1
    for i in range(12):
        a = SP[i]
        t = (a[0] + s * 1.9) % 1
        put(PAPER[i], (-5.5 + 11 * t, .2 * (a[1] - .5), 2.1 + .5 * (a[2] - .5)), (.40, .17, .17))
    for i in range(120):
        a = SP[i + 20]
        t = (a[0] + s * (1.7 + .5 * a[1])) % 1
        an, r = 2 * PI * a[2], .48 * math.sqrt(a[3])
        put(AIRP[i], (-5.0 + 10 * t, r * math.cos(an), 2.1 + r * math.sin(an)), (.42, .025, .025))
    g = ease((s - .3) / .4)
    arrow((-1.6, -.9, 3.3), (-1.6 + 3.2 * g, -.9, 3.3), .12, yel)
    cap((.7 - .5 * u, -7.8, 2.6), (0, 0, 2.3), 410)


def oldcar(s, v):
    show(OLD, True)
    OLD.location = (0, 0, .015 * math.sin(s * 22) if v else 0)
    for h in OWH:
        h.rotation_euler = (0, -s * v / .42, 0)


@sh("q9a")
def _(u, s, d, at):                                              # 昔の客車が走る
    track(s, 11)
    oldcar(s, 11)
    cap((-5.0 + 2.0 * u, -13.6, 3.0), (0, 0, 1.8), 820)


@sh("q9b")
def _(u, s, d, at):                                              # 床の下から、ぽとぽと
    track(s + 2, 11)
    oldcar(s + 2, 11)
    for i in range(14):
        a = SP[i]
        t = (a[0] + s * 1.2) % 1
        z = .58 - 2.6 * t * t
        x = .55 + (0 if z > .02 else 0) + 5.0 * max(0, t - .46)
        put(PAPER[i], (x + .15 * (a[1] - .5), -.45 + .15 * (a[2] - .5), max(-.02, z)), .10 + .04 * a[3])
    cap((1.6 - .5 * u, -7.4, 1.4), (.6, 0, .75), 620)


@sh("q10a")
def _(u, s, d, at):                                              # 駅に止まっている
    track(0, 0)
    show(PLAT, True)
    show(PLAT2, True)
    oldcar(0, 0)
    for i, m in enumerate(FOLK):
        m.put((-1.9 + 1.9 * i, -3.1, .75), PI, 1.0, ((.15, .3), (.15, .3)), head=(0, .3 * math.sin(s * 2 + i)))
    cap((2.6 - 1.4 * u, -14.4, 4.4), (0, 0, 2.0), 860)


@sh("q10b")
def _(u, s, d, at):                                              # ばつの札
    studio(CREAM, back=6)
    show(SIGN, True)
    e = ease(s / .35)
    SIGN.location = (0, 0, 2.2 + 3 * (1 - e))
    cross((0, -.35, 2.2), ease((s - .45) / .2), .85)
    cap((.8 - .5 * u, -8.4, 2.7), (0, 0, 2.2), 420)


@sh("q11a")
def _(u, s, d, at):                                              # 速い新幹線。後ろへしぶき
    track(s + 1, 45)
    show(SHN, True)
    SHN.location = (-2.2, 0, .015 * math.sin(s * 40))
    c = at["飛び散って"]
    for i in range(60):
        a = SP[i]
        t = (a[0] + s * 1.6) % 1
        put(MUDS[i], (1.6 + 7.5 * t, -1.2 - 1.4 * t * a[1], .18 + 3.4 * t * a[2]), (.09 + .24 * t * a[3]) if s > c - .5 else 0)
    cap((2.4 - 1.0 * u, -14.0, 2.6), (1.4, 0, 1.4), 860)


MUDS = pool(60, wat, 2, False)


@sh("q11b")
def _(u, s, d, at):                                              # 床下にタンク
    studio(TEAL, back=6)
    c = at["タンクに"]
    e = ease((s - c + .35) / .35)
    show(TK2, True)
    TK2.location, TK2.scale = (0, 0, 1.75 + 3.2 * (1 - e)), (1.6,) * 3
    f = ease((s - c - .1) / .8)
    if f > .02:
        show(TW, True)
        TW.location, TW.scale = (0, 0, 1.75 - 1.41 + 1.0 * f), (1.6, 1.6, 2.0 * f)
    cap((.9 - .5 * u, -8.6, 3.0), (0, 0, 1.8), 430)


@sh("q12a")
def _(u, s, d, at):                                              # 高さの矢
    studio(TEAL, back=6)
    show(TK2, True)
    TK2.location, TK2.scale = (0, 0, 1.75), (1.6,) * 3
    g = ease((s - at["1,100リットル"] + .1) / .5)
    if g > .03:
        arrow2((1.85, -.3, .25), (1.85, -.3, .25 + 3.0 * g), .08, yel)
    cap((.9 - .5 * u, -9.0, 3.0), (.15, 0, 1.8), 440)


@sh("q12b")
def _(u, s, d, at):                                              # 風呂おけが 5 つと半分
    studio(BLUE, back=8)
    for i, e in enumerate(BATH):
        t = ease((s - .14 * i) / .2)
        show(e, t > .02)
        e.location = ((i % 2 - .5) * 2.75, 2.6 - 2.1 * (i // 2), 3.0 * (1 - t))
        e.scale = (.92, .92, .92) if i < 5 else (.52, .92, .92)
    cap((.7 - .5 * u, -10.4, 7.2), (0, .5, .3), 540)


@sh("q13a")
def _(u, s, d, at):                                              # 東京と大阪を 1 往復。タンクがたまる
    studio(GOLD, back=8)
    show(ROUTE, True)
    for o, x in zip(PINS, (-2.2, 2.2)):
        show(o, True)
        o.location = (x, 0, 0)
    c = at["東京と"]
    n = ease((s - c) / (d - c - .05))
    q = 1 - abs(1 - 2 * n)
    p, r = _wy(q), _wy(min(1, q + .01))
    show(TOY, True)
    TOY.location = (p[0], p[1] - .05, .05)
    TOY.rotation_euler = (0, 0, math.atan2(r[1] - p[1], r[0] - p[0]) if q < .99 else -.5)
    show(TK2, True)
    TK2.location, TK2.scale = (0, .2, 3.6), (.95,) * 3
    if n > .02:
        show(TW, True)
        TW.location, TW.scale = (0, .2, 3.6 - .84 + .82 * n), (.95, .95, 1.64 * n)
    cap((.5 - .3 * u, -11.4, 5.0), (0, 0, 2.0), 520)


@sh("q13b")
def _(u, s, d, at):                                              # ホースでくみ取る
    studio(GOLD, back=8)
    show(TK2, True)
    TK2.location, TK2.scale = (-.6, 0, 1.75), (1.6,) * 3
    f = 1 - .75 * ease((s - .4) / d)
    show(TW, True)
    TW.location, TW.scale = (-.6, 0, 1.75 - 1.41 + 1.38 * f), (1.6, 1.6, 2.76 * f)
    show(HOSE, True)
    HOSE.location = (-2.2, -.2, 0)
    FOLK[1].put((1.75, -.5, 0), -1.0, 1.45, ((1.1, .4), (1.1, .4)), head=(.2, .1 * math.sin(s * 3)))
    cap((1.6 - .6 * u, -9.8, 3.2), (.2, 0, 1.6), 470)


@sh("q14a")
def _(u, s, d, at):                                              # 流す水が、どっとタンクへ
    studio(RED, back=6)
    show(TK2, True)
    TK2.location, TK2.scale = (0, 0, 1.55), (1.5,) * 3
    f = .15 + .80 * ease(s / d)
    show(TW, True)
    TW.location, TW.scale = (0, 0, 1.55 - 1.32 + 1.30 * f), (1.5, 1.5, 2.6 * f)
    for i in range(60):
        a = SP[i]
        t = (a[0] + s * 1.8) % 1
        z = 5.6 - 4.6 * t * t
        put(MUDS[i], (.45 * (a[1] - .5), .45 * (a[2] - .5), z), (.12 + .06 * a[3]) if z > .35 + 2.6 * f else 0)
    for i in range(4):
        a = SP[i + 70]
        t = (a[0] + s * .8) % 1
        z = 5.6 - 4.6 * t * t
        put(PAPER[i], (.4 * (a[1] - .5), -.2, z), .12 if z > .35 + 2.6 * f else 0)
    cap((.8 - .5 * u, -9.4, 3.4), (0, 0, 2.2), 450)


@sh("q15a")
def _(u, s, d, at):                                              # 水がぐるぐる回る
    studio(TEAL, back=6)
    loop(s, False)
    cap((.7 - .4 * u, -10.2, 3.2), (0, 0, 2.1), 480)


def loop(s, dirty):
    """便器 → 下のタンク → 上へもどる管。"""
    show(BC, True)
    BC.location = (0, 0, 2.6)
    show(TK2, True)
    TK2.location = (0, 0, 1.0)
    w_ = TW if dirty else TWB
    show(w_, True)
    w_.location, w_.scale = (0, 0, 1.0 - .28), (1, 1, 1.2)
    P = [(.80, 0, .55), (1.65, 0, .55), (1.95, 0, .85), (1.95, 0, 4.1), (1.65, 0, 4.4), (.65, 0, 4.4), (.45, 0, 4.15)]
    show(LOOP, True)
    LOOP.data.splines[0].points.foreach_set("co", [c for t in np.linspace(0, 1, 90) for c in (*along(P, t), 1)])
    for i in range(5):
        t = (i / 5 + s * .5) % 1
        a, b = along(P, t), along(P, min(1, t + .07))
        if (b - a).length > .1:
            arrow((a.x, -.45, a.z), (b.x, -.45, b.z), .10, yel)
    for i in range(40):
        q = SP[i]
        t = (q[0] + s * 1.3) % 1
        x = .45 * (1 - t) + .05 * (q[1] - .5)
        z = 4.1 - 2.2 * t * t - .1 * q[2]
        put(BLUD[i], (x, .05, z), .07 + .03 * q[3])


BLUD = pool(40, bluew, 2, False)


@sh("q15b")
def _(u, s, d, at):                                              # 青い水へ寄る
    studio(TEAL, back=6)
    loop(s + 2, False)
    e = ease(s / d)
    cap((.4, -8.6 + 1.8 * e, 4.6), (.1, 0, 3.2), 400)


@sh("q15c")
def _(u, s, d, at):                                              # におい
    studio(CREAM, back=6)
    loop(s + 4, True)
    for i in range(50):
        a = SP[i]
        t = (a[0] + s * .5) % 1
        put(SMELL[i], (.9 * (a[1] - .5) * (1 + 2.5 * t), -.2, 3.9 + 2.4 * t), (.14 + .38 * t) * min(1, s * 2) * (1 - .4 * t))
    cap((-.5 + .3 * u, -10.2, 3.6), (.15, 0, 2.7), 480)


@sh("q16a")
def _(u, s, d, at):                                              # 大きい水の柱が、コップになる
    studio(GOLD, back=6)
    c = at["へらすために"]
    e = ease((s - c + .1) / .5)
    show(GLASS, True)
    GLASS.location = (0, 0, .5)
    h = 3.6 * (1 - e) + 1 * e
    show(GW, True)
    GW.location, GW.scale = (0, 0, .59), (1 + 1.4 * (1 - e), 1 + 1.4 * (1 - e), h / 1.6 if e < 1 else 1)
    show(GLASS, e > .9)
    cap((.7 - .4 * u, -9.0, 3.2), (0, 0, 2.0), 430)


@sh("q16b")
def _(u, s, d, at):
    studio(TEAL, back=6)
    unit(s, 1, .25)
    suck(s + 3, 1)

    def fn(i):
        t = ((s * 1.1 + i * .09) % 1.1) / 1.0
        if t < .3:
            a, b = Vector(rest(i)[0]), Vector(BP)
            return tuple(a.lerp(b, t / .3)), 1
        return tuple(along(PA, min(1, (t - .3) / .7))), 1 if t < .98 else .001
    papers(fn)
    cap((.2 - .3 * u, -10.8, 3.4), (.1, 0, 2.2), 490)


@sh("q17a")
def _(u, s, d, at):                                              # 便器の中の、わずかな水
    studio(BLUE, back=6)
    show(BC, True)
    BC.location, BC.scale = (0, 0, .95), (1.25,) * 3
    show(BWAT, True)
    BWAT.location, BWAT.scale = (0, .02, .95), (1.22, 1.35, 1)
    e = ease(s / (d * .8))
    cap((.8 - .5 * e, -8.4 + 2.4 * e, 3.2 + .8 * e), (0, 0, 1.6 - .1 * e), 420 - 60 * e)
