"""うるう秒のショートの場面。数字の時計・地球・物差し・原子・しずくとコップ。差・しずくは大きく描いた想像図。地球の写真は NASA Blue Marble。"""
kit()
ROOT_ = SCENE.replace("\\", "/").rsplit("/episodes/", 1)[0]
amber, hot, dim = glowm("amber", (1, .50, .05), 2.2), glowm("hot", (1, .05, .02), 3.5), flat("dim", (.05, .03, .02), .5)
casem, rim, goldm = flat("casem", (.02, .024, .034), .3), flat("rim", (.55, .58, .62), .25, .9), flat("goldm", (1, .55, .08), .25, .6)
coremat, wavem = glowm("core", (.10, .45, 1), 2.0), glowm("wave", (.15, .75, 1), 2.6)
trainm, strip, winm = flat("trainm", (.90, .92, .94), .2), flat("strip", (.02, .14, .55), .25), flat("winm", (.03, .04, .06), .1)
dropm = flat("dropm", (.02, .30, .85), .05, 0, .25)
spacem = flat("space", (.003, .005, .018), .9)

# ---- 地球(半径 1。大きさは scale で) ----
em = bpy.data.materials.new("earthm")
em.use_nodes = True
_n = em.node_tree
_im = _n.nodes.new("ShaderNodeTexImage")
_im.image = bpy.data.images.load(ROOT_ + "/episodes/nankyoku_s/earth.jpg", check_existing=True)
_uv = _n.nodes.new("ShaderNodeUVMap")
_n.links.new(_uv.outputs[0], _im.inputs[0])
_b = _n.nodes["Principled BSDF"]
_n.links.new(_im.outputs[0], _b.inputs["Base Color"])
_n.links.new(_im.outputs[0], _b.inputs["Emission Color"])
_b.inputs["Emission Strength"].default_value, _b.inputs["Roughness"].default_value = .55, .8
NU, NV = 96, 48
_vv = [(math.cos(-PI / 2 + PI * j / NV) * math.cos(-PI + 2 * PI * i / NU), math.cos(-PI / 2 + PI * j / NV) * math.sin(-PI + 2 * PI * i / NU), math.sin(-PI / 2 + PI * j / NV)) for j in range(NV + 1) for i in range(NU + 1)]
_ff = [(j * (NU + 1) + i, j * (NU + 1) + i + 1, (j + 1) * (NU + 1) + i + 1, (j + 1) * (NU + 1) + i) for j in range(NV) for i in range(NU)]
EARTH = reg(mesh("earth", _vv, _ff, em))
_l = EARTH.data.uv_layers.new(name="UVMap")
for _p in EARTH.data.loops:
    j, i = divmod(_p.vertex_index, NU + 1)
    _l.data[_p.index].uv = (i / NU, j / NV)
STARS = reg(prisms("stars", [((x, 40, z), (x + .12, 40, z), .06) for x, z in zip(RNG.uniform(-28, 28, 160), RNG.uniform(-30, 45, 160))], flat("star", (1, 1, 1), .5, 0, 3)))


def earth(p, r, turn, tilt=.35):
    show(EARTH, True)
    EARTH.location, EARTH.scale, EARTH.rotation_euler = p, (r, r, r), (tilt, 0, turn)


def space():
    studio((.004, .007, .025), .0, back=34, z=-40)
    show(STARS, True)


# ---- 数字の時計(7 本の棒) ----
SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
PTS = dict(a=((0, 1), (1, 1)), b=((1, .5), (1, 1)), c=((1, 0), (1, .5)), d=((0, 0), (1, 0)), e=((0, 0), (0, .5)), f=((0, .5), (0, 1)), g=((0, .5), (1, .5)))


def num(txt, x, y, z, h, m_=None):
    """txt を、真ん中 x・底 z・高さ h で。: は 2 つの点。"""
    m_, w_ = m_ or amber, h * .52
    wid = [w_ * .5 if ch in ":." else w_ * 1.45 for ch in txt]
    x -= sum(wid) / 2 - w_ * .22
    for ch, q in zip(txt, wid):
        if ch in ":.":
            for k in (.3, .7) if ch == ":" else (.03,):
                bar(m_, (x, y - .06, z + h * k), (x, y + .02, z + h * k), h * .065)
        else:
            for s_ in SEG[ch]:
                (a, b), (c, d) = PTS[s_]
                g = .05
                p, r = (x + w_ * (a + (c - a) * g), z + h * (b + (d - b) * g)), (x + w_ * (c - (c - a) * g), z + h * (d - (d - b) * g))
                bar(m_, (p[0], y, p[1]), (r[0], y, r[1]), h * .058)
        x += q


CASE = reg(empty("case"))
box((0, .45, 3.6), (7.0, .7, 7.4), casem, .25).parent = CASE
prisms("cr", [((x, 0.05, z0), (x, .05, z1), .11) for x in (-3.5, 3.5) for z0, z1 in ((-.1, 7.3),)] + [((-3.5, .05, z), (3.5, .05, z), .11) for z in (-.1, 7.3)], rim).parent = CASE


def clock(top, sec, m_=None, x=0.0, k=1.0, y=0.0):
    """上に時と分、下に大きく秒。"""
    show(CASE, True)
    CASE.location, CASE.scale = (x, y, 0), (k, k, k)
    num(top, x, y, 5.0 * k, 1.6 * k)
    num(sec, x, y, .8 * k, 3.4 * k, m_)


# ---- しずくとコップ ----
GLASS = reg(lathe("glass", [(0, 0), (1.55, 0), (1.9, 4.2), (1.98, 4.2), (1.64, -.12), (0, -.12)], glassm, 64))
RINGS = [reg(lathe("ring", [(r - .05, z), (r + .07, z), (r + .07, z + .09), (r - .05, z + .09)], rim, 64)) for r, z in ((1.92, 4.16), (1.58, -.10))]
WAT = reg(cyl((0, 0, 0), 1, 1, water, 64, 1.0))
DROP = [reg(lathe("drop", [(0, -.5), (.26, -.42), (.42, -.18), (.42, .05), (.26, .36), (.09, .78), (0, 1.0)], dropm, 32))]
DROP += [reg(copy(DROP[0])) for _ in range(5)]
TAP = reg(empty("tap"))
cyl((0, 0, .6), .42, 1.0, steel, 40, None, TAP)
cyl((0, 0, .05), .52, .22, steel, 40, None, TAP)
box((0, 2.0, 1.1), (.8, 4.4, .8), steel, .2).parent = TAP
SPILL = pool(60, dropm, 2)


def cup(lev, x=0.0, k=1.0, s=0.0):
    """lev=0〜1 の水の高さ。"""
    for o in [GLASS] + RINGS:
        show(o, True)
        o.location, o.scale = (x, 0, .15 * k + (0 if o is GLASS else 0)), (k, k, k)
    if lev > .002:
        h = 4.05 * lev
        r = 1.53 + .165 * lev
        show(WAT, True)
        WAT.location, WAT.scale = (x, 0, .17 * k + h * k / 2), (r * k, r * k, h * k)


def drip(s, lev, per=1.0, z0=8.2, x=0.0, size=.7, n=1, t0=0.0):
    """蛇口から、per 秒ごとに 1 滴。"""
    show(TAP, True)
    TAP.location = (x, 0, z0)
    for i in range(n):
        t = ((s - t0) / per + i / n) % 1
        if s < t0:
            continue
        z = z0 - .3 - (z0 - .6 - 4.05 * lev) * min(1, t * 1.25) ** 2
        if t < .8:
            show(DROP[i], True)
            DROP[i].location, DROP[i].scale = (x, 0, z), (size, size, size)
        elif lev > .02:                                          # 落ちたあとの波
            g = (t - .8) / .2
            o = RINGW
            show(o, True)
            o.location, o.scale = (x, 0, .2 + 4.05 * lev), (.3 + 1.1 * g, .3 + 1.1 * g, 1)


RINGW = reg(lathe("rw", [(.9, 0), (1.0, .06), (1.1, 0)], flat("rwm", (.35, .7, 1), .1), 48))

# ---- 物差し・原子・新幹線 ----
RULE = reg(empty("rule"))
box((0, 0, 0), (8, .25, 1.5), goldm, .06).parent = RULE
prisms("tick", [((-3.8 + i * .4, -.14, .72), (-3.8 + i * .4, -.14, .72 - (.7 if i % 5 == 0 else .4)), .03) for i in range(20)], blackm).parent = RULE
CORE = reg(ball(1, coremat, 4))
ELEC = pool(8, yel, 3)
ORB = [reg(lathe("orb", [(2.58, 0), (2.62, .03), (2.66, 0)], rim, 72)) for _ in range(3)]
TR = reg(empty("tr"))
_h = lathe("hull", [(0, 0)] + [(1.5 * math.sin(a) ** .75, 4.2 * (1 - math.cos(a))) for a in np.linspace(.08, PI / 2, 16)] + [(1.5, 16)], trainm, 48)
_h.parent, _h.rotation_euler, _h.scale = TR, (0, PI / 2, 0), (1.05, 1, 1)
for _q in (-1, 1):
    box((9.5, _q * 1.46, -.35), (12, .1, .28), strip, .02).parent = TR
    for i in range(6):
        box((6.2 + i * 1.6, _q * 1.47, .35), (.8, .1, .55), winm, .05).parent = TR
RAIL = reg(prisms("rail", [((-60, y, -1.75), (60, y, -1.75), .12) for y in (-.9, .9)] + [((x, -1.7, -1.95), (x, 1.7, -1.95), .16) for x in range(-40, 41, 1)], steel))


def atom(p, r, s, n=3):
    put(CORE, p, r * (1 + .05 * math.sin(s * 9)))
    for i in range(n):
        a = i * PI / 3
        show(ORB[i], True)
        ORB[i].location, ORB[i].scale, ORB[i].rotation_euler = p, (r, r, r), (PI / 2 + .25, a, 0)
        t = s * (2.2 + i * .3) + i * 2
        v = Vector((2.62 * r * math.cos(t), 2.62 * r * math.sin(t), 0))
        v.rotate(ORB[i].rotation_euler)
        put(ELEC[i], Vector(p) + v, .16 * r + .05)


def wave(z, s, amp=1.0, x0=-4.0, x1=4.0, k=2.4, n=70):
    f = lambda x: (x, 0, z + amp * math.sin(k * x - s * 7))
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        bar(wavem, f(a), f(b + .01), .09)


# ---- 場面 ----
def cam_(u, d, a=0.0, x=0.0, z=3.6, lz=2.3, dx=.6, push=.06):
    """正面から、少し寄りながら横へ。"""
    d = d * (1 - push * ease(u))
    an = a + dx * .12 * (u - .5)
    look((x + d * math.sin(an), -d * math.cos(an), z + 1.0), (x, 0, lz), 34, 420)


@sh("u1a")
def _(u, s, d, at):
    studio(BLUE)
    clock("8:59", "59")
    cam_(u, 12.6, .18)


@sh("u1b")
def _(u, s, d, at):
    studio(BLUE)
    clock("8:59", "60", hot)
    lit(hot, 3.2 + 1.6 * math.sin(s * 9))
    cam_(u, 11.4, -.10, push=.10)


@sh("u2a")
def _(u, s, d, at):
    studio((.55, .17, .03), .35)
    lit(hot, 3.5)
    put(SUNB, (-2.2, 7, 4.2 + 3.2 * ease(u)), 2.6)
    clock("8:59", "60", hot, k=.72)
    cam_(u, 12.5, .25, lz=2.1)


SUNB = reg(ball(1, flat("sunb", (1, .30, .03), .5, 0, 5), 4))


@sh("u3a")
def _(u, s, d, at):
    studio(TEAL)
    n = int(61 * min(1, s / max(.3, d * .75)))
    for i in range(n):
        a = PI / 2 - 2 * PI * i / 61
        bar(hot if i == 60 else amber, (2.7 * math.cos(a), 0, 3.9 + 2.7 * math.sin(a)), (3.3 * math.cos(a), 0, 3.9 + 3.3 * math.sin(a)), .10 if i < 60 else .17)
    num("%02d" % max(1, n), 0, 0, 2.9, 2.0, hot if n > 60 else amber)
    cam_(u, 12.6, .1, lz=2.5)


@sh("u3b")
def _(u, s, d, at):
    studio(RED)
    num("60", 0, 0, 4.7, 2.3, amber)
    num("61", 0, 0, 1.0 + .25 * abs(math.sin(s * 4)), 2.7, hot)
    cam_(u, 11.6, -.15, lz=2.4)


@sh("u4a")
def _(u, s, d, at):
    space()
    earth((0, 0, 3.7), 3.0, 2.2 + 2 * PI * ease(u))
    bar(red, (0, 0, .2), (0, 0, 7.2), .05)
    cam_(u, 13.5, lz=2.5)


@sh("u5a")
def _(u, s, d, at):
    space()
    earth((0, 0, 4.0), 2.1, 1 + s * .5)
    n = int(72 * ease(u * 1.3))
    for i in range(n):
        a = PI / 2 - 2 * PI * i / 72
        bar(amber, (2.6 * math.cos(a), 0, 4 + 2.6 * math.sin(a)), (3.0 * math.cos(a), 0, 4 + 3.0 * math.sin(a)), .05)
    cam_(u, 13, .1, lz=2.7)


@sh("u5b")
def _(u, s, d, at):
    studio(GOLD)
    watch((0, 0, 3.9), (PI / 2, 0, 0), min(.6, s * .6), 1.9)
    cam_(u, 11.5, .2, lz=2.5)


@sh("u6a")
def _(u, s, d, at):
    space()
    earth((0, 0, 3.8), 2.7 , 1 + s * 1.6 + .55 * math.sin(s * 4))
    for q in (0, PI):
        pts = [(3.5 * math.cos(q + a), 3.5 * math.sin(q + a) - .2, 3.8) for a in np.linspace(0, 1.6, 8)]
        for a, b in zip(pts, pts[1:-1]):
            bar(yel, a, b, .07)
        arrow(pts[-2], pts[-1], .11)
    cam_(u, 13.5, .1, z=6, lz=2.6)


@sh("u6b")
def _(u, s, d, at):
    space()
    fast = s < at.get("冬から", d / 2)
    t0 = at.get("冬から", d / 2)
    earth((0, 0, 3.8), 2.7, (s * 3.2 if fast else t0 * 3.2 + (s - t0) * .7))
    m_ = red if fast else blu
    n = 3 if fast else 1
    for i in range(n):
        arrow((-2.1 + 1.1 * i, -3, .95), (-.1 + 1.1 * i + (1.2 if not fast else 0), -3, .95), .13, m_)
    cam_(u, 13.5, -.1, lz=2.5)


@sh("u7a")
def _(u, s, d, at):
    studio(CREAM)
    show(RULE, True)
    k = .72 + .17 * math.sin(s * 3.2)
    RULE.location, RULE.scale, RULE.rotation_euler = (0, 0, 4.7), (k, 1, 1), (0, .0, 0)
    bar(steel, (-2.6, 0, 2.2), (2.6, 0, 2.2), .55)
    for q in (-1, 1):
        bar(red, (q * 2.6, -.6, 1.4), (q * 2.6, -.6, 5.6), .04)
    cam_(u, 13.2, .12, lz=2.4)


@sh("u8a")
def _(u, s, d, at):
    space()
    earth((0, 2, 4.0 + 5 * ease(u * .9) ** 2), 2.6, s)
    watch((0, -1, 2.0), (PI / 2, 0, 0), .0, 1.1)
    cam_(u, 13, .1, lz=2.6)


@sh("u8b")
def _(u, s, d, at):
    studio(BLUE)
    atom((0, 0, 3.9), 1.15, s)
    cam_(u, 11.5 , -.2, lz=2.4, push=.15)


@sh("u9a")
def _(u, s, d, at):
    studio(BLUE)
    atom((0, 1, 5.6), .62, s)
    wave(2.3, s, .95)
    cam_(u, 12, .15, lz=2.2)


@sh("u10a")
def _(u, s, d, at):
    studio(TEAL)
    show(RULE, True)
    RULE.location, RULE.scale, RULE.rotation_euler = (0, 0, 4.6), (.72, 1, 1), (0, 0, 0)
    wave(2.5, s, .6, -2.9, 2.9, 4.3)
    cam_(u, 11.5, -.25, lz=2.3)


@sh("u11a")
def _(u, s, d, at):
    studio(TEAL)
    earth((0, 0, 5.9), 1.5, s * 1.4)
    atom((0, 0, 1.9), .6, s)
    cam_(u, 12.5, .1, lz=2.5)


@sh("u11b")
def _(u, s, d, at):
    studio(RED)
    for z, L_, m_ in ((5.2, 6.0, goldm), (2.6, 5.5, coremat)):
        box_ = _next("bb" + m_.name, lambda m_=m_: box((0, 0, 0), (1, 1, 1), m_, .02))
        show(box_, True)
        box_.location, box_.scale = (-3.0 + L_ * ease(u * 2) / 2, 0, z), (max(.01, L_ * ease(u * 2)), 1.0, 1.3)
    if u > .5:
        bar(hot, (2.5, -.8, 1.4), (2.5, -.8, 6.4), .05)
        bar(hot, (3.0, -.8, 1.4), (3.0, -.8, 6.4), .05)
    cam_(u, 13.6, .05, lz=2.5)


@sh("u12a")
def _(u, s, d, at):
    space()
    earth((0, 0, 3.8), 2.7, 1 + s * 1.2)
    a1 = 2 * PI * ease(u * 1.2)
    for i in range(int(60 * a1 / (2 * PI))):
        a, b = PI / 2 - 2 * PI * i / 60, PI / 2 - 2 * PI * (i + 1) / 60
        bar(amber, (3.1 * math.cos(a), -.5, 3.8 + 3.1 * math.sin(a)), (3.1 * math.cos(b), -.5, 3.8 + 3.1 * math.sin(b)), .08)
    cam_(u, 13.5, -.1, lz=2.5)


@sh("u12b")
def _(u, s, d, at):
    studio(GRAY)
    watch((0, 0, 5.2), (PI / 2, 0, 0), .0, 1.6)
    bar(hot, (0, -.9, 5.2), (.03, -.9, 7.5), .05)
    num("0.0028", 0, -.5, .8, 1.1, red)
    cam_(u, 13.4, .1, lz=2.7)


@sh("u13a")
def _(u, s, d, at):
    studio(BLUE, x=0)
    show(TR, True)
    show(RAIL, True)
    TR.location, TR.rotation_euler = (6 - 16 * u, 0, 3.0), (0, 0, 0)
    RAIL.location = (0, 0, 3.0)
    look((-9 + 1.5 * u, -10.5, 5.2), (-1.5, 0, 2.2), 34, 420)


@sh("u13b")
def _(u, s, d, at):
    studio(BLUE)
    show(TR, True)
    show(RAIL, True)
    TR.location = (-.2 - .9 * ease(s / .5), 0, 3.0)
    RAIL.location = (0, 0, 3.0)
    bar(yel, (-.2, -1.9, 1.0), (-.2, -1.9, 4.5), .05)
    bar(yel, (-1.1, -1.9, 1.0), (-1.1, -1.9, 4.5), .05)
    num("23", -.6, -1.9, 4.6, .9, amber)
    look((-3.6, -8.6, 4.4), (-.5, 0, 2.6), 34, 420)


@sh("u14a")
def _(u, s, d, at):
    studio(TEAL)
    show(DROP[0], True)
    k = 3.4 * ease(s / .6)
    DROP[0].location, DROP[0].scale = (0, 0, 3.6 + .2 * math.sin(s * 3)), (k + .1 * math.sin(s * 7), k + .1 * math.sin(s * 7), k)
    cam_(u, 11.5, .1, lz=2.5)


@sh("u15a")
def _(u, s, d, at):
    studio(TEAL)
    cup(.0)
    drip(s, .0, 1.9, t0=-.2)
    cam_(u, 14.5, .15, z=5, lz=3.2)


@sh("u16a")
def _(u, s, d, at):
    studio(TEAL)
    cup(.02)
    look((.4 * u, -7.6 + .6 * u, 7.2), (0, 0, 1.0), 34, 420)


@sh("u17a")
def _(u, s, d, at):
    studio((.02, .03, .09), .1)
    show(SUN2, True)
    a = s * 2.4
    SUN2.location = (4.2 * math.cos(a), 6, 4.8 + 4 * math.sin(a))
    cup(.05)
    cam_(u, 12.5, -.1, z=4.5, lz=2.3)


SUN2 = reg(ball(1.1, flat("sun2", (1, .55, .08), .5, 0, 6), 4))


@sh("u17b")
def _(u, s, d, at):
    studio(GOLD)
    lev = .05 + .06 * u
    cup(lev)
    drip(s, lev, .9)
    cam_(u, 14.5, .1, z=5, lz=3.2)


@sh("u17c")
def _(u, s, d, at):
    studio(GOLD)
    lev = .12 + .48 * u
    cup(lev)
    drip(s, lev, .42, n=3)
    cam_(u, 14.0, -.15, z=5, lz=3.2)


@sh("u18a")
def _(u, s, d, at):
    studio(BLUE)
    lev = .6 + .38 * ease(u)
    cup(lev)
    drip(s, lev, .36, n=3)
    num("%d" % (219 + 146 * ease(u)), 0, -2.4, 1.9, 1.5, amber)
    cam_(u, 14.0, .05, z=5, lz=3.2)


@sh("u19a")
def _(u, s, d, at):
    studio(BLUE)
    cup(1.0)
    show(RINGW, True)
    g = (s * .9) % 1
    RINGW.location, RINGW.scale = (0, 0, 4.26), (.2 + 1.2 * g, .2 + 1.2 * g, 1)
    look((1.5 - 2 * u, -9.2, 6.6), (0, 0, 2.0), 34, 420)


@sh("u20a")
def _(u, s, d, at):
    studio(RED)
    cup(1.0)
    drip(s, 1.0, .5, n=2)
    for i, o in enumerate(SPILL):
        v = (s * .9 + _R[i][0]) % 1
        a = _R[i][1] * 2 * PI
        r = 1.98 + .25 * v
        put(o, (r * math.cos(a), r * math.sin(a), 4.3 - 4.2 * v * v), .13 + .08 * _R[i][2])
    cam_(u, 13.5, .1, z=5, lz=3.0)


@sh("u20b")
def _(u, s, d, at):
    space()
    k = ease(u)
    earth((-1.3 - 1.2 * k, 3, 5.4 + .8 * k), 1.9, s)
    clock("8:59", "59", x=.8 + .9 * k, k=.48)
    cam_(u, 13, 0, lz=2.6)


@sh("u21a")
def _(u, s, d, at):
    studio(TEAL)
    cup(1.0)
    look((.8 - 1.6 * u, -10.5, 5.0), (0, 0, 1.9), 34, 420)


@sh("u21b")
def _(u, s, d, at):
    studio(GOLD)
    clock("8:59", "59")
    for q in (-.75, .75):
        bar(red, (q, -2.2, 2.0), (q, -2.2, 5.0), .32 * ease(s / .4) + .001)
    cam_(u, 12.4, .12)


@sh("u22a")
def _(u, s, d, at):
    studio(BLUE)
    clock("8:59", "59")
    cam_(u, 12.2, -.15)


@sh("u22b")
def _(u, s, d, at):
    studio(BLUE)
    lit(hot, 4)
    num("59", 0, 0, 5.6, 1.5)
    num("60", 0, 0, 3.0, 2.0 * (.4 + .6 * ease(s / .35)), hot)
    num("00", 0, 0, .9, 1.5)
    arrow((-3.2, 0, 4.1), (-2.0, 0, 4.1), .13, red)
    arrow((3.2, 0, 4.1), (2.0, 0, 4.1), .13, red)
    cam_(u, 11.8, .1, lz=2.4)


@sh("u23a")
def _(u, s, d, at):
    space()
    k = ease(u * 1.15)
    earth((-3.4 + 2.2 * k, 1, 4.8), 2.0, 1 + s * 2.6)
    clock("9:00", "00", x=1.7, k=.42)
    arrow((-3.0, -1.5, .9), (-.6 + .8 * k, -1.5, .9), .14)
    cam_(u, 13, .05, lz=2.5)


@sh("u24a")
def _(u, s, d, at):
    studio(TEAL)
    cup(1.0 - .98 * ease(u * 1.5))
    if u < .66:
        for i, o in enumerate(SPILL):
            v = (s * 1.3 + _R[i][0]) % 1
            a = _R[i][1] * 2 * PI
            put(o, ((1.6 + 2.6 * v) * math.cos(a), (1.6 + 2.6 * v) * math.sin(a), .2 + .9 * math.sin(v * PI) * _R[i][3]), .12)
    cam_(u, 12.5, -.1, z=4.5, lz=2.3)


def cups27(u, n):
    studio(GOLD)
    for i in range(n):
        x, z = -2.6 + (i % 5) * 1.3, 7.6 - (i // 5) * 1.0
        o = _next("mc", lambda: lathe("mc", [(0, 0), (.30, 0), (.40, .8), (.36, .8), (.27, .06), (0, .06)], steel, 32))
        show(o, True)
        o.location = (x, 0, z - .8)
        put(SPILL[i], (x, -.02, z - .32), (.33, .33, .22))
    num(str(max(1, n)), 0, -2.0, .95, 1.1, red)
    cam_(u, 12.6, .1, lz=2.5)


@sh("u25a")
def _(u, s, d, at):
    cups27(u, int(20 * u))


@sh("u25b")
def _(u, s, d, at):
    cups27(.5 + u / 2, 20 + int(7 * min(1, s / .5)))


@sh("u26a")
def _(u, s, d, at):
    space()
    earth((0, 0, 3.9), 2.8, 1 + 2.4 * (1 - (1 - min(1, u * 1.1)) ** 2))
    cam_(u, 13, -.1, lz=2.5)


@sh("u27a")
def _(u, s, d, at):
    studio(RED)
    earth((0, 2, 4.2), 2.3, s * 1.5)
    k = ease(s / .35)
    bar(red, (-2.6 * k, -1.5, 4.2 - 2.6 * k), (2.6 * k, -1.5, 4.2 + 2.6 * k), .22)
    bar(red, (-2.6 * k, -1.5, 4.2 + 2.6 * k), (2.6 * k, -1.5, 4.2 - 2.6 * k), .22)
    cam_(u, 12.5, .1, lz=2.6)


@sh("u27b")
def _(u, s, d, at):
    studio(GRAY)
    k = ease(u * 1.3)
    num("%d" % (round(50000 * k, -3)), 0, 0, 4.6, 1.75, hot)
    for i in range(int(50 * k)):
        bar(goldm, (-3 + (i % 10) * .66, 0, .5 + (i // 10) * .7), (-3 + (i % 10) * .66, 0, 1.0 + (i // 10) * .7), .14)
    cam_(u, 12.6, -.1, lz=2.4)


@sh("u28a")
def _(u, s, d, at):
    studio(TEAL)
    lev = .25 + .5 * u
    cup(lev)
    drip(s, lev, .4, n=3)
    cam_(u, 14, .15, z=5, lz=3.2)


@sh("u29a")
def _(u, s, d, at):
    studio(CREAM)
    cup(.12)
    show(TAP, True)
    TAP.location = (0, 0, 8.2)
    show(DROP[0], True)
    k = .30 + .10 * math.sin(s * 2)
    DROP[0].location, DROP[0].scale = (0, 0, 7.85), (k, k, k)
    cam_(u, 14.2, -.12, z=5.5, lz=3.3)


@sh("u30a")
def _(u, s, d, at):
    space()
    earth((0, 0, 3.8), 2.8, s * (2 + 2.2 * u))
    for i in range(3):
        z = 2.5 + i * 1.3
        q = (s * .9 + i * .33) % 1
        arrow((-3.6 + 4.2 * q, -3.2, z), (-2.2 + 4.2 * q, -3.2, z), .10)
    cam_(u, 13.2, .05, lz=2.5)


@sh("u31a")
def _(u, s, d, at):
    studio((.55, .17, .03), .35)
    put(SUNB, (-2.2, 7, 7.4), 2.6)
    clock("8:59", "60", hot, k=.72)
    cam_(u, 12.0, -.2, lz=2.1)


@sh("u31b")
def _(u, s, d, at):
    studio(GRAY)
    clock("8:59", "59" if s < d * .5 else "00") if s < d * .5 else clock("9:00", "00")
    cam_(u, 12.6, .1)


@sh("u32a")
def _(u, s, d, at):
    studio(BLUE)
    lit(hot, 3.5 + math.sin(s * 8))
    clock("8:59", "60", hot)
    cam_(u, 12.4, .15, push=.12)


@sh("u32b")
def _(u, s, d, at):
    studio(TEAL)
    lev = .35 + .65 * ease(u)
    cup(lev)
    drip(s, lev, .35, n=3)
    cam_(u, 13.8, -.1, z=5, lz=3.2)


@sh("u32c")
def _(u, s, d, at):
    studio(GOLD)
    cup(1 - .98 * ease(u * 1.4))
    num("60", 0, -2.2, 5.6, 1.9, hot)
    cam_(u, 13.2, .1, z=5, lz=3.0)


@sh("u33a")
def _(u, s, d, at):
    space()
    earth((0, 3, 4.2), 3.0, 1 + s * .8)
    lit(hot, 3.5 + math.sin(s * 8))
    num("8:59:60", 0, -3.2, 3.6, 1.15, hot)
    cam_(u, 14.5, .1, lz=2.8)
