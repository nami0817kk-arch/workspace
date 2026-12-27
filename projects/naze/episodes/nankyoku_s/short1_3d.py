"""南極のショート 1 の場面。地球儀の糸・平らな地図の定規の線・飛行機(gcommon.py)を、カメラの回りこみで見せる。"""
_p = SCENE.replace("\\", "/").rsplit("/", 1)[0] + "/gcommon.py"
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"))

_ROUTE = gc(_PA, _BU, 160, 1.02)


def r(u, a, b):
    return a + (b - a) * ease(u)


def G(u, a, b, route=(0, 0), dots=(), plane=None, pole=0, ring=None):
    hide_all()
    show(GLOBE, True)
    if route[1] > 0:
        show(ROUTE, True)
        ROUTE.data.bevel_factor_end = max(.001, r(u, *route))
    for n in dots:
        show(DOT[n], True)
    if pole:
        show(POLE, True)
    if plane is not None:
        f = max(0, min(.999, r(u, *plane)))
        i = int(f * (len(_ROUTE) - 1))
        place(PL, _ROUTE[i], _ROUTE[i + 1] - _ROUTE[i])
        show(PL, True)
    globe_cam(u, a, b)


def F(u, a, b, line=(0, 0), arc=(0, 0), dots=True):
    hide_all()
    show(FM, True)
    for o in FDOT.values():
        show(o, dots)
    if line[1] > 0:
        show(FLAT_LINE, True)
        FLAT_LINE.data.bevel_factor_end = max(.001, r(u, *line))
    if arc[1] > 0:
        show(FLAT_ARC, True)
        FLAT_ARC.data.bevel_factor_end = max(.001, r(u, *arc))
    flat_cam(u, a, b)


def pose(k, u, s, d, at):
    ln = SHOTS[k]["line"]
    ix = sum(1 for x in SHOTS[:k] if x["line"] == ln)
    FN[ln](ix, u, s, d, at)


W_ = (-35, 40, 24, 34)          # 地球儀の全体
PV = (-86, -70, 21, 34)         # 南極点の上から
FN = {
    "s1": lambda i, u, s, d, at: G(u, (-30, 100, 22, 34), (-60, 40, 21, 34), route=(0, 1), dots=("パース", "ブエノスアイレス")),
    "s2": lambda i, u, s, d, at: G(u, (-60, 40, 21, 34), (-85, -40, 20, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s3": lambda i, u, s, d, at: G(u, (-26, 105, 15, 34), (-30, 116, 11.5, 34), dots=("パース",)),
    "s3b": lambda i, u, s, d, at: G(u, (-30, 116, 11.5, 34), (-34, 60, 18, 34), dots=("パース", "ブエノスアイレス")),
    "s4": lambda i, u, s, d, at: G(u, (-26, -45, 15, 34), (-33, -58, 11.5, 34), dots=("ブエノスアイレス",)),
    "s5": lambda i, u, s, d, at: G(u, (-30, 20, 26, 34), (-40, 30, 24, 34), dots=("パース", "ブエノスアイレス")),
    "s6": lambda i, u, s, d, at: F(u, (29, -35, 30, 34), (29, -40, 26, 34), dots=False),
    "s7": lambda i, u, s, d, at: F(u, (29, -40, 26, 34), (29, -40, 25, 34)),
    "s8": lambda i, u, s, d, at: F(u, (29, -40, 25, 34), (29, -38, 25, 34), line=(0, 1)),
    "s9": lambda i, u, s, d, at: F(u, (29, -38, 25, 34), (29, -36, 24, 34), line=(1, 1)),
    "s10": lambda i, u, s, d, at: G(u, (-20, 60, 26, 34), (-40, 30, 24, 34), dots=("パース", "ブエノスアイレス")),
    "s11": lambda i, u, s, d, at: G(u, (-26, 105, 14, 34), (-30, 116, 11.5, 34), dots=("パース",), route=(0, .001)),
    "s12": lambda i, u, s, d, at: G(u, (-45, 140, 16, 34), (-70, 60, 17, 34), dots=("パース", "ブエノスアイレス"), route=(0, 1)),
    "s13": lambda i, u, s, d, at: G(u, (-70, 60, 17, 34), (-80, 20, 16, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1)),
    "s13b": lambda i, u, s, d, at: G(u, (-60, 40, 17, 34), (-75, 30, 16, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1)),
    "s14": lambda i, u, s, d, at: G(u, (-80, 20, 16, 34), (-88, 0, 15, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1)),
    "s15": lambda i, u, s, d, at: G(u, (-88, 0, 15, 34), (-90, 30, 13, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1), pole=1),
    "s16": lambda i, u, s, d, at: G(u, (-75, -40, 16, 34), (-40, -58, 12, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1)),
    "s17": lambda i, u, s, d, at: G(u, (-80, 30, 16, 34), (-86, 28, 13, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1), pole=1),
    "s18": lambda i, u, s, d, at: G(u, (-86, 28, 13, 34), (-89, 28, 11, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1), pole=1),
    "s18b": lambda i, u, s, d, at: G(u, (-89, 28, 11, 34), (-60, -20, 15, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1), pole=1),
    "s19": lambda i, u, s, d, at: G(u, (-80, -10, 22, 34), (-60, 20, 24, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1)),
    "s20": lambda i, u, s, d, at: F(u, (29, -35, 28, 34), (29, -40, 25, 34), line=(1, 1), arc=(0, 1)),
    "s21": lambda i, u, s, d, at: G(u, (-60, 100, 20, 34), (-80, 28, 19, 34), dots=("パース", "ブエノスアイレス"), route=(1, 1), plane=(0, 1)),
    "s22": lambda i, u, s, d, at: F(u, (29, -40, 26, 34), (29, -45, 28, 34), line=(1, 1), arc=(1, 1)),
    "s22b": lambda i, u, s, d, at: G(u, (-20, 60, 24, 34), (-10, 0, 24, 34)),
    "s23": lambda i, u, s, d, at: G(u, (-10, 0, 24, 34), (-10, 100, 22, 34)),
    "s24": lambda i, u, s, d, at: G(u, (-10, 100, 22, 34), (-15, 160, 18, 34)),
    "s25": lambda i, u, s, d, at: F(u, (0, 0, 34, 34), (0, 0, 30, 34), dots=False),
    "s26": lambda i, u, s, d, at: F(u, (0, -30, 30, 34), (0, -40, 28, 34), dots=False),
    "s27": lambda i, u, s, d, at: F(u, (0, -10, 14, 34), (60, -10, 14, 34), dots=False),
    "s28": lambda i, u, s, d, at: F(u, (60, -60, 14, 34), (60, -85, 14, 34), dots=False),
    "s29": lambda i, u, s, d, at: G(u, (-70, 0, 17, 34), (-90, 0, 15, 34)),
    "s30": lambda i, u, s, d, at: F(u, (0, -80, 28, 34), (60, -80, 22, 34), dots=False),
    "s31": lambda i, u, s, d, at: G(u, (-80, 60, 15, 34), (-90, 120, 14, 34)),
    "s32": lambda i, u, s, d, at: G(u, (-90, 120, 14, 34), (-60, 200, 17, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s33": lambda i, u, s, d, at: F(u, (29, -40, 25, 34), (29, -40, 25, 34), line=(1, 1), arc=(1, 1)),
    "s34": lambda i, u, s, d, at: G(u, PV, (-60, 20, 20, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s35": lambda i, u, s, d, at: G(u, (-60, 20, 22, 34), (-85, 0, 20, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s36": lambda i, u, s, d, at: G(u, (-85, 0, 20, 34), (-60, -30, 20, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s36b": lambda i, u, s, d, at: G(u, (-40, 60, 22, 34), (-70, 100, 20, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s37": lambda i, u, s, d, at: G(u, (-60, 100, 19, 34), (-85, 30, 18, 34), route=(1, 1), plane=(0, 1), dots=("パース", "ブエノスアイレス")),
    "s38": lambda i, u, s, d, at: G(u, (-85, 30, 17, 34), (-90, 60, 14, 34), route=(1, 1), pole=1),
    "s39": lambda i, u, s, d, at: G(u, (-90, 60, 14, 34), (-90, 100, 14, 34), route=(1, 1), pole=1),
    "s40": lambda i, u, s, d, at: G(u, (-60, 100, 20, 34), (-40, 140, 24, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s41": lambda i, u, s, d, at: G(u, (-40, 140, 24, 34), (-60, 200, 26, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
    "s42": lambda i, u, s, d, at: G(u, (-60, 200, 26, 34), (-45, 280, 24, 34), route=(1, 1), dots=("パース", "ブエノスアイレス")),
}
