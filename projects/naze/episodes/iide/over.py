"""over: 斜め上から見た県の地図。w は画面の幅(km)、cx・cy は真ん中(飯豊山からの km)。"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

import world as w
from base import A, BLUE, GRN, ORG, WHITE, YEL, arrow, cl, end, lerp, rgb, tag, tx
from build import km
from naze import stage as sg
from naze.config import H, W
from naze.kit import ease, state


def LL(lo, la):
    return np.array([float(v) for v in km(lo, la)])


PL = dict(tsugawa=LL(139.4501, 37.6762), fuku=LL(140.4678, 37.75), nii=LL(139.0232, 37.9025), ichi=LL(139.7658, 37.7788), sane=LL(139.600, 37.790), shrine=LL(139.7105, 37.8530))
OVER0 = dict(w=16., cx=1.1, cy=-1.6, strip=1., border=1., old=0., tint=1., split=0., island=0., agano=0., names=1., flow=0., vill=0., shrine=0., link=0., way=0., road=0., era=0., aizu=0., fog=0.,
             bulge=0., pinch=0., ruler=0., dome=0., trace=0., blink=0., glow=0., divide=0., km=-1., yaw=0., pitch=50., sname=0., fight=0., one=0.)


def flow_line(d, pts, col, k, t, wd=12):
    """流れる帯。k で伸びる。"""
    if k < .02:
        return
    n = max(2, int(len(pts) * k))
    d.line(pts[:n], fill=A((20, 40, 70), .6), width=wd + 8, joint="curve")
    d.line(pts[:n], fill=A(col, .95), width=wd, joint="curve")
    L = np.r_[0, np.cumsum([math.dist(a, b) for a, b in zip(pts, pts[1:])])]
    for q in np.arange((t * 110) % 70, L[n - 1], 70):
        i = max(int(np.searchsorted(L, q)) - 1, 0)
        g = max(L[i + 1] - L[i], 1e-6)
        d.line([lerp(pts[i], pts[i + 1], (q - L[i]) / g), lerp(pts[i], pts[i + 1], min((q - L[i] + 18) / g, 1))], fill=A(WHITE, .9), width=max(3, wd // 3))
    sg.arrow_head(d, pts[max(n - 6, 0)], pts[n - 1], A(col), 34)


def curve(a, b, c0, n=40):
    a, b, c0 = np.array(a, float), np.array(b, float), np.array(c0, float)
    return [tuple((1 - u) ** 2 * a + 2 * u * (1 - u) * c0 + u * u * b) for u in np.linspace(0, 1, n)]


def torii(d, x, y, h, a=1.0, col=(226, 66, 46)):
    """鳥居。(x, y) が足もと。"""
    if a < .02:
        return
    w0 = max(2, int(h * .09))
    for e, cc in ((4, (20, 16, 14)), (0, col)):
        d.line([(x - h * .34, y), (x - h * .28, y - h * .9)], fill=A(cc, a), width=w0 + e)
        d.line([(x + h * .34, y), (x + h * .28, y - h * .9)], fill=A(cc, a), width=w0 + e)
        d.line([(x - h * .40, y - h * .64), (x + h * .40, y - h * .64)], fill=A(cc, a), width=w0 + e)
        d.line([(x - h * .52, y - h * .97), (x, y - h * .90), (x + h * .52, y - h * .97)], fill=A(cc, a), width=int(w0 * 1.5) + e, joint="curve")


def _wide():
    """山頂のまわりで、300m を少しこえる幅の所(道に直角に、帯の形で測る)。"""
    S = w.data()[3]
    sb, m = S[1], S[2]
    best = (0, None)
    for k in np.arange(5.2, 7.2, .05):
        p, q = w.on_trail(k, .25), w.on_trail(k + .05, .25)
        v = (q - p) / np.linalg.norm(q - p)
        n = np.array([-v[1], v[0]])
        ins = [u for u in np.arange(-.45, .45, .005) if sb[int((m[1] - (p + n * u)[1]) / m[2]), int(((p + n * u)[0] - m[0]) / m[2])] < .002]
        if ins and best[0] < max(ins) - min(ins) < .40:
            best = (max(ins) - min(ins), (p + n * min(ins), p + n * max(ins)))
    return best


WIDE = _wide()


@rgb
def draw_over(img, t, c):
    s = state(c, OVER0)
    span = s["w"] * (1 - .010 * min(c.t, 14))
    ex = float(np.interp(math.log(span), [math.log(8), math.log(40), math.log(230)], [1.15, 1.7, 3.2]))
    pit = math.radians(s["pitch"])
    yaw = math.radians(s["yaw"] + 2.6 * math.sin((c.t + c.seg["start"]) * .22))
    L = span / 2 / math.tan(math.radians(20))
    z0 = w.ground(s["cx"], s["cy"], .2)
    e = (s["cx"] - math.sin(yaw) * L * math.cos(pit), s["cy"] - math.cos(yaw) * L * math.cos(pit), z0 + L * math.sin(pit) / ex)
    cam = w.Cam(e, (s["cx"], s["cy"], z0), W, H, 40, ex)
    bl = .55 + .45 * math.sin(c.t * 6) if s["blink"] > .5 else 1
    a = w.render(cam, q=.72, far=900., fog=3e4, tint=s["tint"], strip=s["strip"], border=cl(s["border"]), old=s["old"],
                 agano=max(s["agano"], s["glow"] * (.75 + .25 * math.sin(c.t * 4))), island=s["island"] * bl, split=s["split"])
    img.paste(Image.fromarray(a), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def P(p, dz=0.0):
        q = cam.px(p[0], p[1], w.ground(p[0], p[1], .05) + dz)
        return (q[0], q[1]) if q else (-999, -999)
    if s["names"] > .01:
        if span > 70:
            for nm, p, col in (("福島県", (62, -42), ORG), ("新潟県", (-44, 4), BLUE), ("山形県", (36, 36), GRN), ("宮城県", (94, 46), (220, 220, 216))):
                q = P(p)
                if 120 < q[0] < W - 120 and 180 < q[1] < 800:
                    tx(d, q, nm, 58, col, s["names"])
        else:
            tx(d, (1650, 300), "山形県", 60, GRN, s["names"])
            z5 = ease(cl((10 - span) / 4))                       # 寄った地図では、青い所の上へ
            o = cl(s["old"]) if span < 30 else 0
            tx(d, (360 + 820 * z5, 640 + 60 * z5 if span < 34 else 330), "新潟県", 60, BLUE, s["names"] * (1 - o))
            tx(d, (360, 640), "福島県（明治19年まで）", 46, ORG, s["names"] * o)
            q = P((6.0, -7.6))
            if span > 10 and q[0] < W - 60 and q[1] < 830:
                tx(d, (min(q[0], W - 180), q[1]), "福島県", 60, ORG, s["names"])
    if s["strip"] > .5 and span < 60:
        tx(d, (58, 116), "細い帯は、見やすいように太く描いています", 26, (236, 232, 222), .9 * cl(s["strip"] * 2 - 1), anchor="lm")
    if s["sname"] > .01:                                         # 細い福島県の札
        q = P(w.on_trail(2.6))
        d.line([q, (q[0] + 130, q[1] - 110)], fill=A(WHITE, s["sname"]), width=4)
        tag(d, (q[0] + 230, q[1] - 140), "これも福島県", 46, ORG, s["sname"])
    over_fx(d, c, s, P, span)
    if s["km"] >= 0:
        q = P(w.on_trail(min(s["km"], 8.5)), .05)
        r = 15 + 4 * math.sin(c.t * 4)
        d.ellipse([q[0] - r * 2, q[1] - r * 2, q[0] + r * 2, q[1] + r * 2], outline=A(WHITE, .7), width=4)
        d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=A(YEL), outline=A((40, 30, 10)), width=3)
    end(img, c)


def over_fx(d, c, s, P, span):
    t = c.t
    if s["one"] > .01:                                           # 1 本の線・2 本の線
        g = [P(w.on_trail(u)) for u in np.linspace(0, 8.5, 70)]
        k = cl(s["one"])
        d.line(g[:max(2, int(70 * k))], fill=A(YEL, .95), width=9, joint="curve")
        tag(d, (960, 230), "ふつうの県境は、線が1本", 42, YEL, k)
    if s["split"] > .3:
        q = P(w.on_trail(2.4))
        for dx, dy, nm in ((260, -90, "山形との境"), (-280, 120, "新潟との境")):
            arrow(d, (q[0] + dx * .72, q[1] + dy * .72), (q[0] + dx * .10, q[1] + dy * .10), WHITE, 7, cl(s["split"] * 2 - .6), 26)
            tag(d, (q[0] + dx * 1.15, q[1] + dy), nm, 40, WHITE, cl(s["split"] * 2 - .6))
    if s["flow"] > .01:                                          # 水の行き先
        f = s["flow"]
        a, b = w.on_trail(5.9), w.on_trail(3.4)
        for src, dst, bend, nm, col, on in (
                (a + [-.2, -.3], (-5.4, -5.2), (-2.6, -3.2), "阿賀野川へ", (110, 186, 255), f * .5 if f < 1 else .5 + (f - 1) * .5),
                (a + [-.1, .4], (-4.8, 2.5), (-2.4, 2.4), "荒川へ", (120, 220, 236), f * .5 if f < 1 else .5 + cl(f - 2) * .5),
                (b + [.4, .25], (7.2, 1.9), (4.4, .4), "最上川へ", (140, 236, 206), f * .5 if f < 1 else .5 + cl(f - 2) * .5)):
            k = cl(on)
            p = [P(q) for q in curve(src, dst, bend)]
            flow_line(d, p, col, k, t)
            if k > .6:
                q = p[-1]
                tag(d, (cl(q[0], 200, W - 200), cl(q[1] + 50, 230, 800)), nm, 46, col, cl((k - .6) / .3))
    qi, qs, qt = P(PL["ichi"]), P(PL["sane"]), P(PL["shrine"])
    if s["way"] > .01:                                           # 2 つの登り道
        k, g = cl(s["way"]), cl(s["way"] - 1)
        p1 = [P(v) for v in curve(PL["ichi"], w.on_trail(0), PL["ichi"] + [-.4, 2.2])] + [P(w.on_trail(u)) for u in np.linspace(0, 5, 40)]
        n = max(2, int(len(p1) * k))
        d.line(p1[:n], fill=A((30, 20, 10), .6), width=16, joint="curve")
        d.line(p1[:n], fill=A(YEL), width=10, joint="curve")
        tag(d, (p1[44][0] + 190, p1[44][1]), "本道になった道", 40, YEL, k * (1 - g))
        p2 = [P(v) for v in curve(PL["sane"], PL["shrine"], (-3.4, -5.4))]
        for i in range(0, len(p2) - 1, 2):
            d.line([p2[i], p2[i + 1]], fill=A((236, 240, 250), .95 - .62 * g), width=9 if g < .5 else 6)
        tag(d, (p2[16][0] - 190, p2[16][1] + 20), "かすかな跡だけ", 40, WHITE, g)
    if s["vill"] > .01:
        v = s["vill"]
        for nm, q, col, on in (("一ノ木村（福島県）", qi, ORG, v), ("実川村（新潟県）", qs, BLUE, v if v < 1.01 else v - 2)):
            k = cl(on) if v < 1.01 else cl(max(on, .35))
            for dx, dy, r in ((-34, 4, 20), (0, -8, 26), (36, 6, 18)):
                d.rectangle([q[0] + dx - r * .7, q[1] + dy, q[0] + dx + r * .7, q[1] + dy + r * .7], fill=A((226, 214, 190), k))
                d.polygon([(q[0] + dx - r, q[1] + dy), (q[0] + dx, q[1] + dy - r), (q[0] + dx + r, q[1] + dy)], fill=A((86, 66, 54), k), outline=A(WHITE, k))
            tag(d, (q[0], q[1] + 50), nm, 42, col, k * (1 - cl(s["link"] - 1)))
    if s["fight"] > .01:                                         # 2 つの村が取り合う
        for a, col in ((qi, ORG), (qs, BLUE)):
            u = .60 + .10 * math.sin(t * 2.4)
            arrow(d, lerp(a, qt, .20), lerp(a, qt, u), col, 11, s["fight"], 38)
    if 0.01 < s["shrine"] < 2.5:
        k, k2 = cl(s["shrine"]), cl(s["shrine"] - 1)
        only = c.seg["scene"]["st"].get("top")                   # 山頂の神社だけを出す行
        if not only:
            torii(d, *qi, 92, k)
            tag(d, (qi[0] - 200, qi[1] - 40), "ふもとの神社", 40, YEL, k)
        torii(d, *qt, 92, k2)
        tag(d, (qt[0] + 190, qt[1] - 72), "山頂の神社", 40, YEL, k2)
        if s["link"] > .01:
            p = curve(qi, qt, ((qi[0] + qt[0]) / 2 - 150, (qi[1] + qt[1]) / 2))
            for i in range(0, max(2, int(len(p) * cl(s["link"]))) - 1, 2):
                d.line([p[i], p[i + 1]], fill=A(YEL), width=8)
            if s["link"] > 1.05:
                m = p[len(p) // 2]
                tag(d, (m[0] - 170, m[1]), "1つの神社", 46, YEL, cl(s["link"] - 1))
    if s["shrine"] >= 2.5:                                       # 神社が道の形
        torii(d, *qt, 110, cl((s["shrine"] - 2.5) * 2))
    if s["road"] > .01:
        a, b, e = P(PL["tsugawa"]), P(PL["fuku"]), P(PL["nii"])
        r = s["road"]
        for p, q, k, nm, dist, col, dy in ((a, b, cl(r), "福島の県庁", "約90km", ORG, 56), (a, e, cl(r - 2), "新潟の県庁", "約45km", BLUE, 70)):
            if k > .01:
                z = lerp(p, q, k)
                d.line([p, z], fill=A((20, 16, 12), .7), width=16)
                d.line([p, z], fill=A(col), width=10)
                if k > .9:
                    d.ellipse([q[0] - 15, q[1] - 15, q[0] + 15, q[1] + 15], fill=A(col), outline=A(WHITE), width=4)
                    tag(d, (q[0], q[1] - 52), nm, 42, col)
                    m = lerp(p, q, .52)
                    tx(d, (m[0], m[1] + dy), dist, 52, WHITE, cl(r - 1) if col == ORG else k)
        d.ellipse([a[0] - 15, a[1] - 15, a[0] + 15, a[1] + 15], fill=A(YEL), outline=A(WHITE), width=4)
        tag(d, (a[0], a[1] + 56), "津川", 42, YEL, cl(r * 2))
    q = P(PL["tsugawa"] + [2, -3])
    q = (q[0], min(q[1], 740))                                   # 字幕に重ねない
    if s["aizu"] > .01:
        tag(d, q, "江戸時代は会津藩の領地", 44, YEL, s["aizu"] * cl(1 - s["era"] * 2))
    if s["era"] > .01:
        e, b = s["era"], P((13, -17))
        tag(d, q, "さらに昔は？", 44, WHITE, cl(e * 2 - 1) * cl(1 - (e - 1) * 2))
        tag(d, q, "越後の城氏の土地", 44, BLUE, cl((e - 1.5) * 2) * cl(1 - (e - 2) * 2))
        if e > 2:
            k = cl(e - 2)
            arrow(d, lerp(q, b, .2), lerp(q, b, .2 + .58 * k), YEL, 12, k, 40)
            tag(d, (min(b[0] + 60, W - 260), b[1] - 60), "会津の寺へ寄付", 46, YEL, k)
    if s["pinch"] > .01:                                         # 急に細くなる所
        q = P(w.on_trail(.25))
        r = 130 - 50 * s["pinch"]
        d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], outline=A(YEL, s["pinch"]), width=7)
        tag(d, (q[0] + 290, q[1] - 60), "ここから細い", 46, YEL, s["pinch"])
    if s["bulge"] > .01:
        q, r = P(w.on_trail(5.8)), 2100 / max(span, 3)
        d.ellipse([q[0] - r, q[1] - r * .62, q[0] + r, q[1] + r * .62], outline=A(YEL, s["bulge"] * (.6 + .4 * math.sin(t * 4)) * cl(1 - s["ruler"])), width=7)
        tag(d, (q[0] - r - 110, q[1] - r * .5), "ふくらむ", 50, YEL, s["bulge"] * cl(1 - s["ruler"] * 2))
    if s["ruler"] > .01:                                         # 300m のものさし
        k, (a, b) = s["ruler"], WIDE[1]
        m = (a + b) / 2
        p, q = P(m + (a - m) * k), P(m + (b - m) * k)
        d.line([p, q], fill=A((20, 16, 10), .8), width=15)
        d.line([p, q], fill=A(YEL), width=9)
        for e in (p, q):
            d.ellipse([e[0] - 11, e[1] - 11, e[0] + 11, e[1] + 11], fill=A(YEL))
        tag(d, (max(p[0], q[0]) + 230, (p[1] + q[1]) / 2 + 50), "幅 300m 以上", 48, YEL, k * cl(1 - s["dome"]))
    if s["dome"] > .01:
        for i in range(11):
            k = cl(s["dome"] - i)
            if k > 0:
                x, y = 470 + i * 98, 780
                d.ellipse([x - 42 * k, y - 20 * k, x + 42 * k, y + 24 * k], fill=A((206, 208, 216), k), outline=A((90, 94, 104), k), width=2)
                d.pieslice([x - 42 * k, y - 42 * k, x + 42 * k, y + 36 * k], 180, 360, fill=A((248, 248, 250), k), outline=A((120, 124, 134), k), width=2)
                for j in (-18, 0, 18):
                    d.line([(x + j * k, y - 36 * k), (x + j * 1.6 * k, y)], fill=A((176, 180, 190), k), width=2)
    if s["trace"] > .01:                                         # 細い道を光でなぞる
        p = [P(w.on_trail(u)) for u in np.linspace(0, 4.4 * s["trace"], 60)]
        d.line(p, fill=A(YEL, .95), width=9, joint="curve")
        d.ellipse([p[-1][0] - 14, p[-1][1] - 14, p[-1][0] + 14, p[-1][1] + 14], fill=A(WHITE))
    if s["fog"] > .01:
        q = P((.2, -1.8))
        for i in range(5):
            r = 130 + 46 * i
            d.ellipse([q[0] - r * 1.5, q[1] - r * .62, q[0] + r * 1.5, q[1] + r * .62], fill=A((232, 236, 244), .14 * s["fog"]))
        tx(d, q, "境は、あいまい", 56, WHITE, s["fog"], reg="label")
    if s["divide"] > .01:
        q, u = P((14, -34)), 46 * math.sin(t * 2) ** 2
        tag(d, q, "会津「福島県から分かれたい」", 46, YEL, s["divide"])
        arrow(d, (q[0] - 60 - u, q[1] + 80), (q[0] - 220 - u, q[1] + 80), YEL, 12, s["divide"], 40)
