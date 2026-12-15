"""sec: 三国岳から 0.8km の所で尾根を輪切りにした絵。高さと幅は同じ縮尺(h<1 のときだけ、高くなる前として低くつぶす)。"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

import world as w
from base import A, BLUE, GRN, ORG, RED, WHITE, YEL, arrow, cl, end, lerp, rgb, tag, tx
from naze.config import H, W
from naze.kit import state

SEC0 = dict(drop=0., cut=1., tower=0., side=0., bone=0., rise=0., erode=0., snow=0., blow=0., line=0., blink=0., h=1.)
CUT, ICE = .8, (130, 206, 255)


def tower(d, x, y, h):
    """赤と白の塔(333m)。"""
    if h < 8:
        return

    def hw(u):
        return h * (.14 * (1 - u) ** 2.2 + .012)
    for i in range(14):
        a, b = i / 14 * .94, (i + 1) / 14 * .94
        col = (238, 84, 48) if i % 2 == 0 or i < 3 else (246, 244, 240)
        p = [(x - hw(a), y - h * a), (x + hw(a), y - h * a), (x + hw(b), y - h * b), (x - hw(b), y - h * b)]
        for q in ((0, 3), (1, 2), (0, 2), (1, 3), (3, 2)):
            d.line([p[q[0]], p[q[1]]], fill=A(col), width=max(3, int(h * .012)))
    for u in (.36, .68):
        d.rectangle([x - hw(u) * 1.5, y - h * u - h * .022, x + hw(u) * 1.5, y - h * u + h * .012], fill=A((248, 248, 246)))
    d.line([(x, y - h * .92), (x, y - h)], fill=A((238, 84, 48)), width=max(3, int(h * .014)))


@rgb
def draw_sec(img, t, c):
    s = state(c, SEC0)
    p = np.array(w.on_trail(CUT, .08))
    v = w.on_trail(CUT + .25, .25) - w.on_trail(CUT - .25, .25)
    v = v / np.linalg.norm(v)
    r = np.array([v[1], -v[0]])                                  # 画面の右(山形の側)
    z0 = w.ground(*p, .004)
    ex = .22 + .78 * s["h"] if s["h"] < 1 else 1.0
    sway = math.radians(4 * math.sin((c.t + c.seg["start"]) * .25))
    u = v * math.cos(sway) + r * math.sin(sway)
    cut = cl(s["cut"])
    L = 2.35 - .03 * min(c.t, 12) + (1 - cut) * .5
    zc = z0 - .10 / ex
    cam = w.Cam((*(p - u * L), zc + (.34 + (1 - cut) * .5) / ex), (*p, zc), W, H, 60, ex)
    a = w.render(cam, q=.75, far=90., fog=50., cut=(p - v * (1 - cut) * 1.6, v), strip=1. if s["line"] < .5 else 0., bulge=.5, snow=cl(s["snow"]) * .9, lee=max(s["snow"] - 1, 0) * 1.2)
    img.paste(Image.fromarray(a), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def P(x, z):
        q = cam.px(*(p + r * x), z)
        return q[0], q[1]

    def hz(x):
        return w.ground(*(p + r * x), .01)
    top = P(0, z0)
    k = s["drop"]
    if k > .01:
        deep = 1 if hz(1.) < hz(-1.) else -1
        for e in (-1, 1):
            a0, b0 = P(e * k, z0), P(e * k, hz(e * k))
            for i in range(0, 20, 2):
                d.line([lerp(top, a0, i / 20), lerp(top, a0, (i + 1) / 20)], fill=A(WHITE, .9), width=4)
            arrow(d, a0, b0, YEL, 8, 1 - s["tower"], 30)
            o = cl((k - .9) * 10)
            tx(d, ((top[0] + a0[0]) / 2, top[1] - 30), "1km", 38, WHITE, o, reg="label")
            if s["tower"] < .5:
                tag(d, (a0[0] - e * 140, (a0[1] + b0[1]) / 2 + 20), "約390m" if e == deep else "約320m", 48, YEL, o * (1 - s["tower"]))
    if s["tower"] > .01:
        for e in (-1., 1.):
            b0, a0 = P(e, z0 - .333), P(e, z0)
            tower(d, b0[0], b0[1], (b0[1] - a0[1]) * s["tower"])
            tx(d, (a0[0], a0[1] - 34), "333m", 44, WHITE, s["tower"], reg="label")
    for e, on, nm in ((1, cl(s["side"]), "山形県の側"), (-1, cl(s["side"] - 1), "新潟県の側")):
        if on > .01:
            q, b = P(e * .06, z0 + .03), P(e * .8, hz(e * .8) + .07)
            arrow(d, q, lerp(q, b, on), RED, 14, on, 46)
            z = lerp(q, b, (c.t * .7) % 1)
            d.ellipse([z[0] - 13, z[1] - 13, z[0] + 13, z[1] + 13], fill=A(WHITE, on))
            tag(d, (b[0] + e * 60, b[1] - 130), nm, 44, GRN if e > 0 else BLUE, on)
    if s["bone"] > .01:
        d.line([P(x, hz(x)) for x in np.linspace(-.55, .55, 50)], fill=A(YEL, s["bone"] * (.65 + .35 * math.sin(c.t * 5))), width=12, joint="curve")
        tx(d, (top[0], top[1] - 70), "なぜ、こんな背骨が？", 60, YEL, s["bone"], reg="label")
    if s["rise"] > .01:
        for x in (-.7, 0, .7):
            b0, g = P(x, z0 - .50 / ex), 20 * math.sin(c.t * 3)
            arrow(d, (b0[0], b0[1] + 10 - g), (b0[0], b0[1] - 120 - g), ORG, 20, cl(s["rise"]), 54)
        q = P(.35, z0 - .50 / ex)
        tag(d, (q[0], q[1] - 20), "もち上がる", 46, ORG, cl(s["rise"]))
    if s["erode"] > .01:
        for e in ((-1, 1) if s["snow"] < 1.5 else (1,)):
            for i, x in enumerate((.14, .30) if e > 0 else (.18, .38, .6)):
                q, b = P(e * x, hz(e * x) + .02), P(e * (x + .16), hz(e * (x + .16)) + .02)
                arrow(d, q, b, ICE, 9, s["erode"], 28)
                z = lerp(q, b, (c.t * .8 + i * .33) % 1)
                d.ellipse([z[0] - 9, z[1] - 9, z[0] + 9, z[1] + 9], fill=A((150, 112, 80), s["erode"]))
        q = P(.62, hz(.62) + .13)
        tag(d, (q[0] + 110, q[1] - 30), "けずられる", 46, ICE, s["erode"])
    if s["blow"] > .01:                                          # 風で飛ぶ雪
        rng = np.random.default_rng(3)
        for x, y, g in zip(rng.uniform(0, 1, 420), rng.uniform(0, 1, 420), rng.uniform(.7, 1.3, 420)):
            X = -100 + ((x + c.t * .42 * g) % 1) * (W + 200)
            q = (X - top[0]) / W
            Y = top[1] - 40 + (y - .7) * 330 + (max(q, 0) * 430 if y > .45 else 0) + abs(min(q, 0)) * 260
            d.line([(X, Y), (X - 34 * g, Y + (5 if q < 0 else -12))], fill=A(WHITE, s["blow"] * (.35 + .55 * y)), width=3)
        for i in range(3):
            x0, y0 = 240 + 30 * math.sin(c.t * 2 + i), top[1] - 150 + i * 50
            arrow(d, (x0, y0), (x0 + 300, y0), (190, 224, 255), 9, s["blow"], 30)
        tag(d, (400, top[1] - 216), "冬の強い風", 46, (200, 230, 255), s["blow"])
        q = P(.6, hz(.6))
        tag(d, (q[0] + 60, q[1] - 190), "雪がたまる側", 46, WHITE, cl(s["snow"] - 1) * cl(1 - s["erode"]))
    if s["line"] > .01:
        k = s["line"]
        b = 1 if s["blink"] < .01 else .75 + .25 * math.sin(c.t * 7)
        hh = 210 * k
        d.line([top, (top[0], top[1] - hh)], fill=A(YEL, b), width=9)
        d.polygon([(top[0], top[1] - hh), (top[0] + 200 * k, top[1] - hh + 36), (top[0], top[1] - hh + 72)], fill=A(YEL, b))
        tx(d, (top[0] + 60, top[1] - hh + 36), "境", 40, WHITE, k)
        tag(d, (P(-.75, 0)[0], top[1] + 10), "新潟県", 52, BLUE, k)
        tag(d, (P(.75, 0)[0], top[1] + 10), "山形県", 52, GRN, k)
    end(img, c, "出典：国土地理院（標高・空中写真）をもとに作成。地層の色はイメージ")
