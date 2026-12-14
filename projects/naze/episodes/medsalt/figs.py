"""地中海の塩の回の、比べ・石・川・なべなどの図。状態の名前は各 draw_ の state(...) の所。"""
from __future__ import annotations

import math
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from naze import stage as sg
from naze import worldmap as wm
from naze.config import H, W
from naze.kit import ease, state
from scene import A, RED, WHITE, YEL, arrow, end, noise, over, tx

D = Path(__file__).parent
NIGHT, DECK = (27, 38, 56), (44, 52, 60)
_LAST = {}


def still(name, s, f):
    """同じ状態の絵は描き直さない。"""
    k = tuple(round(float(v), 4) for v in s)
    if _LAST.get(name, (None,))[0] != k:
        _LAST[name] = (k, f())
    return _LAST[name][1]


@lru_cache(maxsize=None)
def ground_bg(col, seed=3):
    n = noise(H, W, 40, seed) * 0.05 + noise(H, W, 2, seed + 1) * 0.035
    return sg.grade(np.clip(np.array(col, np.float32) * (1 + n[..., None]), 0, 255).astype(np.uint8), 0.4)


def start(img, col=NIGHT):
    img.paste(Image.fromarray(ground_bg(col)), (0, 0))


def steam(d, x, y, u, t, a, rise=130, w=7):
    """湯気の 1 すじ。u は 0〜1。"""
    d.line([(x + 9 * math.sin(q * 0.9 + t * 2 + x), y - 20 - u * rise - q * 12) for q in range(6)], fill=A((250, 246, 236), a * 0.75 * math.sin(u * math.pi)), width=w, joint="curve")


def slab(d, x0, y0, x1, y1, a=1.0, seed=1):
    """塩のかたまり。"""
    if y1 - y0 < 1:
        return
    d.rectangle([x0, y0, x1, y1], fill=A((236, 239, 242), a))
    rng = np.random.default_rng(seed)
    yy = y1 - 16
    while yy > y0 + 6:
        d.line([(x0, yy), (x1, yy)], fill=A((198, 208, 218), a * 0.9), width=3)
        yy -= 20 + rng.integers(0, 22)
    d.rectangle([x1 - 26, y0, x1, y1], fill=A((170, 184, 198), a * 0.6))


def skytree(d, x, yb, h):
    col, dark, lite = (188, 204, 222, 255), (104, 124, 150, 255), (232, 238, 246, 255)
    d.polygon([(x - h * 0.07, yb), (x + h * 0.07, yb), (x + h * 0.022, yb - h * 0.62), (x - h * 0.022, yb - h * 0.62)], fill=col)
    for q in range(7):
        yy, ww = yb - h * 0.08 * q - 6, h * (0.066 - 0.0055 * q)
        d.line([(x - ww, yy), (x + ww * 0.85, yy - h * 0.07)], fill=dark, width=2)
        d.line([(x + ww, yy), (x - ww * 0.85, yy - h * 0.07)], fill=dark, width=2)
    d.rectangle([x - h * 0.048, yb - h * 0.58, x + h * 0.048, yb - h * 0.53], fill=lite)
    d.rectangle([x - h * 0.034, yb - h * 0.72, x + h * 0.034, yb - h * 0.69], fill=lite)
    d.rectangle([x - h * 0.013, yb - h * 0.8, x + h * 0.013, yb - h * 0.6], fill=col)
    d.line([(x, yb - h * 0.8), (x, yb - h)], fill=col, width=3)


def draw_tower(img, t, c):
    """塩とスカイツリー(kind 0)、海を干した塩と 7 階建てと実際の塩(kind 1)。"""
    s = state(c, dict(salt=0, n=0, one=0, bld=0, real=0, kind=0))
    start(img)

    def f(d):
        gy = 880
        if not s["kind"]:
            k = 620 / 2000
            slab(d, 420, gy - 2000 * k * s["salt"], 860, gy)
            tx(d, (640, gy - 2000 * k * s["salt"] - 44), "塩 2,000m超", 58, YEL, s["salt"] * 2 - 1)
            h = 634 * k
            for i in range(3):
                q = min(max(s["n"] - i, 0), 1)
                if q > 0.02:
                    skytree(d, 1290, gy - i * h - (1 - ease(q)) * 90, h * 0.99)
            tx(d, (1420, gy - 110), "634m × 3", 48, WHITE, min(s["n"] / 3, 1), "lm")
        else:
            k = math.exp(math.log(15) * (1 - s["real"]) + math.log(0.31) * s["real"])
            h = 21 * k
            slab(d, 300, gy - h * s["one"], 760, gy)
            tx(d, (530, gy - h * s["one"] - 46), "海を丸ごと干した塩 約20m", 46, WHITE, s["one"])
            if s["bld"] > 0.01:
                bw = 12 * k
                x0 = 960 - bw / 2
                d.rectangle([x0, gy - h, x0 + bw, gy], fill=A((150, 166, 188), s["bld"]))
                for fl in range(7 if k > 4 else 0):
                    for q in range(4):
                        yy = gy - (fl + 1) * 3 * k + 0.8 * k
                        d.rectangle([x0 + (q * 2.9 + 0.8) * k, yy, x0 + (q * 2.9 + 2.5) * k, yy + 1.5 * k], fill=A((255, 232, 168), s["bld"]))
                tx(d, (960, gy - h - 40), "7階建て", 42, WHITE, s["bld"] * (1 - s["real"] * 3))
            if s["real"] > 0.01:
                top = gy - 2000 * k
                slab(d, 1180, max(top, -20), 1640, gy, 1, 2)
                tx(d, (1410, top - 46), "実際の塩 2,000m超", 54, YEL, (s["real"] - 0.8) * 5)
        d.rectangle([0, gy, W, H], fill=(58, 50, 46, 255))
    over(img, f)
    end(img, c, "比べの図(高さの比は同じ)")


@lru_cache(maxsize=1)
def _jp():
    rs = []
    for r in wm.shapes("JPN"):
        if max(p[0] for p in r) - min(p[0] for p in r) > 0.4 and max(p[1] for p in r) > 30.2:
            rs.append([(960 + (p[0] - 137.6) * 62, 580 - (p[1] - 37.2) * 50) for p in r])
    return sorted(rs, key=lambda q: min(p[1] for p in q))


def draw_japan(img, t, c):
    s = state(c, dict(h=0))

    def make():
        im = Image.fromarray(ground_bg((30, 66, 100)).copy())
        d = ImageDraw.Draw(im, "RGBA")
        up = int(150 * s["h"])
        for q in _jp():
            d.polygon([(x + 14, y + 12) for x, y in q], fill=(0, 0, 0, 70))
        for q in _jp():
            d.polygon(q, fill=(96, 132, 88, 255))
            for k in range(0, up, 2):
                b = 150 + int(44 * k / 150) + (10 if (k // 8) % 3 == 0 else 0)
                d.polygon([(x, y - k) for x, y in q], fill=(b, b + 10, b + 22, 255))
            if up > 1:
                d.polygon([(x, y - up) for x, y in q], fill=(243, 245, 247, 255), outline=(206, 214, 222, 255))
        return im
    img.paste(still("jp", (s["h"],), make), (0, 0))

    def f(d):
        a = (s["h"] - 0.4) / 0.6
        if a > 0:
            arrow(d, (1330, 660), (1330, 660 - 150 * s["h"]), YEL, 10, a, 30)
            tx(d, (1370, 580), "約2.3km", 72, YEL, a, "lm")
    over(img, f)
    end(img, c, "計算した図(高さは大きく強調)")


def _flame(d, x, y, t, a):
    for i in range(9):
        xx, h, w = x + (i - 4) * 62, 62 + 16 * math.sin(t * 9 + i * 1.7), math.sin(t * 7 + i)
        d.polygon([(xx - 24, y), (xx + 24, y), (xx + 6 * w, y - h)], fill=A((255, 132, 40), 0.85 * a))
        d.polygon([(xx - 12, y), (xx + 12, y), (xx + 3 * w, y - h * 0.55)], fill=A((255, 226, 130), 0.95 * a))


def _cup(d, s, T):
    """コップ 1 杯の海の水と、小さじ 1 杯の塩。"""
    x0, x1, y0, y1 = 520, 860, 300, 800
    def edge(y):
        return 40 * (y - y0) / (y1 - y0) + 8
    yy = y1 - 12 - (y1 - y0 - 70) * s["lv"]
    if s["lv"] > 0.01:
        d.polygon([(x0 + edge(yy), yy), (x1 - edge(yy), yy), (x1 - edge(y1 - 12), y1 - 12), (x0 + edge(y1 - 12), y1 - 12)], fill=(74, 160, 196, 225))
        if s["lv"] < 0.999:
            for i in range(6):
                steam(d, x0 + 60 + i * 44, yy, (T * 0.4 + i / 6) % 1, T, 1)
    k = 1 - s["lv"]
    d.polygon([(x0 + 48, y1 - 10), (x1 - 48, y1 - 10), (x1 - 92, y1 - 10 - 26 * k), (x0 + 92, y1 - 10 - 26 * k)], fill=(246, 248, 250, 255))
    d.line([(x0, y0), (x0 + 40, y1), (x1 - 40, y1), (x1, y0)], fill=(226, 238, 248, 235), width=9, joint="curve")
    a = s["salt"]
    d.line([(1326, 684), (1600, 610)], fill=A((176, 186, 198), a), width=24)
    d.ellipse([1130, 630, 1340, 740], fill=A((176, 186, 198), a))
    d.pieslice([1148, 590, 1322, 722], 180, 360, fill=A((246, 248, 250), a))
    d.ellipse([1148, 640, 1322, 672], fill=A((246, 248, 250), a))
    tx(d, (1330, 810), "塩 小さじ1杯ほど", 60, YEL, a)
    tx(d, (690, 860), "海の水 コップ1杯", 48)


def draw_pan(img, t, c):
    """なべで煮つめる。lv 水の量・salt 底の塩・heat 火・pour つぎ足し・gyp 石こう。kind 1 はコップ。"""
    s = state(c, dict(kind=0, lv=1, salt=0, heat=0, pour=0, gyp=0))
    start(img, (52, 44, 42))
    T = c.seg["start"] + t

    def f(d):
        if s["kind"]:
            return _cup(d, s, T)
        x0, x1, y0, y1 = 560, 1360, 360, 740
        ins, sh = y1 - 16, 210 * s["salt"]
        wy = ins - sh * 0.7 - (y1 - y0 - 90) * s["lv"]
        if s["heat"] > 0.01:
            _flame(d, 960, 860, T, s["heat"])
            d.rectangle([700, 858, 1220, 878], fill=(30, 32, 38, 255))
        mix = min(max((1 - s["lv"]) * 0.9, 0), 1)
        col = tuple(int(p * (1 - mix) + q * mix) for p, q in zip((58, 146, 188), (150, 190, 176)))
        d.rectangle([x0 + 14, wy, x1 - 14, ins], fill=col + (235,))
        d.line([(x0 + 14, wy), (x1 - 14, wy)], fill=(226, 244, 250, 255), width=5)
        if s["heat"] > 0.3:
            rng = np.random.default_rng(3)
            for _ in range(40):
                r0, r1, r2 = rng.random(3)
                bx, by, r = x0 + 40 + r1 * (x1 - x0 - 80), ins - ((r0 + T * 0.9) % 1) * (ins - wy), 3 + 6 * r2
                d.ellipse([bx - r, by - r, bx + r, by + r], outline=(236, 248, 252, 200), width=3)
            for i in range(8):
                steam(d, x0 + 70 + i * 94, wy, (T * 0.35 + i / 8) % 1, T, 1, 150, 10)
        if s["salt"] > 0.005:
            top = [(x0 + 14 + i * (x1 - x0 - 28) / 40, ins - sh * (0.72 + 0.28 * math.sin(i / 40 * math.pi)) - 4 * math.sin(i * 1.9)) for i in range(41)]
            d.polygon([(x0 + 14, ins), *top, (x1 - 14, ins)], fill=(244, 246, 249, 255))
            rng = np.random.default_rng(9)
            for _ in range(int(60 * min(s["salt"] * 3, 1))):
                gx, gy = x0 + 30 + rng.random() * (x1 - x0 - 60), ins - 10 - rng.random() * sh * 0.6
                d.rectangle([gx, gy, gx + 9, gy + 9], outline=(194, 206, 218, 255), width=2)
            if s["salt"] > 0.3:
                tx(d, (960, ins - sh * 0.45), "塩", 90, (74, 96, 124))
            else:
                d.line([(500, ins - 8), (x0 + 60, ins - 8)], fill=(255, 214, 64, 255), width=5)
                tx(d, (450, ins - 10), "塩", 72, YEL)
        if s["gyp"] > 0.01:
            rng = np.random.default_rng(6)
            for i in range(26):
                gx, hh, sl = x0 + 44 + i * 28, (30 + rng.random() * 46) * s["gyp"], rng.normal(0, 12)
                d.polygon([(gx - 9, ins), (gx + 9, ins), (gx + 6 + sl, ins - hh), (gx - 3 + sl, ins - hh - 8)], fill=(246, 222, 168, 240), outline=(204, 170, 108, 255))
            tx(d, (960, 300), "先に出てくる、石こう", 56, YEL, s["gyp"])
        d.line([(x0, y0), (x0, y1), (x1, y1), (x1, y0)], fill=(150, 158, 170, 255), width=26, joint="curve")
        d.line([(x1 + 6, y0 + 70), (x1 + 190, y0 + 50)], fill=(96, 72, 56, 255), width=36)
        if s["pour"] > 0.01:
            d.polygon([(430, 150), (620, 110), (690, 250), (520, 300)], fill=A((86, 168, 204), s["pour"]))
            d.line([(620, 110), (690, 250)], fill=A((226, 240, 250), s["pour"]), width=8)
            for i in range(5):
                d.line([(690 + i * 5, 250), (714 + i * 5 + 3 * math.sin(T * 11 + i), wy)], fill=A((150, 214, 240), s["pour"] * 0.85), width=8)
            tx(d, (400, 350), "塩水を、つぎ足す", 44, (190, 230, 250), s["pour"])
    over(img, f)
    end(img, c)


def draw_clues(img, t, c):
    """4 つの手がかりの札。n 出した数・now 見ている番号。"""
    s = state(c, dict(n=0, now=0))
    start(img)
    names = ("船が掘り出した石", "海の入口", "地面の下の谷", "塩の量")

    def f(d):
        for i in range(4):
            k = min(max(s["n"] - i, 0), 1)
            on = s["now"] == 0 or int(s["now"]) == i + 1
            if k < 0.02:
                continue
            hot = bool(s["now"]) and on
            x, y = 120 + i * 430, 300 + (1 - ease(k)) * 40 - 26 * (ease(min(c.t / 0.8, 1)) if hot else 0)
            a = k * (1.0 if on else 0.34)
            d.rounded_rectangle([x, y, x + 390, y + 440], 22, fill=A((48, 66, 92), a), outline=A(YEL if hot else (120, 144, 176), a), width=8 if hot else 4)
            X, Y = x + 195, y + 190
            if i == 0:
                d.rounded_rectangle([X - 60, Y - 140, X + 60, Y + 130], 14, fill=A((196, 184, 164), a))
                for q, col in enumerate(((150, 128, 100), (240, 242, 244), (116, 100, 84), (240, 242, 244))):
                    d.rectangle([X - 60, Y - 110 + q * 58, X + 60, Y - 78 + q * 58], fill=A(col, a))
            elif i == 1:
                d.rectangle([X - 160, Y - 20, X + 160, Y + 130], fill=A((40, 112, 160), a))
                d.polygon([(X - 100, Y + 130), (X - 20, Y + 24), (X + 20, Y + 24), (X + 100, Y + 130)], fill=A((138, 110, 86), a))
                u = (t * 60) % 40 * 0.4
                arrow(d, (X - 110 + u, Y - 2), (X + 60 + u, Y - 2), (220, 242, 252), 10, a, 30)
            elif i == 2:
                d.rectangle([X - 160, Y - 60, X + 160, Y + 130], fill=A((138, 110, 86), a))
                d.polygon([(X - 110, Y - 60), (X + 110, Y - 60), (X + 14, Y + 110), (X - 14, Y + 110)], fill=A((92, 78, 66), a))
                d.line([(X - 110, Y - 60), (X - 14, Y + 110), (X + 14, Y + 110), (X + 110, Y - 60)], fill=A(YEL, a), width=5)
            else:
                d.polygon([(X - 150, Y + 130), (X - 40, Y - 70), (X + 10, Y - 110), (X + 60, Y - 50), (X + 150, Y + 130)], fill=A((240, 243, 246), a))
                d.polygon([(X + 10, Y - 110), (X + 60, Y - 50), (X + 150, Y + 130), (X + 40, Y + 130)], fill=A((190, 202, 214), a))
            tx(d, (X, y + 380), names[i], 40, YEL if hot else WHITE, a)
            tx(d, (x + 40, y + 42), str(i + 1), 48, WHITE, a)
    over(img, f)
    end(img, c, "")


CORE0 = dict(kind=0, gravel=0, gyp=0, shell=0, nod=0, beach=0, dia=0, sun=0, deep=0, crack=0, poly=0, cl=0)


def _gravel(d, s, T, t):
    rng = np.random.default_rng(12)
    d.rounded_rectangle([300, 330, 1620, 850], 30, fill=(92, 98, 106, 255), outline=(150, 158, 168, 255), width=10)
    for _ in range(int(520 * s["gravel"])):
        x, y, r, g, u = 350 + rng.random() * 1220, 385 + rng.random() * 415, 16 + rng.random() * 30, 46 + int(rng.random() * 46), rng.random()
        pts = [(x + r * (0.82 + 0.2 * math.sin(q * 2 + u * 9)) * math.cos(q * math.pi / 5), y + r * 0.8 * (0.86 + 0.16 * math.cos(q * 3 + u * 7)) * math.sin(q * math.pi / 5)) for q in range(10)]
        d.polygon([(a + 4, b + 6) for a, b in pts], fill=(20, 22, 26, 150))
        d.polygon(pts, fill=((g, g + 3, g + 8) if u < 0.86 else (176, 160, 134)) + (255,))
        d.arc([x - r * 0.6, y - r * 0.6, x + r * 0.5, y + r * 0.5], 190, 270, fill=(g + 60, g + 64, g + 70, 255), width=3)
    rng = np.random.default_rng(21)
    for i in range(16):
        x, y, an, ln = 420 + (i * 271) % 1090, 430 + (i * 137) % 330, rng.random() * 3.1, 56 + rng.random() * 36
        ux, uy = math.cos(an), math.sin(an)
        p = [(x - ux * ln, y - uy * ln), (x - uy * 17, y + ux * 17), (x + ux * ln, y + uy * ln), (x + uy * 17, y - ux * 17)]
        d.polygon(p, fill=A((250, 236, 196), s["gyp"] * 0.93), outline=A((196, 166, 106), s["gyp"]))
        d.line([p[0], p[2]], fill=A((255, 255, 246), s["gyp"]), width=4)
    for i in range(9):
        x, y, r, a = 470 + (i * 397) % 1010, 470 + (i * 173) % 300, 24 + i % 3 * 6, s["shell"]
        d.pieslice([x - r, y - r, x + r, y + r], 180, 360, fill=A((250, 222, 196), a), outline=A((176, 128, 96), a), width=3)
        for q in range(-3, 4):
            d.line([(x, y), (x + r * math.sin(q * 0.42) * 0.98, y - r * math.cos(q * 0.42) * 0.98)], fill=A((190, 140, 108), a), width=3)
        d.polygon([(x - r * 0.3, y), (x + r * 0.3, y), (x, y + r * 0.24)], fill=A((226, 186, 156), a))
    tx(d, (620, 270), "石こうの結晶", 52, (255, 236, 180), s["gyp"])
    tx(d, (1300, 270), "浅い海の、小さな貝", 52, (255, 214, 186), s["shell"])


def _nodules(d, s, T, t):
    sh, a = 300 * s["beach"], s["nod"]
    x0, y0, x1, y1, sz = 760 - sh, 300, 1160 - sh, 860, 74
    d.rounded_rectangle([x0, y0, x1, y1], 24, fill=A((120, 104, 86), a))
    rng = np.random.default_rng(4)
    for j in range(6):
        for i in range(4 - j % 2):
            x, y = x0 + 60 + i * 94 + (j % 2) * 46 + rng.normal(0, 4), y0 + 56 + j * 90 + rng.normal(0, 4)
            rx, ry = sz * (0.58 + 0.08 * rng.random()), sz * (0.52 + 0.1 * rng.random())
            d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=A((236, 236, 232), a))
            d.arc([x - rx * 0.7, y - ry * 0.7, x + rx * 0.7, y + ry * 0.7], 20, 110, fill=A((190, 188, 182), a), width=4)
    tx(d, (960 - sh, 250), "掘り出した石", 48, WHITE, a)
    a = s["beach"]
    if a > 0.01:
        d.rectangle([1010, 300, 1700, 520], fill=A((150, 196, 224), a))
        d.ellipse([1560, 330, 1630, 400], fill=A((255, 240, 190), a))
        d.rectangle([1010, 470, 1220, 560], fill=A((56, 150, 182), a))
        d.polygon([(1010, 560), (1220, 500), (1700, 490), (1700, 860), (1010, 860)], fill=A((206, 178, 132), a))
        rng = np.random.default_rng(7)
        for _ in range(34):
            x, y, r = 1060 + rng.random() * 590, 640 + rng.random() * 180, 20 + rng.random() * 16
            d.ellipse([x - r, y - r * 0.75, x + r, y + r * 0.75], fill=A((238, 238, 234), a))
        for i in range(4):
            steam(d, 1280 + i * 100, 510, (T * 0.4 + i / 4) % 1, T, a, 90, 6)
        tx(d, (1355, 250), "ペルシャ湾の、海辺の地面", 48, WHITE, a)


def _diatom(d, s, T, t):
    dp, a = s["deep"], s["dia"]
    for i in range(27):
        k = max(1 - (i * 40 / 1080) * (0.6 + 2.6 * dp) - dp * 0.25, 0.06)
        d.rectangle([0, i * 40, W, i * 40 + 40], fill=(int(40 * k + 6), int(140 * k + 12), int(176 * k + 22), 255))
    for i in range(6):
        x, L = 260 + i * 300 + 26 * math.sin(T * 0.7 + i), 900 - 640 * dp
        d.polygon([(x, 0), (x + 120, 0), (x + 40, L), (x - 110, L)], fill=(255, 250, 210, int(46 * s["sun"])))
    col, body = ((238, 226, 170), (164, 176, 92)) if dp < 0.5 else ((120, 128, 120), (70, 84, 80))
    for i in range(5):
        x, y, r = 330 + i * 315, 560 + 130 * dp + (i % 2) * 70 + 6 * math.sin(T + i), 92 - 22 * (i % 2)
        if i % 2:
            d.ellipse([x - r, y - r, x + r, y + r], fill=A(body, a * 0.75), outline=A(col, a), width=6)
            for q in range(18):
                ca, sa = math.cos(q * math.pi / 9) * r, math.sin(q * math.pi / 9) * r
                d.line([(x + 0.35 * ca, y + 0.35 * sa), (x + 0.92 * ca, y + 0.92 * sa)], fill=A(col, a * 0.85), width=4)
        else:
            d.polygon([(x + r * 1.5 * math.cos(q / 30 * math.tau), y + r * 0.46 * math.sin(q / 30 * math.tau)) for q in range(30)], fill=A(body, a * 0.75), outline=A(col, a))
            d.line([(x - r * 1.4, y), (x + r * 1.4, y)], fill=A(col, a), width=5)
            for q in range(-9, 10):
                hh = r * 0.42 * math.sqrt(1 - (q / 10) ** 2)
                d.line([(x + q * r * 0.145, y - hh), (x + q * r * 0.145, y + hh)], fill=A(col, a * 0.8), width=3)
    d.rectangle([0, 880, W, H], fill=(60, 52, 46, 255))
    tx(d, (960, 360), "ケイソウ(大きく描いています)", 48, WHITE, a * (1 - dp * 2))
    tx(d, (960, 400), "いまの深さ 2,000m以上", 72, YEL, dp * 2 - 1)


def _crack(d, s, T, t):
    ps = 340 * s["poly"]
    x0, x1 = 700 - ps, 1220 - ps
    d.rounded_rectangle([x0 - 16, 270, x1 + 16, 870], 26, fill=(150, 158, 168, 255))
    for a, b, col in ((290, 400, (88, 78, 68)), (400, 570, (232, 238, 243)), (570, 850, (84, 72, 62))):
        d.rectangle([x0, a, x1, b], fill=col + (255,))
    for q in range(4):
        d.line([(x0, 424 + q * 38), (x1, 428 + q * 38)], fill=(198, 210, 222, 255), width=3)
    for q in range(9):
        d.line([(x0, 590 + q * 29), (x1, 592 + q * 29)], fill=(112, 96, 80, 255), width=4)
    tx(d, ((x0 + x1) / 2, 485), "塩", 76, (74, 96, 124))
    k = s["crack"]
    if k > 0.01:
        xm, L = (x0 + x1) / 2 + 70, 190 * k
        d.polygon([(xm - 24, 570), (xm + 24, 570), (xm + 10, 570 + L * 0.5), (xm + 5, 570 + L), (xm - 8, 570 + L * 0.5)], fill=(236, 240, 244, 255))
        d.line([(x1 + 46, 570), (x1 + 46, 760)], fill=A(YEL, k), width=6)
        for yy in (570, 760):
            d.line([(x1 + 32, yy), (x1 + 60, yy)], fill=A(YEL, k), width=6)
        tx(d, (x1 + 78, 665), "3.5cm", 64, YEL, k, "lm")
    a = s["poly"]
    if a > 0.01:
        rng = np.random.default_rng(31)
        X0, Y0, n = 1290, 300, 5
        d.rounded_rectangle([X0, Y0, X0 + 510, Y0 + 550], 18, fill=A((74, 58, 46), a))
        P = [[(X0 + 102 * i + (rng.normal(0, 17) if 0 < i < n else 0), Y0 + 110 * j + (rng.normal(0, 17) if 0 < j < n else 0)) for i in range(n + 1)] for j in range(n + 1)]
        for j in range(n):
            for i in range(n):
                q = [P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]]
                cx, cy, k, g = sum(p[0] for p in q) / 4, sum(p[1] for p in q) / 4, 1 - 0.13 * a, int(rng.integers(-10, 12))
                d.polygon([(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in q], fill=A((184 + g, 152 + g, 116 + g), a))
        tx(d, (1545, 250), "乾いた泥の、ひび", 46, WHITE, a)


def _chlorine(d, s, T, t):
    k = s["cl"]
    for r in range(6):
        for q in range(11):
            x, y, R, col = 520 + q * 88, 340 + r * 88, 24, (206, 214, 226)
            if (q + r) % 2 == 0:
                hv = (q * 7 + r * 5) % 4 == 0
                R = 38 + (7 * k if hv else 0)
                col = tuple(int(a * (1 - k) + b * k) for a, b in zip((120, 206, 150), (255, 214, 64))) if hv else (120, 206, 150)
            d.ellipse([x - R + 5, y - R + 7, x + R + 5, y + R + 7], fill=(0, 0, 0, 90))
            d.ellipse([x - R, y - R, x + R, y + R], fill=col + (255,))
            d.ellipse([x - R * 0.5, y - R * 0.6, x - R * 0.05, y - R * 0.15], fill=(255, 255, 255, 110))
    tx(d, (960, 245), "重い塩素と、軽い塩素の割合を調べる", 52, YEL, k)


def _mine(d, s, T, t):
    slab(d, 330, 300, 1590, 560, 1, 5)
    slab(d, 330, 560, 1590, 860, 1, 6)
    d.line([(330, 560), (1590, 560)], fill=(120, 96, 72, 255), width=9)
    rng = np.random.default_rng(14)
    for i in range(7):
        x, L = 430 + i * 175 + rng.normal(0, 22), (180 + rng.random() * 80) * s["crack"]
        pts = [(x + 11 * math.sin(q * 1.7 + i), 560 + L * q / 8) for q in range(9)]
        for q in range(8):
            d.line([pts[q], pts[q + 1]], fill=(124, 94, 66, 255), width=max(int(17 * (1 - q / 9)), 4))
    tx(d, (960, 244), "塩の層の中の、むかしの地面", 50, WHITE, s["crack"])


def draw_core(img, t, c):
    """掘り出した物。kind 0 砂利・1 ペルシャ湾の石・2 ケイソウ・3 塩の下のひび・4 塩素・5 シチリア島の鉱山。"""
    s = state(c, CORE0)
    start(img, DECK)
    T = c.seg["start"] + t
    over(img, lambda d: (_gravel, _nodules, _diatom, _crack, _chlorine, _mine)[int(s["kind"])](d, s, T, t))
    end(img, c)


def _long_valley(d, s, T, t):
    """川を横から見た図(左が海)。"""
    x = np.arange(0, W + 8, 8)
    xl = x.tolist()
    land = 400 - np.clip((x - 560) / 1360, 0, 1) * 70
    slope = np.where(x < 560, 400 + (560 - x) * 0.85, land)              # 海の底への坂
    lv = 415 + 370 * s["sea"]
    head = 560 + 1250 * s["cut"]
    cut = np.where(x < head, np.clip((head - x) / 620, 0, 1) ** 0.62 * 345 * min(s["cut"] * 1.6, 1), 0)
    bed = np.maximum(slope, np.minimum(np.minimum(land, 400) + cut, 810))
    deep = bed > slope + 4
    d.polygon([(0, H)] + list(zip(xl, slope.tolist())) + [(W, H)], fill=(134, 106, 82, 255))
    for q in range(6):
        d.line([(i, float(sl) + 60 + q * 70) for i, sl in zip(xl, slope)], fill=(116, 90, 70, 255), width=5)
    if deep.any():
        xs, sl, bd = x[deep].tolist(), slope[deep], bed[deep]
        back = list(zip(xs, bd.tolist()))[::-1]
        d.polygon(list(zip(xs, sl.tolist())) + back, fill=(92, 70, 54, 255))
        if s["mud"] > 0.01:
            d.polygon(list(zip(xs, (bd + (sl - bd) * s["mud"]).tolist())) + back, fill=(168, 140, 98, 255))
            d.line(back, fill=A(YEL, s["mud"]), width=6)
            tx(d, (1010, 540), "泥で埋まった谷", 54, WHITE, s["mud"])
    top = np.where(deep, bed + (slope - bed) * s["mud"], slope)
    sea = [(i, float(b)) for i, b in zip(xl, top) if b > lv and i < 900]
    if sea:
        e = sea[-1][0]
        d.polygon([(0, lv), (e, lv)] + sea[::-1], fill=(38, 118, 168, 235))
        d.line([(0, lv), (e, lv)], fill=(220, 240, 248, 255), width=5)
    riv = [(i, float(b) - 6) for i, b in zip(xl, top) if b <= lv]
    if len(riv) > 2:
        d.line(riv, fill=(88, 178, 222, 255), width=15, joint="curve")
        for i in range(26):
            p = riv[int((1 - (T * 0.12 + i / 26) % 1) * (len(riv) - 1))]
            d.ellipse([p[0] - 6, p[1] - 5, p[0] + 6, p[1] + 5], fill=(232, 248, 255, 235))
    tx(d, (110, lv + 52), "海", 56)
    tx(d, (1500, 280), "川", 56)
    if s["sea"] > 0.05 and s["mud"] < 0.1:
        arrow(d, (330, 430), (330, lv - 24), YEL, 12, s["sea"], 34)
    if s["far"]:
        tx(d, (1500, 460), "海から1,200km", 50, YEL)
    if s["glow"] > 0.01:
        d.line([(i, float(b)) for i, b in zip(xl, bed) if 150 < i < 1780], fill=A(YEL, s["glow"] * (0.65 + 0.35 * math.sin(t * 4))), width=12, joint="curve")


def _cross_valley(d, s, T, t):
    """カイロのあたりの谷の輪切り。"""
    gy, dep = 380, 470
    d.rectangle([0, gy, W, H], fill=(140, 112, 86, 255))
    for q in range(8):
        d.line([(i, gy + 40 + q * 62 + 10 * math.sin(i / 170 + q)) for i in range(0, W + 20, 20)], fill=(120, 94, 72, 255), width=6)
    v = [(490, 0), (630, 0.36), (870, 0.94), (960, 1), (1040, 0.95), (1260, 0.4), (1430, 0)]

    def line(k):
        return [(x, gy + dep * y * k) for x, y in v]
    if s["v"] > 0.01:
        q = line(s["v"])
        d.polygon(q, fill=(176, 150, 108, 255))
        for j in range(1, 9):
            yy = gy + dep * j / 9 * s["v"]
            xl = np.interp(yy, [p[1] for p in q[:4]], [p[0] for p in q[:4]])
            xr = np.interp(yy, [p[1] for p in q[:2:-1]], [p[0] for p in q[:2:-1]])
            d.line([(xl + 10, yy), (xr - 10, yy)], fill=(156, 130, 92, 255), width=4)
        d.line(q, fill=(255, 240, 206, 255), width=6, joint="curve")
        a = s["back"]
        if a > 0.01:
            b = line(1 - 0.5 * a)
            d.polygon(b, fill=A((222, 200, 156), 0.95 * a))
            d.line(b, fill=A(YEL, a), width=8, joint="curve")
            for x in (800, 960, 1120):
                arrow(d, (x, gy + dep + 36), (x, gy + dep + 36 - 150 * a), YEL, 14, a, 40)
            tx(d, (1600, 640), "泥の重みで", 48, YEL, a)
            tx(d, (1600, 704), "沈んだぶんを戻す", 48, YEL, a)
    d.rectangle([880, gy - 8, 1040, gy + 12], fill=(84, 172, 216, 255))
    tx(d, (960, gy - 50), "いまのナイル川", 40)
    tx(d, (300, gy - 50), "カイロのあたり", 44)
    a = (s["v"] - 0.5) * 2 * (1 - 2 * s["back"])
    arrow(d, (1510, gy + 6), (1510, gy + dep), YEL, 8, a, 30)
    tx(d, (1540, gy + dep * 0.5), "約1,500m", 60, YEL, a, "lm")
    if s["gc"] > 0.01:
        g = [(-1, 0), (-0.8, 0.25), (-0.62, 0.28), (-0.42, 0.6), (-0.2, 0.64), (-0.07, 1.06), (0.07, 1.06), (0.22, 0.64), (0.44, 0.6), (0.62, 0.28), (0.8, 0.25), (1, 0)]
        d.line([(960 + 470 * x, gy + dep * y) for x, y in g], fill=A(RED, s["gc"]), width=9, joint="curve")
        tx(d, (310, gy + 300), "グランドキャニオン", 46, (255, 150, 130), s["gc"])
        tx(d, (310, gy + 358), "深さ 約1,600m", 40, (255, 150, 130), s["gc"])


def draw_river(img, t, c):
    s = state(c, dict(kind=0, sea=0, cut=0, mud=0, far=0, glow=0, v=0, gc=0, back=0))
    start(img, (116, 156, 186))
    T = c.seg["start"] + t
    over(img, lambda d: (_cross_valley if s["kind"] else _long_valley)(d, s, T, t))
    end(img, c, "概念図(縦を大きく強調)")


def draw_cups(img, t, c):
    s = state(c, dict(n=0))
    start(img)
    T = c.seg["start"] + t

    def f(d):
        for i in range(8):
            k = min(max(s["n"] - i, 0), 1)
            x, y = 200 + (i % 4) * 400, 300 + (i // 4) * 290
            L, R = [(0, 0), (34, 90), (110, 190)], [(230, 200), (300, 80), (330, 0)]
            p = [(x + a, y + b) for a, b in L + [(160, 120)] + R]
            d.polygon(p, fill=(60, 78, 104, 255))
            if k > 0.01:
                top = 12 + (1 - ease(k)) * 180
                xl = np.interp(top, [q[1] for q in L], [q[0] for q in L])
                xr = np.interp(top, [q[1] for q in R[::-1]], [q[0] for q in R[::-1]])
                body = [(x + xl, y + top)] + [q for q in p if q[1] > y + top] + [(x + xr, y + top)]
                d.polygon(body, fill=A((46, 140, 190), 0.95 if i < 7 else 0.5))       # 8 杯目は「7〜8 杯」の幅
                d.line([(x + xl, y + top + 2 * math.sin(T * 2 + i)), (x + xr, y + top + 2 * math.sin(T * 2 + i + 1))], fill=(226, 244, 252, 255), width=5)
                tx(d, (x + 165, y + 60), str(i + 1), 60, WHITE, k)
            d.line(p, fill=(170, 190, 214, 255), width=6, joint="curve")
        tx(d, (960, 236), "いまの地中海 7〜8杯ぶん", 64, YEL, min(s["n"] / 2, 1))
    over(img, f)
    end(img, c, "Haq ほか 2020")


def draw_ridges(img, t, c):
    """流れにそろった細長い丘を、上から見た図。"""
    s = state(c, dict(flow=0, cut=0))
    start(img, (150, 130, 98))
    T = c.seg["start"] + t
    rng = np.random.default_rng(17)
    hills = [(120 + i * 240 + (j % 2) * 110 + rng.normal(0, 20), 290 + j * 115 + rng.normal(0, 12), 52 + rng.random() * 26) for j in range(6) for i in range(8)]

    def f(d):
        k = s["cut"]
        for x, y, r in hills:
            for sc, col in ((1.0, (112, 92, 66)), (0.8, (178, 154, 114)), (0.5, (206, 184, 144))):
                pts = []
                for q in range(40):
                    ca, sa = math.cos(q / 40 * math.tau), math.sin(q / 40 * math.tau)
                    pts.append((x + r * ((1 - k) * 1.15 + k * (2.0 if ca > 0 else 0.85)) * ca * sc, y + r * ((1 - k) * 0.85 + k * 0.5) * sa * (1 - 0.35 * k * max(ca, 0)) * sc))
                d.polygon(pts, fill=col + (255,))
        if s["flow"] > 0.01:
            d.rectangle([0, 0, W, H], fill=(70, 150, 190, int(70 * s["flow"])))
            r_ = np.random.default_rng(23)
            for _ in range(260):
                a, b, e = r_.random(3)
                y0, x = 200 + a * 740, -80 + ((b + T * (0.32 + 0.2 * e)) % 1) * 2080
                for hx, hy, r in hills:
                    if abs(hx - x) < 130 and abs(hy - y0) < r * 0.75:
                        y0 += (1 if y0 >= hy else -1) * (r * 0.75 - abs(hy - y0)) * math.exp(-((x - hx) / 80) ** 2)
                        break
                d.line([(x - 60, y0), (x, y0)], fill=(236, 248, 255, int(210 * s["flow"])), width=5)
            arrow(d, (700, 190), (930, 190), YEL, 14, s["flow"], 42)
            tx(d, (600, 190), "水の向き", 42, YEL, s["flow"])
    over(img, f)
    end(img, c, "Micallef ほか 2024 をもとにした概念図")


def draw_rise(img, t, c):
    """1 日に 10m 上がる水と、3 階建ての家。"""
    s = state(c, dict(v=0))
    start(img, (128, 168, 198))
    T = c.seg["start"] + t

    def f(d):
        gy, k, x0, x1 = 850, 46, 760, 1160
        top = gy - 10 * k
        d.rectangle([0, gy, W, H], fill=(150, 124, 92, 255))
        d.rectangle([x0, top + 40, x1, gy], fill=(240, 232, 218, 255))
        d.polygon([(x0 - 30, top + 44), (x1 + 30, top + 44), (x1 - 40, top - 26), (x0 + 40, top - 26)], fill=(150, 78, 62, 255))
        for fl in range(3):
            yy = gy - (fl + 1) * 140 + 34
            d.line([(x0, yy + 106), (x1, yy + 106)], fill=(206, 196, 180, 255), width=5)
            for q in range(3):
                if fl == 0 and q == 1:
                    d.rectangle([x0 + 165, yy + 4, x0 + 235, gy], fill=(120, 86, 62, 255))
                else:
                    d.rectangle([x0 + 44 + q * 122, yy + 4, x0 + 112 + q * 122, yy + 74], fill=(112, 150, 178, 255), outline=(255, 255, 255, 255), width=5)
        wy = gy - 10.8 * k * s["v"]
        if s["v"] > 0.003:
            p = [(i, wy + 7 * math.sin(i / 90 + T * 3) + 4 * math.sin(i / 37 - T * 4)) for i in range(0, W + 20, 20)]
            d.polygon([(0, H)] + p + [(W, H)], fill=(34, 112, 160, 205))
            d.line(p, fill=(232, 246, 252, 255), width=7)
        d.line([(1340, gy), (1340, top)], fill=(255, 255, 255, 255), width=6)
        for q in (0, 5, 10):
            d.line([(1322, gy - q * k), (1358, gy - q * k)], fill=(255, 255, 255, 255), width=6)
        tx(d, (1380, top + 8), "10m", 66, YEL, 1, "lm")
        tx(d, (440, 330), f"{int(round(24 * s['v']))}時間", 110)
        tx(d, (440, 430), "最大のとき(2009年の計算)", 38)
    over(img, f)
    end(img, c, "Garcia-Castellanos ほか 2009")


def draw_tl(img, t, c):
    """kind 1 3,000年と600万年・2 半分と、もう半分・3 世界の海の塩の25分の1。"""
    s = state(c, dict(kind=1, a=0, b=0))
    start(img)
    kind = int(s["kind"])

    def spans(d):
        b, x1 = s["b"], 1640
        k = math.exp(math.log(0.0005) * b)
        w = 1300 * k * s["a"]
        d.line([(140, 560), (1780, 560)], fill=(112, 132, 160, 255), width=6)
        d.rectangle([x1 - max(w, 3), 520, x1, 600], fill=(255, 214, 64, 255))
        tx(d, (x1, 660), "今日", 46)
        tx(d, (x1 - w, 660), "縄文時代の終わりごろ", 46, WHITE, s["a"] * (k - 0.5) * 2)
        tx(d, (960, 400), "3,000年", 100, YEL, s["a"] * (1 - b * 2))
        tx(d, (960, 380), "約600万年前から、今日まで", 64, WHITE, b * 2 - 1)
        d.line([(340, 470), (1630, 470)], fill=A(WHITE, b * 2 - 1), width=5)
        tx(d, (340, 660), "約600万年前", 46, WHITE, b * 2 - 1)
        tx(d, (x1 + 8, 745), "3,000年は、この細い線", 46, YEL, b * 2 - 1, "rm")

    def halves(d):
        for i, (n, q, g) in enumerate((("海が干上がった", s["a"], "水面が下がり、塩が残る"), ("海の水が、流れ込み続けた", s["b"], "塩が、運ばれ続ける"))):
            x = 170 + i * 820
            d.rounded_rectangle([x, 300, x + 760, 820], 26, fill=A((48, 66, 92), q if i == 0 else 1), outline=A(YEL if i else (140, 162, 190), max(q, 0.25)), width=6)
            if i and q < 0.01:
                tx(d, (x + 380, 560), "もう半分は？", 60, (170, 188, 210))
                continue
            tx(d, (x + 380, 380), n, 50, YEL if i else WHITE, q)
            tx(d, (x + 380, 760), g, 40, WHITE, q)
            d.polygon([(x + 120, 480), (x + 190, 660), (x + 570, 660), (x + 640, 480)], fill=A((24, 34, 50), q))
            for top, col in ((630 if i == 0 else 520, (46, 140, 190)), (644 if i == 0 else 584, (242, 245, 248))):
                e = (top - 480) / 180 * 70
                d.polygon([(x + 120 + e, top), (x + 190, 660), (x + 570, 660), (x + 640 - e, top)], fill=A(col, q))
            if i:
                u = (t * 40) % 30
                arrow(d, (x + 30 + u, 500), (x + 170 + u, 500), (200, 236, 252), 16, q, 42)
            else:
                for j in range(5):
                    steam(d, x + 220 + j * 80, 630, (t * 0.5 + j / 5) % 1, t, q, 80)

    def share(d):
        for i in range(25):
            x, y = 420 + (i % 5) * 150, 270 + (i // 5) * 124
            a = s["a"] if i == 12 else 0
            d.rounded_rectangle([x, y, x + 136, y + 110], 14, fill=tuple(int(p * (1 - a) + q * a) for p, q in zip((58, 132, 178), (255, 214, 64))) + (255,))
            for q in range(5):
                d.rectangle([x + 22 + q * 22, y + 50 + (q * 13) % 30, x + 32 + q * 22, y + 60 + (q * 13) % 30], fill=(255, 255, 255, 230))
        tx(d, (1500, 480), "世界の海の塩の", 50)
        tx(d, (1500, 580), "25分の1", 92, YEL, s["a"])
        tx(d, (1500, 670), "地中海の底の塩", 44, WHITE, s["a"])
    over(img, {1: spans, 2: halves, 3: share}[kind])
    end(img, c, "" if kind == 2 else "この動画の計算")


@lru_cache(maxsize=1)
def _ship():
    im = Image.open(D / "assets" / "glomar.jpg").convert("RGB").crop((6, 20, 705, 560)).resize((870, 672), Image.LANCZOS)
    p = Image.new("RGB", (900, 702), (236, 234, 228))
    p.paste(im, (15, 15))
    return p


def draw_print(img, t, c):
    """掘削船の実物の写真(小さい写真なので、写真の紙として置く)。"""
    start(img, (40, 48, 60))
    z = 1 + 0.008 * min(c.t, 12)
    p = _ship()
    p = p.resize((int(p.width * z), int(p.height * z)), Image.LANCZOS)
    x, y = 780 - p.width // 2, 520 - p.height // 2
    img.paste(Image.new("RGB", p.size, (14, 18, 24)), (x + 12, y + 16))
    img.paste(p, (x, y))
    d = ImageDraw.Draw(img, "RGBA")
    for yy, s, size in ((560, "グローマー・", 46), (622, "チャレンジャー", 46), (690, "アメリカの掘削船", 36)):
        tx(d, (1530, yy), s, size)
    end(img, c, "写真: アメリカ政府 / Wikimedia Commons")
