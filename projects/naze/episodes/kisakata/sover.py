"""over: 斜め上から見た象潟。w 画面の幅(km)、lev 水面(m)、old 昔の緑、hcol 標高の色、glow 島の色、mud 干上がった底、recl 田んぼの先(北→南 km)、run 岩なだれ、cone くずれる前の山。"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

import sworld as w
from naze.kit import state
from scom import A, BLUE, GSI, H, NAME, ORG, P, PAST, RED, W, WHITE, YEL, cl, clear, end, isles, lerp, pines, rgb, tag, temple, tone, tx

OVER0 = dict(w=3.4, cx=0., cy=.1, yaw=0., pitch=47., lev=0., old=0., hcol=0., glow=0., paddy=0., mud=0., recl=99., run=0., tint=1., cone=0., dim=0., names=1., dome=0., line=0., night=0., quake=0., here=0., num=0.,
             ring=0., hum=0., bar=0., pref=0., nsize=0., pond=0., way=0., dusk=0., south=0.)


@rgb
def draw_over(img, t, c):
    s, sc = state(c, OVER0), c.seg["scene"]["st"]
    span = s["w"] * (1 - .008 * min(c.t, 14))
    ex = sc.get("ex", float(np.interp(math.log(span), [math.log(1), math.log(4), math.log(30), math.log(260)], [1.6, 1.6, 1.5, 3.0])))
    pit, yaw = math.radians(s["pitch"]), math.radians(s["yaw"] + 2.4 * math.sin((c.t + c.seg["start"]) * .22))
    L = span / 2 / math.tan(math.radians(20))
    q = s["quake"] * span * .004
    cx, cy = s["cx"] + q * math.sin(c.t * 47), s["cy"] + q * math.sin(c.t * 39 + 1)
    z0 = w.ground(cx, cy, .2) if sc.get("z0") is None else sc["z0"]
    cam = w.Cam((cx - math.sin(yaw) * L * math.cos(pit), cy - math.cos(yaw) * L * math.cos(pit), z0 + L * math.sin(pit) / ex), (cx, cy, z0), W, H, 40, ex)
    a = w.render(cam, q=.8, far=1200., fog=3e4, level=s["lev"] / 1000 if s["lev"] > .02 else 0., time=c.t, mono=s["dim"], old=s["old"], hcol=s["hcol"], glow=s["glow"], paddy=s["paddy"], mud=s["mud"], recl=s["recl"],
                 run=s["run"], tint=s["tint"], cone=s["cone"], dusk=s["dusk"], green=.75 * cl(1 - max(s["old"], s["hcol"], s["run"])) if span < 12 else 0.)
    img.paste(Image.fromarray(a), (0, 0))
    if span < 2.2 and s["hcol"] < .3:
        pines(img, cam, far=9)
        temple(img, cam)
    tone(img, s["night"])
    d = ImageDraw.Draw(img, "RGBA")

    def px(p, dz=0.0):
        r = cam.px(p[0], p[1], w.ground(p[0], p[1], max(.02, span / 400), s["cone"]) + dz)
        return (r[0], r[1]) if r else (-999, -999)
    if s["dome"] > .01:
        domes(d, px, s, sc, cam)
    if s["way"] > .01:                                           # なだれの道
        g = np.load(w.C / "run_path.npy")[::6]
        g = [px(p) for p in g[:max(2, int(len(g) * cl(s["way"])))]]
        d.line(g, fill=A((40, 20, 8), .7), width=15, joint="curve")
        d.line(g, fill=A(ORG), width=8, joint="curve")
    if s["line"] > .01:                                          # 鳥海山まで 18 キロ
        a0, b0 = px((0., 0.), .01), px(P["chokai"])
        m = lerp(a0, b0, cl(s["line"]))
        d.line([a0, m], fill=A((20, 16, 10), .8), width=15)
        d.line([a0, m], fill=A(YEL), width=8)
        for e in (a0, m):
            d.ellipse([e[0] - 10, e[1] - 10, e[0] + 10, e[1] + 10], fill=A(YEL))
        m = lerp(a0, b0, .5)
        tag(d, (m[0] + 190, m[1] - 40), "約 18km", 60, YEL, cl(s["line"] * 2 - 1))
    if s["nsize"] > .01:                                         # 海の南北の長さ
        a0, b0 = px((.98, 1.25)), px((.98, -.97))
        m = lerp(a0, b0, cl(s["nsize"]))
        d.line([a0, m], fill=A((20, 16, 10), .8), width=13)
        d.line([a0, m], fill=A(YEL), width=7)
        for e in (a0, m):
            d.line([(e[0] - 22, e[1]), (e[0] + 22, e[1])], fill=A(YEL), width=7)
        tag(d, ((a0[0] + b0[0]) / 2 + 170, (a0[1] + b0[1]) / 2), "南北 約2km", 50, YEL, cl(s["nsize"] * 2 - 1))
    if s["pond"] > .01:                                          # 寺の前に残った水
        for x, y, rx, ry in ((-.395, -.235, .060, .030), (-.375, -.165, .040, .024)):
            g = [px((x + rx * math.cos(u) * (1 + .18 * math.sin(3 * u)), y + ry * math.sin(u) * (1 + .15 * math.sin(2 * u + 1)))) for u in np.linspace(0, 6.283, 40)]
            d.polygon(g, fill=A((76, 150, 196), .95 * s["pond"]), outline=A((190, 224, 236), s["pond"]))
    if s["ring"] > .01:
        e = px(sc.get("at", P["tera"]))
        r = sc.get("r", 90) + 8 * math.sin(c.t * 4)
        d.ellipse([e[0] - r, e[1] - r * .7, e[0] + r, e[1] + r * .7], outline=A(YEL, s["ring"]), width=8)
    if s["bar"] > .01:
        g = [(x, 968 - 0) for x in (0,)]
        scale(d, s["bar"])
        _ = g
    if s["here"] > .01:
        here(d, px, s["here"], span, c.t)
    if s["names"] > .01:
        labels(d, c, s, sc, px, span)
    cr = PAST if max(s["old"], s["mud"]) > .01 else GSI + ("。岩なだれの広がりは見本の図" if max(s["run"], s["cone"]) > .01 else "。水面は計算で重ねた図" if s["lev"] > .02 else "")
    end(img, c, sc.get("src", "") + cr)


def scale(d, a):
    """標高の色の見方。"""
    x0, y0, ww = 250, 800, 560
    for i in range(140):
        h = .0005 + i / 140 * .012
        j = max(k for k in range(len(w.HC)) if w.HC[k, 0] <= h)
        u = (h - w.HC[j, 0]) / (w.HC[j + 1, 0] - w.HC[j, 0])
        q = w.HC[j, 1:] * (1 - u) + w.HC[j + 1, 1:] * u
        d.rectangle([x0 + i * ww / 140, y0, x0 + (i + 1) * ww / 140, y0 + 26], fill=A(q, a))
    for h in (2, 5, 10):
        x = x0 + (h / 1000 - .0005) / .012 * ww
        d.line([(x, y0 - 6), (x, y0 + 32)], fill=A(WHITE, a), width=3)
        tx(d, (x, y0 - 28), f"{h}m", 34, WHITE, a)
    tx(d, (x0 - 60, y0 + 12), "低い", 36, BLUE, a)
    tx(d, (x0 + ww + 60, y0 + 12), "高い", 36, ORG, a)


def domes(d, px, s, sc, cam):
    """東京ドーム(半径 122m の円)を、本当の大きさでならべる。"""
    n = sc.get("ndome", 25)
    _, _, F, fl, _ = w.data()
    G = []
    for y in np.arange(1.35, -1.25, -.222):
        for x in np.arange(-.6, 1.1, .232):
            i, j = int((fl[1] - y) / fl[2]), int((x - fl[0]) / fl[2])
            if 0 <= i < F[0].shape[0] and 0 <= j < F[0].shape[1] and F[0][i, j] > .5 and w.ground(x, y, .12) < .0021 + sc.get("dz", 0):
                G.append((x, y))
    for i, (x, y) in enumerate(G[:n]):
        k = cl(s["dome"] * (n + 6) / 6 - i / 6)
        if k > .02:
            g = [px((x + .111 * math.cos(u), y + .105 * math.sin(u)), .001) for u in np.linspace(0, 6.283, 30)]
            d.polygon(g, fill=A((250, 250, 246), .34 * k), outline=A(WHITE, k))
            d.line(g, fill=A(WHITE, k), width=4)


def here(d, px, a, span, t):
    q = px((0., 0.))
    r = 30 + 14 * ((t * .9) % 1)
    d.ellipse([q[0] - r, q[1] - r * .7, q[0] + r, q[1] + r * .7], outline=A(YEL, a), width=6)
    d.ellipse([q[0] - 10, q[1] - 10, q[0] + 10, q[1] + 10], fill=A(YEL, a))
    tag(d, (q[0] + 130, q[1] - 70), "象潟", 60, YEL, a)


def labels(d, c, s, sc, px, span):
    if span > 70:
        for nm, p, col in (("秋田県", (62, 48), WHITE), ("山形県", (40, -70), WHITE), ("日本海", (-70, 10), BLUE)):
            q = px(p)
            if 120 < q[0] < W - 120 and 170 < q[1] < 820:
                tx(d, q, nm, 60, col, s["names"])
        return
    for n in sc.get("show", ()):
        q = px(P[n])
        if 150 < q[0] < W - 150 and 190 < q[1] < 820 and clear(c, q):
            d.ellipse([q[0] - 9, q[1] - 9, q[0] + 9, q[1] + 9], fill=A(WHITE), outline=A((20, 20, 20)), width=2)
            tx(d, (q[0], q[1] - 44), NAME[n], 46, WHITE, s["names"])
    if sc.get("sea"):
        q = px(sc["sea"])
        tx(d, q, "日本海", 56, (170, 210, 250), s["names"])


_ = (RED, isles)
