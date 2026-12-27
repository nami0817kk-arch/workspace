"""瞬間接着剤の場面。机の上(入れ物・皿・一滴)と、液の中を大きくした想像図(つぶ=小さな玉、水=青い玉)を出し入れする。商品の柄・名前は出さない(無地)。"""
kit()
SP = RNG.random((400, 6))


def lit(m, e, col=None):
    b = bsdf(m)
    b["Emission Strength"].default_value = e
    if col:
        b["Emission Color"].default_value = b["Base Color"].default_value = (*col, 1)


# ---- 質感 ----
bottlem, capm, clear = flat("bottlem", (.93, .72, .05), .35), flat("capm", (.75, .06, .04), .35), alpha("clear", (.75, .92, 1), .26)
gluem, grainm, dewm = alpha("gluem", (.55, .85, 1), .55, .25, .03), flat("grainm", (1, .55, .05), .3, 0, .35), flat("dewm", (.03, .30, 1), .06, 0, .5)
hardm, plate_m, blue2 = flat("hardm", (.95, .93, .86), .5), flat("platem", (.85, .87, .88), .12), flat("blue2", (.04, .22, .55), .4)
skin, clothm, paperm = flat("skin", (.80, .46, .30), .55), flat("clothm", (.86, .86, .82), .95), flat("paperm", (.92, .90, .84), .9)
hotm, pastem, darkg = flat("hotm", (1, .16, .02), .4, 0, 4), flat("pastem", (.93, .94, .92), .4), flat("darkg", (.10, .12, .13), .5)
icem, brown = flat("icem", (.86, .90, .93), .4), flat("brown", (.35, .20, .09), .9)

# ---- 入れ物(高さ 5.2、先が上。底が z=0) ----
PROF = [(0, 0), (.72, 0), (.80, .10), (.80, 2.5), (.70, 2.9), (.42, 3.1), (.34, 3.3), (.14, 4.4), (.10, 4.45)]
BOT = reg(empty("bot"))
BODY = lathe("body", PROF, bottlem, 56)
BODY.parent = BOT
CUT = lathe("cut", PROF, clear, 56)
CUT.parent = BOT
LIQ = lathe("liq", [(0, .08), (.70, .08), (.72, .15), (.72, 2.0), (0, 2.0)], flat("liqm", (.30, .72, 1), .08, 0, .35), 48)
LIQ.parent = BOT
CAP = lathe("cap", [(0, 1.75), (.22, 1.72), (.30, 1.5), (.46, .1), (.48, 0), (.40, 0)], capm, 48)
CAP.parent = BOT
OUT = lathe("outc", [(0, -.35), (1.18, -.35), (1.25, -.25), (1.25, 3.3), (1.05, 3.9), (.62, 5.4), (.40, 5.65), (0, 5.7)], clear, 64)
OUT.parent = BOT
DRY = [ball(.13, blue2, 2, BOT, (.98 * math.cos(a), .98 * math.sin(a), -.12 + .22 * (i // 13))) for i, a in enumerate(np.linspace(0, 6 * PI, 39))]


def bottle(p, rot=(0, 0, 0), k=1.0, cut=False, liq=2.0, cap=None, out=False, dry=0):
    """cut=すけた入れ物。cap=ふたの高さ(None で無し、0 でしまる)。out=外側の入れ物。dry=乾燥剤のつぶの数。"""
    show(BOT, True)
    BOT.location, BOT.rotation_euler, BOT.scale = p, rot, (k, k, k)
    show(BODY, not cut)
    show(CUT, cut)
    show(LIQ, cut)
    LIQ.scale = (1, 1, max(.01, liq / 2.0))
    show(CAP, cap is not None)
    CAP.location = (0, 0, 3.12 + (cap or 0))
    show(OUT, out)
    for i, o in enumerate(DRY):
        show(o, i < dry)


# ---- 机の上 ----
DISH = reg(lathe("dish", [(0, 0), (1.7, 0), (2.9, .42), (3.0, .50), (2.9, .52), (1.7, .14), (0, .12)], plate_m, 72))
SHARD = reg(empty("shard"))                                      # 二つに割れた皿
for q in (0, 1):
    lathe("sh", [(0, 0), (1.7, 0), (2.9, .42), (3.0, .50), (2.9, .52), (1.7, .14), (0, .12)], plate_m, 48, PI * q + .02, PI * (q + 1) - .02).parent = empty("half%d" % q, SHARD)
HALF = [o for o in SHARD.children]
DROP, DROP2 = reg(ball(1, gluem, 4)), reg(ball(1, gluem, 4))
DEW = pool(130, dewm, 2)
GR, GL = pool(190, grainm, 3), pool(190, flat("linkm", (1, .10, .03), .3, 0, .4), 3)      # GL = つながったつぶ
BIGW = reg(ball(1, dewm, 5))
CUBES = [reg(box((0, 0, 0), (2.2, 2.2, 2.2), m, .12)) for m in (bottlem, blue2)]
PAPER = reg(box((0, 0, 0), (5.2, 3.6, .05), paperm, .01))
STICKB, PASTE = reg(empty("stick")), reg(ball(1, pastem, 4))
cyl((0, 0, 1.6), .62, 3.2, blue2, 48, None, STICKB)
cyl((0, 0, .02), .5, .5, pastem, 48, None, STICKB)
TILE = reg(box((0, 0, 0), (9, 6, .5), plate_m, .08))
SLAB = [reg(box((0, 0, 0), (6.4, 4, .5), m, .06)) for m in (alu, alu)]
FILM, WETF = reg(box((0, 0, 0), (1, 1, 1), gluem, 0)), reg(cyl((0, 0, 0), .99, 1, hardm, 64))
WIPE = reg(box((0, 0, 0), (1.5, 1.1, 1.0), clothm, .22))
COIN = reg(empty("coin"))
cyl((0, 0, 0), 1.6, .16, copper, 72, None, COIN)
tube("rimc", [(1.52 * math.cos(a), 1.52 * math.sin(a), .09) for a in np.linspace(0, 2 * PI, 60)], .05, copper, 2).parent = COIN
tube("incoin", [(.95 * math.cos(a), .95 * math.sin(a), .09) for a in np.linspace(0, 2 * PI, 60)], .035, copper, 2).parent = COIN
CLOTH = reg(mesh("cloth", *grid(60, 44, lambda i, j: (-3.4 + 6.8 * i / 59, -2.5 + 5.0 * j / 43, .10 * math.sin(i * .5) + .08 * math.sin(j * .6 + i * .2))), clothm))
prisms("weave", [((x, -2.5, .16), (x, 2.5, .16), .025) for x in np.linspace(-3.3, 3.3, 24)] + [((-3.4, y, .17), (3.4, y, .17), .025) for y in np.linspace(-2.4, 2.4, 18)], clothm).parent = CLOTH
HOT = reg(cyl((0, 0, 0), 1, .05, hotm, 64))
THERM = reg(empty("therm"))
cyl((0, 0, 2.6), .34, 5.0, clear, 32, None, THERM)
ball(.55, hotm, 4, THERM)
MER = cyl((0, 0, 0), .20, 1, hotm, 32, None, THERM)
prisms("tick", [((.36, -.1, z), (.62, -.1, z), .03) for z in np.linspace(.9, 4.9, 9)], blackm).parent = THERM
FING = []                                                        # 指 2 本(角の丸い棒と爪)
for _i in range(2):
    e = reg(empty("fing"))
    lathe("fg", [(0, 0), (.30, .04), (.56, .20), (.74, .48), (.80, .85), (.78, 2.2), (.84, 2.8), (.80, 6.5)], skin, 48).parent = e
    ball(.5, flat("nail", (.93, .68, .58), .25), 4, e, (0, -.62, .80), (.86, .38, 1.15))
    FING.append(e)
BOWL = reg(empty("bowl"))
lathe("bw", [(0, 0), (1.6, 0), (3.0, 1.0), (3.4, 2.4), (3.3, 2.45), (2.85, 1.1), (1.5, .16), (0, .14)], blue2, 72).parent = BOWL
cyl((0, 0, 1.95), 3.12, .06, alpha("hotw", (.35, .75, .95), .55, .1, .04), 72, None, BOWL)
FRIDGE = reg(empty("fridge"))
box((0, 1.2, 4), (5, .3, 8), icem, .08).parent = FRIDGE
for _x in (-2.4, 2.4):
    box((_x, -.2, 4), (.3, 3, 8), icem, .08).parent = FRIDGE
for _z in (.15, 2.7, 5.3, 7.9):
    box((0, -.2, _z), (4.8, 2.9, .16), icem if _z in (.15, 7.9) else clear, .03).parent = FRIDGE
DOOR = empty("doorf", FRIDGE, (2.55, -1.75, 4))
box((-2.55, 0, 0), (5.1, .3, 8.1), icem, .12).parent = DOOR
box((-4.7, -.25, 0), (.18, .3, 2.6), steel, .05).parent = DOOR
cyl((-1.3, -.2, 3.3), .4, 1.1, flat("jar", (.7, .1, .06), .3), 32, None, FRIDGE)
box((1.2, 0, .8), (1.4, 1.2, 1.0), flat("tub", (.1, .5, .2), .4), .08).parent = FRIDGE
FLASK = reg(empty("flask"))
lathe("fl", [(0, 0), (1.7, 0), (1.85, .15), (.55, 2.9), (.5, 4.2), (.62, 4.3)], clear, 64).parent = FLASK
lathe("flq", [(0, .06), (1.62, .06), (1.72, .18), (1.22, 1.25), (0, 1.25)], flat("flqm", (.30, .72, 1), .08, 0, .35), 64).parent = FLASK
SIGHT = reg(empty("sight"))                                      # 筒と十字(照準器)
tube("sr", [(2.0 * math.cos(a), 0, 2.0 * math.sin(a)) for a in np.linspace(0, 2 * PI, 70)], .22, darkg, 4).parent = SIGHT
prisms("sc", [((-2, 0, 0), (-.35, 0, 0), .035), ((.35, 0, 0), (2, 0, 0), .035), ((0, 0, -2), (0, 0, -.35), .035), ((0, 0, .35), (0, 0, 2), .035)], darkg).parent = SIGHT
LENS = cyl((0, .1, 0), 1.9, .06, clear, 64, None, SIGHT)
LENS.rotation_euler = (PI / 2, 0, 0)
BOXES = [reg(empty("bx")) for _ in range(34)]                    # 返品の箱
for e in BOXES:
    box((0, 0, 0), (1.9, 1.5, 1.2), brown, .05).parent = e
    box((0, 0, .605), (.34, 1.52, .02), paperm, 0).parent = e
SHELF = reg(box((0, .8, 1.9), (9, 2.4, .25), wood, .04))
ROW = [copy(BODY) for _ in range(5)]
RCAP = [copy(CAP) for _ in range(5)]
for o in ROW + RCAP:
    reg(o)
LURE = reg(empty("lure"))                                        # つり具(うきと糸)
ball(.62, capm, 4, LURE, (0, 0, .3), (1, 1, .9))
ball(.63, white, 4, LURE, (0, 0, .05), (1, 1, .75))
cyl((0, 0, 1.3), .07, 1.3, blackm, 16, None, LURE)
VALVE = [reg(tube("pipe", [(-4, 0, 4.4), (-1.2, 0, 4.4), (-1.2, 0, 3.4)], .42, steel, 5)), reg(tube("pipe2", [(4, 0, 4.4), (1.2, 0, 4.4), (1.2, 0, 3.4)], .42, blue2, 5))]
VAT = reg(lathe("vat", [(0, 0), (2.4, 0), (2.5, .1), (2.5, 2.6), (2.62, 2.7)], clear, 72))
VATQ = reg(cyl((0, 0, 0), 2.38, 1, flat("vatq", (.30, .72, 1), .08, 0, .35), 72))


# ---- 液の中のつぶ(想像図)。くさりの通り道は、ふらふら歩く折れ線 ----
def lane(seed, n, box_=(2.6, 1.6, 3.6), step=.62, start=None):
    r = np.random.default_rng(seed)
    p, d, L = np.array([r.uniform(-1, 1), r.uniform(-.6, .6), r.uniform(-1, 1)]), r.normal(size=3), []
    if start:
        p, d = np.array(start), np.array([.6, 0, -.5])
        L.append(p.copy())
        n -= 1
    for _ in range(n):
        d = d * .72 + r.normal(size=3) * .55 - p * .10 * (np.abs(p) > np.array(box_) * .8)
        d /= np.linalg.norm(d)
        p = np.clip(p + d * step, -np.array(box_), box_)
        L.append(p.copy())
    return L


CH = [lane(q, 27, start=(-1.0, -1.6, 1.2) if q == 3 else None) for q in (3, 8, 14, 21, 33, 40, 52)]           # 7 本 × 27 個 = 189
SLOT = [(c, i) for c in range(7) for i in range(27)]


def grains(s, link=0.0, first=1, calm=0.0, r=.25, z=4.0, n=189):
    """link = つながったつぶの割合(0〜1)。first 本のくさりが順に育つ。calm=1 で動かない。"""
    for k in range(n):
        c, i = SLOT[k]
        a = SP[k]
        free = Vector(((a[0] - .5) * 5.4 + .5 * math.sin(s * (2 + 2 * a[3]) + a[1] * 9), (a[1] - .5) * 3.4 + .4 * math.cos(s * (2 + a[4]) + a[2] * 9), (a[2] - .5) * 7.6 + .5 * math.sin(s * (1.6 + 2 * a[5]) + a[0] * 9)))
        g = ease((link * (27 + 3) - i) / 3) if c < first else 0
        h = Vector(CH[c][i])
        w_ = .06 * (1 - calm)
        h += Vector((w_ * math.sin(s * 5 + i), 0, w_ * math.cos(s * 4 + i)))
        q = free.lerp(h, g) + Vector((0, 0, z))
        put((GL if g > .5 else GR)[k], q, r)
        if g > .9 and i:
            bar(red, last, q, r * .42)
        last = q


def vapor(s, n=60, w=6.0, h=8.0, r=.07, z0=.6, y0=0.0):
    """空気の中の水(大きくした想像図)。"""
    for i in range(n):
        a = SP[i + 200 - 200 * (i >= 200)]
        put(DEW[i], ((a[0] - .5) * w + .3 * math.sin(s * 1.5 + a[3] * 9), y0 + (a[1] - .5) * 4, z0 + h * ((a[2] + s * .03 * (1 + a[4])) % 1)), r * (.6 + .8 * a[5]))


def dewy(s, z, n=60, w=4.0, d=3.0, g=1.0, r=.10, i0=0):
    """表面についた、水のつぶ。"""
    for i in range(n):
        a = SP[i]
        q = r * (.5 + a[5]) * ease(g * 2.2 - a[3])
        put(DEW[i0 + i], ((a[0] - .5) * w, (a[1] - .5) * d, z), (q, q, q * .55))


def blob(o, p, r, flat_=1.0):
    put(o, p, (r, r, r * flat_))


def dish(e=1.0, z=.0, rot=.5, dy=0.0):
    """二つに割れた皿。e=1 で離れ、0 で合わさる。"""
    show(SHARD, True)
    SHARD.location, SHARD.rotation_euler = (0, dy, z), (.35, 0, rot)
    HALF[0].location, HALF[1].location = (0, 1.1 * e, .25 * e), (0, -1.1 * e, 0)


def before(k, s):                                                # 前の場面で動かした物を戻す
    DISH.scale = FING[0].scale = FING[1].scale = (1, 1, 1)
    OUT.location = VALVE[1].location = (0, 0, 0)


# ================ 場面 ================
@sh("b1a")
def _(u, s, d, at):                                              # 一滴がたれて、割れた皿がくっつく
    studio(TEAL)
    t = s - at["一滴で"]
    dish(1 - ease((t - .35) / .4), 1.0)
    bottle((0, .3, 9.4 + 3 * ease((t - .5) / .5)), (PI, 0, 0), .95)
    if t < .4:
        blob(DROP, (0, .3, 5.1 - 14 * max(0, t) ** 2), .10 + .16 * ease((s - .1) / .5))
    look((2.6 - 1.2 * u, -14.6, 9.6), (0, 0, 2.7), 34, 430)


@sh("b1b")
def _(u, s, d, at):                                              # 入れ物の中では、液のまま、たぷたぷ
    studio(BLUE)
    bottle((0, 0, 1.2), (.0, .16 * math.sin(s * 5), 0), 1.35, True, 2.0, 0)
    for i in range(26):
        a = SP[i]
        put(GR[i], (.75 * (a[0] - .5) * 1.8 + .12 * math.sin(s * 4 + i), .5 * (a[1] - .5), 1.5 + 2.2 * a[2]), .07)
    look((1.4 - u, -11.5 + 1.0 * u, 5.6), (0, 0, 3.6), 34, 330)


@sh("b2a")
def _(u, s, d, at):
    studio(BLUE)
    bottle((0, 0, 1.2), (0, 0, 0), 1.35, True, 2.0, 0)
    look((.4, -10.5 + 2.4 * u, 5.2), (0, 0, 3.5 - .3 * u), 34, 330)


@sh("b3a")
def _(u, s, d, at):                                              # 紙に、のりをぬる
    studio(CREAM)
    show(PAPER, True)
    PAPER.location, PAPER.scale = (0, 0, 1.0), (1, 1, 1)
    x = -1.9 + 3.8 * ease(s / 1.3)
    show(STICKB, True)
    STICKB.location, STICKB.rotation_euler = (x, -.1, 1.28), (0, .35, 0)
    show(PASTE, True)
    PASTE.location, PASTE.scale = ((x - 1.9) / 2, -.1, 1.05), (max(.05, (x + 1.9) / 2 + .3), .45, .09)
    look((1.6 - .8 * u, -10.6, 8.2), (0, 0, 2.0), 34, 330)


@sh("b3b")
def _(u, s, d, at):                                              # 水のつぶが、のりから空気へぬけていく
    studio(CREAM)
    show(PAPER, True)
    PAPER.location = (0, 0, 1.0)
    show(PASTE, True)
    PASTE.location, PASTE.scale = (0, -.1, 1.05), (2.2, .5, .16 - .10 * ease(u))
    for i in range(60):
        a = SP[i]
        t = (a[0] + s * .55) % 1
        put(DEW[i], ((a[1] - .5) * 3.6 + .2 * math.sin(t * 9 + i), -.1 + (a[2] - .5) * .7, 1.1 + 5.2 * t), .10 * min(1, 6 * t, 3 * (1 - t)))
    look((.8 - .8 * u, -9.6, 6.4), (0, 0, 2.7), 34, 300)


@sh("b4a")
def _(u, s, d, at):                                              # 入れ物が、くるりと逆さになる
    studio(TEAL)
    e = ease((s - at["まったく"]) / .5)
    bottle((0, 0, 1.2 + 6.0 * e), (0, PI * e, 0), 1.3)
    look((0, -13.0 + 1.0 * u, 5.4), (0, 0, 3.8), 34, 420)


@sh("b4b")
def _(u, s, d, at):                                              # 一滴が水のつぶの上に落ちて、白く固まる
    studio(BLUE)
    show(TILE, True)
    TILE.location = (0, 0, .75)
    t = s - .35
    g = ease((s - at["固まるのです"]) / .3)
    dewy(s, 1.02, 60, 4.4, 3.4, 1, .12)
    h = max(0, 5.0 - 16 * max(0, t) ** 2)
    if g < .5:
        blob(DROP, (0, 0, 1.5 + h) if h > 0 else (0, 0, 1.05), .5 if h > 0 else .5 + .75 * ease((t - .55) / .3), 1 if h > 0 else .42)
    else:
        put(PASTE, (0, 0, 1.05), (1.25, 1.25, .53))
    look((1.6 - 1.0 * u, -9.4, 5.6), (0, 0, 1.9), 34, 260)


@sh("b5a")
def _(u, s, d, at):                                              # かわいて見える皿
    studio(GRAY)
    show(DISH, True)
    DISH.location, DISH.rotation_euler = (0, 0, 1.6), (.35, 0, s * .4)
    look((0, -11.0 + 1.0 * u, 7.4), (0, 0, 2.2), 34, 330)


@sh("b5b")
def _(u, s, d, at):                                              # ぐっと寄ると、表面に水のつぶが見えてくる
    studio(GRAY)
    show(TILE, True)
    TILE.location = (0, 0, .75)
    dewy(s, 1.02, 120, 6.0, 4.6, ease((s - at["目に"] + .2) / 1.0), .13)
    e = ease(s / 1.8)
    look(lerp((0, -10.0, 8.0), (.8, -5.4, 3.6), e), lerp((0, 0, 1.8), (.1, .1, .75), e), 34, 200)


@sh("b6a")
def _(u, s, d, at):                                              # まわりの空気にも、水がただよう
    studio(BLUE)
    vapor(s, 120, 7.0, 9.5, .13, .4, 0)
    bottle((0, 0, 1.4), (0, 0, 0), .9, False, 2, 0)
    look((-2.0 + 3.0 * u, -11.6, 5.4), (0, 0, 3.4), 34, 330)


@sh("b7a")
def _(u, s, d, at):                                              # 入れ物の中へ、飛びこむ
    studio(BLUE)
    e = ease((s - .5) / 1.4)
    bottle((0, 0, 1.0), (0, 0, 0), 1.35, True, 2.0, None)
    for i in range(60):
        a = SP[i]
        put(GR[i], (.85 * (a[0] - .5) * 1.7 + .05 * math.sin(s * 4 + i), .8 * (a[1] - .5), 1.3 + 2.2 * a[2]), .055)
    look(lerp((0, -12.0, 5.6), (0, -2.5, 2.5), e), lerp((0, 0, 3.4), (0, 0, 2.25), e), 34, 330 - 280 * e)
    if e > .55:                                                  # 液の中に入ったら、つぶの世界に替わる
        show(BOT, False)
        for o in GR[:60]:
            show(o, False)
        inside((0, -8.0 - 5.0 * ease((e - .55) / .45), 4.8), (0, 0, 3.4))
        grains(s)


def inside(p=(0, -13.0, 4.6), q=(0, 0, 3.3), pw=360, col=BLUE):
    studio(col, .12)
    look(p, q, 34, pw)


@sh("b8a")
def _(u, s, d, at):                                              # つぶが、ばらばらに動いている
    inside((1.0 - 2.0 * u, -13.0, 4.8))
    grains(s * 1.6)


@sh("b8b")
def _(u, s, d, at):                                              # かたむけると、さらさら流れる
    studio(BLUE)
    a = .75 * math.sin(s * 2.6)
    bottle((0, 0, 2.0), (0, a, 0), 1.25, True, 2.0, 0)
    look((0, -12.0 + u, 5.4), (0, 0, 3.6), 34, 330)


@sh("b9a")
def _(u, s, d, at):                                              # 青い水のつぶが、上から来る
    inside((.6, -11.0, 5.0), (0, 0, 3.7), 300)
    grains(s, 0, 1, 0, .25, 4.0, 150)
    a = Vector(CH[0][0]) + Vector((0, 0, 4.0))
    put(BIGW, a + Vector((-.5, -.6, .3)) + Vector((0, -1.2, 5.2)) * (1 - ease((s - .2) / .8)), .50)


@sh("b10a")
def _(u, s, d, at):                                              # 水にふれたつぶから、つながり始める
    t = max(0, s - at["手を"] + .2)
    a = Vector(CH[0][0]) + Vector((0, 0, 4.0))
    inside(tuple(a + Vector((.6, -7.0 - .8 * u, .8))), tuple(a + Vector((0, 0, -.75))), 170)
    grains(s, .02 + .22 * t, 1, .3, .25, 4.0, 130)
    put(BIGW, a + Vector((-.5, -.45, .3)), .44)


@sh("b10b")
def _(u, s, d, at):                                              # となりへ、またとなりへ
    inside((.8 - 1.4 * u, -11.0 - 1.5 * u, 5.0), (0, 0, 3.6), 320)
    grains(s, .22 + .55 * u, 2, .3)
    put(BIGW, Vector(CH[0][0]) + Vector((-.5, -.45, 4.3)), .44)


@sh("b11a")
def _(u, s, d, at):                                              # いくつもの、長いくさりになる
    inside((-1.2 + 2.4 * u, -13.4, 4.8))
    grains(s, .3 + .8 * ease(s / 1.6), 5, .5)


@sh("b12a")
def _(u, s, d, at):                                              # からみ合って、動きが止まる
    c = ease((s - .5) / .7)
    inside((.8, -13.0 + 1.2 * u, 4.8))
    grains(s * (1 - c) + .5 * c, 1.1, 7, c)


@sh("b12b")
def _(u, s, d, at):                                              # 固まった姿を、ぐるりと見る
    a = -.5 + 1.0 * u
    inside((13.0 * math.sin(a), -13.0 * math.cos(a), 5.4), (0, 0, 3.4), 400, TEAL)
    grains(0, 1.1, 7, 1)


@sh("b13a")
def _(u, s, d, at):                                              # この接着剤
    studio(GOLD)
    bottle((0, 0, 1.0), (0, 0, s), 1.35, False, 2, 0)
    look((0, -12.0, 5.4), (0, 0, 3.4), 34, 420)


@sh("b13b")
def _(u, s, d, at):                                              # ごみ箱行き。すみへ転がる
    studio(RED)
    t = ease((s - .5) / .7)
    bottle((-.4 - 2.7 * t, 0, 1.0 + .3 * math.sin(PI * t)), (0, 1.62 * t, 0), 1.2, False, 2, 0)
    look((0, -13.0, 5.2), (.3, 0, 3.0), 34, 420)


@sh("b14a")
def _(u, s, d, at):                                              # 1942 年の研究室。フラスコ
    studio(CREAM)
    show(FLASK, True)
    FLASK.location, FLASK.rotation_euler, FLASK.scale = (0, 0, 1.0), (0, .10 * math.sin(s * 6), 0), (1.25,) * 3
    bubbles(s, -.8, .8, 1.3, 2.4, 40, .12, 1.0, -.5, .8)
    look((1.4 - .8 * u, -12.0, 5.6), (0, 0, 3.2), 34, 380)


@sh("b14b")
def _(u, s, d, at):                                              # 銃のねらいをつける筒の、すきとおった板
    studio(TEAL)
    show(SIGHT, True)
    SIGHT.location, SIGHT.rotation_euler = (0, 0, 4.4), (0, 0, .55 * math.sin(s * 1.4))
    LENS.location = (0, .1 - 3.4 * (1 - ease((s - .4) / .9)), 0)
    look((1.2 - 1.6 * u, -10.0, 5.0), (0, 0, 3.7), 34, 300)


@sh("b15a")
def _(u, s, d, at):                                              # フラスコの中身
    studio(CREAM)
    show(FLASK, True)
    FLASK.location, FLASK.rotation_euler, FLASK.scale = (0, 0, 1.0), (0, .5 * ease(s / .9), 0), (1.25,) * 3
    look((.4, -10.4, 5.4), (.2, 0, 3.0), 34, 330)


@sh("b15b")
def _(u, s, d, at):                                              # 何にふれても、つぎつぎくっつく
    studio(RED)
    items = [(CUBES[0], (-.9, 0, 3.2)), (CUBES[1], (.95, .1, 5.0)), (COIN, (.9, -.4, 2.7)), (LURE, (-.9, -.2, 5.2))]
    for i, (o, p) in enumerate(items):
        g = ease((s - .12 - .25 * i) / .28)
        show(o, True)
        a = i * 1.7 + .6
        o.location = tuple(Vector(p) + Vector((6 * math.cos(a), 0, 6 * math.sin(a))) * (1 - g))
        o.rotation_euler, o.scale = (.4 * i, .3 + .06 * math.sin(s * 30) * (g > .95), .5 * i), (.8, .8, .8)
    blob(DROP, (0, -.2, 4.0), .95)
    look((.6, -12.4, 5.0), (0, 0, 3.6), 34, 400)


@sh("b16a")
def _(u, s, d, at):                                              # 物にも空気にも、水がある
    studio(BLUE)
    vapor(s, 70, 7.0, 9.0, .12, .5, 0)
    show(CUBES[0], True)
    CUBES[0].location, CUBES[0].rotation_euler, CUBES[0].scale = (0, 0, 3.2), (.3, 0, .6 + .3 * s), (1.1,) * 3
    look((0, -12.0 + u, 5.4), (0, 0, 3.3), 34, 330)


@sh("b16b")
def _(u, s, d, at):                                              # 棚の奥へ、しまわれる。暗くなる
    e = ease((s - .6) / 1.0)
    studio(BLUE)
    sun.data.energy, SKY.default_value = 3.6 - 3.0 * e, .75 - .5 * e
    show(SHELF, True)
    show(FLASK, True)
    FLASK.location, FLASK.rotation_euler, FLASK.scale = (0, -2.2 + 3.0 * ease(s / .8), 2.05), (0, 0, 0), (.9,) * 3
    look((0, -12.0 - 1.5 * u, 5.4), (0, 0, 3.0), 34, 380 - 330 * e)


@sh("b17a")
def _(u, s, d, at):                                              # 棚から取り出され、明るくなる
    e = ease((s - at["気づいたのは"]) / .7)
    studio(GOLD)
    sun.data.energy, SKY.default_value = .6 + 3.0 * e, .25 + .5 * e
    show(SHELF, True)
    show(FLASK, True)
    FLASK.location, FLASK.rotation_euler, FLASK.scale = (0, .8 - 2.8 * e, 2.05 + 1.0 * e), (0, 0, .5 * s), (.9 + .3 * e,) * 3
    look((0, -13.5 + 1.5 * u, 5.4), (0, 0, 3.4), 34, 60 + 380 * e)


@sh("b17ca")
def _(u, s, d, at):                                              # 棚に、商品がならぶ
    studio(TEAL)
    show(SHELF, True)
    for i, (o, c) in enumerate(zip(ROW, RCAP)):
        z = 2.05 + 5 * (1 - ease((s - .25 - .3 * i) / .35))
        for q in (o, c):
            show(q, s > .25 + .3 * i)
            q.scale = (.8,) * 3
        o.location, c.location = ((i - 2) * 1.35, .5, z), ((i - 2) * 1.35, .5, z + 3.12 * .8)
    look((1.6 - 2.4 * u, -14.0, 5.8), (0, 0, 3.6), 34, 480)


@sh("b18a")
def _(u, s, d, at):                                              # 列の 1 本が、かたかたゆれる
    studio(GRAY)
    show(SHELF, True)
    for i, (o, c) in enumerate(zip(ROW, RCAP)):
        k = .10 * math.sin(s * 32) * (i == 2) * (s > .4)
        for q, h in ((o, 0), (c, 3.12 * .8)):
            show(q, True)
            q.scale, q.rotation_euler = (.8,) * 3, (0, k, 0)
            q.location = ((i - 2) * 1.35 + h * math.sin(k), .5, 2.05 + h * math.cos(k))
    look((0, -13.0 + 4.0 * ease(u), 5.4), (0, 0, 3.6), 34, 430 - 160 * u)


@sh("b19a")
def _(u, s, d, at):                                              # つり具のとなりに置かれる
    studio(TEAL)
    show(SHELF, True)
    bottle((.9, -.1, 2.05 + 4 * (1 - ease((s - .5) / .4))), (0, 0, 0), .85, False, 2, 0)
    show(LURE, True)
    LURE.location, LURE.rotation_euler, LURE.scale = (-1.2, -.1, 2.6), (0, .14 * math.sin(s * 4), 0), (1.1,) * 3
    look((1.2 - 1.2 * u, -11.6, 5.2), (0, 0, 3.3), 34, 380)


@sh("b19b")
def _(u, s, d, at):                                              # 返品の箱が、つぎつぎ落ちて山になる
    studio(RED)
    k = 0
    for lv, m in enumerate((5, 4, 3, 2, 1)):
        for i in range(m):
            for y in ((0, 1.6) if lv < 3 else (0,)):
                if k < len(BOXES):
                    e, t = BOXES[k], (s - .035 * k) / .3
                    show(e, t > 0)
                    e.location, e.rotation_euler = ((i - (m - 1) / 2) * 2.0, y, .62 + 1.22 * lv + 9 * (1 - ease(t))), (0, 0, .25 * (SP[k, 0] - .5))
                    k += 1
    look((2.0 - 1.4 * u, -17.5, 7.4), (0, 0, 3.6), 34, 700)


@sh("b20a")
def _(u, s, d, at):                                              # 液が、上から白く固まっていく。かたむけても動かない
    studio(RED)
    a = .5 * math.sin(s * 5) * ease((s - .6) / .3)
    bottle((0, 0, 1.4), (0, a, 0), 1.35, True, 2.0, None)
    g = ease(s / .7)
    show(WETF, True)
    q = Vector((0, 0, 1.35 * (2.0 - 1.9 * g / 2)))
    q.rotate(Vector((0, 0, 1)).rotation_difference(Vector((math.sin(a), 0, math.cos(a)))))
    WETF.location, WETF.rotation_euler, WETF.scale = Vector((0, 0, 1.4)) + q, (0, a, 0), (1, 1, 1.35 * 1.9 * g + .02)
    look((0, -11.6, 5.4), (0, 0, 3.6), 34, 330)


def vat(s, wet):
    show(VAT, True)
    VAT.location = (0, 0, .8)
    show(VATQ, True)
    VATQ.location, VATQ.scale = (0, 0, .9 + .9), (1, 1, 1.8)
    show(VALVE[0], True)
    show(VALVE[1], wet)


@sh("b21a")
def _(u, s, d, at):                                              # 作る桶に、材料がそそがれる
    studio(GRAY)
    vat(s, True)
    flow(GR, lambda t: (-1.2, 0, 3.4 - 1.0 * t), 12, s, 1.6, .16)
    look((1.8 - 1.0 * u, -13.0, 6.6), (0, 0, 2.8), 34, 420)


@sh("b21b")
def _(u, s, d, at):                                              # となりの管から、水が一つぶ、ぽとり
    studio(GRAY)
    vat(s, True)
    t = s - .2
    z = max(2.72, 3.4 - 9 * max(0, t) ** 2)
    put(DEW[0], (1.2, -.3, z), .24 if z > 2.8 else .24 * (1 + .6 * math.sin(s * 9)))
    look((1.8, -7.6 + .6 * u, 5.0), (1.0, 0, 2.7), 34, 200)


@sh("b22a")
def _(u, s, d, at):                                              # 水の管が、外される
    studio(TEAL)
    vat(s, True)
    VALVE[1].location = (6 * ease((s - .4) / .7), 0, 2.0 * ease((s - .4) / .7))
    flow(GR, lambda t: (-1.2, 0, 3.4 - 1.0 * t), 12, s, 1.6, .16)
    look((1.0, -13.0, 6.4), (0, 0, 2.9), 34, 420)


@sh("b22b")
def _(u, s, d, at):                                              # 外側の入れ物が、かぶさる
    studio(TEAL)
    bottle((0, 0, 1.3), (0, 0, 0), 1.15, False, 2, 0, True)
    OUT.location = (0, 0, 7 * (1 - ease((s - .3) / .8)))
    look((1.4 - .8 * u, -12.4, 5.8), (0, 0, 3.5), 34, 400)


@sh("b23a")
def _(u, s, d, at):                                              # すきまに乾燥剤。水のつぶが吸いこまれる
    studio(BLUE)
    bottle((0, 0, 1.9), (0, 0, .3 * s), 1.35, False, 2, 0, True, int(39 * ease((s - .1) / .8)))
    for i in range(30):
        a = SP[i]
        t = (a[0] + s * .8) % 1
        q = a[1] * PI + PI
        r = 1.30
        put(DEW[i], (r * math.cos(q), r * math.sin(q), 5.6 - 3.6 * t), .07 * min(1, 3 * (1 - t)))
    look((.8, -8.6, 4.2), (0, 0, 2.5), 34, 230)


@sh("b23ca")
def _(u, s, d, at):                                              # 緑のつぶ(おさえる薬)が、水を先につかまえる
    inside((1.0 - 1.6 * u, -11.6, 4.8), (0, 0, 3.6), 320)
    grains(s * 1.3, 0, 0, 0, .22, 4.0, 120)
    for i in range(3):
        c = ((i - 1) * 1.7, -1.7, 4.6 - 1.2 * (i % 2))
        t = s - .6 - .5 * i
        e = ease(t / .6)
        put(DEW[i], Vector(c) + Vector((0, -.5, 4.6)) * (1 - e), .24)
        put(CAPT[i], Vector(c) + Vector((.9, 0, -.9)) * (1 - ease((t - .1) / .5)), .42)


CAPT = pool(3, alpha("capt", (.10, .95, .35), .45, .5), 3)


@sh("b24a")
def _(u, s, d, at):                                              # 家のテーブルへ
    studio(CREAM)
    show(DISH, True)
    DISH.location, DISH.rotation_euler, DISH.scale = (-1.1, 1.6, 1.0), (0, 0, 0), (.62,) * 3
    bottle((1.3, -.8, 1.0 + 5.5 * (1 - ease((s - .4) / .6))), (0, 0, .4), .95, False, 2, 0)
    look((-2.0 + 3.0 * u, -13.0 + 1.6 * u, 6.8), (0, 0, 2.7), 34, 420)


@sh("b25a")
def _(u, s, d, at):                                              # 青い水のつぶが光る。まわりをめぐる
    studio(BLUE)
    put(BIGW, (0, 0, 4.0), 1.25 + .06 * math.sin(s * 4))
    for i in range(1, 60):
        a = i * 2.4 + s * 1.2
        put(DEW[i], (2.3 * math.cos(a) * (1 + .15 * SP[i, 0]), 2.0 * math.sin(a), 4.0 + 2.6 * (SP[i, 1] - .5)), .10)
    look((0, -11.4 + 1.2 * u, 5.0), (0, 0, 3.5), 34, 330)


def section(s, thick, g, n=60):
    """2 枚の板のあいだ(切り口)。外から白く固まる。g=固まりの進み。"""
    for i, o in enumerate(SLAB):
        show(o, True)
        o.location = (0, 0, 3.4 + (thick / 2 + .27) * (1 if i else -1))
    show(FILM, True)
    FILM.location, FILM.scale = (0, 0, 3.4), (6.0, 3.6, thick)
    for i in range(n):
        a = SP[i]
        up = i % 2
        put(DEW[i], ((a[0] - .5) * 5.8, -1.85 - .1 * a[1], 3.4 + (thick / 2 - .06) * (1 if up else -1)), .075)


@sh("b26a")
def _(u, s, d, at):                                              # たっぷりしぼり出す
    studio(TEAL)
    show(TILE, True)
    TILE.location = (0, 0, .75)
    bottle((0, 0, 8.3), (PI, 0, 0), 1.0)
    blob(DROP, (0, 0, 1.2), .6 + 1.5 * ease(s / .7), .6)
    look((1.4, -11.4, 6.0), (0, 0, 2.6), 34, 330)


@sh("b26b")
def _(u, s, d, at):                                              # 厚い層。両はしだけ固まり、真ん中のつぶは動いたまま
    studio(BLUE)
    section(s, 2.2, 0)
    for k in range(70):
        a = SP[k]
        z = (a[2] - .5) * 2.0
        edge = abs(z) > .66
        w_ = 0 if edge else .16
        put(GR[k], ((a[0] - .5) * 5.6 + w_ * math.sin(s * 6 + k), -1.95, 3.4 + z + w_ * math.cos(s * 5 + k)), .13)
    look((.8 - 1.0 * u, -9.8, 4.6), (0, 0, 2.9), 34, 280)


@sh("b27a")
def _(u, s, d, at):                                              # 10 円玉の上に、一滴
    studio(TEAL)
    show(COIN, True)
    COIN.location, COIN.rotation_euler, COIN.scale = (0, 0, 1.4), (0, 0, .3 * s), (1.25,) * 3
    t = s - at["一滴"] + .35
    h = max(0, 3.4 - 16 * max(0, t) ** 2)
    blob(DROP, (0, 0, 1.58 + h), .24 if h > 0 else .24 + .14 * ease((t - .46) / .2), 1 if h > 0 else .5)
    bottle((0, 0, 9.6), (PI, 0, 0), 1.0)
    look((1.2 - .8 * u, -9.6 + 1.0 * u, 6.0), (0, 0, 2.2), 34, 280)


def cloth(s, g, heat):
    show(CLOTH, True)
    CLOTH.location = (0, 0, 1.2)
    show(HOT, g > .02)
    HOT.location, HOT.scale = (0, 0, 1.40), (1.7 * g, 1.4 * g, 1)
    lit(hotm, 4 * heat, lerp((.55, .80, 1), (1, .16, .02), heat))


@sh("b28a")
def _(u, s, d, at):                                              # 布に一滴、落ちる
    studio(GRAY)
    cloth(s, 0, 0)
    bottle((0, 0, 8.4), (PI, 0, 0), 1.0)
    blob(DROP, (0, 0, max(1.5, 3.9 - 14 * max(0, s - .35) ** 2)), .24)
    look((1.4, -11.0, 7.0), (0, 0, 2.4), 34, 330)


@sh("b28b")
def _(u, s, d, at):                                              # しみて広がり、熱で赤くなる
    studio(GRAY)
    cloth(s, ease(s / .9), ease((s - .8) / .6))
    glow.location, glow.data.energy = (0, -.3, 2.2), 130 * ease((s - .8) / .6)
    look((1.0 - .6 * u, -8.6, 6.4), (0, 0, 1.4), 34, 260)


@sh("b28c")
def _(u, s, d, at):                                              # 温度計が 100 度をこえる。湯気
    studio(RED)
    cloth(s, 1, 1)
    glow.location, glow.data.energy = (0, -.3, 2.2), 130
    steam(s, 0, 1.5, 1.2, 4.5, 30, .5, 0, .8)
    show(THERM, True)
    THERM.location, THERM.scale = (2.3, -1.6, 1.7), (1, 1, 1)
    h = .4 + 4.2 * ease((s - .4) / at["100度を"])
    MER.location, MER.scale = (0, 0, h / 2), (1, 1, h)
    look((.6, -11.4, 6.0), (.4, 0, 3.2), 34, 330)


def fingers(gap, x=0.0, z=2.2, wob=0.0):
    """2 本の指先が、横から向かい合う。gap=すきま。"""
    for i, e in enumerate(FING):
        show(e, True)
        q = 1 if i else -1
        e.location, e.rotation_euler = (x + q * gap / 2, 0, z + 1.4 + wob * q), (0, q * 1.32, 0)


@sh("b28ca")
def _(u, s, d, at):                                              # 指先の表面に、水のつぶ
    studio(TEAL)
    fingers(1.0, 0, 2.4)
    bpy.context.view_layer.update()
    g = ease((s - .4) / .6)
    for i in range(90):
        a, z = -PI * SP[i, 0], .45 + 2.2 * SP[i, 1]
        r = .80 if z > .85 else .72
        put(DEW[i], FING[i % 2].matrix_world @ Vector((r * math.cos(a), r * math.sin(a), z)), .06 * g * (.6 + SP[i, 5]))
    look((1.0 - .8 * u, -8.2, 5.2), (0, 0, 3.4), 34, 230)


@sh("b28cb")
def _(u, s, d, at):                                              # 指と指が合わさり、はなれない
    studio(TEAL)
    t = ease((s - .5) / .7)
    k = .07 * math.sin(s * 26) * (s > at["つくのです"])
    fingers(1.8 * (1 - t) + .02, k, 2.4)
    blob(DROP, (k, -.05, 3.8), .30 + .20 * t, 1.25)
    look((.5, -11.0 + 1.0 * u, 5.6), (0, 0, 3.4), 34, 330)


@sh("b29a")
def _(u, s, d, at):                                              # むりに引くと、赤くなる。やめる
    studio(RED if s > at["むりに"] else TEAL)
    k = .12 * math.sin(s * 30) * (s > at["むりに"] - .1) * (s < at["はがさない"] + .1)
    fingers(.02, k, 2.4)
    blob(DROP, (k, -.05, 3.8), .5, 1.25)
    look((.5, -11.0, 5.6), (0, 0, 3.4), 34, 330)


@sh("b29b")
def _(u, s, d, at):                                              # ぬるま湯の中で、ゆっくりもむ
    studio(CREAM)
    show(BOWL, True)
    BOWL.location, BOWL.scale = (0, 0, .9), (1, 1, 1)
    w_ = .16 * math.sin(s * 6)
    for i, e in enumerate(FING):
        show(e, True)
        q = 1 if i else -1
        e.location, e.rotation_euler, e.scale = (q * .10, w_ * q - .2, 1.95 + .5 * w_ * q), (0, q * .45, 0), (1, 1, 1.8)
    steam(s, 0, 3.0, 2.2, 4.0, 24, .45, .5, .4)
    look((1.0 - .8 * u, -13.0, 8.4), (0, 0, 3.4), 34, 420)


@sh("b30a")
def _(u, s, d, at):                                              # 口を布でふき、ふたをしめる
    studio(TEAL)
    c = ease((s - at["キャップを"]) / .5)
    bottle((0, 0, 1.0), (0, 0, 0), 1.35, False, 2, 3.2 * (1 - c) if s > at["キャップを"] - .3 else None)
    if s < at["キャップを"] - .1:
        show(WIPE, True)
        WIPE.location, WIPE.rotation_euler = (.22 * math.sin(s * 14), -.1, 7.0 + 2.5 * max(0, .5 - s)), (0, .25 * math.sin(s * 14), .3)
    look((.8, -11.4 + 1.0 * u, 6.8), (0, 0, 4.2), 34, 330)


@sh("b30b")
def _(u, s, d, at):                                              # 冷蔵庫のたなへ。とびらがしまる
    studio(BLUE)
    show(FRIDGE, True)
    FRIDGE.location = (0, 1, .3)
    DOOR.rotation_euler = (0, 0, 2.0 * (1 - ease((s - .45) / .5)))
    bottle((0, .3 - 2.4 * (1 - ease(s / .35)), 3.15), (0, 0, 0), .5, False, 2, 0)
    look((-2.4, -16.0, 6.0), (.2, 0, 4.0), 34, 520)


@sh("b31a")
def _(u, s, d, at):                                              # 入れ物の中。さらさらのまま
    studio(BLUE)
    bottle((0, 0, 1.3), (0, .14 * math.sin(s * 5), 0), 1.25, True, 2.0, 0)
    vapor(s, 40, 7.5, 9, .10, .5, 1.5)
    look((1.4 - 1.0 * u, -11.6, 5.6), (0, 0, 3.6), 34, 330)


@sh("b31b")
def _(u, s, d, at):                                              # 来る水のつぶが、外の入れ物ではね返る
    studio(BLUE)
    bottle((0, 0, 1.6), (0, 0, 0), 1.15, True, 2.0, 0, True)
    for i in range(60):
        a = SP[i, 0] * 2 * PI
        t = (SP[i, 1] + s * .7) % 1
        r = 1.62 + 3.4 * abs(2 * t - 1)
        put(DEW[i], (r * math.cos(a), r * math.sin(a), 1.6 + 5.4 * SP[i, 2]), .12)
    look((-1.0 + 1.2 * u, -13.0, 6.0), (0, 0, 3.7), 34, 400)


@sh("b32a")
def _(u, s, d, at):                                              # 口の先から、一滴がふくらんで離れる
    studio(TEAL)
    bottle((0, 0, 9.2), (PI, 0, 0), 1.2)
    t = s - at["出た"] + .25
    vapor(s, 40, 5, 6, .08, 1, 0)
    blob(DROP, (0, 0, 3.72 - 9 * max(0, t) ** 2), .10 + .24 * ease(s / 1.0))
    look((.8 - .6 * u, -8.6, 5.0), (0, 0, 3.6), 34, 230)


@sh("b32b")
def _(u, s, d, at):                                              # 割れた皿が合わさって、もとの皿に。水のつぶが集まる
    studio(TEAL)
    e = 1 - ease((s - .2) / .7)
    if s < 1.3:
        dish(e, 1.4, .4)
    else:
        show(DISH, True)
        DISH.location, DISH.rotation_euler = (0, 0, 1.4 + .5 * ease((s - 1.3) / 1.0)), (.35, 0, .4 + .7 * (s - 1.3))
    for i in range(50):
        a, t = SP[i, 0] * 2 * PI, ease((s - .1 - .5 * SP[i, 1]) / .7)
        r = 4.2 * (1 - t) + .2
        put(DEW[i], (2.4 * (SP[i, 2] - .5) * 2 * .9 + r * math.cos(a) * (1 - t), -.1 + r * math.sin(a) * (1 - t), 1.75 + 3.4 * (1 - t)), .12 * (1 - ease((s - 1.0) / .3)))
    look((1.0 - .8 * u, -12.0 + 1.0 * u, 7.8), (0, 0, 2.4), 34, 360)
