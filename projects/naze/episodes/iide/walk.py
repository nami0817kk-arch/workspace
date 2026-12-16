"""walk: 細い福島県の道を歩く絵(world.py の地形)と、足もとの絵(close.py。near=1 のとき)。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

import close
import world as w
from base import A, BLUE, GRN, GSI, ORG, RED, WHITE, YEL, cl, end, lerp, paste, rgb, tag, tx
from naze.config import H, W
from naze.kit import state

POSTS = [("三国岳", 0.0), ("種蒔山", 1.66), ("切合小屋", 2.4), ("草履塚", 3.3), ("姥権現", 3.7), ("飯豊山神社", 5.0), ("飯豊山", 5.7), ("御西小屋", 8.5)]
WALK0 = dict(km=0., up=30., turn=0., red=0., near=0., hands=0., tatami=0., thin=0., pray=0., coin=0., shoes=0., prince=0., climb=0., side=0., stone=0.)


def walk_cam(s, t, up, turn):
    hi = cl((up - 120) / 900)                                    # 高く上がるほど、向きを道全体にならす
    P = np.array(w.on_trail(s, .08))
    ah = .16 + up / 1000 * 1.5
    v = np.array(w.on_trail(min(s + ah, 8.9), .08 if up < 150 else .25)) - P
    v = v / max(np.linalg.norm(v), 1e-6)
    n = w.on_trail(5.2, .25) - w.on_trail(1.2, .25)
    v = v * (1 - hi) + n / np.linalg.norm(n) * hi
    v = v / np.linalg.norm(v)
    a = math.radians(-turn - .9 * math.sin(t * .35))
    v = np.array([v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a)])
    back = up / 1000 * .55 + hi * 2.2
    E = P * (1 - hi) + w.on_trail(4.6, .25) * hi - v * back
    z0 = np.mean([w.ground(*(P + v * k), .03) for k in (-.03, 0, .03)])
    ze = max(z0 + up / 1000, w.ground(*E) + .012)
    zt = w.ground(*w.on_trail(min(s + ah, 8.9), .08), .05) * (1 - hi) + (z0 - .7) * hi
    dz = cl((zt - ze) / (ah + back), -1.1, -.10)                 # 見下ろしすぎず、空だけにもならない
    return w.Cam((*E, ze), (*(E + v * (ah + back)), ze + dz * (ah + back)), W, H, 60)


@lru_cache(maxsize=64)
def figure(kind, h):
    """後ろ姿の人。gyoja 白い着物と笠・つえ／hiker 今の登山の人が両手を広げる。h は身長の画素。"""
    k = 4 if h < 120 else 2
    S = h * k / 170                                              # 身長 170 の座標で描く
    w0, h0 = int(230 * S), int(185 * S)
    im = Image.new("RGBA", (w0, h0), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def X(*p):
        return [((115 + x) * S, (180 - y) * S) for x, y in p]

    def L(a, b, r, col):
        d.line(X(a, b), fill=col, width=max(1, int(r * 2 * S)))
        for q in X(a, b):
            d.ellipse([q[0] - r * S, q[1] - r * S, q[0] + r * S, q[1] + r * S], fill=col)

    def el(x0, y1, x1, y0, col):
        d.ellipse([*X((x0, y1))[0], *X((x1, y0))[0]], fill=col)

    def rr(x0, y1, x1, y0, r, col):
        d.rounded_rectangle([*X((x0, y1))[0], *X((x1, y0))[0]], r * S, fill=col)
    if kind == "gyoja":
        L((-8, 6), (-8, 40), 6, (206, 196, 180))
        L((8, 6), (8, 40), 6, (190, 182, 168))
        d.polygon(X((-19, 34), (-17, 78), (-21, 132), (21, 132), (17, 78), (20, 34)), fill=(244, 242, 234))
        d.polygon(X((4, 34), (4, 130), (21, 132), (17, 78), (20, 34)), fill=(216, 214, 210))
        rr(-18, 84, 18, 76, 0, (120, 104, 84))
        L((-20, 126), (-27, 92), 6.5, (238, 236, 228))
        L((20, 126), (30, 98), 6.5, (210, 208, 204))
        L((31, 118), (35, 2), 1.7, (116, 86, 54))
        el(-11, 156, 11, 134, (66, 52, 44))
        d.polygon(X((-27, 143), (0, 166), (27, 143), (0, 138)), fill=(214, 184, 124))
        d.polygon(X((0, 166), (27, 143), (0, 138)), fill=(184, 152, 96))
    else:
        y1, y2 = (232, 168, 48), (204, 144, 36)
        L((-9, 8), (-9, 80), 8, (54, 62, 78))
        L((10, 8), (9, 80), 8, (44, 52, 66))
        for x in (-10, 11):
            rr(x - 9, 12, x + 9, 0, 4, (92, 64, 44))
        rr(-22, 138, 22, 74, 11, y1)
        for s, col in ((-1, y1), (1, y2)):
            L((20 * s, 130), (52 * s, 131), 6.5, col)
            L((52 * s, 131), (76 * s, 132), 5, col)
            el(82 * s - 6, 138, 82 * s + 6, 126, (228, 186, 152))
        rr(-17, 136, 17, 84, 8, (44, 94, 124))
        rr(-12, 106, 12, 88, 5, (34, 76, 102))
        el(-11, 164, 11, 140, (74, 56, 46))
        el(-21, 160, 21, 151, (206, 190, 150))
        el(-12, 171, 12, 153, (222, 206, 166))
    return im.resize((w0 // k, h0 // k), Image.LANCZOS)


def stand(img, kind, x, y, h, a=1.0):
    """足が (x, y) に来るように人を置く。"""
    h = int(h)
    if h < 4 or a < .02:
        return
    f = figure(kind, h if h < 60 else h // 4 * 4)
    ImageDraw.Draw(img, "RGBA").ellipse([x - h * .16, y - h * .025, x + h * .30, y + h * .04], fill=(10, 16, 10, int(90 * a)))
    paste(img, f, x - f.width / 2, y - f.height * 180 / 185, a)


@lru_cache(maxsize=128)
def _waraji(L, rot):
    k = 3
    n = int(L * 1.3 * k)
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c0, a, b = n / 2, L * k * .5, L * k * .21
    d.ellipse([c0 - b, c0 - a, c0 + b, c0 + a], fill=(196, 164, 96), outline=(126, 96, 48), width=max(1, int(L * k * .03)))
    for i in range(-6, 7):
        y = c0 + a * i / 7.2
        e = b * math.sqrt(max(1 - (i / 7.2) ** 2, 0))
        d.line([(c0 - e, y), (c0 + e, y)], fill=(152, 120, 66), width=max(1, int(L * k * .02)))
    d.line([(c0 - b, c0 + a * .1), (c0, c0 - a * .55), (c0 + b, c0 + a * .1)], fill=(232, 212, 160), width=max(2, int(L * k * .05)))
    return im.rotate(rot, Image.BICUBIC).resize((n // k, int(n // k * .72)), Image.LANCZOS)


def waraji(img, x, y, L, rot, a=1.0):
    im = _waraji(max(int(L / 4) * 4, 12), int(rot / 6) * 6)
    ImageDraw.Draw(img, "RGBA").ellipse([x - L * .26, y - L * .16, x + L * .34, y + L * .30], fill=(20, 16, 10, int(70 * a)))
    paste(img, im, x - im.width / 2, y - im.height / 2, a)


@lru_cache(maxsize=4)
def _uba(h):
    """小さな石の像(すわった老女の石仏。形は見本)。"""
    n = 420
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)

    def nz(s):
        a = np.random.default_rng(int(s * 10)).random((int(n / s) + 3,) * 2).astype(np.float32)
        return cv2.resize(a, (n, n), interpolation=cv2.INTER_CUBIC) - .5
    g0 = 128 + 30 * nz(9) + 34 * nz(2.2) + 24 * nz(40)
    o = np.zeros((n, n, 4), np.float32)
    for cx, cy, rx, ry, tone, p in ((210, 385, 190, 34, .78, 4), (210, 335, 150, 60, .92, 2.6), (210, 250, 104, 100, 1.0, 2.6), (128, 300, 40, 58, .92, 2), (292, 300, 40, 58, .80, 2),
                                    (210, 306, 60, 24, 1.1, 2), (210, 92, 78, 50, .84, 2), (210, 130, 60, 68, 1.08, 2)):
        q = np.abs((xx - cx) / rx) ** p + np.abs((yy - cy) / ry) ** p
        k = np.clip((1 - q) * min(rx, ry) * .5, 0, 1)
        l = np.clip(1.0 - (xx - cx) / rx * .30 - (yy - cy) / ry * .24 - .25 * q ** 3, .4, 1.3) * tone
        for i, t in enumerate((1.0, .99, .93)):
            o[..., i] = o[..., i] * (1 - k) + g0 * l * t * k
        o[..., 3] = np.maximum(o[..., 3], k * 255)
    im = Image.fromarray(np.clip(o, 0, 255).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(im, "RGBA")
    ink = (58, 56, 52, 190)
    d.arc([176, 112, 204, 130], 20, 160, fill=ink, width=4)
    d.arc([216, 112, 244, 130], 20, 160, fill=ink, width=4)
    d.line([(210, 128), (206, 152)], fill=(82, 80, 74, 150), width=4)
    d.arc([194, 156, 226, 172], 20, 160, fill=ink, width=3)
    for i in range(4):
        d.arc([150 + i * 14, 196 + i * 18, 270 - i * 14, 250 + i * 20], 20, 160, fill=(80, 78, 72, 130), width=4)
    return im.resize((h, h), Image.LANCZOS)


def draw_close(img, c, s):
    """足もと。turn で左右を見る。"""
    z = 1.0 + .012 * min(c.t, 16) + .02 * math.sin(c.t * .5)
    cw, ch = W / z, H / z
    x0 = cl((close.BW - cw) / 2 + s["turn"] * 13 + 6 * math.sin(c.t * .6), 0, close.BW - cw)
    y0 = cl(close.BH * .47 - ch / 2 + 40, 0, close.BH - ch)
    a = cv2.warpAffine(close.picture(), np.array([[z, 0, -x0 * z], [0, z, -y0 * z]], np.float32), (W, H), flags=cv2.INTER_LINEAR)
    img.paste(Image.fromarray(a), (0, 0))
    cam = close.cam()

    def scr(x, y, zz):
        q = cam.px(x, y, zz)
        return (q[0] - x0) * z, (q[1] - y0) * z

    def px(x, y, dz=0.0):
        return scr(x, y, close.gz(x, y) + dz)

    def metre(x, y):
        return abs(px(x + .5, y)[0] - px(x - .5, y)[0])
    d = ImageDraw.Draw(img, "RGBA")
    mid = close.mid
    ys = np.arange(-2.4, 26, .35)
    lf, rt = [scr(mid(y) - .5, y, close.gz(mid(y), y) + .02) for y in ys], [scr(mid(y) + .5, y, close.gz(mid(y), y) + .02) for y in ys]
    if s["red"] > .01:
        d.polygon(lf + rt[::-1], fill=A(RED, .46 * s["red"]))
        d.line(lf, fill=A((255, 250, 236), s["red"]), width=5)
        d.line(rt, fill=A((255, 250, 236), s["red"]), width=5)
    flat = [scr(mid(y) + dx, y, close.gz(mid(y), y) + .04) for y, dx in ((.2, -.455), (.2, .455), (2.02, .455), (2.02, -.455), (2.7, -.5), (2.7, .5))]
    if s["tatami"] > .01:
        k, q = s["tatami"], flat[:4]
        d.polygon(q, fill=A((198, 200, 130), k))
        for i in range(1, 40):
            d.line([lerp(q[0], q[3], i / 40), lerp(q[1], q[2], i / 40)], fill=A((150, 156, 92), k * .5), width=1)
        for a0, b0, a1, b1 in ((0, 3, 1, 2), (1, 2, 0, 3)):
            d.polygon([q[a0], q[b0], lerp(q[b0], q[b1], .08), lerp(q[a0], q[a1], .08)], fill=A((52, 82, 62), k))
        tag(d, (q[1][0] + 260, q[0][1] - 20), "たたみの短い辺 約0.9m", 38, YEL, k)
    if s["thin"] > .01:
        p, q, k = flat[4], flat[5], s["thin"]
        yy, mx = (p[1] + q[1]) / 2, (p[0] + q[0]) / 2
        e0, e1 = mx + (p[0] - mx) * k, mx + (q[0] - mx) * k
        for e in (e0, e1):
            d.line([(e, yy - 24), (e, yy + 24)], fill=A(YEL, k), width=8)
        d.line([(e0, yy), (e1, yy)], fill=A(YEL, k), width=8)
        tx(d, (mx, yy - 46), "約1m", 64, YEL, k, reg="label")
    if s["hands"] > .01:
        y = 1.2
        a0, b0 = scr(mid(y), y, close.gz(mid(y), y)), scr(mid(y), y, close.gz(mid(y), y) + 1.7)
        stand(img, "hiker", *a0, a0[1] - b0[1], s["hands"])
        d = ImageDraw.Draw(img, "RGBA")
    if s["coin"] > .01:
        rng = np.random.default_rng(5)
        old = cl(s["coin"] - 1)
        for i in range(210):                                     # 米とお金(大きめに描く)
            y = rng.uniform(-1.6, 5.5)
            x = mid(y) + rng.normal(0, .25)
            k = cl(cl(s["coin"]) * 210 - i)
            if k <= 0:
                continue
            q, u = px(x, y, .02 + (1 - k) * .8), metre(x, y)
            if i % 4:
                r = u * .006 + 1
                d.ellipse([q[0] - r, q[1] - r * .6, q[0] + r, q[1] + r * .6], fill=A((250, 248, 236), k * (1 - old)))
            else:
                R, e = u * .034, .62
                gold = lerp((176, 134, 66), (128, 128, 98), old)
                d.ellipse([q[0] - R, q[1] - R * e + R * .16, q[0] + R, q[1] + R * e + R * .16], fill=A((70, 52, 28), k))
                d.ellipse([q[0] - R, q[1] - R * e, q[0] + R, q[1] + R * e], fill=A(gold, k), outline=A(lerp((232, 198, 128), (176, 178, 140), old), k), width=max(1, int(R * .12)))
                d.rectangle([q[0] - R * .24, q[1] - R * e * .24, q[0] + R * .24, q[1] + R * e * .24], fill=A((60, 46, 30), k))
    if s["shoes"] > .01:
        rng = np.random.default_rng(9)
        pts = [(mid(1.0) - .16, 1.0, 0.0, 0), (mid(1.0) + .12, 1.0, 0.0, 0)]
        for i in range(int(118 * max(s["shoes"] - 1, 0))):
            q, v, lay = rng.uniform(0, 1) ** .6, rng.uniform(0, 6.28), min(i / 118, 1) * .75
            pts.append((mid(2.4) + .62 * q * math.cos(v) * (1 - lay), 2.4 + .5 * q * math.sin(v) * (1 - lay), lay * .62 * (1 - q * .3), rng.uniform(-60, 60)))
        for x, y, zz, rot in sorted(pts, key=lambda p: (-p[1], p[2])):
            waraji(img, *scr(x, y, close.gz(mid(y), y) + zz + .02), metre(mid(y), y) * .27, rot, cl(s["shoes"]))
        d = ImageDraw.Draw(img, "RGBA")
    if s["stone"] > .01:
        y = 3.0
        x = mid(y) - .98
        q, u = px(x, y), metre(x, y) * .95
        d.ellipse([q[0] - u * .5, q[1] - u * .05, q[0] + u * .62, q[1] + u * .11], fill=(10, 14, 8, int(110 * s["stone"])))
        paste(img, _uba(int(u) // 4 * 4), q[0] - u / 2, q[1] - u * .92, s["stone"])
        d = ImageDraw.Draw(img, "RGBA")
    if s["side"] > .01:
        k = s["side"]
        tag(d, (330, 560), "新潟県", 64, BLUE, k * cl((13 - s["turn"]) / 6))
        tag(d, (1590, 560), "山形県", 64, GRN, k * cl((13 + s["turn"]) / 6))
        q = scr(mid(9), 9, close.gz(mid(9), 9))
        tag(d, (cl(q[0], 160, W - 160), q[1] - 50), "福島県", 50, ORG, k)
    end(img, c, "足もとはイメージ図／奥の山は " + GSI)


@rgb
def draw_walk(img, t, c):
    s = state(c, WALK0)
    if c.seg["scene"]["st"].get("near"):
        return draw_close(img, c, s)
    up = s["up"] if s["up"] > 60 else 24 + s["up"] * .6          # これより低いと、写真がぼやける
    sk = s["km"] + .0045 * c.t * cl(1.2 - up / 400)
    cam = walk_cam(sk, c.t + c.seg["start"], up, s["turn"])
    a = w.render(cam, q=.75, far=110., fog=42., strip=s["red"], bulge=.42)
    img.paste(Image.fromarray(a), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if up < 420:                                                 # 道の先の地名
        bigs = [f for f in c.active("big")]
        for n, k in POSTS:
            p = w.on_trail(k)
            z = w.ground(*p) + .004
            q = cam.px(*p, z)
            if q and .12 < q[2] < 3.2 and 260 < q[0] < W - 260 and 230 < q[1] < 800 and cam.seen(*p, z, .03) and not any(f["text"].startswith(n) for f in bigs):
                d.line([(q[0], q[1]), (q[0], q[1] - 60)], fill=A(WHITE), width=4)
                tx(d, (q[0], q[1] - 82), n, 36, WHITE)
    if s["pray"] > .01:
        N = 46
        for i in reversed(range(N)):                             # 白い着物の列(人は 1.6 倍に大きく描く)
            k = sk + .045 + i * .0105 + .0012 * math.sin(i * 7)
            p = w.on_trail(k) + np.array([.0005 * math.sin(i * 3.1), .0005 * math.cos(i * 5.2)])
            z = w.ground(*p)
            if cam.seen(*p, z + .0016, .03):
                b = cam.px(*p, z)
                h = .0017 * 1.6 / b[2] * W / 2 / cam.tf
                stand(img, "gyoja", b[0], b[1] - abs(math.sin(c.t * 3 + i)) * h * .02, max(h, 5), cl(s["pray"] * 3 - i / N * 2))
        d = ImageDraw.Draw(img, "RGBA")
    if s["prince"] > .01:                                        # 五つの王子(場所は坂の上に並べた見本)
        for i, n in enumerate(("一王子", "二王子", "三王子", "四王子", "五王子")):
            k = cl(s["prince"] - i)
            p = w.on_trail(4.66 + i * .075)
            q = cam.px(*p, w.ground(*p) + .003)
            if q and k > 0 and 100 < q[0] < W - 100 and q[1] < 900:
                y = q[1] - (60 + 80 * (i % 2)) * k
                x = q[0] + (-1) ** i * 120
                d.line([(q[0], q[1]), (x, y)], fill=A(WHITE, k * .8), width=4)
                tag(d, (x, y - 14), n, 34, YEL, k * cl(1 - (s["prince"] - i - 1) * 3))
    if s["climb"] > .01:
        climb(d, s["climb"])
    if s["side"] > .01:
        tag(d, (300, 600), "新潟県", 56, BLUE, s["side"])
        tag(d, (1620, 600), "山形県", 56, GRN, s["side"])
    end(img, c)


@lru_cache(maxsize=1)
def prof():
    g, p, _ = w.trail()
    return g[::4], np.array([w.ground(*q, .03) for q in p[::4]]) * 1000


def climb(d, k):
    """道の高さの線と、登りの合計。"""
    g, z = prof()
    x0, y0, ww, hh = 260, 620, 1400, 250
    d.rounded_rectangle([x0 - 60, y0 - 370, x0 + ww + 60, y0 + 40], 18, fill=(12, 16, 24, int(210 * cl(k * 3))))
    X = x0 + g / g[-1] * ww
    Y = y0 - (z - 1550) / 600 * hh
    n = max(2, int(len(g) * k))
    line = list(zip(X[:n].tolist(), Y[:n].tolist()))
    d.polygon([(X[0], y0)] + line + [(X[n - 1], y0)], fill=A(RED, .38))
    d.line(line, fill=A(YEL), width=6)
    up, tot = np.maximum(np.diff(z[:n]), 0).sum(), np.maximum(np.diff(z), 0).sum()
    tx(d, (x0 + 380, y0 - 318), f"登った高さの合計 約{int(round(790 * up / tot, -1))}m", 50, YEL, cl(k * 3))
    for nm, q in POSTS:
        if nm in ("三国岳", "種蒔山", "飯豊山", "御西小屋"):
            i = int(np.searchsorted(g, min(q, g[-1] - .01)))
            if i < n:
                tx(d, (X[i], Y[i] - 26), nm, 30, WHITE)
