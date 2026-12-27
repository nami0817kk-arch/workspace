"""IH の場面。台の上の面(ガラス)が z=1.0。断面は手前半分を切った形(lathe の 0〜PI = 奥半分)。形はどの製品でもない想像図。"""
kit()
SP = RNG.random((500, 6))
casem, topm, ringm = flat("casem", (.86, .87, .88), .3), flat("topm", (.02, .022, .028), .08), flat("ringm", (.55, .57, .60), .4)
glassm = alpha("glassm", (.65, .85, .95), .30, .1, .05)
iron, ironc, alum = flat("iron", (.10, .105, .115), .45, .6), flat("ironc", (.22, .23, .25), .4, .7), flat("alum", (.78, .80, .83), .22, .9)
hotb = glowm("hotb", (.10, .105, .115), 0, .45)
copper = flat("copper", (.85, .36, .14), .28, .85)
wat = alpha("wat", (.05, .38, .80), .62, .22, .08)
bub = alpha("bub", (.85, .95, 1), .55, .5)
knob, ledm = flat("knob", (.03, .03, .035), .4), flat("ledm", (1, .10, .04), .3, 0, 5)
nm, sm = flat("nm", (.85, .06, .04), .4, 0, .3), flat("sm", (.04, .16, .75), .4, 0, .3)
elec, elecb = flat("elec", (1, .85, .10), .4, 0, 3), flat("elecb", (.30, .75, 1), .4, 0, 3)
fieldm = alpha("fieldm", (.35, .75, 1), .75, 2.2)
fluxr = alpha("fluxr", (1, .35, .25), .75, 2.2)
clothm, woodt = flat("clothm", (.55, .12, .12), .9), flat("woodt", (.45, .27, .13), .7)
redl = flat("redm", (1, .07, .03), .3, 0, .9)

# ---- 台(まるごと) ----
IHB = reg(empty("ihb"))
box((0, 0, .50), (3.5, 3.3, .86), casem, .12).parent = IHB
box((0, 0, .965), (3.3, 3.1, .07), topm, .03).parent = IHB
tube("ring", [(1.18 * math.cos(a), 1.18 * math.sin(a) + .15, 1.004) for a in np.linspace(0, 2 * PI, 80)], .014, ringm, 2).parent = IHB
box((0, -1.67, .52), (1.7, .05, .34), knob, .02).parent = IHB
for i in range(5):
    ball(.05, ledm, 2, IHB, (-.5 + .25 * i, -1.71, .52))

# ---- 台(断面) ----
IHC = reg(empty("ihc"))
box((0, 1.0, .10), (3.5, 2.0, .10), casem, .02).parent = IHC
for q in (-1, 1):
    box((q * 1.72, 1.0, .50), (.08, 2.0, .86), casem, .02).parent = IHC
box((0, 1.98, .50), (3.5, .06, .86), casem, .01).parent = IHC
o = box((0, 1.0, .965), (3.5, 2.0, .07), glassm, 0)
o.parent = IHC


def spiral(half, r0=.22, r1=1.12, turns=9, z=.62, n=700):
    P = []
    for t in np.linspace(0, 1, n):
        a = 2 * PI * turns * t
        r = r0 + (r1 - r0) * t
        P.append((r * math.cos(a), r * math.sin(a), z))
    return P


COIL = reg(tube("coil", spiral(False), .042, copper, 3))         # まるごとのコイル
CORE = reg(empty("core"))                                        # 断面のコイル: 奥半分の輪と、切り口の丸
for i in range(9):
    r = .24 + .108 * i
    tube("cr", [(r * math.cos(a), r * math.sin(a) + .02, .62) for a in np.linspace(0, PI, 40)], .044, copper, 3).parent = CORE
    for q in (-1, 1):
        ball(.052, copper, 3, CORE, (q * r, 0, .62))


def pan_(m, mb, cut, wall=1.45):
    """鍋。底は別の材料(熱くなる)。"""
    a1 = PI if cut else 2 * PI
    e = reg(empty("pan"))
    lathe("pw", [(1.18, .04), (1.26, .14), (1.28, .30), (1.28, wall), (1.36, wall + .02), (1.36, wall + .07), (1.21, wall + .07), (1.21, .32), (1.18, .20), (1.10, .13)], m, 72, 0, a1).parent = e
    lathe("pb", [(0, 0), (1.12, 0), (1.18, .04), (1.10, .13), (0, .13), (0, 0)], mb, 72, 0, a1).parent = e
    for q in (-1, 1):
        o = tube("ph", [(q * 1.27, .28, wall - .22), (q * 1.62, .22, wall - .20), (q * 1.62, -.22 if not cut else .02, wall - .20)] + ([] if cut else [(q * 1.27, -.28, wall - .22)]), .055, m, 3)
        o.parent = e
    return e


PAN, PANC, PANA, PANAC = pan_(iron, hotb, False), pan_(ironc, hotb, True), pan_(alum, alum, False), pan_(alum, alum, True)
WATC = reg(lathe("watc", [(0, .14), (1.09, .14), (1.19, .32), (1.20, 1.08), (0, 1.08)], wat, 64, 0, PI))
WATF = reg(cyl((0, 0, 0), 1.20, .04, flat("watf", (.10, .42, .80), .06, 0, .3), 64))
BUB = pool(70, bub, 2, False)
BLT = pool(260, elec, 2, False)
BLB = pool(140, elecb, 2, False)
FLX = pool(260, fieldm, 2, False)
FLR = pool(260, fluxr, 2, False)
FOIL = reg(empty("foil"))
_n = 64
_v, _f = [], []
for i in range(_n):
    a = 2 * PI * i / _n
    for r in (.42, 1.08):
        _v.append((r * math.cos(a), r * math.sin(a), .025 * math.sin(a * 9 + r * 5)))
for i in range(_n):
    j = (i + 1) % _n
    _f.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
mesh("fl", _v, _f, alum, False).parent = FOIL
tube("fle", [(1.08 * math.cos(a), 1.08 * math.sin(a), .025 * math.sin(a * 9 + 5.4)) for a in np.linspace(0, 2 * PI, 90)], .018, alum, 2).parent = FOIL
CYLG = reg(empty("cylg"))
lathe("cg", [(.30, 0), (.34, 0), (.34, 2.6), (.30, 2.6)], alpha("cgm", (.85, .95, 1), .25, .25, .05), 40).parent = CYLG
MAGS = []                                                        # 棒磁石(上半分 N、下半分 S)
for i in range(4):
    e = reg(empty("mag"))
    box((0, 0, .32), (.42, .42, .64), nm, .03).parent = e
    box((0, 0, -.32), (.42, .42, .64), sm, .03).parent = e
    MAGS.append(e)
HOLDM = reg(empty("holdm"))                                      # 台所用の磁石(丸)
cyl((0, 0, 0), .34, .20, nm, 40, None, HOLDM)
cyl((0, 0, -.15), .20, .14, knob, 32, None, HOLDM)
CLOTH = reg(box((0, 0, 1.03), (3.0, 2.8, .05), clothm, .02))
FL = pool(26, flat("flm", (.25, .55, 1), .5, 0, 5), 2, False)
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.6, .15, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
CUBES = pool(10, flat("cubem", (1, .72, .10), .4, 0, .6), 1)
CUB = [reg(box((0, 0, 0), (.42, .42, .42), flat("cub", (1, .70, .08), .4, 0, .4), .05)) for _ in range(9)] + [reg(box((0, 0, 0), (.42, .42, .42), flat("cubg", (.25, .27, .30), .6), .05))]
BUND = [reg(cyl((0, 0, 0), 1, 1, copper, 14)) for _ in range(50)]
_hx = []
for r in range(-26, 27):
    for q in range(-26, 27):
        x, y = q + .5 * r, r * .866
        if x * x + y * y < 21.3 ** 2:
            _hx.append((x * x + y * y, x, y))
_hx.sort()
_hx = _hx[:1600]
_c = cyl((0, 0, 0), .0225, 1.0, copper, 8)
THIN = reg(empty("thin"))
_c.parent, _c.location, _c.rotation_euler = THIN, (_hx[0][1] * .05, 0, _hx[0][2] * .05), (PI / 2, 0, 0)
for d2, x, y in _hx[1:]:
    c = copy(_c)
    c.parent, c.location, c.rotation_euler = THIN, (x * .05, 0, y * .05), (PI / 2, 0, 0)


def before(k, s):
    lit(hotb, 0, (.10, .105, .115))


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def heatpan(e):
    lit(hotb, 2.6 * e, tuple(a + (b - a) * min(1, 1.3 * e) for a, b in zip((.10, .105, .115), (1, .13, .015))))


def at_(e, p, rz=0.0):
    show(e, True)
    e.location, e.rotation_euler = p, (0, 0, rz)


def boil(s, e=1.0, z=1.0):
    show(WATC, True)
    WATC.location = (0, 0, z)
    for i in range(70):
        a = SP[i]
        t = (a[0] + s * (.7 + .6 * a[1])) % 1
        r, an = 1.0 * math.sqrt(a[2]), PI * a[3]
        if a[4] < e:
            put(BUB[i], (r * math.cos(an), r * math.sin(an) * .8, z + .18 + .86 * t), .035 + .08 * t)


def swirl(P, s, z, n, r0=.12, r1=1.05, sp=1.0, size=.045, y0=0.0, cut=False):
    """底で うずを巻く電気。"""
    for i in range(n):
        a = SP[i]
        r = r0 + (r1 - r0) * ((i % 6) + .5) / 6
        an = 2 * PI * (a[0] + s * sp * (.5 + .25 / (.4 + r)))
        y = r * math.sin(an)
        if cut and y < 0:
            an = an % (2 * PI)
            put(P[i], (0, 0, 0), 0)
            continue
        put(P[i], (r * math.cos(an), y + y0, z), size)


def flux(P, s, n=120, up=1, amp=1.0, z=.62, cut=True, top=1.0):
    """コイルから出る磁力の輪。"""
    for i in range(n):
        a = SP[i]
        q = 1 if i % 2 else -1
        k = i % 8 // 2                                           # 大きさ 4 段
        w, h = .34 + .12 * k, (.32 + .24 * k) * amp * top
        th = 2 * PI * ((a[0] + up * s * .7) % 1)
        x = .66 + w * math.cos(th)
        put(P[i], (q * x, -.06 if cut else -.06, z + h * math.sin(th)), .042)


def mag(i, p, flip, k=1.0):
    e = MAGS[i]
    show(e, True)
    e.location, e.rotation_euler, e.scale = p, (0, flip * PI, 0), (k, k, k)


# ================ 場面 ================
@sh("i1a")
def _(u, s, d, at):                                              # 炎にばつ → 火がない
    studio(BLUE, back=6)
    at_(IHB, (0, 0, .35), .25)
    c = at["火が"]
    for i in range(26):
        a = 2 * PI * i / 26
        k = 1 - ease((s - c - .15) / .3)
        put(FL[i], (.95 * math.cos(a), .95 * math.sin(a), 1.62), (.07 * k, .07 * k, (.30 + .08 * math.sin(s * 20 + i * 2)) * k) if k > .02 else 0)
    t = ease((s - c + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -1.7, 1.9), (.8 + .6 * (1 - t),) * 3
    cap((1.2 - .5 * u, -9.6, 5.0), (0, 0, 1.35), 460)


@sh("i1b")
def _(u, s, d, at):                                              # ぐらぐらわく
    studio(BLUE, back=6)
    at_(IHB, (0, 0, .1), .15)
    at_(PAN, (0, .1, 1.13))
    show(WATF, True)
    WATF.location = (0, .1, 2.30 + .02 * math.sin(s * 18))
    for i in range(60):
        a = SP[i]
        t = (a[0] + s * 1.6) % 1
        r, an = 1.1 * math.sqrt(a[2]), 2 * PI * a[3]
        put(BUB[i], (r * math.cos(an), .1 + r * math.sin(an), 2.30 + .05 * t), .13 * math.sin(PI * t))
    steam(s + 2, 0, 2.7, 1.6, 2.6, 22, .8)
    cap((.9 - .5 * u, -8.6, 5.4), (0, 0, 1.9), 440)


@sh("i2a")
def _(u, s, d, at):                                              # 台か、鍋か
    studio(RED, back=6)
    at_(IHB, (0, 0, .1), .15)
    at_(PAN, (0, .1, 1.13 + .9 * ease((s - .2) / .5)))
    e = ease((s - at["作って"]) / .4)
    if e > .05:
        for z in (.75, 2.85):
            arrow((-2.55 + 0, -.6, z), (-2.55 + .75 * e, -.6, z), .09, yel)
    cap((.9 - .5 * u, -10.4, 4.0), (-.1, 0, 1.75), 480)


@sh("i2b")
def _(u, s, d, at):                                              # 鍋の底が赤くなる
    studio(RED, back=6)
    at_(IHB, (0, 0, .1), .15)
    at_(PAN, (0, .1, 2.03))
    heatpan(ease((s - at["鍋の"] + .1) / .4))
    glow.location, glow.data.color, glow.data.energy = (0, -.4, 1.6), (1, .3, .06), 110 * ease((s - at["鍋の"] + .1) / .4)
    cap((.5 - .4 * u, -9.2, 1.5), (0, 0, 2.0), 440)


@sh("i3a")
def _(u, s, d, at):                                              # ガラスの板が上がり、下にコイル
    studio(TEAL, back=6)
    at_(IHC, (0, 0, 0))
    show(COIL, True)
    COIL.location, COIL.rotation_euler = (0, .95, .10), (0, 0, 0)
    e = ease((s - .3) / .9)
    cap((.4, -7.2 - .6 * e, 2.4 + 3.4 * e), (0, .8, .7), 440)


@sh("i3b")
def _(u, s, d, at):                                              # コイルだけを上から
    studio(TEAL, back=6)
    show(COIL, True)
    COIL.location, COIL.rotation_euler = (0, 0, 1.2), (.80, .22 * math.sin(s * 2.2), 0)
    cap((.4 - .3 * u, -6.6 + .5 * u, 3.0), (0, 0, 1.85), 420)


@sh("i4a")
def _(u, s, d, at):                                              # 電気が流れ、磁力の輪が出る
    studio(BLUE, back=6)
    at_(IHC, (0, 0, .6))
    show(CORE, True)
    CORE.location = (0, 0, .6)
    e = ease((s - at["磁石に"] + .3) / .5)
    for i in range(60):
        r = .24 + .108 * (i % 9)
        an = PI * ((SP[i, 0] + s * .9) % 1)
        put(BLT[i], (r * math.cos(an), r * math.sin(an) - .02, 1.30), .045)
    if e > .02:
        flux(FLX, s, 200, 1, e, 1.22)
    cap((.5 - .4 * u, -7.8, 2.9), (0, 0, 1.45), 420)


def flip_scene(s, hz, n=200):
    """N と S の入れかわり。見えるように、ゆっくり見せる。"""
    ph = s * hz
    f = int(ph) + ease((ph % 1 - .55) / .45)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    up = 1 if int(ph + .25) % 2 == 0 else -1
    flux(FLX if up > 0 else FLR, s, n, up, 1, .72)
    mag(0, (0, 0, 2.75), f, 1.25)


@sh("i4b")
def _(u, s, d, at):                                              # 磁石がくるくる入れかわる
    studio(BLUE, back=6)
    flip_scene(s, 1.2 + 1.2 * ease(s / d))
    cap((.5 - .4 * u, -9.0, 2.8), (0, 0, 1.75), 440)


@sh("i5a")
def _(u, s, d, at):                                              # 輪が鍋の底まで届く
    studio(GOLD, back=6)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    at_(PANC, (0, 0, 1.12 + 1.2 * (1 - ease(s / .7))))
    up = 1 if int(s * 3) % 2 == 0 else -1
    flux(FLX if up > 0 else FLR, s, 200, up, 1, .72, True, .85)
    cap((.6 - .4 * u, -8.2, 2.7), (0, 0, 1.45), 430)


@sh("i5b")
def _(u, s, d, at):                                              # 底に電気が生まれる
    studio(GOLD, back=6)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    at_(PANC, (0, 0, 1.12))
    up = 1 if int(s * 3) % 2 == 0 else -1
    flux(FLX if up > 0 else FLR, s, 120, up, 1, .72, True, .85)
    c = at["電気が"]
    if s > c - .1:
        for i in range(60):
            a = SP[200 + i]
            r = 1.0 * a[0]
            an = PI * a[1]
            put(BLT[i], (r * math.cos(an) * 1.05, -.04 + r * math.sin(an) * .2, 1.27 + .04 * math.sin(s * 25 + i)), .05 * ease((s - c + .1) / .2) * (.5 + .5 * abs(math.sin(s * 14 + i * 1.3))))
    e = ease(s / d)
    cap((.4 - .3 * u, -7.0 + 1.0 * e, 2.5), (0, 0, 1.35), 400)


@sh("i6a")
def _(u, s, d, at):                                              # 鍋をひっくり返して底を見る。うず
    studio(TEAL, back=6)
    show(PAN, True)
    PAN.location, PAN.rotation_euler = (0, 1.2, 2.0), (-PI / 2 - .0, 0, 0)
    for i in range(170):
        r = .14 + .92 * ((i % 7) + .5) / 7
        an = 2 * PI * SP[i, 0] + s * (1.5 + 1.2 / (.4 + r))
        put(BLT[i], (r * math.cos(an), 1.12, 2.0 + r * math.sin(an)), .042)
    cap((.7 - .5 * u, -6.8, 2.5), (0, 0, 2.0), 420)


@sh("i6b")
def _(u, s, d, at):                                              # 鉄の中を、つっかえながら通る
    studio(RED, back=6)
    for i in range(34):
        a = SP[300 + i]
        put(LUMP[i], (-2.6 + 5.2 * a[0], .1 + .5 * a[1], .75 + 2.5 * a[2]), .20)
    for i in range(70):
        a = SP[i]
        t = (a[0] + s * .22 + .012 * math.sin(s * 16 + i * 3)) % 1
        put(BLT[i], (-2.8 + 5.6 * t, -.30 - .2 * a[1], .75 + 2.5 * a[2] + .16 * math.sin(t * 40 + i)), .075)
    cap((.5 - .4 * u, -8.2, 2.6), (0, 0, 2.0), 420)


LUMP = pool(34, ironc, 3)


@sh("i6c")
def _(u, s, d, at):                                              # 底が赤く。湯がわく
    studio(RED, back=6)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    at_(PANC, (0, 0, 1.12))
    e = ease((s - at["熱く"] + .5) / .5)
    heatpan(e)
    boil(s, e, 1.12)
    cap((.5 - .4 * u, -7.6, 2.8), (0, 0, 1.6), 420)


@sh("i7a")
def _(u, s, d, at):                                              # ガラスは、すり抜けるだけ
    studio(BLUE, back=6)
    at_(IHC, (0, 0, .5))
    show(CORE, True)
    CORE.location = (0, 0, .5)
    up = 1 if int(s * 3) % 2 == 0 else -1
    flux(FLX if up > 0 else FLR, s, 220, up, 1, 1.12, True, 1.5)
    cap((.6 - .4 * u, -8.0, 2.8), (0, 0, 1.6), 420)


@sh("i7b")
def _(u, s, d, at):                                              # 鍋だけ赤い
    studio(BLUE, back=6)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    at_(PANC, (0, 0, 1.12))
    heatpan(1)
    boil(s + 3, 1, 1.12)
    cap((-.6 + .4 * u, -7.6 + .6 * u, 2.6), (0, 0, 1.6), 420)


@sh("i8a")
def _(u, s, d, at):                                              # 10 個のうち 9 個が鍋へ
    studio(GOLD, back=6)
    at_(PAN, (0, .6, .05))
    heatpan(ease((s - at["鍋の"] + .2) / .4) if "鍋の" in at else 0)
    c = at["9が"]
    for i, o in enumerate(CUB):
        show(o, True)
        x0, z0 = -1.24 + .62 * (i % 5), 3.75 - .62 * (i // 5)
        if i < 9:
            t = ease((s - c - .05 * i) / .5)
            k = 1 - .45 * t
            o.location = (x0 + ((i % 3 - 1) * .5 - x0) * t, -.8 + 1.4 * t, z0 + (1.25 + .2 * (i // 3) - z0) * t + .9 * math.sin(PI * t))
        else:
            k = 1
            o.location = (x0, -.8, z0)
        o.scale = (k, k, k)
        o.rotation_euler = (0, 0, .25)
    cap((.7 - .5 * u, -9.6, 4.4), (0, 0, 2.05), 460)


@sh("i9a")
def _(u, s, d, at):                                              # アルミ鍋。わかない
    studio(TEAL, back=6)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    at_(PANAC, (0, 0, 1.12))
    show(WATC, True)
    WATC.location = (0, 0, 1.12)
    up = 1 if int(s * 3) % 2 == 0 else -1
    flux(FLX if up > 0 else FLR, s, 160, up, 1, .72, True, .8)
    t = ease((s - at["温まりません"] + .05) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -1.3, 1.9), (.8 + .6 * (1 - t),) * 3
    cap((.6 - .4 * u, -8.2, 2.8), (0, 0, 1.6), 430)


@sh("i9b")
def _(u, s, d, at):                                              # するする通る
    studio(TEAL, back=6)
    for i in range(120):
        a = SP[i]
        t = (a[0] + s * 1.1) % 1
        put(BLT[i], (-2.9 + 5.8 * t, -.5 + 1.0 * a[1], .9 + 2.2 * a[2]), (.20, .06, .06))
    o = SLAB
    show(o, True)
    cap((.5 - .4 * u, -8.2, 2.6), (0, 0, 2.0), 420)


SLAB = reg(box((0, .1, 2.0), (5.0, 1.4, 2.7), alpha("slab", (.80, .86, .92), .26, .08, .1), .05))


def foilscene(s, e, bob=True):
    at_(IHB, (0, 0, .1), 0)
    show(CYLG, True)
    CYLG.location = (0, .15, 1.10)
    show(FOIL, True)
    z = 1.16 + .85 * e + (.04 * math.sin(s * 9) * e if bob else 0)
    FOIL.location, FOIL.rotation_euler = (0, .15, z), (.05 * math.sin(s * 7) * e, .05 * math.sin(s * 5.3) * e, s * .4)
    return z


@sh("i10a")
def _(u, s, d, at):                                              # アルミの輪が台の上に
    studio(BLUE, back=6)
    foilscene(s, 0)
    cap((1.0 - .6 * u, -8.8, 4.6), (0, 0, 1.6), 440)


@sh("i10b")
def _(u, s, d, at):                                              # 浮く
    studio(BLUE, back=6)
    c = at["宙に"]
    e = ease((s - c + .05) / .35)
    z = foilscene(s, e)
    if e > .1:
        for q in (-1, 1):
            arrow((q * 1.75, -.2, 1.35), (q * 1.75, -.2, 1.35 + .95 * e), .08, yel)
    cap((.9 - .5 * u, -8.2, 3.0), (0, 0, 1.75), 430)


@sh("i11a")
def _(u, s, d, at):                                              # アルミの中のうずと、磁石
    studio(GOLD, back=6)
    show(FOIL, True)
    FOIL.location, FOIL.rotation_euler = (0, 0, 1.7), (0, 0, 0)
    for i in range(90):
        r = .50 + .50 * ((i % 4) + .5) / 4
        an = 2 * PI * SP[i, 0] + s * 3.2
        put(BLT[i], (r * math.cos(an), r * math.sin(an), 1.77), .045)
    t = ease((s - at["磁石に"] + .1) / .3) if "磁石に" in at else 1
    if t > .05:
        mag(0, (0, 0, 1.75), 0, 1.1 * t)
    cap((.6 - .4 * u, -7.4, 3.8), (0, 0, 1.75), 420)


@sh("i11b")
def _(u, s, d, at):                                              # 同じ極が向き合って、はね返す
    studio(GOLD, back=6)
    c = at["反発して"]
    e = ease((s - c + .1) / .3)
    show(COIL, True)
    COIL.location, COIL.rotation_euler = (0, 0, .15), (0, 0, 0)
    mag(1, (0, 0, .95), 0, 1.0)                                  # 上が N
    z = 2.35 + .75 * e + .05 * math.sin(s * 10) * e
    mag(0, (0, 0, z), 1, 1.0)                                    # 下が N
    show(FOIL, True)
    FOIL.location = (0, 0, z)
    if e > .1:
        for q in (-1, 1):
            arrow((q * .75, -.6, 1.75), (q * .75, -.6, 1.75 + .75 * e), .07, red)
    cap((.6 - .4 * u, -9.0, 3.2), (0, 0, 1.95), 430)


@sh("i12a")
def _(u, s, d, at):                                              # 昔の大きな台
    studio((.40, .22, .12), back=6)
    show(IHB, True)
    k = 1.0
    IHB.location, IHB.rotation_euler = (0, 0, .4), (0, 0, .35 + .15 * s)
    at_(PAN, (0, 0, 1.43), .3)
    cap((1.0 - .5 * u, -10.0, 4.2), (0, 0, 1.75), 460)


@sh("i12b")
def _(u, s, d, at):                                              # アルミの鍋がわく。30 年の棒
    studio((.40, .22, .12), back=6)
    c = at["30年"]
    n = int(30 * ease(s / (c + .3)))
    for i in range(30):
        o = YRS[i]
        show(o, i < n)
        o.location = (-1.85 + .41 * (i % 10), -1.2, 3.75 - .42 * (i // 10))
    at_(IHB, (0, .5, .1), 0)
    at_(PANA, (0, .6, 1.13))
    if s > c - .1:
        steam(s + 2, 0, 2.5, 1.3, 1.4, 14, .6)
    cap((.6 - .4 * u, -10.4, 3.8), (0, 0, 2.15), 480)


YRS = [reg(box((0, 0, 0), (.30, .10, .30), flat("yrm", (1, .66, .12), .5, 0, .5), .03)) for _ in range(30)]


@sh("i13a")
def _(u, s, d, at):                                              # 3 倍の速さで入れかわる
    studio(BLUE, back=6)
    flip_scene(s, 4.5)
    cap((.5 - .4 * u, -9.0, 2.8), (0, 0, 1.75), 440)


@sh("i14a")
def _(u, s, d, at):                                              # 50 本 → 1600 本
    studio(TEAL, back=6)
    c = at["1600本へ"]
    if s < c - .05:
        j = 0
        for d2, x, y in _hx[:50]:
            o = BUND[j]
            j += 1
            show(o, True)
            o.location, o.scale, o.rotation_euler = (x * .27, .3, 1.95 + y * .27), (.125, .125, 1.2), (PI / 2, 0, 0)
    else:
        show(THIN, True)
        THIN.location = (0, .3, 1.95)
        k = .9 + .1 * ease((s - c) / .2)
        THIN.scale = (k, 1, k)
    cap((1.1 - .6 * u, -6.6, 2.7), (0, 0, 1.95), 420)


@sh("i14b")
def _(u, s, d, at):                                              # 切り口へ寄る
    studio(TEAL, back=6)
    show(THIN, True)
    THIN.location, THIN.scale = (0, .3, 1.95), (1, 1, 1)
    e = ease(s / d)
    cap((.9 - .3 * e, -5.4 + 1.8 * e, 2.6), (.1, 0, 1.95), 400)


@sh("i15a")
def _(u, s, d, at):                                              # 炎が消えていく
    studio(RED, back=6)
    at_(IHB, (0, 0, .1), .2)
    for i in range(26):
        a = 2 * PI * i / 26
        k = 1 - ease((s - .9) / .6)
        put(FL[i], (.95 * math.cos(a), .95 * math.sin(a), 1.36), (.07 * k, .07 * k, (.30 + .08 * math.sin(s * 20 + i * 2)) * k) if k > .02 else 0)
    at_(PAN, (0, .1, 1.75))
    cap((.9 - .5 * u, -9.6, 3.4), (0, 0, 1.6), 450)


@sh("i15b")
def _(u, s, d, at):                                              # 鍋そのものが赤く
    studio(RED, back=6)
    at_(IHC, (0, 0, .1))
    show(CORE, True)
    CORE.location = (0, 0, .1)
    at_(PANC, (0, 0, 1.12))
    heatpan(1.2)
    boil(s + 5, 1, 1.12)
    swirl(BLT, s, 1.28, 90, .12, 1.05, 1.0, .035, 0, True)
    cap((.7 - .5 * u, -7.8 + .7 * u, 3.4), (0, 0, 1.55), 430)


@sh("i16a")
def _(u, s, d, at):                                              # 鍋の底に、磁石を当てる
    studio(GOLD, back=6)
    show(PAN, True)
    PAN.location, PAN.rotation_euler = (0, 1.2, 2.0), (-PI / 2, 0, .0)
    c = at["磁石を"]
    e = ease((s - c + .1) / .5)
    show(HOLDM, True)
    HOLDM.location, HOLDM.rotation_euler = (.25 * (1 - e) + 1.0 * (1 - e), 1.08 - 2.2 * (1 - e), 2.0 - .9 * (1 - e)), (-PI / 2, 0, 0)
    cap((.9 - .5 * u, -6.8, 2.6), (0, 0, 2.0), 420)


@sh("i16b")
def _(u, s, d, at):                                              # ついたまま。底がほんのり赤い
    studio(GOLD, back=6)
    show(PAN, True)
    PAN.location, PAN.rotation_euler = (0, 1.2, 2.0), (-PI / 2, 0, 0)
    show(HOLDM, True)
    HOLDM.location, HOLDM.rotation_euler = (0, 1.08, 2.0), (-PI / 2, 0, 0)
    heatpan(.8 * ease((s - at["熱く"] + .1) / .5))
    cap((.4 - .5 * u, -6.6 + .4 * u, 2.5), (0, 0, 2.0), 420)
