"""IC カードの場面。大写しの机(カード・線・磁石の力)と、改札機(1 = 10cm)を出し入れする。会社の柄・名前は出さない(無地)。"""
kit()
SP = RNG.random((60, 4))


def glowm(name, col, e=0.0, rough=.4):
    m = flat(name, col, rough)
    lit(m, e, col)
    return m


def lit(m, e, col=None):
    b = bsdf(m)
    b["Emission Strength"].default_value = e
    if col:
        b["Emission Color"].default_value = b["Base Color"].default_value = (*col, 1)


GREEN, REDC, BLUEC, ORANGE = (.05, .9, .25), (1, .06, .03), (.04, .35, 1), (1, .42, .05)


# ---- カード(幅 4.3・高さ 2.7、z が表) ----
def plate(name, w, h, t, r, mat):
    """角の丸い板。"""
    c = [(x * (w / 2 - r) + r * math.cos(a), y * (h / 2 - r) + r * math.sin(a))
         for x, y, a0 in ((1, 1, 0), (-1, 1, PI / 2), (-1, -1, PI), (1, -1, 1.5 * PI)) for a in np.linspace(a0, a0 + PI / 2, 8)]
    n = len(c)
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return mesh(name, [(*p, -t / 2) for p in c] + [(*p, t / 2) for p in c], f, mat, False)


def spiral(w, h, n, gap):
    """四角い渦の折れ線。外から内へ。"""
    P = []
    for k in range(n):
        x, y = w / 2 - k * gap, h / 2 - k * gap
        P += [(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0), (-x, -y + gap, 0)]
    return P


def walk(P):
    """折れ線の上の点を 0〜1 で返す関数。"""
    P = [Vector(p) for p in P]
    L = np.cumsum([0] + [(b - a).length for a, b in zip(P, P[1:])])

    def f(t):
        q = (t % 1) * L[-1]
        i = min(len(P) - 2, max(0, int(np.searchsorted(L, q)) - 1))
        return P[i].lerp(P[i + 1], min(1, max(0, (q - L[i]) / max(1e-6, L[i + 1] - L[i]))))
    return f


cardm, card2, inner = flat("cardm", (.02, .42, .34), .3), flat("card2", (.92, .92, .88), .35), flat("inner", (.80, .82, .80), .6)
coilm, chipm, padm, ringm = glowm("coilm", (.95, .42, .12), .15, .3), glowm("chipm", (.03, .03, .035)), flat("padm", (.03, .035, .045), .25), glowm("ringm", BLUEC, 3)
CARD = reg(empty("card"))
TOP, MID = empty("ctop", CARD), empty("cmid", CARD)
plate("p1", 4.3, 2.7, .06, .16, cardm).parent = TOP
_o = plate("p2", 4.0, .42, .02, .02, card2)
_o.parent, _o.location = TOP, (0, -.62, .035)
cyl((1.35, .55, .035), .42, .02, card2, 48, None, TOP)
CSP = spiral(3.9, 2.3, 5, .10)
tube("ccoil", CSP, .026, coilm, 2).parent = MID
box((1.05, -.35, .03), (.42, .42, .09), chipm, .02).parent = MID
prisms("legs", [((1.05 + q * .2, -.35 + y, .02), (1.05 + q * .34, -.35 + y, 0), .014) for q in (-1, 1) for y in (-.13, -.04, .05, .14)]
       + [((1.39, -.40, 0), (1.45, -.74, 0), .02), ((.71, -.30, 0), (.4, -.30, 0), .02), ((.4, -.30, 0), (.4, -.74, 0), .02)], coilm).parent = MID
BOT = plate("p3", 4.3, 2.7, .06, .16, inner)
BOT.parent = CARD
cway = walk(CSP)
LITE, REDS = pool(80, spark), pool(60, red)


def card(p, rot=(0, 0, 0), k=1.0, e=0.0, chip=0.0, top=True, coil=.15):
    """e = 層の開き。chip = チップの明るさ。"""
    show(CARD, True)
    CARD.location, CARD.rotation_euler, CARD.scale = p, rot, (k, k, k)
    show(TOP, top)
    show(MID, not top or e > .02)
    TOP.location, MID.location, BOT.location = (0, 0, .05 + e * 1.1), (0, 0, .02 + e * .45), (0, 0, -.04)
    lit(chipm, chip * 5, ORANGE if chip > .02 else (.03, .03, .035))
    lit(coilm, coil)
    bpy.context.view_layer.update()


def oncard(q):
    return CARD.matrix_world @ (MID.location + Vector(q))


def crun(s, n=26, sp=.25, r=.05):
    """カードの線を電気が走る。"""
    flow(LITE, lambda t: oncard(cway(t)), n, s, sp, r)


# ---- 読み取り機の線と、磁石の力(大写し) ----
RSP = spiral(5.4, 5.4, 4, .28)
RCO = reg(tube("rcoil", RSP, .09, coilm, 3))
RPL = reg(plate("rpl", 6.6, 6.6, .3, .5, padm))
rway = walk(RSP)
LOOPS = {}
for _nm, _m in (("a", glowm("fa", (1, .62, .05), 2.2)), ("b", glowm("fb", (.05, .45, 1), 3))):
    _P = []
    for _r in (3.6, 5.2):
        for _k in range(8):
            _a = 2 * PI * _k / 8 + (.39 if _r > 4 else 0)
            _P.append([(_r * math.sin(t) ** 3 * math.cos(_a), _r * math.sin(t) ** 3 * math.sin(_a), 1.7 * _r * math.sin(t) ** 2 * math.cos(t)) for t in np.linspace(.12, PI - .12, 36)])
    LOOPS[_nm] = reg(tube("loop" + _nm, _P, .028, _m, 1))


def reader(s, on=1.0, z=0.0, n=26, sp=.25, big=.15):
    show(RCO, True)
    show(RPL, True)
    RCO.location, RPL.location = (0, 0, z), (0, 0, z - .28)
    if on:
        flow(REDS, lambda t: rway(t) + Vector((0, 0, z)), n, s, sp, big)


def field(z, amp, up=True, k=1.0):
    o = LOOPS["a" if up else "b"]
    show(o, amp > .03)
    o.location, o.scale = (0, 0, z), (k * amp,) * 3


def flip(s, rate, z=2.7, k=.78):
    """力の向きが上と下に入れかわる。"""
    q = math.sin(s * rate)
    field(z, .35 + .65 * abs(q), q > 0, k)
    if abs(q) > .3:
        if q > 0:
            arrow((0, 0, z + .3), (0, 0, z + .4 + 2.3 * q), .13, yel)
        else:
            arrow((0, 0, z + 2.9), (0, 0, z + 2.6 + 2.2 * q), .13, blu)


# ---- 改札機 ----
bodym, sidem = flat("body", (.62, .64, .66), .35, .2), flat("side", (.16, .18, .20), .4)
PAD, TILT = Vector((0, -4.6, 9.55)), (math.radians(13), 0, 0)
KIND = ("flat", "dent", "slit", "side", "front")
HEAD = {}


def gate(kind):
    g = empty("gate" + kind)
    box((0, 1.4, 4.5), (2.2, 14, 9.0), bodym, .18).parent = g
    for x in (-1.12, 1.12):
        box((x, 1.4, 4.2), (.05, 12.6, 6.2), sidem, .02).parent = g
    h = HEAD[kind] = empty("head" + kind, g, PAD)
    h.rotation_euler = {"front": TILT, "side": (0, math.radians(18), 0)}.get(kind, (0, 0, 0))
    box((0, 0, -.35), (2.1, 2.1, .55), bodym, .12).parent = h
    if kind == "slit":
        for x in (-.55, .55):
            box((x, 0, .02), (.75, 1.8, .34), padm, .05).parent = h
        box((0, 0, -.06), (1.8, 1.8, .05), padm, .02).parent = h
    elif kind == "dent":
        lathe("dent", [(.92, .10), (.88, .11), (.80, .06), (.55, -.03), (0, -.05)], padm, 48).parent = h
        cyl((0, 0, -.25), .92, .1, padm, 48, None, h)
    else:
        plate("pad", 1.7, 1.7, .12, .2, padm).parent = h
    tube("ring", [(.97 * math.copysign(abs(math.cos(a)) ** .55, math.cos(a)), .97 * math.copysign(abs(math.sin(a)) ** .55, math.sin(a)), -.03) for a in np.linspace(0, 2 * PI, 60)], .045, ringm, 2).parent = h
    return reg(g)


G = {k: gate(k) for k in KIND}
SIDE = reg(empty("sideg"))
box((9.2, 1.4, 4.5), (2.2, 14, 9.0), bodym, .18).parent = SIDE
FL = [empty("fl0", SIDE, (1.15, 4.5, 6.2)), empty("fl1", SIDE, (8.05, 4.5, 6.2))]
flapm = flat("flap", (.95, .30, .04), .4)
for i, f in enumerate(FL):
    box((1.65 * (1 - 2 * i), 0, 0), (3.2, .22, 3.4), flapm, .1).parent = f
LID = reg(plate("lidp", 1.7, 1.7, .12, .2, padm))
PCO = reg(tube("pc", RSP, .11, coilm, 2))
PCO.scale = (.27,) * 3


def station(kind="front", door=None, ring=BLUEC, col=GRAY, yaw=0.0):
    studio(col, yaw=yaw, back=20)
    show(G[kind], True)
    G[kind].location = (0, 0, 0)
    lit(ringm, 3.5, ring)
    if door is not None:
        show(SIDE, True)
        FL[0].rotation_euler, FL[1].rotation_euler = (0, 0, PI / 2 * door), (0, 0, -PI / 2 * door)


def onpad(h=0.0, x=0.0, y=0.0):
    """手前に傾いた読み取り面の上。h = 面からの高さ。"""
    a = TILT[0]
    return PAD + Vector((x, y * math.cos(a) - (h + .1) * math.sin(a), y * math.sin(a) + (h + .1) * math.cos(a)))


def rise(s, h, g=1.0):
    """面からふき上がる光。"""
    for i in range(46):
        t, a, r = (SP[i, 0] + s * 1.6) % 1, SP[i, 1] * 2 * PI, .7 * SP[i, 2]
        put(LITE[i], onpad(h * t, r * math.cos(a), r * math.sin(a) - .25 * t), .045 * g)
    glow.location, glow.data.energy = onpad(.7), 40


# ---- 小物 ----
batb = flat("batb", (.03, .03, .035), .3)
BAT = [reg(empty("bat")) for _ in range(5)]
for b in BAT:
    cyl((0, 0, -.3), .42, 1.3, batb, 40, None, b)
    cyl((0, 0, .62), .42, .55, copper, 40, None, b)
    cyl((0, 0, .95), .15, .14, alu, 24, None, b)
WATCH = reg(empty("watch"))
HAND = empty("hand", WATCH)
cyl((0, 0, 0), 1.6, .2, steel, 64, None, WATCH)
cyl((0, 0, .1), 1.45, .06, white, 64, None, WATCH)
prisms("wt", [((1.2 * math.sin(a), 1.2 * math.cos(a), .15), (1.38 * math.sin(a), 1.38 * math.cos(a), .15), .03) for a in np.linspace(0, 2 * PI, 11)[:-1]], blackm).parent = WATCH
prisms("wh", [((0, -.2, .2), (0, 1.15, .2), .045)], red).parent = HAND
SECT = {}
for _nm, _m in (("ok", glowm("sok", (1, .55, .04), .8)), ("ng", glowm("sng", (1, .06, .03), .8))):
    SECT[_nm] = [mesh("sect", [(0, 0, .16)] + [(1.15 * math.sin(a), 1.15 * math.cos(a), .16) for a in (0, .0315, .063)], [(0, 2, 1), (0, 3, 2)], _m, False) for _ in range(20)]
    for i, o in enumerate(SECT[_nm]):
        o.parent, o.rotation_euler = WATCH, (0, 0, -2 * PI * .01 * i)


def watch(p, rot, t, k=1.0, ng=False):
    """1 周 = 1 秒の時計。t 秒まで針が進み、通ったあとが色でうまる。"""
    show(WATCH, True)
    WATCH.location, WATCH.rotation_euler, WATCH.scale = p, rot, (k, k, k)
    HAND.rotation_euler = (0, 0, -2 * PI * t)
    for nm in SECT:
        for i, o in enumerate(SECT[nm]):
            show(o, (nm == "ng") == ng and (i + 1) * .01 <= t + 1e-6)


DOME = reg(ball(1, alpha("dome", (.05, .55, 1), .22, .8), 5))
leather = flat("leather", (.16, .055, .02), .6)
WAL = reg(empty("wal"))
WUP = empty("wup", WAL, (0, 1.75, .25))
plate("w1", 5.4, 3.5, .22, .3, leather).parent = WAL
for _w, _h, _t, _p, _e in ((5.4, 3.5, .22, (0, -1.75, .22), WUP), (4.9, 1.7, .10, (0, -.8, .42), WAL)):
    _o = plate("w2", _w, _h, _t, .2, leather)
    _o.parent, _o.location = _e, _p
WAVE = reg(tube("wave", [(0, 0, 0)] * 140, .06, glowm("wavem", ORANGE, 2), 2))


def wave(fn, w=7.0):
    show(WAVE, True)
    for i, p in enumerate(WAVE.data.splines[0].points):
        x = -w / 2 + w * i / 139
        p.co = (x, 0, fn(x), 1)


# 自転車の輪と、中の磁石
BIKE = reg(empty("bike"))
WHEEL = empty("wheel", BIKE, (0, 0, 5.2))
for _n2, _r, _t, _m in (("tire", 4.6, .26, blackm), ("rim", 4.25, .12, alu)):
    tube(_n2, [(_r * math.cos(a), 0, _r * math.sin(a)) for a in np.linspace(0, 2 * PI, 90)], _t, _m, 4).parent = WHEEL
prisms("spk", [((.3 * math.cos(a + .5 * (-1) ** i), .12 * (-1) ** i, .3 * math.sin(a + .5 * (-1) ** i)), (4.2 * math.cos(a), 0, 4.2 * math.sin(a)), .022) for i, a in enumerate(np.linspace(0, 2 * PI, 29)[:-1])], steel).parent = WHEEL
cyl((0, 0, 0), .35, .7, steel, 32, None, WHEEL).rotation_euler = (PI / 2, 0, 0)
prisms("fork", [((0, y, 5.2), (.9, y, 11.5), .16) for y in (-.5, .5)], cardm).parent = BIKE
cyl((-2.0, -.55, 9.6), .38, 1.5, steel, 32, None, BIKE).rotation_euler = (0, -.35, 0)
cyl((-2.6, -.6, 11.4), .55, .9, blackm, 40, None, BIKE).rotation_euler = (0, PI / 2, 0)
lensm = glowm("lens", (1, .9, .6), 0)
ball(.5, lensm, 3, BIKE, (-3.05, -.6, 11.4), (.4, 1, 1))
prisms("wire", [((-2.1, -.6, 10.3), (-2.5, -.6, 10.9), .05), ((-2.4, -.6, 11.4), (.9, -.5, 11.0), .1), ((-2.0, -.5, 9.6), (.65, -.5, 9.7), .1)], copper).parent = BIKE
MAG = reg(empty("mag"))
box((0, 0, 1.1), (1.1, .7, 2.2), glowm("n", REDC, .25), .08).parent = MAG
box((0, 0, -1.1), (1.1, .7, 2.2), glowm("s", BLUEC, .25), .08).parent = MAG
DCO = [reg(tube("dc", [((1.5 + .1 * (j // 9)) * math.cos(a), (j % 9 - 4) * .1, (1.5 + .1 * (j // 9)) * math.sin(a)) for j in range(27) for a in np.linspace(0, 2 * PI, 30)], .045, coilm, 2)) for _ in range(2)]
BULB = reg(empty("bulb"))
ball(.7, lensm, 4, BULB)
cyl((0, 0, -.8), .4, .8, steel, 32, None, BULB)
ARCL = reg(tube("arcl", [(0, 0, 0)] * 24, .035, yel, 2))
offm = flat("off", (.20, .21, .22), .5)
CARDS = [reg(plate("cc", 4.3, 2.7, .1, .16, cardm if i == 3 else offm)) for i in range(5)]    # ならべる用


def before(k, s):
    lit(lensm, 0)
    LID.scale = (1, 1, 1)
    HEAD["front"].rotation_euler = TILT


# ================ 場面 ================
@sh("a1a")
def _(u, s, d, at):                                              # カードがくるりと回って、こちらを向く
    studio(TEAL)
    card((0, 0, 4.2), (PI / 2 - .25, .12, -1.5 + 1.5 * ease(s / .8)))
    look((.4 - .4 * u, -10.5 + 1.2 * u, 4.6), (0, 0, 3.7), 34, 330)


@sh("a1b")
def _(u, s, d, at):                                              # 改札にふれて、とびらが開く
    station(door=ease((s - .4) / .5), ring=GREEN if s > .35 else BLUEC)
    h = 1 - ease(s / .35)
    card(onpad(1.6 * h, 0, -1.2 * h), TILT, .3)
    look((5.0 - .8 * u, -14.5, 15.5), (1.6, -2.0, 8.3), 32, 700)


@sh("a2a")
def _(u, s, d, at):                                              # 表がはがれて、チップへ寄る
    studio(BLUE)
    e = ease(s / .8)
    card((0, 0, 3), (.55, 0, .1), 1, 1.6 * e, .5 * ease((s - .9) / .5), e < .97)
    p = oncard((1.05, -.35, .1))
    look(lerp((0, -9.5, 8), tuple(p + Vector((-.3, -2.6, 2.4))), ease((s - .5) / 1.5)), lerp((0, 0, 2.6), tuple(p + Vector((0, 0, -.3))), ease((s - .4) / 1.2)), 34, 170)


@sh("a3a")
def _(u, s, d, at):                                              # 電池が集まるが、どれも遠ざかる
    studio(TEAL)
    card((0, 0, 4.4 + .1 * math.sin(s * 2)), (PI / 2 - .5, 0, .3 * math.sin(s)))
    for i, b in enumerate(BAT):
        a, r = 2 * PI * i / 5 + s * 1.3, 3.0 + 7 * ease((s - 1.0) / .9)
        show(b, r < 9.5)
        b.location, b.rotation_euler, b.scale = (r * math.cos(a) * .75, r * math.sin(a) * .6, 4.2 + 1.8 * math.sin(a * 2)), (s * 2 + i, i, 0), (1, 1, 1)
    look((0, -13, 6), (0, 0, 3.6), 34, 420)


@sh("a4a")
def _(u, s, d, at):                                              # 3 枚に、ゆっくり分かれる
    studio(CREAM)
    card((0, 0, 2.6), (.35, 0, .35 - .25 * u), 1, 1.7 * ease((s - .35) / 1.1))
    look((0, -10.5, 7.2), (0, 0, 3.1), 34, 330)


@sh("a5a")
def _(u, s, d, at):                                              # ふちを回る線を、光がなぞる
    studio(BLUE)
    card((0, 0, 3), (.45, 0, .12), 1, .1, 0, False)
    crun(s, 40, .30, .055)
    look(lerp((-1.6, -6.6, 6.8), (.4, -7.4, 7.6), u), (0, 0, 2.6), 34, 170)


@sh("a5b")
def _(u, s, d, at):                                              # 線だけが持ち上がる
    studio(BLUE)
    card((0, 0, 2.4), (.45, 0, .12 + .2 * u), 1, 0, 0, False, .15 + 1.2 * ease(s / .5))
    MID.location = (0, 0, .1 + 1.7 * ease(s / .8))
    look((.4, -8.6, 7.8), (0, 0, 2.8), 34, 190)


@sh("a6a")
def _(u, s, d, at):                                              # 線をたどって、チップに着く
    studio(BLUE)
    card((0, 0, 3), (.45, 0, 0), 1, .1, .25 * ease((s - 1.0) / .3), False)
    q = oncard(lerp((-1.6, -.95, .1), (1.05, -.35, .1), ease(s / 1.2)))
    crun(s, 40, .18, .04)
    look(tuple(q + Vector((-.4, -2.9, 2.6))), tuple(q + Vector((0, 0, -.35))), 34, 55)


@sh("a6b")
def _(u, s, d, at):                                              # 分けた 3 枚を、ぐるりと見る。電池は消える
    studio(CREAM)
    card((0, 0, 2.3), (.2, 0, -.7 + 1.0 * u), 1, 1.9)
    b, g = BAT[0], ease((s - at["ありません"] + .15) / .3)
    show(b, g < .97)
    b.location, b.rotation_euler, b.scale = (0, -2.4, 5.7 + .1 * math.sin(s * 5)), (0, .9, s), (max(.01, 1.1 * (1 - g)),) * 3
    look((0, -11.5, 7.2), (0, 0, 3.0), 34, 360)


@sh("a7a")
def _(u, s, d, at):                                              # カードが改札機の上でとまっている
    station()
    card(onpad(1.5, 0, -.3), TILT, .32)
    look((2.8 - .6 * u, -10.8, 12.6), (0, -4.4, 9.6), 34, 230)


@sh("a7b")
def _(u, s, d, at):                                              # 改札機から光がふき上がり、カードへ
    station(ring=ORANGE)
    card(onpad(1.5, 0, -.3), TILT, .32)
    rise(s, 1.45, min(1, s * 4))
    look((2.2 - .4 * u, -9.0, 11.6), (0, -4.4, 10.0), 34, 160)


@sh("a8a")
def _(u, s, d, at):                                              # ふたがうき、中の線が見える
    station()
    e = ease((s - .1) / .9)
    show(LID, True)
    LID.location, LID.rotation_euler = onpad(.05 + 2.0 * e, 0, .5 * e), (TILT[0] + .5 * e, 0, 0)
    show(PCO, True)
    PCO.location, PCO.rotation_euler = onpad(.05), TILT
    lit(coilm, .8)
    look(lerp((2.6, -10.6, 13.2), (1.2, -7.6, 13.0), ease(u)), (0, -4.5, 9.9), 34, 190)


@sh("a9a")
def _(u, s, d, at):                                              # 線に電気が走る
    studio(BLUE)
    reader(s, 1, 2.0)
    look((0, -11.5 + u, 8.5), (0, 0, 2.2), 34, 300)


@sh("a9b")
def _(u, s, d, at):                                              # 力の輪がふくらむ
    studio(BLUE)
    reader(s, 1, 2.6)
    field(2.7, ease((s - .1) / 1.3), True, .78)
    look(lerp((0, -13.5, 9), (4.5, -14.0, 7.5), u), (0, 0, 2.8), 34, 330)


@sh("a10a")
def _(u, s, d, at):                                              # 上向きと下向きが入れかわる
    studio(BLUE)
    reader(s if math.sin(s * 5) > 0 else -s, 1, 2.6)
    flip(s, 5)
    look((-3.5 + 3 * u, -14.0, 7.8), (0, 0, 2.9), 34, 330)


@sh("a11a")
def _(u, s, d, at):                                              # だんだん速く
    studio(BLUE)
    reader(s, 1, 2.6)
    flip(s, 9 + 9 * s)
    look((0, -13.6 + 2.0 * u, 7.4), (0, 0, 2.9), 34, 330)


@sh("a11b")
def _(u, s, d, at):                                              # 波がびっしりつまっていく
    studio(BLUE)
    f = 1.2 + 9 * ease(s / 1.3)
    wave(lambda x: 4.9 + 1.5 * math.sin(x * f + s * 22))
    reader(s, 1, 1.2)
    look((0, -12.5, 5.5), (0, 0, 3.6), 34, 300)


@sh("a12a")
def _(u, s, d, at):                                              # カードが下りてくる
    studio(BLUE)
    reader(s, 1, 1.6)
    field(1.7, 1, math.sin(s * 9) > 0, .74)
    card((0, 0, 7.2 - 3.2 * ease(s / 1.3)), (0, 0, .15), 1.1)
    look((3.4, -13.6, 8.2), (0, 0, 3.4), 34, 330)


@sh("a13a")
def _(u, s, d, at):                                              # 力の輪が、カードの線の中を通る
    studio(BLUE)
    reader(s, 1, 1.4)
    field(1.5, 1, math.sin(s * 6) > 0, .80)
    card((0, 0, 3.6), (0, 0, .1), 1.05, 0, 0, False, .3)
    show(BOT, False)
    for i in range(24):
        t = (SP[i, 0] + s * 1.3) % 1
        put(LITE[i], ((SP[i, 1] - .5) * 3.2, (SP[i, 2] - .5) * 1.8, 1.6 + 4.6 * t), .06 * min(1, 5 * t, 5 * (1 - t)))
    look(lerp((-4.5, -11.5, 8.5), (-1.0, -11.0, 7.2), u), (0, 0, 3.1), 34, 280)


@sh("a14a")
def _(u, s, d, at):                                              # 矢印が上下に入れかわる
    studio(BLUE)
    reader(s, 1, 1.0)
    card((0, 0, 3.2), (0, 0, .1), 1.05, 0, 0, False, .3)
    show(BOT, False)
    up, g = int(s / .33) % 2 == 0, ease((s % .33) / .2)
    for x in (-1.1, 0, 1.1):
        arrow((x, 0, 2.0 if up else 5.0), (x, 0, 2.0 + 3.0 * g if up else 5.0 - 3.0 * g), .11, yel if up else blu)
    look((-.8, -10.0, 6.6), (0, 0, 3.0), 34, 250)


@sh("a14b")
def _(u, s, d, at):                                              # カードの線に電気が生まれて、走り出す
    studio(BLUE)
    e = ease((s - .5) / .8)
    card((0, 0, 3.2), (.35, 0, .1), 1.05, 0, 0, False, .2 + 1.3 * e)
    crun(s, int(40 * min(1, .1 + e)), .35, .065)
    look(lerp((-1.0, -8.0, 7.4), (.6, -6.8, 6.8), u), (0, 0, 2.7), 34, 170)


@sh("a15a")
def _(u, s, d, at):                                              # 自転車の輪が回り、ライトがつく
    studio(CREAM)
    show(BIKE, True)
    WHEEL.rotation_euler = (0, -s * 7, 0)
    g = ease((s - .5) / .5)
    lit(lensm, 14 * g, (1, .85, .5))
    glow.location, glow.data.energy, glow.data.color = (-4.2, -.8, 11.4), 500 * g, (1, .85, .5)
    look((-3.5 + u, -20, 8.8), (-.6, 0, 6.6), 34, 900)


@sh("a15b")
def _(u, s, d, at):                                              # 磁石が、線の中で回る
    studio(CREAM)
    show(MAG, True)
    MAG.location, MAG.rotation_euler, MAG.scale = (0, 0, 3.6), (0, s * 9, 0), (.62,) * 3
    for i, o in enumerate(DCO):
        show(o, True)
        o.location, o.scale = (0, -.55 + 1.1 * i, 3.6), (1.35, 1, 1.35)
    show(BULB, True)
    BULB.location = (0, .3, 7.3)
    lit(lensm, 6 + 6 * abs(math.sin(s * 9)), (1, .85, .5))
    look((-3.0 + .8 * u, -10.5, 5.8), (0, 0, 4.3), 34, 330)


@sh("a16a")
def _(u, s, d, at):                                              # 電気が集まり、チップが光り出す
    studio(BLUE)
    e = ease((s - at["目を"] + .1) / .35)
    card((0, 0, 3), (.45, 0, 0), 1, .1, e, False, .6)
    crun(s, 40, .3, .045)
    q = oncard((1.05, -.35, .1))
    glow.location, glow.data.energy = q + Vector((0, 0, .7)), 26 * e
    look(tuple(q + Vector((-1.2 + 1.0 * u, -4.2 + 1.0 * u, 3.4 - .5 * u))), tuple(q + Vector((-.1, 0, -.5))), 34, 70)


@sh("a16ca")
def _(u, s, d, at):                                              # 電池は倒れて落ちていき、カードは残る
    studio(TEAL)
    card((0, 0, 5.4), (PI / 2 - .45, 0, .25 * math.sin(s * 1.5)))
    for i, b in enumerate(BAT[:3]):
        t = s - .5 - .35 * i
        show(b, t < .9)
        b.location, b.rotation_euler, b.scale = ((i - 1) * 1.7, -1.2, 1.0 - 8 * max(0, t - .35) ** 2), (0, PI / 2 * ease(t / .4), 0), (1, 1, 1)
    look((0, -13.0, 5.8), (0, 0, 3.4), 34, 420)


@sh("a17a")
def _(u, s, d, at):                                              # 返事の光が、とちゅうで消えてしまう
    studio(BLUE)
    reader(0, 0, 1.2)
    card((0, 0, 6.4), (0, 0, .15))
    for i in range(6):
        t = (s * .9 + i / 6) % 1
        put(LITE[i], (0, -.4, 6.0 - 2.4 * ease(t * 1.4)), .16 * max(0, 1 - max(0, t - .6) * 2.6))
    look((3.0 - 1.0 * u, -13.6, 7.0), (0, 0, 3.6), 34, 330)


@sh("a18a")
def _(u, s, d, at):                                              # 線をゆっくり電気が回る
    studio(BLUE)
    card((0, 0, 3), (.4, 0, -.15 + .3 * u), 1.05, .1, 1, False, .4)
    crun(s, 40, .16, .05)
    look((0, -8.0, 7.6), (0, 0, 2.6), 34, 180)


@sh("a18b")
def _(u, s, d, at):                                              # 強く、弱く
    studio(BLUE)
    q = s < at["弱めたり"]
    card((0, 0, 3), (.4, 0, .15), 1.05, .1, 1, False, 2.4 if q else .1)
    crun(s, 40, .30 if q else .10, .085 if q else .028)
    look((0, -7.4, 7.2), (0, 0, 2.6), 34, 180)


def beat(s, rate=4.0):
    """強・弱のならび(返事の見本)。"""
    return (1, 0, 1, 1, 0, 1, 0, 0)[int(s * rate) % 8]


@sh("a19a")
def _(u, s, d, at):                                              # カードの強弱に合わせて、下の線の光がゆれる
    studio(BLUE)
    b = beat(s)
    card((0, 0, 5.8), (0, 0, .12), 1, 0, 1, False, 2.4 if b else .1)
    show(BOT, False)
    crun(s, 30, .25, .08 if b else .03)
    reader(s, 1, 1.3, 26, .25, .16 if beat(max(0, s - .12)) else .07)
    field(1.4, 1 if b else .90, True, .84)
    look(lerp((3.6, -14.0, 9.0), (2.0, -13.0, 6.6), ease(u)), (0, 0, 3.2), 34, 330)


@sh("a19b")
def _(u, s, d, at):                                              # 波の高さが、強弱になって流れる
    studio(BLUE)
    wave(lambda x: 4.9 + (1.5 if beat(x * .8 + s * 2 + 40, 1.0) else .55) * math.sin(x * 9 + s * 30))
    reader(s, 1, 1.0, 26, .25, .16 if beat(s * 2 + 40, 1.0) else .07)
    look((0, -12.5, 5.6), (0, 0, 3.5), 34, 300)


@sh("a20a")
def _(u, s, d, at):                                              # 輪の明かりが緑に変わる
    station(ring=GREEN if s > .55 else BLUEC)
    card(onpad(.06), TILT, .3)
    look((1.8, -8.8 + .5 * u, 12.6), (0, -4.6, 9.5), 34, 200)


@sh("a20b")
def _(u, s, d, at):                                              # とびらが開き、通りぬける
    station(door=ease((s - .1) / .45), ring=GREEN)
    look((4.6, -13 + 9 * ease(u), 10.8 - .6 * u), (4.6, 4.5, 6.8), 28, 700)


@sh("a21a")
def _(u, s, d, at):                                              # 時計の針が 0.2 秒で止まる
    studio(GOLD)
    watch((0, 0, 4.4), (PI / 2 - .12, 0, 0), .2 * min(1, max(0, s - .75) / .2), 1.7)
    look((-.8 + .8 * u, -10.8 + .8 * u, 4.8), (0, 0, 3.7), 34, 330)


@sh("a22a")
def _(u, s, d, at):                                              # とびらがしまり、赤い明かり
    t = s - at["大失敗"] + .1
    station("flat", 1 - ease(t / .15), REDC if t > 0 else BLUEC, RED if t > 0 else GRAY)
    card(PAD + Vector((0, 0, .5 + .1 * math.sin(s * 6))), (0, 0, 0), .3)
    look((4.6 - .6 * u, -15.6, 15.2), (1.4, -2.0, 8.2), 32, 700)


@sh("a23a")
def _(u, s, d, at):                                              # 5 回かざす
    station("flat")
    t = max(0, s - .5) / .42
    card(PAD + Vector((0, 0, .35 + 1.3 * abs(math.cos(PI * t)))), (0, .1 * math.sin(t * 3), 0), .3)
    look((3.0 - .5 * u, -11.0, 12.4), (0, -4.5, 9.9), 34, 240)


@sh("a23b")
def _(u, s, d, at):                                              # 5 枚のうち、1 枚だけ色がつく
    studio(RED)
    for i, o in enumerate(CARDS):
        g = ease((s - .08 * i) / .3)
        show(o, g > .02)
        o.location, o.rotation_euler, o.scale = (0, -1.6 * ease((s - .8) / .3) if i == 3 else 0, 8.2 - 1.75 * i), (PI / 2 - .15, 0, 0), (.58 * g,) * 3
    look((1.6 - u, -13.5, 5.8), (0, 0, 3.8), 34, 380)


@sh("a24a")
def _(u, s, d, at):                                              # 面から 10cm の高さを、矢で示す
    station("flat")
    show(DOME, True)
    p = PAD + Vector((1.35, -.2, .05))
    DOME.location, DOME.scale = PAD + Vector((0, 0, .05)), (ease((s - .1) / .6) + .01,) * 3
    arrow2(p, p + Vector((0, 0, max(.02, ease((s - .8) / .5)))), .035)
    look((1.6 - .6 * u, -10.0, 11.0), (.2, -4.5, 9.8), 34, 200)


@sh("a24ca")
def _(u, s, d, at):                                              # 力がふくらもうとして、ふたに当たって止まる
    station("flat")
    show(DOME, True)
    t = s - at["法律で"] + .15
    DOME.location, DOME.scale = PAD + Vector((0, 0, .05)), (min(1, .55 + .75 * abs(math.sin(s * 3.2))),) * 3
    show(LID, t > 0)
    LID.location, LID.rotation_euler, LID.scale = PAD + Vector((0, 0, 1.18 + 1.6 * (1 - ease(t / .3)))), (0, 0, 0), (1.35, 1.35, 1)
    look((2.6 - 1.2 * u, -10.4, 11.4), (0, -4.5, 9.9), 34, 210)


@sh("a25a")
def _(u, s, d, at):                                              # カードが面の上を、さっと通りすぎる
    station("flat")
    for t0 in (.25, 1.35):
        t = (s - t0) / .75
        if 0 < t < 1:
            card(PAD + Vector((.1, -6 + 14 * t, .8 + 1.4 * (2 * t - .85) ** 2)), (.25 - .5 * t, 0, 0), .3)
    look((5.4 - .5 * u, -11.6, 12.4), (.2, -3.6, 9.6), 32, 330)


@sh("a25b")
def _(u, s, d, at):                                              # 針が 0.2 秒の前で止まる。赤い。黄色の印が 0.2 秒
    studio(RED)
    watch((0, 0, 4.4), (PI / 2 - .12, 0, .1 * math.sin(s * 14) * max(0, 1 - s)), .11 * min(1, s / .3), 1.7, True)
    v = Vector((math.sin(.4 * PI), 0, math.cos(.4 * PI)))
    bar(yel, Vector((0, -.6, 4.4)) + v * 2.0, Vector((0, -.6, 4.4)) + v * 2.7, .08)
    look((.8 - .8 * u, -10.9, 4.8), (0, 0, 3.7), 34, 330)


@sh("a26a")
def _(u, s, d, at):                                              # 5 台が立ち上がり、その前を横に流れる
    studio(TEAL, back=22)
    lit(ringm, 3, BLUEC)
    for i, k in enumerate(KIND):
        show(G[k], True)
        G[k].location = ((i - 2) * 4.2, 0, -11 * (1 - ease((s - .3 * i) / .5)))
    x = -7 + 14 * ease(s / d)
    look((x * .9 + 2, -17, 16.5), (x * .75, -3.5, 8.4), 34, 900)


def close(kind, u, dx=1.8, y=-9.6, z=13.6):
    station(kind, None, BLUEC, TEAL)
    look((dx - .8 * u, y, z), (0, -4.6, 9.35), 34, 240)


@sh("a27a")
def _(u, s, d, at):
    close("dent", u)


@sh("a27b")
def _(u, s, d, at):
    close("slit", u, -1.6)


@sh("a27c")
def _(u, s, d, at):                                              # 横に傾けた形。カードも横に傾く
    close("side", u, .6, -11.0, 12.0)
    a, h = math.radians(18), .3 + 1.2 * (1 - ease(s / .8))
    card(PAD + Vector((math.sin(a) * h, 0, math.cos(a) * h)), (0, a, 0), .3)


@sh("a28a")
def _(u, s, d, at):
    station("front", None, ORANGE, GOLD)
    look((2.6 - .8 * u, -13.0 + 1.8 * u, 13.0), (0, -4.4, 9.0), 34, 330)


@sh("a28b")
def _(u, s, d, at):                                              # 横から。頭がゆっくり手前にたおれる
    station("front", None, ORANGE, GOLD, .8)
    HEAD["front"].rotation_euler = (TILT[0] * ease((s - .3) / .9), 0, 0)
    look((11.0, -11.4 + .8 * u, 11.2), (0, -4.2, 9.0), 40, 420)


@sh("a29a")
def _(u, s, d, at):                                              # 13 度を、2 本の線で見せる
    station("front", None, ORANGE, GOLD, PI / 2)
    p, L, g = PAD + Vector((1.3, .95, .32)), 3.1, ease((s - .2) / .4)
    a = TILT[0] * g
    bar(blu, p, p + Vector((0, -L, 0)), .035)
    bar(yel, p, p + Vector((0, -L * math.cos(a), -L * math.sin(a))), .035)
    show(ARCL, g > .2)
    for i, q in enumerate(ARCL.data.splines[0].points):
        b = a * i / 23
        q.co = (*(p + Vector((0, -2.6 * math.cos(b), -2.6 * math.sin(b)))), 1)
    look((9.5, -6.2 + .4 * u, 10.6), (0, -5.0, 9.3), 44, 330)


@sh("a30a")
def _(u, s, d, at):                                              # 通る人の目から。面がこちらを向く
    station()
    t = ease((s - .5) / 1.3)
    card(onpad(1.5 * (1 - t) + .25, 0, -2.6 * (1 - t)), (TILT[0] + .3 * (1 - t), 0, 0), .3)
    look((.3, -11.4 + 1.6 * u, 14.6 - .6 * u), (0, -4.4, 9.0), 34, 300)


@sh("a30b")
def _(u, s, d, at):                                              # 当たって、ぴたりと止まる
    station(ring=GREEN if s > .9 else BLUEC)
    card(onpad(.7 * (1 - ease(s / .28)) + .05), TILT, .3)
    look((3.6 - .6 * u, -9.6, 11.4), (0, -4.6, 9.5), 36, 230)


@sh("a31a")
def _(u, s, d, at):                                              # かざしたまま
    station(ring=REDC)
    card(onpad(1.1 + .12 * math.sin(s * 5)), TILT, .3)
    look((3.0, -10.4, 11.8), (0, -4.5, 9.8), 34, 230)


@sh("a31b")
def _(u, s, d, at):                                              # ういたカードが、ふれる。輪が緑に
    t = ease((s - at["「ふれて」と"] + .1) / .3)
    station(ring=GREEN if t > .9 else REDC)
    card(onpad((1.05 + .08 * math.sin(s * 5)) * (1 - t) + .05), TILT, .3)
    look((3.0 - 1.4 * u, -10.4 + 1.2 * u, 11.8), (0, -4.5, 9.7), 34, 230)


@sh("a32a")
def _(u, s, d, at):                                              # もう一度、光がカードへ
    a = ease(s / .5)
    station(ring=ORANGE)
    card(onpad(1.3, 0, -.2), TILT, .34, 0, 0, False, 1.6 * a)
    rise(s, 1.2, a)
    look((-2.4 + 1.2 * u, -9.2, 12.0), (0, -4.5, 9.9), 34, 170)


@sh("a32b")
def _(u, s, d, at):                                              # 傾いた面に当てたまま、時計が 0.2 秒まで進む
    station(ring=GREEN if s > at["13度の"] else BLUEC, col=GOLD)
    card(onpad(.05 + .5 * (1 - ease(s / .3))), TILT, .3)
    watch((0, -3.0, 12.6), (PI / 2 - .35, 0, 0), .2 * min(1, max(0, s - .3) / .9), .72)
    look((2.6 - 1.6 * u, -12.4, 13.2), (0, -4.0, 10.4), 34, 300)


@sh("a33a")
def _(u, s, d, at):                                              # 財布がとじて、カードが中にかくれる
    studio(BLUE)
    show(WAL, True)
    WAL.location, WAL.rotation_euler, WAL.scale = (0, 0, 2.6), (.5, 0, .1), (1, 1, 1)
    WUP.rotation_euler = (-2.6 + 2.6 * ease((s - 1.0) / 1.2), 0, 0)
    card(tuple(Vector((0, 0, 2.6)) + Vector((-.02, .15, .30))), (.5, 0, .1), .9)
    look((0, -10.0 + .6 * u, 8.2), (0, 0, 2.8), 34, 190)


@sh("a34a")
def _(u, s, d, at):                                              # 財布ごと、改札へ
    station()
    show(WAL, True)
    t = ease((s - .2) / 1.0)
    WAL.location, WAL.rotation_euler, WAL.scale = onpad(1.6 * (1 - t) + .06, 0, -1.8 * (1 - t)), TILT, (.3,) * 3
    WUP.rotation_euler = (0, 0, 0)
    look((3.2 - .4 * u, -11.2, 12.6), (0, -4.5, 9.6), 34, 260)


@sh("a34b")
def _(u, s, d, at):                                              # カードの中が見え、チップが光る。とびらが開く
    g, v = ease((s - at["目を"] + .2) / .3), ease((s - at["目を"]) / 1.6)
    station(door=ease((s - at["目を"] - .1) / .6), ring=GREEN if g > .5 else BLUEC)
    card(onpad(.1), TILT, .3, 0, g, False, .2 + 1.6 * g)
    crun(s, int(40 * g), .35, .02)
    glow.location, glow.data.energy = onpad(.8), 30 * g
    look(lerp((1.6, -7.6, 11.8), (5.2, -14.6, 15.2), v), lerp((.1, -4.6, 9.5), (1.7, -2.0, 8.3), v), 33, 200 + 450 * v)
