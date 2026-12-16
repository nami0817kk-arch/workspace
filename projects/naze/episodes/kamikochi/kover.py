"""over: 斜め上から見た上高地と、海までの川の道。w は画面の幅(km)、cx・cy は真ん中(大正池からの km)。"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

import kworld as w
from base import A, GRN, ORG, WHITE, YEL, arrow, cl, end, lerp, rgb, tag, tx
from kcom import clear, GSI, NAME, NOW, OLD, PAST, P, flow, part, past, smoke
from naze import stage as sg
from naze.config import H, W
from naze.kit import state

OVER0 = dict(w=16., cx=-2., cy=-1.2, yaw=0., pitch=47., now=0., old=0., front=99., sea=0., tint=0., border=1., names=1., lev=0., fl=0., go=0., ri=0., deb=0., cov=0., dim=0., near=0., km2=0., bend=0.,
             straight=0., q=0., stone=0., three=0., ash=0., takay=0., low=0., route=0., mud=0., shock=0., flood=0., hide=0., arr=0., miya=0., snow=0.)
SEA = dict(old=(-34.7, 59.4), now=(130., 193.))


@rgb
def draw_over(img, t, c):
    s, sc = state(c, OVER0), c.seg["scene"]["st"]
    span = s["w"] * (1 - .008 * min(c.t, 14))
    ex = float(np.interp(math.log(span), [math.log(8), math.log(40), math.log(260)], [1.1, 1.6, 3.0]))
    pit, yaw = math.radians(s["pitch"]), math.radians(s["yaw"] + 2.4 * math.sin((c.t + c.seg["start"]) * .22))
    L = span / 2 / math.tan(math.radians(20))
    z0 = w.ground(s["cx"], s["cy"], .2)
    cam = w.Cam((s["cx"] - math.sin(yaw) * L * math.cos(pit), s["cy"] - math.cos(yaw) * L * math.cos(pit), z0 + L * math.sin(pit) / ex), (s["cx"], s["cy"], z0), W, H, 40, ex)
    wide = span > 34
    pz = past(s)
    a = w.render(cam, q=.72, far=1200., fog=3e4, past=pz, now=0. if wide else cl(s["now"]), old=0. if wide else cl(s["old"]), front=s["front"], tint=s["tint"], border=s["border"],
                 level=s["lev"] if s["lev"] > 1.2 else 0., debris=s["deb"], cover=s["cov"], mono=s["dim"], time=c.t)
    img.paste(Image.fromarray(a), (0, 0))

    def px(p, dz=0.0):
        q = cam.px(p[0], p[1], (w.ground(p[0], p[1], max(.02, span / 400), pz) if span < 60 else 0.6 if abs(p[1]) < 60 else 0.1) + dz)
        return (q[0], q[1]) if q else (-999, -999)
    if s["ash"] > .01:                                           # 64万年前の火山灰が広がる(範囲は見本)
        veil(img, px, s["ash"], c.t)
    if sc.get("smoke"):
        q = px(P["shira"])
        smoke(img, *q, 150 * 16 / span, c.t + 3, 1, dark=.3)
    d = ImageDraw.Draw(img, "RGBA")
    if wide:
        for n, k, col in (("old", s["old"], OLD), ("now", s["now"], NOW)):
            if k > .01:
                g = w.rv(n)
                g = [px(p) for p in g[::max(1, len(g) // 320)]]
                flow(d, part(g, cl(k)), col, c.t, 10)
    else:
        for n, k, col in (("now", s["now"], NOW),):              # 細かい格子の外へ出た先
            g = [p for p in w.rv(n)[:1500:3] if not (-10.2 < p[0] < 9.6 and -10. < p[1] < 10.)]
            g = [p for p in g if np.hypot(*p) < span * 2]
            if k > .01 and len(g) > 3:
                flow(d, [px(p) for p in g], col, c.t, 8, k)
    labels(d, c, s, sc, px, span)
    extra(d, c, s, px, span)
    old = max(s["fl"], s["go"], s["ri"], s["deb"], s["old"], s["ash"], s["route"]) > .01
    end(img, c, PAST if old else GSI + ("。噴火のようすは見本の図" if sc.get("smoke") or s["mud"] > .01 else ""))


def labels(d, c, s, sc, px, span):
    a = s["names"]
    if a < .02:
        return
    if span > 70:
        for nm, p, col in (("岐阜県", (-38, -42), ORG), ("長野県", (52, 8), GRN), ("富山県", (-42, 38), WHITE), ("新潟県", (112, 110), WHITE)):
            q = px(p)
            if 120 < q[0] < W - 120 and 170 < q[1] < 820:
                tx(d, q, nm, 54, col, a)
        q = px((34, 108))
        if q[1] > 150:
            tx(d, q, "日本海", 60, (170, 210, 250), a)
        return
    if s["tint"] > .4 and sc.get("pref", 1):
        for nm, p, col in (("岐阜県", (-.30, .08), ORG), ("長野県", (.40, .02), GRN)):
            tx(d, (960 + p[0] * 1920, 560 + p[1] * 1080), nm, 62, col, a * cl(s["tint"] * 2 - .8))
    for n in sc.get("show", ("kappa", "taisho", "naka", "hirayu", "yake")):
        q = px(P[n])
        if 150 < q[0] < W - 150 and 200 < q[1] < 820 and clear(c, q):
            peak = n in ("yake", "shira", "akan", "aboyama", "kasumi", "hotaka")
            d.ellipse([q[0] - 8, q[1] - 8, q[0] + 8, q[1] + 8], fill=A(WHITE if not peak else (255, 214, 190), a), outline=A((20, 20, 20), a), width=2)
            tx(d, (q[0], q[1] + (40 if not peak else -34)), NAME[n], 38, WHITE if not peak else (255, 226, 206), a)


def extra(d, c, s, px, span):
    t = c.t
    if s["km2"] > .01:                                           # 県境まで 2 キロ
        a, b = px(P["naka"]), px(P["abo"])
        m = lerp(a, b, cl(s["km2"]))
        d.line([a, m], fill=A((20, 16, 10), .8), width=15)
        d.line([a, m], fill=A(YEL), width=9)
        for e in (a, m):
            d.ellipse([e[0] - 10, e[1] - 10, e[0] + 10, e[1] + 10], fill=A(YEL))
        tag(d, ((a[0] + b[0]) / 2 - 60, (a[1] + b[1]) / 2 - 170), "県境まで 約2km", 50, YEL, cl(s["km2"] * 2 - 1))
    if s["bend"] > .01:
        q = px((-1.22, -2.75))                                   # 川の曲がり角
        r = 92 + 8 * math.sin(t * 4)
        d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], outline=A(YEL, s["bend"]), width=8)
        tag(d, (q[0] + 330, q[1] + 60), "ここで曲がる", 54, YEL, s["bend"])
    if s["arr"] > .01:                                           # 県境へ向かう矢印
        a, b = px(P["naka"] + [.2, .2]), px(P["abo"] + [-.6, -.1])
        arrow(d, a, lerp(a, b, cl(s["arr"])), WHITE, 12, 1, 42)
    if s["straight"] > .01:                                      # 海までのまっすぐの距離
        o = px(P["kappa"])
        for k, n, nm, col, sh in ((cl(s["straight"]), "old", "68km", OLD, (-110, 20)), (cl(s["straight"] - 1), "now", "228km", NOW, (120, 30))):
            if k > .01:
                z = lerp(o, px(SEA[n]), k)
                for i in range(0, 40, 2):
                    d.line([lerp(o, z, i / 40), lerp(o, z, (i + 1) / 40)], fill=A(WHITE, .95), width=6)
                m = lerp(o, z, .55)
                tag(d, (m[0] + sh[0], m[1] + sh[1]), nm, 60, col, cl(k * 3 - 2))
        for n, nm, k in (("old", "富山湾", cl(s["straight"] * 2 - 1)), ("now", "新潟の海", cl(s["straight"] * 2 - 3))):
            q = px(SEA[n])
            if k > .01:
                d.ellipse([q[0] - 13, q[1] - 13, q[0] + 13, q[1] + 13], fill=A(YEL, k), outline=A(WHITE, k), width=3)
                tx(d, (q[0] + (20 if n == "old" else -10), q[1] - 40), nm, 44, YEL, k)
        d.ellipse([o[0] - 12, o[1] - 12, o[0] + 12, o[1] + 12], fill=A(WHITE))
        tx(d, (o[0] + 20, o[1] + 40), "上高地", 44, WHITE)
    if s["stone"] > .01:                                         # 穂高の石がある所
        q = px(P["hotaka"] + [-.2, -.6])
        r = 2.6 / span * W * (1 + .03 * math.sin(t * 3))
        d.ellipse([q[0] - r, q[1] - r * .7, q[0] + r, q[1] + r * .7], fill=A((255, 96, 70), .30 * s["stone"]), outline=A((255, 120, 90), s["stone"]), width=7)
        tag(d, (q[0], q[1] - r * .7 - 44 if q[1] - r * .7 > 260 else q[1]), "穂高の石がある所", 50, (255, 176, 150), s["stone"])
    if s["three"] > .01:                                         # 宮川・高原川・梓川
        for i, (n, nm, col, f) in enumerate((("miya", "宮川", (130, 190, 255), .30), ("takahara", "高原川", (150, 232, 150), .16), ("now", "梓川", OLD, .07))):
            k = cl(s["three"] - i)
            if k > .01:
                g = w.rv(n)
                g = [px(p) for p in g[::2] if np.hypot(*p) < span * 1.3]
                flow(d, part(g, k), col, t, 11)
                q = g[int(len(g) * f)]
                tag(d, (cl(q[0] + (-150 if n != "now" else 130), 170, W - 170), cl(q[1], 220, 790)), nm, 50, col, cl(k * 2 - 1))
    if s["takay"] > .01:
        a, b = px(P["yake"] + [-1.2, 0]), px(P["takayama"])
        z = lerp(a, b, cl(s["takay"]))
        d.line([a, z], fill=A(YEL), width=7)
        m = lerp(a, b, .5)
        tag(d, (m[0], m[1] - 60), "約30km", 54, YEL, cl(s["takay"] * 2 - 1))
        d.ellipse([b[0] - 12, b[1] - 12, b[0] + 12, b[1] + 12], fill=A(WHITE))
        tx(d, (b[0], b[1] + 44), "今の高山の町", 44, WHITE, cl(s["takay"] * 2))
    if s["route"] > .01:                                         # 64万年前より昔は高山のほうへ(道は見本)
        a = P["naka"] + [-.5, -.1]
        g = [px(a * (1 - u) + (P["takayama"] + [2, 4]) * u + np.array([0, -3.0 * math.sin(u * math.pi)])) for u in np.linspace(0, 1, 40)]
        g = [px(p) for p in w.on_old(0)[None] * 1] + [px(w.on_old(u)) for u in np.linspace(.5, 5.5, 10)] + g
        flow(d, part(g, cl(s["route"])), (130, 190, 255), t, 11, 1 - s["hide"])
    if s["low"] > .01:                                           # 霞沢岳〜安房山の尾根
        lo = np.array(w.low())
        g = [px(P["kasumi"] + (P["aboyama"] - P["kasumi"]) * u, .01) for u in np.linspace(0, 1, 40)]
        k = cl(s["low"])
        d.line(g[:max(2, int(40 * k))], fill=A(YEL, .9), width=8, joint="curve")
        q, k2 = px(lo, .0), cl(s["low"] - 1)
        if k2 > .01:
            r = 64 + 7 * math.sin(t * 4)
            d.ellipse([q[0] - r, q[1] - r * .7, q[0] + r, q[1] + r * .7], outline=A((255, 120, 90), k2), width=8)
            tag(d, (q[0] + 250, q[1] + 90), "低くなった所", 52, (255, 176, 150), k2)
    if s["flood"] > .01:                                         # 松本盆地へ土砂
        q = px(P["matsumoto"] + [-5, 5])
        k = cl(s["flood"])
        r = 9 / span * W * k
        for i in range(4):
            f = 1 - i * .2
            d.ellipse([q[0] - r * f * .62, q[1] - r * f * .7, q[0] + r * f * .62, q[1] + r * f * .7], fill=A((216, 178, 120), .22))
        tag(d, (q[0], q[1] - r * .7 - 40), "厚さ10m以上の砂と石", 46, (240, 210, 160), cl(k * 2 - 1))
        b = px(P["matsumoto"])
        d.ellipse([b[0] - 10, b[1] - 10, b[0] + 10, b[1] + 10], fill=A(WHITE))
        tx(d, (b[0] + 70, b[1] + 10), "松本", 42, WHITE)
    if s["mud"] > .01:
        g = [px(p) for p in w.rv("now")[int(np.argmin(np.hypot(*w.rv("now").T)))::4] if np.hypot(*(p - P["matsumoto"])) < 60 and p[0] < P["matsumoto"][0] - 2 and p[1] < 12]
        g = part(g, s["mud"])
        if len(g) > 2:
            d.line(g, fill=A((126, 92, 64)), width=17, joint="curve")
            for i in range(0, len(g) - 1, 3):
                u = (i / len(g) + t * .05) % 1
                q = g[int(u * (len(g) - 1))]
                d.line([(q[0] - 9, q[1] - 3), (q[0] + 9, q[1] + 3)], fill=A((216, 180, 130)), width=5)
        b = px(P["matsumoto"])
        d.ellipse([b[0] - 13, b[1] - 13, b[0] + 13, b[1] + 13], fill=A(YEL), outline=A(WHITE), width=3)
        tag(d, (b[0], b[1] - 56), "松本に2時間後", 48, YEL, cl(s["mud"] * 3 - 2))
    if s["q"] > .01:
        q = px(w.on_old(5.6))
        tx(d, (q[0] - 90, q[1] - 100), "？", 190, YEL, s["q"] * (.8 + .2 * math.sin(t * 4)))


def veil(img, px, k, t):
    """火山灰の広がり。"""
    a = np.asarray(img).astype(np.float32)
    x, y = px(P["yake"] + [-2.5, -1])
    x2, y2 = px(P["takayama"] + [-3, 0])
    yy, xx = np.mgrid[0:H:4, 0:W:4].astype(np.float32)
    L = math.hypot(x2 - x, y2 - y)
    cx, cy, r = x + (x2 - x) * .46 * k, y + (y2 - y) * .46 * k, L * (.08 + .58 * k)
    q = np.hypot((xx - cx) / 1.0, (yy - cy) / .72) / r
    q += .09 * np.sin(xx * .011 + t * .3) * np.sin(yy * .017) + .05 * np.sin(xx * .031) * np.sin(yy * .027 + 1)
    m = np.clip((1 - q) * 5, 0, 1)[..., None] * .66
    import cv2
    m = cv2.resize(m, (W, H))[..., None]
    lu = a.mean(2, keepdims=True) / 110
    img.paste(Image.fromarray((a * (1 - m) + np.array([196, 184, 176], np.float32) * (.45 + .55 * lu) * m).clip(0, 255).astype(np.uint8)), (0, 0))


_ = sg
