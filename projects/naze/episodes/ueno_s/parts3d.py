"""上野駅のショート 2 本で使う立体(short1_3d.py と short2_3d.py が頭で読む)。形と大きさの比は想像図。高さだけは 1 目もり = 8m で合わせてある。"""
kit()
amber, hot = glowm("amber", (1, .50, .05), 2.2), glowm("hot", (1, .05, .02), 3.5)
conc, concd, cream = flat("conc", (.50, .51, .53), .8), flat("concd", (.22, .23, .25), .8), flat("cream", (.85, .72, .48), .8, 0, .35)
soilm, soil2, grass = flat("soilm", (.33, .19, .09), .95), flat("soil2", (.24, .13, .06), .95), flat("grass", (.10, .26, .06), .95)
wetm, surf = flat("wetm", (.03, .17, .36), .35, 0, .25), flat("surf", (.35, .75, 1), .2, 0, 1.6)
irond, ironl = flat("irond", (.20, .27, .36), .35, .55), flat("ironl", (.30, .40, .52), .3, .55)
trainm, green, winm = flat("trainm", (.90, .92, .94), .2), flat("green", (.01, .26, .12), .3), flat("winm", (.02, .03, .05), .08)
leafm, leafd, pink = flat("leafm", (.10, .38, .07), .6), flat("leafd", (.05, .24, .05), .7), flat("pink", (.95, .35, .50), .5, 0, .2)
dropm, rock = flat("dropm", (.05, .40, .95), .05, 0, .35), flat("rock", (.20, .19, .19), .95)
pondm = flat("pondm", (.02, .22, .42), .08, 0, .15)
brick = flat("brick", (.38, .12, .06), .85)
mix = lambda a, b, u: a + (b - a) * u                       # base の lerp は位置どうしだけ
DROPS = pool(160, dropm, 2)
SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
PTS = dict(a=((0, 1), (1, 1)), b=((1, .5), (1, 1)), c=((1, 0), (1, .5)), d=((0, 0), (1, 0)), e=((0, 0), (0, .5)), f=((0, .5), (0, 1)), g=((0, .5), (1, .5)))


def num(txt, x, y, z, h, m_=None):
    """7 本の棒の数字。真ん中 x・底 z・高さ h。"""
    m_, w_ = m_ or amber, h * .52
    wid = [w_ * .5 if ch == "." else w_ * 1.45 for ch in txt]
    x -= sum(wid) / 2 - w_ * .22
    for ch, q in zip(txt, wid):
        if ch == ".":
            bar(m_, (x, y - .06, z + h * .03), (x, y + .02, z + h * .03), h * .07)
        else:
            for s_ in SEG[ch]:
                (a, b), (c, d) = PTS[s_]
                bar(m_, (x + w_ * a, y, z + h * b), (x + w_ * c, y, z + h * d), h * .058)
        x += q


def cam_(u, d, a=0.0, x=0.0, z=3.9, lz=3.2, push=.06, dx=.07):
    """正面から、少し寄りながら横へ。"""
    d = d * (1 - push * ease(u))
    an = a + dx * (u - .5)
    look((x + d * math.sin(an), -d * math.cos(an), z + 1.0), (x, 0, lz), 34, 420)


def bx(m_, c, s_):
    """箱。真ん中 c・大きさ s_。"""
    o = _next("bx" + m_.name, lambda: box((0, 0, 0), (1, 1, 1), m_, 0))
    show(o, True)
    o.location, o.scale = c, tuple(max(.001, q) for q in s_)


# ---- 地面と地下水 ----
def soil(G, wl, x0=-9, x1=9, lo=-12, sky=True):
    """G=地面の高さ、wl=水面の高さ。駅の後ろに立つ、地面の切り口。"""
    bx(soilm, ((x0 + x1) / 2, 3, (G + lo) / 2), (x1 - x0, 2, G - lo))
    bx(grass, ((x0 + x1) / 2, 2.9, G + .04), (x1 - x0, 2.2, .1))
    for i in range(5):                                          # 土の層
        bx(soil2, ((x0 + x1) / 2, 1.99, G - .55 - i * 1.15), (x1 - x0, .02, .10))
    bx(wetm, ((x0 + x1) / 2, 1.9, (wl + lo) / 2), (x1 - x0, .22, wl - lo))
    bar(surf, (x0, 1.74, wl), (x1, 1.74, wl), .045)


def town(G, n=7, x0=-5.4, step=1.8, k=1.0):
    for i in range(n):
        h = (1.0 + .5 * ((i * 7) % 4)) * k
        bx(concd if i % 2 else conc, (x0 + i * step, 3.0, G + h / 2), (1.15, 1.2, h))
        for j in range(int(h / .42)):
            bx(cream, (x0 + i * step, 2.38, G + .28 + j * .42), (.85, .04, .16))


# ---- 駅の切り口(深さ 30m = 3.75) ----
def ends(x, y, z, k=1.0):
    """正面から見た新幹線。"""
    bx(trainm, (x, y, z + .25 * k), (.46 * k, .5, .46 * k))
    bx(winm, (x, y - .26, z + .33 * k), (.34 * k, .03, .16 * k))
    bx(green, (x, y - .26, z + .14 * k), (.46 * k, .03, .07 * k))


def station(G, iron=0.0, x=0.0, lift=0.0, trains=True, D=3.75, W=4.4, drop=0.0):
    """iron=0〜1 で、ホームの下に鉄が入る。lift=浮き上がり。"""
    b = G - D + lift
    bx(cream, (x, 1.55, b + D / 2), (W, .1, D))
    bx(conc, (x, .6, b + .09), (W + .36, 2.0, .18))
    bx(conc, (x, .6, b + D - .06), (W + .36, 2.0, .12))
    for q in (-1, 1):
        bx(conc, (x + q * (W / 2 + .09), .6, b + D / 2), (.18, 2.0, D))
    for i in range(1, 4):
        bx(conc, (x, .6, b + .18 + i * .9), (W, 2.0, .09))
    for i in range(1, 4):
        for q in (-.75, .75):
            bx(concd, (x + q, .3, b + .6 + i * .9), (.10, .2, .82))
        for j in range(5):                                      # 階ごとの明かり
            bx(white, (x - 1.7 + j * .85, .4, b + .98 + i * .9), (.45, .3, .03))
    for q in (-1.1, 1.1):                                       # ホームとその下
        bx(conc, (x + q, .6, b + .46), (.72, 1.8, .07))
        for e in (-.33, .33):
            bx(concd, (x + q + e, .6, b + .3), (.05, 1.8, .28))
        for k in range(10):
            if iron * 10 > k:
                j, r = k % 5, k // 5
                bx(irond if (j + r) % 2 else ironl, (x + q - .24 + j * .12, .2, b + .24 + r * .115 + drop * (1 - min(1, iron * 10 - k))), (.11, 1.2, .105))
    if trains:
        for q in (-1.72, -.46, .46, 1.72):
            ends(x + q, .2, b + .2)
    return b


def push(b, n, x0, x1, s, L=.9, m_=None, y=-.6, r=.07):
    """下から押す矢。"""
    for i in range(n):
        q = x0 + (x1 - x0) * i / max(1, n - 1)
        h = L * (.82 + .18 * math.sin(s * 7 + i))
        arrow((q, y, b - h - .05), (q, y, b - .05), r, m_ or blu)


def ruler(x, G, D, m_=None, y=-.9):
    """深さの棒。"""
    arrow2((x, y, G), (x, y, G - D), .06, m_ or yel)


# ---- ホームの近く(1 = 1m くらい) ----
NOSE = reg(empty("nose"))
_h = lathe("hull", [(0, 0)] + [(1.5 * math.sin(a) ** .75, 4.6 * (1 - math.cos(a))) for a in np.linspace(.08, PI / 2, 16)] + [(1.5, 26)], trainm, 48)
_h.parent, _h.rotation_euler, _h.scale = NOSE, (-PI / 2, 0, 0), (1, 1.0, 1)
for _q in (-1, 1):
    box((_q * 1.47, 16, -.35), (.1, 20, .30), green, .02).parent = NOSE
    for _i in range(8):
        box((_q * 1.47, 7.5 + _i * 1.9, .45), (.1, 1.0, .6), winm, .05).parent = NOSE
_f = lambda k0, k1, r: [(r * 1.5 * math.sin(a) ** .75, 4.6 * (1 - math.cos(a)) - .03) for a in np.linspace(k0, k1, 8)]
for _n, _a, _w, _k, _m in (("wind", -PI / 2, .55, (.62, .90), winm), ("gl", PI - .30, .10, (.30, PI / 2), green), ("gr", .30, .10, (.30, PI / 2), green),   # 前の窓・緑の線・明かり
                           ("la", -PI / 2 - 1.0, .16, (.34, .46), amber), ("lb", -PI / 2 + 1.0, .16, (.34, .46), amber)):
    _o = lathe(_n, _f(*_k, 1.02), _m, 12, _a - _w, _a + _w)
    _o.parent, _o.rotation_euler = NOSE, (-PI / 2, 0, 0)
RIDER = Man(flat("rc", (.10, .18, .42), .75), flat("rh", (.06, .04, .03), .8), False)
RIDER2 = Man(flat("rc2", (.45, .12, .10), .75), flat("rh2", (.10, .06, .03), .8), False)


def nose(x, y, z, k=1.0):
    show(NOSE, True)
    NOSE.location, NOSE.scale = (x, y, z), (k, k, k)


def platform(n=0, z=2.2, x=0.0, fall=0.0, W=4.6, NX=7, NZ=4):
    """切り口を見せたホーム。下のすきまに鉄を n 個(手前の列から見える分)ならべる。z=ホームの床の高さ。"""
    bx(conc, (x, 8, z), (W, 18, .26))
    bx(yel, (x - W / 2 + .35, 8, z + .14), (.16, 18, .02))
    bx(yel, (x + W / 2 - .35, 8, z + .14), (.16, 18, .02))
    bx(concd, (x, 17, z / 2), (W, .1, z))
    for q in (-1, 1):
        bx(concd, (x + q * (W / 2 - .12), 8, z / 2), (.24, 18, z))
    bx(conc, (x, 6, -.08), (16, 24, .24))
    w, h = (W - .55) / NX, (z - .22) / NZ
    for i in range(min(n, NX * NZ)):
        r, c = divmod(i, NX)
        f = fall if i == n - 1 else 0
        bx(irond if (r + c) % 2 else ironl, (x - W / 2 + .275 + w * (c + .5), .2 - 3.5 * f + 2, h * (r + .5)), (w * .93, 6, h * .9))


# ---- お風呂と洗面器 ----
BASIN = reg(lathe("basin", [(0, 0), (1.15, 0), (1.55, .95), (1.72, .95), (1.72, 1.05), (1.45, 1.05), (1.06, .12), (0, .12)], flat("basinm", (1, .62, .06), .35), 64))


def tub(z, load=0, rope=False, s=0.0, lev=3.0, z0=1.0):
    """水そうの中の洗面器。z=洗面器の底の高さ。"""
    for q in (-1, 1):
        bx(white, (q * 2.95, 0, z0 + 2.0), (.2, 3.6, 4.0))
    bx(white, (0, 0, z0 - .1), (6.1, 3.6, .2))
    bx(white, (0, 1.75, z0 + 2.0), (5.9, .1, 4.0))
    o = _next("tubw", lambda: box((0, 0, 0), (1, 1, 1), alpha("tubwm", (.06, .40, .85), .42), 0))
    show(o, True)
    o.location, o.scale = (0, 0, z0 + lev / 2), (5.7, 3.3, lev)
    bar(surf, (-2.85, -1.66, z0 + lev), (2.85, -1.66, z0 + lev), .035)
    show(BASIN, True)
    BASIN.location, BASIN.scale = (0, 0, z), (1, 1, 1)
    for i in range(load):
        bx(irond if i % 2 else ironl, (-.68 + .68 * (i % 3), 0, z + .75 + .62 * (i // 3)), (.62, .9, .58))
    if rope:
        for q in (-1, 1):
            bar(steel, (q * .85, 0, z), (q * .85, 0, z0), .05)
            bx(irond, (q * .85, 0, z0 + .1), (.5, .5, .2))


# ---- 池・トンネル ----
FLOW = reg(lathe("petal", [(0, 0), (.16, .05), (.22, .20), (.10, .46), (0, .5)], pink, 12))
PETALS = [FLOW] + [reg(copy(FLOW)) for _ in range(79)]


def pond_top(s, n=60, dirty=0.0, flowers=True, z=1.2, seed=0, leaf=1.0):
    """水面とハス。"""
    b = bsdf(pondm)
    b["Base Color"].default_value = b["Emission Color"].default_value = (mix(.02, .13, dirty), mix(.22, .12, dirty), mix(.42, .03, dirty), 1)
    bx(pondm, (0, 8, z - .5), (40, 34, 1))
    for i in range(n):
        a = _R[(i + seed) % 400]
        x, y = -6 + 12 * a[0], -6 + 22 * a[1]
        h = .25 + 1.1 * a[2] * leaf
        k = .55 + .5 * a[3]
        sw = .05 * math.sin(s * 1.6 + i)
        bar(leafd, (x, y, z), (x + sw, y, z + h), .035)
        o = _next("leaf" + "ab"[i % 2], lambda i=i: lathe("leaf", [(0, -.10), (.5, .02), (1, .10), (1, .13), (.5, .05), (0, -.06)], (leafm, leafd)[i % 2], 32))
        show(o, True)
        o.location, o.scale, o.rotation_euler = (x + sw, y, z + h), (k, k, k), (.25 * (a[4] - .3) + .1, .3 * (a[5] - .5), 0)
    if flowers:
        for i in range(8):
            a = _R[200 + i]
            x, y, h = -3.2 + 6.4 * (i / 7), -2 + 9 * a[1], 1.5 + .6 * a[2]
            bar(leafd, (x, y, z), (x, y, z + h), .035)
            for j in range(8):
                o = PETALS[i * 8 + j]
                show(o, True)
                o.location, o.scale, o.rotation_euler = (x, y, z + h), (1.5, 1.5, 1.5), (.45, 0, j * PI / 4)


RING = reg(lathe("tun", [(3.0, -6), (3.0, 40)], concd, 64))
RING.rotation_euler = (-PI / 2, 0, 0)
RIBS = [reg(lathe("rib", [(3.0, 0), (2.86, 0), (2.86, .22), (3.0, .22)], conc, 64)) for _ in range(12)]
for _o in RIBS:
    _o.rotation_euler = (-PI / 2, 0, 0)


def tunnel(s, wet=0.0, drops=0, zc=3.9, lamps=True):
    """トンネルの中。wet=床の水の高さ、drops=しみ出すしずくの数。"""
    show(RING, True)
    RING.location = (0, 0, zc)
    for i, o in enumerate(RIBS):
        show(o, True)
        o.location = (0, 1 + i * 3, zc)
    bx(rock, (0, 17, zc - 2.3), (4.4, 46, .5))
    for q in (-.75, .75):
        bar(steel, (q, -5, zc - 1.95), (q, 40, zc - 1.95), .07)
    for i in range(22):
        bx(conc, (0, -2 + i * 1.1, zc - 2.04), (2.3, .35, .12))
    if lamps:
        for i in range(9):
            for q in (-1, 1):
                bx(white, (q * 2.35, 2 + i * 3, zc + 1.45), (.12, 1.0, .14))
        glow.data.energy, glow.data.color, glow.location = 420, (1, .85, .62), (0, 3, zc + 1.6)
    if wet > 0:
        bx(wetm, (0, 17, zc - 2.05 + wet / 2), (4.7, 46, wet))
        bar(surf, (-2.3, -4, zc - 2.05 + wet), (-2.3, 38, zc - 2.05 + wet), .03)
    for i in range(drops):
        a = _R[i]
        an = (.15 + .7 * a[0]) * PI
        y = -1 + 13 * a[1]
        t = (a[2] + s * (.5 + .4 * a[3])) % 1
        x0, z0 = 2.8 * math.cos(an), zc + 2.8 * math.sin(an)
        if t < .45:                                             # 壁でふくらむ
            put(DROPS[i], (x0, y, z0 - .05), .11 * t / .45)
        else:
            put(DROPS[i], (x0 * .98, y, z0 - (z0 - zc + 1.9) * ((t - .45) / .55) ** 2), (.07, .07, .13))


BOWL = reg(lathe("bowl", [(1.55, 0), (1.35, -.35), (.9, -.62), (0, -.75)], pondm, 48))


def pond_cut(x, G, dirty=0.0, k=1.0):
    """切り口で見た池。"""
    b = bsdf(pondm)
    b["Base Color"].default_value = b["Emission Color"].default_value = (mix(.02, .15, dirty), mix(.28, .13, dirty), mix(.60, .03, dirty), 1)
    show(BOWL, True)
    BOWL.location, BOWL.scale = (x, 1.75, G + .06), (k, .5, k)
    bx(pondm, (x, 1.75, G + .07), (3.1 * k, 1.3, .03))
    for i in range(6):
        o = _next("leafa", lambda: lathe("leaf", [(0, -.10), (.5, .02), (1, .10), (1, .13), (.5, .05), (0, -.06)], leafm, 32))
        show(o, True)
        o.location, o.scale, o.rotation_euler = (x - 1.15 * k + i * .46 * k, 1.5 + .25 * (i % 2), G + .28 + .12 * (i % 3)), (.26, .26, .26), (.3, 0, 0)


def pipe(pts, r=.13, m_=None, upto=1.0):
    """折れ線の管。upto=先まで何割できているか。戻り値は、道の関数。"""
    P = [Vector(p) for p in pts]
    L = [(b - a).length for a, b in zip(P, P[1:])]
    T = sum(L)

    def at_(t):
        t = min(max(t, 0), 1) * T
        for a, b, l in zip(P, P[1:], L):
            if t <= l:
                return a.lerp(b, t / l)
            t -= l
        return P[-1]
    e = upto * T
    for a, b, l in zip(P, P[1:], L):
        if e <= 0:
            break
        q = a.lerp(b, min(1, e / l))
        bar(m_ or steel, a, q, r)
        put(_next("elb", lambda: ball(1, steel, 3)), q, r * 1.02)
        e -= l
    return at_


def beads(fn, n, s, sp, r=.1, i0=0, off=(0, -.2, 0)):
    """管の道を流れる水の粒。"""
    for i in range(n):
        put(DROPS[i0 + i], Vector(fn((i / n + s * sp) % 1)) + Vector(off), r)


def factory(x, G, y=2.6, k=1.0):
    bx(brick, (x, y, G + .5 * k), (1.5 * k, 1.0, 1.0 * k))
    for q in (-.5, 0, .5):
        bx(cream, (x + q * k, y - .52, G + .45 * k), (.26 * k, .04, .3 * k))
    bar(brick, (x + .45 * k, y, G + 1.0 * k), (x + .45 * k, y, G + 2.1 * k), .15 * k)
