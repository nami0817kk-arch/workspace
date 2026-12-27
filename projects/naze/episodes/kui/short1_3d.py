"""杭の穴の場面。土のかたまりを y=0 で切った断面。地面が z=GZ、穴の底が z=HB、穴の半径 HR。穴の太さは大きくした想像図。"""
kit()
SP = RNG.random((700, 6))
GZ, HB, HR = 4.55, .45, .52
soils = [flat("so0", (.20, .12, .06), .95), flat("so1", (.36, .23, .11), .95), flat("so2", (.28, .19, .12), .95), flat("so3", (.42, .33, .20), .95), flat("so4", (.24, .23, .22), .95)]
grass, conc, concw = flat("grass", (.20, .38, .12), .95), flat("conc", (.44, .45, .46), .8), flat("concw", (.52, .53, .54), .45)
mud, mudf, film = alpha("mud", (.42, .25, .10), .70, .22, .1), flat("mudf", (.45, .27, .11), .3), flat("film", (.72, .40, .14), .6, 0, .25)
grain, sand, clayp = flat("grain", (.50, .38, .22), .9), flat("sand", (.72, .56, .32), .95), flat("clayp", (.80, .45, .16), .5, 0, .4)
stl, stld, yelm = flat("stl", (.62, .65, .68), .25, .9), flat("stld", (.25, .26, .28), .45, .7), flat("yelm", (.95, .55, .02), .4)
bldg, winb, winl = flat("bldg", (.55, .60, .66), .35), flat("winb", (.04, .09, .16), .15), flat("winl", (1, .80, .40), .4, 0, 2.2)
rebar, paper, gel = flat("rebar", (.42, .16, .07), .6, .4), flat("paper", (.93, .94, .95), .75), alpha("gel", (.60, .85, 1), .55, .5, .08)
skyl, tabm, white2 = flat("skyl", (.36, .58, .88), 1, 0, .6), flat("tabm", (.35, .70, .90), .6), flat("white2", (.95, .95, .95), .6)
LAY = [(GZ, GZ - .65), (GZ - .65, GZ - 1.55), (GZ - 1.55, GZ - 2.6), (GZ - 2.6, GZ - 3.6), (GZ - 3.6, 0)]


def land(hole):
    """断面の土。hole=穴あり。"""
    e = reg(empty("land"))
    for (a, b), m in zip(LAY, soils):
        h, z = a - b, (a + b) / 2
        if hole:
            for q in (-1, 1):
                box((q * (HR + 2.6) / 2, 1.0, z), (2.6 - HR, 2.0, h), m, 0).parent = e
            box((0, (HR + 2.0) / 2 + .02, z), (2 * HR, 2.0 - HR - .04, h), m, 0).parent = e
            b2 = max(b, HB)
            if a > HB:
                lathe("hw", [(HR, b2), (HR, a)], m, 40, 0, PI).parent = e
        else:
            box((0, 1.0, z), (5.2, 2.0, h), m, 0).parent = e
    if hole:
        box((0, .30, HB / 2), (2 * HR, .60, HB), soils[4], 0).parent = e
        v = []
        for i in range(25):
            a = PI * i / 24
            c, s_ = math.cos(a), math.sin(a)
            k = max(abs(c), s_)
            v += [(HR * c, HR * s_, GZ + .02), (HR * c / k, HR * s_ / k, GZ + .02)]
        mesh("tc", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(24)], grass, False).parent = e
        for q in (-1, 1):
            box((q * (HR + 2.6) / 2, 1.0, GZ + .01), (2.6 - HR, 2.0, .03), grass, 0).parent = e
        box((0, (HR + 2.0) / 2, GZ + .01), (2 * HR, 2.0 - HR, .03), grass, 0).parent = e
    else:
        box((0, 1.0, GZ + .01), (5.2, 2.0, .03), grass, 0).parent = e
    return e


LH, LS = land(True), land(False)
U = lambda m: reg(box((0, 0, 0), (1, 1, 1), m, 0))
MUD, CON = U(mud), U(concw)
MUDT = reg(cyl((0, 0, 0), HR - .02, .02, mudf, 40))


def fill(o, z0, z1, y=.10, w=2 * HR - .03):
    show(o, z1 - z0 > .01)
    o.location, o.scale = (0, y, (z0 + z1) / 2), (w, .14, max(.01, z1 - z0))


PIPE = reg(empty("pipe"))                                        # 管。先が原点
cyl((0, 0, 3.4), .10, 6.8, stl, 32, None, PIPE)
b = lathe("fun", [(.10, 6.6), (.42, 7.05), (.46, 7.05), (.13, 6.55)], stl, 40)
b.parent = PIPE
CAGE = reg(empty("cage"))
for i in range(7):
    a = PI * i / 6
    cyl((.40 * math.cos(a), .02 + .18 * math.sin(a), (HB + GZ) / 2 + .15), .018, GZ - HB, rebar, 10, None, CAGE)
for i in range(13):
    z = HB + .2 + .33 * i
    tube("cr", [(.41 * math.cos(a), .02 + .19 * math.sin(a), z) for a in np.linspace(0, PI, 14)], .014, rebar, 2).parent = CAGE
BKT = reg(empty("bkt"))                                          # 掘るバケツ
cyl((0, 0, .28), .44, .56, stld, 44, None, BKT)
for i in range(4):
    box((-.30 + .2 * i, -.18, -.05), (.09, .2, .12), yelm, .01).parent = BKT
cyl((0, 0, 3.6), .07, 6.2, stl, 24, None, BKT)
RIG = reg(empty("rig"))                                          # 掘る機械
box((1.55, .9, GZ + .45), (1.15, .9, .55), yelm, .06).parent = RIG
box((1.55, .9, GZ + .13), (1.35, 1.0, .20), stld, .06).parent = RIG
box((1.25, .75, GZ + .95), (.45, .5, .48), winb, .04).parent = RIG
tube("bm", [(1.45, .7, GZ + .6), (0, .12, GZ + 2.6)], .06, stl, 3).parent = RIG
tube("bm2", [(1.75, .7, GZ + .6), (0, .12, GZ + 2.6)], .04, stl, 3).parent = RIG


def tower(name, w, n, fh=.30):
    e = reg(empty(name))
    box((0, 0, n * fh / 2), (w, w * .8, n * fh), bldg, .02).parent = e
    k = int(w / .22)
    for j in range(n):
        for i in range(k):
            box(((i - (k - 1) / 2) * w / k * .94, -w * .4 - .005, (j + .5) * fh), (w / k * .60, .02, fh * .55), winl if SP[(j * 7 + i) % 700, 0] < .22 else winb, 0).parent = e
    return e


TW, T16 = tower("tw", 1.5, 26, .28), tower("t16", .80, 16, (GZ - HB) / 16)
PILES = [reg(cyl((0, 0, 0), .16, 1, conc, 28)) for _ in range(5)]
SKYP = reg(mesh("skyp", [(-300, 60, -60), (300, 60, -60), (300, 60, 220), (-300, 60, 220)], [(0, 1, 2, 3)], skyl, False))

# ---- 膜の大写し ----
GRN = []
for i in range(120):
    a = SP[i]
    o = reg(ball(1, grain, 2))
    o.location = (-2.7 + 1.75 * a[0], -.35 + 1.1 * a[1], .15 + 4.0 * a[2])
    r = .17 + .13 * a[3]
    o.scale = (r, r, r * .92)
    GRN.append((o, o.location.copy(), o.scale.copy()))
CLP = pool(230, clayp, 2)
FILMB = U(film)
MUDB = U(mud)
SANDB = pool(320, sand, 2)
BLOB = pool(90, conc, 2)
BLOB2 = pool(90, mudf, 2)
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.6, .15, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
# ---- 車 1 万台(1 つの形にまとめる) ----
_cv, _cf = [], []
_q = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
for i in range(10000):
    cx, cy = (i % 100 - 49.5) * .115, (i // 100) * .20
    for sx, sy, z0, z1 in ((.042, .080, .012, .045), (.034, .042, .045, .078)):
        k = len(_cv)
        _cv += [(cx + x * sx, cy + y * sy, z) for z in (z0, z1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        _cf += [tuple(k + j for j in f) for f in _q]
CARS = [reg(mesh(f"cars{j}", _cv, _cf[j * 24000:(j + 1) * 24000], flat(f"cc{j}", ((.75, .10, .06), (.08, .25, .60), (.85, .86, .88), (.90, .55, .05), (.10, .45, .25))[j], .3), False)) for j in range(5)]
BIGP = reg(cyl((0, 0, 0), .95, 2.6, conc, 72))
# ---- 紙おむつと粉 ----
DIA = reg(empty("dia"))
_d = [(-1.05, .80), (1.05, .80), (1.08, .28)] + [(1.08 - .62 * math.sin(a), .28 - .98 * (1 - math.cos(a))) for a in np.linspace(.2, PI / 2, 9)]
_d += [(-x, z) for x, z in reversed(_d[2:])]
_n = len(_d)
mesh("db", [(x, .20 * (abs(x) / 1.05) ** 2 - .22, z) for x, z in _d] + [(x, .22, z) for x, z in _d], [tuple(range(_n)), tuple(range(_n, 2 * _n))[::-1]] + [(i, _n + i, _n + (i + 1) % _n, (i + 1) % _n) for i in range(_n)], paper, False).parent = DIA
box((0, -.235, .62), (1.5, .03, .20), tabm, .01).parent = DIA
for q in (-1, 1):
    box((q * .88, -.08, .55), (.36, .10, .26), tabm, .02).parent = DIA
POW = pool(150, white2, 1)
GELB = pool(60, gel, 3)
BABY = Man(flat("bb", (1, .75, .25), .8), flat("bh", (.75, .88, .95), .7), False)


def before(k, s):
    for o, p, r in GRN:
        o.location, o.scale = p, r


def cap(p, q, pw=430, lens=34):
    look(p, q, lens, pw)


def pipe(z):
    show(PIPE, True)
    PIPE.location = (0, .02, z)


def pour(s, lev, z, n=26):
    """管の中を下りるコンクリートと、広がるつぶ。"""
    for i in range(n):
        t = (SP[i, 0] + s * .9) % 1
        put(BLOB[i], (.05 * (SP[i, 1] - .5), -.10, z + 4.2 * (1 - t)), .055)
    for i in range(n, 60):
        t = (SP[i, 0] + s * .7) % 1
        q = 1 if i % 2 else -1
        put(BLOB[i], (q * (.10 + .34 * math.sin(PI * t * .5)), -.0, min(lev - .06, z - .05 + (lev - z) * t * SP[i, 1])), .05 * math.sin(PI * t))


# ================ 場面 ================
@sh("k1a")
def _(u, s, d, at):                                              # ビルから、地面の下へ
    show(SKYP, True)
    show(LS if s < d * .45 else LH, True)
    show(TW, True)
    TW.location = (-1.45, 1.1, GZ)
    e = ease((s - .1) / (d - .3))
    show(RIG, True)
    zb = GZ - .4 - (GZ - HB - .45) * ease((s - d * .45) / (d * .5))
    if s >= d * .45:
        show(BKT, True)
        BKT.location, BKT.rotation_euler = (0, .02, zb), (0, 0, s * 6)
    cap((.9 - .4 * u, -12.6, 10.4 - 6.0 * e), (-.3 + .3 * e, 0, 8.4 - 5.6 * e), 780)


@sh("k1b")
def _(u, s, d, at):                                              # 16 階建てが、すっぽり
    studio(BLUE, back=8)
    show(LH, True)
    show(T16, True)
    e = ease((s - .1) / max(.4, at["すっぽり"] + .1))
    T16.location = (0, -.15, HB + 4.0 * (1 - e))
    T16.scale = (1, .8, 1)
    cap((.8 - .5 * u, -12.4, 5.4 - 1.0 * e), (0, 0, 3.4 - .5 * e), 520)


@sh("k2a")
def _(u, s, d, at):                                              # 砂場の穴がくずれる
    studio(GOLD, back=6)
    c = at["くずれますよね"]
    e = ease((s - c + .3) / .6)
    show(SBOX, True)
    for i in range(320):
        a = SP[i]
        an, r = 6.28 * a[0], .62 + 1.35 * math.sqrt(a[1])
        z = .28 + .62 * min(1, (r - .30) / .55) + .10 * a[2]
        if r < 1.25:
            r2 = r * (1 - .80 * e * (1.25 - r) / .65)
            z2 = z - .42 * e * (1.25 - r) / .65
            r, z = r2, z2
        put(SANDB[i], (r * math.cos(an), .2 + r * math.sin(an) * .8, z), .17 + .07 * a[3])
    show(SHV, True)
    SHV.location, SHV.rotation_euler = (1.0, -.3, 1.9 + .06 * math.sin(s * 5)), (.2, .5, 0)
    cap((.9 - .5 * u, -7.4, 5.0), (0, .1, .95), 430)


SBOX = reg(empty("sbox"))
for q in (-1, 1):
    box((q * 2.05, .2, .32), (.16, 4.0, .64), rebar, .03).parent = SBOX
    box((0, .2 + q * 1.95, .32), (4.2, .16, .64), rebar, .03).parent = SBOX
box((0, .2, .10), (4.0, 3.8, .16), sand, 0).parent = SBOX
SHV = reg(empty("shv"))
cyl((0, 0, .45), .06, .9, yelm, 20, None, SHV)
b = lathe("shb", [(0, -.55), (.12, -.45), (.22, -.10), (.20, .02), (0, .02)], stl, 28, 0, PI)
b.parent = SHV


@sh("k2b")
def _(u, s, d, at):                                              # からっぽの穴。壁はない
    studio(GOLD, back=8)
    show(LH, True)
    t = ease((s - .5) / .4)
    if t > .05:
        for z in (3.2, 1.8):
            for q in (-1, 1):
                arrow((q * 1.75, -.3, z), (q * (1.75 - 1.05 * t), -.3, z), .085, red)
    cap((.7 - .4 * u, -12.0, 5.0), (0, 0, 2.65), 500)


@sh("k3a")
def _(u, s, d, at):                                              # どろ水が満ちていく
    studio(BLUE, back=8)
    show(LH, True)
    c = at["どろ水で"]
    e = ease((s - c + .25) / .9)
    top = HB + (GZ - .12 - HB) * e
    fill(MUD, HB, top)
    show(MUDT, e > .02)
    MUDT.location = (0, 0, top)
    for i in range(40):
        a = SP[i]
        z = HB + .05 + (top - HB - .1) * ((a[2] + s * .05) % 1)
        put(CLP[i], (-HR + .1 + (2 * HR - .2) * a[0] + .03 * math.sin(s * 2 + i), .0, z), .028 if e > .1 else 0)
    cap((.8 - .5 * u, -11.6, 5.2), (0, 0, 2.7), 490)


def macro(s, stick, press=0.0):
    """左が土、右がどろ水。境が x=-.95。stick=膜のでき具合。"""
    for o, p, r in GRN:
        show(o, True)
    show(MUDB, True)
    MUDB.location, MUDB.scale = (.95, .45, 2.15), (3.8, 1.2, 4.3)
    if stick > .3:
        show(FILMB, True)
        t = ease((stick - .3) / .7)
        FILMB.location, FILMB.scale = (-.93, .42, 2.15), (.13 * t, 1.25, 4.28)
    for i in range(230):
        a = SP[i]
        z = .1 + 4.1 * a[2]
        if i < 150:
            t0 = a[0]
            w = ease((stick - t0 * .75) / .25)
            x = 1.9 - 2.4 * a[1]
            x = x + (-.84 - .10 * a[3] - x) * w
            z = z + .06 * math.sin(s * 2.2 + i) * (1 - w)
            put(CLP[i], (x, -.18 + .3 * a[4], z), .055 + .03 * a[5])
        else:
            put(CLP[i], (-.6 + 3.2 * ((a[0] - s * .06) % 1), -.18 + .3 * a[4], z + .06 * math.sin(s * 2 + i)), .05 + .02 * a[5])


@sh("k4a")
def _(u, s, d, at):                                              # つぶが壁へはりつく
    studio(TEAL, back=6)
    macro(s, ease(s / (d * .85)))
    e = ease(s / d)
    cap((.5 - .4 * u, -8.6 + .8 * e, 2.7), (-.15 - .2 * e, 0, 2.15), 440)


@sh("k5a")
def _(u, s, d, at):                                              # 膜の厚さ
    studio(TEAL, back=6)
    macro(s + 3, 1)
    t = ease((s - .2) / .3)
    arrow((-2.3, -.9, 3.4), (-2.3 + 1.15 * t, -.9, 3.4), .07, yel)
    arrow((.55, -.9, 3.4), (.55 - 1.25 * t, -.9, 3.4), .07, yel)
    cap((-.4 + .2 * u, -6.0, 2.9), (-.80, 0, 2.6), 410)


@sh("k5b")
def _(u, s, d, at):                                              # 両がわへ押す矢印。深いほど強い
    studio(TEAL, back=8)
    show(LH, True)
    fill(MUD, HB, GZ - .12)
    show(MUDT, True)
    MUDT.location = (0, 0, GZ - .12)
    c = at["押し続けるのです"]
    t = ease((s - c + 1.0) / .5)
    for i, z in enumerate((3.8, 3.05, 2.3, 1.55, .85)):
        L = (.40 + .17 * i) * t * (1 + .06 * math.sin(s * 6))
        if t > .05:
            for q in (-1, 1):
                arrow((q * .12, -.3, z), (q * (.12 + L), -.3, z), .065, blu)
    cap((.6 - .4 * u, -10.8, 4.6), (0, 0, 2.6), 480)


@sh("k6a")
def _(u, s, d, at):                                              # どろ水の穴を、上からのぞく
    studio(BLUE, back=8)
    show(LH, True)
    fill(MUD, HB, GZ - .12)
    show(MUDT, True)
    MUDT.location = (0, 0, GZ - .12)
    WRK.put((1.25, .65, GZ + .03), 1.1, .62, ((.2, .3), (2.3, 1.7)), head=(.35, .1 * math.sin(s * 3)))
    show(CAGE, True)
    CAGE.location = (0, .05, 4.2 * (1 - ease(s / (d * .8))))
    cap((.7 - .4 * u, -11.2, 7.4), (0, 0, 3.5), 500)


WRK = Man(flat("wk", (.90, .42, .03), .8), flat("wh", (.92, .92, .90), .4), True)


@sh("k6b")
def _(u, s, d, at):                                              # 上から落とすと、まざる
    studio(RED, back=8)
    show(LH, True)
    fill(MUD, HB, GZ - .12)
    for i in range(90):
        a = SP[i]
        t = (a[0] + s * .55) % 1
        z = GZ + 1.8 - 5.8 * t
        w = .10 if z > GZ - .2 else .38
        z = max(HB + .1 + .8 * a[3], z)
        put(BLOB[i], (w * 2 * (a[1] - .5) + (.05 * math.sin(s * 9 + i) if z < GZ else 0), -.12, z), .09 if z > GZ - .2 else .045 + .03 * a[4])
    t = ease((s - at["まざって"]) / .25)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -.9, 2.4), (.85 + .6 * (1 - t),) * 3
    cap((.7 - .4 * u, -11.6, 5.0), (0, 0, 3.0), 490)


@sh("k7a")
def _(u, s, d, at):                                              # 管が底まで
    studio(GOLD, back=8)
    show(LH, True)
    show(CAGE, True)
    CAGE.location = (0, .05, 0)
    fill(MUD, HB, GZ - .12)
    e = ease((s - .1) / max(.5, at["底まで"] + .2))
    pipe(HB + .10 + 4.3 * (1 - e))
    cap((.8 - .4 * u, -12.0, 5.2), (0, 0, 3.3), 500)


def rising(s, e, full=True):
    show(LH, True)
    show(CAGE, True)
    CAGE.location = (0, .05, 0)
    lev = HB + (GZ - .06 - HB) * e
    fill(CON, HB, lev, .08)
    fill(MUD, lev, GZ - .06)
    z = max(HB + .10, lev - .75)
    if e < .97:
        pipe(z)
        pour(s, lev, z)
    return lev, z


@sh("k7b")
def _(u, s, d, at):                                              # 下から満ちて、どろ水が上がる
    studio(GOLD, back=8)
    e = .06 + .62 * ease(s / d)
    lev, z = rising(s, e)
    t = ease((s - at["上へ"] + .3) / .3)
    if t > .05:
        for q in (-1, 1):
            arrow((q * .30, -.4, lev + .15), (q * .30, -.4, lev + .15 + .85 * t), .07, yel)
    for i in range(24):                                          # あふれるどろ水
        a = SP[100 + i]
        w = (a[0] + s * .8) % 1
        put(BLOB2[i], (HR + .1 + 1.5 * w, -.05 - .1 * a[1], GZ + .06 + .05 * a[2]), .06 * (1 - .4 * w))
    cap((.8 - .5 * u, -11.6, 5.0), (0, 0, 2.75), 490)


@sh("k8a")
def _(u, s, d, at):                                              # 管の先は、うめたまま
    studio(TEAL, back=8)
    lev, z = rising(s + 2, .42 + .10 * ease(s / d))
    t = ease((s - at["2メートル"] + .2) / .3)
    if t > .05:
        arrow2((.95, -.5, lev), (.95, -.5, lev - (lev - z) * t), .045, yel)
        for q in (lev, z):
            bar(yel, (.15, -.3, q), (1.15, -.5, q), .014)
    e = ease(s / d)
    cap((.7 - .4 * u, -8.2 + 1.2 * e, 3.2), (.15, 0, lev - .3), 440)


@sh("k9a")
def _(u, s, d, at):                                              # 車 1 万台
    studio(GOLD, back=26)
    show(BIGP, True)
    e = ease((s - at["1万台分の"] + .5) / .5)
    BIGP.location = (0, -.6, 1.3)
    for o in CARS:
        show(o, True)
        o.location = (0, .8, 2.62 + 3.0 * (1 - e))
        o.location = (0, -1.2, 2.72 + 2.6 * (1 - e))
        o.scale = (.42, .13, 1.0)
    show(SLB, True)
    SLB.location = (0, .1, 2.66 + 2.6 * (1 - e))
    cap((1.0 - .6 * u, -9.6, 6.2), (0, 0, 2.05), 520)


SLB = reg(box((0, 0, 0), (5.0, 2.8, .10), stld, .02))


@sh("k10a")
def _(u, s, d, at):                                              # どろの山が、粉の山に
    studio(BLUE, back=6)
    for i in range(150):
        a = SP[i]
        an, r = 6.28 * a[0], 1.15 * math.sqrt(a[1])
        w = ease((s - .5 - .5 * a[2]) / .25)
        p = (r * math.cos(an), .2 + r * math.sin(an) * .8, .10 + 1.35 * (1 - r / 1.2) * a[3] + .25 * (1 - r / 1.2))
        put(CLP[i], p, .13 * (1 - w))
        put(POW[i], p, .12 * w)
    cap((.7 - .4 * u, -7.6, 3.4), (0, 0, .95), 420)


@sh("k10b")
def _(u, s, d, at):                                              # 紙おむつと、水をすってふくらむ粉
    studio(BLUE, back=6)
    show(DIA, True)
    DIA.location, DIA.rotation_euler = (0, .3, 2.55), (0, 0, .30 * math.sin(s * 1.6))
    for i in range(60):
        a = SP[i]
        an, r = 6.28 * a[0], 1.35 * math.sqrt(a[1])
        g = ease((s - .5 - .4 * a[2]) / .6)
        put(GELB[i], (.1 + r * math.cos(an), -.6 + .6 * r * math.sin(an), .08 + .22 * g + .25 * a[3] * g), .05 + .20 * g)
    cap((.6 - .4 * u, -8.2, 3.4), (0, 0, 1.75), 440)


@sh("k11a")
def _(u, s, d, at):                                              # ビルと、下の柱たち
    show(SKYP, True)
    show(LS, True)
    show(TW, True)
    TW.location = (0, 1.0, GZ)
    for i, o in enumerate(PILES):
        show(o, True)
        L = 3.5 * ease((s - .15 * i) / .5)
        o.location, o.scale = (-.60 + .30 * i, -.06, GZ - L / 2), (.62, .62, max(.01, L))
    cap((1.2 - .5 * u, -15.4, 6.4), (0, 0, 5.0), 820)


@sh("k11b")
def _(u, s, d, at):                                              # どろ水が抜けて、柱が残る
    studio(RED, back=8)
    e = .55 + .45 * ease(s / (d * .8))
    rising(s, e)
    cap((.7 - .4 * u, -11.4, 4.8), (0, 0, 2.7), 480)


@sh("k12a")
def _(u, s, d, at):                                              # 見上げてから、足もとへ
    show(SKYP, True)
    show(LS, True)
    show(TW, True)
    TW.location = (0, 1.0, GZ)
    e = ease((s - at["足もとの"] + .4) / 1.0)
    for i, o in enumerate(PILES):
        show(o, True)
        o.location, o.scale = (-.60 + .30 * i, -.06, GZ - 1.75), (.62, .62, 3.5)
    WRK.put((1.55, .5, GZ + .03), .3, .55, ((.1, .2), (.1, .2)), head=(-.35 + .8 * e, 0))
    cap((1.0 - .5 * u, -12.4, 9.0 - 4.6 * e), (0, 0, 8.2 - 5.0 * e), 800)
