"""南極のショート 2 の場面。地球儀の上に、空港と、5時間半で届く輪(gcommon.py)を置き、パース―ブエノスアイレスの糸を重ねる。"""
_p = SCENE.replace("\\", "/").rsplit("/", 1)[0] + "/gcommon.py"
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"))

RC = ["ウシュアイア", "ホバート", "クライストチャーチ", "パース", "ケープタウン", "フォークランド"]
AD = {n: dot("ad_" + n, P(*CITY[n], 1.012), .14, (1, 1, 1)) for n in RC}
FAR = dot("far", P(-81.47, 89.61, 1.012), .2, RED_)
ICE = dot("ice", P(-79.77, -83.32, 1.012), .2, CYAN_)
_ROUTE = gc(_PA, _BU, 160, 1.02)


def r(u, a, b):
    return a + (b - a) * ease(u)


def G(u, a, b, ap=(), km=(0, 0), route=0, far=0, ice=0, plane=None):
    hide_all()
    for o in list(AD.values()) + [FAR, ICE]:
        show(o, False)
    show(GLOBE, True)
    for n in ap:
        show(AD[n], True)
    k = r(u, *km) if isinstance(km, tuple) else km
    rings(list(ap) if k > 30 else [], k)
    if route:
        show(ROUTE, True)
    if far:
        show(FAR, True)
    if ice:
        show(ICE, True)
    if plane is not None:
        f = max(0, min(.999, r(u, *plane)))
        i = int(f * (len(_ROUTE) - 1))
        place(PL, _ROUTE[i], _ROUTE[i + 1] - _ROUTE[i])
        show(PL, True)
    globe_cam(u, a, b)


def pose(k, u, s, d, at):
    ln = SHOTS[k]["line"]
    ix = sum(1 for x in SHOTS[:k] if x["line"] == ln)
    FN[ln](ix, u, s, d, at)


ALL = tuple(RC)
KM = 3850
V = lambda la, lo, dd=17: (la, lo, dd, 34)   # noqa: E731
FN = {
    "t1": lambda i, u, s, d, at: G(u, V(-20, 130, 24), V(-30, 100, 20), plane=(.1, .5), route=1),
    "t2": lambda i, u, s, d, at: G(u, V(-30, 100, 20), V(-50, 40, 22), plane=(.5, .9), route=1),
    "t3": lambda i, u, s, d, at: G(u, V(-60, 40, 22), V(-88, 0, 18), plane=(.4, .6), route=1),
    "t4": lambda i, u, s, d, at: G(u, V(-88, 0, 18), V(-60, -60, 22), route=1),
    "t5": lambda i, u, s, d, at: G(u, V(-30, 60, 26), V(-30, 20, 24)),
    "t6": lambda i, u, s, d, at: G(u, V(-30, 20, 24), V(-35, -20, 22)),
    "t7": lambda i, u, s, d, at: G(u, V(-35, 100, 22), V(-45, 150, 20), ap=("パース",), km=(0, 1100)),
    "t8": lambda i, u, s, d, at: G(u, V(-45, 150, 20), V(-50, 120, 22), ap=("パース",), km=(1100, 2600)),
    "t9": lambda i, u, s, d, at: G(u, V(-50, 120, 22), V(-60, 100, 22), ap=("パース",), km=(2600, KM)),
    "t10": lambda i, u, s, d, at: G(u, V(-60, 100, 22), V(-70, 100, 21), ap=("パース",), km=KM),
    "t11": lambda i, u, s, d, at: G(u, V(-70, 100, 21), V(-80, 100, 21), ap=("パース",), km=KM),
    "t12": lambda i, u, s, d, at: G(u, V(-50, 150, 28), V(-70, 60, 26), ap=ALL),
    "t13": lambda i, u, s, d, at: G(u, V(-45, -90, 16), V(-54, -68, 11), ap=("ウシュアイア",)),
    "t14": lambda i, u, s, d, at: G(u, V(-35, 130, 16), V(-43, 147, 11), ap=("ホバート",)),
    "t15": lambda i, u, s, d, at: G(u, V(-35, 160, 16), V(-43, 172, 11), ap=("クライストチャーチ",)),
    "t16": lambda i, u, s, d, at: G(u, V(-25, 105, 16), V(-32, 116, 11), ap=("パース",)),
    "t17": lambda i, u, s, d, at: G(u, V(-25, 8, 16), V(-34, 18, 11), ap=("ケープタウン",)),
    "t18": lambda i, u, s, d, at: G(u, V(-60, 60, 26), V(-90, 60, 24), ap=ALL, km=(0, KM)),
    "t19": lambda i, u, s, d, at: G(u, V(-90, 60, 24), V(-70, 130, 22), ap=ALL, km=KM),
    "t19b": lambda i, u, s, d, at: G(u, V(-70, 130, 22), V(-75, 170, 21), ap=ALL, km=KM),
    "t20": lambda i, u, s, d, at: G(u, V(-70, 130, 22), V(-80, 200, 22), ap=ALL, km=KM),
    "t21": lambda i, u, s, d, at: G(u, V(-80, 200, 22), V(-60, 280, 22), ap=ALL, km=KM),
    "t22": lambda i, u, s, d, at: G(u, V(-60, 280, 22), V(-90, 0, 20), ap=ALL, km=KM),
    "t23": lambda i, u, s, d, at: G(u, V(-90, 0, 20), V(-90, 60, 16), ap=ALL, km=KM),
    "t24": lambda i, u, s, d, at: G(u, V(-90, 60, 16), V(-86, 30, 17), ap=ALL, km=KM, route=1),
    "t25": lambda i, u, s, d, at: G(u, V(-86, 30, 17), V(-84, 90, 13), ap=ALL, km=KM, route=1, far=1),
    "t26": lambda i, u, s, d, at: G(u, V(-84, 90, 13), V(-88, 90, 12), ap=ALL, km=KM, route=1, far=1),
    "t27": lambda i, u, s, d, at: G(u, V(-88, 90, 12), V(-70, 60, 17), ap=ALL, km=KM, route=1, far=1),
    "t27b": lambda i, u, s, d, at: G(u, V(-70, 60, 17), V(-80, 20, 17), ap=ALL, km=KM, route=1, far=1),
    "t28": lambda i, u, s, d, at: G(u, V(-70, -60, 22), V(-80, -80, 15), ap=ALL, km=KM),
    "t29": lambda i, u, s, d, at: G(u, V(-80, -80, 15), V(-79, -83, 10.5), ap=ALL, km=KM, ice=1),
    "t30": lambda i, u, s, d, at: G(u, V(-79, -83, 10.5), V(-70, -83, 12), ap=ALL, km=KM, ice=1),
    "t31": lambda i, u, s, d, at: G(u, V(-70, -83, 12), V(-79, -83, 10.5), ap=ALL, km=KM, ice=1),
    "t32": lambda i, u, s, d, at: G(u, V(-79, -83, 10.5), V(-85, -40, 15), ap=ALL, km=KM, ice=1),
    "t33": lambda i, u, s, d, at: G(u, V(-85, -40, 15), V(-80, 0, 17), ap=ALL, km=KM, ice=1, route=1),
    "t34": lambda i, u, s, d, at: G(u, V(-80, 0, 17), V(-70, 40, 19), ap=ALL, km=KM, ice=1, route=1),
    "t35": lambda i, u, s, d, at: G(u, V(-70, 40, 19), V(-80, 90, 18), ap=ALL, km=KM, route=1, far=1),
    "t36": lambda i, u, s, d, at: G(u, V(-80, 90, 18), V(-88, 60, 17), ap=ALL, km=KM, route=1, far=1),
    "t37": lambda i, u, s, d, at: G(u, V(-88, 60, 17), V(-60, 100, 22), route=1),
    "t38": lambda i, u, s, d, at: G(u, V(-60, 100, 22), V(-90, 100, 21), ap=ALL, km=KM, route=1, far=1),
    "t39": lambda i, u, s, d, at: G(u, V(-90, 100, 21), V(-60, 180, 24), ap=ALL, km=KM, route=1, far=1),
    "t40": lambda i, u, s, d, at: G(u, V(-60, 180, 24), V(-40, 260, 26), ap=ALL, km=KM, route=1, far=1),
}
