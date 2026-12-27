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
    HAND.rotation_euler = COAT.rotation_euler = (0, 0, .35 if k >= 13 else 0)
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
