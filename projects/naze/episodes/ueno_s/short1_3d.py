"""上野駅の鉄のおもりのショートの場面。切り口・近くのホーム・お風呂の 3 つの絵を行き来する。大きさの比と鉄のならび方は想像図。"""
exec(compile(open(os.path.join(os.path.dirname(SCENE), "parts3d.py"), encoding="utf-8").read(), "parts3d", "exec"))
G = 6.9
W0, W1, W2 = G - 4.75, G - 2.25, G - 1.75      # 水面: 設計のころ 地下38m・完成のころ 18m・そのあと


def sec(u, wl, iron=0.0, lift=0.0, d=14.6, a=.05, g=G, sky=TEAL, homes=True, drop=0.0, lz=3.5, x=0.0):
    studio(sky, .25)
    soil(g, wl)
    if homes:
        town(g, k=.7)
    b = station(g, iron, lift=lift, drop=drop)
    cam_(u, d, a, x=x, lz=lz)
    return b


def hall(u, n, tr=8.0, d=12.0, a=.18, fall=0.0, man=True, z=2.2, lz=2.9, col=BLUE, x=0.0, push_=.08, s=0.0):
    studio(col, .15)
    platform(n, z, fall=fall)
    nose(3.95, tr, z + .55, .95)
    if man:
        RIDER.put((-.7, 2.2, z + .13), .5, 1.0, ((.1, .3), (.1, .3)), head=(0, .3 * math.sin(s * 2)))
        RIDER2.put((.9, 4.4, z + .13), -.4, 1.0)
    cam_(u, d, a, x=x, lz=lz, push=push_)


@sh("t1a")
def _(u, s, d, at):
    hall(u, 0, 26 - 27 * ease(u), 12.5, .2, s=s, x=.6, lz=3.4)
    bx(concd, (0, 2, 1.0), (4.6, 4.2, 2.0))


@sh("t1b")
def _(u, s, d, at):
    b = sec(u, -9, 0, d=14.6 - 1.2 * u)
    ruler(-2.9, G, 3.75 * ease(u * 2))
    bar(yel, (-2.2, -.6, b + .18), (2.2, -.6, b + .18), .05)


@sh("t2a")
def _(u, s, d, at):
    hall(u, 0, 4, 11.5, .12, lz=2.5 - .6 * ease(u), s=s, push_=.15)


@sh("t2b")
def _(u, s, d, at):
    n = int(28 * min(1, s / max(.3, d * .55)))
    hall(u, n, 4, 10.2, .12, lz=2.0, s=s, fall=0)


@sh("t3a")
def _(u, s, d, at):
    studio(GOLD)
    n = int(70 * min(1, s / (d * .6)))
    for i in range(n):
        r, c = divmod(i, 7)
        x, z = -2.7 + c * .9, .95 + r * .62
        bx((red, blu, white, green)[(i * 5 + r) % 4], (x, 0, z), (.72, 1.2, .24))
        bx(winm, (x + .03, 0, z + .20), (.40, 1.0, .18))
        for q in (-.22, .22):
            bx(blackm, (x + q, -.5, z - .13), (.15, .25, .15))
    cam_(u, 14.4, .12, lz=3.3)


@sh("t4a")
def _(u, s, d, at):
    studio(RED)
    b = station(G + .2, 1, lift=-.12 * ease(u * 2))
    arrow((0, -1, G + 1.9), (0, -1, G + .35), .16, hot)
    cam_(u, 14.6, -.08, lz=3.7)


@sh("t5a")
def _(u, s, d, at):
    studio(TEAL, .25)
    soil(G, -9)
    town(G, k=.7)
    station(G, 1)
    t0 = at.get("たてに", d * .3)
    t = ease((s - t0) / .7)
    for q in (-1, 1):                                            # 手前の地面が左右に開く
        bx(soilm, (q * (4 + 8 * t), -1.2, G / 2 - 3), (8, 1.4, G + 6))
        bx(grass, (q * (4 + 8 * t), -1.2, G + .05), (8, 1.5, .12))
    cam_(u, 14.6, .05, lz=3.5)


@sh("t6a")
def _(u, s, d, at):
    sec(u, -9, 1, a=.10)
    ruler(-2.9, G, 3.75 * ease(u * 2))
    num("30", 0, -1.2, .9, 1.3)


@sh("t6b")
def _(u, s, d, at):
    sec(u, -9, 1, d=11.5, a=-.06, lz=4.4)
    for i in range(36):
        a = _R[i]
        put(BUB[i], (-2 + 4 * a[0], -.3, 3.9 + 2.6 * ((a[1] + s * .12) % 1)), .07 + .05 * a[2])


@sh("t7a")
def _(u, s, d, at):
    studio(CREAM)
    t0 = at.get("押しこむと", d * .6)
    k = ease((s - t0) / .6)
    tub(3.75 + .05 * math.sin(s * 3) - .55 * k)
    if k > 0:
        arrow((0, -.4, 7.6 - .55 * k), (0, -.4, 5.0 - .55 * k), .15, red)
    cam_(u, 14.4, .08, lz=3.3)


@sh("t7b")
def _(u, s, d, at):
    studio(CREAM)
    t = min(1, s / .35)
    z = 3.2 + .8 * t + .25 * math.exp(-s * 2) * math.sin(s * 9)
    tub(z)
    push(z, 3, -.8, .8, s, 1.5, yel, -1.0, .11)
    cam_(u, 12.8, -.06, lz=3.3)


@sh("t8a")
def _(u, s, d, at):
    studio(BLUE, .25)
    soil(G, W1 - 1.6 * (1 - ease(u * 1.5)))
    town(G, k=.7)
    for i in range(50):
        a = _R[i]
        put(DROPS[i], (-3.4 + 6.8 * a[0], 1.6, .4 + (W1 - .8) * ((a[1] + s * .08) % 1)), .07 + .06 * a[2])
    cam_(u, 14.6, .05, lz=3.5)


@sh("t8b")
def _(u, s, d, at):                                              # 砂つぶのすきまの水
    studio(BLUE)
    bx(wetm, (0, 2.2, 4), (14, .5, 12))
    for i in range(70):
        r, c = divmod(i, 7)
        a = _R[i]
        x = -3.6 + 1.2 * c + .6 * (r % 2)
        o = _next("grain", lambda: ball(1, soilm, 3))
        show(o, True)
        o.location, o.scale = (x, 1.0, .9 + r * 1.02), (.50 + .1 * a[0], .5, .46 + .1 * a[1])
    for i in range(60):
        r, c = divmod(i, 6)
        put(DROPS[i], (-3.0 + 1.2 * c + .6 * (r % 2) + .08 * math.sin(s * 3 + i), .2, 1.42 + r * 1.02 + .05 * math.sin(s * 4 + i)), .15)
    cam_(u, 11.5, .1, lz=3.3)


@sh("t9a")
def _(u, s, d, at):
    sec(u, W0 + (W1 - W0) * ease(u * 1.3), 0)


@sh("t9b")
def _(u, s, d, at):
    li = .28 * ease((s - .5) / 1.2)
    b = sec(u, W1, 0, lift=li + .03 * math.sin(s * 3), a=-.05, d=13.8)
    push(b, 6, -1.9, 1.9, s, 1.3, yel)


@sh("t10a")
def _(u, s, d, at):
    sec(u, W0, 0, a=.1)


@sh("t10b")
def _(u, s, d, at):
    b = sec(u, W0, 0, d=12.2, lz=2.9)
    arrow2((0, -1, b), (0, -1, W0), .07, yel)
    num("8", .9, -1.1, W0 + .12, .8)


@sh("t11a")
def _(u, s, d, at):
    studio(CREAM, .2)
    g, wl = 5.9, 4.6 - 2.6 * ease(u)
    soil(g, wl)
    for i, x in enumerate((-2.1, 0, 2.1)):
        factory(x, g, k=1.05)
        pipe([(x - .3, 1.5, 1.2), (x - .3, 1.5, g + .6)], .11)
        beads(lambda t, x=x: (x - .3, 1.5, 1.2 + (g - .6) * t), 9, s, .7, .13, i * 9, (0, -.15, 0))
    for i in range(20):
        put(STEAM[i], (-2.1 + 2.1 * (i % 3) + .47 + .3 * math.sin(s + i), 2.6, g + 2.2 + 1.6 * ((i / 20 + s * .3) % 1)), .3)
    cam_(u, 14.6, .06, lz=3.7)


@sh("t12a")
def _(u, s, d, at):
    studio(RED, .15)
    g = 5.9 - .7 * ease(u * 1.4)
    soil(g, 1.9)
    town(g, k=.9)
    bar(yel, (-4, -.2, 5.9), (4, -.2, 5.9), .03)
    for q in (-2.2, 0, 2.2):
        arrow((q, 1, 5.0 - .7 * u), (q, 1, 3.6 - .7 * u), .13, red)
    cam_(u, 14.6, -.06, lz=3.7)


@sh("t12b")
def _(u, s, d, at):                                              # 24cm を、足もとで見る
    studio(GRAY)
    k = .24 * 3.4 * ease(s / (d * .6))
    bx(soilm, (0, 1, 1.0 - k / 2), (9, 4, 2.0 - k))
    bx(grass, (0, 1, 2.0 - k), (9, 4, .08))
    RIDER.put((-.9, .6, 2.03 - k), .2, 2.7, ((.1, .2), (.1, .2)), head=(.3, 0))
    bar(red, (-4, -1.2, 2.04), (4, -1.2, 2.04), .035)
    arrow2((1.7, -1.3, 2.04), (1.7, -1.3, 2.0 - k), .06, red)
    num("24", 1.7, -1.3, 2.5, 1.3, red)
    cam_(u, 12.8, .06, lz=3.3)


@sh("t13a")
def _(u, s, d, at):
    studio(TEAL, .2)
    g = 5.9
    soil(g, 1.9)
    t = ease((s - at.get("きびしく", d * .5)) / .4)
    for i, x in enumerate((-2.1, 0, 2.1)):
        factory(x, g, k=1.05)
        pipe([(x - .3, 1.5, 1.2), (x - .3, 1.5, g + .6)], .11)
        if t < .5:
            beads(lambda q, x=x: (x - .3, 1.5, 1.2 + (g - .6) * q), 9, s, .7, .13, i * 9, (0, -.15, 0))
        if t > 0:
            for q in (-1, 1):
                bar(hot, (x - .3 - .6 * t, .6, 4.1 - .6 * q * t), (x - .3 + .6 * t, .6, 4.1 + .6 * q * t), .12)
    cam_(u, 14.6, .06, lz=3.7)


@sh("t14a")
def _(u, s, d, at):
    sec(u, W0, 0, a=-.08)


@sh("t14b")
def _(u, s, d, at):
    w = W0 + (W1 - W0) * ease(u * 1.1)
    sec(u, w, 0, a=-.04)
    for q in (-3.0, 3.0):
        arrow((q, -.6, w - 1.5), (q, -.6, w - .1), .12, blu)


@sh("t15a")
def _(u, s, d, at):
    b = sec(u, W1, 0, d=13.2, lz=3.4, a=.06)
    arrow2((0, -1, b), (0, -1, W1), .07, yel)
    num("12", 0, -1.1, 1.3, 1.1)


@sh("t16a")
def _(u, s, d, at):
    studio(CREAM, .1)
    bx(conc, (0, 5, 1.0), (9, 16, .5))
    for x in (-1.6, 1.6):
        for q in (-.55, .55):
            bar(steel, (x + q, -4, 1.45), (x + q, 14, 1.45), .05)
        for i in range(14):
            bx(concd, (x, -2.6 + i, 1.3), (1.7, .35, .12))
    bx(conc, (0, 5, 1.55), (1.1, 16, .9))
    RIDER.put((0, 1.0, 2.0), .2, 1.5)
    look((.4 + .5 * u, -12 + u, 7.0), (0, 1.5, 2.6), 34, 420)


def rise(u, k, a=.0):
    """床が水に押されて持ち上がる。1.3m = 2.2"""
    studio(RED, .1)
    for q in (-1, 1):
        bx(soilm, (q * 5.0, 4, 2.0), (3.2, 8, 4.2))
        bx(conc, (q * 3.3, 4, 2.6), (.25, 8, 5.4))
    z = 1.9 + 2.2 * k
    bx(wetm, (0, 4, z / 2 - .6), (6.4, 8, z + .6))
    bx(conc, (0, 4, z + .2), (6.0, 8, .4))
    for q in (-.9, .9):
        bar(steel, (q, 0, z + .6), (q, 8, z + .6), .08)
    for i in range(7):
        bx(concd, (0, .3 + i * 1.1, z + .46), (2.9, .45, .14))
    return z


@sh("t16b")
def _(u, s, d, at):
    z = rise(u, ease((s - at.get("本当に", .2)) / 1.0) * .8)
    push(z, 5, -2.4, 2.4, s, 1.0, yel, -.5, .1)
    cam_(u, 13.6, .1, lz=3.3)


@sh("t16c")
def _(u, s, d, at):
    z = rise(u, .8 + .2 * ease(s))
    bar(yel, (-3.1, -.5, 2.1), (3.1, -.5, 2.1), .04)
    arrow2((-2.4, -.7, 2.1), (-2.4, -.7, z + .2), .07, yel)
    num("1.3", -.2, -.8, 2.45, 1.3)
    cam_(u, 13.0, -.06, lz=3.3)


@sh("t17a")
def _(u, s, d, at):
    studio(CREAM)
    n = min(6, int(s / (d * .7) * 6))
    tub(3.75 - .11 * n + .04 * math.sin(s * 3), n)
    cam_(u, 14.0, .08, lz=3.3)


@sh("t18a")
def _(u, s, d, at):
    hall(u, 0, 4, 11.0, -.10, lz=2.2, s=s, man=False, col=TEAL)
    bar(yel, (-2.0, -1.2, .1), (2.0, -1.2, .1), .05)
    bar(yel, (-2.0, -1.2, 1.95), (2.0, -1.2, 1.95), .05)
    for q in (-2.0, 2.0):
        bar(yel, (q, -1.2, .1), (q, -1.2, 1.95), .05)


@sh("t18b")
def _(u, s, d, at):
    v = 28 * min(1, s / (d * .75))
    hall(u, int(v) + 1, 4, 9.8, .10, lz=2.0, s=s, man=False, col=TEAL, fall=1 - v % 1 if v < 28 else 0)


@sh("t19a")
def _(u, s, d, at):                                              # てんびん: 鉄 1 つと、水 8 つ
    studio(BLUE)
    n = min(8, int(s / (d * .65) * 8) + 1)
    t = .30 * (1 - n / 8)
    bar(steel, (0, 0, .6), (0, 0, 4.3), .12)
    bx(irond, (0, 0, .7), (2.2, 1.4, .25))
    c, k = math.cos(t), math.sin(t)
    bar(steel, (-2.0 * c, 0, 4.3 - 2.0 * k), (2.0 * c, 0, 4.3 + 2.0 * k), .09)
    for q in (-1, 1):
        x, z = q * 2.0 * c, 4.3 + q * 2.0 * k
        for e in (-.7, .7):
            bar(steel, (x, 0, z), (x + e, 0, z - 1.7), .025)
        bx(white, (x, 0, z - 1.75), (1.8, 1.3, .1))
        if q < 0:
            bx(ironl, (x, 0, z - 1.32), (.76, .76, .76))
        else:
            for i in range(n):
                bx(blu, (x - .38 + .76 * (i % 2), .0, z - 1.32 + .76 * (i // 2)), (.72, .72, .72))
    cam_(u, 14.2, .12, lz=3.3)


@sh("t20a")
def _(u, s, d, at):
    sec(u, W1, 1, a=.1, d=13.5)


@sh("t21a")
def _(u, s, d, at):
    b = sec(u, W1, 1, a=-.06)
    push(b, 5, -1.9, 1.9, s, 1.2, yel)
    for q in (-1.1, 1.1):
        arrow((q, -1, b + 1.6), (q, -1, b + .55), .10, red)


@sh("t21b")
def _(u, s, d, at):
    studio(RED, .15)
    t = ease(s / .7)
    soil(5.6, 3.2 + 1.0 * t)
    bar(yel, (-4, .9, 3.2), (4, .9, 3.2), .04)
    arrow2((-2.2, .8, 3.2), (-2.2, .8, 3.2 + max(.55, 1.0 * t)), .06, yel)
    num("2", 0, .6, 1.6 + .0, 1.35)
    cam_(u, 10.5, .05, lz=3.6)


@sh("t22a")
def _(u, s, d, at):
    w = W1 + (W2 - W1 + .3) * ease(u)
    b = sec(u, w, 1, a=.06)
    push(b, 7, -2.0, 2.0, s, 1.1 + .6 * u, yel)


@sh("t23a")
def _(u, s, d, at):
    studio(TEAL, .25)
    w = W1 - 2.0 * ease(u)
    soil(G, w)
    town(G, k=.7)
    station(G, 1)
    for i, x in enumerate((-2.9, 2.9)):
        pipe([(x, -.2, 1.2), (x, -.2, G + .9)], .13)
        beads(lambda t, x=x: (x, -.2, 1.2 + (G - .3) * t), 11, s, .7, .14, i * 11)
    cam_(u, 14.6, .05, lz=3.5)


@sh("t23b")
def _(u, s, d, at):
    studio(RED, .15)
    g = 5.9 - .8 * ease(u * 1.5)
    soil(g, 1.6)
    town(g, k=1.15)
    bar(yel, (-4, -.2, 5.9), (4, -.2, 5.9), .03)
    for q in (-2.2, 0, 2.2):
        arrow((q, 1, 4.6), (q, 1, 3.2), .14, red)
    cam_(u, 14.4, -.06, lz=3.8)


def cross(x, y, z, k, m_=None):
    for q in (-1, 1):
        bar(m_ or hot, (x - k, y, z - q * k), (x + k, y, z + q * k), .16)


@sh("t24a")
def _(u, s, d, at):
    studio(CREAM)
    for i in range(min(28, int(s / (d * .5) * 28) + 1)):
        r, c = divmod(i, 4)
        bx(irond if (r + c) % 2 else ironl, (-1.65 + 1.1 * c, 0, 1.3 + r * .72), (1.06, 1.4, .68))
    cam_(u, 14.0, .14, lz=3.3)


@sh("t24b")
def _(u, s, d, at):
    studio(CREAM)
    pipe([(0, 0, .9), (0, 0, 7.5)], .7)
    beads(lambda t: (0, -.9, .9 + 6.4 * t), 6, s, .3, .32)
    cross(0, -1.8, 4.1, 1.9 * ease(s / .35))
    cam_(u, 14.0, -.08, lz=3.3)


G2 = 8.6                                                         # いかりの場面は、駅を上に寄せる
BX = (-1.95, -.62, .62, 1.95)


def anchor(u, wl, hole=1.0, line=1.0, grip=1.0, s=0.0, lift=0.0, d=14.6, a=.05, iron=1.0, lz=3.5):
    b = sec(u, wl, iron, lift, d, a, G2, homes=False, lz=lz)
    lo = -1.2
    bx(rock, (0, 1.6, lo + 1.6), (18, .5, 3.2))                   # 固い地面
    for x in BX:
        if hole > 0:
            bx(blackm, (x, -.42, b + .09), (.20 * hole, .1, .2))
        if line > 0:
            z = b + .2 - (b + .2 - 1.25) * line
            bar(yel, (x, -.5, b + .2), (x, -.5, z), .055)
            bx(steel, (x, -.5, b + .24), (.34, .3, .12))
            if grip > 0:
                bx(conc, (x, -.5, 1.55), (.36 * grip, .36, .9 * grip))
    return b


@sh("t25a")
def _(u, s, d, at):
    studio(GRAY)
    t = ease((s - at.get("穴を", .6)) / .9)
    bx(conc, (0, 0, 2.3), (8, 4, 1.8))
    bx(soilm, (0, 0, .3), (8, 4, 2.2))
    bx(blackm, (0, -2.02, 3.2 - .9 * t), (.9, .04, 1.8 * t))
    zz = 3.3 - 1.8 * t
    bar(steel, (0, -2.3, zz + .5), (0, -2.3, zz + 4.5), .22)
    o = _next("bit", lambda: cyl((0, 0, 0), .42, .8, irond, 24, .15))
    show(o, True)
    o.location, o.rotation_euler = (0, -2.3, zz + .1), (PI, 0, s * 9)
    for i in range(24):
        a = _R[i]
        q = (a[0] + s * 1.3) % 1
        put(DROPS[i] if False else _next("chip", lambda: ball(1, concd, 1)), ((a[1] - .5) * 3.2 * q, -2.4, 3.25 + 1.6 * q * (1 - q) * 2), .09 if 0 < t < 1 else 0)
    cam_(u, 13.6, .1, lz=3.3)


@sh("t26a")
def _(u, s, d, at):
    anchor(u, G2 - 2.0, line=ease(s / (d * .75)), grip=0, s=s)


@sh("t27a")
def _(u, s, d, at):
    anchor(u, G2 - 2.0, grip=ease(s / (d * .6)), d=10.6, a=-.08, lz=2.9)


@sh("t27b")
def _(u, s, d, at):
    b = anchor(u, G2 - 2.0, a=.04, lift=.10 * math.exp(-s * 2.5) * abs(math.sin(s * 8)))
    push(b, 5, -1.3, 1.3, s, 1.1, blu, -.9)


@sh("t28a")
def _(u, s, d, at):
    studio(GOLD)
    bar(yel, (0, 0, 9), (0, 0, 5.0), .07)
    z = 1.3 + .04 * math.sin(s * 5)
    for q in (-1, 1):
        bar(steel, (0, 0, 5.0), (q * 1.3, 0, z + 2.5), .06)
    bx(irond, (0, 0, z + 1.25), (3.6, 2.2, 2.5))
    num("100", 0, -1.25, z + .55, 1.4)
    cam_(u, 14.2, .10, lz=3.4)


SHIP = reg(empty("ship"))
_hull = [(-2.6, 0), (-1.9, -1.15), (1.7, -1.15), (2.7, .15)]
mesh("hull2", [(x, y * (1.0 if z > -.5 else .6), z) for y in (-.9, .9) for x, z in _hull], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (0, 4, 5, 1), (3, 2, 6, 7)], flat("hullm", (.55, .06, .04), .4), False).parent = SHIP
for _c, _s in (((-1.3, 0, .6), (1.5, 1.3, 1.1)), ((-1.3, 0, 1.4), (1.1, 1.1, .5))):
    box(_c, _s, white, .05).parent = SHIP
ANC = reg(empty("anc"))
tube("an", [[(0, 0, 0), (0, 0, -1.0)], [(-.55, 0, -.55), (-.40, 0, -.88), (0, 0, -1.0), (.40, 0, -.88), (.55, 0, -.55)], [(-.3, 0, -.12), (.3, 0, -.12)]], .08, steel).parent = ANC


def ship(x, z, s, k=1.0, az=None, soilz=1.2):
    show(SHIP, True)
    SHIP.location, SHIP.scale, SHIP.rotation_euler = (x, 0, z + .08 * math.sin(s * 2)), (k, k, k), (0, .035 * math.sin(s * 1.7), 0)
    if az is not None:
        bar(yel, (x + 1.9 * k, -.95, z + .0), (x + 1.9 * k, -.95, az), .045)
        show(ANC, True)
        ANC.location, ANC.scale = (x + 1.9 * k, -.95, az), (1.1, 1.1, 1.1)


def sea(z):
    bx(wetm, (0, 4.9, z / 2 - 1), (30, 6, z + 2))
    bar(surf, (-9, 1.85, z), (9, 1.85, z), .05)
    bx(soilm, (0, 2, .55), (30, 6, .9))


@sh("t29a")
def _(u, s, d, at):
    studio(BLUE, .3)
    sea(5.6)
    ship(-.3, 5.9, s, 1.0, 5.4 - 3.3 * ease(s / (d * .65)))
    cam_(u, 14.4, .05, lz=3.6)


@sh("t30a")
def _(u, s, d, at):
    studio(BLUE, .3)
    sea(5.0)
    b = station(7.0 + .08 * math.sin(s * 2), 0)
    for q in (-2.9, 2.9):
        bar(surf, (q - .35, -.5, 5.0), (q + .35, -.5, 5.0), .05)
    push(b, 5, -1.8, 1.8, s, 1.1, yel)
    cam_(u, 14.4, .10, lz=3.6)


@sh("t30b")
def _(u, s, d, at):
    t = ease(s / .8)
    b = anchor(u, G2 - 2.0, line=ease((s - d * .4) / .8), grip=ease((s - d * .6) / .5), iron=t, a=-.05)
    for q in (-1.1, 1.1):
        arrow((q, -1, b + 1.9), (q, -1, b + .65), .10, red)


@sh("t30c")
def _(u, s, d, at):
    b = anchor(u, G2 - 2.0, d=14.6 - .8 * u, a=.06)
    push(b, 7, -1.5, 1.5, s, .8, blu, -.9)


@sh("t31a")
def _(u, s, d, at):
    studio(BLUE, .15)
    platform(0)
    bx(concd, (0, 2, 1.0), (4.6, 4.2, 2.0))
    nose(3.95, 14 - 11 * ease(u), 2.75, .95)
    RIDER.put((-.2, 1.6, 2.33), .3, 1.5, head=(0, .5 * math.sin(s * 1.5)))
    cam_(u, 12.0, .16, lz=3.5)


@sh("t31b")
def _(u, s, d, at):
    studio(BLUE, .15)
    platform(28)
    nose(3.95, 3, 2.75, .95)
    RIDER.put((-.2, 1.6, 2.33), .3, 1.5, head=(.5 * ease(s), 0), tilt=(.15 * ease(s), 0))
    cam_(u, 11.4, .08, lz=2.6)
