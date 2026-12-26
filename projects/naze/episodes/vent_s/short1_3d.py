"""深海の熱水のショート 1 の場面。海底の煙突・台所のなべ・水槽の泡・海水のブロック・温度計(vcommon.py)を組み合わせる。"""
_p = SCENE.replace("\\", "/").rsplit("/", 1)[0] + "/vcommon.py"
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"))


def cam_(u, p0, p1, q0, q1, lens=34, pw=600):
    e = ease(u)
    look(lerp(p0, p1, e), lerp(q0, q1, e), lens, pw)


def r(u, a, b):
    return a + (b - a) * u


def st_sea(s, u, amt=1.0, clear=0.0, cam=None, h=14.0, therm_=None, sub_=None, col_=None, dark=1.0):
    sky((.004, .02, .07))
    sea(True)
    glow.data.color = (1, .45, .15)
    smoke(s, amt, h=h, clear_h=clear, dark=dark) if amt > 0 else smoke_off()
    if therm_ is not None:
        therm((3.4, -3.0, .4), therm_, 0, s)
    if sub_ is not None:
        sub(*sub_)
    if col_ is not None:
        column(col_, CH_H + 1.6 + 2.0, 4.4)
    cam_(u, *cam)


def st_kit(s, u, pots=(1,), lid=0.0, stm=0.0, th=None, cam=None, valve=0.0, boil=0.0, arrows=0.0):
    sky((.05, .04, .035))
    kitchen(True)
    glow.data.color, glow.location, glow.data.energy = (1, .85, .65), (0, -4, 10), 1500
    show(POT1, 1 in pots)
    show(POT2, 2 in pots)
    POT1.location, POT2.location = ((-3.2, 0, 0) if len(pots) > 1 else (0, 0, 0)), ((3.2, 0, 0) if len(pots) > 1 else (0, 0, 0))
    LID1.location, LID2.location = (0, 0, 0), (0, 0, 4.0 * (1 - lid))
    VALVE.location = (0, 0, 3.6 + .06 * math.sin(s * 40) * valve)
    for pp, ok in ((POT1, 1 in pots), (POT2, 2 in pots)):
        if ok and stm > .02:
            steam((pp.location[0], pp.location[1], 2.2), s, stm)
    if boil > .02:
        bubbles((POT1.location[0], POT1.location[1], 2.0), s, 20, .9)
    if th is not None:
        therm((-6.4 if len(pots) > 1 else -4.6, 0, 0), th, 0, s)
    cam_(u, *cam)


def st_tank(s, u, size=1.0, alpha=.7, n=0, grow=1.0, arrows=0.0, cam=None, pw=600):
    sky((.01, .03, .08))
    glow.data.color, glow.location, glow.data.energy = (.8, .9, 1.0), (0, -5, 8), 1000
    tank(True, s, size, alpha, n, grow)
    if arrows > .02:
        arrows_in((0, 0, 3.3), 1.9 * size + 1.0, arrows, 8)
    cam_(u, *cam)


def st_col(s, u, n, cam, ppl=0.0, pot=False, plate=1.0, z0=0.1, sx=5.0):
    sky((.004, .02, .07))
    show(FOG, True)
    glow.data.color, glow.location, glow.data.energy = (.7, .85, 1.0), (0, -6, 10), 1200
    show(PLATE, plate > .02)
    PLATE.scale = (sx / 5.0 * 3.2, sx / 5.0 * 3.2, 1) if False else (1, 1, 1)
    column(n, z0, sx)
    for i, e in enumerate(PPL):
        f = min(max(ppl - i, 0), 1)
        show(e, f > .02)
        e.location = (-2.2 + 1.1 * i, -1.6, .2 + (1 - ease(f)) * 7)
    if pot:
        show(POT2, True)
        POT2.location = (-6.5, -1, 0)
        LID2.location = (0, 0, 0)
    cam_(u, *cam)


def st_th(s, u, level, cam, tank_=False, col_=None, melt=0.0, marker=True):
    sky((.01, .02, .05))
    show(FOG, True)
    glow.data.color, glow.location, glow.data.energy = (.9, .9, 1.0), (0, -6, 9), 1300
    therm((-2.4, 0, .2), level, melt, s)
    if col_ is not None:
        show(PLATE, True)
        column(col_, .1, 3.0)
        for o in BLK:
            o.location.x += 3.2
        PLATE.location = (3.2, 0, .1)
    cam_(u, *cam)


def pose(k, u, s, d, at):
    reset_all()
    for o in (TANK, BIGB):
        show(o, False)
    ln = SHOTS[k]["line"]
    ix = sum(1 for x in SHOTS[:k] if x["line"] == ln)
    FN[ln](ix, u, s, d, at)


def A_(*a):
    return a


FN = {
    "u1": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((3, -22, 1.6), (0, -15, 6), (0, 0, 6), (0, 0, 12), 30, 700)),
    "u2": lambda i, u, s, d, at: st_sea(s, u, 1.0, 5, therm_=r(u, .05, .98), cam=((6.5, -9, 3), (5, -8, 5), (1.5, 0, 5), (0.5, 0, 6), 36, 520)),
    "u3": lambda i, u, s, d, at: st_kit(s, u, (1,), 0, 1.0, .25, boil=1, cam=((0, -12, 5), (1, -10, 4.5), (0, 0, 2.5), (0, 0, 3), 34, 800)),
    "u4": lambda i, u, s, d, at: (st_kit(s, u, (1,), 0, 1.0, .25, boil=1, cam=((0, -12, 5), (0, -9, 4), (0, 0, 2.5), (0, 0, 3), 34, 800)) if i == 0 else st_sea(s, u, .6, 99, cam=((6, -16, 5), (3, -12, 6), (0, 0, 6), (0, 0, 7), 32, 700), therm_=.98)),
    "u5": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((9, -20, 7), (3, -26, 9), (0, 0, 7), (0, 0, 8), 28, 700)),
    "u6": lambda i, u, s, d, at: st_kit(s, u, (1, 2), 0, 0, cam=((-2, -14, 6), (4, -14, 5), (0, 0, 2), (0, 0, 2), 34, 900)),
    "u7": lambda i, u, s, d, at: st_kit(s, u, (2,), 1.0, 0, valve=1, cam=((5, -8, 3.5), (2, -9, 4.5), (0, 0, 2.5), (0, 0, 3.2), 36, 700)),
    "u8": lambda i, u, s, d, at: st_kit(s, u, (1,), 0, 1.0, .25, boil=1, cam=((-4, -9, 4), (1, -10, 5), (-3.4, 0, 2.5), (0, 0, 3), 34, 800)),
    "u9": lambda i, u, s, d, at: st_kit(s, u, (2,), min(1, u * 1.5), 0, cam=((6, -9, 6), (0, -10, 5), (0, 0, 2.5), (0, 0, 3), 34, 800)),
    "u10": lambda i, u, s, d, at: st_kit(s, u, (2,), 1.0, r(u, 0, 1), valve=r(u, 0, 1), cam=((0, -9, 4), (-1, -7, 4.8), (0, 0, 3), (0, 0, 3.4), 36, 800)),
    "u11": lambda i, u, s, d, at: st_tank(s, u, 0, .7, n=r(u, 4, 24) // 1, grow=.8, cam=((0, -13, 3.6), (1, -11, 3.6), (0, 0, 3), (0, 0, 3.2), 34, 700)),
    "u12": lambda i, u, s, d, at: st_tank(s, u, r(u, .45, 1.6), .7, grow=1.0, cam=((3, -12, 4), (-2, -10, 3.5), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u13": lambda i, u, s, d, at: st_tank(s, u, 1.5 if i == 0 else r(u, 1.5, .55), .7, arrows=(r(u, .1, 1) if i == 0 else 1), cam=((0, -12, 4.5), (2, -11, 3.5), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u14": lambda i, u, s, d, at: st_kit(s, u, (2,), 1.0, 0, th=r(u, .25, .32), cam=((-1, -11, 4.5), (0, -9, 4.5), (-2, 0, 3), (0, 0, 3), 36, 900)),
    "u15": lambda i, u, s, d, at: st_kit(s, u, (2,), 1.0, .2, th=.33, valve=.5, cam=((-5, -10, 3), (-3.5, -9, 4.5), (-3, 0, 3), (-2, 0, 4), 36, 900)),
    "u16": lambda i, u, s, d, at: st_kit(s, u, (2,), 1.0, .25, valve=1, cam=((6, -9, 5), (-4, -10, 5), (0, 0, 3), (0, 0, 3), 34, 800)),
    "u17": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((12, -34, 24), (2, -16, 7), (0, 0, 4), (0, 0, 6), 32, 800)),
    "u18": lambda i, u, s, d, at: st_sea(s, u, 0.0, cam=((3, -10, 9), (-1, -8, 9), (0, 0, 6), (0, 0, 5.6), 40, 600)),
    "u19": lambda i, u, s, d, at: st_col(s, u, r(u, 2, 7), cam=((6, -16, 2), (4, -18, 8), (0, 0, 4), (0, 0, 9), 32, 700)),
    "u20": lambda i, u, s, d, at: st_col(s, u, 9, cam=((4, -22, 10), (0, -26, 12), (0, 0, 8), (0, 0, 10), 34, 800)),
    "u21": lambda i, u, s, d, at: st_col(s, u, r(u, 1, 8), cam=((5, -22, 6), (2, -26, 9), (0, 0, 5), (0, 0, 9), 34, 800)),
    "u22": lambda i, u, s, d, at: st_col(s, u, r(u, 8, 11), cam=((3, -26, 12), (3, -34, 14), (0, 0, 8), (0, 0, 10), 34, 900)),
    "u23": lambda i, u, s, d, at: st_col(s, u, r(u, 11, 14), cam=((3, -34, 14), (4, -44, 16), (0, 0, 10), (0, 0, 11), 34, 1000)),
    "u24": lambda i, u, s, d, at: st_col(s, u, 14, pot=True, cam=((-4, -32, 6), (-2, -40, 9), (-3, 0, 3), (-1, 0, 8), 34, 1000)),
    "u25": lambda i, u, s, d, at: st_col(s, u, 14, cam=((3, -8, 2.2), (1.5, -6, 1.2), (0, 0, 1.0), (0, 0, .5), 36, 500)),
    "u26": lambda i, u, s, d, at: st_col(s, u, 0, ppl=r(u, 0, 5.5), cam=((0, -9, 3), (1, -8, 3.5), (0, 0, 1.5), (0, 0, 2), 34, 700)),
    "u27": lambda i, u, s, d, at: st_tank(s, u, .5, .7, n=10, grow=.1, arrows=1, cam=((2, -11, 4), (0, -9, 3.5), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u28": lambda i, u, s, d, at: (st_th(s, u, .25, cam=((0, -9, 3), (-1, -8, 3), (-2.4, 0, 3), (-2.4, 0, 3), 34, 700)) if i == 0 else st_th(s, u, r(u, .25, .3), cam=((-1, -10, 3), (0, -7, 3), (-2.4, 0, 3), (-2.4, 0, 3), 34, 700))),
    "u29": lambda i, u, s, d, at: st_th(s, u, .25, cam=((0, -9, 1), (-1, -8, 1.5), (-2.4, 0, 1.5), (-2.4, 0, 1.0), 34, 700)),
    "u30": lambda i, u, s, d, at: st_th(s, u, r(u, .25, .78), cam=((1, -9, 4), (0, -9, 5), (-2.4, 0, 3), (-2.4, 0, 3.5), 34, 700)),
    "u31": lambda i, u, s, d, at: st_th(s, u, r(u, .78, .92), cam=((1, -9, 5), (0, -9, 6), (-2.4, 0, 4), (-2.4, 0, 5), 34, 700)),
    "u32": lambda i, u, s, d, at: st_th(s, u, .92, col_=r(u, 8, 12), cam=((2, -16, 6), (3, -20, 8), (0, 0, 4), (0, 0, 6), 34, 900)),
    "u33": lambda i, u, s, d, at: st_th(s, u, .92, col_=13, cam=((3, -22, 8), (3, -24, 10), (0, 0, 6), (0, 0, 8), 34, 900)),
    "u34": lambda i, u, s, d, at: st_th(s, u, r(u, .92, .935), cam=((-1, -7, 5), (-2, -5, 5.6), (-2.4, 0, 5.4), (-2.4, 0, 5.6), 36, 700)),
    "u35": lambda i, u, s, d, at: st_tank(s, u, 1.1, .7, grow=1.0, cam=((3, -12, 4), (0, -9, 3.5), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u36": lambda i, u, s, d, at: st_tank(s, u, 1.1, r(u, .7, .45), grow=.6, cam=((0, -11, 3.5), (-2, -10, 3.5), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u37": lambda i, u, s, d, at: st_tank(s, u, 1.1, r(u, .45, .18), grow=.4, cam=((-2, -10, 3.5), (2, -10, 4), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u38": lambda i, u, s, d, at: st_tank(s, u, 1.1, r(u, .18, 0), grow=.2, cam=((2, -10, 4), (0, -9, 3.5), (0, 0, 3), (0, 0, 3), 34, 700)),
    "u39": lambda i, u, s, d, at: st_sea(s, u, .8, 99, cam=((-6, -14, 3), (4, -14, 5), (0, 0, 6), (0, 0, 8), 32, 700)),
    "u40": lambda i, u, s, d, at: st_th(s, u, r(u, .94, .98), cam=((-1, -8, 5.5), (-2.4, -6, 5.5), (-2.4, 0, 5.8), (-2.4, 0, 5.8), 36, 700)),
    "u41": lambda i, u, s, d, at: st_col(s, u, 14, cam=((3, -44, 16), (2, -36, 14), (0, 0, 11), (0, 0, 9), 34, 1000)),
    "u42": lambda i, u, s, d, at: st_sea(s, u, .7, 99, therm_=.99, sub_=((r(u, -12, -7), -6, 5.6), 0.15, 1.0), cam=((-3, -17, 6), (-1, -15, 6), (-5, -3, 5.5), (-3, 0, 5.8), 32, 800)),
    "u43": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, col_=r(u, 3, 9), cam=((5, -24, 12), (3, -30, 14), (0, 0, 8), (0, 0, 9), 32, 900)),
    "u44": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, col_=9, cam=((4, -22, 12), (3, -16, 10), (0, 0, 9), (0, 0, 8), 34, 900)),
    "u45": lambda i, u, s, d, at: st_sea(s, u, .9, 4.0, cam=((-4, -12, 5), (3, -12, 7), (0, 0, 7), (0, 0, 9), 34, 750)),
    "u46": lambda i, u, s, d, at: st_sea(s, u, 1.0, r(u, 1.5, 4), cam=((6, -14, 4), (-5, -14, 6), (0, 0, 7), (0, 0, 9), 32, 750)),
    "u47": lambda i, u, s, d, at: st_kit(s, u, (2,), 1.0, .6, valve=1, cam=((3, -8, 5), (1, -7, 4.5), (0, 0, 3.4), (0, 0, 3.8), 34, 800)),
    "u48": lambda i, u, s, d, at: st_sea(s, u, 1.0, 0, cam=((2, -16, 2), (4, -30, 22), (0, 0, 6), (0, 0, 8), 32, 900)),
}
