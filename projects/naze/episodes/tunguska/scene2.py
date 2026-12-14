"""scene.py の続き。cutaway(空と地面の断面)・hole(沼の穴)・lake(湖)・photo(実物の写真)・baro(気圧計)・nightsky(明るい夜)・split(村から見た空)。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

from naze import kit
from naze import stage as sg
from naze.config import H, W
from naze.kit import state
from scene import A, D, ICE, RED, TEAL, arrow, end, glow, lerp, noise, rgb_draw, still, tx


def gline(img, *a):
    """sg.glow_line は RGBA にしか重ねられないので、写してから戻す。"""
    q = img.convert("RGBA")
    sg.glow_line(q, *a)
    img.paste(q.convert("RGB"), (0, 0))


# ---- 空と地面の断面 ----
GY = 800
CUT0 = dict(kind=0.0, obj=-1.0, hit=0.0, frag=0.0, pits=0.0, calm=0.0, find=0.0, stump=0.0, melt=0.0, scale=0.0, graze=0.0, blast=0.0, down=0.0, bare=0.0, side=0.0, fell=0.0, mark=0.0,
            jet=-1.0, near=0.0, press=0.0, crack=0.0, dust=0.0)
PITS = ((420, 60), (650, 84), (880, 50), (1110, 92), (1350, 64), (1560, 48))


@lru_cache(maxsize=1)
def _cutbg():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.array([34, 60, 104], np.float32) * (1 - yy) + np.array([206, 208, 200], np.float32) * yy ** .9
    a = np.broadcast_to(a, (H, W, 3)).copy()
    a += 10 * noise(H, W, 420, 60, 8)[..., None]
    g = np.array([92, 70, 50], np.float32) * (1 + .13 * noise(H, W, 60, 8, 1) + .09 * noise(H, W, 10, 5, 2))[..., None]
    a[GY:] = g[GY:]
    a[GY:GY + 14] = np.array([70, 98, 54], np.float32) * (1 + .15 * noise(H, W, 9, 3, 4)[GY:GY + 14, :, None])
    return sg.grade(np.clip(a, 0, 255).astype(np.uint8), .25)


def conifer(d, x, y, h, bare=0.0, lean=0.0):
    """横から見た木。lean は倒れる角(ラジアン、右が正)。"""
    ux, uy = math.sin(lean), -math.cos(lean)
    nx, ny = -uy, ux

    def q(u, v):
        return x + ux * h * u + nx * h * v, y + uy * h * u + ny * h * v
    br = (int(92 - 34 * bare), int(70 - 30 * bare), int(50 - 22 * bare), 255)
    d.line([q(0, 0), q(.97, 0)], fill=br, width=max(3, int(h * .045)))
    if bare < .99:
        for i, (a, b, w) in enumerate(((.14, .56, .24), (.36, .78, .19), (.58, 1.0, .135))):
            al = int(255 * (1 - bare))
            d.polygon([q(a, -w), q(b, 0), q(a, w)], fill=(34 + 8 * i, 82 + 12 * i, 48 + 8 * i, al))
            d.polygon([q(a, -w), q(b, 0), q(a, -w * .25)], fill=(54 + 8 * i, 110 + 12 * i, 64 + 8 * i, al))
    if bare > .4:
        for u in (.5, .66, .8):
            for sgn in (-1, 1):
                d.line([q(u, 0), q(u + .05, .05 * sgn)], fill=br, width=4)


def rock(d, x, y, r, kind, seed=3, a=1.0):
    rg = np.random.default_rng(seed)
    n = 11
    rr = r * (1 + rg.uniform(-.16, .14, n))
    pts = [(x + rr[i] * math.cos(2 * math.pi * i / n), y + rr[i] * math.sin(2 * math.pi * i / n)) for i in range(n)]
    col = ((128, 112, 100), (206, 230, 244), (150, 156, 168))[int(round(kind))]
    d.polygon(pts, fill=A([v * .62 for v in col], a))
    d.polygon([(x + (px - x) * .86 - r * .08, y + (py - y) * .86 - r * .10) for px, py in pts], fill=A(col, a))
    for _ in range(4 if r > 100 else 0):
        q, e = rg.uniform(-.45, .45, 2) * r, r * rg.uniform(.08, .18)
        d.ellipse([x + q[0] - e, y + q[1] - e * .8, x + q[0] + e, y + q[1] + e * .8], fill=A([v * .75 for v in col], a))


def ky(h):
    """目もり付きの絵の高さ(km) → 画面の y。"""
    return GY - h * 21.5


@lru_cache(maxsize=1)
def _rush():
    """上下が続く空気の流れ(鏡で重ねる)。"""
    b = noise(1600, W, 16, 260, 7)
    return np.vstack([b, b[::-1], b])


def _near(img, s, t):
    """落ちてくる岩の大写し。前の空気が押しつぶされる。"""
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array([30, 52, 92], np.float32) * (1 - yy) + np.array([92, 128, 162], np.float32) * yy, (H, W, 3)).copy()
    o = int(t * 900) % 3200
    a += 26 * _rush()[o:o + H, :, None]
    img.paste(Image.fromarray(sg.grade(np.clip(a, 0, 255).astype(np.uint8), .3)), (0, 0))
    x, y = 960 + 5 * math.sin(t * 31), 430 + 4 * math.sin(t * 27)
    for i in range(7):
        glow(img, x + 10 * math.sin(i + t * 9), y - 70 - i * 70, 250 - i * 22, (255, 150, 70), .42)
    d = ImageDraw.Draw(img, "RGBA")
    cr = s["crack"]
    for i in range(int(26 * s["press"] * (1 - cr))):                         # 押しつぶされた空気(前に重なる弧)
        r = 166 + i * 3.4
        d.arc([x - r * 1.15, y - r + 10, x + r * 1.15, y + r + 10], 18 + i * .4, 162 - i * .4, fill=(255, 238 - i * 3, 190 - i * 4, 210 - i * 4), width=5)
    for i in range(9):                                                       # 前から来る空気
        u = (t * 1.4 + i * .37) % 1
        yb = 1000 - u * 210
        arrow(d, (560 + i * 100, yb + 80), (560 + i * 100, yb), ICE, 8, .85 * math.sin(math.pi * u), 24)
    if cr < .05:
        rock(d, x, y, 165, 0)
    else:
        for i in range(9):
            q = 2 * math.pi * i / 9
            rock(d, x + math.cos(q) * (70 + 190 * cr), y + math.sin(q) * (60 + 130 * cr), (78 - 22 * cr) * (.55 + .3 * (i * 5 % 4)), 0, seed=i)
    if s["blast"] > .01:
        glow(img, x, y, 300 + 1500 * s["blast"], (255, 232, 180), 2.4 * s["blast"])
        glow(img, x, y, 900 * s["blast"] + 100, (255, 254, 244), 3 * s["blast"])
    d = ImageDraw.Draw(img, "RGBA")
    if s["press"] > .7 and cr < .05:
        k = (s["press"] - .7) * 4
        tx(d, (1420, 640), "押しつぶされた空気", 46, sg.YEL, k, "lm")
        d.line([(1405, 640), (1150, 600)], fill=A(sg.YEL, k), width=4)


@rgb_draw
def draw_cutaway(img, t, c):
    s = state(c, CUT0)
    tt = c.seg["start"] + t
    if s["near"] > .5:
        _near(img, s, tt)
        return end(img, c)
    img.paste(Image.fromarray(_cutbg()), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    kind, sc, hit, blast = s["kind"], s["scale"], s["hit"], s["blast"]
    th = 150 if sc < .5 else 66                                             # 木の高さ(目もり付きの絵は小さく)
    by = GY - 400 if sc < .5 else ky(8)                                      # 爆発の高さ
    if sc > .01:
        d.line([(230, GY), (230, 110)], fill=A(sg.WHITE, .8 * sc), width=4)
        for h in (0, 10, 20, 30):
            d.line([(230, ky(h)), (252, ky(h))], fill=A(sg.WHITE, sc), width=4)
            tx(d, (214, ky(h)), f"{h}km" if h else "地面", 34, sg.WHITE, sc, "rm")
    if hit > .01:                                                           # 穴
        w, dp = 330 * hit, 150 * hit
        for f, col in ((1.0, (130, 128, 116)), (.985, tuple(int(v) for v in _cutbg()[GY - 12, 960]))):
            d.polygon([(960 + w * f * math.cos(q), GY - 4 + dp * f * math.sin(q)) for q in np.linspace(0, math.pi, 40)], fill=col + (255,))
        for k in (-1, 1):
            d.polygon([(960 + k * w * .98, GY + 6), (960 + k * w * 1.14, GY - 42 * hit), (960 + k * w * 1.5, GY + 4)], fill=(112, 86, 60, 255))
    if s["pits"] > .01:
        for x, w in PITS:
            w *= s["pits"]
            d.polygon([(x + w * math.cos(q), GY - 3 + w * .7 * math.sin(q)) for q in np.linspace(0, math.pi, 24)], fill=tuple(int(v) for v in _cutbg()[GY - 12, 960]) + (255,))
    n = 23 if sc < .5 else 41
    for i in range(n):                                                      # 木
        x = 40 + (W - 80) * i / (n - 1)
        r = x - 960
        if (sc > .01 and x < 270) or (s["pits"] > .01 and any(abs(x - q) < w for q, w in PITS)) or (hit > .05 and abs(r) < 420 * hit):
            continue
        ctr, lean = abs(r) < (230 if sc < .5 else 120), 0.0
        if hit > .05 and s["calm"] < .5:
            lean = math.copysign(1.35, r) * hit * min(1, 1.5 - abs(r) / 960)
        if s["fell"] > 0 and not ctr:
            lean = math.copysign(1.42, r) * s["fell"]
        conifer(d, x, GY + 6, th * (1 + .12 * math.sin(i * 2.7)), bare=s["bare"] if ctr else 0, lean=lean + .03 * math.sin(tt * 2 + i) * (1 - min(abs(lean), 1)))
    if s["stump"] > .01:
        stump(d, 960 + 420 * hit, GY + 4 - 900 * hit * (1 - hit * .55), .8, 2.6 * hit)
    if hit > .02 and s["calm"] < .5:
        glow(img, 960, GY - 20, 700 * min(hit * 1.6, 1), (255, 206, 130), 1.6 * (1 - hit * .75))
        d = ImageDraw.Draw(img, "RGBA")
        rg = np.random.default_rng(2)
        for i in range(46):
            q, sp = rg.uniform(-1.1, 1.1), rg.uniform(.4, 1)
            x, y = 960 + math.sin(q) * 760 * sp * hit, GY - math.cos(q) * 620 * sp * hit * (1.75 - hit)
            e = rg.uniform(4, 13)
            d.ellipse([x - e, y - e, x + e, y + e], fill=(96, 74, 54, 235))
    if s["find"] > .01:
        glow(img, 960, GY + 112, 170, (255, 214, 120), .5 * s["find"])
        d = ImageDraw.Draw(img, "RGBA")
        rock(d, 960, GY + 112, 48 * s["find"], 2)
        tx(d, (1030, GY + 70), "隕石？", 46, sg.YEL, s["find"], "lm")
    if s["graze"] > 0:                                                      # かすめて帰る
        pts = [(1840 - 1300 * u, ky(11) - 375 * (2 * u - 1) ** 2) for u in np.linspace(0, s["graze"], 60)]
        gline(img, pts, (255, 190, 110), 8)
        glow(img, *pts[-1], 120, (255, 190, 110), .9)
        d = ImageDraw.Draw(img, "RGBA")
        rock(d, *pts[-1], 34, 2)
        tx(d, (850, 190), "宇宙へ帰る", 46, sg.YEL, (s["graze"] - .75) * 4)
    elif s["obj"] >= 0 and hit < .1:                                        # 落ちてくるもの
        p0, p1, u = (1780, 60), (960, GY - 14), s["obj"]
        x, y = lerp(p0, p1, u)
        if s["frag"] > .5 and u > .42:
            k, q = (u - .42) / .58, lerp(p0, p1, .42)
            for i, (X, _) in enumerate(PITS):
                if s["pits"] < .5:
                    e = lerp(q, (X, GY - 10), min(k * (1 + .05 * (i % 3)), 1))
                    gline(img, [lerp(q, (X, GY - 10), max(k - .16, 0)), e], (255, 170, 80), 6)
                    rock(ImageDraw.Draw(img, "RGBA"), *e, 17, kind, seed=i)
        elif blast < .03:
            mt, ice = s["melt"], kind == 1
            gline(img, [lerp(p0, p1, v) for v in np.linspace(max(0.0, u - .22), u, 12)], ICE if ice else (255, 170, 80), 12, max(.2, 1 - mt))
            glow(img, x, y, 190, (206, 232, 255) if ice else (255, 190, 110), .9 * (1 - mt))
            d = ImageDraw.Draw(img, "RGBA")
            if mt > .01:
                rg = np.random.default_rng(5)
                for i in range(70):
                    q, sp, e = rg.uniform(0, 2 * math.pi), rg.uniform(.2, 1), rg.uniform(3, 10) * (1 - .4 * mt)
                    X, Y = x + math.cos(q) * 260 * sp * mt, y + math.sin(q) * 150 * sp * mt
                    d.ellipse([X - e, Y - e, X + e, Y + e], fill=A(ICE, .85 * (1 - mt * .45)))
            if mt < .95:
                rock(d, x, y, 44 * (1 - .95 * mt), kind)
    if blast > .01:                                                         # 空の上の爆発
        fl, R = max(.15, 1 - blast), blast * 1050
        d = ImageDraw.Draw(img, "RGBA")
        g = math.degrees(math.asin(min(1, (GY - by) / max(R, 1))))          # 地面から下には波を描かない
        for i in range(4):
            r = R - i * 46
            if r > 20:
                box, col = [960 - r, by - r, 960 + r, by + r], (255, 244, 214, int(200 * (1 - i / 4) * (1 - blast * .6)))
                if g >= 90:
                    d.ellipse(box, outline=col, width=8 - i)
                else:
                    d.arc(box, 180 - g, 360 + g, fill=col, width=8 - i)
        glow(img, 960, by, 330 + 200 * fl, (255, 206, 130), .9 * fl + .2)
        glow(img, 960, by, 130, (255, 254, 240), 1.6 * fl + .4)
        d = ImageDraw.Draw(img, "RGBA")
        if s["dust"] > .01:
            rg, f = np.random.default_rng(9), 1 - s["dust"]
            for i in range(110):
                q, sp = rg.uniform(0, 2 * math.pi), rg.uniform(.25, 1)
                X, Y = 960 + math.cos(q) * 620 * sp * (.3 + s["dust"]), by + math.sin(q) * 250 * sp * (.3 + s["dust"]) + 40 * s["dust"]
                Y = min(Y, GY - 14)
                e = (8 + 11 * rg.random()) * (.55 + .45 * f)
                d.ellipse([X - e, Y - e, X + e, Y + e], fill=A((255, 150 + 60 * f, 80), .5 + .5 * f))
    ph = (tt * .9) % 1
    if s["down"] > .01:
        for x in (820, 960, 1100):
            y = by + 120 + 70 * ph
            arrow(d, (x, y), (x, y + 90), TEAL, 13, s["down"] * math.sin(math.pi * ph) ** .5, 38)
    if s["side"] > .01:
        for k in (-1, 1):
            for j in range(3):
                x, y = 960 + k * (330 + j * 190), GY - 150 + 22 * j
                arrow(d, (x + k * 50 * ph, y), (x + k * (110 + 50 * ph), y + 16), TEAL, 13, s["side"] * math.sin(math.pi * ph) ** .5, 38)
    if s["mark"] > .01:
        w = 240 if sc < .5 else 130
        d.rounded_rectangle([960 - w, GY - th * 1.35, 960 + w, GY + 22], 26, outline=A(sg.YEL, s["mark"]), width=7)
    if s["jet"] >= 0:
        x, y = 330 + 420 * s["jet"], ky(10)
        d.ellipse([x - 70, y - 11, x + 70, y + 11], fill=(244, 248, 252, 255))
        d.polygon([(x - 62, y), (x - 84, y - 34), (x - 58, y - 34), (x - 34, y - 6)], fill=(90, 150, 220, 255))
        d.polygon([(x - 8, y + 2), (x - 46, y + 34), (x - 24, y + 34), (x + 26, y + 2)], fill=(206, 216, 228, 255))
        tx(d, (x, y - 62), "旅客機", 38)
    end(img, c)


# ---- 沼の穴 ----
def stump(d, x, y, k, rot=0.0):
    """切り株(根もとが x, y)。"""
    ca, sa = math.cos(rot), math.sin(rot)

    def q(u, v):
        return x + (u * ca - v * sa) * k, y + (u * sa + v * ca) * k
    for a, b in ((-150, 26), (-96, 46), (-30, 56), (44, 54), (110, 44), (158, 22)):
        d.line([q(a * .25, -22), q(a * .7, b * .3), q(a, b)], fill=(58, 40, 28, 255), width=max(3, int(17 * k)), joint="curve")
    d.polygon([q(-64, 12), q(-50, -92), q(50, -92), q(66, 12)], fill=(118, 86, 58, 255))
    for u in (-34, -12, 12, 34):
        d.line([q(u * 1.2, 4), q(u, -84)], fill=(78, 54, 36, 255), width=max(2, int(5 * k)))
    if abs(rot) < .2:
        d.ellipse([*q(-52, -108), *q(52, -76)], fill=(206, 170, 120, 255), outline=(98, 70, 46, 255))
        for r in (38, 25, 12):
            d.ellipse([*q(-r, -92 - r * .28), *q(r, -92 + r * .28)], outline=(140, 104, 66, 255), width=2)


@lru_cache(maxsize=1)
def _bogtop():
    """くぼみの並ぶ沼を斜めから。横 2900。"""
    w = 2900
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array([120, 124, 84], np.float32) * (1 - yy) + np.array([92, 96, 54], np.float32) * yy, (H, w, 3)).copy()
    a *= (1 + .16 * noise(H, w, 90, 14, 11) + .13 * noise(H, w, 12, 5, 12))[..., None]
    a[:300] = np.array([150, 176, 196], np.float32) * (1 - yy[:300] * 2) + np.array([206, 212, 206], np.float32) * yy[:300] * 2
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    rg = np.random.default_rng(6)
    for i in range(230):
        conifer(d, i * 12.7 + rg.uniform(-5, 5), 306 + rg.uniform(-4, 8), rg.uniform(46, 92))
    for x, y, r in ((300, 520, 130), (700, 440, 82), (980, 660, 210), (1480, 480, 120), (1880, 620, 180), (2260, 450, 92), (2560, 690, 200), (560, 800, 170), (1430, 820, 150)):
        for k in range(14, 0, -1):
            e = r * (1 + k * .014)
            d.ellipse([x - e, y - e * .36, x + e, y + e * .36], fill=(64, 58, 36, 26))
        d.ellipse([x - r, y - r * .34, x + r, y + r * .34], fill=(38, 56, 66, 255), outline=(30, 34, 24, 255), width=3)
        d.ellipse([x - r * .86, y - r * .27, x + r * .5, y + r * .1], fill=(96, 128, 142, 90))
        for j in range(30):
            q = rg.uniform(0, 2 * math.pi)
            X, Y = x + r * 1.06 * math.cos(q), y + r * .37 * math.sin(q)
            d.line([(X, Y), (X + rg.uniform(-8, 8), Y - rg.uniform(12, 34))], fill=(150, 146, 78, 255), width=3)
    return np.asarray(im)


def _holebg():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array([120, 156, 184], np.float32) * (1 - yy) + np.array([214, 216, 206], np.float32) * yy, (H, W, 3)).copy()
    peat = np.array([74, 52, 36], np.float32) * (1 + .2 * noise(H, W, 80, 6, 21) + .12 * noise(H, W, 12, 4, 22))[..., None]
    u = np.clip(np.abs(np.arange(W, dtype=np.float32) - 960) / 560, 0, 1)
    prof = 400 + 350 * np.where(u < 1, 1 - u ** 2.6, 0)
    Y = np.arange(H)[:, None]
    a = np.where((Y > prof[None])[..., None], peat, a)
    a = np.where(((Y > prof[None]) & (Y < prof[None] + 16))[..., None], a * .6 + np.array([86, 96, 44], np.float32) * .6, a)
    return sg.grade(np.clip(a, 0, 255).astype(np.uint8), .22), prof


def _peat():
    return sg.grade(np.clip(np.array([82, 58, 40], np.float32) * (1 + .22 * noise(H, W, 90, 7, 21) + .14 * noise(H, W, 10, 4, 22))[..., None], 0, 255).astype(np.uint8), .3)


@rgb_draw
def draw_hole(img, t, c):
    s = state(c, dict(many=0.0, pan=0.0, water=1.0, width=0.0, pool=0.0, trench=0.0, stump=0.0, zoom=0.0, grain=-1.0))
    tt = c.seg["start"] + t
    if s["grain"] >= 0:                                                     # 泥の中の小さな粒
        img.paste(Image.fromarray(still("peat", 1, _peat)), (0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        g = s["grain"]
        r = 60 + 250 * g
        d.ellipse([960 - r, 520 - r, 960 + r, 520 + r], fill=(38, 30, 26, 255), outline=A(sg.WHITE), width=8)
        rg = np.random.default_rng(12)
        for i in range(13):
            q, v = rg.uniform(0, 2 * math.pi) + t * .03, rg.uniform(.1, .72) * r
            rock(d, 960 + v * math.cos(q), 520 + v * math.sin(q), rg.uniform(10, 25) * g + 2, 2, seed=i)
        tx(d, (1300, 740), "大きく拡大した図", 38, sg.WHITE, g * 2 - 1, "lm")
        return end(img, c)
    if s["many"] > .5:
        b = _bogtop()
        x = int((b.shape[1] - W) * min(max(s["pan"] * .85 + .01 * min(c.t, 12), 0), 1))
        img.paste(Image.fromarray(sg.grade(b[:, x:x + W].copy(), .2)), (0, 0))
        return end(img, c)
    b, prof = still("hole", 1, _holebg)
    img.paste(Image.fromarray(b), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for i, x in enumerate((60, 150, 262, 1660, 1770, 1872)):
        conifer(d, x, 408, 190 + 40 * math.sin(i * 2.3), lean=.015 * math.sin(tt * 1.5 + i))
    top = 425 + 325 * (1 - s["water"])
    if s["trench"] > .01:                                                   # 溝から水を出す
        u = s["trench"]
        mk = Image.new("L", (W, H), 0)
        ImageDraw.Draw(mk).polygon([(482, 396), (482, 398 + 130 * u), (0, 398 + 190 * u), (0, 396)], fill=255)
        img.paste(Image.fromarray(np.repeat(cv2.blur(b[380:381], (401, 1)), H, 0)), (0, 0), mk)
        d = ImageDraw.Draw(img, "RGBA")
        if .02 < s["water"] < .99:
            d.polygon([(520, 398 + 108 * u), (480, 398 + 130 * u), (0, 398 + 190 * u), (0, 398 + 164 * u)], fill=(70, 120, 150, 235))
            for k in range(5):
                q = (tt * .5 + k / 5) % 1
                x = 460 - 440 * q
                arrow(d, (x, 506 + 56 * q), (x - 60, 514 + 56 * q), sg.WHITE, 7, .8, 22)
    if s["stump"] > .02:
        stump(d, 960, 742 + 30 * (1 - s["stump"]), (1 + .35 * s["zoom"]) * s["stump"])
    if s["water"] > .01:
        xs = np.arange(W)[prof > top]
        if len(xs):
            L, R = int(xs[0]), int(xs[-1])
            up = [(x, top + 3 * math.sin(x / 60 + tt * 2)) for x in range(L, R, 12)]
            d.polygon(up + [(x, float(prof[x])) for x in range(R, L, -12)], fill=(44, 92, 122, 225))
            d.line(up, fill=(190, 222, 234, 255), width=5)
    if s["stump"] < .01 and s["water"] < .03 and s["zoom"] > .01:
        sg.stext(d, (960, 640), "？", sg.F("meiryob.ttc", 130), A(sg.YEL, s["zoom"]), anchor="mm")
    if s["width"] > .01:
        for k in (-1, 1):
            arrow(d, (960, 330), (960 + k * 530 * s["width"], 330), sg.YEL, 8)
        tx(d, (960, 282), "32m", 70, sg.YEL, s["width"])
    if s["pool"] > .01:
        w, k = 530 * 25 / 32, s["pool"]
        d.rounded_rectangle([960 - w, 470, 960 + w, 590], 12, fill=(70, 180, 220, int(235 * k)), outline=A(sg.WHITE, k), width=6)
        for j in range(1, 4):
            d.line([(960 - w + 10, 470 + 30 * j), (960 + w - 10, 470 + 30 * j)], fill=(240, 250, 255, int(170 * k)), width=3)
        tx(d, (960, 530), "25mプール", 46, sg.WHITE, k)
    end(img, c, "概念図（深さは誇張）")


# ---- 湖 ----
def _lakeprof():
    u = np.clip(np.abs(np.arange(W, dtype=np.float32) - 800) / 560, 0, 1)
    return 400 + 330 * ((1 - u) * .8 + (1 - u * u) * .2)


def _lakebg():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array([108, 150, 184], np.float32) * (1 - yy) + np.array([214, 218, 210], np.float32) * yy, (H, W, 3)).copy()
    g = np.array([104, 84, 62], np.float32) * (1 + .12 * noise(H, W, 70, 9, 31) + .09 * noise(H, W, 9, 5, 32))[..., None]
    Y, prof = np.arange(H)[:, None], _lakeprof()[None]
    flat = np.where((Y > 400)[..., None], g, a)
    lake = np.where((Y > prof)[..., None], g, a)
    k = np.clip((Y - 412) / 330, 0, 1)[..., None]
    lake = np.where(((Y > 412) & (Y <= prof))[..., None], np.array([70, 146, 186], np.float32) * (1 - k) + np.array([18, 54, 92], np.float32) * k, lake)
    lake = np.where(((Y > prof) & (Y < prof + 26) & (prof > 402))[..., None], np.array([146, 128, 96], np.float32), lake)
    return [sg.grade(np.clip(q, 0, 255).astype(np.uint8), .22) for q in (lake, flat)]


@lru_cache(maxsize=1)
def _messtex():
    n = noise(800, 300, 46, 22, 41) * .5 + noise(800, 300, 13, 11, 42) * .5
    return np.clip(np.array([112, 88, 62], np.float32) * (1 + .6 * n[..., None]), 0, 255).astype(np.uint8)


@rgb_draw
def draw_lake(img, t, c):
    s = state(c, dict(before=0.0, zoom=0.0, fall=0.0, splash=0.0, depth=0.0, cone=0.0, core=0.0, mud=0.0, mess=0.0, line=0.0, rim=0.0, norim=0.0, varve=0.0))
    tt = c.seg["start"] + t
    lake, flat = still("lake", 1, _lakebg)
    b = s["before"]
    img.paste(Image.fromarray(cv2.addWeighted(lake, 1 - b, flat, b, 0)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for i, x in enumerate((40, 110, 178, 1420, 1490, 1570, 1650, 1740, 1830, 1890) if b < .5 else range(40, W, 72)):
        if s["mud"] > .01 and x > 1300:
            continue
        conifer(d, x, 406, 120 + 26 * math.sin(i * 2.3), lean=.015 * math.sin(tt * 1.5 + i))
    if s["fall"] > 0 and b > .9:
        p0, p1 = (1500, 40), (800, 390)
        p = lerp(p0, p1, s["fall"])
        gline(img, [lerp(p0, p1, v) for v in np.linspace(max(0, s["fall"] - .3), s["fall"], 10)], (255, 170, 80), 11)
        glow(img, *p, 130, (255, 190, 110), .8)
        d = ImageDraw.Draw(img, "RGBA")
        rock(d, *p, 30, 0)
    if 0 < s["splash"] < .99:
        u, rg = s["splash"], np.random.default_rng(3)
        for i in range(60):
            q, sp, e = rg.uniform(-1, 1), rg.uniform(.4, 1), rg.uniform(4, 14)
            x, y = 800 + q * 620 * sp * u, 400 - 1680 * sp * u * (1 - u)
            d.ellipse([x - e, y - e, x + e, y + e], fill=(120, 104, 80, 230) if i % 2 else (150, 200, 224, 230))
    if b < .05:
        for k in range(5):                                                  # 水面のゆれ
            x = 320 + (k * 230 + tt * 26) % 870
            d.line([(x, 418 + 2 * math.sin(tt * 2 + k)), (x + 90, 418 + 2 * math.sin(tt * 2 + k + 1))], fill=(220, 240, 250, 190), width=4)
        if s["core"] + s["depth"] + s["rim"] + s["norim"] < .01:
            for k in (-1, 1):
                arrow(d, (800, 350), (800 + 540 * k, 350), sg.WHITE, 6, .9, 24)
            tx(d, (800, 306), "約500m", 46)
    if s["depth"] > .01:
        arrow(d, (800, 420), (800, 420 + 296 * s["depth"]), sg.YEL, 9)
        tx(d, (830, 520), "50m", 66, sg.YEL, s["depth"], "lm")
    if s["cone"] > .01:
        p = _lakeprof()
        pts = [(x, float(p[x]) + 2) for x in range(242, 1360, 6)]
        n = int(len(pts) / 2 * s["cone"]) + 1
        d.line(pts[:n], fill=A(sg.YEL), width=8)
        d.line(pts[::-1][:n], fill=A(sg.YEL), width=8)
    if s["rim"] + s["norim"] > .01:
        for k in (-1, 1):
            x, h = 800 + k * 590, 96
            pts = [(x - 130, 402), (x - 50, 402 - h * .75), (x, 402 - h), (x + 50, 402 - h * .75), (x + 130, 402)]
            if s["rim"] > .01:
                d.polygon(pts, fill=(150, 118, 82, int(235 * s["rim"])))
            for q0, q1 in zip(pts, pts[1:]):
                for j in range(0, 6, 2):
                    d.line([lerp(q0, q1, j / 6), lerp(q0, q1, (j + 1) / 6)], fill=A(RED, s["norim"]), width=6)
        tx(d, (800, 240), "ふちの盛り上がり" if s["norim"] < .5 else "ふちの盛り上がりが、ない", 48, sg.YEL, max(s["rim"], s["norim"]))
    if s["core"] > .01:
        u = s["core"]
        d.line([(800, 60), (800, 120 + 680 * u)], fill=(210, 216, 222, 255), width=20)
        d.line([(796, 60), (796, 120 + 680 * u)], fill=(255, 255, 255, 255), width=5)
        d.polygon([(700, 408), (900, 408), (872, 440), (728, 440)], fill=(170, 70, 50, 255))
    if s["mud"] > .01:
        a = min(s["mud"] * 4, 1)
        x0, x1, y0, y1 = 1400, 1620, 215, 815
        d.polygon([(810, 735), (x0 - 12, y0), (x0 - 12, y1), (810, 800)], fill=(255, 255, 255, int(46 * a)))
        d.rounded_rectangle([x0 - 14, y0 - 14, x1 + 14, y1 + 14], 18, fill=(30, 34, 40, int(255 * a)), outline=A(sg.WHITE, a), width=5)
        ym = y0 + (y1 - y0) * .57
        if s["varve"] > .01:                                                # しまを数える
            n = 34
            for i in range(n):
                yy = y0 + (y1 - y0) * i / n
                d.rectangle([x0, yy, x1, yy + (y1 - y0) / n], fill=A((186, 164, 120) if i % 2 else (104, 82, 58), a))
                if i / n < s["varve"] and i % 2 == 0:
                    d.line([(x1 + 22, yy + 9), (x1 + 52, yy + 9)], fill=A(sg.YEL), width=5)
            if s["varve"] > .6:
                tx(d, (x1 + 72, 490), "1年に", 40, sg.YEL, 1, "lm")
                tx(d, (x1 + 72, 540), "1本", 40, sg.YEL, 1, "lm")
            tx(d, ((x0 + x1) / 2, y0 - 46), "しま模様（数は簡略）", 34)
        else:
            for i in range(17):
                yy = y0 + (ym - y0) * i / 17
                d.rectangle([x0, yy, x1, yy + (ym - y0) / 17 + 1], fill=A((178, 158, 118) if i % 2 else (150, 130, 94), a * min(max(s["mud"] * 20 - i, 0), 1)))
            h = int((y1 - ym) * s["mess"])
            if h > 2:
                img.paste(Image.fromarray(_messtex()[:h, :x1 - x0]), (x0, int(ym)))
                d = ImageDraw.Draw(img, "RGBA")
            tx(d, (x1 + 30, (y0 + ym) / 2), "きれいな泥", 40, sg.WHITE, s["mud"] * 2 - 1, "lm")
            tx(d, (x1 + 30, (ym + y1) / 2), "乱れた泥", 40, sg.WHITE, s["mess"] * 2 - 1, "lm")
            if s["line"] > .01:
                d.line([(x0 - 40, ym), (x0 - 40 + (x1 - x0 + 80) * s["line"], ym)], fill=A(RED), width=10)
    if s["zoom"] > .01:
        z = 1 + .3 * s["zoom"]
        a = cv2.warpAffine(np.asarray(img), np.array([[z, 0, 800 * (1 - z) + 160 * s["zoom"]], [0, z, 480 * (1 - z)]], np.float32), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
        img.paste(Image.fromarray(a), (0, 0))
    end(img, c, "概念図（深さは誇張）")


# ---- 写真 ----
STANDING = ((.612, -.1, .648, .55), (.905, -.1, .975, .85))


def shade(img):
    """右上の出典の字が読めるように、上の帯を暗くする。"""
    a = np.asarray(img.crop((0, 0, W, 120))).astype(np.float32) * np.linspace(.12, 1, 120, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))


PHO = dict(kulik="KulikTrees1929.jpg", stamp="KulikStamp1958.jpg", chel="Chelyabinsk2013.jpg", land="Landsat2024.jpg")
PCR = dict(kulik="写真: クーリクの探検隊 1929年", stamp="ソ連の切手 1958年", chel="写真: Nikita Plekhanov（CC BY-SA 3.0）", land="衛星写真: NASA Earth Observatory / USGS")


@lru_cache(maxsize=None)
def _photo(n):
    a = cv2.cvtColor(cv2.imdecode(np.fromfile(D / "assets" / PHO[n], np.uint8), 1), cv2.COLOR_BGR2RGB)
    if n == "land":                                                         # 小さいので大きくしてから寄る
        a = np.clip(cv2.resize(a, None, fx=2.2, fy=2.2, interpolation=cv2.INTER_CUBIC).astype(np.float32) * 1.15, 0, 255).astype(np.uint8)
    return a


@rgb_draw
def draw_photo(img, t, c):
    """src 写真・x, y 見る所(0〜1)・z 寄り・dim・glass 割れた窓"""
    s = state(c, dict(src="kulik", x=.5, y=.5, z=1.0, dim=0.0, glass=0.0, ring=0.0))
    a = _photo(s["src"])
    h, w = a.shape[:2]
    z = max(W / w, H / h) * s["z"] * (1 + .007 * min(c.t, 14))
    px, py = min(max(s["x"], W / 2 / z / w), 1 - W / 2 / z / w) * w, min(max(s["y"], H / 2 / z / h), 1 - H / 2 / z / h) * h
    o = cv2.warpAffine(a, np.array([[z, 0, W / 2 - z * px], [0, z, H / 2 - z * py]], np.float32), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    img.paste(Image.fromarray(sg.grade(cv2.convertScaleAbs(o, alpha=1 - .6 * s["dim"]), .2)), (0, 0))
    if s["glass"] > .01:
        d, rg = ImageDraw.Draw(img, "RGBA"), np.random.default_rng(1)
        x, y, k = 620, 560, s["glass"]
        for i in range(17):
            q = 2 * math.pi * i / 17 + rg.uniform(-.12, .12)
            L, p = rg.uniform(500, 1300) * k, (x, y)
            for j in range(5):
                n = (p[0] + math.cos(q) * L / 5 + rg.uniform(-14, 14) * k, p[1] + math.sin(q) * L / 5 + rg.uniform(-14, 14) * k)
                d.line([p, n], fill=(240, 248, 255, 215), width=4 if j < 2 else 2)
                p = n
        for r in (70, 150, 260):
            pts = [(x + r * k * rg.uniform(.85, 1.15) * math.cos(q), y + r * k * rg.uniform(.85, 1.15) * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 18)]
            d.line(pts + pts[:1], fill=(240, 248, 255, 190), width=3)
    if s["ring"] > .01:                                                     # 立っている木を囲む
        d, k = ImageDraw.Draw(img, "RGBA"), s["ring"]
        for u0, v0, u1, v1 in STANDING:
            d.rounded_rectangle([W / 2 + z * (u0 * w - px), H / 2 + z * (v0 * h - py), W / 2 + z * (u1 * w - px), H / 2 + z * (v1 * h - py)], 22, outline=A(sg.YEL, k), width=8)
    shade(img)
    end(img, c, PCR[s["src"]])


# ---- 気圧計の紙 ----
def _paper():
    a = np.full((H, W, 3), (228, 218, 194), np.float32) * (1 + .03 * noise(H, W, 30, 30, 51))[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for i in range(0, W, 48):
        big = i % 240 == 0
        d.line([(i, 0), (i, H)], fill=(170, 110, 84) if big else (196, 160, 130), width=3 if big else 1)
        d.line([(0, i), (W, i)], fill=(170, 110, 84) if big else (196, 160, 130), width=3 if big else 1)
    return sg.grade(np.asarray(im), .3)


@rgb_draw
def draw_baro(img, t, c):
    s = state(c, dict(p=0.0))
    img.paste(Image.fromarray(still("paper", 1, _paper)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def y(x):
        u = (x - 1060) / 70
        return 540 + 10 * math.sin(x / 210) + 4 * math.sin(x / 37) - 118 * math.exp(-u * u / 3.2) * math.sin(u * 2.0) - 34 * math.exp(-((x - 1330) / 60) ** 2) * math.sin((x - 1330) / 20)
    X = int(120 + 1480 * s["p"])
    d.line([(x, y(x)) for x in range(60, X, 3)], fill=(40, 44, 92, 255), width=7, joint="curve")
    d.ellipse([X - 11, y(X) - 11, X + 11, y(X) + 11], fill=(40, 44, 92, 255))
    d.line([(X, y(X)), (X + 900, y(X) - 240)], fill=(70, 70, 76, 255), width=14)       # 針
    d.line([(X, y(X) - 4), (X + 900, y(X) - 244)], fill=(190, 190, 196, 255), width=4)
    if X > 1400:
        d.rounded_rectangle([930, 370, 1210, 710], 24, outline=A((214, 60, 48), (X - 1400) / 120), width=8)
    tx(d, (120, 230), "イギリスの気圧計（1908年6月30日）", 44, sg.WHITE, 1, "lm")
    shade(img)
    end(img, c, "概念図（Whipple 1930 をもとに）")


# ---- 明るい夜 ----
def _town():
    im = Image.new("L", (W, H), 0)
    d, rg, x = ImageDraw.Draw(im), np.random.default_rng(14), -20
    while x < W:
        w, h = int(rg.integers(70, 150)), int(rg.integers(60, 150))
        d.rectangle([x, 800 - h, x + w, H], fill=255)
        if rg.random() < .7:
            d.polygon([(x - 6, 800 - h), (x + w / 2, 760 - h), (x + w + 6, 800 - h)], fill=255)
        x += w
    d.rectangle([1230, 590, 1430, H], fill=255)                                # 天文台
    d.pieslice([1220, 490, 1440, 710], 180, 360, fill=255)
    d.polygon([(1372, 520), (1462, 430), (1486, 452), (1396, 546)], fill=255)
    return np.asarray(im).astype(np.float32)[..., None] / 255


@lru_cache(maxsize=1)
def _night():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    n = np.broadcast_to(np.array([8, 13, 30], np.float32) * (1 - yy) + np.array([26, 36, 64], np.float32) * yy, (H, W, 3)).copy()
    rg = np.random.default_rng(2)
    for _ in range(420):
        y, x = int(rg.integers(0, 700)), int(rg.integers(0, W))
        n[y:y + 2, x:x + 2] += rg.uniform(60, 190)
    u = np.clip(yy / .74, 0, 1)
    g = np.broadcast_to(np.array([70, 96, 138], np.float32) * (1 - u) + np.array([255, 186, 140], np.float32) * u, (H, W, 3))
    return n, g * (1 + .14 * noise(H, W, 500, 34, 61) * u[..., 0])[..., None], _town()


@rgb_draw
def draw_nightsky(img, t, c):
    s = state(c, dict(glow=0.0, paper=0.0, dust=0.0, cal=0.0, calp=0.0))
    n, g, m = _night()
    k = round(s["glow"] * .9, 3)

    def f():
        a = (n * (1 - k) + g * k) * (1 - m) + np.array([12 + 16 * k, 14 + 16 * k, 22 + 18 * k], np.float32) * m
        return sg.grade(np.clip(a, 0, 255).astype(np.uint8), .25)
    img.paste(Image.fromarray(still("night", k, f)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    tt = c.seg["start"] + t
    if s["dust"] > .01:
        rg = np.random.default_rng(17)
        for i in range(150):
            x, y = (rg.uniform(0, W) + tt * 12) % W, 190 + rg.uniform(0, 190) + 22 * math.sin(i + tt)
            b, e = .45 + .55 * math.sin(tt * 2.4 + i) ** 2, rg.uniform(2, 6)
            d.ellipse([x - e, y - e, x + e, y + e], fill=A((236, 246, 255), b * s["dust"]))
        for x in (300, 760, 1220, 1680):
            arrow(d, (x * .55 + 430, 830), (x, 400), (255, 206, 120), 8, .8 * s["dust"])
            arrow(d, (x, 400), (x * .8 + 180, 690), ICE, 8, .8 * (s["dust"] * 2 - 1))
        tx(d, (960, 150), "高い空の、ちりや氷の粒", 44, sg.WHITE, s["dust"])
    if s["paper"] > .01:                                                      # 新聞
        y = 1080 - 710 * s["paper"]
        d.polygon([(640, y + 30), (958, y), (958, y + 460), (620, y + 500)], fill=(226, 218, 200, 255))
        d.polygon([(962, y), (1280, y + 30), (1300, y + 500), (962, y + 460)], fill=(212, 204, 186, 255))
        for x0, x1 in ((672, 930), (990, 1252)):
            d.rectangle([x0, y + 60, x1, y + 92], fill=(60, 56, 54, 255))
            w = (x1 - x0 - 20) / 2
            for r in range(13):
                for q in range(2):
                    X = x0 + q * (w + 20)
                    d.rectangle([X, y + 116 + r * 24, X + w * (1 if r % 4 else .7), y + 124 + r * 24], fill=(104, 98, 92, 255))
    if s["cal"] > .01:
        days = [f"6/{i}" for i in range(22, 31)] + ["7/1", "7/2"]
        v = [0, .16, .14, .18, .24, .26, .30, .5, 1.0, .8, .4]
        d.rectangle([150, 350, 1770, 740], fill=(10, 14, 26, 205))
        for i, (q, h) in enumerate(zip(days, v)):
            x = 230 + i * 146
            on = min(max(s["calp"] * 12 - (8 - i), 0), 1) if i < 8 else 1
            d.rectangle([x - 44, 670 - 220 * h * on, x + 44, 670], fill=A(RED if i == 8 else (255, 206, 130)))
            tx(d, (x, 704), q, 34, RED if i == 8 else sg.WHITE)
        tx(d, (230 + 8 * 146, 420), "爆発の日", 38, RED)
        tx(d, (190, 388), "夜の空の明るさ（めやす）", 34, sg.WHITE, 1, "lm")
    end(img, c, "概念図（Vasilyev 1998 をもとに）" if s["cal"] > .01 else "概念図")


# ---- 村から見た空 ----
@lru_cache(maxsize=1)
def _vill():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array([92, 136, 178], np.float32) * (1 - yy) + np.array([226, 222, 204], np.float32) * np.minimum(yy * 1.5, 1), (H, W, 3)).copy()
    a += 12 * noise(H, W, 380, 50, 71)[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d, rg = ImageDraw.Draw(im, "RGBA"), np.random.default_rng(9)
    for y, h0, h1, k, n in ((640, 34, 60, .72, 190), (676, 60, 104, .9, 110)):
        d.rectangle([0, y, W, H], fill=(int(58 * k), int(86 * k), int(60 * k), 255))
        for i in range(n):
            conifer(d, i * (W / (n - 1)) + rg.uniform(-4, 4), y + 4, rg.uniform(h0, h1))
    g = np.asarray(im).astype(np.float32).copy()
    g[720:] = np.array([118, 116, 70], np.float32) * (1 + .2 * noise(H, W, 40, 6, 72) + .16 * noise(H, W, 7, 4, 73))[720:, :, None]
    return np.clip(g, 0, 255).astype(np.uint8)


def _house(d, broken):
    """丸太の家。"""
    x0, x1, y0 = 1180, 1760, 470
    d.polygon([(x0 - 60, y0 + 8), (1470, 270), (x1 + 60, y0 + 8)], fill=(84, 64, 50, 255))
    d.polygon([(x0 - 60, y0 + 8), (1470, 270), (1470, 300), (x0 - 10, y0 + 8)], fill=(112, 88, 68, 255))
    for i in range(10):
        y = y0 + i * 38
        d.rounded_rectangle([x0 - 14, y, x1 + 14, y + 36], 16, fill=(142, 106, 72, 255), outline=(88, 62, 42, 255), width=3)
        d.line([(x0, y + 10), (x1, y + 10)], fill=(168, 130, 90, 255), width=4)
    for x in (1260, 1580):
        d.rectangle([x, 570, x + 130, 710], fill=(44, 58, 72, 255), outline=(216, 200, 170, 255), width=10)
        if broken < .05:
            d.polygon([(x + 14, 584), (x + 70, 584), (x + 14, 650)], fill=(150, 180, 200, 120))
            d.line([(x + 65, 570), (x + 65, 710)], fill=(216, 200, 170, 255), width=8)
            d.line([(x, 640), (x + 130, 640)], fill=(216, 200, 170, 255), width=8)
            continue
        rg = np.random.default_rng(x)
        for q in ((x + 10, 580), (x + 120, 580), (x + 10, 700), (x + 120, 700)):      # 枠に残ったとがった破片
            sx, sy = (1 if q[0] < x + 65 else -1), (1 if q[1] < 640 else -1)
            d.polygon([q, (q[0] + sx * 46, q[1]), (q[0] + sx * 14, q[1] + sy * 20), (q[0], q[1] + sy * 48)], fill=(190, 216, 230, 235))
        for i in range(14):                                                  # 落ちた破片
            X, Y = x - 30 + rg.uniform(0, 190), 720 + (136 + rg.uniform(0, 40)) * min(broken, 1)
            d.polygon([(X, Y), (X + 22, Y + 5), (X + 9, Y + 14)], fill=(214, 234, 244, 240))
    d.rectangle([1440, 590, 1530, 850], fill=(96, 68, 46, 255), outline=(60, 42, 30, 255), width=5)
    d.rounded_rectangle([960, 760, 1080, 890], 18, fill=(150, 108, 66, 255), outline=(84, 58, 38, 255), width=4)      # おけ
    for y in (786, 856):
        d.line([(958, y), (1082, y)], fill=(70, 74, 80, 255), width=9)


@rgb_draw
def draw_split(img, t, c):
    s = state(c, dict(split=0.0, fire=0.0, hot=0.0, gust=0.0, glass=0.0, zoom=0.0))
    tt, f = c.seg["start"] + t, s["fire"]
    img.paste(Image.fromarray(_vill()), (0, 0))
    glow(img, 600, 660, 1500, (255, 120, 40), .85 * f)
    glow(img, 600, 600, 760, (255, 206, 120), .9 * f)
    d = ImageDraw.Draw(img, "RGBA")
    if s["split"] > .01:
        L = [(600 + 34 * math.sin(y / 47) + 16 * math.sin(y / 19), y) for y in range(-10, int(596 * s["split"]), 14)]
        if len(L) > 2:
            w = 10 + 46 * f
            for k, col in ((2.6, (255, 190, 100, 90)), (1.5, (255, 226, 160, 170)), (.8, (255, 254, 240, 255))):
                d.polygon([(x - w * k * (.4 + y / 900), y) for x, y in L] + [(x + w * k * (.4 + y / 900), y) for x, y in L[::-1]], fill=col)
    if f > .01:                                                              # 炎の手前の森は黒く
        a, v = np.asarray(img).astype(np.float32).copy(), _vill()
        dark = v[560:].sum(-1) < 350
        a[560:][dark] = a[560:][dark] * (1 - .6 * f)
        img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    _house(d, s["glass"])
    if s["hot"] > .01:
        for i in range(16):
            d.line([(60 + i * 120 + 15 * math.sin(y / 34 + tt * 5 + i), y) for y in range(300, 900, 16)], fill=(255, 190, 120, int(95 * s["hot"])), width=9, joint="curve")
        d.rectangle([0, 0, W, H], fill=(255, 110, 40, int(50 * s["hot"])))
    if s["gust"] > .01:
        rg = np.random.default_rng(6)
        for i in range(60):
            q, an = (rg.random() + tt * 1.6) % 1, rg.uniform(-.35, 1.2)
            r0 = 120 + 1500 * q
            x, y = 600 + r0 * math.cos(an), 620 + r0 * math.sin(an) * .55
            d.line([(x, y), (x + 110 * math.cos(an), y + 60 * math.sin(an))], fill=(240, 226, 200, int(170 * s["gust"] * math.sin(math.pi * q))), width=6)
    z = 1 + .16 * s["zoom"] + .004 * min(c.t, 10)
    sh = 9 * s["gust"] * (1 if s["glass"] < .01 else .2)
    a = cv2.warpAffine(np.asarray(img), np.array([[z, 0, W * .55 * (1 - z) + sh * math.sin(tt * 47)], [0, z, H * .6 * (1 - z) + sh * math.sin(tt * 39)]], np.float32), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    img.paste(Image.fromarray(sg.grade(a, .25)), (0, 0))
    end(img, c, "概念図（1930年の手紙をもとに）")


def draw_hypo(img, t, c):
    kit.draw_hypo(img, t, c)
    c.seg["_credit"] = "概念図"
