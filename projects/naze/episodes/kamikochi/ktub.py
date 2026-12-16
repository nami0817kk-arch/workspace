"""tub: 左右でふちの高さがちがうお風呂と、同じしくみの湖(しくみの図)。rock 0 がお風呂、1 が山の湖。"""
from __future__ import annotations

import math

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from base import A, GRN, ORG, WHITE, YEL, cl, end, lerp, rgb, tag, tx
from naze.config import H, W
from naze.kit import state
from world import _noise

TUB0 = dict(rock=0., lev=.25, l=.62, r=.62, tap=0., spill=0., cut=0., names=0., low=0., fault=0., quake=0., burst=0., num=0.)


@numba.njit(parallel=True, fastmath=True, cache=True)
def _tub(a, gy, wy, lip, k, t):
    R, C = a.shape[0], a.shape[1]
    for x in numba.prange(C):
        g = gy[x]
        for y in range(R):
            if y > g:
                de = y - g
                n = _noise(x * .035, y * .035) * .5 + _noise(x * .16, y * .16) * .35
                v = min(max((x - 1150 - .35 * de + 60 * n) / 90, 0.0), 1.0)
                r0, g0, b0 = 104 + 60 * n + 26 * v, 94 + 54 * n - 8 * v, 84 + 46 * n - 16 * v
                if de < 12:
                    r0, g0, b0 = 92., 124., 62.
                e = 1 - min(de / 520, 1.0) * .4
                w0 = 214 - min(de, 60.) * .9 + 12 * n          # お風呂の白いふち
                if de > 46:
                    w0 = 120 - min(de - 46, 300.) * .16
                a[y, x, 0], a[y, x, 1], a[y, x, 2] = r0 * e * k + w0 * .96 * (1 - k), g0 * e * k + w0 * (1 - k), b0 * e * k + w0 * 1.04 * (1 - k)
            elif y > wy and lip <= x < 1480:
                u = min((y - wy) / 420, 1.0)
                n = 1 + .02 * math.sin(x * .011 + t * .8 + y * .02)
                a[y, x, 0], a[y, x, 1], a[y, x, 2] = (104 - 62 * u) * n, (190 - 84 * u) * n, (232 - 64 * u) * n
                if y - wy < 5:
                    a[y, x, 0], a[y, x, 1], a[y, x, 2] = 226., 246., 255.


@rgb
def draw_tub(img, t, c):
    s = state(c, TUB0)
    k = cl(s["rock"])
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array(lerp((58, 74, 96), (112, 156, 206), k), np.float32) * (1 - yy) + np.array(lerp((34, 42, 56), (206, 222, 232), k), np.float32) * yy, (H, W, 3)).copy()
    sh = 9 * s["quake"] * math.sin(c.t * 41)
    base, xl, xr = 830., 520., 1400.
    yl = base - 620 * s["l"] + 130 * cl(s["cut"]) + 170 * cl(s["burst"]) + sh
    yr = base - 620 * s["r"] + sh
    sl = 30 + 220 * k
    bx = [0, 60, xl - 90 - sl * .3, xl, xl + 50 + sl * .55, xr - 50 - sl * .9, xr, xr + 90 + sl * .4, W]
    by = [base + 10 - 60 * k, base + 10 - 40 * k, yl + 46 + 60 * k, yl, base - 30, base - 30, yr, yr + 30 + 70 * k, yr + 190 * k + (base - yr) * (1 - k)]
    gy = cv2.GaussianBlur(np.interp(np.arange(W, dtype=float), bx, by)[None].astype(np.float32), (0, 0), 6 + 12 * k).ravel()
    if k > .02:
        gy = gy + cv2.GaussianBlur(np.random.default_rng(3).standard_normal((1, W)).astype(np.float32), (0, 0), 9).ravel() * 26 * k
    lip = int(np.argmin(gy[int(xl) - 60:int(xl) + 60]) + xl - 60)
    ly = float(gy[lip])
    wy = max(base - 30 - 620 * s["lev"], ly)                     # 低いふちより上には、たまらない
    _tub(a, gy.astype(float), wy, lip, k, c.t)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["tap"] > .01:                                           # 蛇口(湖では流れこむ川)
        x, y0, o = 1010 + 60 * k, 300 - 110 * k, cl(1 - 2 * k)
        if o > 0:
            met, dk = A((196, 204, 214), o), A((90, 100, 114), o)
            d.rounded_rectangle([x - 36, y0 - 60, x + 190, y0 - 20], 14, fill=met, outline=dk, width=3)
            d.rounded_rectangle([x - 36, y0 - 60, x + 4, y0 + 22], 12, fill=met, outline=dk, width=3)
            d.rectangle([x + 60, y0 - 92, x + 120, y0 - 58], fill=A((226, 90, 70), o))
        x -= 16 * (1 - k)
        for i in range(-3, 4):
            d.line([(x + i * 5, y0 + 22), (x + i * 5 + 3 * math.sin(c.t * 9 + i), wy)], fill=A((170, 220, 255), .75 * s["tap"]), width=5)
        for i in range(5):
            r = 20 + (c.t * 90 + i * 34) % 170
            d.ellipse([x - r, wy - r * .10, x + r, wy + r * .10], outline=A(WHITE, .5 * (1 - r / 190) * s["tap"]), width=3)
    if s["spill"] > .01 and wy <= ly + 2:                        # あふれる水
        g = [(x, float(gy[x]) - 5) for x in range(lip + 20, 8, -8)]
        n = max(2, int(len(g) * cl(s["spill"])))
        d.line(g[:n], fill=A(lerp((96, 180, 236), (150, 120, 92), cl(s["burst"]) * .8), .95), width=int(16 + 26 * cl(s["burst"]) + 10 * cl(s["cut"])), joint="curve")
        for i in range(26):
            q = g[int(((i * .618 + c.t * .9) % 1) * (n - 1))]
            d.line([(q[0] + 12, q[1] - 11 + (i % 5) * 3), (q[0] - 12, q[1] + (i % 5) * 3 - 6)], fill=A(WHITE, .75), width=4)
    if s["names"] > .01:
        tag(d, (1590, yr - 70), "岐阜側のふち", 50, ORG, s["names"])
        tag(d, (300, ly - 70), "長野側のふち", 50, GRN, s["names"])
    if s["low"] > .01:
        r = 60 + 6 * math.sin(c.t * 4)
        d.ellipse([lip - r, ly - r * .7, lip + r, ly + r * .7], outline=A(YEL, s["low"]), width=8)
        tag(d, (lip + 210, ly - 130), "いちばん低い", 50, YEL, s["low"])
    if s["num"] > .01:
        tx(d, (lip - 220, ly + 110), "高さ 約1,500m", 46, WHITE, s["num"], reg="label")
    if s["fault"] > .01:                                         # 断層
        g = [(lip - 10 + 14 * math.sin(i * 1.7) + i * 5, ly + i * 34) for i in range(14)]
        for i in range(13):
            if i / 13 < s["fault"]:
                d.line([g[i], g[i + 1]], fill=A((255, 92, 60)), width=10)
        tag(d, (lip - 170, ly + 220), "断層", 52, (255, 150, 120), cl(s["fault"] * 2 - 1))
    if s["burst"] > .01:
        tag(d, (330, 260), "出口がこわれた", 54, (255, 170, 150), cl(s["burst"] * 2))
    end(img, c, "ふちの高さのちがいを見せる、しくみの図" + ("。出典：松本市の資料をもとに作成" if k > .5 else ""))
