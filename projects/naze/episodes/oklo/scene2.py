"""オクロの回の絵の残り: photo・split(ウランが割れる/ビリヤード)・nd(ネオジム 7 種類)・cycle(水と火のくり返し)・age(年代と濃さ)・flow(ウランが集まる断面)・theft(2 色の粒の石)。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

from naze import stage as sg
from naze.config import H, W
from naze.kit import ease, state
from scene import A, BLUE, D, GRAY, GRN, ORG, RED, WHITE, YEL, arrow, backdrop, cl, end, glow, jungle, lerp, noise, put, rgb_draw, shade, tx

FIRE, UG = (255, 206, 50), (118, 128, 146)


# ---- 写真 ----
PCR = dict(cp1="絵: Melvin A. Miller / アルゴンヌ国立研究所 1946年", cp1c="写真: 米エネルギー省 1942年")


@lru_cache(maxsize=None)
def _photo(n):
    return cv2.cvtColor(cv2.imdecode(np.fromfile(D / "assets" / (n + ".jpg"), np.uint8), 1), cv2.COLOR_BGR2RGB)


@rgb_draw
def draw_photo(img, t, c):
    s = state(c, dict(src="cp1", x=.5, y=.5, z=1.0))
    a = _photo(s["src"])
    h, w = a.shape[:2]
    z = max(W / w, H / h) * s["z"] * (1 + .007 * min(c.t, 14))
    px, py = cl(s["x"], W / 2 / z / w, 1 - W / 2 / z / w) * w, cl(s["y"], H / 2 / z / h, 1 - H / 2 / z / h) * h
    o = cv2.warpAffine(a, np.array([[z, 0, W / 2 - z * px], [0, z, H / 2 - z * py]], np.float32), (W, H), flags=cv2.INTER_LINEAR)
    o = o.astype(np.float32) * np.array([1.0, .95, .86], np.float32)
    o[:120] *= np.linspace(.12, 1, 120, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(sg.grade(np.clip(o, 0, 255).astype(np.uint8), .2)), (0, 0))
    end(img, c, PCR[s["src"]])


# ---- ウランが割れる ----
def nucleus(img, x, y, r, col, a=1.0, seed=1, T=0.0, n=34):
    """小さな粒のかたまりの核。"""
    rng = np.random.default_rng(seed)
    q = []
    for i in range(n):
        v, w = i * 2.39996, math.sqrt((i + .5) / n)
        q.append((x + r * .82 * w * math.cos(v + T * .12), y + r * .82 * w * math.sin(v + T * .12), 1 - w + rng.uniform(-.2, .2), i % 5))
    for px, py, _, k in sorted(q, key=lambda v: v[2]):
        f = (1.0, .8, .92, .72, 1.08)[k]
        put(img, px, py, max(4, r * .27), [min(255, v * f) for v in col], a)


def water_mol(img, x, y, k, a=1.0):
    put(img, x - 38 * k, y + 34 * k, 24 * k, (226, 236, 246), a)
    put(img, x + 38 * k, y + 34 * k, 24 * k, (226, 236, 246), a)
    put(img, x, y, 40 * k, (226, 78, 70), a)


CHAIN = [[(400, 540)], [(820, 380), (840, 720)], [(1240, 270), (1280, 480), (1230, 690), (1300, 850)], [(1620, 220), (1690, 370), (1600, 520), (1720, 640), (1610, 790), (1730, 880)]]


@rgb_draw
def draw_split(img, t, c):
    s = state(c, dict(hit=0., part=0., many=0., fly=0., chain=0., burn=0., fast=0., caught=0., brake=0., ball=0., water=0.))
    T = c.seg["start"] + t
    if s["ball"] > 0:
        return _billiard(img, t, c, s, T)
    img.paste(backdrop((26, 30, 52), 5), (0, 0))
    if s["chain"] > 0:
        g = s["chain"] * 4
        for k, row in enumerate(CHAIN):
            for j, (x, y) in enumerate(row):
                a = cl(g - k)
                b = s["burn"] * cl(1.5 - .2 * ((k * 3 + j) % 4))
                if 0 < a < 1 and k:
                    p = CHAIN[k - 1][min(j // 2, len(CHAIN[k - 1]) - 1)]
                    q = lerp(p, (x, y), a)
                    d = ImageDraw.Draw(img, "RGBA")
                    d.line([lerp(p, (x, y), max(0, a - .3)), q], fill=A(WHITE, .5), width=6)
                    put(img, *q, 15, WHITE)
                lit = cl((g - k - .85) * 3)
                if lit > 0:
                    glow(img, x, y, 210, (255, 140, 40), lit * (.75 + .25 * math.sin(T * 5 + k + j)) * (1 - .55 * b))
                o = 46 * lit
                col = [FIRE[i] * (1 - b) + (84, 88, 98)[i] * b for i in range(3)]
                if lit < .1:
                    nucleus(img, x, y, 62, FIRE, 1, k * 7 + j, T, 24)
                else:
                    nucleus(img, x - o, y - o * .5, 44, col, 1, k * 7 + j, T, 14)
                    nucleus(img, x + o, y + o * .5, 38, col, 1, k * 7 + j + 3, T, 12)
        return end(img, c)
    if s["fast"] > 0:
        u = (T * .9) % 1
        bx = 1420
        nucleus(img, bx, 540, 120, UG, 1, 3, T)
        glow(img, bx, 540, 260, BLUE, .5 * s["caught"])
        for i in range(3):
            if s["brake"] > .5:
                v = (T * .35 + i * .33) % 1
                x, y = 180 + 1560 * v, 330 + i * 200
            elif s["caught"] > .01:
                v = min(1, u + i * .1)
                x, y = 160 + (bx - 220) * v, 400 + i * 140 + (140 - i * 140) * v * s["caught"]
            else:
                v = (u + i * .31) % 1
                x, y = 100 + 1800 * v, 340 + i * 60
            d = ImageDraw.Draw(img, "RGBA")
            L = 260 * (1 - .75 * s["brake"])
            for j in range(8):
                d.line([(x - L * (j + 1) / 8, y), (x - L * j / 8, y)], fill=A(WHITE, .55 * (1 - j / 8)), width=10 - j)
            put(img, x, y, 20, WHITE)
        if s["brake"] > .01:
            for i in range(16):
                x, y = 330 + (i * 173) % 900, 300 + (i * 211) % 560
                water_mol(img, x + 8 * math.sin(T + i), y, .8, s["brake"] * .95)
        d = ImageDraw.Draw(img, "RGBA")
        tx(d, (bx, 720), "燃えにくいウラン", 42, WHITE)
        tx(d, (330, 250), "中性子", 42, WHITE)
        return end(img, c)
    x, y, h = 960, 540, s["hit"]
    if h < .5:
        u = ease(cl(h * 2))
        put(img, 160 + (x - 330) * u + 30 * math.sin(T * 2) * (1 - u), y, 24, WHITE)
        glow(img, x, y, 330, (255, 190, 50), .4 + .1 * math.sin(T * 3))
        nucleus(img, x, y, 165, FIRE, 1, 2, T, 60)
        return end(img, c)
    u = cl((h - .5) * 2)
    o = 70 * u + 190 * ease(s["part"]) + 60 * s["many"]
    glow(img, x, y, 460, (255, 150, 40), .9 * u * (1 - .55 * s["part"]) * (.85 + .15 * math.sin(T * 6)))
    c1, c2 = [FIRE[i] * (1 - s["part"]) + (150, 220, 236)[i] * s["part"] for i in range(3)], [FIRE[i] * (1 - s["part"]) + (236, 150, 214)[i] * s["part"] for i in range(3)]
    nucleus(img, x - o, y - 20, 125 + 4 * math.sin(T * 3), c1, 1, 4, T, 40)
    nucleus(img, x + o, y + 24, 108 + 4 * math.sin(T * 3 + 1), c2, 1, 6, T, 32)
    if s["fly"] > .01:
        for i, q in enumerate((-1.1, .55, 2.5)):
            r = 170 + 420 * ease(s["fly"]) + 12 * math.sin(T * 2 + i)
            px, py = x + r * math.cos(q) * 1.3, y + r * math.sin(q) * .62
            d = ImageDraw.Draw(img, "RGBA")
            d.line([lerp((x, y), (px, py), .72), (px, py)], fill=A(WHITE, .45 * s["fly"]), width=8)
            put(img, px, py, 24, WHITE, s["fly"])
    end(img, c)


@lru_cache(maxsize=None)
def _table():
    n = noise(H, W, 2, 2, 31) * .05 + noise(H, W, 200, 160, 32) * .1
    return Image.fromarray(sg.grade(np.clip(np.array((24, 104, 78), np.float32) * (1 + n[..., None]), 0, 255).astype(np.uint8), .4))


def _billiard(img, t, c, s, T):
    img.paste(_table(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([0, 900, W, H], fill=(92, 56, 34))
    d.rectangle([0, 890, W, 906], fill=(40, 70, 56))
    b = s["ball"]
    R, y = 92, 560
    hitx = 980
    x1 = 200 + (hitx - 2 * R - 200) * cl(b / .6)
    x2 = hitx + 560 * ease(cl((b - .6) / .4))
    for x in (x1, x2):
        d.ellipse([x - R * .9, y + R * .5, x + R * 1.3, y + R * 1.15], fill=(8, 40, 30, 130))
    put(img, x1, y, R, (238, 236, 226))
    put(img, x2, y, R, (222, 76, 58))
    d = ImageDraw.Draw(img, "RGBA")
    if b >= .99 and s["water"] < .01:
        tx(d, (x1, y - 150), "止まる", 60, YEL)
    if s["water"] > .01:
        a = s["water"]
        tx(d, (x1, y - 150), "中性子", 56, WHITE, a)
        tx(d, (x2, y - 150), "水素", 56, WHITE, a)
        water_mol(img, x2 - 10, 300, 1.5 + .03 * math.sin(T * 3), a)
        d = ImageDraw.Draw(img, "RGBA")
        tx(d, (x2 + 120, 310), "水", 56, WHITE, a, "lm")
    end(img, c)


# ---- ネオジム ----
MASS = (142, 143, 144, 145, 146, 148, 150)
NAT = (27.2, 12.2, 23.8, 8.3, 17.2, 5.7, 5.6)
FIS = (0.0, 28.8, 26.6, 19.0, 14.5, 8.1, 3.1)
OKO = (1.4, 22.1, 32.0, 17.5, 15.6, 8.0, 3.4)


@rgb_draw
def draw_nd(img, t, c):
    s = state(c, dict(show=0., ear=0., first=0., fis=0., side=0., mix=0., fix=0., over=0., chip=0., gas=0.))
    T = c.seg["start"] + t
    if s["chip"] > 0:
        return _chip(img, t, c, s, T)
    img.paste(backdrop((34, 34, 54), 11), (0, 0))
    if s["show"] < .01:                                                   # 金属のかたまりとイヤホン
        k = 1 - .25 * s["ear"]
        x, y = 960 - 330 * s["ear"], 570
        glow(img, x, y, 420, (150, 190, 230), .35)
        d = ImageDraw.Draw(img, "RGBA")
        R = [(-190, 40), (-150, -90), (-40, -150), (90, -130), (190, -30), (160, 110), (20, 150), (-120, 130)]
        P = [(x + a * k, y + b * k + 5 * math.sin(T * 1.5)) for a, b in R]
        M = (x - 10, y - 20 + 5 * math.sin(T * 1.5))
        for i in range(8):
            g = (206, 226, 190, 150, 112, 96, 126, 170)[i]
            d.polygon([P[i], P[(i + 1) % 8], M], fill=(g, int(g * .98), int(g * .92), 255))
        if s["ear"] > .01:
            a, ex = s["ear"], 1290
            d.line([(ex - 60 + 46 * math.sin(v * .5), 660 + v * 16) for v in range(11)], fill=A((226, 230, 236), a), width=13, joint="curve")
            d.ellipse([ex - 130, 430, ex + 100, 660], fill=A((232, 236, 242), a), outline=A((150, 158, 170), a), width=6)
            d.ellipse([ex + 40, 470, ex + 170, 620], fill=A((72, 78, 90), a))
            d.rounded_rectangle([ex - 60, 505, ex + 10, 585], 12, fill=A((196, 202, 208), a), outline=A(YEL, a), width=6)
            tx(d, (ex - 24, 390), "中の磁石", 44, YEL, a)
        return end(img, c)
    d = ImageDraw.Draw(img, "RGBA")
    base, kx, ky = 770, 196, 12.4
    X = lambda i: 372 + i * kx
    u = max(s["fis"], 0)
    for i in range(7):
        a = ease(cl(s["show"] * 2.2 - i * .18))
        v = NAT[i] * (1 - s["mix"]) + OKO[i] * s["mix"]
        v = v * (1 - s["fix"]) + FIS[i] * s["fix"]
        v = v * (1 - u) + FIS[i] * u
        h = v * ky * a * (1 + .006 * math.sin(T * 2 + i))
        w = 58
        col = YEL if i == 0 and s["first"] > .3 else ((236, 120, 80) if u > .5 else (ORG if s["mix"] > .5 else (120, 170, 220)))
        x = X(i)
        if h > 2:
            d.rectangle([x - w, base - h, x + w, base], fill=A(col))
            d.rectangle([x - w, base - h, x - w + 16, base], fill=(255, 255, 255, 60))
            d.rectangle([x + w - 20, base - h, x + w, base], fill=(0, 0, 0, 50))
        if i == 0 and (u > .5 or s["fix"] > .5):
            d.rectangle([x - w, base - 150, x + w, base], outline=A(RED), width=5)
            tx(d, (x, base - 76), "なし", 48, RED)
        if s["side"] > .01:
            hh = NAT[i] * ky
            for q in range(0, int(hh), 22):
                for e in (-w - 8, w + 8):
                    d.line([(x + e, base - q), (x + e, base - min(q + 12, hh))], fill=A((150, 200, 250), s["side"]), width=6)
            d.line([(x - w - 8, base - hh), (x + w + 8, base - hh)], fill=A((150, 200, 250), s["side"]), width=6)
        if s["over"] > .01 and i:
            hh = FIS[i] * ky
            d.rectangle([x - w - 12, base - hh - 12, x + w + 12, base + 3], outline=A(GRN, s["over"]), width=8)
        tx(d, (x, base + 40), str(MASS[i]), 38, (200, 208, 218), a)
    d.line([(260, base), (1660, base)], fill=(200, 208, 218, 255), width=5)
    tx(d, (246, base + 40), "軽い", 34, (200, 208, 218), 1, "lm")
    tx(d, (1676, base + 40), "重い", 34, (200, 208, 218), 1, "lm")
    lab = "ウランが割れてできるネオジム" if u > .5 else ("オクロの石（差し引いたあと）" if s["fix"] > .5 else ("オクロの石" if s["mix"] > .5 else "ふつうの石"))
    tx(d, (1660, 400 if u > .5 or s["mix"] > .5 else 420), lab, 46, WHITE, 1, "rm")
    if s["side"] > .5:
        tx(d, (1660, 460), "点線: ふつうの石", 36, (150, 200, 250), s["side"], "rm")
    if s["over"] > .5:
        tx(d, (1660, 460), "緑の枠: 原子炉でできるもの", 36, GRN, s["over"], "rm")
    end(img, c, "比べの図: Cowan 1976 をもとに作成")


def _chip(img, t, c, s, T):
    """厚さ 1mm・幅 4mm の石のかけら。"""
    img.paste(backdrop((40, 40, 46), 15), (0, 0))
    x, y, k = 860, 480, .7 + .3 * s["chip"]
    d = ImageDraw.Draw(img, "RGBA")
    F = [(-360, -50), (-250, -120), (40, -140), (300, -96), (364, -14), (240, 70), (-60, 96), (-300, 50)]
    P = [(x + a * k, y + b * k) for a, b in F]
    Q = [(a, b + 170 * k) for a, b in P]
    d.polygon([P[0], P[7], P[6], P[5], P[4], Q[4], Q[5], Q[6], Q[7], Q[0]], fill=(58, 48, 44, 255))
    d.polygon(P, fill=(106, 90, 78, 255))
    rng = np.random.default_rng(3)
    for i in range(46):
        v, q = rng.uniform(0, 6.28), rng.uniform(0, .9) ** .5
        px, py, r = x + 300 * k * q * math.cos(v), y - 20 + 78 * k * q * math.sin(v), rng.uniform(5, 15) * k
        d.ellipse([px - r * 1.5, py - r * .7, px + r * 1.5, py + r * .7], fill=((34, 30, 30), (172, 150, 96), (150, 140, 128))[i % 3] + (230,))
    arrow(d, (x, y + 320 * k), (x - 360 * k, y + 320 * k), YEL, 7)
    arrow(d, (x, y + 320 * k), (x + 360 * k, y + 320 * k), YEL, 7)
    tx(d, (x, y + 320 * k - 42), "幅 4ミリ", 46, YEL)
    arrow(d, (x + 440 * k, y + 70 * k), (x + 440 * k, y - 14 * k), YEL, 7)
    arrow(d, (x + 440 * k, y + 70 * k), (x + 440 * k, y + 156 * k), YEL, 7)
    tx(d, (x + 470 * k, y + 70 * k), "厚さ 1ミリ", 46, YEL, 1, "lm")
    if s["gas"] > .01:
        for i in range(26):
            u = (T * .22 + i * .618) % 1
            put(img, x - 220 + (i * 97) % 440 + 22 * math.sin(T + i), y - 60 - 300 * u * s["gas"], 9, (160, 236, 255), s["gas"] * math.sin(u * math.pi))
    end(img, c)


# ---- 岩のすきまの水と火 ----
@lru_cache(maxsize=None)
def _rock():
    """岩の粒(id)と、すきまの形。"""
    rng = np.random.default_rng(7)
    h, w = H // 2, W // 2
    pts = np.array([(rng.uniform(0, w), rng.uniform(0, h)) for _ in range(190)], np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    xx += cv2.resize(noise(H, W, 40, 40, 41), (w, h)) * 14
    yy += cv2.resize(noise(H, W, 40, 40, 42), (w, h)) * 14
    f1, f2, ident = np.full((h, w), 1e9, np.float32), np.full((h, w), 1e9, np.float32), np.zeros((h, w), np.int32)
    for i, (x, y) in enumerate(pts):
        q = np.sqrt((xx - x) ** 2 + (yy - y) ** 2)
        m = q < f1
        f2 = np.where(m, f1, np.minimum(f2, q))
        ident[m] = i
        f1 = np.where(m, q, f1)
    gap = cv2.resize(np.clip((9.5 - (f2 - f1)) / 4, 0, 1), (W, H))
    tone = rng.uniform(.78, 1.16, 190)[ident].astype(np.float32)
    hue = np.where(rng.random(190)[ident][..., None] < .24, np.array([66, 56, 46], np.float32), np.array([150, 122, 92], np.float32))
    rk = cv2.resize(hue * tone[..., None] * (1 - .35 * np.clip(f1 / 60, 0, 1))[..., None], (W, H)) * (1 + noise(H, W, 2, 2, 43) * .12)[..., None]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    hot = np.clip(1 - np.sqrt(((xx - 960) / 900) ** 2 + ((yy - 560) / 470) ** 2), 0, 1) ** .8
    vig = np.asarray(Image.fromarray(sg.grade(np.full((H, W, 3), 128, np.uint8), .4))).astype(np.float32) / 128
    return rk.astype(np.float32), gap[..., None].astype(np.float32), hot[..., None].astype(np.float32), vig


@rgb_draw
def draw_cycle(img, t, c):
    s = state(c, dict(water=0., heat=0., steam=0., clock=0., on30=0., off150=0., geyser=-1., spa=0., toast=0., blink=0.))
    T = c.seg["start"] + t
    if s["geyser"] >= 0:
        return _geyser(img, t, c, s, T)
    heat, wat = s["heat"], s["water"]
    if s["blink"] > .01:                                                  # ついたり消えたり(時間は縮めてある)
        u = (T * .55) % 1
        b = cl(math.sin(u * math.pi * 2) * 3)
        heat, wat = heat * (1 - s["blink"]) + b * s["blink"], 1 - .75 * cl(math.sin((u - .16) * math.pi * 2) * 2) * s["blink"]
    rk, gap, hot, vig = _rock()
    fl = .9 + .1 * math.sin(T * 4)
    q = hot * heat * fl
    a = rk * (1 - .25 * q) + np.array([255, 96, 20], np.float32) * q * .75 + np.array([60, 60, 20], np.float32) * np.clip(q * 2 - 1, 0, 1)
    g = np.array([22, 18, 18], np.float32) * (1 - wat) + np.array([54, 150, 220], np.float32) * wat
    k = gap * .94
    a = a * (1 - k) + (g + np.array([150, 60, 10], np.float32) * q * .8) * k
    img.paste(Image.fromarray(np.clip(a * vig, 0, 255).astype(np.uint8)), (0, 0))
    st = max(s["steam"] * cl(1.6 - wat), s["blink"] * heat * .6)
    if st > .02:
        for i in range(44):
            u = (T * .33 + i * .618) % 1
            x = 420 + (i * 271) % 1080 + 30 * math.sin(T * 1.4 + i)
            glow(img, x, 860 - 760 * u, 50 + 60 * u, (226, 236, 244), st * .2 * math.sin(u * math.pi))
    if s["clock"] > .01:
        _clock(img, s, T)
    d = ImageDraw.Draw(img, "RGBA")
    if s["toast"] > .01:
        for i in range(36):
            a = cl(s["toast"] * 2.4 - i * .04)
            x, y = 330 + (i % 12) * 115, 400 + (i // 12) * 150
            d.rounded_rectangle([x - 22, y - 62, x + 22, y - 8], 10, fill=A((214, 158, 92), a))
            d.rounded_rectangle([x - 44, y - 38, x + 44, y + 34], 14, fill=A((222, 228, 234), a), outline=A((90, 98, 110), a), width=4)
            d.rectangle([x - 28, y - 34, x + 28, y - 28], fill=A((255, 120, 40), a))
            d.ellipse([x + 20, y + 8, x + 34, y + 22], fill=A((70, 78, 90), a))
    end(img, c, "概念図" if s["clock"] < .01 else "Meshik ほか 2004 の計算をもとにした概念図")


def _clock(img, s, T):
    x, y, R = 960, 510, 265
    d, a = ImageDraw.Draw(img, "RGBA"), s["clock"]
    d.ellipse([x - R - 30, y - R - 30, x + R + 30, y + R + 30], fill=A((14, 20, 30), .9 * a), outline=A((214, 222, 230), a), width=8)
    if s["on30"] > .01:                                                   # 1 周 = 3 時間
        d.pieslice([x - R, y - R, x + R, y + R], -90, -90 + 60 * s["on30"], fill=A(ORG))
    if s["off150"] > .01:
        d.pieslice([x - R, y - R, x + R, y + R], -30, -30 + 300 * s["off150"], fill=A((62, 112, 160)))
    for i in range(6):
        v = math.radians(i * 60 - 90)
        d.line([(x + (R - 34) * math.cos(v), y + (R - 34) * math.sin(v)), (x + R * math.cos(v), y + R * math.sin(v))], fill=A(WHITE, a), width=7)
    v = math.radians((T * 40) % 360 - 90)
    d.line([(x, y), (x + (R - 50) * math.cos(v), y + (R - 50) * math.sin(v))], fill=A(WHITE, a), width=9)
    d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=A(WHITE, a))
    tx(d, (x + 330, y - 220), "30分 動く", 64, ORG, s["on30"], "lm")
    tx(d, (x - 330, y + 160), "2時間半 休む", 64, (130, 196, 250), s["off150"], "rm")


@lru_cache(maxsize=None)
def _spa():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    n = noise(H, W, 260, 50, 51)
    a = np.array([112, 160, 206], np.float32) * (1 - yy)[..., None] + np.array([236, 232, 214], np.float32) * yy[..., None]
    a = np.broadcast_to(a, (H, W, 3)) * (1 + .06 * n[..., None])
    xs = np.arange(W)
    for k, (b, amp, col) in enumerate(((560, 60, (92, 122, 136)), (620, 40, (70, 102, 84)), (700, 16, (176, 160, 134)))):
        h = b + noise(1080, 1920, 170 - 40 * k, 10, 60 + k)[300] * amp
        m = np.arange(H)[:, None] > h[None, xs]
        tex = np.array(col, np.float32) * (1 + .12 * noise(H, W, 12, 5, 70 + k))[..., None]
        a = np.where(m[..., None], tex, a)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([640, 760, 1280, 900], fill=(206, 190, 160))
    d.ellipse([690, 776, 1230, 884], fill=(84, 168, 186))
    d.ellipse([870, 806, 1050, 852], fill=(40, 110, 136))
    return Image.fromarray(sg.grade(np.asarray(im), .3))


def _geyser(img, t, c, s, T):
    img.paste(_spa(), (0, 0))
    shade(img)
    g = s["geyser"]
    top = 560 * g * (.9 + .1 * math.sin(T * 3)) * (0 if s["spa"] else 1)
    if top > 4:
        d = ImageDraw.Draw(img, "RGBA")
        rng = np.random.default_rng(int(T * 12))
        for _ in range(230):
            u = rng.uniform(0, 1)
            w = 18 + 92 * u ** 1.6
            x, y, r = 960 + rng.normal(0, w * .5), 830 - top * u + rng.uniform(-12, 12), rng.uniform(5, 18) * (1 - .3 * u)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(240, 248, 252, 150))
    for i in range(48):
        u = (T * .2 + i * .382) % 1
        x = (760 + (i * 173) % 400 if s["spa"] else 960 + ((i * 149) % 260 - 130) * (1 + u)) + 40 * math.sin(T * .6 + i) + 60 * u
        glow(img, x, 820 - (top * .8 if not s["spa"] else 0) - 300 * u, 70 + 90 * u, (248, 250, 252), .1 * math.sin(u * math.pi) * (1 if s["spa"] else g))
    end(img, c)


# ---- 年代と濃さ ----
def frac(t):
    """t 億年前の、ウラン 1,000 個のうちの燃えるウランの数(半減期 7.04 億年と 44.7 億年)。"""
    r = .0072 / .9928 * 2 ** (t / 7.04 - t / 44.7)
    return 1000 * r / (1 + r)


@rgb_draw
def draw_age(img, t, c):
    s = state(c, dict(t=0., curve=0., human=0., dino=0., year=-1., half=0., half2=0., early=0., late=0., fit=0., paper=-1., name=0., dust=0.))
    T = c.seg["start"] + t
    if s["year"] >= 0:
        return _calendar(img, t, c, s, T)
    if s["paper"] >= 0:
        return _paper(img, t, c, s, T)
    img.paste(backdrop((22, 32, 50), 17), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["curve"] < .01:                                                  # 年代の線だけ
        x0, x1, y = 190, 1730, 620
        X = lambda v: x1 - v / 46 * (x1 - x0)
        d.rounded_rectangle([x0, y - 16, x1, y + 16], 16, fill=(84, 98, 120, 255))
        d.rounded_rectangle([X(s["t"]), y - 16, x1, y + 16], 16, fill=A(YEL))
        for v, n in ((46, "地球の誕生"), (30, "30億年前"), (20, "20億年前"), (10, "10億年前"), (0, "いま")):
            d.line([(X(v), y + 16), (X(v), y + 44)], fill=A(WHITE), width=5)
            tx(d, (X(v), y + 80), n, 36, (206, 214, 224))
        glow(img, X(s["t"]), y, 130, (255, 150, 50), .7 + .1 * math.sin(T * 3))
        put(img, X(s["t"]), y, 26, (255, 200, 60))
        d = ImageDraw.Draw(img, "RGBA")
        for k, v, n, yy in (("human", .003, "人間", 400), ("dino", 2.3, "恐竜", 490)):
            if s[k] > .01:
                d.line([(X(v), y - 16), (X(v), yy + 34)], fill=A(BLUE, s[k]), width=5)
                tx(d, (X(v) + (10 if k == "human" else -6), yy), n + ("" if k == "human" else " 約2億3千万年前〜"), 42, WHITE, s[k], "rm")
        return end(img, c)
    x0, x1, y0, yk = 270, 1700, 800, 5.7
    X, Y = (lambda v: x1 - v / 33 * (x1 - x0)), (lambda f: y0 - f * yk * .9)
    for a, b, k, col, n in ((24, 33, "early", (84, 130, 190), "酸素が足りない"), (0, 17, "late", (150, 96, 84), "ウランがうすい")):
        if s[k] > .01:
            d.rectangle([X(b), 300, X(a), y0], fill=A(col, .42 * s[k]))
            tx(d, ((X(a) + X(b)) / 2, 700 if a else 350), n, 44, WHITE, s[k])
    if s["fit"] > .01:
        d.rectangle([X(22), 300, X(18.5), y0], fill=A(ORG, .45 * s["fit"]), outline=A(YEL, s["fit"]), width=6)
        tx(d, (X(20.2), 255), "ここだけ", 54, YEL, s["fit"])
    for f in (0, 20, 40, 60, 80):
        d.line([(x0, Y(f)), (x1, Y(f))], fill=(120, 134, 154, 90), width=2)
        tx(d, (x0 - 18, Y(f)), str(f), 34, (190, 200, 214), 1, "rm")
    for v in (0, 10, 20, 30):
        tx(d, (X(v), y0 + 38), "いま" if v == 0 else f"{v}億年前", 36, (206, 214, 224))
    vs = np.linspace(0, 32 * s["curve"], 70)
    d.line([(X(v), Y(frac(v))) for v in vs], fill=A(YEL), width=10, joint="curve")
    v = s["t"]
    if s["early"] < .01:
        d.line([(X(v), Y(frac(v))), (X(v), y0)], fill=A(WHITE, .6), width=4)
    glow(img, X(v), Y(frac(v)), 90, (255, 170, 50), .6 + .15 * math.sin(T * 4))
    put(img, X(v), Y(frac(v)), 20, WHITE)
    d = ImageDraw.Draw(img, "RGBA")
    if s["early"] < .01 and s["late"] < .01 and s["half"] < .01:
        tx(d, (X(v) + (-34 if v < 28 else 34), Y(frac(v)) - 46), f"{frac(v):.0f}個", 64, WHITE, 1, "rm" if v < 28 else "lm")
    if s["half"] > .01:
        for i, (n, hl, k, col) in enumerate((("燃えるウラン", 7.04, "half", YEL), ("燃えにくいウラン", 44.7, "half2", (170, 182, 200)))):
            x, y, a = 560, 350 + i * 130, s[k]
            d.rounded_rectangle([x - 60, y - 50, x + 790, y + 56], 18, fill=A((14, 20, 30), .92 * a))
            tx(d, (x - 30, y - 18), f"{n}: 約{7 if i == 0 else 45}億年で半分", 40, col, a, "lm")
            d.rectangle([x - 30, y + 20, x + 760, y + 38], fill=A((70, 80, 96), a))
            d.rectangle([x - 30, y + 20, x - 30 + 790 * 2 ** (-((T * 6) % 45) / hl), y + 38], fill=A(col, a))
    tx(d, (x0 - 60, 262), "1,000個のうち", 34, (190, 200, 214), 1 - s["half"], "lm")
    end(img, c, "計算した図: 半減期から")


def _calendar(img, t, c, s, T):
    img.paste(backdrop((34, 30, 44), 19), (0, 0))
    d, u = ImageDraw.Draw(img, "RGBA"), s["year"]
    days = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
    n = u * 365
    for i in range(12):
        x, y = 260 + (i % 6) * 238, 285 + (i // 6) * 282
        on = sum(days[:i]) <= n
        d.rounded_rectangle([x, y, x + 212, y + 262], 18, fill=(240, 236, 224, 255) if on else (86, 88, 100, 255))
        d.rounded_rectangle([x, y, x + 212, y + 62], 18, fill=(206, 84, 66, 255) if on else (70, 72, 84, 255))
        tx(d, (x + 106, y + 31), f"{i + 1}月", 40, WHITE)
        for q in range(days[i]):
            px, py = x + 24 + (q % 7) * 27, y + 90 + (q // 7) * 34
            k = sum(days[:i]) + q
            col = (255, 120, 30) if k == 203 and n >= 203 else ((226, 60, 60) if k == 364 and n >= 364 else ((150, 142, 126) if k <= n else (112, 114, 126)))
            r = 13 if col[0] > 220 else 8
            d.ellipse([px - r, py - r, px + r, py + r], fill=col)
    if n > 203:
        tx(d, (270, 225), "● オクロの原子炉", 48, ORG, cl((n - 203) / 8), "lm")
    if n > 362:
        tx(d, (1660, 225), "● 人間", 46, (255, 130, 120), cl((n - 362) / 3), "rm")
    end(img, c, "計算した図: 地球の歴史 約45億年を1年に")


def _paper(img, t, c, s, T):
    """1956 年の論文(字は読めない線で描く)。"""
    img.paste(backdrop((58, 46, 38), 23), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    k = ease(cl(s["paper"]))
    for j, (x, n, sub, a) in enumerate(((960 - 210 * cl(s["paper"] - 1), "1956", "黒田和夫", k), (1360, "1953", "ウェザリルとイングラム", cl(s["paper"] - 1)))):
        if a < .02:
            continue
        y = 200 + 60 * (1 - a) + 4 * math.sin(T * 1.2 + j)
        d.rectangle([x - 232, y + 14, x + 248, y + 634], fill=(0, 0, 0, int(90 * a)))
        d.rectangle([x - 240, y, x + 240, y + 620], fill=A((238, 232, 214), a))
        d.rectangle([x - 240, y, x + 240, y + 620], outline=A((170, 156, 130), a), width=3)
        tx(d, (x, y + 66), n, 72, (236, 120, 60), a)
        tx(d, (x, y + 134), sub, 38, WHITE, a if s["name"] > .5 or j or s["paper"] > 1 or s["dust"] else 0)
        for i in range(19):
            for q in (0, 1):
                xx = x - 206 + q * 214
                d.line([(xx, y + 178 + i * 23), (xx + (190 if (i * 7 + q) % 5 else 120), y + 178 + i * 23)], fill=A((120, 110, 94), a * .8), width=6)
    if s["dust"] > .01:
        img.paste(Image.blend(img, Image.new("RGB", img.size, (92, 88, 84)), .45 * s["dust"]), (0, 0))
        rng = np.random.default_rng(3)
        d = ImageDraw.Draw(img, "RGBA")
        for i in range(260):
            x, y, r = rng.uniform(690, 1230), rng.uniform(190, 830), rng.uniform(2, 6)
            d.ellipse([x - r + 8 * math.sin(T * .5 + i), y - r, x + r + 8 * math.sin(T * .5 + i), y + r], fill=(206, 200, 190, int(170 * s["dust"])))
    end(img, c)


# ---- ウランが集まる断面 ----
def hill(x):
    """地面の高さ(画面の y)。左が花こう岩の山、右が低い平野。"""
    return 360 + 190 / (1 + math.exp(-(x - 640) / 90)) + 10 * math.sin(x / 70)


@lru_cache(maxsize=None)
def _land():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    hx = np.array([hill(x) for x in range(W)], np.float32)[None, :]
    g = 1 + noise(H, W, 6, 5, 81) * .14 + noise(H, W, 60, 40, 82) * .12
    a = np.array([130, 112, 108], np.float32) * g[..., None]                                   # 花こう岩
    sp = noise(H, W, 3, 3, 83)
    a = np.where((sp > .42)[..., None], a * 1.35, np.where((sp < -.45)[..., None], a * .6, a))
    sed = xx > 620 + (yy - 520) * .55 + noise(H, W, 60, 60, 84) * 20                            # 平野の地層
    lay = np.where((yy < 640)[..., None], np.array([150, 112, 76], np.float32), np.where((yy < 850)[..., None], np.array([190, 158, 112], np.float32), np.array([120, 88, 78], np.float32)))
    a = np.where(sed[..., None], lay * (g + .05 * np.sin(yy / 9 + noise(H, W, 80, 20, 85) * 4))[..., None], a)
    return np.clip(a, 0, 255), (yy > hx)[..., None], (yy / 560)[..., None]


OIL = (1430, 745)


@rgb_draw
def draw_flow(img, t, c):
    s = state(c, dict(sky=0., haze=0., rock=0., dots=0., algae=0., oxy=0., melt=0., carry=0., oil=0., sink=0., near=0., glow=0.))
    T = c.seg["start"] + t
    land, m, yy = _land()
    q = s["oxy"]
    top = np.array([176, 128, 92], np.float32) * (1 - q) + np.array([84, 148, 208], np.float32) * q        # 酸素がない昔は、かすんだ橙色の空(想像図)
    low = np.array([222, 178, 130], np.float32) * (1 - q) + np.array([206, 226, 232], np.float32) * q
    a = np.where(m, land, top * (1 - yy) + low * yy)
    img.paste(Image.fromarray(sg.grade(np.clip(a, 0, 255).astype(np.uint8), .3)), (0, 0))
    shade(img)
    d = ImageDraw.Draw(img, "RGBA")
    for i in range(7):                                                    # 雲
        x, y = (i * 331 + T * 9) % 2200 - 140, 170 + (i * 67) % 130
        for j in range(5):
            d.ellipse([x + j * 34 - 50, y - 18 - 9 * (j % 3), x + j * 34 + 50, y + 20], fill=(255, 255, 255, 26))
    W0 = 566                                                              # 川と浅い海
    d.polygon([(760, W0 - 14)] + [(x, W0 - 6 + 3 * math.sin(x / 40 + T * 2)) for x in range(780, W + 20, 20)] + [(W, 628), (900, 628), (800, 592)], fill=A([72 * (1 - q) + 40 * q, 118 * (1 - q) + 130 * q, 120 * (1 - q) + 176 * q]))
    d.line([(x, hill(x) + 2) for x in range(400, 800, 20)], fill=(90, 158, 190, 255), width=12, joint="curve")
    if s["algae"] > .01:
        for i in range(80):
            x, y = 880 + (i * 137) % 1020 + 6 * math.sin(T + i), 582 + (i * 31) % 40
            put(img, x, y, 7, (70, 190, 90), s["algae"])
    if q > .01:
        for i in range(90):
            u = (T * .16 + i * .618) % 1
            put(img, 860 + (i * 211) % 1040 + 14 * math.sin(T + i), 575 - 400 * u, 7, (214, 246, 255), q * .9 * math.sin(u * math.pi))
    d = ImageDraw.Draw(img, "RGBA")
    if s["oil"] > .01:
        for i in range(30):
            v = i * 2.4
            x, y, r = OIL[0] + 190 * math.sqrt(i / 30) * math.cos(v), OIL[1] + 62 * math.sqrt(i / 30) * math.sin(v), 46 * s["oil"]
            d.ellipse([x - r * 1.5, y - r * .6, x + r * 1.5, y + r * .6], fill=(20, 16, 14, 225))
        tx(d, (OIL[0] + 290, OIL[1] - 60), "黒い油", 46, WHITE, s["oil"] * (1 - s["near"]), "lm")
    if s["near"] > .01 and s["glow"] > .01:
        glow(img, *OIL, 420, (255, 120, 30), s["glow"] * (.85 + .15 * math.sin(T * 3)), .6)
    # ウランの粒: 山の中 → 水 → 地層の中 → 油の所
    show = max(s["rock"], s["dots"], s["melt"], s["carry"], s["sink"])
    if show > .01:
        rng = np.random.default_rng(12)
        for i in range(120):
            x0, y0 = rng.uniform(30, 600), 0
            y0 = hill(x0) + rng.uniform(24, 420)
            ph, e1, e2 = rng.random(), rng.normal(0, 1), rng.normal(0, 1)
            mv = cl(s["melt"] * .3 + s["carry"] * .7)
            end_ = (OIL[0] + 120 * e1, OIL[1] + 26 * e2)
            path = [(x0, y0), (620 + 80 * ph, 575), (900 + 60 * e1, 690 + 22 * e2), (1180, 735 + 24 * e2), end_]
            if s["sink"] > .99 or (s["sink"] > 0 and ph < s["sink"]):
                x, y = end_
            elif mv > .01 and i % 6:
                u = (ph + T * .09) % 1 * 4 * mv
                if s["sink"] > 0:
                    u = min(u, 3.2)
                j = min(int(u), 3)
                x, y = lerp(path[j], path[j + 1], u - j)
                y = min(y, 900)
            else:
                x, y = x0, y0
            r = 9 + (3 if s["dots"] else 0) * abs(math.sin(T * 2 + i))
            put(img, x, y, r, FIRE if i % 4 == 0 else (206, 172, 60), cl(show * 1.5))
    d = ImageDraw.Draw(img, "RGBA")
    if show > .01 and s["carry"] < .5 and s["sink"] < .01:
        tx(d, (300, 300), "黄色の粒: ウラン", 38, WHITE)
    if s["haze"] > .01:
        img.paste(Image.blend(img, Image.new("RGB", img.size, (190, 140, 96)), .16 * s["haze"] * (1 - q)), (0, 0))
    if s["near"] > .01:
        d = ImageDraw.Draw(img, "RGBA")
        d.ellipse([OIL[0] - 330, OIL[1] - 130, OIL[0] + 330, OIL[1] + 130], outline=A(YEL, s["near"]), width=7)
    end(img, c)


# ---- 2 色の粒が入った石・工場・バケツ ----
def stone(img, x, y, k, a, dots, T, drift=0.0, only=0.0, rich=0.0, seed=2):
    d = ImageDraw.Draw(img, "RGBA")
    R = [(-330, 60), (-300, -110), (-150, -210), (70, -220), (260, -150), (340, 10), (280, 170), (60, 220), (-200, 200)]
    P = [(x + p * k, y + q * k) for p, q in R]
    d.polygon(P, fill=A((98, 84, 74), a))
    d.polygon([P[1], P[2], P[3], P[4], (x + 60 * k, y - 110 * k), (x - 160 * k, y - 90 * k)], fill=A((126, 110, 96), a))
    d.line(P + P[:1], fill=A((58, 48, 42), a), width=6)
    rng = np.random.default_rng(seed)
    for i in range(dots):
        v, q = rng.uniform(0, 6.28), rng.uniform(0, 1) ** .5
        px, py = x + 270 * k * q * math.cos(v), y + 160 * k * q * math.sin(v)
        px, py = px + drift * (420 + 90 * math.sin(T + i)), py + drift * 40 * math.sin(T * 1.3 + i)
        hot = i % 6 == 0 or (rich > 0 and i % 6 in (2, 4) and i / dots < rich)
        put(img, px, py, 15 * k, FIRE if hot else (150, 160, 176), a * (1 - only * (1 if i % 12 else .0)) if hot else a)


def _factory(d, a, T):
    for i in range(3):
        x = 360 + i * 420
        d.rectangle([x, 520, x + 380, 840], fill=A((134, 146, 160), a))
        d.polygon([(x, 520), (x + 95, 450), (x + 95, 520), (x + 190, 450), (x + 190, 520), (x + 285, 450), (x + 285, 520), (x + 380, 450), (x + 380, 520)], fill=A((104, 116, 130), a))
        for j in range(5):
            d.rectangle([x + 26 + j * 70, 590, x + 70 + j * 70, 640], fill=A((250, 222, 150), a * (.7 + .3 * math.sin(T + i * 2 + j))))
    for x in (440, 1300):
        d.rectangle([x, 290, x + 56, 520], fill=A((170, 178, 188), a))
        for q in (300, 350):
            d.rectangle([x, q, x + 56, q + 22], fill=A((206, 84, 66), a))
    d.rectangle([260, 840, 1680, 862], fill=A((70, 78, 90), a))


@rgb_draw
def draw_theft(img, t, c):
    s = state(c, dict(take=0., only=0., wet=0., drift=0., plant=0., bucket=-1., rich=0.))
    T = c.seg["start"] + t
    img.paste(backdrop((36, 42, 54), 27), (0, 0))
    if s["bucket"] >= 0:
        return _bucket(img, t, c, s, T)
    s["wet"] *= 1 - s["plant"]
    if s["wet"] > .01:
        img.paste(Image.blend(img, Image.new("RGB", img.size, (40, 110, 160)), .5 * s["wet"]), (0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        for i in range(9):
            y = 250 + i * 76
            d.line([(x, y + 9 * math.sin(x / 70 + T * 2 + i)) for x in range(0, W + 20, 30)], fill=A((160, 216, 250), .22 * s["wet"]), width=5)
    a = 1 - s["plant"]
    if a > .02:
        if s["take"] > .01:
            stone(img, 640, 560, 1.15, a, 30, T, seed=2)
            stone(img, 1330 + 260 * ease(s["take"]), 560 - 60 * ease(s["take"]), .8, a * (1 - .35 * s["take"]), 24, T, seed=5)
            d = ImageDraw.Draw(img, "RGBA")
            arrow(d, (1060, 800), (1060 + 560 * s["take"] + 40, 800), YEL, 12, a)
            tx(d, (1340, 222), "両方が、いっしょに減る", 46, WHITE, a * cl(s["take"] * 2 - 1))
        else:
            stone(img, 960 - 240 * s["drift"], 500, 1.3, a, 60, T, s["drift"], s["only"], s["rich"])
            d = ImageDraw.Draw(img, "RGBA")
            tx(d, (960, 822), "黄色: 燃えるウラン　灰色: 燃えにくいウラン", 34, WHITE, a)
    if s["plant"] > .01:
        _factory(ImageDraw.Draw(img, "RGBA"), s["plant"], T)
    end(img, c)


def _bucket(img, t, c, s, T):
    d = ImageDraw.Draw(img, "RGBA")
    x, k = 820, ease(s["bucket"])
    d.ellipse([x - 270, 800, x + 270, 880], fill=(10, 14, 20, 140))
    d.arc([x - 226, 180, x + 226, 640], 180, 360, fill=(190, 198, 208, 255), width=12)
    d.ellipse([x - 232, 366, x + 232, 454], fill=(44, 56, 72, 255))
    top = 452 + 260 * (1 - k)
    if k > .01:                                                           # 金属(バケツの中)
        w = 224 - (top - 410) * .13
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).ellipse([x - 226, 370, x + 226, 450], fill=255)
        b = Image.new("RGB", (W, H), (44, 56, 72))
        e = ImageDraw.Draw(b)
        yy = 410 + 70 * (1 - k)
        e.ellipse([x - w, yy - 34, x + w, yy + 40], fill=(176, 180, 186))
        e.ellipse([x - w * .7, yy - 22, x + w * .3, yy + 10], fill=(214, 218, 224))
        img.paste(b, (0, 0), m)
        d = ImageDraw.Draw(img, "RGBA")
    for i in range(40):                                                   # 前の面(陰をつけて、金属の下を隠す)
        u = i / 40
        xa, xb = -232 + 464 * u, -232 + 464 * (u + 1 / 40)
        g = .55 + .5 * math.sin((u * .9 + .08) * math.pi)
        ya, yb = 410 + 44 * math.sqrt(max(0, 1 - (xa / 232) ** 2)), 410 + 44 * math.sqrt(max(0, 1 - (xb / 232) ** 2))
        d.polygon([(x + xa, ya), (x + xb, yb), (x + xb * .74, 836 + 22 * math.sqrt(max(0, 1 - (xb / 232) ** 2))), (x + xa * .74, 836 + 22 * math.sqrt(max(0, 1 - (xa / 232) ** 2)))], fill=(int(70 * g), int(130 * g), int(196 * g), 255))
    tx(d, (1180, 520), "約200kg", 92, YEL, k, "lm")
    tx(d, (1180, 610), "およそ10リットル", 54, WHITE, k, "lm")
    end(img, c, "計算した図: 重さ ÷ ウランの密度")
