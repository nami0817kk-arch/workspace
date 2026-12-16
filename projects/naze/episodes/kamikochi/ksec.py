"""sec: 川の道にそって縦に切った図(上高地〜中ノ湯〜安房峠〜平湯。高さは強調)。火山のふた・湖・うまっていく泥。"""
from __future__ import annotations

import math

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from base import A, GRN, ORG, RED, WHITE, YEL, arrow, cl, end, lerp, paste, rgb, tag, tx
from kcom import NOW, OLD, smoke
from kcut import stone, tower
from naze.config import H, W
from naze.kit import state
from world import _noise

#  河童橋からの km と、今の地面の高さ(国土地理院の標高で測った道ぞいの低い所)・昔の川底(大正池の 1200m だけが穴の記録、ほかは想像)
SX = [-9, -5.5, -3, -1, 0, 2.7, 3.3, 4.2, 5.0, 5.75, 6.2, 6.8, 7.9, 8.5, 9.0, 9.6, 10.2, 11.5, 14]
SZ = [1600, 1562, 1530, 1514, 1506, 1498, 1492, 1440, 1331, 1300, 1560, 1700, 1792, 1770, 1580, 1390, 1275, 1161, 980]
OX = [-9, -5.5, -3, 0, 2.7, 4.8, 5.8, 7.9, 9.4, 10.6, 14]
OZ = [1440, 1360, 1295, 1240, 1200, 1175, 1155, 1130, 1105, 1085, 940]
SEC0 = dict(cx=4.6, w=13., cz=1440., fill=1., mud=0., cap=1., old=0., lev=0., names=1., lv=0., abo=0., tocho=0., sky=0., tower=0., lava=0., tun=0., fall=0., erupt=0., back=0., q=0., len=0., dep=0., dig=0., stones=0., stop=0.)


@numba.njit(parallel=True, fastmath=True, cache=True)
def _sec(out, X, now, old, top, lev, lava, t, kz, z0):
    """1 列ずつ: 空・水・火山のふた・うめた泥と砂・もとの岩。"""
    R, C = out.shape[0], out.shape[1]
    for x in numba.prange(C):
        s = X[x]
        for y in range(R):
            z = z0 - y * kz
            if z > top[x]:
                if z < lev and s < 6.15:
                    k = min((lev - z) / 260, 1.0)
                    n = _noise(s * 9 + t * .25, z * .05) * .10 + .95
                    r, g, b = (86 - 56 * k) * n, (166 - 88 * k) * n, (206 - 66 * k) * n
                    if lev - z < 2.2 * kz:
                        r, g, b = 214., 240., 252.
                else:
                    u = y / R
                    r, g, b = 112 + 96 * u, 156 + 66 * u, 206 + 28 * u
                    if z < _noise(s * 1.3 + 4, 2.0) * 190 + _noise(s * 4.1, 7.0) * 60 + 1640:
                        r, g, b = r * .80 + 10, g * .82 + 14, b * .84 + 14
            elif z > old[x]:
                n = _noise(s * 60, z * .30) * .22 + _noise(s * 170, z * .9) * .16
                if s > 5.95:                                   # 火山の岩と灰
                    n2 = _noise(s * 12, z * .045 + s * 1.2)
                    r, g, b = 112 + 40 * n2 + 70 * n, 80 + 26 * n2 + 60 * n, 70 + 20 * n2 + 54 * n
                    if lava > 0:
                        c0 = old[x] + 62 + 26 * _noise(s * 2.0, 1.0)
                        if c0 < z < c0 + 66:
                            r += (70 + 40 * n - r) * lava; g += (48 + 26 * n - g) * lava; b += (58 + 30 * n - b) * lava
                        elif c0 - 26 < z <= c0 or c0 + 66 <= z < c0 + 92 or z < old[x] + 22:
                            p0 = _noise(s * 46, z * .16)
                            r += (150 + 90 * p0 - r) * lava; g += (132 + 80 * p0 - g) * lava; b += (96 + 60 * p0 - b) * lava
                else:                                          # 湖の泥、その上に川の砂
                    ly = _noise(.4, z * .11 + _noise(s * .9, 3.) * 2.2)
                    if now[x] - z < 115:
                        r, g, b = 196 - 34 * ly + 50 * n, 172 - 32 * ly + 44 * n, 126 - 26 * ly + 36 * n
                    else:
                        r, g, b = 122 - 34 * ly + 46 * n, 126 - 28 * ly + 46 * n, 122 - 14 * ly + 44 * n
                    if z < old[x] + 18:
                        p0 = _noise(s * 46, z * .20)
                        r, g, b = 110 + 110 * p0, 104 + 104 * p0, 96 + 92 * p0
                if top[x] - z < 2.2 * kz + 5 and (z > lev or s > 6.):
                    r, g, b = 92., 124., 62.
            else:
                n = _noise(s * 50, z * .22) * .3 + _noise(s * 9 + z * .03, z * .04) * .5
                k = 1 - min((old[x] - z) / 420, 1.0) * .5
                r, g, b = (78 + 46 * n) * k, (72 + 42 * n) * k, (74 + 42 * n) * k
            out[y, x, 0], out[y, x, 1], out[y, x, 2] = r, g, b


@rgb
def draw_sec(img, t, c):
    s, sc = state(c, SEC0), c.seg["scene"]["st"]
    ww = s["w"] * (1 - .004 * min(c.t, 12))
    kx = ww / W
    kz = kx * 1000 / 4.6                                         # 高さを約4.6倍に
    x0 = s["cx"] - ww / 2 + .05 * math.sin(c.t * .4)
    z0 = s["cz"] + 500 * kz
    X = x0 + np.arange(W) * kx
    now, old = np.interp(X, SX, SZ), np.interp(X, OX, OZ)
    now = cv2.GaussianBlur(now[None].astype(np.float32), (0, 0), .12 / kx).ravel().astype(float)
    up = X < 5.97
    top = old + (now - old) * np.where(up, s["fill"], s["cap"])
    if s["mud"] > 0:                                             # 湖が泥と砂でうまる
        top = np.where(up, np.maximum(top, old + (np.minimum(now, 1496) - old) * s["mud"]), top)
    out = np.zeros((H, W, 3), np.float32)
    _sec(out, X, now, old, top.astype(float), s["lev"], s["lava"], c.t, kz, z0)
    img.paste(Image.fromarray(out.clip(0, 255).astype(np.uint8)), (0, 0))

    def P(x, z):
        return (x - x0) / kx, (z0 - z) / kz

    def tp(x):
        return float(np.interp(x, X, top))

    def bed(x):
        return float(np.interp(x, OX, OZ))
    if s["erupt"] > .01:                                         # 白谷山がくずれる
        q = P(8.0, tp(8.0))
        smoke(img, q[0], q[1] + 6, 260 * cl(s["erupt"]), c.t + 5, cl(s["erupt"]), dark=.35)
    d = ImageDraw.Draw(img, "RGBA")
    if s["old"] > .01:                                           # 昔の川
        g = [P(x, bed(x) + 10) for x in np.linspace(x0, x0 + ww, 60)]
        g = g[:max(2, int(60 * cl(s["old"])))]
        d.line(g, fill=A((60, 30, 0), .6), width=20, joint="curve")
        d.line(g, fill=A(OLD), width=12, joint="curve")
        for i in range(9):
            q = g[int(((i / 9 + c.t * .06) % 1) * (len(g) - 1))]
            d.line([(q[0] - 16, q[1] - 1), (q[0] + 16, q[1] + 1)], fill=A(WHITE, .9), width=5)
    if s["erupt"] > .01:
        q = P(8.0, tp(8.0))
        tx(d, (q[0] - 40, 246), "白谷山の噴火", 54, (255, 190, 160), cl(s["erupt"] * 2 - 1) * cl(1 - s["stop"]), reg="label")
    if s["fall"] > .01:
        rg = np.random.default_rng(2)
        for i in range(130):
            a, b, e = rg.uniform(0, 1, 3)
            u = (c.t * (.5 + .4 * b) + a) % 1
            x = 6.15 + 3.6 * e
            q = P(x - (1 - u) * .25 * (1 if x < 8 else -1), tp(x) + (1 - u) ** 1.3 * (380 + 160 * b))
            r = 5 + 13 * a
            if q[1] > 110:
                d.polygon([(q[0] + r * math.cos(j * 1.05 + i + u * 5) * (.7 + .17 * ((i * j) % 3)), q[1] + r * math.sin(j * 1.05 + i + u * 5)) for j in range(6)], fill=A((108 + 40 * b, 84 + 30 * b, 70 + 24 * b), s["fall"]))
    n = s["names"]
    if n > .01:
        for x, nm, on in ((0, "河童橋", 1), (2.7, "大正池", 1), (5.75, "中ノ湯", cl(2 - s["stones"]) * cl(1 - s["tocho"] * 2)), (7.9, "安房峠", s["cap"]), (10.2, "平湯", 1)):
            q = P(x, max(tp(x), s["lev"] if x < 6 else 0))
            if 110 < q[0] < W - 110 and q[1] > 180 and nm not in sc.get("skip", ()):
                d.line([q, (q[0], q[1] - 40)], fill=A(WHITE, n * on), width=4)
                tx(d, (q[0], q[1] - 62), nm, 42, WHITE, n * on)
        tx(d, (52, 122), "← 上高地の奥（長野県）", 34, GRN, n, anchor="lm")
        tx(d, (W - 52, 186), "岐阜県 →", 40, ORG, n, anchor="rm")
        tx(d, (52, 166), "高さは強調しています", 26, (236, 232, 222), .9 * n, anchor="lm")
    if s["abo"] > .01:                                           # 峠は 300m 近く高い
        a, b, m = P(2.7, 1498), P(7.9, 1498), P(7.9, 1792)
        e = lerp(a, b, cl(s["abo"]))
        for i in range(0, 30, 2):
            d.line([lerp(a, e, i / 30), lerp(a, e, (i + 1) / 30)], fill=A(WHITE), width=4)
        q = cl(s["abo"] - 1)
        arrow(d, b, lerp(b, m, q), YEL, 10, q, 34)
        tag(d, (b[0] + 190, (b[1] + m[1]) / 2 + 30), "約300m", 56, YEL, q)
    if s["stop"] > .01:
        q, r = P(6.6, 1330), 74
        for e in (-1, 1):
            d.line([(q[0] - r, q[1] - e * r), (q[0] + r, q[1] + e * r)], fill=A(RED, s["stop"]), width=20)
        tag(d, (q[0] + 10, q[1] + 215), "出口がふさがった", 50, (255, 170, 150), s["stop"])
    if s["lv"] > .01:                                            # 昔の川底と、中ノ湯の今の川底
        k3 = cl(s["lv"] - 2)
        for x, z, nm, col, kk, sx in ((2.7, 1200, "昔の川底 約1,200m", OLD, cl(s["lv"]), -10), (5.75, 1300, "今の中ノ湯の川底 約1,300m", NOW, cl(s["lv"] - 1), 170)):
            q, e = P(x, z), [P(v, z) for v in (2.2, 6.6)]
            for i in range(0, 40, 2):
                if i / 40 < kk:
                    d.line([lerp(*e, i / 40), lerp(*e, (i + 1) / 40)], fill=A(col), width=5)
            d.ellipse([q[0] - 12, q[1] - 12, q[0] + 12, q[1] + 12], fill=A(col, kk), outline=A(WHITE, kk), width=3)
            tag(d, (q[0] + sx, q[1] + (50 if z == 1200 else -180)), nm, 44, col, kk)
        q0, q1 = P(6.45, 1200), P(6.45, 1300)
        arrow(d, q0, lerp(q0, q1, k3), YEL, 10, k3, 30)
        tag(d, (q0[0] + 190, (q0[1] + q1[1]) / 2 + 6), "100m 高い", 52, YEL, k3)
    if s["back"] > .01:                                          # 水は登れない
        a, b, r = P(3.6, 1200), P(5.6, 1290), 44
        arrow(d, a, lerp(a, b, .55 + .12 * math.sin(c.t * 3)), NOW, 13, s["back"], 40)
        for e in (-1, 1):
            d.line([(b[0] - r, b[1] - e * r), (b[0] + r, b[1] + e * r)], fill=A(RED, s["back"]), width=15)
    if s["tun"] > .01:                                           # 安房トンネル(高さは見本)
        a, b = P(6.1, 1420), P(9.5, 1330)
        m = lerp(a, b, cl(s["tun"]))
        d.line([a, m], fill=A((20, 20, 24)), width=26)
        d.line([a, m], fill=A((250, 220, 140)), width=10)
        tag(d, (lerp(a, b, .5)[0], lerp(a, b, .5)[1] - 56), "安房トンネル", 48, YEL, cl(s["tun"] * 2 - 1))
    if s["lava"] > .3:
        for x, dz, nm, col, k in ((7.35, 110, "古い溶岩", (220, 180, 190), cl(s["lava"] * 2 - 1) * cl(3 - s["stones"] * 2)), (8.75, 182, "川の石の層", (236, 190, 120), cl(s["stones"])), (8.75, 34, "川の石の層", (236, 190, 120), cl(s["stones"]))):
            tag(d, P(x, bed(x) + dz), nm, 40, col, k)
    if s["stones"] > 1.01:                                       # 穂高の石を大きく
        k = cl(s["stones"] - 1)
        for i, (x, y, r) in enumerate(((430, 520, 110), (610, 580, 80), (560, 420, 66))):
            st = stone(int(r * k) + 2, 21 + i, 1.)
            paste(img, st, x - st.width / 2, y - st.height / 2 + 6 * math.sin(c.t * 1.4 + i), k)
        tag(d, (510, 300), "穂高の石", 60, (255, 176, 150), k)
    build(d, s, P, bed, kz)
    if s["dig"] > .01:                                           # 長野側の谷が 250m けずられた
        k = cl(s["dig"])
        a, b = P(4.55, 1560), P(4.55, 1560 - 250 * k)
        arrow(d, a, b, YEL, 12, 1, 38)
        tag(d, (a[0] - 180, (a[1] + b[1]) / 2), "約250m", 58, YEL, cl(k * 2 - 1))
    if s["len"] > .01:
        a, b = P(-6.0, 1500), P(5.95, 1500)
        m, y = lerp(b, a, cl(s["len"])), a[1] - 150
        d.line([(b[0], y), (m[0], y)], fill=A(YEL), width=8)
        for e in (b[0], m[0]):
            d.line([(e, y - 18), (e, y + 18)], fill=A(YEL), width=8)
        tag(d, ((a[0] + b[0]) / 2, y - 54), "長さ 約12km", 58, YEL, cl(s["len"] * 2 - 1))
    if s["dep"] > .01:
        a, b = P(5.4, s["lev"]), P(5.4, bed(5.4))
        arrow(d, a, lerp(a, b, cl(s["dep"])), YEL, 10, 1, 32)
        tag(d, (a[0] - 190, (a[1] + b[1]) / 2), "深さ 約400m", 54, YEL, cl(s["dep"] * 2 - 1))
    if s["q"] > .01:
        tx(d, P(8, 1330), "？", 220, YEL, s["q"] * (.8 + .2 * math.sin(c.t * 4)))
    end(img, c, "出典：国土地理院の標高と、" + sc.get("src", "信州大学の資料") + "をもとに作成。地下のようすは想像図")


def build(d, s, P, bed, kz):
    """高さのくらべ: 東京タワー・東京都庁・東京スカイツリー(足もとは昔の川底)。"""
    if s["tower"] > .01:
        b, k = P(5.4, bed(5.4)), cl(s["tower"])
        tower(d, b[0], b[1], 333 / kz * k)
        tag(d, (b[0] - 290, b[1] - 333 / kz * .5), "東京タワー 333m", 46, WHITE, cl(k * 2 - 1))
    k = cl(s["tocho"])
    if k > .01:
        b, h = P(5.3, 1310), 243 / kz * k
        for e in (-1, 1):
            d.rectangle([b[0] + e * h * .17 - h * .08, b[1] - h, b[0] + e * h * .17 + h * .08, b[1]], fill=A((206, 210, 218)), outline=A((70, 76, 90)), width=3)
        d.rectangle([b[0] - h * .25, b[1] - h * .66, b[0] + h * .25, b[1]], fill=A((190, 196, 206)), outline=A((70, 76, 90)), width=3)
        for i in range(1, 12):
            y = b[1] - h * .66 * i / 12
            d.line([(b[0] - h * .24, y), (b[0] + h * .24, y)], fill=A((110, 118, 134)), width=2)
        tag(d, (b[0] + 330, b[1] - h * .85), "東京都庁 約243m", 48, YEL, cl(k * 2 - 1))
    k = cl(s["sky"])
    if k > .01:
        b, h = P(7.9, bed(7.9)), 634 / kz * k
        for e0, w0, w1 in ((0, .055, .020),):
            d.polygon([(b[0] - h * w0, b[1]), (b[0] + h * w0, b[1]), (b[0] + h * w1, b[1] - h * .78), (b[0] - h * w1, b[1] - h * .78)], fill=A((226, 236, 246), .95), outline=A((90, 110, 140)))
        for u in (.55, .71):
            d.ellipse([b[0] - h * .045, b[1] - h * (u + .025), b[0] + h * .045, b[1] - h * (u - .02)], fill=A((190, 206, 226)), outline=A((80, 100, 130)), width=2)
        d.line([(b[0], b[1] - h * .78), (b[0], b[1] - h)], fill=A((240, 246, 252)), width=6)
        tag(d, (b[0] + 350, b[1] - h * .66), "東京スカイツリー 634m", 46, YEL, cl(k * 2 - 1))
