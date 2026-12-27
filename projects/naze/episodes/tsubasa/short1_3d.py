"""飛行機の翼の場面。飛行機は -x へ進む。翼の切り口は x-z の面で、前のふちが -x。形はどの機種でもない想像図。"""
kit()
SP = RNG.random((500, 6))
bodyw, bodyb, winm, alum = flat("bodyw", (.88, .90, .92), .22), flat("bodyb", (.02, .16, .48), .25), flat("winm", (.03, .04, .06), .1), flat("alum", (.62, .65, .68), .28, .85)
skin_, ribm, dark = flat("skin_", (.74, .77, .80), .3, .5), flat("ribm", (.38, .41, .45), .5, .5), flat("dark", (.05, .055, .06), .6)
icem, icew = flat("icem", (.80, .90, 1), .25, 0, .18), alpha("icew", (.80, .92, 1), .55, .25, .1)
drop, cryst = flat("drop", (.03, .35, .80), .06, 0, .3), flat("cryst", (.88, .95, 1), .3, 0, .5)
hotm, warmm = glowm("hotm", (1, .28, .04), 2.5), glowm("warmm", (.74, .77, .80), 0, .3)
airm, hotair = alpha("airm", (.75, .93, 1), .70, .9), alpha("hotair", (1, .42, .10), .85, 1.6)
cloudm, skyh, skyl = flat("cloudm", (.90, .93, .97), 1, 0, .35), flat("skyh", (.03, .10, .34), 1, 0, .55), flat("skyl", (.36, .58, .88), 1, 0, .6)
grassm, housem, roofm, sunm = flat("grassm", (.18, .40, .10), .95), flat("housem", (.80, .74, .62), .8), flat("roofm", (.45, .12, .07), .8), flat("sunm", (1, .72, .20), 1, 0, 5)
redl, tubeg = flat("redm", (1, .07, .03), .3, 0, .9), alpha("tubeg", (.85, .95, 1), .22, .25, .05)
wirem = glowm("wirem", (1, .35, .05), 0)

# ---- 旅客機(頭は -x) ----
PLANE = reg(empty("plane"))
tube("pf", [(-2.6, 0, 0), (2.2, 0, 0), (3.3, 0, .22)], .42, bodyw, 8).parent = PLANE
ball(1, bodyw, 5, PLANE, (-2.6, 0, 0), (.75, .42, .42))
ball(1, bodyw, 4, PLANE, (3.25, 0, .22), (.6, .30, .28))
for q in (-1, 1):
    v = [(-.6, q * .3, -.12), (.7, q * .3, -.12), (1.7, q * 3.3, .20), (1.2, q * 3.3, .20), (-.6, q * .3, -.22), (.7, q * .3, -.22), (1.7, q * 3.3, .15), (1.2, q * 3.3, .15)]
    mesh("wg", v, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 3, 7, 4), (1, 5, 6, 2), (2, 6, 7, 3)], alum, False).parent = PLANE
    tube("le", [(-.60, q * .3, -.17), (1.2, q * 3.3, .175)], .055, warmm, 3).parent = PLANE
    v = [(2.9, q * .15, .35), (3.5, q * .15, .35), (3.9, q * 1.2, .45), (3.6, q * 1.2, .45)]
    mesh("tw", v, [(0, 1, 2, 3)], alum, False).parent = PLANE
    c = cyl((.05, q * 1.35, -.32), .22, .85, bodyb, 28, None, PLANE)
    c.rotation_euler = (0, PI / 2, 0)
    r = lathe("rim", [(.16, 0), (.22, -.03), (.24, .03), (.22, .08), (.16, .06)], warmm, 32)
    r.parent, r.location, r.rotation_euler = PLANE, (-.40, q * 1.35, -.32), (0, PI / 2, 0)
mesh("fn", [(2.7, 0, .5), (3.6, 0, .5), (3.95, 0, 1.7), (3.55, 0, 1.7)], [(0, 1, 2, 3)], bodyb, False).parent = PLANE
for i in range(13):
    box((-2.0 + .33 * i, -.415, .10), (.13, .03, .15), winm, 0).parent = PLANE
box((-2.95, -.0, .20), (.16, .46, .16), winm, .03).parent = PLANE
CLOUD = pool(46, cloudm, 3, False)
SKYH = reg(mesh("skyh", [(-300, 60, -120), (300, 60, -120), (300, 60, 220), (-300, 60, 220)], [(0, 1, 2, 3)], skyh, False))
SKYL = reg(mesh("skyl", [(-300, 60, -120), (300, 60, -120), (300, 60, 220), (-300, 60, 220)], [(0, 1, 2, 3)], skyl, False))


def sky(s, v=6.0, n=24, low=False, z0=-2.0, dz=8.0, near=5.0, big=1.0):
    show(SKYL if low else SKYH, True)
    for i in range(n):
        a = SP[i]
        x = ((a[0] * 26 + s * v * (.8 + .5 * a[1])) % 26) - 13
        put(CLOUD[i], (x, near + 8 * a[2], z0 + dz * a[3]), tuple(big * c for c in (1.4 + 1.2 * a[4], .8, .5 + .35 * a[5])))


# ---- 翼の切り口 ----
def foil(n=60, c=5.2, t=.17):
    """(x, z) の輪郭。前のふちが x=0。上の面をうしろから前へ、下の面を前からうしろへ。"""
    U, L = [], []
    for i in range(n + 1):
        x = .5 * (1 - math.cos(PI * i / n))
        y = 5 * t * (.2969 * math.sqrt(x) - .1260 * x - .3516 * x * x + .2843 * x ** 3 - .1036 * x ** 4)
        m = .10 * x * (1 - x) * 1.4
        U.append((c * x, c * (m + y)))
        L.append((c * x, c * (m - y)))
    return U[::-1] + L[1:]


FO = foil()
NF = len(FO)


def shell_(pts, y0, y1, m, name="fo", close=False):
    n = len(pts)
    v = [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts]
    f = [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)]
    if close:
        f += [tuple(range(n - 1, -1, -1))]
    o = mesh(name, v, f, m, True)
    return o


def shrink(k):
    """輪郭を内がわへ k だけ。"""
    P = []
    for i in range(NF):
        a, b = np.array(FO[max(0, i - 1)]), np.array(FO[min(NF - 1, i + 1)])
        d = (b - a) / max(1e-9, np.linalg.norm(b - a))
        P.append((FO[i][0] + d[1] * k * -1 * -1, FO[i][1] - d[0] * k * -1 * -1))
    return P


WS = reg(empty("ws"))                                            # 中身の見えない翼
shell_(FO, 0, 7, skin_).parent = WS
mesh("wc", [(x, 0, z) for x, z in FO], [tuple(range(NF - 1, -1, -1))], skin_, False).parent = WS
WC = reg(empty("wc"))                                            # 切り口。中が空
shell_(FO, 0, 7, skin_).parent = WC
_e = tube("we", [(x, 0, z) for x, z in FO], .055, alum, 3)
_e.parent = WC
for x in (.95, 2.6):                                             # 中の柱(前から 1 本目が、熱い空気の部屋の壁)
    zs = [z for px, z in FO if abs(px - x) < .16]
    box((x, 3.5, (max(zs) + min(zs)) / 2), (.09, 7, max(zs) - min(zs)), ribm, 0).parent = WC
o = mesh("wb", [(x, 6.9, z) for x, z in FO], [tuple(range(NF - 1, -1, -1))], ribm, False)
o.parent = WC
HP = reg(empty("hp"))                                            # 熱い空気の管
o = lathe("hpt", [(.115, 0), (.15, 0), (.15, 6.8), (.115, 6.8)], alum, 32)
o.parent, o.rotation_euler, o.location = HP, (-PI / 2, 0, 0), (.42, -.02, .06)
o = cyl((.42, 3.0, .06), .112, 6.0, hotm, 24, None, HP)
o.rotation_euler = (PI / 2, 0, 0)
_led = [(x, z) for x, z in FO if x < .95]
LEW = reg(tube("lew", [(x, -.005, z) for x, z in _led], .075, warmm, 3))
LEW2 = reg(shell_([(x - .012 if x < .5 else x, z * 1.01) for x, z in _led], -.01, 7, warmm, "lew2"))
_near = [i for i, (x, z) in enumerate(FO) if x < .50]
ICE = []
for i in range(64):
    x, z = FO[_near[int(SP[i, 0] * (len(_near) - 1))]]
    o = reg(ball(1, icem, 2))
    ICE.append((o, x, z, SP[i, 1] * 3.2, .10 + .13 * SP[i, 2]))
AIRP = pool(200, airm, 2, False)
HOTP = pool(120, hotair, 2, False)
DRP = pool(170, drop, 3, False)
CRY = [reg(empty("cry")) for _ in range(60)]
_c0 = prisms("cr0", [((-1, 0, 0), (1, 0, 0), .10), ((-.5, 0, -.87), (.5, 0, .87), .10), ((-.5, 0, .87), (.5, 0, -.87), .10)], cryst)
for i, e in enumerate(CRY):
    (_c0 if i == 0 else copy(_c0)).parent = e


def ice(g, y0=0.0, off=(0, 0, 0), k=1.0):
    """g=ついた氷の量(0〜1)。"""
    for o, x, z, y, r in ICE:
        t = ease(g * 1.6 - .6 * (y / 3.2))
        put(o, (off[0] + k * (x - .05), off[1] + k * (y0 + y), off[2] + k * z), k * r * t)


def zsurf(x, up):
    L = FO[:NF // 2 + 1] if up else FO[NF // 2:]
    xs, zs = [p[0] for p in L], [p[1] for p in L]
    if up:
        xs, zs = xs[::-1], zs[::-1]
    return float(np.interp(x, xs, zs))


def wind(s, off, k, n=150, rough=0.0, sp=.55):
    """翼のまわりの空気。rough=乱れ。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * sp * (.9 + .3 * a[1])) % 1
        x = -2.6 + 9.6 * t
        up = a[2] < .6
        h = (.14 + 1.1 * a[3]) * (1 if up else -1)
        if 0 <= x <= 5.2:
            z = zsurf(x, up) + h
        elif x < 0:
            z = h * (1 + .15 * x) + .0
        else:
            z = zsurf(5.2, up) + h * (1 - .08 * (x - 5.2))
        if rough and up and x > .2:
            w = rough * min(1, (x - .2) / 1.4)
            z += w * (.30 + .55 * a[4]) * (1 + math.sin(s * 9 + i * 1.7 + x * 3)) * .8
        put(AIRP[i], (off[0] + k * x, off[1] - .12 + .3 * a[5], off[2] + k * z), (k * .17, k * .028, k * .028))


# ---- 温度計・高さのはしご ----
THER = reg(empty("ther"))
cyl((0, 0, 1.75), .16, 3.3, tubeg, 32, None, THER)
ball(.30, redl, 4, THER)
for i in range(14):
    box((.26, 0, .4 + .2 * i), (.14, .03, .03), white, 0).parent = THER
MERC = reg(cyl((0, 0, 0), .085, 1, redl, 24))


def thermo(f, p, k=1.0):
    """f=0〜1 の高さ。"""
    show(THER, True)
    show(MERC, True)
    THER.location, THER.scale = p, (k, k, k)
    h = .35 + 2.7 * f
    MERC.location, MERC.scale = (p[0], p[1], p[2] + k * h / 2), (k, k, k * h)


TOWNB = reg(empty("town"))
box((0, 8, -.2), (120, 40, .4), grassm, 0).parent = TOWNB
for i in range(9):
    x = -7 + 1.9 * i
    y = 2 + 4 * SP[i, 0]
    box((x, y, .55), (1.2, 1.1, 1.1), housem, .02).parent = TOWNB
    mesh("rf", [(x - .75, y - .7, 1.1), (x + .75, y - .7, 1.1), (x + .75, y + .7, 1.1), (x - .75, y + .7, 1.1), (x - .75, y, 1.75), (x + .75, y, 1.75)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], roofm, False).parent = TOWNB
SUNB = reg(ball(1.5, sunm, 4))
FOLK = [Man(flat(f"fk{i % 5}", ((.45, .10, .08), (.08, .22, .45), (.12, .30, .16), (.50, .34, .10), (.30, .14, .36))[i % 5], .8), flat(f"fh{i % 3}", ((.06, .05, .04), (.12, .08, .05), (.05, .06, .09))[i % 3], .7), False) for i in range(10)]
TRAY = reg(box((0, 0, 0), (4.9, 1.9, .16), alum, .03))

# ---- エンジン(たてに切った形)。前が -x ----
ENG = reg(empty("eng"))
o = lathe("nac", [(1.42, -1.75), (1.52, -1.98), (1.64, -1.75), (1.68, -.6), (1.45, .9), (1.30, .9), (1.40, -.6), (1.42, -1.75)], bodyw, 72, 0, PI)
o.parent, o.rotation_euler = ENG, (0, PI / 2, 0)
NACR = tube("nacr", [(-1.90, 1.52 * math.cos(a) * 0 + 1.53 * math.sin(a), 1.53 * math.cos(a)) for a in np.linspace(0, PI, 40)], .10, warmm, 4)
NACR.parent = ENG
core = lathe("core", [(.70, -.95), (.78, -.90), (.72, .3), (.62, 1.3), (.50, 2.1), (.44, 2.1), (.55, 1.3), (.64, .3), (.70, -.90)], alum, 56, 0, PI)
core.parent, core.rotation_euler = ENG, (0, PI / 2, 0)
ROT = empty("rot", ENG)
cyl((.5, 0, 0), .13, 4.2, dark, 24, None, ROT).rotation_euler = (0, PI / 2, 0)
b = ball(1, dark, 4, ROT, (-1.35, 0, 0), (.55, .34, .34))
for k in range(16):                                              # 前の大きい羽根
    a = 2 * PI * k / 16
    v = [(-1.22, .26 * math.cos(a), .26 * math.sin(a)), (-1.05, .26 * math.cos(a + .10), .26 * math.sin(a + .10)), (-1.00, 1.36 * math.cos(a + .20), 1.36 * math.sin(a + .20)), (-1.28, 1.36 * math.cos(a), 1.36 * math.sin(a))]
    mesh("fb", v, [(0, 1, 2, 3)], alum, False).parent = ROT
for j in range(6):                                               # 圧縮機。奥ほど小さい
    x, r = -.70 + .30 * j, .64 - .045 * j
    for k in range(18):
        a = 2 * PI * k / 18 + j * .1
        v = [(x, .16 * math.cos(a), .16 * math.sin(a)), (x + .09, .16 * math.cos(a + .1), .16 * math.sin(a + .1)), (x + .09, r * math.cos(a + .1), r * math.sin(a + .1)), (x, r * math.cos(a), r * math.sin(a))]
        mesh("cb", v, [(0, 1, 2, 3)], ribm, False).parent = ROT
BLEED = reg(empty("bleed"))                                      # 抜き出す管
_bl = [(.95, .1, .55), (.95, .1, 1.1), (.95, .1, 2.3), (.80, .1, 2.65), (.3, .1, 2.85), (-1.2, .1, 2.95)]
o = tube("bl", _bl, .13, alpha("blp", (1, .85, .7), .25, .2, .1), 5)
o.data.use_fill_caps = False
o.parent = BLEED


def along(P, t):
    V = [Vector(p) for p in P]
    L = [(b - a).length for a, b in zip(V, V[1:])]
    d = max(0, min(1, t)) * sum(L)
    for a, b_, l in zip(V, V[1:], L):
        if d <= l:
            return a.lerp(b_, d / l)
        d -= l
    return V[-1]


def engine(s, off=(0, 0, 0), k=1.0, bleed=False, air=True):
    show(ENG, True)
    ENG.location, ENG.scale = off, (k, k, k)
    ROT.rotation_euler = (s * 14, 0, 0)
    if air:
        for i in range(120):                                     # 吸いこまれて、奥で熱くなる
            a = SP[i]
            t = (a[0] + s * .7) % 1
            x = -3.6 + 5.9 * t
            r = (1.25 * (1 - ease((x + 1.6) / 1.2)) + .52 * ease((x + 1.6) / 1.2)) if x > -1.6 else 1.25 + .1 * (-1.6 - x)
            r = r * math.sqrt(a[1]) + .12
            an = PI * a[2]
            p = (off[0] + k * x, off[1] + k * .55 * r * math.sin(an) - .05, off[2] + k * r * math.cos(an))
            hot = x > .55 - .5 * a[3]
            put(AIRP[i], p, (.09, .032, .032) if not hot else 0)
            put(HOTP[i], p, (.10, .05, .05) if hot and x < 1.9 else 0)
    if bleed:
        show(BLEED, True)
        BLEED.location, BLEED.scale = off, (k, k, k)
        for i in range(40):
            t = (SP[i, 0] + s * .9) % 1
            p = along(_bl, t)
            put(HOTB[i], tuple(Vector(off) + k * (p + Vector((0, -.02, .10 * (SP[i, 1] - .5))))), .055)


HOTB = pool(60, hotair, 2, False)
PIST = reg(empty("pist"))                                        # おし縮める筒
lathe("ps", [(1.05, 0), (1.12, 0), (1.12, 3.4), (1.05, 3.4)], alpha("cylg", (.85, .95, 1), .16, .15, .05), 56).parent = PIST
cyl((0, 0, -.05), 1.12, .12, alum, 56, None, PIST)
PSTN = empty("pstn", PIST)
cyl((0, 0, .15), 1.03, .30, alum, 56, None, PSTN)
cyl((0, 0, 1.6), .16, 2.7, dark, 24, None, PSTN)
# ---- 操縦室の窓 ----
CKP = reg(empty("ckp"))
mesh("cn", *grid(40, 24, lambda i, j: (-2.6 + 5.2 * i / 39, 1.8 * ((-1 + 2 * i / 39) ** 2) + .2, .2 + 3.6 * j / 23)), bodyw).parent = CKP
CKG = []
for q in (-1, 0, 1):
    p = [(q * 1.45 + x, 1.8 * ((q * 1.45 + x) / 2.6) ** 2 - .02, z) for x, z in ((-.62, 1.5), (.62, 1.5), (.56, 2.75), (-.56, 2.75))]
    m = mesh("cg", p, [(0, 1, 2, 3)], winm, False)
    m.parent = CKP
    CKG.append(p)
CKW = []
for p in CKG:
    for j in range(7):
        t = (j + .5) / 7
        a, b_ = Vector(p[0]).lerp(Vector(p[3]), t), Vector(p[1]).lerp(Vector(p[2]), t)
        w = tube("cw", [(a.x + .05, a.y - .05, a.z), (b_.x - .05, b_.y - .05, b_.z)], .018, wirem, 2)
        w.parent = CKP
CKI = [reg(ball(1, icew, 3)) for _ in range(30)]


def before(k, s):
    lit(warmm, 0, (.74, .77, .80))
    lit(wirem, 0, (.20, .10, .06))
    lit(hotm, 2.5, (1, .28, .04))
    WS.scale = WC.scale = HP.scale = LEW.scale = LEW2.scale = (1, 1, 1)
    PLANE.scale = (1, 1, 1)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def plane(s, p=(0, 0, 3.0), k=1.0, yaw=0.0):
    show(PLANE, True)
    PLANE.location, PLANE.rotation_euler, PLANE.scale = (p[0], p[1], p[2] + .05 * math.sin(s * 3)), (.05 * math.sin(s * 2), -.03, yaw), (k, k, k)


WO = (-2.5, 0, 1.75)                                             # 大写しの翼の置き場所


def wing(cut=False, off=WO, warm=0.0):
    e = WC if cut else WS
    show(e, True)
    e.location = off
    if cut:
        show(HP, True)
        HP.location = off
        show(LEW, True)
        LEW.location = off
    if warm > .02 or cut:
        show(LEW2, True)
        LEW2.location = off
        lit(warmm, 1.8 * warm, tuple(a + (b_ - a) * min(1, warm * 1.5) for a, b_ in zip((.74, .77, .80), (1, .22, .03))))


def drops(s, n=150, sp=1.0, off=WO, stick=True):
    """流れてくる、凍らない水のつぶ。翼に当たると消える(氷になる)。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * sp * (.8 + .4 * a[1])) % 1
        x = -2.4 + 7.6 * t
        z = -1.2 + 2.6 * a[2]
        hit = stick and x > 0 and zsurf(min(5.1, x), False) - .06 < z < zsurf(min(5.1, x), True) + .06
        p = zsurf(0, True)
        blocked = stick and abs(z - p) < .42 and x > .02
        put(DRP[i], (off[0] + x, off[1] - .20 - 1.2 * a[3], off[2] + z), .05 + .03 * a[4] if not (hit or blocked) else 0)


# ================ 場面 ================
@sh("v1a")
def _(u, s, d, at):                                              # 高い空。温度計がぐんと下がる
    sky(s, 7)
    plane(s, (.3, 0, 3.2))
    thermo(.75 - .72 * ease((s - .5) / 1.0), (-1.75, -3.5, 1.2), .72)
    cap((-1.6 + 1.0 * u, -11.0, 3.4), (.0, 0, 2.6), 760)


@sh("v1b")
def _(u, s, d, at):                                              # 翼へ寄る。つるりとしている
    sky(s + 3, 7, 16)
    wing(off=(-1.6, 0, 1.7))
    cap((-4.2 + .8 * u, -7.4, 4.4), (-.2, 1.0, 1.8), 620)


@sh("v2a")
def _(u, s, d, at):
    sky(s + 5, 7)
    plane(s, (0, 0, 3.0), 1.0, .15)
    cap((1.2 - .8 * u, -10.5, 5.2), (0, 0, 2.9), 760)


@sh("v2b")
def _(u, s, d, at):                                              # 氷にばつ
    studio(BLUE, back=6)
    show(ICEB, True)
    ICEB.location, ICEB.rotation_euler = (0, 0, 1.9), (.4, .3, s * .8)
    t = ease((s - at["つかないのです"] + .15) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -1.8 - 2 * (1 - t), 1.95), (.95 + .8 * (1 - t),) * 3
    cap((.7 - .4 * u, -8.0, 2.6), (0, 0, 1.95), 420)


ICEB = reg(box((0, 0, 0), (1.7, 1.7, 1.7), icem, .14))
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.9, .16, .32), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS


@sh("v3a")
def _(u, s, d, at):                                              # 温度計が、下のほうで止まる
    studio((.02, .06, .20), back=6)
    thermo(.10 + .25 * (1 - ease(s / .8)), (0, 0, .5), 1.15)
    for i in range(40):
        a = SP[i]
        z = ((a[0] - s * .10) % 1) * 6
        crys(i, (-3 + 6 * a[1], .4 + 2 * a[2], z), .10 + .10 * a[3], s)
    cap((.7 - .4 * u, -8.8, 2.8), (0, 0, 2.3), 420)


def crys(i, p, r, s):
    e = CRY[i]
    show(e, r > .005)
    e.location, e.scale, e.rotation_euler = p, (r, r, r), (s * (1 + SP[i, 4]), s * .7 + i, i)


@sh("v3b")
def _(u, s, d, at):                                              # 雲は、ぜんぶ氷のつぶ
    studio((.02, .06, .20), back=6)
    e = ease(s / d)
    for i in range(60):
        a = SP[i]
        crys(i, (-2.6 + 5.2 * a[0], -2.0 + 4.0 * a[1], .2 + 4.2 * a[2]), .16 + .20 * a[3], s * .8)
    cap((.6 - .4 * u, -9.4 + 1.8 * e, 2.6), (0, 0, 2.2), 430)


@sh("v3c")
def _(u, s, d, at):                                              # 翼に当たって、はね返る
    studio((.02, .06, .20), back=6)
    wing()
    for i in range(46):
        a = SP[i]
        t = (a[0] + s * .9) % 1
        z0 = .05 + .36 * (a[1] - .5) * 2
        if t < .4:
            p = (WO[0] - 2.4 + 2.35 * t / .4, -.6 - .8 * a[2], WO[2] + z0)
        else:
            v = (t - .4) / .6
            q = 1 if a[3] > .4 else -1
            p = (WO[0] - .05 - 1.0 * v + 3.4 * v * v, -.6 - .8 * a[2] - .8 * v, WO[2] + z0 + q * (2.6 * v - 1.0 * v * v))
        crys(i, p, .11 + .06 * a[4], s * 3)
    cap((-1.8 + .5 * u, -8.6, 3.2), (-.9, 0, 2.0), 440)


@sh("v4a")
def _(u, s, d, at):                                              # 下の雲へおりていく
    e = ease(s / d)
    show(SKYL, True)
    for i in range(46):
        a = SP[i]
        x = ((a[0] * 26 + s * 5) % 26) - 13
        put(CLOUD[i], (x, 1.5 + 7 * a[2], -4.6 + 3.4 * a[3]), (1.8 + 1.2 * a[4], 1.0, .7 + .4 * a[5]))
    plane(s, (0, 0, 4.2 - 2.2 * e), .9)
    arrow((2.3, -1, 4.6), (2.3, -1, 4.6 - 1.8 * e), .11, red) if e > .1 else None
    cap((-1.0 + .5 * u, -12.0, 3.0), (0, 0, 2.0), 760)


@sh("v4b")
def _(u, s, d, at):                                              # 雲の中
    show(SKYL, True)
    for i in range(46):
        a = SP[i]
        x = ((a[0] * 22 + s * 6) % 22) - 11
        y = 1.0 + 6 * a[2] if i > 9 else -3.0 - 1.5 * a[2]
        put(CLOUD[i], (x, y, -.5 + 6.5 * a[3] if i > 9 else .2 + 1.0 * a[3]), (1.8 + 1.2 * a[4], .8, .7 + .4 * a[5]))
    plane(s, (0, 0, 2.9), .95)
    thermo(.42 + .05 * math.sin(s * 3), (-1.7, -5.2, 1.4), .62)
    cap((-1.2 + .6 * u, -11.0, 3.4), (-.1, 0, 2.7), 760)


@sh("v5a")
def _(u, s, d, at):                                              # 水のつぶがただよう
    studio(TEAL, back=6)
    for i in range(60):
        a = SP[i]
        put(DRP[i], (-2.6 + 5.2 * a[0] + .12 * math.sin(s * 1.5 + i), -1.8 + 3.8 * a[1], .3 + 4.0 * a[2] + .10 * math.sin(s * 2 + 2 * i)), .10 + .14 * a[3])
    cap((.6 - .4 * u, -8.8, 2.8), (0, 0, 2.2), 420)


@sh("v5b")
def _(u, s, d, at):                                              # 大きな 1 つぶと、下がる温度計
    studio(TEAL, back=6)
    put(DRP[0], (-.75, 0, 2.0 + .05 * math.sin(s * 3)), (1.02 + .03 * math.sin(s * 6), 1.0, 1.02 - .03 * math.sin(s * 6)))
    thermo(.55 - .30 * ease(s / .9), (1.5, 0, .55), .95)
    cap((.7 - .4 * u, -8.8, 2.8), (.1, 0, 2.0), 430)


@sh("v6a")
def _(u, s, d, at):                                              # つぶが小さくなっていく
    studio(BLUE, back=6)
    e = ease(s / (d * .8))
    put(DRP[0], (0, 0, 2.0), 1.05 * (1 - e) + .22 * e)
    g = ease((s - d * .6) / .4)
    if g > .05:
        for q in (-1, 1):
            arrow((q * 1.6, -.2, 2.0), (q * (1.6 - 1.15 * g), -.2, 2.0), .08, yel)
    cap((.6 - .4 * u, -8.2, 2.6), (0, 0, 2.0), 420)


@sh("v6b")
def _(u, s, d, at):                                              # 中に、ごみが無い。左はごみ入りで凍る
    studio(BLUE, back=6)
    e = ease((s - .5) / .5)
    put(DRP[0], (-1.05, 0, 2.2), .85 if e < .5 else 0)
    if e >= .5:
        put(ICE[0][0], (-1.05, 0, 2.2), .88)
        crys(0, (-1.05, -.95, 2.2), .55, .2)
    put(LUMPD[0], (-1.05, -.80, 2.2), .12 if e < .5 else 0)
    put(DRP[1], (1.05, 0, 2.2 + .04 * math.sin(s * 5)), .85)
    cap((.6 - .4 * u, -8.8, 2.8), (0, 0, 2.15), 430)


LUMPD = pool(2, flat("dust", (.16, .09, .04), .9), 2)


@sh("v7a")
def _(u, s, d, at):                                              # 水のつぶが、翼へ
    studio(RED, back=6)
    wing()
    drops(s, 150, .9)
    cap((-2.0 + .5 * u, -8.6, 3.4), (-.8, 0, 1.95), 440)


@sh("v7b")
def _(u, s, d, at):                                              # びっしり氷に
    studio(RED, back=6)
    wing()
    drops(s + 1.5, 150, 1.2)
    ice(ease((s - at["いっきに"] + .25) / .6), 0, WO)
    e = ease(s / d)
    cap((-2.6 + .4 * u, -7.4 + 1.2 * e, 3.2), (-1.6, 0, 1.9), 410)


@sh("v8a")
def _(u, s, d, at):                                              # きれいな流れが、乱れる
    studio(TEAL, back=6)
    wing()
    c = at["乱れます"]
    ice(ease(s / .4), 0, WO)
    wind(s, WO, 1, 170, ease((s - c + .5) / .5))
    cap((-.4 + .3 * u, -10.6, 3.4), (.1, 0, 2.0), 490)


@sh("v8b")
def _(u, s, d, at):                                              # 10 人が 7 人に
    studio(GOLD, back=8)
    c = at["7人分と"]
    show(TRAY, True)
    z = 1.55 + .05 * math.sin(s * 5)
    TRAY.location = (0, 0, z - .08)
    for i, m in enumerate(FOLK):
        x, y = (i % 5 - 2) * .92, -.42 + .84 * (i // 5)
        if i in (4, 8, 9):
            t = max(0, s - c - .1 * (i % 3))
            m.put((x + 1.5 * t, y, z + 1.2 * t - 5 * t * t), 0, .92, ((2.4 * min(1, t * 5), .3), (2.4 * min(1, t * 5), .3))) if z + 1.2 * t - 5 * t * t > -.6 else None
        else:
            m.put((x, y, z), 0, .92, ((.15, .3), (.15, .3)), head=(0, .15 * math.sin(s * 3 + i)))
    for x in (-1.5, 0, 1.5):
        arrow((x, -.2, .05), (x, -.2, 1.25), .10, yel)
    cap((.8 - .5 * u, -10.4, 3.4), (.1, 0, 1.75), 500)


@sh("v9a")
def _(u, s, d, at):                                              # 切り口が見える
    studio(BLUE, back=6)
    c = at["切って"]
    wing(s > c, WO, 0)
    e = ease(s / d)
    cap((-.6 - .8 * e, -10.0 + 1.6 * e, 3.2), (.0 - .7 * e, 0, 1.95), 470)


@sh("v10a")
def _(u, s, d, at):                                              # 前のふちの管
    studio(BLUE, back=6)
    wing(True, WO, 0)
    g = ease((s - at["管が"] + .15) / .3)
    if g > .05:
        arrow((WO[0] + .42, -.5, WO[2] + 1.9), (WO[0] + .42, -.5, WO[2] + 1.9 - 1.45 * g), .07, yel)
    e = ease(s / d)
    cap((-1.6 - .6 * e, -7.4 + 1.4 * e, 2.8), (-1.5, 0, 1.95), 410)


def jet(s, off=WO, k=1.0, n=110):
    """管から前のふちの内がわへ吹きつけ、ふちにそって流れる熱い空気。"""
    for i in range(n):
        a = SP[i]
        t = (a[0] + s * 1.3) % 1
        up = a[1] > .5
        if t < .35:
            u_ = t / .35
            an = PI + (a[2] - .5) * 1.3
            p = (.42 + (.15 + .22 * u_) * math.cos(an), .06 + (.15 + .22 * u_) * math.sin(an))
        else:
            u_ = (t - .35) / .65
            x = .06 + .84 * u_
            z = zsurf(x, up)
            p = (x + .04, z + (-.11 if up else .11))
        put(HOTP[i], (off[0] + k * p[0], off[1] - .06, off[2] + k * p[1]), k * (.035 + .025 * a[3]))


@sh("v10b")
def _(u, s, d, at):                                              # 熱い空気が吹きつけ、ふちが赤く温まる
    studio(TEAL, back=6)
    e = ease((s - .3) / .8)
    wing(True, WO, e)
    jet(s)
    ice(1 - ease((s - .6) / .9), .12, WO)
    k = ease(s / d)
    cap((-2.4, -5.8 + .7 * k, 2.7), (-1.65, 0, 1.85), 370)


@sh("v11a")
def _(u, s, d, at):
    studio(GOLD, back=6)
    wing(True, WO, 1)
    jet(s + 2)
    cap((-1.4 + .5 * u, -8.0, 3.0), (-.9, 0, 1.95), 430)


@sh("v11b")
def _(u, s, d, at):                                              # エンジンから、管が上へ
    studio(GOLD, back=6)
    engine(s, (.4, 0, 1.85), 1.0, True)
    cap((-.6 + .3 * u, -10.4, 3.4), (.1, 0, 2.5), 490)


def piston(s, e):
    show(PIST, True)
    PIST.location = (0, 0, .5)
    PSTN.location = (0, 0, 3.0 - 2.05 * e)
    top = 3.0 - 2.05 * e
    for i in range(110):
        a = SP[i]
        r, an = .92 * math.sqrt(a[0]), a[1] * 6.28
        z = .62 + (top - .12) * (.03 + .94 * ((a[2] + .05 * math.sin(s * (6 + 14 * e) + i)) % 1))
        hot = e > .35 + .5 * a[3]
        p = (r * math.cos(an) + .03 * math.sin(s * 20 + i) * e, r * math.sin(an), z)
        put(AIRP[i], p, .07 if not hot else 0)
        put(HOTP[i], p, .075 if hot else 0)


@sh("v12a")
def _(u, s, d, at):                                              # 筒の中の空気を、おし縮める
    studio(BLUE, back=6)
    c = at["ぎゅっと"]
    piston(s, .55 * ease((s - c) / .8))
    cap((.8 - .5 * u, -9.0, 3.2), (0, 0, 2.5), 440)


@sh("v12b")
def _(u, s, d, at):                                              # 赤く熱くなる
    studio(RED, back=6)
    piston(s, .55 + .45 * ease(s / .8))
    glow.location, glow.data.color, glow.data.energy = (0, -1.4, 1.1), (1, .4, .1), 90 * ease(s / 1.0)
    cap((.6 - .4 * u, -8.0, 2.6), (0, 0, 1.8), 410)


@sh("v13a")
def _(u, s, d, at):                                              # 入り口のふちが赤く
    studio(TEAL, back=6)
    e = ease((s - at["温めます"] + .7) / .6)
    lit(warmm, 1.8 * e, tuple(a + (b_ - a) * e for a, b_ in zip((.74, .77, .80), (1, .22, .03))))
    engine(s, (.5, 0, 2.1), 1.05)
    cap((-3.4 + .6 * u, -9.0, 3.2), (-.3, 0, 2.1), 470)


@sh("v13b")
def _(u, s, d, at):                                              # 氷が吸いこまれそうになる
    studio(RED, back=6)
    engine(s, (.5, 0, 2.1), 1.05, False, False)
    for i in range(9):
        a = SP[i]
        t = (a[0] + s * .8) % 1
        put(ICE[i][0], (-3.6 + 2.9 * t, -.6 * (1 - t) - .1, 2.1 + 1.3 * (a[1] - .5) * (1 - .4 * t)), .13 + .10 * a[2])
    cap((-2.6 + .5 * u, -9.4, 3.2), (-.4, 0, 2.1), 470)


@sh("v14a")
def _(u, s, d, at):                                              # 窓の電熱線がともり、くもりが消える
    studio(BLUE, back=6)
    show(CKP, True)
    CKP.location = (0, 0, 0)
    c = at["電気で"]
    e = ease((s - c + .1) / .4)
    lit(wirem, 5 * e, (1, .35, .05) if e > .05 else (.20, .10, .06))
    k = 1 - ease((s - c - .1) / .6)
    for i, o in enumerate(CKI):
        p = CKG[i % 3]
        a = SP[i]
        q = Vector(p[0]).lerp(Vector(p[1]), .1 + .8 * a[0]).lerp(Vector(p[3]).lerp(Vector(p[2]), .1 + .8 * a[0]), .08 + .84 * a[1])
        put(o, (q.x, q.y - .10, q.z), ((.22 + .14 * a[2]) * k, .05 * k, (.22 + .14 * a[2]) * k) if k > .03 else 0)
    cap((.7 - .4 * u, -8.4, 2.8), (0, 0, 2.0), 430)


@sh("v15a")
def _(u, s, d, at):                                              # 夏の町
    show(SKYL, True)
    show(TOWNB, True)
    show(SUNB, True)
    SUNB.location = (3.4, 14, 9.0)
    cap((-1.0 + .6 * u, -12.0, 3.4), (0, 2, 2.6), 800)


@sh("v15b")
def _(u, s, d, at):                                              # 地上から、すうっと上へ
    show(SKYL, True)
    show(TOWNB, True)
    show(SUNB, True)
    SUNB.location = (3.4, 14, 9.0)
    thermo(.95, (-1.5, -4.0, .6), .72)
    e = ease((s - d * .55) / (d * .6))
    cap((-.6, -12.0, 3.0 + 3.0 * e), (0, 2, 2.2 + 3.0 * e), 800)


@sh("v15c")
def _(u, s, d, at):                                              # 5km 上。0 度
    sky(s, 4, 24, True, -1, 6)
    thermo(.95 - .45 * ease(s / .6), (0, -3.4, 1.4), .80)
    cap((-.4 + .3 * u, -11.0, 3.2), (0, 0, 2.7), 760)


@sh("v16a")
def _(u, s, d, at):
    show(SKYL, True)
    for i in range(46):
        a = SP[i]
        x = ((a[0] * 22 + s * 6) % 22) - 11
        put(CLOUD[i], (x, 1.5 + 6 * a[2], -.5 + 6.5 * a[3]), (1.8 + 1.2 * a[4], .8, .7 + .4 * a[5]))
    e = ease(s / (d * .8))
    lit(warmm, 2.2 * e, tuple(a + (b_ - a) * e for a, b_ in zip((.74, .77, .80), (1, .22, .03))))
    plane(s, (0, 0, 2.9), 1.0, .25)
    cap((-3.0 + .8 * u, -10.0, 5.6), (0, 0, 2.8), 760)


@sh("v16b")
def _(u, s, d, at):                                              # エンジンの熱い空気
    studio(GOLD, back=6)
    lit(warmm, 1.8, (1, .22, .03))
    engine(s + 2, (.4, 0, 1.85), 1.0, True)
    cap((-1.0 + .4 * u, -10.0, 3.4), (.1, 0, 2.45), 480)


@sh("v17a")
def _(u, s, d, at):                                              # 雲へ入っていく
    show(SKYL, True)
    for i in range(46):
        a = SP[i]
        x = -9 + 14 * a[0] + s * 1.6
        put(CLOUD[i], (x - 2.5, 1.2 + 5 * a[2] if i > 7 else -2.2 - a[2], .5 + 4.5 * a[3] if i > 7 else 1.4 + .8 * a[3]), (1.6 + 1.2 * a[4], .8, .8 + .4 * a[5]))
    plane(s, (1.2 - 1.2 * s, 0, 2.9), .95)
    cap((1.4 - .6 * u, -11.5, 3.6), (0, 0, 2.7), 760)


@sh("v17b")
def _(u, s, d, at):                                              # 窓ごしの翼。前のふちが温まっている
    show(SKYL, True)
    for i in range(30):
        a = SP[i]
        x = ((a[0] * 22 + s * 6) % 22) - 11
        put(CLOUD[i], (x, 9 + 8 * a[2], -3.0 + 9 * a[3]), (2.2 + 1.4 * a[4], .9, .8 + .4 * a[5]))
    wing(False, (-1.9, 0, 1.6), ease(s / .8))
    cap((-3.2 + .6 * u, -6.6, 5.0), (-.6, 1.6, 1.7), 620)
