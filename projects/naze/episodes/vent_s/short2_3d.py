"""深海の熱水のショート 2 の場面。海底の煙突・地下の水の道・冷たい海水と出会う所・粒の積もり・潜水艇と温度計(vcommon.py)。"""
_p = SCENE.replace("\\", "/").rsplit("/", 1)[0] + "/vcommon.py"
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"))

M_BLUE = flat("coldw", (.25, .55, 1.0), .2, 0, 2.0)
M_GOLD = flat("metal", (1, .72, .18), .25, 1.0, 1.5)
M_ZN = flat("zinc", (.7, .78, .9), .25, 1.0, .8)
M_CU = flat("copper", (.95, .45, .2), .25, 1.0, 1.0)
M_FE = flat("iron", (.55, .22, .15), .3, 1.0, .6)
# 地下の断面(岩の板・熱い所・水の道の粒)
UND = box((0, 1.2, 4), (22, 2.0, 14), ROCK, .05)
MAG = box((0.5, 0.0, -2.4), (8, .5, 2.6), flat("mag", (1, .2, .03), .5, 0, 2.2), .4)
PATH = [(-9, 9), (-7.5, 4), (-4, -.5), (-1, -2.2), (2, -1.0), (2.4, 3), (1.2, 7), (.6, 10)]
FLW = []
for _k in range(46):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.32)
    _o = bpy.context.object
    _o.data.materials.append(M_BLUE)
    FLW.append((_o, _k / 46))
FLK = []
for _k in range(18):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.14)
    _o = bpy.context.object
    _o.data.materials.append(M_GOLD)
    FLK.append((_o, random.random()))
CRUST = cyl((0, 0, CH_H / 2), 1.62, CH_H, M_BLK, 36, .68)
EXT = cyl((0, 0, CH_H + 1), .60, 2.0, M_BLK, 24, .46)
SET = []
for _k in range(40):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.2)
    _o = bpy.context.object
    _o.data.materials.append(M_BLK)
    SET.append((_o, random.random(), random.uniform(0, 6.28), random.uniform(.7, 1.5)))
MET = []
for _k, _m in enumerate((M_ZN, M_CU, M_FE)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.55)
    _o = bpy.context.object
    _o.data.materials.append(_m)
    MET.append(_o)


def pth(u):
    n = len(PATH) - 1
    i = min(int(u * n), n - 1)
    f = u * n - i
    return (PATH[i][0] + (PATH[i + 1][0] - PATH[i][0]) * f, PATH[i][1] + (PATH[i + 1][1] - PATH[i][1]) * f)


def under(s, metal=0.0, hot=1.0):
    show(UND, True)
    show(MAG, hot > .02)
    glow.data.color, glow.location, glow.data.energy = (1, .35, .08), (.5, -3, -2), 900 * hot
    for o, ph in FLW:
        u = (s * .12 + ph) % 1
        x, z = pth(u)
        o.hide_render = False
        o.location = (x, -.15, z)
        o.data.materials[0] = M_BLUE if u < .38 else M_RED
    for o, ph in FLK:
        o.hide_render = metal < .02
        if metal > .02:
            u = .5 + ((s * .12 + ph) % 1) * .5
            x, z = pth(min(u, .99))
            o.location = (x + .25 * math.sin(s * 5 + ph * 9), -.3, z)
            o.scale = (metal,) * 3


def under_off():
    for o in (UND, MAG):
        show(o, False)
    for o, _ in FLW + FLK:
        o.hide_render = True


def sets(s, amount):
    """煙突のまわりへ降って積もる黒い粒。"""
    for o, ph, an, sp in SET:
        t = (s * .5 * sp + ph) % 1
        o.hide_render = amount < .02 or ph > amount
        if not o.hide_render:
            r_ = 1.0 + .5 * math.sin(an * 3)
            z = CH_H * (.85 - .75 * (1 - (1 - t) ** 2) * 1.0) + 1.0 if t < .8 else CH_H * (.1 + .6 * ph)
            o.location = (r_ * math.cos(an) * 1.1, r_ * math.sin(an) * 1.1 - .1, max(z, .15))


def mets(s, on):
    for i, o in enumerate(MET):
        show(o, on > .02)
        if on > .02:
            a = s * .9 + i * 2.1
            o.location = (2.6 * math.cos(a), 2.6 * math.sin(a) - 1.0, CH_H + 3.2 + .6 * math.sin(s * 2 + i))
            o.scale = (on,) * 3


def cam_(u, p0, p1, q0, q1, lens=34, pw=600):
    e = ease(u)
    look(lerp(p0, p1, e), lerp(q0, q1, e), lens, pw)


def r(u, a, b):
    return a + (b - a) * u


def st_sea(s, u, amt=1.0, clear=0.0, cam=None, h=14.0, th=None, sub_=None, arr=0.0, crust=0.0, ext=0.0, st_=0.0, met=0.0, nochim=False, col_=None, dark=1.0, thmelt=0.0, thb=None):
    sky((.004, .02, .07))
    sea(True)
    if nochim:
        show(CHIM, False)
    glow.data.color = (1, .45, .15)
    smoke(s, amt, h=h, clear_h=clear, dark=dark) if amt > 0 else smoke_off()
    if th is not None:
        therm(thb or (3.4, -3.0, .4), th, thmelt, s)
    if sub_ is not None:
        sub(*sub_)
    if arr > .02:
        arrows_in((0, 0, CH_H + 1.6), 2.4, arr, 8)
    for o, v in ((CRUST, crust), (EXT, ext)):
        show(o, v > .02)
    CRUST.scale = (1, 1, max(crust, .01))
    CRUST.location = (0, 0, CH_H / 2 * max(crust, .01) - (1 - max(crust, .01)) * 0 + .0)
    EXT.scale = (1, 1, max(ext, .01))
    EXT.location = (0, 0, CH_H + ext)
    sets(s, st_)
    mets(s, met)
    if col_ is not None:
        column(col_, CH_H + 1.6 + 2.0, 4.4)
    cam_(u, *cam)


def st_und(s, u, cam, metal=0.0, hot=1.0):
    sky((.01, .01, .02))
    glow.data.color = (1, .35, .1)
    under(s, metal, hot)
    cam_(u, *cam)


def pose(k, u, s, d, at):
    reset_all()
    under_off()
    for o in (CRUST, EXT):
        show(o, False)
    for o, *_ in SET:
        o.hide_render = True
    for o in MET:
        show(o, False)
    ln = SHOTS[k]["line"]
    ix = sum(1 for x in SHOTS[:k] if x["line"] == ln)
    FN[ln](ix, u, s, d, at)


FN = {
    "v1": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((3, -22, 1.6), (0, -15, 6), (0, 0, 6), (0, 0, 12), 30, 700)),
    "v2": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((8, -14, 8), (4, -12, 10), (0, 0, 9), (0, 0, 11), 32, 700)),
    "v3": lambda i, u, s, d, at: st_sea(s, u, 0.4, 0, cam=((-3, -9, 6), (1, -9, 6.5), (0, 0, 6), (0, 0, 6.5), 36, 650)),
    "v3b": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((2, -8, 9), (1, -5.5, 10), (0, 0, 10), (0, 0, 10.5), 38, 650)),
    "v4": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((-5, -16, 8), (5, -16, 8), (0, 0, 9), (0, 0, 10), 32, 700)),
    "v5": lambda i, u, s, d, at: st_sea(s, u, .8, 99, cam=((4, -10, 6), (2, -8, 8), (0, 0, 8), (0, 0, 9), 36, 650)),
    "v6": lambda i, u, s, d, at: st_sea(s, u, .7, 99, cam=((1.5, -6, 7.4), (.8, -3.5, 8), (0, 0, 8), (0, 0, 9), 40, 550)),
    "v7": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=r(u, .05, .98), cam=((6, -9, 4.5), (5, -8, 6), (1.5, 0, 6), (1, 0, 7), 34, 600)),
    "v8": lambda i, u, s, d, at: st_und(s, u, ((0, -24, 5), (0, -20, 3), (0, 0, 4), (0, 0, 2), 34, 900)),
    "v8b": lambda i, u, s, d, at: st_und(s, u, ((-4, -16, 2), (2, -14, 1), (0, 0, 1), (1, 0, 0), 34, 900)),
    "v9": lambda i, u, s, d, at: st_und(s, u, ((-2, -14, 4), (2, -14, 5), (0, 0, 2), (1, 0, 4), 34, 900), metal=r(u, .2, 1)),
    "v10": lambda i, u, s, d, at: st_und(s, u, ((3, -14, 2), (3, -15, 9), (1, 0, 3), (1, 0, 9), 34, 900), metal=1.0),
    "v11": lambda i, u, s, d, at: (st_sea(s, u, .8, 99, cam=((-4, -12, 7), (-2, -10, 8), (0, 0, 7), (0, 0, 8), 34, 700), met=1) if i == 0 else st_sea(s, u, 1.0, 1.5, arr=r(u, .2, 1), cam=((5, -12, 9), (3, -10, 9), (0, 0, 8), (0, 0, 8), 34, 700))),
    "v12": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.5, th=r(u, .98, .15), arr=1, thb=(3.4, -2.6, CH_H + .5), cam=((6, -10, 8), (5, -9, 9), (1, 0, 8), (1, 0, 8.5), 34, 700)),
    "v12b": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.5, th=r(u, .15, .02), arr=1, thb=(3.4, -2.6, CH_H + .5), cam=((5, -9, 9), (6, -11, 10), (1, 0, 8.5), (1, 0, 9), 34, 700)),
    "v13": lambda i, u, s, d, at: st_sea(s, u, .9, 2.4, arr=.5, cam=((-3, -9, 9.5), (2, -9, 10), (0, 0, 9), (0, 0, 10), 36, 700), met=r(u, 1, 0)),
    "v14": lambda i, u, s, d, at: st_sea(s, u, 1.0, r(u, 4, 1.0), cam=((1.5, -5, 9), (.5, -4, 9.6), (0, 0, 9), (0, 0, 9.6), 40, 600)),
    "v15": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, h=16, cam=((-6, -18, 6), (-2, -22, 10), (0, 0, 10), (0, 0, 12), 30, 800)),
    "v16": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, h=16, cam=((12, -20, 8), (-6, -22, 8), (3, 0, 10), (2, 0, 10), 32, 800)),
    "v17": lambda i, u, s, d, at: st_sea(s, u, .6, 0, st_=1.0, cam=((4, -9, 4), (2, -8, 5), (0, 0, 4), (0, 0, 5), 34, 650)),
    "v18": lambda i, u, s, d, at: st_sea(s, u, .6, 0, st_=1.0, crust=r(u, .1, 1), cam=((-5, -9, 3), (4, -9, 4), (0, 0, 3), (0, 0, 4), 34, 650)),
    "v19": lambda i, u, s, d, at: st_sea(s, u, .8, 0, crust=1, ext=r(u, .1, 2.0), cam=((4, -9, 7), (3, -7, 9), (0, 0, 7), (0, 0, 9), 34, 650)),
    "v20": lambda i, u, s, d, at: st_sea(s, u, .6, 0, crust=1, ext=2, met=1, cam=((7, -9, 6), (-5, -9, 7), (0, 0, 7), (0, 0, 8), 34, 700)),
    "v20b": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, h=18, cam=((0, -26, 6), (2, -30, 10), (2, 0, 12), (3, 0, 13), 28, 800)),
    "v21": lambda i, u, s, d, at: st_sea(s, u, .8, 0, crust=1, ext=2, sub_=((r(u, -16, -9), -7, 6.5), 0.4, 1.0), cam=((-6, -22, 7), (-4, -20, 8), (-9, -4, 6.5), (-6, 0, 7), 32, 900)),
    "v22": lambda i, u, s, d, at: st_sea(s, u, .8, 0, crust=1, ext=2, sub_=((-8, -6, 6.5), .5, 1.0), cam=((-2, -14, 8), (-4, -12, 8), (-8, -4, 6.5), (-7, -3, 6.5), 34, 900)),
    "v23": lambda i, u, s, d, at: st_sea(s, u, .35, 99, h=3, nochim=True, cam=((6, -12, 2.5), (-4, -11, 2.0), (0, 0, 1.5), (0, 0, 1.0), 34, 700)),
    "v24": lambda i, u, s, d, at: st_sea(s, u, .35, 99, h=3, nochim=True, th=.03, thb=(2.5, -3.0, .4), cam=((5, -9, 2), (4, -7, 2.5), (2.5, 0, 2), (2.5, 0, 2.5), 36, 650)),
    "v25": lambda i, u, s, d, at: st_sea(s, u, 0, cam=((-14, -26, 10), (-8, -20, 8), (-3, 0, 5), (-3, 0, 6), 30, 800), sub_=((-11, -8, 6), .5, 1.0)),
    "v26": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=.9, thb=(r(u, -4.5, 1.8), -1.2, CH_H + 1.2), sub_=((-7, -4, CH_H + 1.4), .3, 1.0), cam=((-3, -14, 9), (-1, -12, 9), (-3, 0, 8), (0, 0, 8), 34, 900)),
    "v27": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=.9, thmelt=r(u, 0, 1.0), thb=(1.8, -1.2, CH_H + 1.2), cam=((4, -7, 9), (3, -6, 9), (1.8, 0, 8.5), (1.8, 0, 8), 36, 700)),
    "v28": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=r(u, .02, .88), thb=(1.8, -1.2, CH_H + 1.2), cam=((4, -8, 8), (3, -6, 9.5), (1.8, 0, 8.5), (1.8, 0, 9.5), 36, 700)),
    "v29": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=.88, thb=(1.8, -1.2, CH_H + 1.2), cam=((3, -6, 10), (2.6, -5, 10.5), (1.8, 0, 10), (1.8, 0, 10.2), 40, 600)),
    "v30": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=r(u, .88, .95), thb=(1.8, -1.2, CH_H + 1.2), cam=((2.6, -5, 10.5), (3, -6, 11), (1.8, 0, 10.2), (1.8, 0, 11), 40, 600)),
    "v31": lambda i, u, s, d, at: st_sea(s, u, .7, 99, th=r(u, .02, .88), thb=(1.8, -1.2, CH_H + 1.2), cam=((6, -12, 3), (4, -9, 9), (1.8, 0, 3), (1.8, 0, 9), 34, 800)),
    "v32": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((9, -20, 7), (3, -26, 9), (0, 0, 7), (0, 0, 8), 28, 700)),
    "v33": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, col_=r(u, 3, 10), cam=((5, -24, 12), (3, -30, 14), (0, 0, 8), (0, 0, 9), 32, 900)),
    "v34": lambda i, u, s, d, at: st_sea(s, u, .9, 99, met=1, cam=((-4, -12, 6), (3, -12, 8), (0, 0, 8), (0, 0, 9), 34, 750)),
    "v35": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.8, arr=1, crust=1, ext=2, cam=((6, -14, 7), (-5, -14, 9), (0, 0, 8), (0, 0, 9), 32, 800)),
    "v35b": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.8, crust=1, ext=2, arr=r(u, 1, .4), cam=((-5, -13, 8), (4, -13, 8), (0, 0, 8), (0, 0, 9), 32, 800)),
    "v35c": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.8, crust=1, ext=2, cam=((4, -12, 7), (-3, -11, 8), (0, 0, 8), (0, 0, 9), 32, 800)),
    "v36": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.8, crust=1, ext=2, sub_=((-9, -9, 7), .5, 1.0), cam=((-3, -18, 6), (2, -20, 8), (-2, 0, 7), (0, 0, 9), 30, 900)),
    "v37": lambda i, u, s, d, at: st_sea(s, u, 1.0, 1.8, crust=1, ext=2, cam=((2, -16, 2), (4, -30, 22), (0, 0, 6), (0, 0, 9), 32, 900)),
}
