"""walk: 昔の川の道にそって飛ぶ絵。s は河童橋からの km(大正池 2.6、中ノ湯 5.5、安房峠 7.5、平湯 10)。"""
from __future__ import annotations

import math
from functools import lru_cache

import numpy as np
from PIL import Image, ImageDraw

import kworld as w
from base import A, BLUE, ORG, WHITE, YEL, cl, end, lerp, rgb, tag, tx
from kcom import clear, GSI, NAME, PAST, P, flow, part, past, smoke
from naze.config import H, W
from naze.kit import state

WALK0 = dict(s=0., up=60., turn=0., ahead=1., dip=0., now=1., old=0., lev=0., fl=0., go=0., ri=0., deb=0., cov=0., pond=0., snow=0., names=1., smoke=0., dark=0., mud=0., bank=0., crack=0., rig=0., dim=0., bridge=0., fire=0., front=99., under=0., border=0.)
ELEV = dict(yake="2,455m", hotaka="3,190m", kasumi="2,646m")


def walk_cam(c, s, sc):
    t = c.t + c.seg["start"]
    k = s["s"] + .006 * c.t * cl(1.4 - s["up"] / 500, .2, 1)
    p = w.on_old(k, .5)
    to = sc.get("to")
    if to:                                                       # 地名へ向く
        v = P[to] - p
    else:
        v = w.on_old(k + s["ahead"], .5) - p
    v = v / max(np.linalg.norm(v), 1e-6)
    a = math.radians(-s["turn"] - 1.2 * math.sin(t * .33))
    v = np.array([v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a)])
    g = max(w.ground(*p, .06, past(s)), s["lev"] if s["lev"] > 0 and k < 6.2 else 0)
    ze = g + s["up"] / 1000
    for q in (.05, .1, .2):                                      # 前の斜面にめりこまない
        ze = max(ze, w.ground(*(p + v * q), .03, past(s)) + .03)
    D = 2.0
    dz = -.12 - s["up"] / 1000 * .34 - s["dip"]
    return w.Cam((*p, ze), (*(p + v * D), ze + dz * D), W, H, 60), p


@lru_cache(maxsize=None)
def _mudway():
    """1915 年の泥の道(見本): 焼岳の横腹から、いちばん急な下りをたどって梓川まで。格子の点ごとに、道までの遠さと道の初めからの割合。"""
    from scipy.spatial import cKDTree
    p, an, riv = P["yake"] + [.95, -.26], np.linspace(0, 2 * np.pi, 24, endpoint=False), w.rv("now")
    g = [p]
    while len(g) < 400 and np.hypot(*(riv - p).T).min() > .04:
        q = p + .03 * np.c_[np.cos(an), np.sin(an)]
        v = q[int(np.argmin([w.ground(*x, .03) for x in q]))] - p
        if len(g) > 3:
            v = v + g[-1] - g[-2]
        p = p + v * .03 / np.hypot(*v)
        g.append(p)
    v = (g[-1] - g[-12]) / np.linalg.norm(g[-1] - g[-12])
    g += [p + v * .02 * i for i in range(1, 9)]                  # 川の向こう岸まで
    F, fm = w.data()[3], w.data()[4]
    R, C = F[6].shape
    i0, i1, j0, j1 = int((fm[1] - .6) / fm[2]), int((fm[1] + 1.2) / fm[2]), int((-2.6 - fm[0]) / fm[2]), int((.4 - fm[0]) / fm[2])
    yy, xx = np.mgrid[i0:i1, j0:j1]
    x, y = fm[0] + xx * fm[2], fm[1] - yy * fm[2]
    m, k = cKDTree(np.array(g)).query(np.c_[x.ravel(), y.ravel()])
    m += .012 * np.sin(x.ravel() * 41) * np.sin(y.ravel() * 37 + 1)
    return (R, C), (slice(i0, i1), slice(j0, j1)), m.reshape(x.shape), (k / (len(g) - 1)).reshape(x.shape), g[-5]


def mudfield(a):
    shp, win, m, k, _ = _mudway()
    f = np.zeros(shp, np.float32)
    f[win] = -np.clip((.028 + .022 * k + .05 * np.clip(k * 5 - 4, 0, 1) - m) / .012, 0, 1) * np.clip((a * 1.04 - k) * 25, 0, 1) / 9
    return np.ascontiguousarray(f)


@rgb
def draw_walk(img, t, c):
    s, sc = state(c, WALK0), c.seg["scene"]["st"]
    cam, p = walk_cam(c, s, sc)
    a = w.render(cam, q=.75, far=110., fog=42., past=past(s), now=s["now"], old=s["old"], level=s["lev"] if s["lev"] > 1.2 else 0., time=c.t, debris=1. if s["mud"] > .01 else s["deb"], mud=mudfield(cl(s["mud"])) if s["mud"] > .01 else None, cover=s["cov"], snow=s["snow"],
                 pond=s["pond"] > .5, mono=s["dim"], front=s["front"], border=s["border"])
    img.paste(Image.fromarray(a), (0, 0))
    pz = past(s)

    def px(q, dz=0.0):
        return cam.px(q[0], q[1], w.ground(q[0], q[1], .02, pz) + dz)
    if s["smoke"] > .01:
        n = sc.get("vent", "yake")
        q = px(P[n] + (np.array([.32, -.12]) if s["crack"] > 0 else 0), -.02)
        if q:
            smoke(img, q[0], q[1], 1500 / max(q[2], 1) * (1 + .5 * s["smoke"]), c.t + 4, cl(s["smoke"]), dark=s["dark"])
    d = ImageDraw.Draw(img, "RGBA")
    if s["crack"] > .01:                                         # 1915 年の割れ目(場所は見本)
        a0, b0 = P["yake"] + [.10, .05], P["yake"] + [1.02, -.28]
        g = [px(a0 + (b0 - a0) * u + np.array([.0, .03 * math.sin(u * 19)]), .01) for u in np.linspace(0, 1, 16)]
        g = [(q[0], q[1]) for q in g if q]
        g = part(g, s["crack"])
        if len(g) > 1:
            d.line(g, fill=A((40, 14, 8)), width=20, joint="curve")
            d.line(g, fill=A((255, 120, 50), .8 + .2 * math.sin(c.t * 9)), width=9, joint="curve")
            if s["crack"] > .9 and s["mud"] < .5:
                tag(d, (g[-1][0] - 190, g[-1][1] - 50), "割れ目 約1km", 44, YEL, cl(s["crack"] * 10 - 9) * cl(1 - s["mud"] * 2))
    if s["bank"] > .01:
        q = px(_mudway()[4], .0)
        if q:
            tag(d, (cl(q[0] + 250, 300, W - 300), cl(q[1] - 100, 250, 780)), "土手 約4.5m", 50, YEL, s["bank"])
    if s["rig"] > .01:
        rig(d, px, cam, s["rig"], c.t)
    if s["names"] > .01 and s["up"] < 1500:
        big = [f for f in c.active("big")]
        done = []
        for n in sc.get("show", ("kappa", "taisho", "naka", "abo", "hirayu", "yake", "shira", "akan", "hotaka", "kasumi")):
            g = P[n]
            z = w.ground(*g, .02, pz) + .01
            q = cam.px(*g, z)
            if not q or not .25 < q[2] < 14 or not 170 < q[0] < W - 170 or not 190 < q[1] < 800 or any(f["text"].startswith(NAME[n]) for f in big) or not clear(c, (q[0], q[1] - 78)):
                continue
            if not cam.seen(*g, z, .05) or any(abs(q[0] - x) < 210 and abs(q[1] - y) < 70 for x, y in done):
                continue
            done.append((q[0], q[1]))
            d.line([(q[0], q[1]), (q[0], q[1] - 56)], fill=A(WHITE, s["names"]), width=4)
            tx(d, (q[0], q[1] - 78), NAME[n] + (" " + ELEV[n] if n in ELEV and sc.get("elev") else ""), 38, WHITE, s["names"])
    if s["bridge"] > .01:
        bridge(d, px, cam, s["bridge"])
    if s["under"] > .01:
        tx(d, (960, 240), "ここは、昔の湖の底", 84, YEL, s["under"], reg="label")
    if s["border"] > .5:
        tag(d, (430, 620), "岐阜県", 58, ORG, s["border"])
        tag(d, (1480, 620), "長野県", 58, (158, 222, 136), s["border"])
    end(img, c, PAST if max(s["old"], s["fl"], s["go"], s["ri"], s["lev"], s["deb"]) > .01 and not s["pond"] else (GSI + "。噴火のようすは見本の図" if s["smoke"] > .01 and sc.get("y1915") else GSI))


def rig(d, px, cam, a, t):
    """穴を掘るやぐら(大きめに描く)。"""
    q = px(P["taisho"] + [.10, .05])
    if not q:
        return
    u = .075 / q[2] * W / 2 / cam.tf
    x, y = q[0], q[1]
    for k in (-1, 1):
        d.line([(x + k * u * .34, y), (x, y - u)], fill=A((240, 90, 40), a), width=max(4, int(u * .05)))
    for i in (.25, .5, .75):
        d.line([(x - u * .34 * (1 - i), y - u * i), (x + u * .34 * (1 - i), y - u * i)], fill=A((240, 90, 40), a), width=max(3, int(u * .035)))
    v = (t * .6) % 1
    d.line([(x, y - u * .96), (x, y)], fill=A((230, 232, 236), a), width=max(4, int(u * .045)))
    d.rectangle([x - u * .07, y - u * (.82 - .4 * v), x + u * .07, y - u * (.70 - .4 * v)], fill=A(YEL, a))
    tag(d, (x + u * .5 + 130, y - u * .8), "ここを掘る", 44, YEL, a)


def bridge(d, px, cam, a):
    """河童橋のつり橋(大きめに描く)。"""
    n = P["kappa"]
    v = w.on_old(.15) - w.on_old(-.15)
    v = v / np.linalg.norm(v)
    r = np.array([v[1], -v[0]])
    e0, e1 = px(n - r * .06, .006), px(n + r * .06, .006)
    if not e0 or not e1:
        return
    e0, e1 = e0[:2], e1[:2]
    u = math.dist(e0, e1)
    col = (176, 118, 70)
    d.line([e0, e1], fill=A((70, 44, 26), a), width=max(6, int(u * .04)))
    d.line([e0, e1], fill=A(col, a), width=max(4, int(u * .025)))
    g = [lerp(e0, e1, i / 20) for i in range(21)]
    hi = [(x, y - u * (.05 + .17 * (2 * i / 20 - 1) ** 2)) for i, (x, y) in enumerate(g)]
    d.line(hi, fill=A((236, 226, 206), a), width=max(3, int(u * .012)), joint="curve")
    for p0, p1 in zip(g, hi):
        d.line([p0, p1], fill=A((236, 226, 206), a * .8), width=2)
    for e in (e0, e1):
        d.line([(e[0], e[1] + u * .05), (e[0], e[1] - u * .24)], fill=A(col, a), width=max(5, int(u * .03)))


_ = (H, BLUE, flow)
