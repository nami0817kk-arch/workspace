"""コラの穴の回の図(前半)。ball 穴の幅／earth 地球とリンゴ／sus 3つの容疑者／wave 地震の波／core 岩の棒・すきま・かけら／rig 掘るしくみ／clock 時間の使い方と重さの針。"""
import math
import sys

import numpy as np
import tfig
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, rgb, tag, tx
from naze import stage as sg
from PIL import Image

_s = sys.modules["scene"]                                         # 読みかけの scene.py
S, has, pen, pulse, show, cross, quest = _s.S, _s.has, _s.pen, _s.pulse, _s.show, _s.cross, _s.quest
rock, derrick, bit, cracks = _s.rock, _s.derrick, _s.bit, _s.cracks
BLU, STEEL, C_NOTE = _s.BLU, _s.STEEL, _s.C_NOTE


@rgb
def draw_ball(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((116, 104, 92), 6, 40, .25))
    x, y, r = 1060, 470, 260
    d.ellipse([x - r - 60, y - r - 60, x + r + 60, y + r + 60], fill=A((150, 158, 168)), outline=A((60, 66, 74)), width=6)
    d.ellipse([x - r, y - r, x + r, y + r], fill=A((8, 8, 12)))
    b = s["ball"]
    if b > .01:
        q = r * .98 * (1.5 - .5 * sg.ease(b))
        yy = y - 260 * (1 - sg.ease(b))
        d.ellipse([x - q, yy - q, x + q, yy + q], fill=A((244, 236, 212)), outline=A((90, 84, 70)), width=5)
        for i in range(3):
            an = i * 2 * math.pi / 3 + t * .25
            for o, col, wd in ((0, (60, 90, 160), 9), (.45, (214, 170, 60), 7), (.9, (214, 170, 60), 7)):
                v0 = 0 if o == 0 else .3
                d.line([(x + q * v * math.cos(an + v + o * v), yy + q * v * math.sin(an + v + o * v)) for v in np.linspace(v0, 1, 20)], fill=A(col), width=wd)
    k = cl(c.t / 1.2)
    d.line([(x - r * k, 822), (x + r * k, 822)], fill=A(YEL), width=9)
    for q in (-1, 1):
        d.line([(x + q * r * k, 804), (x + q * r * k, 840)], fill=A(YEL), width=9)
    tfig.end(img, c, C_NOTE)


@rgb
def draw_earth(img, t, c):
    s = S(c)
    if has(c, "apple"):
        d = tfig.bg(img, (52, 62, 78))
        x, y, r = 620, 470, 235
        ap = cl(s["apple"])
        q = r * (1.25 - .25 * ap)
        g, re = np.array([60, 120, 190.]), np.array([206, 46, 40.])
        d.ellipse([x - q, y - q * .96, x + q, y + q * .96], fill=A(tuple(g * (1 - ap) + re * ap)), outline=A((60, 20, 20)), width=5)
        d.ellipse([x - q * .62, y - q * .66, x - q * .2, y - q * .3], fill=A(WHITE, .28))
        if ap > .3:
            d.line([(x, y - q * .9), (x + 26, y - q * 1.22)], fill=A((96, 62, 30), ap), width=14)
            d.ellipse([x + 26, y - q * 1.3, x + 150, y - q * 1.12], fill=A((90, 160, 70), ap))
        tag(d, (x, y + 300), "直径 8cm", 50, WHITE, ap)
        p = cl(s["paper"])
        if p > .02:
            d.polygon([(1130, 640), (1560, 560), (1720, 660), (1290, 750)], fill=A((250, 250, 244), p), outline=A((150, 150, 150), p))
            tag(d, (1430, 420), "穴の深さ 約0.08mm", 62, YEL, p)
            tag(d, (1430, 800), "コピー用紙 1枚の厚さほど", 48, WHITE, p)
        tfig.end(img, c, "12.262kmと地球の直径 12,742km の比から計算した図")
        return
    z = sg.ease(s["z"])
    R = 340 * (6371 * 7 / 340) ** z                              # 1km = 7 画素まで寄る
    cx, top = 960, 180 + 150 * z
    cy = top + R
    d = tfig.bg(img, (14, 18, 30))
    for fr, col in ((1.0, (120, 96, 72)), (.9937, (196, 84, 44)), (.546, (244, 150, 50)), (.19, (255, 226, 130))):
        q = R * fr
        d.ellipse([cx - q, cy - q, cx + q, cy + q], fill=A(col))
    if z < .02:
        d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=A((120, 180, 240)), width=6)
        k = cl(s["line"])
        d.line([(cx, top), (cx, top + R * k)], fill=A(WHITE), width=8)
        d.ellipse([cx - 13, cy - 13, cx + 13, cy + 13], fill=A(WHITE, k))
        tag(d, (cx + 200, cy - R * .5), "6,371km", 64, WHITE, cl(k * 2 - 1))
    d.line([(cx, top), (cx, top + max(2, 12.262 * R / 6371))], fill=A(YEL), width=10 if z > .5 else 7)
    k = cl((z - .8) * 5)
    tag(d, (cx + 330, top + 44), "12.262km の穴", 52, YEL, k)
    arrow(d, (cx - 260, top + 200), (cx - 260, 850), WHITE, 9, k, 34)
    tx(d, (cx - 230, 720), "中心まで あと 6,359km", 46, WHITE, k, anchor="lm")
    tfig.base_end(img, c, "地球の半径 6,371km と同じ縮尺でくらべた図")


@rgb
def draw_sus(img, t, c):
    s = S(c)
    d = tfig.bg(img, (40, 48, 62))
    now, n = s["now"], s["n"]
    for i, nm in enumerate(("かたい岩", "長すぎる管", "熱と圧力" if s["press"] > .5 else "地下の熱")):
        q = cl(n - i)
        if q < .02:
            continue
        x = 400 + 560 * i
        on = cl(1 - abs(now - (i + 1))) if now <= 3 else (cl(now - 3) if i else 0)
        yy = 510 - 20 * on + 40 * (1 - q)
        col = YEL if on > .4 else (150, 160, 176)
        d.rounded_rectangle([x - 240, yy - 220, x + 240, yy + 220], 26, fill=A((24, 30, 42), q * .92), outline=A(col, q), width=10 if on > .4 else 4)
        if i == 0:
            d.polygon([(x - 130, yy + 60), (x - 100, yy - 70), (x - 10, yy - 130), (x + 100, yy - 80), (x + 136, yy + 40), (x + 60, yy + 80)], fill=A((160, 146, 138), q), outline=A((90, 80, 76), q))
            d.line([(x - 100, yy - 70), (x + 10, yy - 20), (x + 100, yy - 80)], fill=A((106, 96, 92), q), width=6)
            d.line([(x + 10, yy - 20), (x + 60, yy + 80)], fill=A((106, 96, 92), q), width=6)
            cross(d, x, yy - 30, 130, s["x1"])
        elif i == 1:
            for j in range(3):
                xx = x - 70 + 70 * j
                d.rectangle([xx - 13, yy - 150, xx + 13, yy + 90], fill=A(STEEL, q))
                for v in (-90, -10, 70):
                    d.rectangle([xx - 19, yy + v - 9, xx + 19, yy + v + 9], fill=A((130, 140, 152), q))
        else:
            for j in range(3):
                xx = x - 84 + 84 * j
                d.line([(xx + 17 * math.sin(v * .06 + t * 4 + j), yy + 86 - v) for v in range(0, 220, 10)], fill=A((255, 110 + 30 * j, 50), q), width=19, joint="curve")
            for v in (-1, 1):
                arrow(d, (x + v * 222, yy - 20), (x + v * 134, yy - 20), WHITE, 13, s["press"], 40)
        tx(d, (x, yy + 165), nm, 58, YEL if on > .4 else WHITE, q)
    if s["half"] > .02:
        quest(d, c, s["half"], (960, 460), 170)
    k = cl(s["eat"])
    if k > .02:
        x0, x1 = 260, 1660
        d.rounded_rectangle([x0, 790, x1, 860], 10, fill=A((60, 70, 86)))
        d.rectangle([x0 + 46, 790, x0 + 46 + (x1 - x0 - 46) * k, 860], fill=A((90, 140, 200)))
        d.rectangle([x0, 790, x0 + 46, 860], fill=A(YEL))
        tx(d, (x0 - 14, 825), "掘る", 42, YEL, k, anchor="rm")
        tx(d, (1000, 825), "上げ下ろし・手入れ・直す", 42, WHITE, k)
    tfig.end(img, c, C_NOTE if k < .02 else "10km より下で使った時間の割合（USGS 1986 の要約から）")


@rgb
def draw_wave(img, t, c):
    s = S(c)
    gy, by = 250, 620
    y = np.arange(H, dtype=np.float32)[:, None]
    bd = by + 14 * np.sin(np.arange(W, dtype=np.float32) / 170)
    dn = cl(s["dn"])
    a = np.where((y < bd)[..., None], rock("gn") * .92, rock("gn") * .62 * (1 - dn) + rock("bas") * dn)
    a = np.where((y < gy)[..., None], tfig.sky(0) * .9, a)
    d = show(img, a)
    d.rectangle([0, gy - 6, W, gy + 6], fill=A((112, 128, 70)))
    sx, rx = 560, 1360
    d.rectangle([sx - 80, gy - 74, sx + 60, gy - 24], fill=A((220, 120, 50)))
    d.rectangle([sx + 60, gy - 56, sx + 108, gy - 24], fill=A((236, 226, 210)))
    for q in (-50, 20, 84):
        d.ellipse([sx + q - 17, gy - 34, sx + q + 17, gy], fill=A((30, 30, 34)))
    for i in range(3):
        d.rectangle([rx - 60 + 60 * i - 9, gy - 40, rx - 60 + 60 * i + 9, gy], fill=A(YEL))
    if max(s["b"], s["km"]) > .02:
        d.line([(x, by + 14 * math.sin(x / 170)) for x in range(0, W + 20, 20)], fill=A(YEL, max(s["b"], s["km"])), width=9)
    w_, ref, mx = cl(s["wv"]), cl(s["ref"]), (sx + rx) / 2
    d.line([(sx, gy), (sx + (mx - sx) * w_, gy + (by - gy) * w_)], fill=A(WHITE, .5 * w_), width=4)
    if ref > .02:
        d.line([(mx, by), (mx + (rx - mx) * ref, by + (gy - by) * ref)], fill=A(WHITE, .5 * ref), width=4)
    if s["crk"] > .02:
        for x, n, sd in ((420, 11, 12), (960, 20, 11), (1500, 11, 13)):
            cracks(d, x, by + 170, n, sd, s["crk"], .55)
        tag(d, (960, by + 150), "すきまの多い岩", 56, BLU, s["crk"])
    for i in range(4):                                           # 下へ進み、はね返る波の山
        u = (t * .32 + i / 4) % 1
        if u > .5 + .5 * ref or w_ < .02:
            continue
        q = u * 2 if u < .5 else u * 2 - 1
        px, py = (sx + (mx - sx) * q, gy + (by - gy) * q) if u < .5 else (mx + (rx - mx) * q, by + (gy - by) * q)
        an = (10, 90) if u < .5 else (-90, -10)
        for r, col, wd in ((90, WHITE, 11), (62, BLU, 8)):
            d.arc([px - r, py - r, px + r, py + r], *an, fill=A(col, w_), width=wd)
    if s["clock"] > .02:
        x_, y_ = 1690, 440
        d.ellipse([x_ - 90, y_ - 90, x_ + 90, y_ + 90], fill=A((244, 244, 238), s["clock"]), outline=A((40, 44, 50), s["clock"]), width=8)
        an = t * 2.2 - 1.57
        d.line([(x_, y_), (x_ + 68 * math.cos(an), y_ + 68 * math.sin(an))], fill=A((220, 50, 40), s["clock"]), width=8)
    arrow(d, (250, gy), (250, by), WHITE, 8, s["km"], 32)
    tx(d, (276, (gy + by) / 2 + 60), "約7km", 54, WHITE, s["km"], anchor="lm")
    tag(d, (960, 380), "花こう岩の なかま", 52, WHITE, s["up"])
    tag(d, (960, by + 140), "黒い 玄武岩？", 60, WHITE, s["dn"])
    quest(d, c, s["q"], (960, by + 60), 210)
    tfig.end(img, c, C_NOTE)


def cyl(img, x, y0, y1, r, kind, a=1.0):
    """たてに置いた岩の棒。"""
    x0, x1, y0, y1 = int(x - r), int(x + r), int(y0), int(y1)
    if y1 - y0 < 4 or a < .02:
        return
    q = rock(kind)[60:60 + y1 - y0, 300:300 + x1 - x0]
    u = np.linspace(-1, 1, q.shape[1])[None, :, None]
    im = Image.fromarray((q * (1.18 - .62 * u ** 2) * 1.12).clip(0, 255).astype(np.uint8))
    img.paste(im, (x0, y0), Image.new("L", im.size, int(255 * cl(a))))
    d = pen(img)
    e = r * .26
    d.ellipse([x0, y0 - e, x1, y0 + e], fill=A((196, 180, 172) if kind != "bas" else (76, 80, 92), a), outline=A((40, 36, 34), a), width=3)


def _cut(img, t, s):
    """岩の棒の取り出し方。"""
    d = show(img, rock("gn") * .8)
    k, up = cl(s["cut"]), cl(s["up"])
    x, y1 = 960, 330 + 440 * k
    d.rectangle([x - 190, 0, x + 190, y1], fill=A((22, 20, 22)))
    cyl(img, x, 330 - 210 * up, y1 + 10 - 210 * up, 84, "gn")
    d = pen(img)
    for q in (-1, 1):                                            # わの形の刃
        xx = x + q * 140
        d.rectangle([xx - 38, 0, xx + 38, y1 - 70], fill=A(STEEL), outline=A((90, 96, 104)), width=3)
        d.rectangle([xx - 46, y1 - 74, xx + 46, y1], fill=A(YEL), outline=A((90, 60, 20)), width=3)
        u = (t * 1.6 + (q > 0) * .5) % 1
        d.line([(xx - 40 + 80 * u, y1 - 66), (xx - 32 + 80 * u, y1 - 6)], fill=A((110, 80, 20), math.sin(math.pi * u)), width=9)
    arrow(d, (x + 330, y1 - 160), (x + 200, y1 - 60), YEL, 9, 1 - up, 34)
    tag(d, (x + 440, y1 - 190), "わの形の刃", 50, YEL, 1 - up)
    tag(d, (x - 440, 560), "岩の棒", 60, WHITE, cl(k * 2 - 1))
    arrow(d, (x - 280, 720), (x - 280, 420), WHITE, 13, up, 44)


def _pore(img, t, c, s):
    """すきまと水。"""
    d = show(img, rock("gn") * .95)
    po = cl(s["pore"]) * (1 - .55 * cl(s["push"]))
    rng = np.random.default_rng(21)
    for i in range(46):
        x, y, r, an, wd = rng.uniform(80, 1840), rng.uniform(130, 880), rng.uniform(50, 150), rng.uniform(-.7, .7), rng.uniform(10, 24)
        q = cl(po * 1.5 - i / 92)
        if q < .02:
            continue
        p = [(x + r * v * math.cos(an), y + r * v * math.sin(an) + e * wd * q * math.sqrt(max(0, 1 - v * v))) for e in (-1, 1) for v in np.linspace(e, -e, 11)]
        d.polygon(p, fill=A((24, 22, 26)))
        if s["water"] > .02:
            d.polygon(p, fill=A(BLU, cl(s["water"]) * (.75 + .25 * math.sin(t * 3 + i))))
    if s["push"] > .02:
        for x in range(280, 1800, 340):
            arrow(d, (x, 130), (x, 330 + 40 * cl(s["push"]) + 10 * pulse(c)), YEL, 26, s["push"], 74)
        tag(d, (960, 480), "上の岩の重さ", 60, YEL, s["push"])
    tag(d, (960, 480), "水", 90, BLU, cl(s["water"] * 1.5 - .5))


def _long(img, s):
    """取り出した岩の棒の長さと富士山。"""
    d = show(img, tfig.sky(0) * .8)
    d.rectangle([0, 840, W, H], fill=A((96, 112, 72)))
    x, hh = 1300, 540
    d.polygon([(x - 500, 840), (x - 80, 840 - hh), (x + 80, 840 - hh), (x + 500, 840)], fill=A((74, 104, 150)), outline=A(WHITE, .6))
    d.polygon([(x - 196, 840 - hh * .72), (x - 80, 840 - hh), (x + 80, 840 - hh), (x + 196, 840 - hh * .72), (x + 90, 840 - hh * .8), (x, 840 - hh * .68), (x - 90, 840 - hh * .8)], fill=A((244, 248, 252)))
    tag(d, (x, 780), "富士山 3,776m", 50, WHITE)
    k = cl(s["long"])
    cyl(img, 560, 840 - hh * .98 * k, 844, 46, "gn")
    tag(pen(img), (330, 600), "岩の棒", 56, YEL, k)


def _chip(img, c, s):
    d = tfig.bg(img, (66, 60, 58))
    k = cl(s["chip"])
    for i in range(7):
        x, y, q, r = 510 + 150 * i, 530 + 60 * math.sin(i * 2.1), cl(k * 8 - i), 62
        if q < .02:
            continue
        d.ellipse([x - r, y + 4, x + r, y + 48], fill=A((104, 88, 84), q))
        d.rectangle([x - r, y, x + r, y + 26], fill=A((130, 112, 106), q))
        d.ellipse([x - r, y - 22, x + r, y + 22], fill=A((186, 166, 158), q), outline=A((90, 76, 72), q), width=3)
        for j in range(3):
            d.line([(x - r * .7, y - 8 + 8 * j), (x + r * .7, y - 13 + 8 * j)], fill=A((120, 100, 96), q), width=4)
        if s["glow"] > .02:
            d.ellipse([x - r - 12, y - 36, x + r + 12, y + 62], outline=A(YEL, s["glow"] * (.5 + .5 * pulse(c, 3))), width=7)
    tag(d, (960, 750), "厚さ 2〜3cm", 60, YEL, k)


@rgb
def draw_core(img, t, c):
    s = S(c)
    if has(c, "cut"):
        _cut(img, t, s)
        return tfig.end(img, c, C_NOTE)
    if has(c, "pore"):
        _pore(img, t, c, s)
        return tfig.end(img, c, "7km より下の岩を大きく見せた概念図。すきまは強調")
    if has(c, "long"):
        _long(img, s)
        return tfig.end(img, c, "11.5km までに取り出した長さ（USGS 1986 の要約）を、同じ縮尺でくらべた図")
    if has(c, "chip"):
        _chip(img, c, s)
        return tfig.end(img, c, C_NOTE)
    d = tfig.bg(img, (66, 60, 58))
    gn, ex, two = cl(s["gn"]), cl(s["exp"]), has(c, "exp")
    if two:
        cyl(img, 560, 200, 200 + 600 * ex, 120, "bas")
        d = pen(img)
        tag(d, (560, 852), "予想の 玄武岩", 50, WHITE, ex)
        cross(d, 560, 500, 120, gn)
    x = 1020 if two else 900
    cyl(img, x, 850 - 630 * max(gn, .02), 850, 120, "gn", gn * 2)
    d = pen(img)
    if s["grain"] > .02:
        rng = np.random.default_rng(3)
        for i in range(60):
            xx, yy, r = x + rng.uniform(-100, 100), rng.uniform(260, 830), rng.uniform(5, 13)
            d.ellipse([xx - r, yy - r * .7, xx + r, yy + r * .7], fill=A(((240, 236, 230), (232, 190, 176), (40, 36, 38))[i % 3], s["grain"] * .85))
    if s["old"] > .02:                                           # 28億年と6,600万年
        k = cl(s["old"])
        d.rectangle([1180, 470, 1180 + 560 * k, 530], fill=A((226, 160, 90)))
        tx(d, (1184, 430), "この岩ができてから", 40, WHITE, k, anchor="lm")
        d.rectangle([1180, 660, 1193, 720], fill=A((130, 210, 120), k))
        tx(d, (1214, 690), "恐竜が消えてから", 40, WHITE, k, anchor="lm")
    if s["gold"] > .02:
        rng = np.random.default_rng(8)
        for i in range(16):
            xx, yy = x + rng.uniform(-95, 95), rng.uniform(270, 810)
            r = (8 + 9 * abs(math.sin(t * 3 + i))) * cl(s["gold"])
            d.polygon([(xx + r * (1.7 if j % 2 == 0 else .55) * math.sin(j * math.pi / 4), yy - r * (1.7 if j % 2 == 0 else .55) * math.cos(j * math.pi / 4)) for j in range(8)], fill=A((255, 220, 90)))
        tag(d, (500, 520), "金 1トンに 1gほど", 54, YEL, s["gold"])
    tfig.end(img, c, "岩の見た目は、せいしつを見せる想像図")


@rgb
def draw_rig(img, t, c):
    s = S(c)
    yy_ = np.arange(H, dtype=np.float32)[:, None, None]
    a = np.where(yy_ < 330, tfig.sky(0) * .86, rock("gn") * .72).astype(np.float32)
    hot = cl(s["hot"])
    if hot > .02:
        u = np.clip((yy_ - 330) / 520, 0, 1) * hot * .7
        a = a * (1 - u) + np.array([240, 80, 30], np.float32) * u
    d = show(img, a)
    x, gy, by, top = 760, 330, 850, 130
    d.rectangle([x - 330, gy - 8, x + 330, gy + 8], fill=A((90, 92, 96)))
    derrick(d, x, gy, 215)
    d.rectangle([x - 52, gy, x + 52, by + 14], fill=A((20, 18, 20)))
    pu = s["pull"]
    lift = 420 * cl(pu) + 60 * cl(pu - 1)
    yb = by - lift
    col = (208, 216, 226) if s["al"] > .5 else (128, 134, 142)
    tear, wr = cl(s["tear"]), cl(s["wear"])
    if tear > .02:
        d.rectangle([x - 20, top, x + 20, 430], fill=A(col))
        d.polygon([(x - 20, 420), (x - 20, 430), (x - 8, 452), (x + 4, 428), (x + 20, 448), (x + 20, 420)], fill=A(col))
        d.rectangle([x - 20, 470 + 60 * tear, x + 20, by], fill=A(col))
        tag(d, (x + 250, 460), "重さで 切れる", 56, RED, tear)
    else:
        d.rectangle([x - 20, top, x + 20, yb - 40], fill=A(col))
    for i in range(12):                                          # つなぎ目
        yy = top + ((i * 74 - lift) % 740)
        if yy < yb - 60 and (tear < .02 or not 400 < yy < 560):
            d.rectangle([x - 27, yy - 9, x + 27, yy + 9], fill=A(tuple(int(v * .72) for v in col)))
    bc = tuple(np.array(YEL) * (1 - wr) + np.array([140, 104, 70]) * wr)
    if tear < .02:
        bit(d, x, yb + 8, 44 - 6 * wr, t * (3 if s["spin"] > .02 else 0), 1, bc)
    if s["mud"] > .02:                                           # 管の中を下り、外を上がる泥水
        for i in range(9):
            yy = top + 60 + ((i * 80 + t * 260) % 640)
            if yy < yb - 60:
                d.line([(x, yy - 30), (x, yy + 30)], fill=A((150, 100, 50), s["mud"]), width=16)
            yy = by - ((i * 57 + t * 170) % 500)
            for q in (-1, 1):
                d.line([(x + q * 37, yy - 20), (x + q * 37, yy + 20)], fill=A((190, 140, 84), s["mud"]), width=13)
        tag(d, (x - 230, 600), "泥水", 56, (240, 200, 150), s["mud"] * (1 - wr))
    if s["stand"] > .02:                                         # 立てかけた管
        for i in range(int(18 * cl(pu - 1) + 3)):
            xx = x + 130 + i * 11
            d.line([(xx + 26, 150), (xx, gy - 10)], fill=A(col), width=7)
        tag(d, (1330, 250), "33mずつ はずす", 50, WHITE, s["stand"])
    if s["long"] > .02 and tear < .02:
        k = cl(s["long"])
        arrow(d, (x - 150, gy), (x - 150, gy + (by - gy) * k), YEL, 9, 1, 34)
        tag(d, (x - 310, 600), "管も 12km", 54, YEL, k)
    if s["cars"] > .02:
        for i in range(int(130 * cl(s["cars"]))):
            xx, yy = 1090 + (i % 13) * 58, 400 + (i // 13) * 47
            cc = ((210, 80, 70), (90, 150, 210), (230, 230, 226), (90, 96, 104))[(i * 7) % 4]
            d.rounded_rectangle([xx, yy + 8, xx + 46, yy + 24], 5, fill=A(cc))
            d.rounded_rectangle([xx + 10, yy, xx + 34, yy + 12], 4, fill=A(cc))
            for q in (12, 34):
                d.ellipse([xx + q - 6, yy + 18, xx + q + 6, yy + 30], fill=A((24, 24, 28)))
        tag(d, (1460, 250), "乗用車 130台ぶん", 52, YEL, cl(s["cars"] * 2 - 1))
    if s["bit"] > .02 and max(s["cars"], s["stand"], tear) < .02:
        _bit_zoom(d, s, t, cl(s["bit"]), wr, hot, pu, bc, col, (x + 60, yb - 30))
    if s["norot"] > .02:
        tag(d, (x - 230, 480), "管は 回さない", 48, WHITE, s["norot"] * (1 - cl(s["wear"] * 2)))
    tfig.end(img, c, C_NOTE)


def _bit_zoom(d, s, t, k, wr, hot, pu, bc, col, p):
    """先の刃と羽根車の拡大。"""
    X, Y, R = 1420, 480, 240
    d.line([p, (X - R + 20, Y)], fill=A(WHITE, .6 * k), width=4)
    d.ellipse([X - R, Y - R, X + R, Y + R], fill=A((26, 30, 38), k), outline=A(WHITE, k), width=6)
    d.rectangle([X - 40, Y - 236, X + 40, Y - 60], fill=A(col, k))
    sp = t * (2.2 if s["spin"] > .5 else 0)
    for i in range(5):                                           # 羽根車
        yy, w_ = Y - 200 + i * 30, 60 * (abs(math.sin(sp * 3 + i)) * .5 + .5)
        d.line([(X - w_, yy), (X + w_, yy + 8)], fill=A((240, 170, 80), k), width=9)
    bit(d, X, Y + 130, 104 - 14 * wr, sp, k, bc)
    for i in range(5):                                           # 刃の歯
        xx = X - 80 + 40 * i
        d.polygon([(xx - 15, Y + 128), (xx + 15, Y + 128), (xx, Y + 128 + 34 * (1 - .75 * wr))], fill=A((236, 240, 244), k))
    pos = (X, Y + 290)
    if s["melt"] > .02:
        for q in (-1, 1):
            xx = X + q * 62
            d.rounded_rectangle([xx - 14, Y - 64, xx + 14, Y - 20 + 60 * cl(s["melt"]) + 8 * math.sin(t * 3 + q)], 13, fill=A((40, 34, 36)), outline=A((255, 150, 90)), width=3)
        tag(d, pos, "ゴムが もたない", 52, ORG, s["melt"])
    elif wr > .3 and pu < .05:
        tag(d, pos, "すり減った刃", 52, ORG, wr)
    elif s["spin"] > .02 and hot < .02:
        tag(d, pos, "刃だけが 回る", 52, YEL, s["spin"])
    elif not has_(s, "norot"):
        tx(d, pos, "先の刃", 48, WHITE, k)


def has_(s, k):
    return s[k] > .02


@rgb
def draw_clock(img, t, c):
    s = S(c)
    d = tfig.bg(img, (38, 46, 60))
    if has(c, "gauge"):
        x, y, r = 960, 730, 430
        d.pieslice([x - r - 30, y - r - 30, x + r + 30, y + r + 30], 180, 360, fill=A((236, 232, 220)), outline=A((60, 60, 64)), width=10)
        for i in range(11):
            an = math.pi * (1 + i / 10)
            d.line([(x + (r - 50) * math.cos(an), y + (r - 50) * math.sin(an)), (x + r * math.cos(an), y + r * math.sin(an))], fill=A((50, 50, 56)), width=9)
        d.arc([x - r, y - r, x + r, y + r], 324, 360, fill=A((220, 60, 40)), width=30)
        an = math.pi * (1 + .93 * s["load"] + .012 * math.sin(t * 17) * s["load"])
        d.line([(x, y), (x + (r - 90) * math.cos(an), y + (r - 90) * math.sin(an))], fill=A((200, 40, 30)), width=20)
        d.ellipse([x - 36, y - 36, x + 36, y + 36], fill=A((50, 50, 56)))
        tx(d, (x, y + 80), "引き上げる管の重さ", 54, WHITE)
        tag(d, (x, 210), "急に 軽くなった", 70, RED, cl((1 - s["load"]) * 2.2 - .2))
        return tfig.end(img, c, "記事の記述をもとにした想像図。針の位置は目安")
    x0, x1 = 230, 1690
    if s["pct"] > .5:
        for i, (n, p, key) in enumerate((("0〜2km", 21.7, "s1"), ("10〜11.5km", 3.1, "s2"))):
            y, k = 350 + 270 * i, cl(s[key])
            if k < .02:
                continue
            tx(d, (x0, y - 46), n + " を掘ったころ", 48, WHITE, k, anchor="lm")
            d.rounded_rectangle([x0, y, x1, y + 110], 10, fill=A((70, 96, 130), k))
            d.rectangle([x0, y, x0 + (x1 - x0) * p / 100 * k, y + 110], fill=A(YEL, k))
            tx(d, (x0 + (x1 - x0) * p / 100 + 24, y + 56), f"掘る {p}％", 58, YEL, k, anchor="lm")
            if i == 1:
                tx(d, (1200, y + 56), "上げ下ろし・手入れ・直す", 50, WHITE, s["rest"])
        return tfig.end(img, c, "全部の時間のうち、掘っていた割合（USGS 1986 の要約）")
    y, u = 450, (x1 - x0) / 24
    for i in range(24):
        on, col = (cl(s["dig"] * 4 - i), YEL) if i < 4 else (cl(s["trip"] * 18 - (i - 4)), (96, 160, 226))
        x = x0 + u * i
        d.rounded_rectangle([x + 3, y, x + u - 3, y + 150], 8, fill=A((60, 68, 84)))
        if i < 22 and on > .02:
            d.rounded_rectangle([x + 3, y + 130 * (1 - on), x + u - 3, y + 150], 8, fill=A(col))
    tag(d, (x0 + 2 * u + 30, y - 80), "掘る 4時間", 54, YEL, s["dig"])
    tag(d, (x0 + 13 * u, y - 80), "管の 上げ下ろし 18時間", 54, (170, 210, 250), s["trip"])
    if s["day"] > .02:
        d.line([(x0, y + 190), (x0 + (x1 - x0) * s["day"], y + 190)], fill=A(WHITE), width=8)
        tag(d, (960, y + 260), "1日 24時間", 56, WHITE, s["day"])
    tfig.end(img, c, "12km のころの1回分（現場の技術者の記事から）")
