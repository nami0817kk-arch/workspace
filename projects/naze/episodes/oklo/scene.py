"""オクロの回だけの絵: ground(地面の断面と炉)・route(地図)・atoms(粒の列)・meter(検査の目盛り)・clue(手がかりの札)。残りは scene2.py。
炉の大きさ・地層の形は、公表された断面図(Cowan 1976・Gauthier-Lafaye 2002)を簡略にした概念図。"""
from __future__ import annotations

import math
from functools import lru_cache, wraps
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

from naze import kit
from naze import stage as sg
from naze import worldmap as wm
from naze.config import H, W
from naze.kit import common_fx, ease, state

D = Path(__file__).parent
YEL, WHITE = sg.YEL, sg.WHITE
RED, ORG, BLUE, GRAY, GRN = (255, 92, 72), (255, 160, 60), (90, 180, 240), (138, 146, 158), (120, 196, 110)
NIGHT = (24, 33, 48)


def rgb_draw(f):
    """RGB の上で描く(RGBA に半透明で描くと穴が開く)。"""
    @wraps(f)
    def g(img, t, c):
        a = Image.new("RGB", img.size)
        f(a, t, c)
        img.paste(a, (0, 0))
    return g


def A(col, a=1.0):
    return tuple(int(v) for v in col[:3]) + (int(255 * min(max(a, 0), 1)),)


def cl(v, a=0.0, b=1.0):
    return min(max(v, a), b)


def tx(d, xy, s, size=40, col=WHITE, a=1.0, anchor="mm"):
    if a > 0.01:
        sg.stext(d, xy, s, sg.F("YuGothB.ttc", int(size)), A(col, a), anchor=anchor)


def arrow(d, p, q, col, w=10, a=1.0, size=34):
    if a > 0.01:
        d.line([p, q], fill=A(col, a), width=w)
        sg.arrow_head(d, p, q, A(col, a), size)


def lerp(p, q, u):
    return p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u


def glow(img, x, y, r, col, a, flat=1.0):
    """丸いにじんだ光を足す。flat<1 で横長。"""
    x0, y0, x1, y1 = max(0, int(x - r)), max(0, int(y - r * flat)), min(W, int(x + r)), min(H, int(y + r * flat))
    if a < 0.01 or r < 2 or x1 <= x0 or y1 <= y0:
        return
    b = np.asarray(img.crop((x0, y0, x1, y1))).astype(np.float32)
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    k = np.minimum(np.clip(1 - np.sqrt((xx - x) ** 2 + ((yy - y) / flat) ** 2) / r, 0, 1) ** 1.7 * a, 1)
    b += (np.array(col, np.float32) - b * .35) * k[..., None]
    img.paste(Image.fromarray(np.clip(b, 0, 255).astype(np.uint8)), (x0, y0))


@lru_cache(maxsize=None)
def noise(h, w, sx, sy, seed):
    a = kit._vnoise(h, w, sx, sy, seed)
    return a / max(float(np.abs(a).max()), 1e-6)


@lru_cache(maxsize=None)
def ball(r, col):
    """陰のある玉(縁をなめらかに)。"""
    R = r * 2 + 4
    yy, xx = np.mgrid[0:R, 0:R].astype(np.float32) - R / 2 + .5
    q = np.sqrt(xx * xx + yy * yy)
    lit = np.clip(1.12 - np.sqrt((xx + r * .35) ** 2 + (yy + r * .4) ** 2) / (r * 1.9), .35, 1.1)[..., None]
    hi = np.clip(1 - np.sqrt((xx + r * .35) ** 2 + (yy + r * .42) ** 2) / (r * .42), 0, 1)[..., None] * 90
    o = np.dstack([np.clip(np.array(col, np.float32) * lit + hi, 0, 255), np.clip(r - q + .5, 0, 1) * 255])
    return Image.fromarray(o.astype(np.uint8), "RGBA")


def put(img, x, y, r, col, a=1.0):
    r = int(r)
    if r < 1 or a < .02:
        return
    s = ball(r, tuple(int(v) for v in col[:3]))
    m = s.getchannel("A")
    img.paste(s, (int(x - r - 2), int(y - r - 2)), m if a > .98 else m.point(lambda v: int(v * a)))


@lru_cache(maxsize=None)
def backdrop(col=NIGHT, seed=3):
    k = 1 + noise(H, W, 180, 180, seed) * .16 + noise(H, W, 3, 3, seed + 1) * .03
    yy = np.linspace(1.18, .82, H, dtype=np.float32)[:, None]
    return Image.fromarray(sg.grade(np.clip(np.array(col, np.float32) * (k * yy)[..., None], 0, 255).astype(np.uint8), .4))


def shade(img):
    """右上の出典の字が読めるように、上の帯を暗くする。"""
    a = np.asarray(img.crop((0, 0, W, 110))).astype(np.float32) * np.linspace(.3, 1, 110, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))


def end(img, c, credit="概念図", view=None):
    c.view = view
    c.seg["_credit"] = credit
    common_fx(ImageDraw.Draw(img, "RGBA"), c)


# ---- 地面の断面 ------------------------------------------------------------------------------------------
GW, GH, SLOPE = 3840, 2160, .34
CX, CY = 2000, 1270                                           # 主な炉の真ん中
SURF = 560


def ore(x):
    return CY + (x - CX) * SLOPE


def _bands(a, pal):
    """層の色を塗る。pal: [(境の y の関数, 色, きめ)]"""
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n1, n2 = cv2.resize(noise(540, 960, 60, 14, 21), (w, h)), cv2.resize(noise(1080, 1920, 5, 2, 22), (w, h))
    wav = cv2.resize(noise(540, 960, 120, 120, 23), (w, h)) * (34 if h > H else 10)
    for f, col, g in pal:
        y0 = f(xx) + wav
        k = np.clip((yy - y0) / 3, 0, 1)
        v = np.array(col, np.float32) * (1 + n1 * g + n2 * .13 + .05 * np.sin((yy - y0) / 17 + n1 * 3))[..., None]
        a = a * (1 - k[..., None]) + v * k[..., None]
    return a


def jungle(d, rng, y, w, n, k=1.0):
    """森の茂み(奥から手前へ)。"""
    for row in range(3):
        for _ in range(n):
            x, r = rng.uniform(0, w), rng.uniform(34, 74) * k
            yy, g = y - rng.uniform(60, 130) * k * (1 - row * .3), 62 + row * 22 + rng.uniform(-10, 14)
            if row == 2 or rng.random() < .25:
                d.line([(x, yy), (x, y + 10)], fill=(70, 56, 42), width=max(2, int(8 * k)))
            for _ in range(7):
                q, s = rng.uniform(-r, r), rng.uniform(.4, .75) * r
                e = rng.uniform(-r * .5, r * .3)
                gg = g + rng.uniform(-9, 16) - e * .25
                d.ellipse([x + q - s, yy + e - s * .8, x + q + s, yy + e + s * .8], fill=(int(gg * .55), int(gg * 1.12), int(gg * .5)))


@lru_cache(maxsize=None)
def _world():
    a = np.zeros((GH, GW, 3), np.float32)
    yy = np.linspace(0, 1, SURF + 60)[:, None, None]
    a[:SURF + 60] = np.array([120, 168, 206], np.float32) * (1 - yy) + np.array([222, 226, 210], np.float32) * yy
    a = _bands(a, [(lambda x: 0 * x + SURF, (112, 74, 48), .14), (lambda x: 0 * x + SURF + 110, (74, 70, 76), .22),
                   (lambda x: np.maximum(ore(x) - 330, SURF + 120), (92, 86, 84), .2), (lambda x: np.maximum(ore(x) - 60, SURF + 130), (58, 52, 42), .3),
                   (lambda x: np.maximum(ore(x) + 60, SURF + 140), (176, 142, 100), .16), (lambda x: ore(x) + 560, (134, 98, 88), .2)])
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d, rng = ImageDraw.Draw(im, "RGBA"), np.random.default_rng(4)
    for _ in range(2600):                                                  # 鉱石の層の黄色い粒
        x = rng.uniform(0, GW)
        y, r = ore(x) + rng.normal(0, 30), rng.uniform(2, 6)
        if y > SURF + 140:
            d.ellipse([x - r, y - r * .7, x + r, y + r * .7], fill=(226, 186, 52, int(rng.uniform(90, 210))))
    jungle(d, rng, SURF + 8, GW, 120)
    return np.clip((np.asarray(im).astype(np.float32) - 128) * 1.06 + 122, 0, 255).astype(np.uint8)   # sg.grade は画面と同じ大きさだけ


LENS = [(CX + dx, r) for dx, r in ((-1500, 90), (-1240, 70), (-1010, 110), (-760, 80), (-520, 100), (-330, 60), (330, 80), (540, 110), (760, 70), (960, 100), (1180, 80), (1390, 110), (1600, 70), (1740, 60))]


def _lens(P, x, y, L, h, n=26):
    """層にそった、うすいレンズの形(画面の点)。"""
    q = [(L * math.cos(v), h * math.sin(v)) for v in np.linspace(0, 2 * math.pi, n * 2)]
    return [P(x + u, y + u * SLOPE + v) for u, v in q]


PIT = [(CX - 900, SURF - 4), (CX - 800, SURF + 190), (CX - 700, SURF + 190), (CX - 560, SURF + 400), (CX - 450, SURF + 400), (CX - 330, ore(CX - 330) - 62),
       (CX + 250, ore(CX + 250) - 62), (CX + 330, SURF + 560), (CX + 430, SURF + 560), (CX + 520, SURF + 340), (CX + 640, SURF + 340), (CX + 760, SURF - 4)]


@rgb_draw
def draw_ground(img, t, c):
    s = state(c, dict(glow=0., zoom=1., pit=0., flood=0., many=0., drill=0., core=0., ash=0., near=0., size=0., bus=0., wet=0., thick=0., oxy=0., clay=0., oil=0., leak=0., dug=0., bang=0., depth=0., bldg=0.))
    if s["bang"] > .5:
        return _bang(img, t, c, s)
    T = c.seg["start"] + t
    z = max(.505, .5 * max(s["zoom"], .4) ** .92 + .06) * (1 + .006 * min(c.t, 14))
    u = cl((s["zoom"] - .4) / .9)
    if s["pit"] > 0:
        u *= .55
    vx, vy = cl(CX, W / 2 / z, GW - W / 2 / z), cl((CY + 40 / z) * u + 980 * (1 - u), H / 2 / z, GH - H / 2 / z)
    a = cv2.warpAffine(_world(), np.array([[z, 0, W / 2 - z * vx], [0, z, H / 2 - z * vy]], np.float32), (W, H), flags=cv2.INTER_LINEAR)
    img.paste(Image.fromarray(a), (0, 0))
    shade(img)

    def P(x, y):
        return W / 2 + z * (x - vx), H / 2 + z * (y - vy)
    d = ImageDraw.Draw(img, "RGBA")
    if s["oil"] > .01:
        d.polygon(_lens(P, CX, CY, 330 + 80 * s["oil"], 92 + 36 * s["oil"]), fill=A((14, 12, 12), s["oil"] * .92))
    if s["clay"] > .01:
        d.polygon(_lens(P, CX, CY, 330, 92), fill=A((150, 168, 150), s["clay"] * .9))
    beat = .82 + .18 * math.sin(T * 2.6)
    R = [(CX, 230, 44, 1.0)] + [(x, r * .9, 24, s["many"]) for x, r in LENS if s["many"] > .01]
    for i, (x, L, h, on) in enumerate(R):
        on = cl(on * len(R) - i * .8) if i else 1
        if on < .02:
            continue
        g, (px, py) = s["glow"] * on * beat, P(x, ore(x))
        if s["pit"] > 0 and CX - 900 < x < CX + 760:
            g *= 1 - s["dug"]
        d = ImageDraw.Draw(img, "RGBA")
        d.polygon(_lens(P, x, ore(x), L, h), fill=A((34, 28, 26), on * .96))
        if g > .01:
            glow(img, px, py, z * L * 2.3, (255, 112, 24), g * .75, .6)
            d = ImageDraw.Draw(img, "RGBA")
            d.polygon(_lens(P, x, ore(x), L * .94, h * .8), fill=A((255, 138, 34), g * .75))
            d.polygon(_lens(P, x, ore(x), L * .7, h * .45), fill=A((255, 226, 130), g * .8))
    if s["ash"] > .01:
        rng = np.random.default_rng(8)
        for i in range(90):
            v, q = rng.uniform(0, 6.28), rng.uniform(0, 1) ** .5
            x, y = CX + 205 * q * math.cos(v), 34 * q * math.sin(v)
            px, py = P(x, ore(x) + y)
            put(img, px, py, max(3, 7 * z), ((160, 230, 240), (240, 160, 220), (170, 240, 150))[i % 3], s["ash"])
            if i % 5 == 0 and s["leak"] > .01:
                k = (T * .16 + i * .137) % 1
                put(img, px + (260 * k + 60) * z * 1.6, py - 230 * k * z + 20 * math.sin(k * 9 + i), max(3, 6 * z), (120, 200, 255), s["leak"] * math.sin(k * math.pi))
    d = ImageDraw.Draw(img, "RGBA")
    if s["near"] > .01:
        for x, w, lab, col in ((CX, 270, "灰がある", YEL), (CX + 600, 150, "灰がない", WHITE), (CX - 560, 150, "灰がない", WHITE)):
            q = _lens(P, x, ore(x), w, 88)
            d.line(q + q[:1], fill=A(col, s["near"]), width=6)
            px, py = P(x, ore(x) - 130)
            tx(d, (px, py), lab, 46, col, s["near"])
    if s["wet"] > .01:
        rng = np.random.default_rng(5)
        for _ in range(70):
            k = (T * rng.uniform(.10, .2) + rng.random()) % 1
            x, y = CX + rng.uniform(-620, 620), rng.uniform(-200, 150)
            px, py = P(x, ore(x) + y + 130 * k)
            r, q = max(3, 8 * z), A((110, 196, 255), s["wet"] * .85 * math.sin(k * math.pi))
            d.polygon([(px, py - r * 2), (px - r, py), (px + r, py)], fill=q)
            d.ellipse([px - r, py - r, px + r, py + r], fill=q)
    if s["oxy"] > .01:
        rng = np.random.default_rng(6)
        for _ in range(60):
            k = (T * .12 + rng.random()) % 1
            px, py = P(CX + rng.uniform(-700, 700), SURF + 40 + 620 * k)
            put(img, px, py, 8, (150, 255, 190), s["oxy"] * math.sin(k * math.pi))
        d = ImageDraw.Draw(img, "RGBA")
    if s["pit"] > .01:
        q = [P(x, SURF - 4 + (y - SURF + 4) * s["pit"]) for x, y in PIT]
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).polygon([P(CX - 900, SURF - 230), *q, P(CX + 760, SURF - 230)], fill=255)
        yy = np.arange(H, dtype=np.float32)[:, None]                       # 空と同じ色の続き(_world と同じ式)
        w = np.clip((vy + (yy - H / 2) / z) / (SURF + 60), 0, 1)
        sky = ((np.array([120, 168, 206]) * (1 - w) + np.array([222, 226, 210]) * w) - 128) * 1.06 + 122
        sky = np.repeat((sky * np.clip(.3 + .7 * yy / 109, .3, 1))[:, None], W, 1)
        img.paste(Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)), (0, 0), m)
        d = ImageDraw.Draw(img, "RGBA")
        d.line(q, fill=(88, 62, 46, 255), width=max(4, int(12 * z)), joint="curve")
        if s["flood"] > .01:
            yb = ore(CX + 250) - 62
            yw = yb - (yb - SURF - 130) * s["flood"]
            m = Image.new("L", (W, H), 0)
            ImageDraw.Draw(m).polygon(q, fill=225)
            ImageDraw.Draw(m).rectangle([0, 0, W, max(0, P(0, yw)[1] + 3 * math.sin(T * 2))], fill=0)
            img.paste((46, 112, 136), (0, 0), m)
            d = ImageDraw.Draw(img, "RGBA")
    if s["dug"] > .01:
        for x, r in [(CX, 230)] + [v for v in LENS if CX - 400 < v[0] < CX + 400]:
            w = _lens(P, x, ore(x), r, 44 if x == CX else 24)
            for i in range(0, len(w) - 1, 2):
                d.line([w[i], w[i + 1]], fill=A(YEL, s["dug"]), width=5)
    if s["drill"] > .01:
        x = CX + 60
        p, q, b = P(x, SURF - 190), P(x, SURF + (ore(x) + 50 - SURF) * s["drill"]), P(x, SURF)
        d.line([p, q], fill=(214, 220, 228, 255), width=max(8, int(24 * z)))
        d.line([(p[0] - 3, p[1]), (q[0] - 3, q[1])], fill=(130, 138, 150, 255), width=3)
        d.line([(b[0] - 110 * z, b[1]), (p[0], p[1] - 60 * z), (b[0] + 110 * z, b[1])], fill=(206, 92, 60, 255), width=max(6, int(16 * z)))
    if s["core"] > .01:                                                   # くりぬいた石の筒
        x, y, k = 1560, 230, ease(s["core"])
        d.rounded_rectangle([x - 30, y - 30, x + 190, y + 630], 26, fill=A((16, 22, 32), .82 * k))
        for j in range(57):
            w = y + j * 10
            col = (255, 170, 50) if 34 < j < 43 else ((70, 64, 62) if j < 28 else (176, 142, 100))
            for i in range(16):
                sh = .55 + .5 * math.sin((i + 1) / 17 * math.pi)
                d.rectangle([x + i * 10, w, x + i * 10 + 10, w + 10], fill=A([min(v * sh * (1 + .12 * math.sin(j * 1.7 + i)), 255) for v in col], k))
        tx(d, (x - 50, y + 385), "ウランが減った所", 40, YEL, k, "rm")
    if s["size"] > .01:
        p, q = P(CX - 230, ore(CX - 230) + 110), P(CX + 230, ore(CX + 230) + 110)
        m = lerp(p, q, .5)
        arrow(d, m, lerp(m, p, s["size"]), YEL, 8)
        arrow(d, m, lerp(m, q, s["size"]), YEL, 8)
        tx(d, (m[0], m[1] + 66), "長さ 12m", 56, YEL, s["size"])
    if s["bus"] > .01:
        (x0, y0), k = P(CX - 225, ore(CX) - 330), s["bus"]
        L = 450 * z
        h = L * .27
        d.rounded_rectangle([x0, y0, x0 + L, y0 + h], 18, fill=A((232, 236, 240), k))
        d.rectangle([x0, y0 + h * .62, x0 + L, y0 + h * .8], fill=A((70, 150, 210), k))
        for i in range(7):
            d.rectangle([x0 + L * (.03 + i * .137), y0 + h * .14, x0 + L * (.14 + i * .137), y0 + h * .5], fill=A((54, 72, 92), k))
        for q in (.2, .78):
            d.ellipse([x0 + L * q - h * .2, y0 + h * .82, x0 + L * q + h * .2, y0 + h * 1.2], fill=A((24, 26, 30), k))
    if s["thick"] > .01:
        p, q = P(CX - 330, ore(CX - 330) - 70), P(CX - 330, ore(CX - 330) + 70)
        m = lerp(p, q, .5)
        arrow(d, m, lerp(m, p, s["thick"]), YEL, 8)
        arrow(d, m, lerp(m, q, s["thick"]), YEL, 8)
        tx(d, (m[0] - 30, m[1] - 10), "厚く集まる", 46, YEL, s["thick"], "rm")
    end(img, c)


@lru_cache(maxsize=None)
def _bangbg():
    a = np.zeros((H, W, 3), np.float32)
    yy = np.linspace(0, 1, 450)[:, None, None]
    a[:450] = np.array([120, 168, 206], np.float32) * (1 - yy) + np.array([222, 226, 210], np.float32) * yy
    a = _bands(a, [(lambda x: 0 * x + 430, (150, 84, 48), .14), (lambda x: 0 * x + 560, (84, 78, 80), .2), (lambda x: 0 * x + 745, (64, 56, 44), .2), (lambda x: 0 * x + 800, (176, 142, 100), .16)])
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    jungle(ImageDraw.Draw(im, "RGBA"), np.random.default_rng(9), 436, 1000, 22, .9)
    return Image.fromarray(sg.grade(np.asarray(im), .3))


def _bang(img, t, c, s):
    """浅い所に残った小さな炉。地面から炉まで 12m = 340 画素。"""
    img.paste(_bangbg(), (0, 0))
    shade(img)
    T = c.seg["start"] + t
    g = s["glow"] * (.8 + .2 * math.sin(T * 2.4))
    glow(img, 880, 770, 300, (255, 112, 24), g * .7, .6)
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([800, 752, 960, 788], fill=(34, 28, 26, 255))
    d.ellipse([806, 756, 954, 784], fill=A((255, 170, 60), g))
    if s["depth"] > .01:
        arrow(d, (1080, 436), (1080, 436 + 334 * s["depth"]), YEL, 9)
        tx(d, (1110, 620), "12m", 76, YEL, s["depth"], "lm")
    if s["bldg"] > .01:
        k, h = s["bldg"], 340
        d.rectangle([1440, 430 - h * k, 1700, 430], fill=(206, 210, 214, 255))
        for f in range(4):
            y = 430 - 85 * (f + 1) + 22
            if y > 430 - h * k:
                for i in range(4):
                    d.rectangle([1462 + i * 58, y, 1500 + i * 58, y + 40], fill=(70, 96, 120, 255))
        tx(d, (1570, 480), "4階建て", 48, WHITE, k)
    end(img, c)


# ---- 地図 ------------------------------------------------------------------------------------------------
PIE, OKL, BAN = (4.70, 44.38), (13.16, -1.40), (13.29, -1.55)
NEARBOX, WBOX = (-70, -36, 94, 66), (-180, -84, 180, 84)


@lru_cache(maxsize=None)
def _earth(box, ppd):
    a = wm.bluemarble(box, ppd).astype(np.float32)
    return np.clip(a * 1.35 + 10, 0, 255).astype(np.uint8)


def _mapv(img, box, ppd, lo, la, wdeg):
    """緯度経度のままの地図。経度 lo・緯度 la を真ん中に、横 wdeg 度を映す。"""
    a = _earth(box, ppd)
    z = W / wdeg / ppd
    cx, cy = (lo - box[0]) * ppd, (box[3] - la) * ppd
    cx, cy = cl(cx, W / 2 / z, max(W / 2 / z, a.shape[1] - W / 2 / z)), cl(cy, H / 2 / z, max(H / 2 / z, a.shape[0] - H / 2 / z))
    o = cv2.warpAffine(a, np.array([[z, 0, W / 2 - z * cx], [0, z, H / 2 - z * cy]], np.float32), (W, H), flags=cv2.INTER_CUBIC if z > 1 else cv2.INTER_LINEAR)
    img.paste(Image.fromarray(sg.grade(o, .3)), (0, 0))
    shade(img)
    return lambda x, y: (W / 2 + z * ((x - box[0]) * ppd - cx), H / 2 + z * ((box[3] - y) * ppd - cy))


def _pacific(img, c):
    """太平洋を真ん中にした地図(経度は 0〜360)。"""
    a = _earth(WBOX, 10)
    a = np.concatenate([a[:, 1800:], a[:, :1800]], 1)
    z = W / (190 - .3 * min(c.t, 14)) / 10
    cx, cy = 2020, (84 - 26) * 10
    o = cv2.warpAffine(a, np.array([[z, 0, W / 2 - z * cx], [0, z, H / 2 - z * cy]], np.float32), (W, H), flags=cv2.INTER_LINEAR)
    img.paste(Image.fromarray(sg.grade(o, .3)), (0, 0))
    shade(img)
    return lambda x, y: (W / 2 + z * (x * 10 - cx), H / 2 + z * ((84 - y) * 10 - cy))


def spot(d, p, lab, t, col=YEL, a=1.0, dy=-46, anchor="mm", dx=0):
    u = (t * .7) % 1
    r = 12 + 16 * u
    d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], outline=A(col, a * (1 - u)), width=4)
    d.ellipse([p[0] - 11, p[1] - 11, p[0] + 11, p[1] + 11], fill=A(col, a), outline=A((20, 20, 24), a), width=3)
    tx(d, (p[0] + dx, p[1] + dy), lab, 46, WHITE, a, anchor)


@rgb_draw
def draw_route(img, t, c):
    s = state(c, dict(p=0., zoom=0., bang=0., world=0., mines=0., usa=0., old=0.))
    T = c.seg["start"] + t
    if s["world"] > .5:
        f = _mapv(img, WBOX, 10, 10, 2, 296 * (1 - .0035 * min(c.t, 14) - .05 * s["zoom"])) if not s["usa"] else _pacific(img, c)
        d = ImageDraw.Draw(img, "RGBA")
        if s["mines"] > .01:
            for i, (lo, la, n) in enumerate(((-105, 57.5, "カナダ"), (133.9, -26, "オーストラリア"), (67, 44, "カザフスタン"), (7.4, 18.7, "ニジェール"), (15, -22.5, "ナミビア"))):
                spot(d, f(lo, la), n, T + i * .3, YEL, cl(s["mines"] * 5 - i), *((0, "rm", -26) if i == 1 else (50,) if i == 0 else ()))
        if s["usa"] > .01:
            p, b, k = f(139.7, 35.7), f(-94.2 + 360, 36.1), s["usa"]
            q = [((1 - u) ** 2 * p[0] + 2 * u * (1 - u) * (p[0] + b[0]) / 2 + u * u * b[0], (1 - u) ** 2 * p[1] + 2 * u * (1 - u) * (p[1] - 240) + u * u * b[1]) for u in np.linspace(0, max(k, .02), 30)]
            d.line(q, fill=A(YEL, 1), width=8, joint="curve")
            spot(d, p, "東京", T, dy=52)
            spot(d, b, "アーカンソー大学", T, YEL, cl(k * 4 - 3), 54)
        if s["old"] > .01:
            for lo, la, n in ((-82.6, 46.4, "カナダ 約24億年前"), (27, -26.5, "南アフリカ 27億年以上前")):
                x, y = f(lo, la)
                spot(d, (x, y), n, T, WHITE, s["old"], 66)
                for e in (-1, 1):
                    d.line([(x - 26, y - 26 * e), (x + 26, y + 26 * e)], fill=A(RED, s["old"]), width=9)
        return end(img, c, "地図: NASA Blue Marble")
    k = s["p"]
    if s["zoom"] < 1.2 and k < .95:                                       # 道の全部
        u = cl(s["zoom"])
        f = _mapv(img, NEARBOX, 24, 6, 14, 132 - .3 * min(c.t, 14)) if k > 0 else _mapv(img, NEARBOX, 24, 6 - u, 14 + 30 * u, 132 - 98 * u)
    else:
        f = _mapv(img, NEARBOX, 24, OKL[0] - .4 * cl(s["zoom"] - 1), OKL[1] + .3, 30 - 8 * (s["zoom"] - 1.2) - .12 * min(c.t, 14))
    d = ImageDraw.Draw(img, "RGBA")
    pts = [PIE, (3.5, 42.5), (0, 37.5), (-6, 35.9), (-11, 34), (-18.5, 22), (-18.5, 12), (-13, 5.5), (-5, 2), (4, .5), (8.9, -1.0), OKL]
    seg = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    if k > .001:
        left, line = sum(seg) * min(k, 1), [f(*pts[0])]
        for a, b, L in zip(pts, pts[1:], seg):
            line.append(f(*lerp(a, b, min(left / L, 1))))
            left -= L
            if left <= 0:
                break
        if s["bang"] < .01:
            d.line(line, fill=A((20, 20, 24), .6), width=14, joint="curve")
            d.line(line, fill=A(YEL), width=8, joint="curve")
            d.ellipse([line[-1][0] - 13, line[-1][1] - 13, line[-1][0] + 13, line[-1][1] + 13], fill=A(WHITE))
    if s["zoom"] < 1.2:
        spot(d, f(*PIE), "ピエールラット", T, dy=0, anchor="lm", dx=34)
    if k > .85:
        spot(d, f(*OKL), "オクロ鉱山" if k > .95 else "ガボンの製錬所", T, dy=-54, dx=-150 if s["bang"] > .01 else 0)
    if s["bang"] > .01:
        spot(d, f(*BAN), "バンゴンベ", T, RED, s["bang"], 62, dx=150)
    end(img, c, "地図: NASA Blue Marble")


# ---- 粒の列 ------------------------------------------------------------------------------------------------
@lru_cache(maxsize=None)
def _order():
    return [int(v) for v in np.random.default_rng(12).permutation(1000)]


def _cell(i):
    return 385 + (i % 40) * 29.5, 265 + (i // 40) * 21.8


@lru_cache(maxsize=4)
def _field():
    im = backdrop().copy()
    for i in range(1000):
        put(im, *_cell(i), 11, (104, 114, 130))
    return im


@rgb_draw
def draw_atoms(img, t, c):
    s = state(c, dict(n=7., pick=0., seat=0., miss=0., same=0.))
    T = c.seg["start"] + t
    if s["seat"] > .5:
        return _seats(img, t, c, s)
    img.paste(_field(), (0, 0))
    for j, i in enumerate(_order()[:60]):
        a = cl(s["n"] - j)
        if a > .02:
            x, y = _cell(i)
            glow(img, x, y, 40 + 14 * s["pick"], (255, 190, 40), .55 * a)
            put(img, x, y, 12 + 4 * s["pick"] * (1 + .15 * math.sin(T * 4 + j)), (255, 206, 50), a)
    d = ImageDraw.Draw(img, "RGBA")
    tx(d, (385, 826), "黄色: 燃えるウラン　灰色: 燃えにくいウラン（1,000個ぶん）", 34, WHITE, 1 - s["same"], "lm")
    if s["same"] > .01:
        for i, (n, v, col) in enumerate((("20億年前の天然ウラン", 3.7, YEL), ("発電所の燃料（約3〜5%）", 4.0, BLUE))):
            x = 680 + i * 580
            d.rounded_rectangle([x - 270, 395, x + 270, 625], 24, fill=A((16, 22, 32), .93 * s["same"]), outline=A(col, s["same"]), width=4)
            tx(d, (x, 450), n, 40, WHITE, s["same"])
            d.rounded_rectangle([x - 210, 520, x - 209 + 84 * v * s["same"], 572], 12, fill=A(col, s["same"]))
    end(img, c, "計算した図: 半減期から" if s["n"] > 12 else "概念図")


@lru_cache(maxsize=None)
def _dome():
    im = backdrop((30, 40, 52)).copy()
    d, rng = ImageDraw.Draw(im, "RGBA"), np.random.default_rng(2)
    for cx in (530, 1390):
        d.ellipse([cx - 400, 260, cx + 400, 840], fill=(58, 68, 82), outline=(190, 200, 212), width=6)
        for _ in range(9000):
            v, r = rng.uniform(0, 6.283), rng.uniform(.52, .97)
            x, y = cx + 390 * r * math.cos(v), 550 + 280 * r * math.sin(v)
            g = rng.uniform(150, 235)
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(int(g), int(g * .95), int(g * .86)))
        d.ellipse([cx - 195, 410, cx + 195, 690], fill=(70, 128, 74))
        d.polygon([(cx, 680), (cx + 74, 610), (cx, 540), (cx - 74, 610)], fill=(176, 124, 82))
        d.polygon([(cx, 656), (cx + 48, 610), (cx, 564), (cx - 48, 610)], fill=(78, 138, 80))
    return im


def _seats(img, t, c, s):
    img.paste(_dome(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for i, (x, y) in enumerate(((300, 440), (760, 720), (1640, 460))):
        a = cl(s["miss"] - i)
        r = 60 - 24 * a
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=A((16, 18, 22), a))
        d.ellipse([x - r, y - r, x + r, y + r], outline=A(RED, a), width=8)
    end(img, c, "比べの図（1会場 約5万5千人として）")


# ---- 検査の目盛り ------------------------------------------------------------------------------------------
@rgb_draw
def draw_meter(img, t, c):
    s = state(c, dict(v=720., scan=0., moon=0., star=0., gap=0., zoom=0., again=0., shelf=0., low=0.))
    T = c.seg["start"] + t
    img.paste(backdrop((22, 34, 46)), (0, 0))
    if s["shelf"] > .5:
        return _shelf(img, t, c, s)
    d = ImageDraw.Draw(img, "RGBA")
    v = s["v"] + (.12 * math.sin(T * 5) if s["v"] > 712 else 1.2 * math.sin(T * 4))
    u = ease(cl((716.5 - s["v"]) / 40))                                   # 717 より下では目盛りを広げる
    lo, hi = min(713., s["v"] - 60) * u + 713 * (1 - u), 724 + 36 * u
    x0, x1, y = 210, 1710, 640
    X = lambda q: x0 + (q - lo) / (hi - lo) * (x1 - x0)
    d.rounded_rectangle([130, 380, 1790, 820], 40, fill=(12, 18, 26, 235), outline=(96, 112, 130, 255), width=5)
    span = hi - lo
    st = 1 if span < 20 else (10 if span < 120 else 50)
    for q in range(int(lo // st * st), int(hi) + 1, st):
        if q >= lo:
            x = X(q)
            d.line([(x, y), (x, y + 50)], fill=(206, 214, 222, 255), width=4)
            if abs(q - 720) > span * .06 and (span < 200 or q % 100 == 0):
                tx(d, (x, y + 96), str(q), 40, (190, 200, 212))
    d.line([(x0, y), (x1, y)], fill=(206, 214, 222, 255), width=6)
    n = X(720)
    d.line([(n, 430), (n, y + 56)], fill=A(BLUE), width=8)
    tx(d, (n, y + 98), "720", 52, BLUE)
    tx(d, (n + 20, 428) if u < .5 else (n - 20, 428), "ふつうの石", 40, BLUE, 1, "lm" if u < .5 else "rm")
    if s["gap"] > .01:
        x = X(s["v"])
        d.rectangle([x, y - 120, x + (n - x) * s["gap"], y - 6], fill=A(RED, .5))
        tx(d, ((x + n) / 2, y - 62), "3個ぶん", 52, WHITE, s["gap"])
    if s["again"] > .01:
        for i in range(4):
            a = cl(s["again"] * 4 - i)
            tx(d, (X(717) - 60, y - 40 - i * 46), f"{i + 1}回目 717", 36, WHITE, a, "rm")
    x = X(cl(v, lo, hi))
    glow(img, x, y - 30, 120, (255, 190, 40), .6)
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(x, y - 4), (x - 34, y - 92), (x + 34, y - 92)], fill=A(YEL))
    if not s["again"] and not s["gap"]:
        tx(d, (x, y - 130), str(int(round(s["v"]))), 72, YEL)
    if s["scan"] > .01:
        sx = 150 + 1620 * ((T * .32) % 1)
        for i in range(26):
            if sx - i * 5 > 140:
                d.line([(sx - i * 5, 390), (sx - i * 5, 810)], fill=A((140, 230, 255), .22 * (1 - i / 26)), width=5)
    for k, xx, lab, col in (("moon", 560, "月の石", (206, 206, 198)), ("star", 300, "隕石", (150, 112, 86))):
        if s[k] > .01:
            d.line([(xx + 80, 285), (n - 20, 440)], fill=A(BLUE, s[k] * .6), width=4)
            put(img, xx, 285, 62 if k == "moon" else 52, col, s[k])
            d = ImageDraw.Draw(img, "RGBA")
            for i in range(5):
                q, r = i * 1.9, (12, 8, 14, 7, 10)[i]
                d.ellipse([xx + 34 * math.cos(q) - r, 285 + 30 * math.sin(q) - r, xx + 34 * math.cos(q) + r, 285 + 30 * math.sin(q) + r], fill=A([g * .72 for g in col], s[k] * .9))
            tx(d, (xx, 366), lab, 36, WHITE, s[k])
    tx(d, (170, 786), "ウラン10万個のうち、燃えるウランの数", 34, (206, 214, 222), 1, "lm")
    end(img, c)


def _shelf(img, t, c, s):
    """製錬所に残っていた鉱石の見本。"""
    d = ImageDraw.Draw(img, "RGBA")
    ox = -60 * cl(s["shelf"] - 1)
    for r in range(3):
        y = 470 + r * 190
        for i in range(13):
            x, j = 170 + i * 136 + ox, r * 13 + i
            d.rounded_rectangle([x - 42, y - 118, x + 42, y], 12, fill=(176, 196, 206, 90), outline=(206, 220, 228, 230), width=3)
            d.rectangle([x - 36, y - 138, x + 36, y - 116], fill=(54, 62, 74))
            d.polygon([(x - 38, y - 5), (x - 38, y - 62), (x - 12, y - 76), (x + 16, y - 66), (x + 38, y - 72), (x + 38, y - 5)], fill=(112, 88, 64, 255))
            for q in range(7):
                a, b = x - 28 + (q * 37 + j * 13) % 56, y - 14 - (q * 23 + j * 7) % 44
                d.ellipse([a - 4, b - 4, a + 4, b + 4], fill=(222, 182, 52, 255))
            if j >= 16 and (j * 7) % 4 != 0:
                d.rounded_rectangle([x - 50, y - 146, x + 50, y + 8], 14, outline=A(RED, cl(s["low"] * 3 - (j - 16) / 23 * 2)), width=7)
        d.rectangle([60, y, W - 60, y + 16], fill=(96, 70, 50, 255))
    end(img, c)


# ---- 手がかりの札 ------------------------------------------------------------------------------------------
CLUES = ("足りないウラン", "石に残った灰", "水", "ある化学者の予言")


def _icon(img, i, x, y, a):
    d = ImageDraw.Draw(img, "RGBA")
    if i == 0:
        for j in range(9):
            px, py = x + (j % 3 - 1) * 62, y + (j // 3 - 1) * 62
            if j == 4:
                d.ellipse([px - 24, py - 24, px + 24, py + 24], outline=A(RED, a), width=5)
            else:
                put(img, px, py, 24, (255, 206, 50) if j in (1, 6) else (120, 130, 146), a)
    elif i == 1:
        d.polygon([(x - 110, y + 70), (x - 96, y - 30), (x - 30, y - 84), (x + 52, y - 70), (x + 108, y - 4), (x + 96, y + 74)], fill=A((96, 84, 78), a))
        d.polygon([(x - 96, y - 30), (x - 30, y - 84), (x + 52, y - 70), (x - 8, y - 26)], fill=A((128, 114, 104), a))
        for j in range(12):
            put(img, x - 70 + (j * 47) % 144, y - 14 + (j * 31) % 74, 9, ((160, 230, 240), (240, 160, 220), (170, 240, 150))[j % 3], a)
    elif i == 2:
        d.polygon([(x, y - 110), (x - 60, y + 2), (x + 60, y + 2)], fill=A((90, 180, 240), a))
        d.ellipse([x - 68, y - 40, x + 68, y + 92], fill=A((90, 180, 240), a))
        d.arc([x - 44, y - 10, x + 40, y + 70], 110, 180, fill=A((230, 246, 255), a), width=9)
    else:
        d.polygon([(x - 80, y - 100), (x + 46, y - 100), (x + 80, y - 66), (x + 80, y + 96), (x - 80, y + 96)], fill=A((234, 228, 210), a))
        for j in range(6):
            d.line([(x - 56, y - 54 + j * 24), (x + (56 if j % 3 < 2 else 10), y - 54 + j * 24)], fill=A((120, 112, 100), a), width=6)


@rgb_draw
def draw_clue(img, t, c):
    s = state(c, dict(now=-1., n=1., pulse=0.))
    if s["now"] >= 0:
        s["n"] = 4
    T = c.seg["start"] + t
    img.paste(backdrop((30, 36, 52), 9), (0, 0))
    for i, n in enumerate(CLUES):
        k = cl(s["n"] - i)
        if k < .02:
            continue
        pickd = s["now"] >= 0
        on = cl(1 - abs(s["now"] - i)) if pickd else .6
        x, y = 300 + i * 440, 575 + 60 * (1 - ease(k)) - 14 * on
        if on > .5:
            glow(img, x, y, 360, (255, 190, 60), .32 * on + .08 * s["pulse"] * math.sin(T * 3))
        d = ImageDraw.Draw(img, "RGBA")
        d.rounded_rectangle([x - 200, y - 240, x + 200, y + 240], 30, fill=A((16, 22, 34), k * .95), outline=A(YEL if on > .5 and pickd else (110, 122, 140), k), width=7 if on > .5 else 4)
        a = k * (.4 + .6 * on if pickd else 1)
        _icon(img, i, x, y - 40 + 5 * math.sin(T * 1.6 + i), a)
        d = ImageDraw.Draw(img, "RGBA")
        tx(d, (x, y + 165), n, 42, WHITE, a)
        tx(d, (x - 168, y - 204), str(i + 1), 44, YEL, a)
    end(img, c)


from scene2 import draw_age, draw_cycle, draw_flow, draw_nd, draw_photo, draw_split, draw_theft  # noqa: E402,F401
