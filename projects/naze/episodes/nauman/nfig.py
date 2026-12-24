"""ナウマンゾウの回の図。suspect 容疑者の札／timeline 年代の帯／nojiri 湖底の発掘／carbon 炭素14 の粒／sieve ふるい／
tool 石器の比べ／climate 気候の線／hokkaido 2 つのゾウの境目／road 道路工事／tree 家系。scene.py の終わりから読む(部品は scene.py)。"""
import math
import sys
from functools import lru_cache

import numpy as np
import tfig
from base import A, BLUE, H, ORG, RED, W, WHITE, YEL, arrow, cl, lerp, paste, rgb, tag, tx
from naze import kit
from naze import stage as sg
from naze.kit import state
from PIL import Image, ImageDraw

_s = next(m for m in (sys.modules.get("scene"),) if m)              # 読みかけの scene.py
ART, put, pulse, bone = _s.ART, _s.put, _s.pulse, _s.bone
end = tfig.end
Q_FONT = "meiryob.ttc"


def pen(img):
    return ImageDraw.Draw(img, "RGBA")


# ---- 容疑者 ----------------------------------------------------------------------------------------------
SU0 = dict(now=0., out=0., mark=0., shake=0., faint=0., zoom=0., open=0.)


def icon(img, i, x, y, a, t):
    d = pen(img)
    if i == 0:
        put(img, "man", x, y + 150, 320, a, col=(196, 150, 116))
    elif i == 1:                                                 # 噴火
        for j in range(7):
            k = (t * .3 + j / 7) % 1
            r, xx, yy = 26 + 56 * k, x + 24 * math.sin(j * 2 + t), y - 20 - k * 120
            d.ellipse([xx - r, yy - r, xx + r, yy + r], fill=A((132, 122, 118), a * .7 * (1 - k * .6)))
        d.polygon([(x - 170, y + 150), (x - 34, y - 26), (x + 34, y - 26), (x + 170, y + 150)], fill=A((110, 74, 60), a))
        d.polygon([(x - 34, y - 26), (x + 34, y - 26), (x + 20, y + 34), (x + 4, y + 4), (x - 14, y + 60)], fill=A((255, 122, 40), a))
    elif i == 2:                                                 # 雪の結晶
        for j in range(6):
            u = j * math.pi / 3 + t * .15
            d.line([(x, y), (x + 140 * math.cos(u), y + 140 * math.sin(u))], fill=A((170, 220, 255), a), width=12)
            for q, ln in ((.55, 48), (.8, 34)):
                bx, by = x + 140 * q * math.cos(u), y + 140 * q * math.sin(u)
                for e in (-.9, .9):
                    d.line([(bx, by), (bx + ln * math.cos(u + e), by + ln * math.sin(u + e))], fill=A((170, 220, 255), a), width=8)
    else:
        tx(d, (x, y), "？", 240, YEL, a, font=Q_FONT)


@rgb
def draw_suspect(img, t, c):
    s = state(c, SU0)
    d = tfig.bg(img, (40, 44, 54))
    names = ("人間", "巨大噴火", "いちばんの寒さ")
    four = cl(max(s["now"] - 3, (s["out"] - 3.2) * 1.3))
    gap = 1740 / (3 + four)
    for i in range(4 if four > .02 else 3):
        a = 1.0 if i < 3 else four
        hi = cl(1 - abs(s["now"] - (i + 1))) if i < 3 else four
        gone = (cl(s["out"] - 3), cl(s["out"] - 1), cl(s["out"] - 2), 0)[i]
        x = 90 + gap * (i + .5) + 5 * math.sin(t * 30 + i) * s["shake"] * max(0, 1 - t / 1.2)
        y, hw = 520 - 16 * hi, min(250, gap / 2 - 24) + 14 * hi
        d = pen(img)
        d.rounded_rectangle([x - hw + 10, y - 230, x + hw + 10, y + 270], 18, fill=(0, 0, 0, int(110 * a)))
        d.rounded_rectangle([x - hw, y - 240, x + hw, y + 260], 18, fill=A((226, 218, 200) if hi < .5 else (246, 238, 218), a * (1 - .45 * gone)), outline=A(YEL if hi > .3 else (120, 110, 96), a), width=4 + int(8 * hi))
        d.rounded_rectangle([x - hw + 18, y - 222, x + hw - 18, y + 168], 10, fill=A((58, 70, 86), a * (1 - .4 * gone)))
        icon(img, i, x, y - 25, a * (1 - .62 * gone), t)
        d = pen(img)
        if i < 3:
            d.text((x, y + 214), names[i], font=sg.F("YuGothB.ttc", 50 if len(names[i]) < 6 else 44), fill=A((40, 34, 30), 1 - .4 * gone), anchor="mm")
        if gone > .02:
            r = 170 * gone
            for q in (-1, 1):
                d.line([(x - r, y - 40 - r * q), (x + r, y - 40 + r * q)], fill=A(RED, .95), width=20)
        if i == 0 and s["mark"] > .02 and gone < .5:
            r = 175 + 8 * pulse(c)
            d.ellipse([x - r, y - 40 - r, x + r, y - 40 + r], outline=A(RED, s["mark"]), width=14)
        if i == 0 and s["faint"] > .02 and gone < .2:
            tag(d, (x, y - 285), "証拠が 足りない", 40, YEL, cl(s["faint"]))
    if s["open"] > .02:
        tag(pen(img), (960, 200), "捜査は 続いている", 56, YEL, s["open"])
    end(img, c, "概念図")


# ---- 年代の帯 --------------------------------------------------------------------------------------------
TL0 = dict(elep=24., man=0., volc=0., cold=0., crack=0., gap=0., both=0., q=0., bone=0., ghost=0., deer=0., usa=0., blur=0., scan=0.)


def kx(k):
    return 150 + (50 - k) / 40 * 1620


@rgb
def draw_timeline(img, t, c):
    s = state(c, TL0)
    d = tfig.bg(img, (30, 38, 52))
    y0, y1, y2 = 455, 610, 725
    if s["cold"] > .02:                                          # いちばん寒い時代(約 2 万年前)
        a = cl(s["cold"]) * (.55 + .45 * cl(s["cold"] - 1))
        d.rectangle([kx(22), 290, kx(18), 800], fill=A((90, 170, 240), .34 * a))
        tx(d, (kx(20), 690), "いちばん寒い", 34, (170, 220, 255), a)
    d.line([(kx(50), 800), (kx(10), 800)], fill=A(WHITE, .8), width=4)
    for k in (50, 40, 30, 20, 10):
        d.line([(kx(k), 788), (kx(k), 812)], fill=A(WHITE, .9), width=4)
        tx(d, (kx(k) + (20 if k == 50 else 0), 834), f"{k // 10}万年前", 30, (214, 220, 228))
    e, x = s["elep"], kx(s["elep"])
    d.rounded_rectangle([kx(50) - 40, y0 - 52, x, y0 + 52], 12, fill=A((214, 158, 70), .95))
    for i in range(12):
        xx = kx(50) + 30 + i * 118 - (t * 12) % 118
        if 120 < xx < x - 80:
            put(img, "ele", xx, y0 + 40, 74, .95, flip=True)
    d = pen(img)
    tx(d, (kx(49.5), y0 - 84), "ナウマンゾウ", 40, YEL, anchor="lm")
    d.line([(x, y0 - 90), (x, y0 + 90)], fill=A(WHITE, .95), width=6)
    if s["bone"] < .3 and s["blur"] < .3:
        r100 = int(round(e * 10)) * 100
        tx(d, (x + 14, y0 - 118), f"約{r100 // 10000}万" + (f"{r100 % 10000:,}" if r100 % 10000 else "") + "年前", 38, WHITE)
    if s["crack"] > .02:
        r = 62 * cl(s["crack"])
        for q in (-1, 1):
            d.line([(x - r, y0 - r * q), (x + r, y0 + r * q)], fill=A(RED), width=14)
    if s["q"] > .02:
        tx(d, (x + 90, y0), "？", 130, YEL, cl(s["q"]) * (.6 + .4 * pulse(c)), font=Q_FONT)
    if s["blur"] > .02:
        for i in range(9):
            xx = x + (i - 4) * 46 * cl(s["blur"]) + 10 * math.sin(t * 4 + i)
            d.line([(xx, y0 - 90), (xx, y0 + 90)], fill=A(RED, .55 * cl(s["blur"]) * (1 - abs(i - 4) / 5)), width=10)
        tx(d, (x, y0 - 128), "ここが、ちがう", 40, RED, cl(s["blur"]))
    if s["bone"] > .02:
        xx = kx(36)
        d.ellipse([xx - 15, y0 - 15, xx + 15, y0 + 15], fill=A(WHITE, s["bone"]))
        d.line([(xx, y0), (xx, y0 + 105)], fill=A(WHITE, s["bone"]), width=4)
        tx(d, (xx, y0 + 134), "見つかった、いちばん新しい骨", 34, WHITE, s["bone"])
    if s["ghost"] > .02:
        k = cl(s["ghost"])
        xa, xb = kx(36), kx(33)
        d.rounded_rectangle([xa, y0 - 52, xb, y0 + 52], 10, outline=A(YEL, k), width=5)
        for i in range(2):
            put(img, "ele", xa + 38 + i * 50, y0 + 26, 34, .35 * k + .25 * k * pulse(c), flip=True)
        d = pen(img)
        if s["ghost"] > 1.02:
            tx(d, (xb + 24, y0 + 6), "本当の最後は、このあたり", 38, YEL, cl(s["ghost"] - 1), anchor="lm")
    if s["man"] > 1:
        xm, k = kx(39), cl(s["man"] / 39)
        d.rounded_rectangle([xm, y1 - 44, kx(10) + 40, y1 + 44], 12, fill=A((206, 92, 70), .92 * k))
        for i in range(10):
            xx = xm + 60 + i * 120 + (t * 10) % 120
            if xx < kx(10):
                put(img, "man", xx, y1 + 40, 78, .9 * k, col=(255, 226, 200))
        d = pen(img)
        tx(d, (xm - 16, y1), "人間", 40, (255, 170, 150), k, anchor="rm")
    if s["both"] > .02 and e > 25:
        k = cl(s["both"])
        xa, xb = kx(38.5), kx(34)
        d.rectangle([xa, y0 - 52, xb, y1 + 44], outline=A(WHITE, k * (.6 + .4 * pulse(c))), width=6)
        tx(d, (xb + 20, y0 + 26), "いっしょにいた 4,000〜6,000年", 38, WHITE, k * cl(3 - s["both"]), anchor="lm")
    if s["usa"] > .02:
        kk = cl(s["usa"])
        xa = kx(38.5)
        d.rounded_rectangle([xa, y2 - 26, xa + 1.5 / 40 * 1620 * kk, y2 + 26], 6, fill=A(BLUE, kk))
        tx(d, (xa + 84, y2), "北アメリカ：1,500年ほど", 38, BLUE, kk, anchor="lm")
    if s["deer"] > 5:
        d.rounded_rectangle([kx(50) - 40, y2 - 36, kx(s["deer"]), y2 + 36], 10, fill=A((126, 160, 96), .95))
        put(img, "deer", kx(s["deer"]) - 70, y2 + 33, 70, 1, col=(40, 52, 26), flip=True)
        d = pen(img)
        tx(d, (kx(49.5), y2), "オオツノジカ", 36, WHITE, anchor="lm")
        if s["both"] > 2.02:
            arrow(d, (kx(39), y2 + 52), (kx(10), y2 + 52), WHITE, 6, cl(s["both"] - 2), 24)
    if s["volc"] > .02:
        xv, a = kx(29), cl(s["volc"]) * (.6 + .4 * cl(s["volc"] - 1))
        d.line([(xv, 330), (xv, 800)], fill=A((255, 130, 50), a), width=7)
        d.polygon([(xv - 62, 800), (xv - 14, 732), (xv + 14, 732), (xv + 62, 800)], fill=A((180, 90, 50), a))
        for j in range(5):
            u = (t * .4 + j / 5) % 1
            r, xx, yy = 12 + 24 * u, xv + 9 * math.sin(j + t), 725 - u * 70
            d.ellipse([xx - r, yy - r, xx + r, yy + r], fill=A((170, 160, 156), a * .8 * (1 - u)))
        tx(d, (xv + 74, 768), "巨大噴火", 36, (255, 170, 110), a, anchor="lm")
    if s["gap"] > .02 and e > 30:
        if s["gap"] <= 1.02 and s["man"] < 1 and s["volc"] < 1.5:
            k = cl(s["gap"])
            arrow(d, (kx(24), y0 + 92), (kx(24) + (kx(34) - kx(24)) * k, y0 + 92), YEL, 10, k)
            tx(d, (kx(26.2), y0 + 138), "約1万年 古い", 46, YEL, k)
        elif s["gap"] > 1.02:
            q = cl(s["gap"] - 1)
            arrow(d, (kx(34) + 8, y0 + 8), (kx(29) - 14, y0 + 8), WHITE, 8, q)
            tx(d, (kx(31.5), y0 + 50), "約5,000年 あと", 32, WHITE, q)
    if s["scan"] > .02:
        xx = kx(50 - 40 * ((t * .22) % 1))
        d.rectangle([xx - 40, 300, xx + 40, 800], fill=A(YEL, .16 * s["scan"]))
        d.line([(xx, 300), (xx, 800)], fill=A(YEL, .8 * s["scan"]), width=4)
    end(img, c, "年代は東京大学ほか（2026）・高橋啓一（2009）・内閣府の資料をもとにした図。" + ART)


# ---- 炭素14 ----------------------------------------------------------------------------------------------
CA0 = dict(left=1., mix=0., dial=0., glow=0., zoom=0.)
ORDER = np.random.default_rng(12).permutation(1000)


@rgb
def draw_carbon(img, t, c):
    s = state(c, CA0)
    d = tfig.bg(img, (28, 34, 46))
    x0, y0, st, xr = 190, 300, 25.6, 1560                       # 40 x 25 の粒
    nl, new = s["left"] * 1000, 10 * cl(s["mix"] - 1)
    for i in range(1000):
        x, y, k = x0 + (i % 40) * st, y0 + (i // 40) * st * .80, cl(nl - ORDER[i])
        d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=(58, 70, 90, 255))
        if k > .02:
            r = 9 + (2 * pulse(c, 4) if s["glow"] > .5 or nl < 40 else 0)
            d.ellipse([x - r, y - r, x + r, y + r], fill=A((120, 220, 255), k))
        q = 1000 - ORDER[i]
        if q <= math.ceil(new):
            dy = (1 - cl(new - q + 1)) * 60
            d.ellipse([x - 11, y - 11 - dy, x + 11, y + 11 - dy], fill=A(ORG), outline=A(WHITE), width=2)
    tx(d, (x0 - 10, 268), "生きていた時の量を 1,000粒 とすると", 32, (210, 218, 228), 1 - (cl(s["mix"] * 3) if s["mix"] < 1.02 else cl(2 - s["mix"])), anchor="lm")
    if .02 < s["mix"] <= 1.02:                                  # しみこむ水
        for j in range(24):
            u, x = (t * .5 + j / 24) % 1, x0 + (j * 173) % 1000
            d.ellipse([x - 7, 200 + u * 80, x + 7, 222 + u * 80], fill=A(ORG, cl(s["mix"]) * (1 - u * .4)))
    d.rounded_rectangle([xr - 260, 290, xr + 270, 800], 20, fill=(16, 20, 28, 190), outline=A(WHITE, .35), width=3)
    tx(d, (xr, 340), "残っている粒", 36, (190, 230, 255))
    tx(d, (xr, 420), f"{nl:,.0f}" + ("" if new < .5 else f" ＋ {new:.0f}"), 88, WHITE if new < .5 else ORG)
    age = -8033 * math.log(max(s["left"], 1e-3))
    if s["dial"] > .01:
        f = math.exp(-35000 / 8033)
        age = -8033 * math.log(f * (1 - .01 * s["dial"]) + .01 * cl(s["dial"]))
    a = int(round(age / 100.0)) * 100
    tx(d, (xr, 545), "見た目の年代", 36, (255, 232, 160))
    tx(d, (xr, 628), "いま" if a <= 0 else (f"{a // 10000}万" if a >= 10000 else "") + (f"{a % 10000:,}" if a % 10000 else "") + "年前", 62, YEL)
    if s["dial"] > .3:
        tx(d, (xr, 728), "本当は 3万5,000年前", 38, RED, cl(s["dial"]))
    end(img, c, "図：炭素14の減り方（8,033年）から自分で計算")


# ---- ふるい ----------------------------------------------------------------------------------------------
SI0 = dict(p=0., bag=0., dirt=0., out=0., zoom=0.)
KINDS = (((226, 200, 150), "ゾウ"), ((176, 206, 150), "オオツノジカ"), ((160, 190, 226), "別のシカ"))


def _bag(img, d, s, t, c):
    """3 種類の骨のまぜこぜ → いまは、ひとかけら。bag 0 ゾウだけ、1 ほかの骨も、2 まざる、0.1 ひとかけら(後ろの行)。"""
    late = any(f["k"] == "m" and f["st"].get("bag") == .1 and c.t >= c.when(f) for f in c.seg["fx"])
    few = cl((2 - s["bag"]) / 1.9) if late else 0
    mix = 1 if late else kit.ease(cl(s["bag"] - 1))
    rng = np.random.default_rng(2)
    for i, (col, n) in enumerate(KINDS):
        k = 1 if i == 0 or late else cl(s["bag"] * 2 - i * .5)
        for j in range(7):
            hx, hy = 420 + i * 540 + rng.normal(0, 70), 380 + rng.normal(0, 40)
            x, y = lerp((hx, hy), (960 + rng.normal(0, 190), 680 + rng.normal(0, 40)), mix)
            bone(d, x, y, 130, rng.uniform(0, 3), col, k * (1 - few), 24)
        tx(d, (420 + i * 540, 260), n, 46, col, k * (1 - mix))
    d.arc([600, 480, 1320, 850], 0, 180, fill=A(WHITE, .8 * (1 - few)), width=12)
    if few > .02:
        bone(d, 960, 500, 90, -.4, KINDS[0][0], few, 24)
        tx(d, (960, 660), "いまは、ひとかけらで足りる", 48, WHITE, few * cl(1 - s["dirt"]))
    if s["dirt"] > .02:
        for j in range(34):
            u, r = j * .85 + t * .3, 60 + (j * 37) % 120
            x, y = 960 + r * 1.5 * math.cos(u), 500 + r * math.sin(u)
            d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=A(ORG, cl(s["dirt"]) * .9))
        tx(d, (960, 740), "しみこんだ、よごれ", 56, ORG, cl(s["dirt"]))


@rgb
def draw_sieve(img, t, c):
    s = state(c, SI0)
    d = tfig.bg(img, (34, 38, 46))
    if "bag" in c.seg["scene"]["st"]:
        _bag(img, d, s, t, c)
        return end(img, c, "概念図")
    if s["out"] > .01:                                          # 前の数字と測り直しの比べ
        k, base = cl(s["out"]), 770
        d.line([(520, base), (1400, base)], fill=A(WHITE, .6), width=3)
        for x, v, n, col in ((720, 27.0, "前の測り方", (150, 160, 176)), (1200, 35.3, "新しい測り方", YEL)):
            h = v * 12.2 * (k if x > 800 else 1)
            d.rounded_rectangle([x - 110, base - h, x + 110, base], 10, fill=A(col, .92))
            tx(d, (x, base + 40), n, 40, WHITE)
        d.line([(720, base - 27 * 12.2), (1330, base - 27 * 12.2)], fill=A(WHITE, .5 * k), width=4)
        arrow(d, (1375, base - 27 * 12.2), (1375, base - 35.3 * 12.2), RED, 10, k)
        tx(d, (1410, base - 31 * 12.2), "古くなった", 40, RED, k, anchor="lm")
        return end(img, c, "Kusaka ほか（2026）の値をもとにした、平均の比べの図")
    ym, p, T = 560, s["p"], c.seg["start"] + t
    rng = np.random.default_rng(4)
    d.polygon([(380, 300), (1540, 300), (1420, 800), (500, 800)], fill=(70, 90, 116, 90), outline=A(WHITE, .4))
    for i in range(16):                                         # 長いひも: 上に残る
        x, y = rng.uniform(520, 1400), rng.uniform(340, 480)
        y += (ym - 60 - y) * .8 * cl(p * 1.6)
        d.line([(x - 80 + j * 16, y + 16 * math.sin(j * .9 + i + T * 1.4)) for j in range(11)], fill=(255, 222, 120, 255), width=9, joint="curve")
    for i in range(150):                                        # 短い切れはしと、よごれ: 下へ
        x, y, v, yb = rng.uniform(470, 1450), rng.uniform(330, 500), rng.uniform(.6, 1.4), rng.uniform(690, 785)
        y = min(y + max(0, p - .25) * 700 * v, yb) + 3 * math.sin(T * 2 + i)
        x = 960 + (x - 960) * (1 - .06 * (y > ym))
        if i % 3 == 0:
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=A(ORG))
        else:
            d.line([(x - 9, y), (x + 9, y + 5 * math.sin(i + T))], fill=(150, 200, 235, 255), width=6)
    k = cl(p * 4)
    for x in range(446, 1480, 22):
        d.line([(x, ym), (x + 12, ym)], fill=A(WHITE, k), width=9)
    tx(d, (1580, ym), "ふるい", 42, WHITE, k, anchor="lm")
    tx(d, (200, 420), "長いひも", 42, (255, 222, 120), cl(p * 3 - 1))
    tx(d, (225, 740), "切れはし・よごれ", 40, ORG, cl(p * 4 - 3))
    end(img, c, "概念図")


# ---- 石器の比べ ------------------------------------------------------------------------------------------
TO0 = dict(p=0., arrow=0., elep=0., spear=0.)
TRAP = [(-34, -46), (30, -52), (52, 40), (20, 56), (-22, 54), (-50, 36)]
BLADE = [(0, -170), (26, -120), (42, -40), (40, 60), (22, 130), (-20, 132), (-40, 60), (-42, -40), (-24, -120)]


def stone(d, pts, cx, cy, k, a=1.0):
    q = [(cx + x * k, cy + y * k) for x, y in pts]
    m = (sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q))
    d.polygon(q, fill=A((92, 104, 116), a))
    for i, v in enumerate(q):
        g = 74 + 26 * (i * 7 % 5)
        d.polygon([v, q[(i + 1) % len(q)], lerp(m, v, .25)], fill=A((g + 20, g + 32, g + 44), a))
    d.line(q + [q[0]], fill=A((222, 230, 238), a), width=3)


@rgb
def draw_tool(img, t, c):
    s = state(c, TO0)
    tfig.bg(img, (44, 42, 40))
    e, sp = cl(s["elep"]), cl(s["spear"])
    put(img, "ele", 1300 - t * 2, 850, 600, e)
    d = pen(img)
    far = max(e, sp)
    xs, y = 960 - 560 * far, 500
    k = (1.1 + 2.1 * cl(s["p"] / .6)) * (1 - .45 * far) * (1 - .35 * cl(s["arrow"]))
    if s["arrow"] > .01:                                        # 矢の先に
        a, g = cl(s["arrow"]), k ** .5
        d.line([(xs, y + 40 * k), (xs, 850)], fill=A((150, 110, 66), a), width=int(9 * g + 6))
        for j in range(4):
            d.line([(xs - 14 * g, y + 48 * k + j * 11), (xs + 14 * g, y + 52 * k + j * 11)], fill=A((226, 214, 190), a), width=5)
    stone(d, TRAP, xs, y, k)
    tx(d, (xs, y - 92 * k), "台形の、小さな石器", 42, WHITE, cl(s["p"] * 3 - 1))
    if sp > .01:
        d.line([(1240, 640), (1240, 850)], fill=A((150, 110, 66), sp), width=24)
        stone(d, BLADE, 1240, 480, 1.35, sp)
        tx(d, (1370, 420), "大きな槍先", 48, YEL, sp, anchor="lm")
        tx(d, (1370, 486), "ゾウが消えたころに広まる", 34, WHITE, sp, anchor="lm")
    end(img, c, "形と大きさは、しくみを見せる概念図" + ("。" + ART if e > .01 else ""))


# ---- 気候の線 --------------------------------------------------------------------------------------------
CL0 = dict(t=50., shake=0.)


def temp(k):
    """k 千年前の、寒い・暖かいの形(数値ではなく、くり返しの形だけの概念図。急に暖かく、ゆっくり寒く)。"""
    v = 0
    for c0, h, w in ((49, .8, .9), (46.5, 1.0, 1.4), (43.2, .6, .7), (41.2, .55, .6), (38.2, 1.0, 1.1), (35.4, .62, .55), (33.7, .66, .6), (32.4, .55, .5), (28.8, .3, .4), (27.6, .3, .3)):
        u = k - c0
        v += h * math.exp(-(u / (w * (.35 if u > 0 else 1.0))) ** 2)
    return v - .35 * cl((36 - k) / 14)


@rgb
def draw_climate(img, t, c):
    s = state(c, CL0)
    d = tfig.bg(img, (26, 34, 50))
    X = lambda k: 170 + (50 - k) / 22 * 1580   # noqa: E731  5 万〜2.8 万年前
    Y = lambda v: 620 - v * 230                # noqa: E731
    now = max(min(s["t"], 50 - 1.6 * t) if s["t"] > 34 else s["t"] - .25 * min(t, 14), 28.6)
    pts = [(X(k), Y(temp(k))) for k in np.arange(50, now, -.06)]
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        d.rectangle([xa, ya, xb + 1, 780], fill=A(lerp((70, 130, 220), (240, 140, 70), cl((620 - ya) / 190)), .38))
    for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
        d.line([(xa, ya), (xb, yb)], fill=A(lerp((120, 190, 255), (255, 180, 90), cl((620 - ya) / 190))), width=9)
    if pts:
        (x, y), r = pts[-1], 14 + 4 * pulse(c, 5)
        d.ellipse([x - r, y - r, x + r, y + r], fill=A(WHITE))
        put(img, "ele", x - 10, y - 22, 120, 1 if now > 34 else cl((now - 31.5) / 2.5), flip=True)
        d = pen(img)
    d.line([(150, 786), (1780, 786)], fill=A(WHITE, .8), width=3)
    for k in (50, 45, 40, 35, 30):
        tx(d, (X(k), 826), f"{k / 10:g}万年前", 32, (214, 220, 228))
    tx(d, (92, 400), "暖かい", 32, (255, 180, 90))
    tx(d, (92, 720), "寒い", 32, (120, 190, 255))
    k = cl((35.2 - now) * 1.5)
    if k > .01:
        d.rectangle([X(35), 280, X(33), 786], fill=A(RED, .16 * k), outline=A(RED, .9 * k), width=4)
        tx(d, (X(34), 752), "ゾウが消えた", 30, WHITE, k)
    if s["shake"] > .02:
        for i, kk in enumerate((38.2, 35.4, 33.7, 32.4)):
            x, y, r = X(kk), Y(temp(kk)), 22 + 6 * math.sin(t * 5 + i)
            d.ellipse([x - r, y - r, x + r, y + r], outline=A(YEL, s["shake"]), width=6)
    end(img, c, "くり返しの形を見せる概念図（Kusaka ほか 2026 の図をもとに作成。高さは数値ではない）。" + ART)


# ---- 北海道 ----------------------------------------------------------------------------------------------
@lru_cache(maxsize=1)
def hbase():
    g, _ = kit._area((138.5, 40.6, 147.5, 46.4), ())
    s = dict(kit.MAP0, w=640.0, ex=90 / 1900, dim=.1)
    s["x"], s["y"] = g.geo(142.9, 43.35)
    return kit.relief(g, s, 0, [], {})


HO0 = dict(view=0., mam=0., side=0., line=0.)


@rgb
def draw_hokkaido(img, t, c):
    s = state(c, HO0)
    a, v = hbase()
    a = a.astype(np.float32)
    b = 450 - 150 * s["line"]                                    # 境目の y(＋で北へ)
    x = np.arange(W, dtype=np.float32)
    yb = b + 34 * np.sin(x / 210 + t * .4) + 14 * np.sin(x / 80)
    side = cl(s["side"])
    if side > .02:
        k = np.clip((np.arange(H, dtype=np.float32)[:, None] - yb[None]) / 26 + .5, 0, 1)[..., None]
        a = a * (1 - .3 * side) + (np.array([150, 200, 250], np.float32) * (1 - k) + np.array([90, 180, 80], np.float32) * k) * .3 * side
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    if side > .02:
        d.line([(i, float(yb[i])) for i in range(0, W, 24)] + [(W - 1, float(yb[-1]))], fill=A(WHITE, side), width=7)
    if s["view"] > .02 and s["mam"] < .1:
        px, py = v.px(143.3, 42.55)
        r = 26 + 10 * pulse(c)
        d.ellipse([px - r, py - r, px + r, py + r], outline=A(RED, cl(s["view"])), width=8)
        tag(d, (px + 190, py + 70), "十勝の 忠類", 42, WHITE, cl(s["view"]))
    if s["mam"] > .02:
        k = cl(s["mam"])
        put(img, "mam", 1180 + 14 * math.sin(t * .6), max(min(b - 20, 480), 350), 210 + 30 * cl(s["mam"] - 1), k, col=(120, 78, 50))
        d = pen(img)
        tx(d, (1370, max(min(b - 110, 390), 250)), "マンモス", 44, WHITE, side, anchor="lm")
    if s["side"] > 1.02:
        k = cl(s["side"] - 1)
        yn = min(max(b + 270, 640), 830)
        put(img, "ele", 760 + 14 * math.sin(t * .6 + 2), yn, 230, k)
        tx(pen(img), (960, yn - 90), "ナウマンゾウ", 44, YEL, k, anchor="lm")
    end(img, c, "動く向きを見せる概念図。地図: NASA Blue Marble。" + ART)


# ---- 1969 年の道路工事 -----------------------------------------------------------------------------------
@lru_cache(maxsize=4)
def tooth(h):
    """ゾウの奥歯を横から見た形: うすい板がすきまなくならび、下は 1 つの大きな根。上のかむ面だけ、ふちが白く波うつ。"""
    w, k = int(h * 1.45), 2
    W_, H_ = w * k, h * k
    x, y = np.meshgrid(np.linspace(0, 1, W_, dtype=np.float32), np.linspace(0, 1, H_, dtype=np.float32))
    top = .16 + .10 * (x - .45) ** 2 * 4 + .012 * np.sin(x * 78)
    low = .93 - .55 * np.clip(x - .52, 0, 1) - .9 * np.clip(.12 - x, 0, 1)
    side = np.clip(np.minimum(x - .03, .97 - x) / .05, 0, 1) ** .5
    mid = (top + low) / 2
    a = np.clip((np.minimum(y - (mid + (top - mid) * side), (mid + (low - mid) * side) - y)) * H_ / 3, 0, 1)
    u = (x - .10 * (y - .3)) * 12.5                              # 板の番号
    line = np.clip(1 - np.abs(u - np.round(u)) / .10, 0, 1) * (1 - np.clip((y - .60) / .16, 0, 1))
    n = np.resize(kit._vnoise(H_, W_, 26 * k, 26 * k, 5), (H_, W_)) * .09 + np.resize(kit._vnoise(H_, W_, 5 * k, 5 * k, 6), (H_, W_)) * .05
    root = np.clip((y - .58) / .14, 0, 1)
    col = np.array([172, 132, 88], np.float32) * (1 - root[..., None]) + np.array([128, 94, 64], np.float32) * root[..., None]
    lit = (1.12 - .42 * y + .10 * np.cos(u * 6.283)) * (1 + n) * (.72 + .28 * side)
    col = col * lit[..., None] * (1 - .45 * line[..., None])
    rim = np.clip(1 - (y - top) / .055, 0, 1) * (.55 + .45 * np.cos(u * 6.283))
    col = col * (1 - .75 * rim[..., None]) + np.array([240, 226, 194], np.float32) * .75 * rim[..., None]
    im = np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8)
    return Image.fromarray(im, "RGBA").resize((w, h), Image.LANCZOS)


RO0 = dict(hit=0., boy=0., book=0., tooth=0., shift=0.)
STRATA = ((0, (150, 122, 84)), (170, (58, 46, 40)), (215, (140, 116, 84)), (330, (56, 44, 38)), (372, (132, 110, 82)), (470, (50, 40, 34)), (560, (120, 104, 84)))


@lru_cache(maxsize=1)
def cutting():
    """右にがけ、左に道。泥炭の層が 3 枚。"""
    a = tfig.sky().copy()
    x, yy = np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32)[:, None]
    cliff = 660 - 420 * np.clip((x - 980) / 150, 0, 1)
    for off, col in STRATA:
        k = (np.clip((yy - np.maximum(cliff, 240 + off)) / 2, 0, 1) * (yy >= cliff))[..., None]
        a = a * (1 - k) + tfig.tex(col, 3 + off % 5, 40, .22) * k
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def _book(img, t):
    d = tfig.bg(img, (92, 74, 56))
    d.rounded_rectangle([420, 230, 1500, 830], 12, fill=(60, 74, 104, 255))
    for x0, x1 in ((440, 958), (962, 1480)):
        d.rectangle([x0, 242, x1, 818], fill=(244, 238, 224, 255))
    for i in range(11):
        d.line([(490, 310 + i * 42), (890 - (i * 53) % 140, 310 + i * 42)], fill=(150, 146, 140, 255), width=7)
    d.rectangle([1010, 290, 1436, 620], fill=(206, 214, 210, 255), outline=(120, 116, 108, 255), width=3)
    put(img, "ele", 1224, 604, 250 + min(t, 6) * 4)
    d = pen(img)
    for i in range(3):
        d.line([(1020, 680 + i * 42), (1420 - i * 60, 680 + i * 42)], fill=(150, 146, 140, 255), width=7)


@rgb
def draw_road(img, t, c):
    s = state(c, RO0)
    if s["book"] > .4 and s["tooth"] < .02:                       # 教科書
        _book(img, t - 6 if t > 6 else 0)
        return end(img, c, "想像図。" + ART)
    img.paste(cutting(), (0, 0))
    d = pen(img)
    d.polygon([(0, 640), (980, 640), (980, 664), (0, 664)], fill=(170, 158, 140, 255))
    tx(d, (260, 600), "農道の工事", 40, WHITE)
    tx(d, (1500, 430), "泥炭の層", 34, (230, 214, 190))
    xt, yt = 760, 760
    paste(img, tooth(120), xt - 87, yt - 66)
    d = pen(img)
    if s["tooth"] < .3 and s["shift"] < .02:                     # 側溝と、ツルハシ
        d.polygon([(660, 664), (860, 664), (840, 716), (680, 716)], fill=(60, 48, 40, 255))
        u = .5 + .5 * math.cos(t * 2.6) if s["hit"] < .5 else 0
        px, py, hx, hy = 1010, 470 - 40 * u, xt + 20, yt - 90 - 190 * u
        d.line([(px, py), (hx, hy)], fill=(150, 108, 64, 255), width=20)
        d.line([(hx - 40, hy + 62), (hx - 22, hy + 6), (hx + 26, hy - 26), (hx + 84, hy - 32)], fill=(120, 128, 138, 255), width=22, joint="curve")
    if s["hit"] > .02 and s["shift"] < .02:
        k = cl(s["hit"])
        for i in range(9):
            u, r1 = i * .7, 66 + 50 * k * (.7 + .3 * pulse(c, 7))
            d.line([(xt + 112 * math.cos(u), yt - 6 + 66 * math.sin(u)), (xt + r1 * 1.7 * math.cos(u), yt - 6 + r1 * math.sin(u))], fill=A(YEL, k), width=7)
    if s["boy"] > .02 and s["tooth"] < .02:
        tag(d, (420, 380), "測量を手伝う少年", 52, YEL, cl(s["boy"]))
        arrow(d, (540, 426), (xt - 90, yt - 120), YEL, 9, cl(s["boy"]))
    if s["tooth"] > .02:
        b, k = tooth(400), cl(s["tooth"])
        img.paste(Image.blend(img.copy(), Image.new("RGB", (W, H), (18, 20, 26)), .72 * k))
        paste(img, b, 960 - b.width / 2, 350, k)
        d = pen(img)
    if s["shift"] > .02:
        k = cl(s["shift"])
        for x in (xt - 20, xt - 190):
            d.line([(x, 640), (x, 850)], fill=A(RED if x < xt - 50 else WHITE, k), width=6)
        arrow(d, (xt - 20, 700), (xt - 20 - 170 * k, 700), RED, 9, k)
        tx(d, (xt - 100, 520), "1m ずれたら、気づかない", 48, YEL, k)
    end(img, c, "地質ニュース（1970）の記録をもとにした想像図")


# ---- 野尻湖 ----------------------------------------------------------------------------------------------
NO0 = dict(view=1., item=0., dig=0., people=0., bones=0., tools=0., scatter=0., light=0., scene=0., core=0., shake=0.)
IVORY = (236, 220, 184)


@lru_cache(maxsize=1)
def bed():
    a = tfig.tex((124, 104, 80), 13, 50, .3) * np.linspace(1.12, .8, H, dtype=np.float32)[:, None, None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def tusk(d, x, y, r, a0, a1, a, w=30):
    for i in range(60):
        u, q = math.radians(a0 + (a1 - a0) * i / 60), w * (1 - .75 * i / 60) / 2 + 3
        d.ellipse([x + r * math.cos(u) - q, y + r * .7 * math.sin(u) - q, x + r * math.cos(u) + q, y + r * .7 * math.sin(u) + q], fill=A((246, 234, 204), a))


def small_tree(d, x, y, h, leaf, a):
    d.rectangle([x - 8, y - h * .4, x + 8, y], fill=A((110, 82, 60), a))
    if leaf:
        for i in range(16):
            u, r = i * 2.4, h * .17
            xx, yy = x + h * .2 * math.cos(u) * (i % 4) / 3, y - h * .66 + h * .2 * math.sin(u) * (i % 4) / 3
            d.ellipse([xx - r, yy - r, xx + r, yy + r], fill=A((150 + i % 3 * 22, 150, 60), a))
    else:
        for i in range(6):
            w, yy = h * .24 * (1 - i / 7), y - h * (.15 + .13 * i)
            d.polygon([(x - w, yy), (x, yy - h * .27), (x + w, yy)], fill=A((56 + i * 8, 116 + i * 8, 100), a))


def _core(img, s, c):
    """湖の泥の筒と花粉。core 1 筒、2 寒い木、3 暖かい木、4 くり返しの線。"""
    d = tfig.bg(img, (30, 44, 60))
    x0, x1, y0, y1, n, k = 420, 620, 260, 800, 12, cl(s["core"])
    rng = np.random.default_rng(6)
    d.rounded_rectangle([x0 - 14, y0 - 14, x1 + 14, y1 + 14], 24, fill=A((200, 210, 220), .35 * k))
    for i in range(n):
        ya, yb = y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 1) / n
        d.rectangle([x0, ya, x1, yb], fill=A(lerp((112, 92, 70), (96, 128, 160) if i % 2 == 0 else (176, 128, 60), cl(s["core"] - 1.2)), k))
        for _ in range(16):
            px, py = rng.uniform(x0 + 8, x1 - 8), rng.uniform(ya + 4, yb - 4)
            d.ellipse([px - 4, py - 4, px + 4, py + 4], fill=A((240, 226, 150), .7 * k))
    for j, (x, leaf, lab, col) in enumerate(((900, False, "寒さに強い木", (150, 205, 250)), (1300, True, "暖かさを好む木", (245, 190, 100)))):
        a = cl(s["core"] - 1 - j)
        if a > .02:
            small_tree(d, x, 520, 230, leaf, a)
            tx(d, (x, 566), lab, 40, col, a)
    a = cl(s["core"] - 3)
    if a > .05:
        pts = [(760 + i * 14, 720 - 50 * math.sin(i / 60 * n * math.pi - 1.57)) for i in range(int(61 * a))]
        d.line(pts, fill=A(YEL), width=9, joint="curve")
        tx(d, (1190, 632), "寒い・暖かいの、くり返し", 38, YEL, a)
    if s["bones"] > .02:
        bone(d, 230, 700, 190, .4, IVORY, s["bones"], 34)
        tusk(d, 230, 480, 120, 200, 330, s["bones"], 30)
    end(img, c, "花粉の記録のしくみを見せる概念図（Kusaka ほか 2026 をもとに作成）")


@rgb
def draw_nojiri(img, t, c):
    s = state(c, NO0)
    if s["core"] > .05:
        return _core(img, s, c)
    img.paste(bed(), (0, 0))
    d = pen(img)
    it, z = s["item"], 420
    if .02 < it <= 2.02 and s["dig"] < .02:                     # 拾ったかたまり → 歯
        b = tooth(z)
        lump = Image.new("RGBA", b.size, (96, 84, 70, 255))
        lump.putalpha(b.getchannel("A"))
        paste(img, lump, 960 - b.width / 2, 330, cl(it) * cl((2 - it) * 2))
        paste(img, b, 960 - b.width / 2, 330, cl(it - 1))
        return end(img, c, "ゾウの奥歯の形を見せる想像図")
    for i in range(1, 5):                                       # 発掘の区画の糸
        d.line([(i * 384, 250), (i * 384 + (i - 2.5) * 90, 1000)], fill=A(WHITE, .35), width=3)
    for y in (400, 620):
        d.line([(0, y), (W, y)], fill=A(WHITE, .35), width=3)
    b, sc = cl(s["bones"]), s["scatter"]
    dim = 1 - .62 * max(cl(s["tools"]), cl(it - 2)) * (1 - cl(sc))      # 道具を見せるあいだ、骨は薄く
    if b > .02:
        for i, (x, y, ln, u, w) in enumerate(((420, 520, 260, .3, 40), (760, 700, 220, 2.4, 36), (1420, 560, 280, 2.8, 42), (1130, 760, 170, .9, 30), (640, 360, 150, 1.7, 26), (1600, 740, 190, .4, 32))):
            k = cl(b * 1.7 - i * .15)
            x, y = x + 40 * sc * math.sin(i * 2), y + 26 * sc * math.cos(i * 3)
            d.ellipse([x - ln * .6, y - 30, x + ln * .6, y + 44], fill=(60, 46, 34, int(90 * k)))
            bone(d, x, y, ln, u + sc * .5 * math.sin(i), IVORY, k * dim, w)
        tusk(d, 1020, 560, 240, 190, 350, cl(b * 1.7 - .6) * dim, 46)
        if sc > .02:
            for x, y in ((420, 520), (1420, 560), (760, 700)):
                r = 150 + 8 * pulse(c)
                d.ellipse([x - r, y - r * .62, x + r, y + r * .62], outline=A(YEL, sc), width=6)
    if s["people"] > .02 and it < 2.5:
        m = 5 if s["people"] < 1.3 else 14
        for i in range(m):
            k = cl(s["people"] * m / (2 if m > 5 else 1) - i) * (1 - cl(s["bones"] * 1.4))
            x, y, h = 170 + i * (1580 / (m - 1)), 470 + (i * 97) % 330, 210 if m == 5 else 160
            d.ellipse([x - 60, y - 14, x + 60, y + 14], fill=(30, 22, 16, int(90 * k)))
            put(img, "man", x, y, h, k, col=((70, 110, 160), (170, 80, 70), (80, 130, 90), (180, 140, 60))[i % 4], flip=bool(i % 2))
            d = pen(img)
            d.pieslice([x - h * .11, y - h * 1.05, x + h * .11, y - h * .82], 180, 360, fill=A((250, 206, 60), k))
    k = max(cl(s["tools"]), cl(it - 2)) * (1 - cl(s["scene"] * 2))
    if k > .02:
        k *= 1 - cl(sc)
        on = lambda n: k * (1 if it < 2.5 else (1 if abs(it - n) < .55 else .35))   # noqa: E731
        a = on(3)                                               # 木の槍
        d.line([(300, 700), (980, 480)], fill=A((44, 30, 20), a * .5), width=34)
        d.line([(296, 690), (960, 476)], fill=A((168, 116, 64), a), width=24)
        d.polygon([(950, 466), (1060, 442), (966, 492)], fill=A((190, 138, 82), a))
        a = on(4)                                               # 骨のナタ
        d.polygon([(1180, 420), (1330, 380), (1400, 470), (1300, 590), (1210, 560)], fill=A(IVORY, a), outline=A((120, 96, 66), a))
        d.line([(1330, 384), (1398, 470), (1302, 586)], fill=A((255, 250, 232), a), width=8)
        tag(d, (1290, 330), "骨のナタ", 46, YEL, a * cl(it - 3))
        a = on(5)                                               # 皮はぎ
        d.polygon([(1500, 620), (1690, 590), (1730, 660), (1560, 720)], fill=A((222, 204, 166), a), outline=A((120, 96, 66), a))
        tag(d, (1610, 540), "皮をはぐ道具", 46, YEL, a * cl(it - 4))
    if s["light"] > .02:
        r = 330 + 14 * pulse(c)
        d.ellipse([1130 - r * 1.3, 570 - r * .8, 1130 + r * 1.3, 570 + r * .8], outline=A(YEL, s["light"]), width=8)
    if s["scene"] > .02:                                        # 狩りの場の想像(夕方)
        k = cl(s["scene"])
        img.paste(bed(), (0, 0)) if k > .98 else None
        img.paste(Image.blend(img.copy(), Image.new("RGB", (W, H), (20, 14, 26)), .62 * k))
        put(img, "ele", 1240 - t * 2, 850, 520, k, dark=.85)
        for i in range(4):
            x = 230 + i * 95 + t * 3
            put(img, "man", x, 850 - i % 2 * 26, 230, k, col=(150, 104, 76))
            pen(img).line([(x + 40, 590), (x + 150, 760)], fill=A((180, 130, 80), k), width=7)
        tag(pen(img), (960, 250), "野尻湖ナウマンゾウ博物館の見方", 44, WHITE, cl(s["scene"] - 1))
    end(img, c, "野尻湖ナウマンゾウ博物館の説明をもとにした想像図" + ("。" + ART if s["scene"] > .02 else ""))


# ---- 家系 ------------------------------------------------------------------------------------------------
@rgb
def draw_tree(img, t, c):
    s = state(c, dict(p=0.))
    d = tfig.bg(img, (38, 44, 40))
    X = lambda k: 230 + (110 - k) / 110 * 1250   # noqa: E731  万年前
    y0, ya, yb, xs = 550, 400, 700, X(105)
    d.line([(X(110), 800), (X(0), 800)], fill=A(WHITE, .6), width=3)
    for k in (100, 50, 0):
        tx(d, (X(k), 834), f"{k}万年前" if k else "いま", 32, (214, 220, 228))
    e = 110 - 110 * cl(s["p"] * 1.25)
    d.line([(X(110) - 60, y0), (min(X(e), xs), y0)], fill=(220, 200, 160, 255), width=18)
    if e < 105:
        for y, col, stop in ((ya, YEL, 3.4), (yb, (160, 190, 220), 45)):
            x1 = X(max(e, stop))
            d.line([(xs, y0), (min(xs + 60, x1), y0 + (y - y0) * cl((x1 - xs) / 60))], fill=A(col), width=16)
            if x1 > xs + 60:
                d.line([(xs + 60, y), (x1, y)], fill=A(col), width=16)
        d.ellipse([xs - 16, y0 - 16, xs + 16, y0 + 16], fill=A(WHITE))
        tx(d, (X(70), ya - 44), "日本へ来た系統", 40, YEL, cl((95 - e) / 20))
        tx(d, (X(78), yb + 48), "大陸の古い型", 40, (190, 212, 236), cl((95 - e) / 20))
    if e < 45:
        k = cl((45 - e) / 12)
        d.line([(X(45), yb - 34), (X(45), yb + 34)], fill=A(RED, k), width=10)
        d.line([(X(45) + 30, yb), (X(max(e, 2)), yb)], fill=A((230, 120, 90), k), width=16)
        tx(d, (X(24), yb - 46), "新しい型に 入れかわる", 40, (250, 160, 130), k)
    put(img, "ele", X(12) + 270, ya + 110, 240, cl((40 - e) / 25))
    end(img, c, "山梨大学ほか（2025）をもとにした図。" + ART)
