"""ごみ収集車の場面。車は x の向き、頭が -x、ごみの入り口が +x。手前(-y)の壁を外した形が断面。寸法と形はどの車でもない想像図。
箱: x=BX0〜BX1, z=BZ0〜BZ1, y=-YW〜YW。入り口の箱(ホッパー)は BX1〜HX1。"""
kit()
SP = RNG.random((600, 6))
BX0, BX1, HX1, BZ0, BZ1, YW, HZ0 = -1.55, .95, 2.05, .78, 2.40, .72, .56
bodyc, bodyl, cabw, winm = flat("bodyc", (.03, .30, .55), .3), flat("bodyl", (.55, .72, .82), .4), flat("cabw", (.05, .36, .62), .25), flat("winm", (.03, .045, .06), .1)
inn, tyre, dark = flat("inn", (.42, .46, .50), .5, .4), flat("tyre", (.03, .03, .032), .85), flat("dark", (.05, .055, .06), .6)
wallm, plm, rodm = flat("wallm", (1, .45, .03), .4, 0, .25), flat("plm", (.95, .72, .05), .35, 0, .2), flat("rodm", (.75, .77, .80), .2, .9)
bagA, bagB, bagC, knot = flat("bagA", (.80, .84, .86), .35), flat("bagB", (.62, .76, .80), .35), flat("bagC", (.86, .80, .62), .4), flat("knot", (.70, .72, .74), .5)
crA, crB = flat("crA", (.55, .50, .40), .85), flat("crB", (.38, .44, .42), .85)
road, grass, housem, roofm = flat("road", (.12, .125, .135), .95), flat("grass", (.20, .38, .12), .95), flat("housem", (.80, .74, .62), .8), flat("roofm", (.45, .12, .07), .8)
skyl = flat("skyl", (.36, .58, .88), 1, 0, .6)
bike, batm, bate = flat("bike", (.10, .45, .75), .3), flat("batm", (.08, .10, .12), .4), flat("bate", (.85, .45, .10), .3, .6)
firem = flat("firem", (1, .35, .04), .5, 0, 6)
ghost = alpha("ghost", (.6, .8, 1), .18, .3, .1)

# ---- 車 ----
CH = reg(empty("ch"))                                            # 台と頭とタイヤ
box((-.55, 0, .62), (3.6, 1.05, .16), dark, .02).parent = CH
box((-2.25, 0, 1.22), (1.15, 1.42, 1.25), cabw, .14).parent = CH
box((-2.52, 0, 1.52), (.66, 1.46, .46), winm, .06).parent = CH
box((-2.80, 0, .78), (.10, 1.40, .22), dark, .03).parent = CH
WHE = []
for x in (-2.15, .55):
    for q in (-1, 1):
        e = empty("we", CH, (x, q * .62, .38))
        o = cyl((0, 0, 0), .38, .24, tyre, 40, None, e)
        o.rotation_euler = (PI / 2, 0, 0)
        o = cyl((0, q * .10, 0), .20, .08, rodm, 24, None, e)
        o.rotation_euler = (PI / 2, 0, 0)
        for k in range(4):
            o = box((.12 * math.cos(PI / 2 * k), q * .145, .12 * math.sin(PI / 2 * k)), (.05, .02, .05), dark, 0)
            o.parent = e
        WHE.append(e)
SHC = reg(empty("shc"))                                          # 箱の奥・天井・床(断面でも見える)
box(((BX0 + BX1) / 2, YW, (BZ0 + BZ1) / 2), (BX1 - BX0, .05, BZ1 - BZ0), inn, 0).parent = SHC
box(((BX0 + BX1) / 2, 0, BZ0 - .03), (BX1 - BX0, 2 * YW, .07), bodyc, .01).parent = SHC
box(((BX0 + BX1) / 2, 0, BZ1 + .03), (BX1 - BX0, 2 * YW, .07), bodyc, .01).parent = SHC
box((BX0 - .03, 0, (BZ0 + BZ1) / 2), (.06, 2 * YW, BZ1 - BZ0 + .12), bodyc, .01).parent = SHC
HOPE = reg(empty("hope"))                                        # 入り口の箱
v = [(BX1, YW, HZ0 + .06), (HX1 - .10, YW, HZ0), (HX1, YW, 1.10), (HX1 - .20, YW, 2.36), (BX1, YW, BZ1 + .06)]
mesh("hb", v, [(0, 1, 2, 3, 4)], inn, False).parent = HOPE
_fl = [(BX1, HZ0 + .12)] + [(BX1 + .62 + .42 * math.sin(a), HZ0 + .42 - .42 * math.cos(a)) for a in np.linspace(-.6, 1.35, 14)] + [(HX1, 1.10)]
_v = [(x, y, z) for x, z in _fl for y in (-YW, YW)] + [(x + .05, y, z - .06) for x, z in _fl for y in (-YW, YW)]
_m = len(_fl)
_f = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(_m - 1)] + [(2 * _m + 2 * i, 2 * i, 2 * i + 2, 2 * _m + 2 * i + 2) for i in range(_m - 1)]
mesh("hf", _v, _f, bodyc, False).parent = HOPE
box((1.42, 0, BZ1 + .03), (.96, 2 * YW, .07), bodyc, .01).parent = HOPE
SIDE = reg(empty("side"))                                        # 手前の壁
box(((BX0 + BX1) / 2, -YW, (BZ0 + BZ1) / 2), (BX1 - BX0, .06, BZ1 - BZ0 + .1), bodyc, .02).parent = SIDE
box(((BX0 + BX1) / 2, -YW - .035, 1.55), (BX1 - BX0 - .1, .02, .34), bodyl, 0).parent = SIDE
v = [(x, -YW - .02, z) for x, _, z in [(BX1, 0, HZ0), (HX1 - .10, 0, HZ0), (HX1, 0, 1.10), (HX1 - .20, 0, 2.42), (BX1, 0, 2.42)]]
mesh("sf", v, [(0, 1, 2, 3, 4)], bodyc, False).parent = SIDE
WALL = reg(empty("wall"))                                        # 動く壁
box((0, 0, (BZ0 + BZ1) / 2), (.09, 2 * YW - .06, BZ1 - BZ0 - .06), wallm, .02).parent = WALL
box((-.16, 0, 1.0), (.30, 1.1, .08), wallm, .01).parent = WALL
ROD = reg(cyl((0, 0, 0), 1, 1, rodm, 24))
ROD2 = reg(cyl((0, 0, 0), 1, 1, dark, 24))
SLD = reg(empty("sld"))                                          # 上下にすべる板と、先の回る板。原点=ちょうつがい
o = box((-.05, 0, .21), (.07, 1.30, .46), plm, .02)
o.rotation_euler = (0, -.22, 0)
o.parent = SLD
PRS = empty("prs", SLD)
box((0, 0, -.25), (.09, 1.30, .52), plm, .02).parent = PRS
cyl((0, 0, 0), .07, 1.34, dark, 24, None, SLD).rotation_euler = (PI / 2, 0, 0)

BAG = []
for i in range(130):
    m = (bagA, bagB, bagC)[i % 3]
    e = reg(empty("bag"))
    ball(1, m, 3, e, (0, 0, 0), (1, .95, .88))
    ball(.26, m, 2, e, (.05, 0, .92), (1, 1, 1.1))
    ball(.16, knot, 2, e, (.05, 0, 1.18), (1.5, .8, .8))
    BAG.append(e)
CR = pool(150, crA, 1)
CR2 = pool(150, crB, 1)
MAN = Man(flat("mc", (.05, .35, .55), .8), flat("mh", (.90, .90, .88), .4), True)
FOLK = [Man(flat(f"fk{i % 5}", ((.45, .10, .08), (.08, .22, .45), (.12, .30, .16), (.50, .34, .10), (.30, .14, .36))[i % 5], .8), flat(f"fh{i % 3}", ((.06, .05, .04), (.12, .08, .05), (.05, .06, .09))[i % 3], .7), False) for i in range(20)]
CITY = reg(empty("city"))
box((0, -18.5, -.10), (200, 43, .2), road, 0).parent = CITY
for i in range(24):
    box((-46 + 4 * i, -3.4, .003), (2.2, .14, .01), white, 0).parent = CITY
box((0, 40, -.14), (300, 74, .2), grass, 0).parent = CITY
for i in range(16):
    x, y = -20 + 2.7 * i, 5.2 + 2.2 * SP[i, 0]
    box((x, y, 1.0), (2.0, 1.8, 2.0), housem, .02).parent = CITY
    mesh("rf", [(x - 1.2, y - 1.1, 2.0), (x + 1.2, y - 1.1, 2.0), (x + 1.2, y + 1.1, 2.0), (x - 1.2, y + 1.1, 2.0), (x - 1.2, y, 3.0), (x + 1.2, y, 3.0)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], roofm, False).parent = CITY
SKYP = reg(mesh("skyp", [(-300, 90, -20), (300, 90, -20), (300, 90, 200), (-300, 90, 200)], [(0, 1, 2, 3)], skyl, False))
CUBE = reg(box((0, 0, 0), (1, 1, 1), ghost, 0))
BIKES = []


def bicycle():
    e = empty("bk")
    for x in (-.52, .52):
        tube("bw", [(x + .33 * math.cos(a), 0, .35 + .33 * math.sin(a)) for a in np.linspace(0, 2 * PI, 25)], .032, dark, 2).parent = e
    for a, b in (((-.52, .35), (-.18, .85)), ((-.18, .85), (.36, .85)), ((-.05, .33), (-.18, .92)), ((-.05, .33), (.40, .82)), ((-.52, .35), (-.05, .33)), ((.52, .35), (.36, 1.02))):
        tube("bf", [(a[0], 0, a[1]), (b[0], 0, b[1])], .028, bike, 2).parent = e
    box((-.20, 0, .96), (.26, .10, .06), dark, .02).parent = e
    tube("bh", [(.30, -.22, 1.04), (.36, 0, 1.03), (.30, .22, 1.04)], .022, dark, 2).parent = e
    return e


_b0 = bicycle()
for i in range(100):
    e = reg(empty("bkr"))
    if i == 0:
        _b0.parent = e
    else:
        for ch in _b0.children:
            c = copy(ch)
            c.parent = e
    BIKES.append(e)
BATT = reg(empty("batt"))
cyl((0, 0, 0), .30, 1.25, batm, 40, None, BATT)
cyl((0, 0, .48), .304, .30, bate, 40, None, BATT)
cyl((0, 0, .67), .12, .10, rodm, 24, None, BATT)
FIRE = pool(60, firem, 2, False)


def before(k, s):
    for e in BAG:
        e.scale = (1, 1, 1)
    for e in (CH, SHC, HOPE, SIDE, WALL, SLD):
        e.location = (0, 0, 0)


def cap(p, q, pw=430, lens=34):
    look(p, q, lens, pw)


def bag(i, p, r, rot=0.0, sq=(1, 1, 1)):
    e = BAG[i]
    show(e, max(sq) * r > .01)
    e.location, e.scale, e.rotation_euler = p, (r * sq[0], r * sq[1], r * sq[2]), (0, 0, rot)


HU, HD = (1.22, 1.95), (1.42, 1.12)                              # ちょうつがいの上の位置と下の位置


def press(ph, dx=0.0):
    """ph: 0=上・まっすぐ → 1=上・うしろへ回る → 2=下りる → 3=奥へ押す → 4=上がる(=0)。"""
    ph = ph % 4
    k, f = int(ph), ease((ph % 1) / .85)
    dn = (0, f, 1, 1 - f)[k]
    an = (f, 1, 1 - f, 0)[k]
    show(SLD, True)
    SLD.location = (HU[0] + (HD[0] - HU[0]) * dn + dx, 0, HU[1] + (HD[1] - HU[1]) * dn)
    PRS.rotation_euler = (0, -1.45 * an + .12, 0)
    return dn, an


def truck(cut, wx=None, ph=None, dx=0.0, spin=0.0):
    for e in (CH, SHC, HOPE):
        show(e, True)
        e.location = (dx, 0, 0)
    if not cut:
        show(SIDE, True)
        SIDE.location = (dx, 0, 0)
    for w in WHE:
        w.rotation_euler = (0, spin, 0)
    if cut and wx is not None:
        show(WALL, True)
        WALL.location = (wx + dx, 0, 0)
        show(ROD, True)
        show(ROD2, True)
        span(ROD, (BX0 + dx, .1, 1.0), (wx + dx, .1, 1.0), .05)
        span(ROD2, (BX0 + dx, .1, 1.0), (BX0 + .4 * (wx - BX0) + .1 + dx, .1, 1.0), .085)
    if cut or ph is not None:
        press(ph or 0, dx)


def load(wx, x1, n, s=0.0, dx=0.0, r=.17, sq=1.0, top=1.0, i0=0):
    """壁 wx から x1 までに詰まった、つぶれたごみ。"""
    for i in range(n):
        a = SP[i0 + i]
        L = max(.02, x1 - wx - .12)
        p = (dx + wx + .10 + L * a[0], -YW + .10 + 1.25 * a[1] ** 1.8, BZ0 + .10 + (BZ1 - BZ0 - .22) * top * a[2])
        q = CR[i // 2] if i % 2 else CR2[i // 2]
        put(q, p, (r * (.6 + .5 * a[3]) * sq, r * .9, r * (.7 + .5 * a[4])))


# ================ 場面 ================
@sh("g1a")
def _(u, s, d, at):                                              # 袋を次々に投げこむ
    show(CITY, True)
    show(SKYP, True)
    truck(False, None, s * 1.6)
    for i in range(9):
        t = (s * 1.3 + i / 3) % 3
        if t < 1:
            p = (3.6 - 1.95 * t, -1.0 + .8 * t, 1.0 + 1.5 * t - 1.35 * t * t)
            bag(i, p, .30, i + t * 2)
    MAN.put((3.15, -1.0, 0), -PI / 2, .95, ((1.2 + .8 * math.sin(s * 8), .4), (1.2 + .8 * math.sin(s * 8), .4)), ((.1, .1), (-.2, .1)))
    for i in range(6):
        bag(20 + i, (3.3 + .45 * (i % 3), -.1 + .45 * (i // 3), .26), .30, i)
    cap((3.6 - .8 * u, -11.6, 3.4), (.95, 0, 1.35), 800)


@sh("g1b")
def _(u, s, d, at):                                              # 走っていく。まだ入る
    show(CITY, True)
    show(SKYP, True)
    CITY.location = (3.2 * s, 0, 0)
    truck(False, None, 0, 0, -s * 8)
    cap((-1.6 + .6 * u, -11.6, 3.0), (-.35, 0, 1.45), 800)


@sh("g2a")
def _(u, s, d, at):                                              # 箱と同じ大きさに、袋が 90
    studio(BLUE, back=6)
    show(CUBE, True)
    CUBE.location, CUBE.scale = (0, .4, 2.0), (2.75, 1.5, 2.45)
    n = int(90 * ease(s / (at["90個分"] + .25)))
    for i in range(90):
        if i < n:
            x, y, z = i % 6, (i // 6) % 3, i // 18
            bag(i, (-1.12 + .45 * x, -.12 + .45 * y, .98 + .46 * z), .225, i * 1.3)
    cap((1.6 - .8 * u, -9.2, 3.6), (0, 0, 1.95), 440)


@sh("g3a")
def _(u, s, d, at):                                              # 重さで沈む車
    studio(TEAL, back=6)
    c = at["1400キロも"]
    e = ease((s - c) / .15)
    truck(True, -.9, 0)
    load(-.9, BX1, 130, s)
    if s > c - .3:
        z = 3.9 - .55 * ease((s - c + .3) / .3)
        for q in (-1, 0, 1):
            arrow((-.3 + .85 * q, -.5, z + .75), (-.3 + .85 * q, -.5, z - .65), .10, yel)
    cap((-.4 + .5 * u, -11.4, 3.0), (-.3, 0, 1.95 - .05 * e), 480)


@sh("g3b")
def _(u, s, d, at):                                              # 大人 20 人
    studio(TEAL, back=8)
    for i, m in enumerate(FOLK):
        t = ease((s - .035 * i) / .25)
        if t > .02:
            m.put(((i % 5 - 2) * .80 + (.2 if (i // 5) % 2 else -.2), -.8 + 1.0 * (i // 5), 0), .15 * math.sin(i), 1.05 * t, ((.1, .3), (.1, .3)), head=(0, .2 * math.sin(s * 3 + i)))
    cap((1.0 - .5 * u, -9.8, 5.0), (0, .4, 1.1), 500)


@sh("g4a")
def _(u, s, d, at):                                              # 手前の壁が消え、オレンジの壁が動く
    studio(RED, back=6)
    c = at["動く"]
    cut = s > c - .35
    truck(cut, -.35 + .75 * math.sin((s - c) * 3.2) if cut else None, 0)
    if cut:
        glow.location, glow.data.color, glow.data.energy = (0, -1.6, 2), (1, .8, .6), 25
    cap((-.6 + .5 * u, -11.2, 3.2), (-.3, 0, 1.55), 480)


@sh("g5a")
def _(u, s, d, at):                                              # 断面になる
    studio(BLUE, back=6)
    c = at["切って"]
    truck(s > c + .1, .70, 0)
    e = ease(s / d)
    cap((-.4 + 1.2 * e, -11.0 + 2.6 * e, 3.0), (-.2 + 1.2 * e, 0, 1.5), 470)


def hopper(s, ph, n=5):
    """入り口の中の袋。板の動きにあわせてつぶれ、奥へ動く。"""
    ph = ph % 4
    f = ease((ph % 1) / .85)
    k = int(ph)
    for i in range(n):
        x, z, y = 1.42 + .26 * (i % 3) - .10 * (i // 3), .86 + .32 * (i // 3), -.42 + .16 * i
        sq = (1, 1, 1)
        if k == 0 and ph < 1:
            pass
        elif k == 1:
            z = z + (.74 - z) * f * (.95 if i // 3 else .5)
            sq = (1 + .25 * f, 1, 1 - .55 * f)
        elif k == 2:
            x, z = x + (1.10 + .06 * i - x) * f, .74 + .10 * (i // 3) * f + .05 * f * i
            sq = (1.25 - .75 * f, 1, .45 + .35 * f)
        elif k == 3:
            x, z = 1.10 + .06 * i - .30 * f, .74 + .10 * (i // 3) + .05 * i + .62 * f
            sq = (.5, 1, .8)
        bag(i, (x, y, z), .25, i * 1.7, sq)


@sh("g5b")
def _(u, s, d, at):                                              # 板が回って、下りて、つぶす
    studio(BLUE, back=6)
    c = at["つぶします"]
    ph = 1.0 * ease(s / .55) if s < .6 else 1 + min(.999, max(0, (s - c + .55) / .75))
    truck(True, .70, ph)
    hopper(s, ph)
    cap((1.5 - .3 * u, -6.6, 2.4), (1.20, 0, 1.42), 420)


@sh("g6a")
def _(u, s, d, at):                                              # 奥へ押す
    studio(GOLD, back=6)
    ph = 2 + .999 * min(1, s / (d * .75))
    truck(True, .70, ph)
    hopper(s, ph)
    arrow((1.95, -1.0, 2.75), (1.95 - 1.0 * ease(s / .6), -1.0, 2.75), .08, red)
    cap((1.3 - .3 * u, -6.6, 2.3), (1.15, 0, 1.45), 420)


@sh("g6b")
def _(u, s, d, at):                                              # 持ち上げて、箱の中へ
    studio(GOLD, back=6)
    c = at["持ち上げて"]
    ph = 3 + .999 * min(1, max(0, (s - c + .15) / .7))
    truck(True, .30, ph)
    hopper(s, ph)
    load(.30, .86, 36, s)
    cap((1.1 - .3 * u, -6.9, 2.4), (.95, 0, 1.5), 430)


@sh("g7a")
def _(u, s, d, at):                                              # 壁は入り口のすぐそば
    studio(TEAL, back=6)
    c = at["入り口の"]
    truck(True, .62, 0)
    t = ease((s - at["あの"] + .1) / .3)
    if t > .05:
        arrow((.62, -.6, 3.75), (.62, -.6, 3.75 - 1.05 * t), .10, yel)
    e = ease(s / d)
    cap((-.2 + .5 * e, -10.4 + 1.6 * e, 2.9), (.0 + .35 * e, 0, 1.85), 460)


@sh("g8a")
def _(u, s, d, at):                                              # ごみが来ても、どかない
    studio(RED, back=6)
    n = int(20 + 70 * ease(s / d))
    truck(True, .10 - .012 * math.sin(s * 30) * ease((s - at["壁は"]) / .2), 1.6 * s + 2)
    load(.10, .90, n, s)
    if s > at["壁は"] - .1:
        t = ease((s - at["壁は"] + .1) / .25)
        arrow((-.85, -.9, 1.6), (-.85 + .75 * t, -.9, 1.6), .10, yel)
    cap((.8 - .4 * u, -8.2, 2.6), (.35, 0, 1.6), 440)


@sh("g8b")
def _(u, s, d, at):                                              # 強く押されると、少し下がる
    studio(RED, back=6)
    c = at["少し"]
    w = .10 - .30 * ease((s - c + .1) / .2) - .28 * ease((s - c - .55) / .2)
    truck(True, w, 1.6 * s + 3)
    load(w, .90, 110, s, sq=.8 + .3 * (.1 - w))
    t = ease(s / .4)
    arrow((.95, -.9, 1.6), (.95 - .7 * t, -.9, 1.6), .12, red)
    cap((.5 - .4 * u, -8.4, 2.6), (.15, 0, 1.6), 440)


@sh("g9a")
def _(u, s, d, at):                                              # 首をかしげる
    studio(BLUE, back=6)
    truck(True, .10, 0)
    load(.10, .90, 90, s)
    MAN.put((-.7, -2.3, 0), .5, 1.15, ((.2, .3), (2.3, 1.7)), head=(0, .25 + .1 * math.sin(s * 4)), tilt=(0, .06))
    cap((.3 - .3 * u, -10.4, 2.7), (.0, 0, 1.55), 460)


@sh("g9b")
def _(u, s, d, at):                                              # 広いと、ふんわり。すきまだらけ
    studio(BLUE, back=6)
    truck(True, BX0 + .10, 0)
    for i in range(24):
        a = SP[i]
        t0 = .05 + .035 * i
        t = max(0, s - t0)
        zt = BZ0 + .26 + .43 * (i // 8)
        x = BX1 - .15 - .30 * (i % 8) - .05 * a[0]
        z = max(zt, 2.15 - 2.6 * t * t)
        if t > 0:
            bag(i, (x, -.45 + .35 * a[1], z), .22, i * 1.4)
    cap((.4 - .4 * u, -9.6, 2.7), (-.25, 0, 1.6), 460)


@sh("g10a")
def _(u, s, d, at):                                              # 両がわから、ぎゅっと
    studio(GOLD, back=6)
    c = at["ぎゅっと"]
    e = ease((s - c + .2) / .4)
    w = -.55 + .75 * e
    truck(True, w, 0)
    load(w, .88, 130, s, sq=1 - .35 * e, r=.18)
    t = ease(s / .4)
    arrow((-1.35, -.95, 1.6), (-1.35 + (.55 + .75 * e) * t, -.95, 1.6), .11, yel)
    arrow((1.95, -.95, 1.6), (1.95 - .85 * t, -.95, 1.6), .11, red)
    cap((.4 - .4 * u, -9.2, 2.7), (.05, 0, 1.6), 450)


@sh("g11a")
def _(u, s, d, at):                                              # いっぱいになった箱。壁は奥
    studio(TEAL, back=6)
    truck(True, BX0 + .14, 0)
    load(BX0 + .14, .90, 260, s)
    t = ease((s - .4) / .3)
    if t > .05:
        arrow((BX0 + .14, -.6, 3.75), (BX0 + .14, -.6, 3.75 - 1.05 * t), .10, yel)
    cap((-.6 + .4 * u, -10.8, 2.9), (-.25, 0, 1.75), 470)


@sh("g11b")
def _(u, s, d, at):                                              # 入り口の箱が開き、壁が押し出す
    studio(TEAL, back=8)
    c = at["ぜんぶ"]
    e = ease((s - .15) / max(.6, c + .5))
    w = BX0 + .14 + (BX1 - BX0 - .20) * e
    for x in (CH, SHC):
        show(x, True)
    show(WALL, True)
    WALL.location = (w, 0, 0)
    show(ROD, True)
    show(ROD2, True)
    span(ROD, (BX0, .1, 1.0), (w, .1, 1.0), .05)
    span(ROD2, (BX0, .1, 1.0), (BX0 + .4 * (w - BX0) + .1, .1, 1.0), .085)
    for i in range(260):                                         # 箱の中のごみは壁に押されて動き、出口から落ちる
        a = SP[i]
        x = BX0 + .24 + (BX1 - BX0 - .30) * a[0] + (w - BX0 - .14)
        z = BZ0 + .10 + (BZ1 - BZ0 - .22) * a[2]
        y = -YW + .10 + 1.25 * a[1] ** 1.8
        ov = x - BX1
        if ov > 0:
            t = ov / .55
            z = max(.08 + .75 * a[4] * max(0, 1 - ov / 2.6), z - 1.6 * t * t)
            x = BX1 + .85 * ov + .5 * a[5] * min(1, t)
        q = CR[i // 2] if i % 2 else CR2[i // 2]
        put(q, (x, y, z), (.15, .15, .14))
    cap((1.5 - .4 * u, -11.2, 3.2), (.55, 0, 1.35), 480)


@sh("g12a")
def _(u, s, d, at):                                              # 自転車 100 台
    studio(GOLD, back=14)
    n = int(100 * ease(s / (at["100台も"] + .3)))
    for i in range(100):
        if i < n:
            e = BIKES[i]
            show(e, True)
            e.location, e.rotation_euler = ((i % 5 - 2) * 1.35 + (.3 if (i // 5) % 2 else -.3), -1.0 + .55 * (i // 5), 0), (.12, 0, .12 * math.sin(i * 2.1))
    cap((1.4 - .7 * u, -8.6, 5.6 + .8 * u), (0, 2.2, .7), 620)


@sh("g13a")
def _(u, s, d, at):                                              # 街を走る
    show(CITY, True)
    show(SKYP, True)
    CITY.location = (3.2 * s + 5, 0, 0)
    truck(False, None, 0, 0, -s * 8)
    cap((.6 - .5 * u, -11.8, 3.2), (-.3, 0, 1.45), 800)


@sh("g13b")
def _(u, s, d, at):                                              # 中身が見える。走るプレス機
    studio(RED, back=6)
    w = .35 - .7 * ease(s / d)
    truck(True, w, 2.2 * s, 0, -s * 8)
    load(w, .88, int(60 + 60 * u), s)
    hopper(s, 2.2 * s)
    cap((.5 - .5 * u, -10.4, 2.9), (-.2, 0, 1.5), 470)


@sh("g14a")
def _(u, s, d, at):                                              # 電池がつぶれて火
    studio((.05, .06, .10), back=6)
    show(BATT, True)
    c = at["火が"]
    e = ease((s - .25) / max(.2, c - .25))
    BATT.location, BATT.scale, BATT.rotation_euler = (0, 0, 1.55), (1 + .35 * e, 1, 1 - .15 * e), (0, PI / 2, .25)
    show(CUBE, False)
    show(PLT, True)
    PLT.location = (0, 0, 3.3 - 1.22 * e)
    if s > c - .05:
        for i in range(60):
            a = SP[i]
            t = (a[0] + s * 1.9) % 1
            r = (.55 + .3 * a[1]) * (1 - .6 * t)
            put(FIRE[i], (r * math.cos(a[2] * 6.28) * 1.3, -.25 + .6 * r * math.sin(a[2] * 6.28), 1.5 + 1.7 * t), (.16 * (1 - t), .16 * (1 - t), .24 * (1 - t)))
        glow.location, glow.data.color, glow.data.energy = (0, -1.6, 2.2), (1, .4, .08), 220
    cap((.8 - .5 * u, -7.6, 2.5), (0, 0, 1.95), 420)


PLT = reg(box((0, 0, 0), (2.6, 1.5, .24), rodm, .04))


@sh("g14b")
def _(u, s, d, at):                                              # 袋をのぞく人
    studio(GOLD, back=6)
    MAN.put((-.75, -.1, 0), .75, 1.35, ((.7, .7), (.7 + .15 * math.sin(s * 5), .8)), head=(.35, .1), tilt=(.18, 0))
    bag(0, (.62, -.45, .62), .68, .4)
    show(BATT, True)
    t = ease((s - at["まざって"] + .1) / .4)
    BATT.location, BATT.scale, BATT.rotation_euler = (.72, -.55, 1.35 + 1.0 * t), (.42 * t + .001,) * 3, (0, .35, s * 1.5)
    cap((.6 - .4 * u, -8.2, 2.7), (0, 0, 1.55), 430)
