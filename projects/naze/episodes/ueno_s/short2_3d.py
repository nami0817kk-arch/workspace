"""不忍池の水のショートの場面。池・駅とトンネルの切り口・トンネルの中を行き来する。大きさの比・位置は想像図。"""
exec(compile(open(os.path.join(os.path.dirname(SCENE), "parts3d.py"), encoding="utf-8").read(), "parts3d", "exec"))
G = 6.4
ROUTE = [(1.5, -.5, 3.0), (-.35, -.5, 3.0), (-.35, -.5, 4.6), (-1.75, -.5, 4.6), (-1.75, -.5, G - .15)]

BIGD = reg(lathe("bigd", [(0, -.5)] + [(.47 * math.cos(a), -.05 + .45 * math.sin(a)) for a in np.linspace(-PI / 2 + .1, .35, 14)] + [(.36, .32), (.22, .60), (.09, .86), (0, 1.0)], dropm, 64))
GL = reg(lathe("gl", [(0, 0), (1.3, 0), (1.55, 4.6), (1.62, 4.6), (1.38, -.1), (0, -.1)], glassm, 64))
GLW = reg(cyl((0, 0, 0), 1.3, 3.0, blu, 64, 1.48))


def under(u, wl=4.9, dirty=.0, st=True, pipe_=0.0, run=0.0, s=0.0, d=14.4, a=.05, lz=3.5, x=0.0, sky=TEAL, seep=0, out=False, k=1.0, homes=True):
    """左に池、右に駅とトンネル。"""
    studio(sky, .25)
    soil(G, wl)
    if homes:
        town(G, 4, .1, 1.5, .6)
    pond_cut(-1.75, G, dirty, k)
    if st:                                                       # トンネル(丸い切り口)
        o = _next("tcut", lambda: lathe("tcut", [(1.25, 0), (1.25, 1.2), (1.08, 1.2), (1.08, 0)], conc, 64))
        show(o, True)
        o.location, o.rotation_euler = (1.5, 1.3, 3.5), (PI / 2, 0, 0)
        o2 = _next("tback", lambda: cyl((0, 0, 0), 1.1, .1, cream, 64))
        show(o2, True)
        o2.location, o2.rotation_euler = (1.5, 1.2, 3.5), (PI / 2, 0, 0)
        bx(concd, (1.5, .7, 2.72), (1.7, 1.0, .25))
        ends(1.5, .5, 2.85, 1.9)
    for i in range(seep):
        a_ = _R[i]
        an = a_[0] * 2 * PI
        q = (a_[1] + s * .5) % 1
        r = 2.1 - 1.0 * q
        put(DROPS[60 + i], (1.5 + r * math.cos(an), -.1, 3.5 + r * math.sin(an)), .09)
    if pipe_ > 0:
        f = pipe(ROUTE, .12, upto=pipe_)
        if run > 0:
            beads(f, 16, s, .22, .11)
    if out:
        f = pipe([(1.5, -.5, 2.6), (1.5, -.5, 1.7), (4.5, -.5, 1.7)], .2, concd)
        beads(f, 12, s, .5, .14, 20)
    cam_(u, d, a, x=x, lz=lz)


def pond_view(u, s, dirty=0.0, n=60, h=5.2, flowers=True, leaf=1.0, d=12, aim=2.0, sky=(.10, .28, .50)):
    studio(sky, .5, back=22)
    pond_top(s, n, dirty, flowers, leaf=leaf)
    look((.5 * (u - .5), -d + 1.0 * u, h), (0, 1.5, aim), 34, 420)


def tun_view(u, s, d=10.5, **k):
    studio((.004, .006, .010))
    tunnel(s, **k)
    look((.5 * math.sin(u * 2), -d + 1.2 * u, 4.4), (0, 6, 3.5), 34, 420)


@sh("p1a")
def _(u, s, d, at):
    pond_view(u, s, 0, 40, 7.0, aim=1.6)


@sh("p1b")
def _(u, s, d, at):
    pond_view(u, s, 0, 130, 4.6, d=11, aim=2.0)


@sh("p2a")
def _(u, s, d, at):                                              # 川の道に ×
    under(u, st=False, homes=False, a=.1, d=12.5, x=-.3, lz=4.2)
    t = ease((s - at.get("川が", d * .4)) / .4)
    for i in range(5):
        bx(wetm, (.35 + i * .62, 1.7, G + .1), (.5 * (1 - t), .9, .05))
    if t > 0:
        for q in (-1, 1):
            bar(hot, (1.1 - .9 * t, .6, G + .5 - q * .9 * t), (1.1 + .9 * t, .6, G + .5 + q * .9 * t), .13)


@sh("p3a")
def _(u, s, d, at):
    under(u, st=False, homes=False, a=-.05, d=12.5, x=-.9, lz=4.2)
    for i, (x, z) in enumerate(((-4.2, G + 1.6), (.8, G + 1.6), (-3.9, 3.0), (.4, 3.0))):
        t = ease((s - i * .25) / .3)
        if t > 0:
            v = (Vector((-1.75, 0, G - .3)) - Vector((x, 0, z))) * .55
            arrow((x, -.4, z), (x + v.x * t, -.4, z + v.z * t), .12, blu if i < 2 else yel)


@sh("p4a")
def _(u, s, d, at):
    studio(TEAL)
    b = bsdf(pondm)
    b["Base Color"].default_value = b["Emission Color"].default_value = (.03, .25, .38, 1)
    for q in (-1, 1):
        bx(rock, (q * 3.0, 0, 2.6), (.4, 3.6, 3.6))
    bx(rock, (0, 0, .7), (6.4, 3.6, .4))
    bx(pondm, (0, .2, 2.3), (5.6, 3.0, 2.8))
    for i in range(18):                                          # 同じ所をまわるだけ
        a = i / 18 * 2 * PI + s * .5
        put(DROPS[i], (1.9 * math.cos(a), -1.45, 2.3 + .85 * math.sin(a)), .12)
    cam_(u, 13.8, .12, lz=3.0)


def bath(u, lev, dirty, a=.1):
    b = bsdf(pondm)
    b["Base Color"].default_value = b["Emission Color"].default_value = (mix(.02, .13, dirty), mix(.28, .12, dirty), mix(.60, .03, dirty), 1)
    for q in (-1, 1):
        bx(white, (q * 2.7, 0, 2.3), (.4, 3.4, 2.6))
    bx(white, (0, 0, 1.0), (5.8, 3.4, .4))
    bx(white, (0, 1.6, 2.3), (5.8, .3, 2.6))
    bx(pondm, (0, -.1, 1.2 + lev), (5.0, 3.0, 2 * lev))
    cam_(u, 14.0, a, lz=3.4)


@sh("p4xa")
def _(u, s, d, at):
    studio(CREAM)
    bath(u, 1.0, u)


@sh("p5a")
def _(u, s, d, at):
    pond_view(u, s, .35 * u, 26, 6.0, leaf=.6, flowers=False)


@sh("p5b")
def _(u, s, d, at):
    pond_view(u, s, .35 + .65 * ease(u * 1.5), 14, 5.0, leaf=.35, flowers=False, d=10.5, aim=1.6)


@sh("p6a")
def _(u, s, d, at):
    studio(GOLD)
    k = 1.0 + .06 * math.sin(s * 5)
    o = BIGD
    show(o, True)
    o.location, o.scale = (0, 0, 3.4), (2.6 * k * ease(s / .4) + .01,) * 3
    cam_(u, 13.5, .1, lz=3.5)


@sh("p7a")
def _(u, s, d, at):
    under(u, dirty=1, a=.08, x=.6 * ease(u), d=14.4 - 2 * ease(u), lz=3.7)


@sh("p7b")
def _(u, s, d, at):
    tun_view(u, s, wet=.10, drops=130)


@sh("p8a")
def _(u, s, d, at):
    studio(RED, .2)
    soil(G + .4, 4.6)
    town(G + .4, k=.7)
    station(G + .4, 1)
    cam_(u, 14.4 - 2.2 * ease(u), .05, lz=3.9)


@sh("p8xa")
def _(u, s, d, at):
    studio(BLUE, .15)
    platform(28)
    nose(3.95, 20 - 17 * ease(u), 2.75, .95)
    RIDER.put((-.7, 2.2, 2.33), .5, 1.2, ((.1, .3), (.1, .3)))
    cam_(u, 12.4, .18, x=.5, lz=3.2)


@sh("p9a")
def _(u, s, d, at):
    studio((.004, .006, .010))
    tunnel(s)
    nose(0, 34 - 30 * ease(u), 3.65, 1.0)
    look((.9, -9.5, 4.9), (0, 6, 3.5), 34, 420)


@sh("p10a")
def _(u, s, d, at):
    under(u, wl=1.2, x=1.2, d=12.0, lz=3.5, a=-.05)


@sh("p10b")
def _(u, s, d, at):
    under(u, wl=1.2 + 3.9 * ease(u * 1.3), x=1.2, d=11.2, lz=3.5, a=.0, s=s, seep=30)


@sh("p11a")
def _(u, s, d, at):
    studio(CREAM, .2)
    g = 5.9
    soil(g, 4.7 - 2.7 * ease(u))
    for i, x in enumerate((-2.1, 0, 2.1)):
        factory(x, g, k=1.05)
        pipe([(x - .3, 1.5, 1.2), (x - .3, 1.5, g + .6)], .11)
        beads(lambda t, x=x: (x - .3, 1.5, 1.2 + (g - .6) * t), 9, s, .7, .13, i * 9, (0, -.15, 0))
    cam_(u, 14.6, .06, lz=3.7)


@sh("p11b")
def _(u, s, d, at):
    studio(RED, .15)
    g = 5.9 - .8 * ease(u * 1.5)
    soil(g, 1.7)
    town(g, k=1.1)
    bar(yel, (-4, -.2, 5.9), (4, -.2, 5.9), .03)
    for q in (-2.2, 0, 2.2):
        arrow((q, 1, 4.6), (q, 1, 3.2), .14, red)
    cam_(u, 14.4, -.06, lz=3.8)


@sh("p12a")
def _(u, s, d, at):
    studio(TEAL, .2)
    g = 5.9
    soil(g, 1.7)
    t = ease((s - at.get("へらします", d * .6)) / .4)
    for i, x in enumerate((-2.1, 0, 2.1)):
        factory(x, g, k=1.05)
        pipe([(x - .3, 1.5, 1.2), (x - .3, 1.5, g + .6)], .11)
        beads(lambda q, x=x: (x - .3, 1.5, 1.2 + (g - .6) * q), 9 if t < .5 else 2, s, .7 if t < .5 else .2, .13, i * 9, (0, -.15, 0))
        if t > 0:
            for q in (-1, 1):
                bar(hot, (x - .3 - .6 * t, .6, 4.1 - .6 * q * t), (x - .3 + .6 * t, .6, 4.1 + .6 * q * t), .12)
    cam_(u, 14.6, .06, lz=3.7)


@sh("p12b")
def _(u, s, d, at):
    w = 1.5 + 3.6 * ease(u * 1.2)
    studio(BLUE, .2)
    soil(G, w)
    town(G, k=.7)
    for q in (-2.2, 0, 2.2):
        arrow((q, .8, w - 1.3), (q, .8, w - .1), .15, blu)
    cam_(u, 14.6, -.05, lz=3.6)


@sh("p13a")
def _(u, s, d, at):
    under(u, wl=5.1, x=1.5, d=9.6 - 1.4 * u, lz=3.2, s=s, seep=40, sky=BLUE)
    for i in range(8):
        a = i * PI / 4
        r = 2.25 + .12 * math.sin(s * 6)
        arrow((1.5 + r * math.cos(a), -.3, 3.5 + r * math.sin(a)), (1.5 + 1.4 * math.cos(a), -.3, 3.5 + 1.4 * math.sin(a)), .07, blu)


@sh("p14a")
def _(u, s, d, at):                                              # 壁の近く
    studio(BLUE)
    bx(conc, (0, 0, 4.5), (9, .8, 9))
    for x in (-2.0, .9):
        bx(concd, (x, -.41, 4.5), (.05, .02, 9))
    for z in (2.6, 5.4):
        bx(concd, (0, -.41, z), (9, .02, .05))
    for i in range(26):
        a = _R[i]
        x = (-2.0, .9)[i % 2] + .05 * math.sin(i) if i < 14 else -3.2 + 6.4 * a[0]
        z0 = 7.6 if i < 14 else (2.6, 5.4)[i % 2]
        t = (a[1] + s * (.10 + .15 * a[2])) % 1
        z = z0 - (z0 - .9) * t ** 1.6
        put(DROPS[i], (x, -.52, z), (.14, .10, .22))
        bar(wetm, (x, -.42, z), (x, -.42, z0), .03)
    cam_(u, 11.5, .25, lz=3.4)


@sh("p15a")
def _(u, s, d, at):
    tun_view(u, s, wet=.1 + .9 * ease(u), drops=90)


@sh("p15b")
def _(u, s, d, at):
    under(u, wl=5.1, x=1.5, d=11.4, lz=3.2, s=s, seep=20, sky=TEAL)
    f = pipe([(2.2, -.4, 2.8), (2.2, -.4, G + 1.2)], .16)
    beads(f, 10, s, .7, .17, 20)


@sh("p16a")
def _(u, s, d, at):
    studio(BLUE)
    t = ease(s / (d * .55))
    k = 3.9 * t + .01
    bx(blu, (0, 0, .9 + k / 2), (3.9, 3.9, k))
    num(str(int(270 * t)), 0, -2.3, 5.6, 1.5)
    cam_(u, 14.2, .22, lz=3.5)


@sh("p16b")
def _(u, s, d, at):                                              # お風呂 1 つが 100 杯
    studio(GOLD)
    n = min(13, int(13 * s / (d * .6)) + 1)
    for i in range(n):
        r, c = divmod(i, 3)
        x, z = -2.0 + 2.0 * c + (2.0 if i == 12 else 0), 1.9 + r * .95
        bx(white, (x, 0, z), (1.6, 1.0, .62))
        bx(blu, (x, 0, z + .31), (1.34, .78, .06))
    num(str(n * 100), 0, -.6, 6.9, 1.0, red)
    cam_(u, 14.4, .10, lz=3.7)


@sh("p16xa")
def _(u, s, d, at):
    studio(TEAL)
    bar(steel, (0, .4, 8.6), (0, .4, 6.6), .5)
    bar(blu, (0, .4, 6.6), (0, .4, 1.4), .30 + .02 * math.sin(s * 20))
    bath(u, .05 + 1.0 * ((s / max(.5, d / 2)) % 1), 0, -.08)


@sh("p17a")
def _(u, s, d, at):
    under(u, wl=5.1, x=1.5, d=12.0, lz=3.0, s=s, seep=16, out=True, sky=GRAY)


@sh("p18a")
def _(u, s, d, at):
    studio(TEAL)
    o = GL
    show(o, True)
    o.location = (0, 0, 1.0)
    show(GLW, True)
    GLW.location, GLW.scale = (0, 0, 1.05 + 1.5 * ease(u * 2)), (1, 1, max(.01, ease(u * 2)))
    for i in range(14):
        a = _R[i]
        t = (a[0] + s * .6) % 1
        q = 2.3 + .5 * t
        put(_next("sp", lambda: ball(1, spark, 2)), (q * math.cos(a[1] * 6.3), -.6, 3.4 + q * math.sin(a[1] * 6.3)), .07 * (1 - t))
    cam_(u, 13.2, .1, lz=3.3)


def mini_pond(x, z, dirty, k=1.0):
    pond_cut(x, z, dirty, k)
    bx(soilm, (x, 2.3, z - .8 * k), (3.6 * k, .8, 1.6 * k))


@sh("p19a")
def _(u, s, d, at):
    studio(BLUE)
    mini_pond(0, 5.9, 1, 1.25)
    for i in range(3):
        arrow((-1.2 + 1.2 * i, .2, 8.3), (-1.2 + 1.2 * i, .2, 7.0 + .1 * math.sin(s * 5)), .09, blu)
    cam_(u, 14.2, .05, lz=4.0)


def mini_tun(x, z, s, out=True):
    o = _next("tcut", lambda: lathe("tcut", [(1.25, 0), (1.25, 1.2), (1.08, 1.2), (1.08, 0)], conc, 64))
    show(o, True)
    o.location, o.rotation_euler = (x, 1.3, z), (PI / 2, 0, 0)
    o2 = _next("tback", lambda: cyl((0, 0, 0), 1.1, .1, cream, 64))
    show(o2, True)
    o2.location, o2.rotation_euler = (x, 1.2, z), (PI / 2, 0, 0)
    bx(concd, (x, .7, z - .78), (1.7, 1.0, .25))
    ends(x, .5, z - .65, 1.9)


@sh("p19b")
def _(u, s, d, at):
    studio(BLUE)
    mini_pond(0, 5.9, 1, 1.25)
    mini_tun(0, 2.5, s)
    f = pipe([(1.0, -.2, 1.9), (4.2, -.2, 1.9)], .17, concd)
    beads(f, 8, s, .6, .16)
    cam_(u, 14.2, -.03, lz=4.0)


@sh("p20a")
def _(u, s, d, at):
    studio(BLUE)
    t = ease((s - at.get("管で", d * .4)) / .5)
    for q in (-1, 1):
        x = q * 1.6 * (1 - t)
        bar(steel, (x + q * .25, 0, 3.7), (x + q * 7, 0, 3.7), .85)
        bar(irond, (x + q * .0, 0, 3.7), (x + q * .32, 0, 3.7), 1.12)
        for i in range(6):
            a = i * PI / 3
            bar(yel, (x + q * .0 - .02, -1.0 * math.cos(a), 3.7 + 1.0 * math.sin(a)), (x + q * .45, -1.0 * math.cos(a), 3.7 + 1.0 * math.sin(a)), .09)
    cam_(u, 13.0, .2, lz=3.5)


def road(u, s, v, col=GOLD):
    studio(col, .1)
    bx(conc, (0, 0, .6), (60, 5, .5))
    x = v
    pipe([(-30, 1.3, 1.5), (30, 1.3, 1.5)], .42)
    for i in range(-8, 14):
        bx(irond, (i * 2.2, 1.3, 1.5), (.2, 1.0, 1.0))
        bar(leafd, (i * 3.1 + 1, 3.6, .8), (i * 3.1 + 1, 3.6, 3.2), .13)
        put(_next("tree", lambda: ball(1, leafm, 3)), (i * 3.1 + 1, 3.6, 4.1), (1.05, 1.0, 1.25))
    return x


@sh("p21a")
def _(u, s, d, at):
    x = road(u, s, 9 * u - 3)
    beads(lambda t: (x - 5 + 10 * t, .8, 1.5), 9, s, .3, .2)
    num("2", x, -1.5, 5.8, 1.6)
    look((x + .6, -13.2, 5.0), (x, 0, 3.4), 34, 420)


@sh("p21b")
def _(u, s, d, at):
    x = road(u, s, 2.2 * s, TEAL)
    w = math.sin(s * 7)
    RIDER.put((x, -.9, .87 + .04 * abs(w)), PI / 2, 2.0, ((.5 * w, .4), (-.5 * w, .4)), ((-.5 * w, .2 + .3 * max(0, w)), (.5 * w, .2 + .3 * max(0, -w))), .08)
    num("30", x, 1.0, 5.6, 1.6)
    look((x + .4, -12.8, 4.6), (x, 0, 3.4), 34, 420)


@sh("p22a")
def _(u, s, d, at):
    under(u, wl=5.1, dirty=1, pipe_=max(.02, ease(u * 1.1)), a=.08, sky=BLUE)


@sh("p22b")
def _(u, s, d, at):
    under(u, wl=5.1, dirty=1 - .5 * u, pipe_=1, run=1, s=s, a=.0, d=13.6, sky=BLUE)


@sh("p23a")
def _(u, s, d, at):
    studio(TEAL)
    t = min(1, s / (d * .7))
    num(str(max(1, int(365 * t))), .7, -2.3, 6.0, 1.4)
    for q in (-1, 1):
        bx(rock, (q * 2.9, 0, 2.5), (.4, 3.4, 3.4))
    bx(rock, (0, 0, .7), (6.2, 3.4, .4))
    bar(steel, (-2.2, 0, 7.5), (-2.2, 0, 5.1), .22)
    bar(blu, (-2.2, 0, 5.1), (-2.2, 0, 1.2), .13)
    bx(blu, (0, 0, .9 + 1.45 * t), (5.4, 3.0, 2.9 * t))
    cam_(u, 14.2, .10, lz=3.5)


@sh("p23b")
def _(u, s, d, at):
    studio(GOLD)
    for x, m_ in ((-1.65, pondm), (1.65, blu)):
        bx(rock, (x, 0, 1.35), (3.0, 3.0, .3))
        k = 3.6 if x < 0 else 3.6 * ease(s / (d * .5)) + .01
        bx(m_, (x, 0, 1.5 + k / 2), (2.5, 2.5, k))
    bar(yel, (-3.2, -1.6, 5.1), (3.2, -1.6, 5.1), .05)
    cam_(u, 14.2, .04, lz=3.5)


@sh("p24a")
def _(u, s, d, at):
    pond_view(u, s, 1 - ease(u), 20 + int(70 * u), 5.6, leaf=.5 + .5 * u, flowers=u > .6)


@sh("p25a")
def _(u, s, d, at):
    studio((.004, .006, .010))
    tunnel(s, wet=.10, drops=80)
    nose(0, 16, 3.65, 1.0)
    look((-1.0, -9.2, 4.6), (0, 6, 3.5), 34, 420)


@sh("p25b")
def _(u, s, d, at):                                              # 長い管から、川へ
    studio(BLUE, .4, back=20)
    bx(pondm, (0, 8, .9), (5.0, 40, .5))
    b = bsdf(pondm)
    b["Base Color"].default_value = b["Emission Color"].default_value = (.10, .15, .08, 1)
    for q in (-1, 1):
        bx(conc, (q * 4.2, 10, 2.0), (3.4, 44, 2.6))
        for i in range(7):
            h = 2.0 + 1.3 * ((i * 5 + (q > 0) * 3) % 4)
            bx(concd if i % 2 else conc, (q * 5.0, 3 + i * 4, 3.3 + h / 2), (2.4, 2.8, h))
            for j in range(int(h / .7)):
                bx(cream, (q * 3.78, 3 + i * 4, 3.7 + j * .7), (.04, 2.0, .28))
    bar(steel, (-3.4, 2, 2.6), (-2.0, 2, 2.6), .55)
    bar(blackm, (-2.02, 2, 2.6), (-1.98, 2, 2.6), .46)
    for i in range(70):
        a = _R[i]
        t = (a[0] + s * 1.0) % 1
        put(DROPS[i], (-2.0 + 1.7 * t, 2 + (a[1] - .5) * .7, 2.5 - 1.4 * t * t + .25 * (a[2] - .5)), .17)
    look((.9, -9.5 + u, 6.2), (0, 4, 2.9), 34, 420)


@sh("p26a")
def _(u, s, d, at):
    studio(CREAM)
    dirtb(0, 5, u)


def dirtb(x, n, u):
    for i in range(n):
        o = _next("mud", lambda: ball(1, soil2, 4))
        show(o, True)
        o.location, o.scale = (x, 0, 1.55 + i * 1.08), (.9, .8, .52)
    cam_(u, 14.0, .1, lz=3.5)


@sh("p26b")
def _(u, s, d, at):
    studio(TEAL)
    n = 5 - min(4, int(4 * s / .9))
    dirtb(-1.3, 5, u)
    dirtb(1.3, n, u)
    arrow((1.3, 0, 6.2), (1.3, 0, 2.6), .11, blu)


@sh("p27a")
def _(u, s, d, at):
    tun_view(u, s, wet=.10, drops=110, d=9.5)


@sh("p27b")
def _(u, s, d, at):
    pond_view(u, s, 0, 80, 5.4, d=11.5)


@sh("p28a")
def _(u, s, d, at):
    under(u, wl=5.1, pipe_=1, run=1, s=s, x=-1.2, d=10.4, lz=4.6, sky=BLUE, a=.05)


@sh("p28b")
def _(u, s, d, at):
    tun_view(u, s, wet=.10, drops=60, d=9.8)


@sh("p28c")
def _(u, s, d, at):
    under(u, wl=5.1, pipe_=1, run=1, s=s, seep=24, sky=BLUE, d=14.4 - u)


@sh("p29a")
def _(u, s, d, at):
    pond_view(u, s, 0, 110, 4.2, d=10.5)


@sh("p29b")
def _(u, s, d, at):
    under(u, wl=4.9, pipe_=1, run=1, s=s, seep=16, sky=TEAL, a=-.06, d=13.8 + .6 * u)
