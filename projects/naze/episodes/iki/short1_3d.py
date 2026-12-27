"""息の場面。顔は左にいて右(+x)を向き、手のひらは右で左を向く。だいだい=息、青=部屋の空気。流れの形は想像図。"""
kit()
SP = RNG.random((600, 6))
skinb, lipm, hairm, eyew = flat("skinb", (.86, .56, .38), .55), flat("lipm", (.62, .20, .16), .45), flat("hairm", (.05, .035, .025), .7), flat("eyew", (.92, .92, .92), .3)
dark, shirt = flat("dark", (.03, .015, .015), .8), flat("shirt", (.10, .30, .52), .85)
brm, rmm = alpha("brm", (1, .42, .06), .80, 1.1), alpha("rmm", (.20, .60, 1), .80, .9)
haam = soft("haam", (1, .50, .12), .30, .9)
handm = glowm("handm", (.86, .56, .38), 0, .55)
coatm = alpha("coatm", (1, .45, .10), .26, .7, .2)
fanm, fanb, metal = flat("fanm", (.88, .90, .92), .3), alpha("fanb", (.25, .60, .90), .55, .15, .15), flat("metal", (.45, .47, .50), .35, .8)
bowl, bowlr, soup, nood = flat("bowl", (.72, .08, .05), .3), flat("bowlr", (.93, .92, .88), .35), flat("soup", (.62, .30, .07), .12), flat("nood", (.95, .78, .36), .5)
eggw, eggy, nori, wood = flat("eggw", (.95, .94, .90), .4), flat("eggy", (1, .55, .06), .4), flat("nori", (.02, .06, .03), .7), flat("wood", (.52, .32, .16), .7)
MX, MZ = -1.02, 2.15                                             # 口の位置
HX = 1.35                                                        # 手のひらの面

# ---- 顔(横向き、+x を向く) ----
HEAD = reg(empty("head"))
ball(1, skinb, 5, HEAD, (-2.05, 0, 2.55), (.98, .86, 1.12))
ball(1, skinb, 4, HEAD, (-1.72, 0, 1.92), (.72, .62, .60))
ball(.17, skinb, 4, HEAD, (-1.06, 0, 2.52), (1.1, .9, 1))
ball(1, hairm, 5, HEAD, (-2.22, .02, 2.82), (1.00, .92, 1.02))
for q in (-1, 1):
    ball(.15, eyew, 4, HEAD, (-1.24, q * .40, 2.86), (.62, .9, 1))
    ball(.085, dark, 3, HEAD, (-1.145, q * .42, 2.86), (.55, .9, 1))
    o = box((-1.20, q * .42, 3.10), (.10, .30, .055), hairm, .02)
    o.parent = HEAD
    ball(1, skinb, 3, HEAD, (-2.05, q * .88, 2.48), (.20, .10, .26))
cyl((-2.12, 0, 1.15), .42, .9, skinb, 40, None, HEAD)
ball(1, shirt, 4, HEAD, (-2.25, 0, .28), (1.15, 1.35, .62))
MO, MF = reg(empty("mo")), reg(empty("mf"))                      # 開いた口・すぼめた口
for e, r, w in ((MO, .27, .075), (MF, .085, .075)):
    tube("lp", [(MX + .02, r * math.cos(a) * .95, MZ + r * math.sin(a)) for a in np.linspace(0, 2 * PI, 36)], w, lipm, 4).parent = e
    o = cyl((MX - .03, 0, MZ), r, .06, dark, 36, None, e)
    o.rotation_euler = (0, PI / 2, 0)

# ---- 手(手のひらが -x) ----
HAND = reg(empty("hand"))


def handshape(par, m, g=0.0):
    ball(1, m, 4, par, (.12, 0, -.05), (.17 + g, .48 + g, .52 + g))
    for i in range(4):
        y = -.33 + .22 * i
        L = (.62, .74, .70, .54)[i]
        tube("fg", [(.12, y, .30), (.10, y * 1.08, .30 + L * .5), (.06, y * 1.12, .30 + L)], .098 + g, m, 5).parent = par
        ball(.098 + g, m, 3, par, (.06, y * 1.12, .30 + L))
    tube("th", [(.10, -.36, -.22), (.05, -.62, .02), (.03, -.74, .24)], .105 + g, m, 5).parent = par
    ball(.105 + g, m, 3, par, (.03, -.74, .24))
    tube("wr", [(.14, 0, -.40), (.18, 0, -1.6)], .23 + g, m, 6).parent = par


handshape(HAND, handm)
COAT = reg(empty("coat"))
handshape(COAT, coatm, .085)
FING = reg(empty("fing"))                                        # 1 本だけ立てた指
tube("f1", [(.0, 0, -1.4), (0, 0, 0)], .125, handm, 6).parent = FING
ball(.125, handm, 4, FING, (0, 0, 0))
ball(1, handm, 4, FING, (.12, .1, -1.55), (.30, .34, .34))

BR, RM = pool(170, brm, 2, False), pool(260, rmm, 2, False)
HA = pool(40, haam, 3, False)
CUB = [reg(box((0, 0, 0), (.62, .62, .62), brm if i == 0 else rmm, .05)) for i in range(6)]
# ---- サーモカメラの枠 ----
FRM = reg(empty("frm"))
for q in (-1, 1):
    box((q * 1.62, 0, 0), (.10, .10, 3.5), dark, .02).parent = FRM
    box((0, 0, q * 1.75), (3.34, .10, .10), dark, .02).parent = FRM
# ---- 扇風機 ----
FAN = reg(empty("fan"))
cyl((0, 0, .06), .55, .12, fanm, 48, None, FAN)
cyl((0, 0, .95), .07, 1.8, fanm, 24, None, FAN)
FH = empty("fh", FAN, (0, 0, 2.15))
BL = empty("bl", FH)
for k in range(5):
    a = 2 * PI * k / 5
    v = []
    for i in range(9):
        t = i / 8
        r = .16 + .72 * t
        w = .26 * math.sin(PI * min(1, .25 + t * .8))
        for q in (-1, 1):
            an = a + q * w / max(.3, r) * .8
            v.append((.10 * q, r * math.cos(an), r * math.sin(an)))
    mesh("bd", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(8)], fanb, True).parent = BL
ball(.17, fanm, 4, BL)
for x in (-.18, .18):
    for r in (.98, .66, .34):
        tube("fg", [(x, r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, 2 * PI, 48)], .018, metal, 2).parent = FH
for k in range(16):
    a = 2 * PI * k / 16
    for x in (-.18, .18):
        tube("fs", [(x * 1.3, .14 * math.cos(a), .14 * math.sin(a)), (x, .98 * math.cos(a), .98 * math.sin(a))], .010, metal, 2).parent = FH
o = cyl((-.38, 0, 0), .24, .45, fanm, 36, None, FH)
o.rotation_euler = (0, PI / 2, 0)
# ---- ラーメン ----
RAM = reg(empty("ram"))
lathe("bw", [(0, .02), (.42, .02), (.45, .12), (.95, .55), (1.08, .92), (1.02, .92), (.90, .58), (.40, .16), (0, .15)], bowl, 72).parent = RAM
lathe("bwr", [(1.005, .90), (1.05, .935), (1.095, .90)], bowlr, 72).parent = RAM
cyl((0, 0, .78), .985, .02, soup, 72, None, RAM)
for i in range(26):
    a = SP[i]
    r0, an = .62 * math.sqrt(a[0]), a[1] * 6.28
    P = [(r0 * math.cos(an) + .30 * math.cos(an + 1.5 + t * 2.4) * t, r0 * math.sin(an) + .30 * math.sin(an + 1.5 + t * 2.4) * t, .80 + .05 * math.sin(t * 5 + i)) for t in np.linspace(0, 1, 10)]
    tube("nd", P, .032, nood, 3).parent = RAM
for q in (-1, 1):
    ball(1, eggw, 4, RAM, (.42 * q - .1, -.38, .84), (.24, .19, .09))
    ball(1, eggy, 3, RAM, (.42 * q - .1, -.40, .90), (.12, .10, .06))
o = box((.55, .42, 1.12), (.55, .05, .70), nori, 0)
o.rotation_euler, o.parent = (-.25, 0, -.4), RAM
TBL = reg(box((0, 0, -.06), (5.6, 3.6, .12), wood, .03))
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.6, .15, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS


def before(k, s):
    lit(handm, 0, (.86, .56, .38))
    HAND.rotation_euler = COAT.rotation_euler = (0, 0, .35 if NAMES[k] in ("b9b", "b12b") else 0)
    HAND.scale = (1, 1, 1)
    TREE.rotation_euler = (0, 0, 0)
    for o in HA:
        o.color = (1, 1, 1, 1)


def cap(p, q, pw=430, lens=34):
    look(p, q, lens, pw)


def face(mode, dx=0.0, dz=0.0):
    """mode: "haa" 開く・"fuu" すぼめる・None 閉じ気味。"""
    for e in (HEAD, MO if mode == "haa" else MF):
        show(e, True)
        e.location = (dx, 0, dz)


def hand(x=HX, z=2.05, hot=0.0, coat=0.0):
    show(HAND, True)
    HAND.location = (x, 0, z)
    lit(handm, .9 * hot, tuple(a + (b - a) * hot for a, b in zip((.86, .56, .38), (1, .10, .02))))
    if coat > .02:
        show(COAT, True)
        COAT.location = (x, 0, z)


def fuu(s, x0=MX + .10, x1=HX - .05, z=MZ, mix=True, n=70, k=1.0, amb=True, i0=0):
    """細く速い息。離れるほど太くなり、青がまざる。"""
    D = x1 - x0
    for i in range(n):
        a = SP[i0 + i]
        t = (a[0] + s * 1.9) % 1
        r = (.05 + .40 * t * k) * math.sqrt(a[1])
        an = 6.28 * a[2]
        put(BR[i0 + i], (x0 + D * t, r * math.cos(an) * .8, z + r * math.sin(an)), .050 + .012 * a[3])
    if not mix:
        return
    for i in range(200):                                         # まわりから寄ってきて、いっしょに飛ぶ
        a = SP[200 + i]
        t = (a[0] + s * .75) % 1
        xe = .10 + .75 * a[1]                                    # 入りこむ所
        an = 6.28 * a[2]
        if t < .5:
            w = t / .5
            R = (.05 + .40 * xe * k) * .8 + (1.15 + .5 * a[3]) * (1 - w) ** 1.5
            x = x0 + D * (xe - .10 * (1 - w))
            if not amb:
                R, x = 9, 40
        else:
            w = (t - .5) / .5
            x = x0 + D * (xe + (1 - xe) * w ** .8)
            R = (.05 + .40 * (xe + (1 - xe) * w) * k) * math.sqrt(a[4])
        put(RM[i], (x, R * math.cos(an) * .8, z + R * math.sin(an)), .048 if R < 5 else 0)


def haa(s, x0=MX + .10, x1=HX - .05, z=MZ, n=40):
    """太くてゆっくりの息。"""
    D = x1 - x0
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * .42) % 1
        r = .30 * math.sqrt(a[1]) * (1 + .15 * t)
        an = 6.28 * a[2]
        put(HA[i], (x0 + D * t, r * math.cos(an) * .8, z + r * math.sin(an) + .05 * t), .26 + .10 * a[3])
        HA[i].color = (1, 1, 1, min(1, t * 6, (1 - t) * 5))
    for i in range(60):
        a = SP[60 + i]
        t = (a[0] + s * .42) % 1
        r = .32 * math.sqrt(a[1])
        an = 6.28 * a[2]
        put(BR[i], (x0 + D * t, r * math.cos(an) * .8, z + r * math.sin(an) + .05 * t), .046)


# ================ 場面 ================
@sh("b1a")
def _(u, s, d, at):
    studio(TEAL, back=6)
    face("haa" if int(s * 2.4) % 2 == 0 else "fuu")
    hand()
    cap((.6 - .5 * u, -9.4, 2.7), (-.35, 0, 2.05), 450)


@sh("b1b")
def _(u, s, d, at):                                              # ハー → フー
    c = at["フーは"]
    if s < c - .05:
        studio(RED, back=6)
        face("haa")
        haa(s + 2)
        hand(hot=ease(s / .8))
    else:
        studio(BLUE, back=6)
        face("fuu")
        fuu(s + 1)
        hand()
    cap((.5 - .4 * u, -9.0, 2.6), (-.30, 0, 2.05), 450)


@sh("b2a")
def _(u, s, d, at):                                              # 口元の大写し。上と下に 2 つの口
    studio(GOLD, back=6)
    c = at["ほとんど"]
    for j, (e, dz) in enumerate(((MO, .95), (MF, -.95))):
        show(e, True)
        e.location, e.rotation_euler = (1.02 - .9, 0, dz - .05), (0, 0, 0)
    for i in range(110):
        a = SP[i]
        t = (a[0] + s * (.5 if i < 60 else 1.6)) % 1
        if i < 60:
            r, zc = .24 * math.sqrt(a[1]), MZ + .90
        else:
            r, zc = (.05 + .10 * t) * math.sqrt(a[1]), MZ - 1.00
        an = 6.28 * a[2]
        put(BR[i], (-.80 + 1.3 * t, r * math.cos(an), zc + r * math.sin(an)), .055)
    t = ease((s - c + .15) / .3)
    if t > .05:
        for zc in (MZ + .90, MZ - 1.0):
            show(TH[0 if zc > MZ else 1], True)
            o = TH[0 if zc > MZ else 1]
            o.location, o.scale = (1.15, -.1, zc - .45), (t, t, t)
    cap((1.4 - .5 * u, -7.8, 2.8), (.15, 0, 2.05), 420)


TH = []
for j in range(2):
    e = reg(empty("th"))
    cyl((0, 0, .58), .095, 1.0, alpha("tubeg", (.85, .95, 1), .28, .25, .05), 28, None, e)
    cyl((0, 0, .45), .055, .70, red, 20, None, e)
    ball(.17, red, 4, e)
    TH.append(e)


@sh("b3a")
def _(u, s, d, at):                                              # 指を、くちびるのすぐ前へ
    studio(BLUE, back=6)
    face("fuu")
    e = ease((s - at["指を"] + .1) / .6)
    x = .9 + (-.62 - .9) * e
    show(FING, True)
    FING.location = (x, 0, MZ + .06)
    fuu(s, x1=x - .10, k=.4, mix=False, n=60)
    cap((.5 - .4 * u, -8.6, 2.6), (-.55, 0, 2.15), 440)


@sh("b3b")
def _(u, s, d, at):                                              # 大写し。指が赤らむ
    studio(RED, back=6)
    face("fuu")
    show(FING, True)
    FING.location = (-.60, 0, MZ + .06)
    e = ease((s - at["あたたかい"] + .25) / .4) if "あたたかい" in at else ease(s / .6)
    lit(handm, .9 * e, tuple(a + (b - a) * e for a, b in zip((.86, .56, .38), (1, .12, .02))))
    fuu(s, x1=-.70, k=.3, mix=False, n=60)
    k = ease(s / d)
    cap((.4 - .3 * u, -6.4 + .5 * k, 2.4), (-.75, 0, 2.15), 420)


@sh("b4a")
def _(u, s, d, at):                                              # 口と手のあいだ
    studio(TEAL, back=6)
    face("fuu")
    hand()
    fuu(s, mix=s > at["冷えて"] - .5)
    t = ease((s - .2) / .5)
    arrow2((MX + .1, -.9, 3.45), (MX + .1 + (HX - MX - .1) * t, -.9, 3.45), .06, yel)
    cap((.5 - .4 * u, -9.2, 2.7), (-.25, 0, 2.15), 450)


@sh("b5a")
def _(u, s, d, at):                                              # 細くて速い
    studio(BLUE, back=6)
    face("fuu")
    fuu(s, x1=2.6, mix=False)
    cap((.7 - .4 * u, -8.8, 2.7), (-.10, 0, 2.15), 450)


@sh("b5b")
def _(u, s, d, at):                                              # まわりの青が、吸いよせられる
    studio(BLUE, back=6)
    face("fuu")
    fuu(s, x1=2.6)
    t = ease((s - at["どんどん"] + .3) / .3)
    if t > .05:
        for q in (-1, 1):
            for x in (-.1, .75):
                arrow((x, -.5, MZ + q * 1.45), (x + .18, -.5, MZ + q * (1.45 - .80 * t)), .07, blu)
    cap((.6 - .4 * u, -8.8, 2.6), (.15, 0, 2.15), 450)


@sh("b6a")
def _(u, s, d, at):                                              # 1 が 6 にふえる
    studio(GOLD, back=6)
    c = at["6倍"]
    for i, o in enumerate(CUB):
        t = 1 if i == 0 else ease((s - c + .75 - .12 * i) / .2)
        show(o, t > .02)
        o.location = (-.72 + .72 * (i % 3), 0, 2.55 - .72 * (i // 3))
        o.scale, o.rotation_euler = (t, t, t), (0, 0, .35)
    cap((.7 - .4 * u, -8.0, 3.2), (0, 0, 2.15), 430)


@sh("b6b")
def _(u, s, d, at):                                              # 手に届くのは、ほとんど青
    studio(BLUE, back=6)
    hand(.95, 2.05)
    fuu(s + 2, x0=-2.6, x1=.90, n=36, k=1.1)
    for i, o in enumerate(CUB):
        show(o, True)
        o.location, o.scale, o.rotation_euler = (-1.15 + .46 * i, -.4, 4.05), (.62, .62, .62), (0, 0, .3)
        if i and s < at["5は"] - .1 if "5は" in at else False:
            show(o, False)
    cap((.4 - .4 * u, -9.0, 2.8), (-.05, 0, 2.45), 450)


@sh("b7a")
def _(u, s, d, at):                                              # ハー。太くてゆっくり
    studio(RED, back=6)
    face("haa")
    haa(s, x1=2.2)
    cap((.7 - .4 * u, -8.8, 2.7), (-.15, 0, 2.15), 450)


@sh("b7b")
def _(u, s, d, at):                                              # 手に届いて、赤くなる
    studio(RED, back=6)
    face("haa", .35)
    haa(s + 3, x0=MX + .45)
    hand(1.10, hot=ease((s - .3) / .8))
    cap((.4 - .4 * u, -8.4, 2.6), (.0, 0, 2.15), 440)


@sh("b8a")
def _(u, s, d, at):                                              # 首をかしげる
    studio(TEAL, back=6)
    face("fuu", -.25)
    HEAD.rotation_euler = (0, 0, 0)
    fuu(s, x0=MX - .15, x1=HX - .05)
    hand()
    t = ease((s - at["こんなに"] + .1) / .25)
    if t > .05:
        for i in range(6):
            a = 2 * PI * i / 6
            put(BR[160 + i], (HX + .1 + .95 * math.cos(a), -.2, 2.35 + 1.0 * math.sin(a)), 0)
            arrow((HX - .1 + 1.25 * math.cos(a), -.5, 2.35 + 1.25 * math.sin(a)), (HX - .1 + (1.25 - .30 * t) * math.cos(a), -.5, 2.35 + (1.25 - .30 * t) * math.sin(a)), .045, blu)
    cap((.5 - .4 * u, -9.2, 2.7), (-.10, 0, 2.15), 450)


@sh("b9a")
def _(u, s, d, at):                                              # 手がうすい服を着る
    studio(GOLD, back=6)
    c = at["うすい"]
    e = ease((s - c + .3) / .4)
    hand(.05, 1.95, coat=e)
    COAT.scale = (1, 1, 1)
    HAND.rotation_euler = COAT.rotation_euler = (0, 0, 1.15 + .2 * math.sin(s))
    cap((.4 - .3 * u, -7.4, 2.5), (.05, 0, 2.0), 420)


@sh("b9b")
def _(u, s, d, at):                                              # フーで、はがれる
    studio(BLUE, back=6)
    c = at["はぎとる"]
    e = ease((s - c + .2) / .35)
    hand(.45, 1.95, coat=1 if e < .3 else 0)
    fuu(s, x0=-2.8, x1=.42, n=40)
    if e >= .3:
        for i in range(60, 170):
            a = SP[i]
            t = (s - c + .1) * (1.4 + a[3])
            put(BR[i], (.45 + .25 * a[0] + 2.2 * t, -.6 + 1.2 * a[1], 1.35 + 1.9 * a[2] + .3 * t * (a[4] - .5)), .055)
    cap((.4 - .4 * u, -8.2, 2.5), (.05, 0, 2.05), 440)


@sh("b10a")
def _(u, s, d, at):                                              # 扇風機と人
    studio(TEAL, back=6)
    show(FAN, True)
    FAN.location, FAN.rotation_euler = (-1.25, 0, 0), (0, 0, 0)
    BL.rotation_euler = (s * 17, 0, 0)
    WRK.put((1.15, 0, 0), -PI / 2, 1.45, ((.15, .2), (.15, .2)), head=(-.12, 0), tilt=(-.05, 0))
    for i in range(110):
        a = SP[i]
        t = (a[0] + s * 1.1) % 1
        r, an = .85 * math.sqrt(a[1]), 6.28 * a[2]
        put(RM[i], (-.95 + 3.6 * t, r * math.cos(an) * .8, 2.15 + r * math.sin(an)), .05)
    cap((.5 - .4 * u, -9.4, 2.7), (0, 0, 1.75), 450)


WRK = Man(flat("wk", (.85, .35, .10), .8), flat("wh", (.05, .04, .03), .7), False)


@sh("b11a")
def _(u, s, d, at):                                              # ラーメンにフー
    studio(RED, back=6)
    show(TBL, True)
    TBL.location = (.6, 0, .40)
    show(RAM, True)
    RAM.location = (.72, 0, .40)
    face("fuu", -.55, .25)
    for i in range(170):
        a = SP[i]
        t = (a[0] + s * 1.3) % 1
        w = t
        x, z = MX - .45 + 1.75 * w, MZ + .25 - 1.05 * w ** 1.3
        r, an = (.05 + .42 * t) * math.sqrt(a[1]), 6.28 * a[2]
        q = BR[i] if i < 30 else RM[i]
        put(q, (x + .3 * r * math.sin(an), r * math.cos(an) * .9, z + .75 * r * math.sin(an)), (.048 if i < 30 or t > .2 else 0))
    steam(s + 2, 1.15, 1.35, .7, 1.7, 16, .5)
    cap((.5 - .4 * u, -9.2, 3.5), (-.30, 0, 1.75), 450)


@sh("b12a")
def _(u, s, d, at):                                              # 「冷たい息」にばつ
    studio(BLUE, back=6)
    face("fuu")
    fuu(s, x1=2.4, mix=False)
    t = ease((s - at["出ていませんでした"] + .05) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (.55, -.9, MZ), (.70 + .6 * (1 - t),) * 3
    cap((.6 - .4 * u, -9.0, 2.7), (-.15, 0, 2.15), 450)


@sh("b12b")
def _(u, s, d, at):                                              # 集めて、ぶつける
    studio(GOLD, back=6)
    face("fuu", -.2)
    fuu(s + 4, x0=MX - .1, x1=HX - .05)
    hand()
    cap((.6 - .5 * u, -8.8 + .5 * u, 2.7), (.05, 0, 2.15), 450)


@sh("b13a")
def _(u, s, d, at):                                              # 顔をどんぶりから離す
    studio(TEAL, back=6)
    show(TBL, True)
    TBL.location = (.6, 0, .40)
    show(RAM, True)
    RAM.location = (1.0, 0, .40)
    e = ease((s - at["離して"] + .5) / .8)
    dx = .10 - .75 * e
    face("fuu", dx, .15)
    x0, x1 = MX + .10 + dx, 1.0
    for i in range(170):
        a = SP[i]
        t = (a[0] + s * 1.3) % 1
        x, z = x0 + (x1 - x0) * t, MZ + .15 - 1.0 * t ** 1.3
        r, an = (.05 + .42 * t) * math.sqrt(a[1]), 6.28 * a[2]
        n = 110 - int(80 * e)
        q = BR[i] if i < n else RM[i]
        put(q, (x + .3 * r * math.sin(an), r * math.cos(an) * .9, z + .75 * r * math.sin(an)), .048)
    steam(s + 2, 1.35, 1.35, .7, 1.7, 14, .5)
    cap((.6 - .4 * u, -9.6, 3.5), (-.20, 0, 1.75), 460)


# ================ 長くした分(2026-12-28) ================
MANA = Man(flat("ma", (.62, .30, .10), .85), flat("mh", (.20, .12, .07), .8), False)          # 昔の人
SATY = Man(flat("sa", (.10, .34, .12), .85), flat("shh", (.16, .09, .04), .9), False)          # 森の精(つのがある)
for q in (-1, 1):
    tube("hn", [(q * .12, 0, .20), (q * .22, -.02, .38), (q * .20, -.06, .54)], .045, flat("horn", (.80, .70, .50), .5), 3).parent = SATY.h
SNOW = pool(110, flat("snow", (.95, .97, 1), .9, 0, .4), 1, False)
TREE = reg(empty("tree"))
for i in range(9):
    x, y = -4.2 + 1.05 * i, 3.2 + 1.6 * SP[i, 0]
    cyl((x, y, .5), .11, 1.0, hairm, 14, None, TREE)
    for j in range(3):
        lathe("tr", [(.78 - .20 * j, .75 + .62 * j), (0, 1.75 + .62 * j)], flat("pine", (.04, .20, .09), .9), 20).parent = TREE
        TREE.children[-1].location = (x, y, 0)
OKA = reg(empty("oka"))                                          # おかゆの鉢
lathe("ob", [(0, 0), (.22, 0), (.42, .22), (.46, .36), (.42, .36), (.36, .22), (0, .10)], wood, 48).parent = OKA
cyl((0, 0, .29), .405, .02, bowlr, 48, None, OKA)
TB2 = reg(empty("tb2"))
box((0, 0, .98), (2.3, 1.0, .10), wood, .02).parent = TB2
for x in (-1.0, 1.0):
    box((x, 0, .48), (.12, .8, .96), wood, .01).parent = TB2
DOOR = reg(empty("door"))
box((0, 0, 1.35), (1.35, .10, 2.7), hairm, .02).parent = DOOR
box((0, -.06, 1.30), (1.10, .04, 2.45), flat("night", (.02, .05, .13), 1, 0, .4), 0).parent = DOOR
RING = reg(empty("ring"))                                        # 羽根のない扇風機。風は +x へ
b_ = lathe("rgb", [(.80, -.16), (.86, -.18), (.95, .02), (.90, .20), (.84, .18), (.80, .05), (.80, -.16)], fanm, 72)
b_.parent, b_.rotation_euler, b_.location = RING, (0, PI / 2, 0), (0, 0, 2.35)
cyl((0, 0, .60), .36, 1.15, fanm, 48, None, RING)
cyl((0, 0, 1.33), .22, .40, fanm, 40, None, RING)
for i in range(4):
    tube("gr", [(.365 * math.cos(a), .365 * math.sin(a), .30 + .14 * i) for a in np.linspace(0, 2 * PI, 40)], .014, metal, 2).parent = RING
CB15 = [reg(box((0, 0, 0), (.34, .34, .34), brm if i == 0 else rmm, .03)) for i in range(15)]


def snow(s, n=110, y0=-1.5):
    for i in range(n):
        a = SP[i]
        put(SNOW[i], (-3 + 6 * a[0] + .3 * math.sin(s + i), y0 + 4.5 * a[1], 5.2 * ((a[2] - s * .16) % 1)), .030 + .025 * a[3])


def puff(p, q, s, n=26, m=None, r=.10, sp=1.3):
    for i in range(n):
        a = SP[300 + i]
        t = (a[0] + s * sp) % 1
        w = r * (.3 + t)
        put((m or BR)[i], tuple(p[j] + (q[j] - p[j]) * t + w * (a[1 + j] - .5) * 2 for j in range(3)), .042)


@sh("x1a")
def _(u, s, d, at):                                              # 腕を組んで怒る森の精
    studio(RED, back=6)
    k = 1 + .02 * math.sin(s * 14)
    SATY.put((0, 0, 0), .25, 1.75 * k, ((.9, 1.9), (.9, 1.9)), head=(.10, .12 * math.sin(s * 6)))
    for i in range(16):
        a = SP[i]
        t = (a[0] + s * .9) % 1
        q = 1 if i % 2 else -1
        put(HA[i], (q * (.35 + .5 * t), -.2, 3.05 + .7 * t), .10 + .16 * t)
        HA[i].color = (1, 1, 1, (1 - t) * .8)
    cap((.5 - .4 * u, -8.8, 2.6), (0, 0, 1.80), 440)


@sh("x1b")
def _(u, s, d, at):                                              # 本が開く
    studio(GOLD, back=6)
    show(BOOK, True)
    BOOK.location, BOOK.rotation_euler = (0, 0, 1.75), (-.55, 0, .12 * math.sin(s))
    e = ease(s / .6)
    PGL.rotation_euler, PGR.rotation_euler = (0, 0, 1.35 * (1 - e) + .14), (0, 0, -1.35 * (1 - e) - .14)
    cap((.4 - .4 * u, -7.6, 3.2), (0, 0, 1.75), 430)


BOOK = reg(empty("book"))
PGL, PGR = empty("pgl", BOOK), empty("pgr", BOOK)
for q, par in ((-1, PGL), (1, PGR)):
    box((q * .72, 0, .0), (1.40, .10, 2.0), flat("bkc", (.30, .08, .05), .6), .02).parent = par
    box((q * .70, -.08, .0), (1.30, .08, 1.86), bowlr, .01).parent = par
    for i in range(7):
        if q > 0 or i > 3:
            box((q * .70, -.125, .66 - .20 * i), (.98 - (.25 if i == 6 else 0), .01, .035), dark, 0).parent = par
ball(.20, flat("inkb", (.30, .16, .08), .8), 3, PGL, (-.70, -.13, .48), (1, .1, 1.1))
for q in (-1, 1):
    tube("ih", [(-.70 + q * .10, -.13, .64), (-.70 + q * .18, -.13, .82)], .025, dark, 2).parent = PGL


@sh("x2a")
def _(u, s, d, at):                                              # 雪の中、手に息
    studio(BLUE, back=8)
    show(TREE, True)
    snow(s)
    MANA.put((-.45, 0, 0), .75, 1.65, ((1.25, 1.75), (1.25, 1.75)), spread=-.16, head=(.18, 0))
    puff((.05, -.42, 2.50), (.40, -.62, 2.20), s, r=.09, sp=.8)
    cap((.7 - .4 * u, -8.8, 2.6), (-.05, 0, 1.75), 440)


@sh("x2b")
def _(u, s, d, at):                                              # 横で見ている森の精
    studio(BLUE, back=8)
    show(TREE, True)
    snow(s + 2)
    MANA.put((-1.05, 0, 0), .75, 1.35, ((1.25, 1.75), (1.25, 1.75)), spread=-.16, head=(.18, 0))
    puff((-.64, -.35, 2.05), (-.36, -.50, 1.80), s, r=.08, sp=.8)
    SATY.put((.95, .1, 0), -1.0, 1.35, ((.1, .3), (2.2, 1.7)), head=(0, .15 * math.sin(s * 3)), tilt=(.08, 0))
    cap((.5 - .4 * u, -9.2, 2.6), (0, 0, 1.60), 450)


def table(s):
    show(TB2, True)
    show(OKA, True)
    OKA.location = (-.35, -.25, 1.03)
    steam(s + 2, -.35, 1.45, .3, 1.3, 9, .32, -.25)


@sh("x3a")
def _(u, s, d, at):                                              # おかゆに息
    studio(GOLD, back=6)
    table(s)
    MANA.put((-1.15, .35, .25), .95, 1.40, ((.9, .9), (.9, .9)), tilt=(.18, 0), head=(.20, 0))
    puff((-.72, -.02, 2.20), (-.38, -.22, 1.42), s, r=.14, sp=1.6)
    cap((.6 - .4 * u, -8.6, 2.9), (-.20, 0, 1.70), 440)


@sh("x3b")
def _(u, s, d, at):                                              # びっくりする森の精
    studio(GOLD, back=6)
    table(s + 2)
    MANA.put((-1.15, .35, .25), .95, 1.40, ((.9, .9), (2.0, .6 + .3 * math.sin(s * 7))), head=(0, .1))
    k = ease((s - .3) / .25)
    SATY.put((1.15, .35, .25 + .12 * k), -.95, 1.40, ((.4 + 1.6 * k, .5), (.4 + 1.6 * k, .5)), spread=.12 + .5 * k)
    cap((.5 - .4 * u, -9.2, 2.9), (0, 0, 1.70), 450)


@sh("x4a")
def _(u, s, d, at):                                              # 指をさして怒る
    studio(RED, back=6)
    table(s + 4)
    MANA.put((-1.15, .35, .25), .95, 1.40, ((.7, .9), (.7, .9)), head=(-.1, 0), tilt=(-.10, 0))
    SATY.put((1.15, .35, .25), -.95, 1.40, ((.1, .4), (1.45 + .10 * math.sin(s * 13), .05)), tilt=(.15, 0), head=(0, .10 * math.sin(s * 9)))
    cap((.5 - .4 * u, -9.2, 2.9), (0, 0, 1.70), 450)


@sh("x4b")
def _(u, s, d, at):                                              # 戸口から出ていく
    studio(RED, back=6)
    show(DOOR, True)
    DOOR.location = (.95, 1.2, 0)
    e = ease(s / (d * .85))
    w = math.sin(s * 10)
    SATY.put((-.55 + 1.5 * e, -.4 + 1.3 * e, .04 * abs(w)), PI * .80, 1.45 - .12 * e, ((.6 * w, .5), (-.6 * w, .5)), ((-.6 * w, .3), (.6 * w, .3)))
    MANA.put((-1.45, .5, 0), 1.2, 1.35, ((1.6, .3), (.2, .3)))
    cap((.4 - .4 * u, -9.2, 2.7), (-.10, 0, 1.55), 450)


@sh("x5a")
def _(u, s, d, at):                                              # だいだいの息と、青い息?
    studio(TEAL, back=6)
    face("haa" if s < d * .5 else "fuu", -.15)
    m = BR if s < d * .5 else RM
    for i in range(110):
        a = SP[i]
        t = (a[0] + s * (.7 if m is BR else 1.8)) % 1
        r = (.26 if m is BR else .05 + .20 * t) * math.sqrt(a[1])
        an = 6.28 * a[2]
        put(m[i], (MX - .05 + 2.7 * t, r * math.cos(an) * .8, MZ + r * math.sin(an)), .055)
    cap((.6 - .4 * u, -9.0, 2.7), (-.20, 0, 2.15), 450)


CAMT = reg(empty("camt"))
box((0, 0, 0), (.95, .55, .70), dark, .06).parent = CAMT
o = cyl((0, .38, 0), .22, .30, metal, 36, None, CAMT)
o.rotation_euler = (PI / 2, 0, 0)
SCRN = box((0, -.29, .02), (.74, .02, .50), flat("scrn", (1, .30, .05), .4, 0, 1.4), .0)
SCRN.parent = CAMT


@sh("x6a")
def _(u, s, d, at):                                              # カメラをのぞく
    studio(BLUE, back=6)
    hand(.15, 2.25)
    HAND.rotation_euler = (0, 0, 1.25)
    show(CAMT, True)
    CAMT.location, CAMT.rotation_euler = (-.35, -2.3, 1.45 + .03 * math.sin(s * 3)), (.12, 0, -.12)
    show(FRM, True)
    FRM.location, FRM.scale = (.15, -.75, 2.35), (.62, 1, .66)
    cap((-.7 + .5 * u, -8.8, 2.3), (.0, 0, 2.05), 440)


def thermo(s, mode):
    hand(.95, 2.05)
    e = ease((s - .15) / .6)
    if mode == "haa":
        lit(handm, 1.1 * e + .25, tuple(a + (b - a) * e for a, b in zip((.10, .18, .75), (1, .10, .02))))
    else:
        lit(handm, .28, (.10, .18, .75))
    show(FRM, True)
    FRM.location, FRM.scale = (.85, -.8, 2.05), (.62, 1, .80)
    face(mode, -.35)


@sh("x6b")
def _(u, s, d, at):                                              # ハー: 手が熱くなる
    studio((.03, .02, .10), back=6)
    thermo(s, "haa")
    haa(s + 3, x0=MX - .25, x1=.88)
    cap((.5 - .4 * u, -9.0, 2.6), (-.25, 0, 2.10), 440)


@sh("x6c")
def _(u, s, d, at):                                              # フー: 変わらない
    studio((.03, .02, .10), back=6)
    thermo(s, "fuu")
    fuu(s, x0=MX - .25, x1=.88)
    cap((.4 - .4 * u, -9.0, 2.6), (-.25, 0, 2.10), 440)


@sh("x7a")
def _(u, s, d, at):                                              # 羽根のない扇風機
    studio(GOLD, back=6)
    show(RING, True)
    RING.location, RING.rotation_euler = (0, 0, 0), (0, 0, -1.25 + .7 * ease(s / d))
    cap((.8 - .5 * u, -8.6, 2.8), (0, 0, 1.70), 440)


@sh("x7b")
def _(u, s, d, at):                                              # すきまの風(だいだい)が、青をつれていく
    studio(BLUE, back=6)
    show(RING, True)
    RING.location, RING.rotation_euler = (-.75, 0, 0), (0, 0, 0)
    for i in range(90):
        a = SP[i]
        t = (a[0] + s * 1.4) % 1
        an = 6.28 * a[2]
        r = .84 - .22 * t + .10 * (a[1] - .5) * t
        put(BR[i], (-.62 + 3.0 * t, r * math.cos(an), 2.35 + r * math.sin(an)), .040)
    for i in range(250):
        a = SP[200 + i]
        t = (a[0] + s * .9) % 1
        an = 6.28 * a[2]
        r = .74 * math.sqrt(a[1]) * (1 + .35 * abs(1 - 2 * min(.5, t)))
        put(RM[i], (-2.4 + 4.8 * t, r * math.cos(an), 2.35 + r * math.sin(an)), .046)
    cap((.6 - .4 * u, -9.4, 2.7), (0, 0, 2.05), 460)


@sh("x7c")
def _(u, s, d, at):                                              # 1 が 15 に
    studio(GOLD, back=6)
    c = at["15倍の"]
    for i, o in enumerate(CB15):
        t = 1 if i == 0 else ease((s - c + .35 - .04 * i) / .15)
        show(o, t > .02)
        o.location, o.scale, o.rotation_euler = (-1.12 + .56 * (i % 5), 0, 2.70 - .56 * (i // 5)), (t * 1.4,) * 3, (0, 0, .3)
    cap((.6 - .4 * u, -7.8, 3.0), (0, 0, 2.05), 430)


@sh("x8a")
def _(u, s, d, at):                                              # 遠い手には、ハーも冷える
    studio(TEAL, back=6)
    c = at["腕を"]
    e = ease((s - c + .1) / .6)
    X = .30 + 1.25 * e
    face("haa", -.70)
    for i in range(130):
        a = SP[i]
        t = (a[0] + s * .55) % 1
        r = (.28 + .30 * t * e) * math.sqrt(a[1])
        an = 6.28 * a[2]
        q = RM[i] if a[3] < e * t * 1.25 else BR[i]
        put(q, (MX - .60 + (X - .1 - MX + .60) * t, r * math.cos(an) * .8, MZ + r * math.sin(an)), .055)
    hand(X, 2.05, hot=1 - e)
    cap((.4 - .4 * u, -10.4, 2.8), (-.35, 0, 2.05), 470)


@sh("x8b")
def _(u, s, d, at):                                              # 粒が次々に青へ
    studio(TEAL, back=6)
    for i in range(240):
        a = SP[i]
        t = (a[0] + s * .35) % 1
        r = (.25 + 1.10 * t) * math.sqrt(a[1])
        an = 6.28 * a[2]
        q = (RM[i] if i < 240 else None) if a[3] < t * 1.15 or i >= 170 else BR[i]
        if i >= 170 and a[3] > t * 1.3:
            continue
        put(q, (-2.1 + 4.4 * t, r * math.cos(an) * .8, 2.1 + r * math.sin(an)), .065)
    cap((.5 - .4 * u, -8.6, 2.6), (0, 0, 2.1), 440)


def windy(s, off):
    studio(BLUE, back=8)
    show(TREE, True)
    TREE.rotation_euler = (0, .05 + .03 * math.sin(s * 5), 0)
    MANA.put((.45, 0, 0), .9, 1.65, ((.9, 1.9), (.9, 1.9)), spread=-.10, tilt=(.22 + .03 * math.sin(s * 9), 0), head=(.15, 0))
    for i in range(200):
        a = SP[i]
        t = (a[0] + s * (.9 + .4 * a[1])) % 1
        put(RM[i], (-3.4 + 6.8 * t, -.9 + 1.8 * a[2], .2 + 3.8 * a[3] + .10 * math.sin(t * 9 + i)), (.16, .028, .028))
    for i in range(80):
        a = SP[100 + i]
        t = max(0, off)
        put(BR[i], (.05 + .85 * a[0] + 2.6 * t * (.6 + a[1]), -.60 + .5 * a[2], .4 + 2.6 * a[3]), .055)


@sh("x9a")
def _(u, s, d, at):                                              # 風の強い日
    windy(s, 0)
    cap((.5 - .4 * u, -9.4, 2.6), (.05, 0, 1.75), 450)


@sh("x9b")
def _(u, s, d, at):                                              # 服がはがれる
    windy(s + 3, s - at["はがされて"] + .3)
    cap((.4 - .4 * u, -8.2, 2.5), (.30, 0, 1.85), 440)


@sh("x10a")
def _(u, s, d, at):                                              # 二人でおかゆ
    studio(TEAL, back=6)
    table(s)
    h = .12 * math.sin(s * 5)
    MANA.put((-1.15, .35, .25), .80, 1.40, ((.9, .9), (.9, .9)), head=(h, 0))
    SATY.put((1.15, .35, .25), -.80, 1.40, ((.9, .9), (.9 + 1.3 * ease((s - .6) / .4), .6)), head=(-h, 0))
    show(OKB2, True)
    OKB2.location = (.40, -.25, 1.03)
    cap((.5 - .4 * u, -9.0, 2.9), (0, 0, 1.70), 450)


OKB2 = reg(empty("okb2"))
for c in list(OKA.children):
    copy(c).parent = OKB2


BODY = reg(empty("body"))                                        # 体の中(肺)
b_ = lathe("bdy", [(.62, 0), (.80, .5), (.92, 1.2), (.86, 1.65), (.40, 1.92), (.30, 2.10)], alpha("bodyg", (.55, .75, .95), .22, .15, .1), 60)
b_.parent = BODY
for q in (-1, 1):
    ball(1, flat("lung", (.85, .22, .22), .6, 0, .25), 4, BODY, (q * .36, 0, 1.12), (.30, .26, .58))
tube("tra", [(0, 0, 2.2), (0, 0, 1.62)], .085, flat("trac", (.95, .70, .60), .5), 4).parent = BODY
for q in (-1, 1):
    tube("br", [(0, 0, 1.66), (q * .16, 0, 1.48), (q * .30, 0, 1.30)], .06, lipm, 4).parent = BODY


@sh("y2a")
def _(u, s, d, at):                                              # 肺で温まる
    studio(GOLD, back=6)
    show(BODY, True)
    BODY.location, BODY.rotation_euler = (0, 0, .55), (0, 0, .25 * math.sin(s))
    for i in range(110):
        a = SP[i]
        t = (a[0] + s * .45) % 1
        if t < .5:
            q = 1 if i % 2 else -1
            an, r = 6.28 * a[1], .24 * math.sqrt(a[2])
            p = (q * .36 + r * math.cos(an), -.20, 1.67 + 2.0 * r * math.sin(an))
        else:
            w = (t - .5) / .5
            p = (.10 * (a[1] - .5) * (1 + 3 * max(0, w - .6)), -.12, 2.1 + 2.1 * w)
        put(BR[i], p, .050)
    cap((.4 - .4 * u, -8.2, 2.7), (0, 0, 2.0), 430)


@sh("y4a")
def _(u, s, d, at):                                              # 輪の中を、手が通る
    studio(TEAL, back=6)
    show(RING, True)
    RING.location, RING.rotation_euler = (0, 0, 0), (0, 0, -1.25)
    hand(.30, 1.55 + .75 * ease(s / .6))
    HAND.scale = (.62, .62, .62)
    HAND.location = (.10, .8 - 1.7 * ease(s / .7), 2.15)
    HAND.rotation_euler = (0, 0, 1.25)
    cap((.6 - .4 * u, -8.4, 2.8), (0, 0, 1.75), 440)


ROTR = reg(empty("rotr"))
cyl((0, 0, 0), .10, .34, metal, 24, None, ROTR)
for i in range(9):
    a = 2 * PI * i / 9
    o = box((.20 * math.cos(a), .20 * math.sin(a), 0), (.22, .03, .28), fanb, 0)
    o.rotation_euler, o.parent = (.5, 0, a), ROTR
BASEG = reg(cyl((0, 0, .60), .37, 1.16, alpha("baseg", (.8, .9, 1), .25, .15, .08), 48))


@sh("y4b")
def _(u, s, d, at):                                              # 筒が透けて、中の羽根
    studio(TEAL, back=6)
    show(RING, True)
    RING.location, RING.rotation_euler = (0, 0, 0), (0, 0, -1.25)
    for c in RINGB:
        show(c, False)
    show(BASEG, True)
    show(ROTR, True)
    ROTR.location, ROTR.rotation_euler, ROTR.scale = (0, 0, .72), (0, 0, s * 22), (1.05, 1.05, 1.3)
    for i in range(60):
        a = SP[i]
        t = (a[0] + s * 1.1) % 1
        an = 6.28 * a[1]
        r = .75 * (1 - t) + .22 if t < .4 else .20
        put(RM[i], (r * math.cos(an), r * math.sin(an), .25 + 1.3 * max(0, t - .3)), .035)
    e = ease(s / d)
    cap((.5 - .4 * u, -7.4 + 1.4 * e, 2.3), (0, 0, 1.25 - .15 * e), 420)


RINGB = [c for c in RING.children if c.name.startswith("gr")] + [c for c in RING.children if abs(c.location.z - .60) < .01]


@sh("y1a")
def _(u, s, d, at):                                              # 手のひら
    studio(RED, back=6)
    hand(.05, 1.95)
    HAND.rotation_euler = (0, 0, 1.15 + .25 * math.sin(s * 1.5))
    e = ease(s / d)
    cap((.4 - .3 * u, -8.8 + 1.4 * e, 2.5), (.05, 0, 2.0), 430)


def ramen(s, dx, orange):
    show(TBL, True)
    TBL.location = (.6, 0, .40)
    show(RAM, True)
    RAM.location = (1.0, 0, .40)
    face("fuu", dx, .15)
    x0, x1 = MX + .10 + dx, 1.0
    for i in range(170):
        a = SP[i]
        t = (a[0] + s * 1.3) % 1
        x, z = x0 + (x1 - x0) * t, MZ + .15 - 1.0 * t ** 1.3
        r, an = (.05 + .42 * t) * math.sqrt(a[1]), 6.28 * a[2]
        put(BR[i] if i < orange else RM[i], (x + .3 * r * math.sin(an), r * math.cos(an) * .9, z + .75 * r * math.sin(an)), .048)


@sh("y3a")
def _(u, s, d, at):                                              # 近すぎる
    studio(GOLD, back=6)
    ramen(s, -.50 + 1.05 * ease(s / .8), int(60 + 100 * ease(s / .8)))
    steam(s + 2, 1.35, 1.35, .7, 1.7, 14, .5)
    cap((.6 - .4 * u, -9.2, 3.5), (-.05, 0, 1.75), 450)


@sh("y3b")
def _(u, s, d, at):                                              # 湯気はそのまま。ばつ
    studio(GOLD, back=6)
    ramen(s + 2, .55, 160)
    steam(s + 5, 1.35, 1.35, .8, 2.0, 22, .6)
    t = ease((s - at["さめにくく"] + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (.55, -1.3, 1.85), (.62 + .5 * (1 - t),) * 3
    cap((.4 - .4 * u, -9.0, 3.5), (.10, 0, 1.75), 450)
