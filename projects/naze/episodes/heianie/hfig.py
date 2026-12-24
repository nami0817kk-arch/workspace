"""平安の家の回の図。bank 川岸のがけと、うまった家／field 土の中の家(灰・泥・流れ)／mono 出てきた物と下駄／kuru 立ったまま残った建物と年輪／
tl 800〜1850年の線／erupt 湖の火山の断面／sun 京都の空／doc 古い紙／valley 盆地とせまい谷の断面。scene.py の終わりから読む。"""
import math
import sys
from functools import lru_cache

import cv2
import numpy as np
import tfig
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, rgb, tag, tx
from naze import kit
from PIL import Image, ImageDraw

_s = sys.modules["scene"]                                         # 読みかけの scene.py
S, pen, pulse = _s.S, _s.pen, _s.pulse
end = tfig.end
QF = "meiryob.ttc"
X_ = np.arange(W, dtype=np.float32)
Y_ = np.arange(H, dtype=np.float32)[:, None]
SOIL, GREY, ASH, THATCH, WOOD = (118, 94, 70), (150, 146, 138), (226, 178, 104), (150, 122, 74), (140, 98, 60)


@lru_cache(maxsize=8)
def soil(col, seed):
    """層のある土。"""
    n = kit._vnoise(H, W, 300, 24, seed)
    a = np.array(col, np.float32) * (1 + .07 * np.sin(Y_ / 9 + n * 2) + .08 * kit._vnoise(H, W, 14, 8, seed + 1))[..., None]
    return a.astype(np.float32)


@lru_cache(maxsize=4)
def hills(dusk=0):
    a = tfig.sky(0).copy()
    if dusk:
        yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
        a = np.broadcast_to(np.array([66, 74, 104], np.float32) * (1 - yy) + np.array([232, 168, 120], np.float32) * yy, (H, W, 3)).copy()
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for y0, amp, sd, col in ((330, 110, 1, (124, 146, 158)), (390, 80, 2, (88, 120, 108)), (440, 44, 3, (70, 104, 74))):
        col = tuple(int(v * (.66 if dusk else 1)) for v in col)
        d.polygon([(x, y0 - amp * abs(math.sin(x / (260 + 60 * sd) + sd)) - 14 * math.sin(x / 60 + sd)) for x in range(-20, W + 40, 20)] + [(W + 40, H), (-20, H)], fill=col)
    return np.asarray(im).astype(np.float32)


@lru_cache(maxsize=16)
def _loop(sx, sy, seed):
    n = kit._vnoise(H, W, sx, sy, seed)
    n = np.concatenate([n, n[:, ::-1]], 1)
    return np.concatenate([n, n[::-1]], 0)


def drift(sx, sy, seed, dx=0.0, dy=0.0):
    """継ぎ目の無い、流れるむら。"""
    a = _loop(sx, sy, seed)
    return np.roll(a, (int(dy) % (2 * H), int(dx) % (2 * W)), (0, 1))[:H, :W]


def show(img, a):
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    return pen(img)


def plain(d, xy, s, size=40, col=WHITE, a=1.0):
    """いま話していない札。見た目は tag と同じで、点検の「同時に 3 つまで」には数えない。"""
    if a < .02:
        return
    from naze import stage as sg
    f = sg.F("YuGothB.ttc", int(size))
    l, t, r, b = d.textbbox(xy, s, font=f, anchor="mm")
    d.rounded_rectangle([l - 18, t - 12, r + 18, b + 12], 10, fill=A((14, 18, 24), a * .5), outline=A(col, a * .45), width=2)
    d.text(xy, s, font=f, fill=A(col, a * .75), anchor="mm")


def quest(d, c, k, xy=(960, 470), size=200):
    if k > .02:
        tx(d, xy, "？", size, YEL, cl(k) * (.65 + .35 * pulse(c)), font=QF)


def thatch(d, x, y, half, hgt, a=1.0, dark=1.0):
    """かやぶきの屋根(三角)。(x, y) は軒の高さの真ん中。"""
    col = tuple(int(v * dark) for v in THATCH)
    d.polygon([(x - half, y), (x, y - hgt), (x + half, y)], fill=A(col, a))
    for i in range(1, 9):
        u = i / 9
        for q in (-1, 1):
            d.line([(x + q * half * u, y - hgt * (1 - u)), (x + q * half * u * .55, y)], fill=A(tuple(int(v * .78) for v in col), a), width=3)
    d.line([(x - half, y), (x, y - hgt), (x + half, y)], fill=A(tuple(int(v * .55) for v in col), a), width=7, joint="curve")


def man(d, x, y, h, a=1.0, col=(40, 44, 54)):
    """笠の旅人(影)。"""
    if a < .02:
        return
    d.ellipse([x - h * .07, y - h * .93, x + h * .07, y - h * .79], fill=A(col, a))
    d.polygon([(x - h * .17, y - h * .86), (x, y - h * 1.0), (x + h * .17, y - h * .86)], fill=A((170, 140, 80), a))
    d.polygon([(x - h * .10, y - h * .78), (x + h * .10, y - h * .78), (x + h * .15, y - h * .22), (x - h * .15, y - h * .22)], fill=A(col, a))
    for q in (-1, 1):
        d.line([(x + q * h * .05, y - h * .24), (x + q * h * .07, y)], fill=A(col, a), width=max(3, int(h * .05)))
    d.line([(x + h * .2, y - h * .8), (x + h * .24, y)], fill=A((120, 90, 60), a), width=max(3, int(h * .03)))


# ---- 川岸のがけ ------------------------------------------------------------------------------------------
@rgb
def draw_bank(img, t, c):
    s = S(c)
    col, wat, rain = cl(s["col"]), cl(s["water"]), cl(s["rain"])
    top, bx = 300.0, 1420 - 300 * col                            # 野原の高さ・がけの端
    a = hills().copy() * (1 - .32 * rain)
    edge = bx + 16 * np.sin(Y_[:, 0] / 38) + 10 * np.sin(Y_[:, 0] / 13) + np.clip(Y_[:, 0] - top, 0, 900) * .10
    g = top + 6 * np.sin(X_ / 80)
    land = (Y_ >= g[None]) & (X_[None] <= edge[:, None])
    a = np.where(land[..., None], soil(SOIL, 3) * (1 - .2 * rain), a)
    grass = land & (Y_ < g[None] + 16)
    a = np.where(grass[..., None], np.array([98, 138, 62], np.float32), a)
    wl = 800 - 150 * wat
    river = (Y_ >= wl + 5 * np.sin(X_[None] / 40 + t * 5 * (1 + rain))) & ~land
    mud = np.array([150, 122, 84], np.float32) * wat + np.array([70, 128, 170], np.float32) * (1 - wat)
    a = np.where(river[..., None], mud * (1 + .12 * np.sin(X_[None, :, None] / 30 - t * 9 + Y_[..., None] / 14)), a)
    bed = (Y_ >= 850) & ~land
    a = np.where(bed[..., None] & ~river[..., None], np.array([140, 126, 104], np.float32), a)
    d = show(img, a)
    hx, hy = 1010, 800                                          # うまった家
    vis = .0 + 1.0 * col
    if vis > .02:
        d.polygon([(hx - 190, hy + 6), (hx - 170, hy - 128), (hx + 170, hy - 128), (hx + 190, hy + 6)], fill=A((84, 66, 50), .55 * vis))
        thatch(d, hx, hy - 60, 200, 132, vis)
        for x in (-120, 0, 120):
            d.rectangle([hx + x - 9, hy - 60, hx + x + 9, hy + 10], fill=A(WOOD, vis))
        if s["light"] > .02:
            d.line([(hx - 210, hy - 56), (hx, hy - 206), (hx + 210, hy - 56)], fill=A(YEL, s["light"] * (.6 + .4 * pulse(c))), width=9, joint="curve")
    if 0.02 < col < .98:                                         # くずれる土
        rng = np.random.default_rng(4)
        for i in range(40):
            u = cl(col * 1.7 - rng.uniform(0, .6))
            x, y = 1160 + rng.uniform(0, 260) + 90 * u, top + rng.uniform(20, 300) + 620 * u * u
            r = rng.uniform(10, 34)
            if u > .01 and y < 860:
                d.polygon([(x - r, y), (x - r * .3, y - r * .8), (x + r, y - r * .3), (x + r * .5, y + r * .7)], fill=A((104, 82, 60)))
    if s["more"] > .02:
        for i, (x, y) in enumerate(((250, 760), (600, 800))):
            k = cl(s["more"] * 2 - i) * (.7 + .3 * pulse(c))
            d.line([(x - 150, y), (x, y - 110), (x + 150, y)], fill=A(YEL, k), width=8, joint="curve")
            d.line([(x - 110, y), (x - 110, y + 60), (x + 110, y + 60), (x + 110, y)], fill=A(YEL, k), width=6)
    if s["depth"] > .02:
        k = cl(s["depth"])
        d.line([(760, top + 6), (760, top + 6 + (hy - 200 - top) * k)], fill=A(YEL), width=9)
        for y in (top + 6, top + 6 + (hy - 200 - top) * k):
            d.line([(736, y), (784, y)], fill=A(YEL), width=9)
        tag(d, (560, 450), "土 約6m", 62, YEL, k)
    if s["man"] > .02:
        x = 220 + 420 * min(1, t / 6)
        man(d, x, top + 4 + 3 * abs(math.sin(t * 5)), 150, cl(s["man"] * 3))
        for i in range(3):
            u = (t * 1.1 + i / 3) % 1
            d.arc([x - 40 - 70 * u, top - 14 - 20 * u, x + 40 + 70 * u, top + 24 + 20 * u], 20, 160, fill=A(WHITE, (1 - u) * cl(s["man"] * 3)), width=5)
    if rain > .02:
        rng = np.random.default_rng(int(t * 15))
        for _ in range(150):
            x, y = rng.uniform(0, W), rng.uniform(0, 860)
            d.line([(x, y), (x - 9, y + 38)], fill=A((205, 220, 235), .5 * rain), width=3)
    quest(d, c, s["q"], (1010, 480))
    end(img, c, "記録をもとにした想像図。大きさの比は目安")


# ---- 土の中の家 ------------------------------------------------------------------------------------------
HX, GY, HALF, HGT, PPM = 960, 640, 300, 250, 108                 # 家の真ん中・地面・軒の半分・屋根の高さ・1m の画素


def _roof():
    return np.where(np.abs(X_ - HX) < HALF, GY + 14 - HGT * (1 - np.abs(X_ - HX) / HALF), 1e4)


@rgb
def draw_field(img, t, c):
    s = S(c)
    st = c.seg["scene"]["st"]
    dig = bool(st.get("dig"))
    ash, mud = cl(s["ash"]), s["mud"]
    base = GY + 5 * np.sin(X_ / 90)
    roof = _roof()
    surf = np.minimum(base, roof)
    th = 15 * ash * (1 - .9 * cl(s["strip"]))
    if dig:
        ash, mud, th = 1.0, 1.0, 15.0
    a = hills(1 if s["dusk"] > .5 or st.get("dusk") else 0).copy()
    a = np.where((Y_ >= base)[..., None], soil(SOIL, 3), a)
    pit = (np.abs(X_ - HX) < HALF - 40) & (Y_ >= GY - 2) & (Y_ < GY + 62)
    lvl = GY - mud * 1.5 * PPM + 5 * np.sin(X_ / 70 + t * (1.5 if 0 < mud < 1 else .5))
    if mud > .01:
        wet = (Y_ >= lvl) & (Y_ < base)
        a = np.where(wet[..., None], soil(GREY, 9), a)
    d = show(img, a)
    # 家
    inn = cl(s["inn"]) if "inn" in s else 0.0
    full = 1.0 if dig else cl(mud * 1.2) if st.get("mud", 0) >= .8 else inn
    if not dig:
        d.rectangle([HX - HALF + 40, GY - 4, HX + HALF - 40, GY + 62], fill=(66, 52, 42, 255))
        thatch(d, HX, GY + 14, HALF, HGT)
        d.polygon([(HX - 120, GY + 14), (HX, GY - 100), (HX + 120, GY + 14)], fill=A((48, 38, 32)))        # 中が見える口
        for x in (-150, 150):
            d.rectangle([HX + x - 11, GY - 92, HX + x + 11, GY + 62], fill=A(WOOD if s["wood"] < .02 else (196, 140, 84)))
        d.rectangle([HX - 168, GY - 104, HX + 168, GY - 88], fill=A(WOOD))
        if full > .02 and mud > .02:
            y1 = GY + 62 - (62 + min(mud * 1.5 * PPM, 100)) * full
            d.polygon([(HX - 120, GY + 62), (HX - 120, max(y1, GY + 14)), (HX - max(0, (y1 - (GY - 100)) / 114 * 120) if y1 < GY + 14 else HX - 120, y1), (HX + max(0, (y1 - (GY - 100)) / 114 * 120) if y1 < GY + 14 else HX + 120, y1),
                       (HX + 120, max(y1, GY + 14)), (HX + 120, GY + 62)], fill=A(GREY))
    else:                                                        # 発掘の断面: 田んぼの下に、屋根の跡が「ハの字」に見える
        a = np.asarray(img).astype(np.float32)
        top = GY - 1.5 * PPM
        k = np.asarray(hills()).copy()
        a = np.where((Y_ < top)[..., None], k, np.where((Y_ < base)[..., None], soil(GREY, 9), a))
        a = np.where(((Y_ >= top) & (Y_ < top + 26))[..., None], np.array([96, 128, 60], np.float32), a)
        a = np.where((pit & (Y_ >= base))[..., None], soil(GREY, 9), a)
        d = show(img, a)
        for i in range(48):                                      # 稲
            x = 20 + i * 40
            for q in (-7, 0, 7):
                d.line([(x + q, top + 4), (x + q * 1.8 + 5 * math.sin(t * 1.4 + i), top - 36)], fill=A((150, 160, 70)), width=4)
        hk = cl(s["hachi"])
        if hk > .02:
            for q in (-1, 1):
                x0, y0 = HX + q * HALF, GY + 14
                x1 = HX + q * (HALF - (HALF * (1.5 * PPM + 14 - 30) / HGT) * hk)
                y1 = GY + 14 - HGT * (HALF - abs(x1 - HX)) / HALF
                d.line([(x0, y0), (x1, y1)], fill=A((52, 48, 46)), width=26)
    # 灰の層
    if th > .6:
        lay = np.zeros((H, W), np.float32)
        s2 = surf if not dig else np.where((np.abs(X_ - HX) < HALF) & (roof < GY - 1.5 * PPM + 30), 1e4, surf)
        lay = ((Y_ >= s2 - th) & (Y_ < s2)).astype(np.float32)
        b = np.asarray(img).astype(np.float32)
        glow = 1 + .25 * cl(s["ashl"]) * pulse(c, 4)
        b = np.where(lay[..., None] > 0, np.minimum(np.array(ASH, np.float32) * glow, 255), b)
        d = show(img, b)
    if st.get("ash") == 0 and 0 < s["ash"] < 1.0 or s["fall"] > .02 and mud < .02:                  # ふる灰
        rng = np.random.default_rng(3)
        for i in range(170):
            u = (t * .16 + rng.uniform()) % 1
            x = rng.uniform(0, W) + 26 * math.sin(t + i)
            y = 100 + u * 700
            if y < surf[int(min(max(x, 0), W - 1))]:
                r = rng.uniform(3, 7)
                d.ellipse([x - r, y - r, x + r, y + r], fill=A((238, 214, 172), .9))
    if s["pum"] > .02 and mud > .1:                              # 軽石
        rng = np.random.default_rng(8)
        for i in range(90):
            x, y = rng.uniform(0, W), GY - rng.uniform(6, max(8, mud * 1.5 * PPM - 14))
            if y < roof[int(x) % W] - 22:
                r = rng.uniform(5, 13)
                d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=A((232, 228, 218), s["pum"]), outline=A((120, 116, 108), s["pum"] * .8), width=2)
    if s["fast"] > .02:                                          # はげしい流れ
        k = cl(s["fast"])
        for i in range(16):
            u = (t * .9 + i * .137) % 1
            y = 470 + (i * 53) % 170
            x = -260 + u * (W + 300)
            d.line([(x, y), (x + 210, y)], fill=A((170, 146, 110), .8 * k), width=22)
            arrow(d, (x + 150, y), (x + 260, y), (240, 226, 200), 9, k, 34)
    if s["strip"] > .02:
        rng = np.random.default_rng(2)
        for i in range(46):
            u = (t * .7 + rng.uniform()) % 1
            x, y = 300 + rng.uniform(0, 700) + 900 * u, 560 - rng.uniform(0, 160) - 60 * math.sin(u * 3)
            d.ellipse([x - 9, y - 6, x + 9, y + 6], fill=A(ASH, s["strip"] * (1 - u)))
    if s["ok"] > .02:
        d.line([(HX - HALF - 24, GY + 8), (HX, GY - HGT - 14), (HX + HALF + 24, GY + 8)], fill=A(YEL, s["ok"] * (.6 + .4 * pulse(c))), width=10, joint="curve")
    if s["lab"] > .02 and s["ashl"] < .6:
        tag(d, (330, 560), "上の 灰色の土", 46, WHITE, s["lab"])
        tag(d, (330, 700), "下の うすい層", 46, ASH, s["lab"])
    if s["ashl"] > .02:
        d.line([(560, 700), (610, 634)], fill=A(ASH, s["ashl"]), width=6)
        tag(d, (430, 730), "灰 4〜7cm", 54, ASH, s["ashl"] * (1 - cl(s["clean"])))
    if s["clean"] > .02:
        tag(d, (450, 730), "けずられた跡が ない", 50, YEL, s["clean"])
    if st.get("mud") is None and "mud" in s and mud > .3 and s["pum"] > .1 and st.get("ash") == 1 and s["q"] < .02:
        x = 1500
        d.line([(x, GY), (x, GY - mud * 1.5 * PPM)], fill=A(YEL), width=9)
        for y in (GY, GY - mud * 1.5 * PPM):
            d.line([(x - 22, y), (x + 22, y)], fill=A(YEL), width=9)
        tx(d, (x + 36, GY - 80), "1〜1.5m", 52, YEL, 1, anchor="lm")
    if s["hold"] > .02:
        for q in (-1, 1):
            for y in (560, 610):
                arrow(d, (HX + q * 470, y), (HX + q * 350, y), YEL, 16, cl(s["hold"]) * (.6 + .4 * pulse(c)), 48)
        for q in (-1, 1):
            arrow(d, (HX + q * 20, 620), (HX + q * 118, 620), YEL, 12, cl(s["hold"]) * (.6 + .4 * pulse(c)), 38)
    if s["door"] > .02:
        d.rounded_rectangle([HX - 80, GY - 90, HX + 80, GY + 60], 8, outline=A(YEL, s["door"] * (.6 + .4 * pulse(c))), width=9)
    quest(d, c, s["q"], (1500, 400) if mud > .3 or s["ash"] > .5 else (960, 420))
    end(img, c, "南・大場・林（2016）と矢口（2016）の記述をもとにした概念図")


# ---- 出てきた物 ------------------------------------------------------------------------------------------
def _geta(d, x, y, kind, a, hole):
    """上から見た下駄(1 足)。kind 0 古代(穴が親指寄り) 1 いま(真ん中)。"""
    for q in (-1, 1):
        cx = x + q * 120
        d.rounded_rectangle([cx - 84, y - 190, cx + 84, y + 190], 60, fill=A((176, 128, 80), a), outline=A((96, 64, 40), a), width=6)
        for i in range(5):
            d.line([(cx - 56 + i * 28, y - 160), (cx - 52 + i * 26, y + 160)], fill=A((150, 104, 62), a * .7), width=3)
        hx = cx - q * 34 if kind == 0 else cx
        pts = [(hx, y - 118), (cx - 52, y + 48), (cx + 52, y + 48)]
        for p in pts:
            d.ellipse([p[0] - 13, p[1] - 13, p[0] + 13, p[1] + 13], fill=A((40, 26, 18), a))
        if hole > .02:
            r = 32
            d.ellipse([hx - r, y - 118 - r, hx + r, y - 118 + r], outline=A(YEL, a * hole), width=8)


@rgb
def draw_mono(img, t, c):
    s = S(c)
    d = tfig.bg(img, (60, 50, 42))
    n = s["n"]
    if s["board"] > .02:                                         # 古い板と、割った細い板
        k = cl(s["board"])
        for i in range(3):
            y = 330 + i * 130
            d.rectangle([220, y, 1000, y + 96], fill=A(tuple(int(v * (.62 + .05 * i)) for v in WOOD), k), outline=A((52, 36, 24), k), width=5)
            for j in range(5):
                d.line([(250 + j * 150, y + 24 + 9 * (j % 3)), (380 + j * 150, y + 28 + 12 * (j % 3))], fill=A((58, 40, 26), k), width=3)
        tx(d, (610, 780), "出てきた 古い板", 48, WHITE, k)
        u = cl(s["split"])
        if u > .02:
            arrow(d, (1040, 520), (1190, 520), YEL, 14, u, 50)
            for i in range(9):
                q = cl(u * 10 - i)
                x = 1250 + (i % 3) * 170
                y = 330 + (i // 3) * 130
                d.rectangle([x, y, x + 140, y + 92], fill=A((170, 124, 78), q), outline=A((84, 58, 36), q), width=4)
            tx(d, (1490, 780), "屋根の板などに", 48, YEL, u)
    elif s["geta"] < .02:
        lab = ("仏さま 約4cm", "お盆", "机", "ソバ・ヒエ・モミ")
        for i in range(4):
            k = cl(n - i)
            x = 300 + i * 440
            y = 560
            d.ellipse([x - 180, 700, x + 180, 760], fill=A((30, 24, 20), .6 * k))
            if k < .02:
                continue
            if i == 0:                                           # 仏像(シルエットに近い形)
                col = A((196, 160, 84), k)
                d.ellipse([x - 82, y - 190, x + 82, y + 40], outline=A((226, 190, 110), k * .8), width=8)
                d.ellipse([x - 32, y - 150, x + 32, y - 84], fill=col)
                d.polygon([(x - 62, y - 70), (x + 62, y - 70), (x + 92, y + 90), (x - 92, y + 90)], fill=col)
                d.rounded_rectangle([x - 116, y + 90, x + 116, y + 160], 14, fill=A((150, 118, 58), k))
            elif i == 1:
                d.ellipse([x - 160, y - 30, x + 160, y + 130], fill=A((132, 80, 50), k), outline=A((92, 54, 34), k), width=12)
                d.ellipse([x - 120, y - 8, x + 120, y + 104], fill=A((160, 100, 62), k))
            elif i == 2:
                d.polygon([(x - 170, y - 20), (x + 130, y - 20), (x + 180, y + 40), (x - 140, y + 40)], fill=A((178, 132, 84), k), outline=A((110, 76, 46), k))
                for p in (-130, 150):
                    d.rectangle([x + p - 14, y + 40, x + p + 14, y + 150], fill=A((130, 92, 56), k))
            else:
                rng = np.random.default_rng(3)
                for j in range(330):
                    u = rng.uniform(-1, 1)
                    yy = y + 150 - rng.uniform(0, 1) * 170 * (1 - abs(u))
                    col = ((214, 184, 104), (96, 74, 58), (190, 160, 110))[j % 3]
                    xx = x + u * 170
                    d.ellipse([xx - 9, yy - 6, xx + 9, yy + 6], fill=A(col, k), outline=A((60, 44, 30), k * .6), width=1)
            tx(d, (x, 810), lab[i], 42, WHITE, k)
    else:
        g = s["geta"]
        k2 = cl(g - 1)
        x = 960 - 400 * k2
        if s["big_"] > .02 and k2 < .5:
            d.line([(x + 250, 350), (x + 250, 730)], fill=A(YEL, s["big_"]), width=9)
            for y in (350, 730):
                d.line([(x + 226, y), (x + 274, y)], fill=A(YEL, s["big_"]), width=9)
            tag(d, (x + 480, 540), "約30cm", 58, YEL, s["big_"] * (1 - k2 * 2))
        _geta(d, x, 540, 0, cl(g), s["hole"])
        tx(d, (x, 800), "出てきた下駄", 48, YEL, cl(g))
        if k2 > .02:
            _geta(d, 1360, 540, 1, k2, s["hole"])
            tx(d, (1360, 800), "いまの下駄", 48, WHITE, k2)
    end(img, c, "記録と真澄の絵の説明をもとにした図（荒谷由季子の論文）")


# ---- 立ったまま残った建物 --------------------------------------------------------------------------------
@rgb
def draw_kuru(img, t, c):
    s = S(c)
    wall, ring = cl(s["wall"]), cl(s["ring"])
    a = np.where((Y_ >= 700)[..., None], soil((126, 112, 94), 5), hills())
    d = show(img, a)
    x0, x1, yb = 420, 1500, 780
    top = yb - 330                                              # 1.5m = 330 画素
    d.polygon([(x0 - 90, yb + 60), (x1 + 90, yb + 60), (x1 + 30, yb - 20), (x0 - 30, yb - 20)], fill=A((98, 84, 68)))
    zoom = s["door"]
    for i in range(8):                                           # 横に積んだ板
        y = yb - 4 - i * 41
        k = cl(wall * 8.4 - i)
        if k > .02:
            wob = 6 * math.sin(i * 2.1) if i == 7 else 0
            col = tuple(int(v * (1.0 + .07 * math.sin(i * 1.7))) for v in WOOD)
            d.rectangle([x0, y - 39 + wob, x1, y], fill=A(col, k), outline=A((82, 56, 34), k), width=3)
            for j in range(4):
                d.line([(x0 + 40 + j * 270, y - 12 - 6 * j % 18), (x0 + 220 + j * 270, y - 14 - 6 * j % 18)], fill=A((108, 74, 44), k * .8), width=3)
    for x in (x0 - 6, x1 + 6, 960 - 130, 960 + 130):
        d.rectangle([x - 15, yb - 338 * wall, x + 15, yb + 4], fill=A((112, 78, 48)), outline=A((70, 46, 28)), width=3)
    if wall > .8:                                                # とびら
        op = cl(s["open"])
        wd = 230 * (1 - .62 * op)
        d.rectangle([960 - 115, yb - 318, 960 + 115, yb], fill=(38, 28, 22, 255))
        d.polygon([(960 - 115, yb - 318), (960 - 115 + wd, yb - 318 + 46 * op), (960 - 115 + wd, yb + 26 * op), (960 - 115, yb)], fill=A((172, 126, 80)), outline=A((88, 58, 36)))
        if s["ink"] > .02:
            for i in range(3):
                for j in range(5):
                    k = cl(s["ink"] * 6 - i * 1.5 - j * .5)
                    xx, yy = 960 + 62 - i * 54, yb - 280 + j * 50
                    if xx < 960 - 115 + wd - 10:
                        for q in range(3):                       # 読めない筆の跡
                            d.line([(xx - 15 + 4 * q, yy - 13 + 11 * q), (xx + 4 + 5 * ((i + j + q) % 3), yy - 15 + 12 * q)], fill=A((30, 24, 22), k), width=5)
                        d.line([(xx - 12 + 7 * ((i + j) % 3), yy - 14), (xx - 16 + 9 * (j % 3), yy + 16)], fill=A((30, 24, 22), k), width=5)
        if op > .02:
            d.arc([960 - 115 - 150, yb - 20, 960 - 115 + 150, yb + 90], 0, 135 * op, fill=A(YEL), width=9)
            tag(d, (1290, yb + 20), "こすれた跡", 46, YEL, op)
        if s["ink"] > .02:
            tag(d, (700, 380), "お経を読んだ という字", 46, WHITE, s["ink"] * (1 - op))
    if s["beam"] > .02:
        k = cl(s["beam"])
        d.rectangle([x0 - 60, yb - 6, x1 + 60, yb + 38], fill=A((188, 134, 80)), outline=A(YEL, k), width=7)
        if s["seal"] < .02:
            tag(d, (960, 380), "杉の角材 いちばん長い物で 13m", 48, YEL, k)
    if s["seal"] > .02:
        b = np.asarray(img).astype(np.float32)
        lv = yb - 250 * cl(s["seal"]) + 6 * np.sin(X_ / 60 + t)
        m = ((Y_ >= lv) & (Y_ < yb + 70)).astype(np.float32)[..., None] * (.58 - .2 * cl(s["beam"]))
        d = show(img, b * (1 - m) + soil(GREY, 9) * m)
        if s["beam"] > .02:
            tag(d, (960, 380), "杉の角材 いちばん長い物で 13m", 48, YEL, cl(s["beam"]))
    if s["bus"] > .02:
        k = cl(s["bus"])
        d.rounded_rectangle([x0 - 10, 460, x0 + 1070, 700], 26, fill=A((228, 232, 236), k), outline=A((60, 80, 110), k), width=6)
        for i in range(7):
            d.rounded_rectangle([x0 + 30 + i * 146, 494, x0 + 156 + i * 146, 590], 10, fill=A((90, 120, 150), k))
        d.rectangle([x0 - 7, 618, x0 + 1067, 640], fill=A((206, 70, 60), k))
        for x in (x0 + 200, x0 + 850):
            d.ellipse([x - 46, 656, x + 46, 748], fill=A((34, 36, 42), k), outline=A((160, 164, 170), k), width=9)
    if s["radar"] > .02:
        for i in range(4):
            u = (t * .5 + i / 4) % 1
            r = 60 + 420 * u
            d.arc([1690 - r, yb - 60 - r * .6, 1690 + r, yb - 60 + r * .6], 20, 160, fill=A((150, 230, 255), (1 - u) * s["radar"]), width=8)
        d.rounded_rectangle([1640, yb - 110, 1740, yb - 60], 10, fill=A((230, 120, 50), s["radar"]), outline=A(WHITE, s["radar"]), width=4)
        tag(d, (1660, yb - 170), "電波", 46, (190, 236, 255), s["radar"])
    if s["new"] > .02:
        d.rectangle([1560, yb + 12, 1830, yb + 62], outline=A(YEL, s["new"] * (.6 + .4 * pulse(c))), width=8)
        tag(d, (1690, 470), "まだ掘っていない", 44, YEL, s["new"])
    if s["high"] > .02:
        k = cl(s["high"])
        x = x1 + 90
        d.line([(x, yb), (x, yb + (top - yb) * k)], fill=A(YEL), width=9)
        for y in (yb, yb + (top - yb) * k):
            d.line([(x - 22, y), (x + 22, y)], fill=A(YEL), width=9)
        tag(d, (x + 130, 610), "約1.5m", 56, YEL, k)
    man(d, 280, yb + 40, 370, cl(max(s["high"], s["look"]) * 2))
    if ring > .02:                                               # 年輪
        b = np.asarray(img).astype(np.float32) * (1 - .72 * cl(ring * 3))
        d = show(img, b)
        cx, cy, R = 960, 540, 290
        d.ellipse([cx - R - 22, cy - R - 22, cx + R + 22, cy + R + 22], fill=A((92, 62, 40), cl(ring * 3)))
        d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=A((206, 158, 104), cl(ring * 3)))
        rng = np.random.default_rng(5)
        rs = np.cumsum(rng.uniform(.5, 1.5, 34))
        for r in rs / rs[-1] * R * ring:
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=A((140, 92, 54), cl(ring * 3)), width=4)
        if s["cut"] > .02:
            r = R + 4 + 5 * pulse(c, 4)
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=A(YEL, s["cut"]), width=10)
            d.line([(cx + R * .74, cy - R * .74), (cx + 420, cy - 200)], fill=A(YEL, s["cut"]), width=6)
            tag(d, (cx + 590, cy - 200), "いちばん外の輪", 46, YEL, s["cut"])
    end(img, c, "奈良文化財研究所の報告（2008）をもとにした図。木目と字は想像")


# ---- 時間の線 --------------------------------------------------------------------------------------------
def kx(y):
    return 200 + (y - 800) / 1200 * 1520


@rgb
def draw_tl(img, t, c):
    s = S(c)
    d = tfig.bg(img, (40, 50, 64))
    y0 = 560
    d.line([(kx(800), y0), (kx(2000), y0)], fill=A(WHITE, .9), width=7)
    for y in range(800, 2001, 200):
        d.line([(kx(y), y0 - 14), (kx(y), y0 + 14)], fill=A(WHITE, .9), width=5)
        tx(d, (kx(y), y0 + 46), str(y), 34, (206, 214, 224))

    def ev(y, n, k, col, up, hh, x_=0.0, dx=0):
        if k < .02:
            return
        k = cl(k)
        ye = y0 - hh if up else y0 + hh
        d.line([(kx(y), y0), (kx(y), y0 + (ye - y0) * k)], fill=A(col, k), width=6)
        r = 12 + 3 * pulse(c)
        d.ellipse([kx(y) - r, y0 - r, kx(y) + r, y0 + r], fill=A(col, k))
        cc = col if x_ < .02 else (150, 156, 164)
        (plain if x_ > .02 or y == 1783 else tag)(d, (kx(y) + dx, ye + (-34 if up else 34)), n, 42, cc, k)
        if x_ > .02:
            for q in (-1, 1):
                d.line([(kx(y) + dx - 60 * x_, ye - 34 * (1 if up else -1) - 44 * q * x_), (kx(y) + dx + 60 * x_, ye - 34 * (1 if up else -1) + 44 * q * x_)], fill=A(RED, cl(x_)), width=16)
    ev(828, "828年 地震", s["quake"], (240, 190, 120), True, 210, s["xquake"], 90)
    ev(1490, "約300年前 鉱山の町？", s["mine"] * (1 - .0), (180, 210, 240), True, 110, s["xmine"])
    ev(1783, "1783年 家が出る", max(s["mine"], s["found"], s["quake"]), WHITE, False, 130, 0, -60)
    ev(1963, "1960年代 胡桃館", s["found"], (150, 220, 255), True, 250, 0, -110)
    ev(902, "900年ごろ 杉を切る", s["wood"], (150, 224, 150), False, 130, 0, 60)
    ev(915, "915年 十和田の噴火", s["erupt"], (255, 150, 110), True, 80, 0, 250 if s["quake"] > .5 else 120)
    ev(1430, "伝説が 文字に", s["tale"], YEL, False, 130)
    if s["tale"] > .5:
        d.line([(kx(915), y0 - 40), (kx(1430), y0 - 40)], fill=A(YEL, s["tale"] * .0), width=6)
        tx(d, ((kx(915) + kx(1430)) / 2, y0 - 34), "約500年", 48, YEL, cl(s["tale"] * 2 - 1))
    if s["q"] > .02:
        quest(d, c, s["q"], (kx(1130), 330) if s["wood"] > .5 else (kx(1430), 330), 170)
    end(img, c, "資料の年をならべた図")


# ---- 湖の火山 --------------------------------------------------------------------------------------------
@rgb
def draw_erupt(img, t, c):
    s = S(c)
    col, hot, pf, wat = s["col"], cl(s["hot"]), cl(s["pf"]), cl(s["water"])
    a = hills(0).copy() * (1 - .35 * cl(col))
    cx = 960
    rim = 430 - 60 * np.sin(np.clip((np.abs(X_ - cx) - 640) / 120, 0, 1) * math.pi / 2) + np.clip(np.abs(X_ - cx) - 780, 0, 400) * .75
    bowl = np.where(np.abs(X_ - cx) < 640, 430 + 150 * np.clip((640 - np.abs(X_ - cx)) / 160, 0, 1) + 180 * np.clip((230 - np.abs(X_ - cx)) / 110, 0, 1), rim)
    gnd = np.minimum(bowl, 1000)
    a = np.where((Y_ >= gnd)[..., None], soil((112, 100, 92), 7), a)
    wl = 462 + 60 * (1 - wat)
    w = (Y_ >= wl + 3 * np.sin(X_ / 34 + t * 3)) & (Y_ < gnd) & (np.abs(X_ - cx) < 640)
    a = np.where(w[..., None], np.array([40, 104, 176], np.float32) * (1.15 - .5 * np.clip((Y_ - wl) / 300, 0, 1))[..., None], a)
    if hot > .01:                                                # 下のマグマ
        r2 = ((X_ - cx) / 300) ** 2 + ((Y_ - 905) / 88) ** 2
        g = np.clip(1.5 - r2, 0, 1) * hot
        neck = (np.abs(X_ - cx) < 30 + 5 * np.sin(Y_ / 16 + t * 5)) & (Y_ > gnd.max() - 6 if False else Y_ > 752) & (Y_ < 880)
        g = np.maximum(g, neck * hot)
        g = g * (Y_ >= gnd)
        fire = np.array([255, 120, 40], np.float32) * (1 + .12 * np.sin(X_ / 22 + t * 3) * np.cos(Y_ / 14 - t * 2))[..., None]
        a = a * (1 - g[..., None]) + fire * g[..., None]
    if col > .02:                                                # 噴煙
        k = cl(col)
        yy = np.clip((760 - Y_) / 760, 0, 1)
        n = drift(60, 50, 3, 0, -t * 90) * .5 + drift(28, 24, 4, 0, -t * 140) * .3
        half = 50 + 170 * yy ** .7 + 320 * np.clip(yy - .72, 0, 1) * 3 * cl(col)
        edge = np.clip((half - np.abs(X_ - cx) + 40 * n) / 26, 0, 1) * (Y_ < 756) * np.clip((k * 1.12 - yy + .05 * n - .10 * ((X_ - cx) / np.maximum(half, 1)) ** 2) / .05, 0, 1)
        sh = (.62 + .30 * n + .22 * np.clip((cx - X_) / 300, -1, 1))[..., None]
        glow = np.clip(1 - yy * 3.4, 0, 1)[..., None]
        plume = np.array([150, 142, 138], np.float32) * sh * (1 - glow * .6) + np.array([255, 150, 70], np.float32) * glow * .6
        a = a * (1 - edge[..., None]) + plume * edge[..., None]
    if pf > .02:                                                 # 地面をはう熱い雲
        n = drift(120, 90, 6, t * 60) * .7 + drift(40, 34, 7, t * 90) * .3
        n = np.where(X_[None] < cx, n[:, ::-1], n)
        dx = np.abs(X_ - cx)
        reach = 200 + 900 * pf
        h_ = (110 + 30 * np.sin(X_ / 46 + t * 2) + 18 * np.sin(X_ / 19 - t * 3))[None] * np.clip((reach - dx) / 200, 0, 1)
        surf = np.minimum(gnd, wl)
        e = ((Y_ >= surf - h_) & (Y_ < surf + 4)).astype(np.float32) * np.clip((surf - Y_ + 6) / 8, 0, 1)
        cc = np.array([206, 146, 112], np.float32) * np.clip(.86 + .20 * n, .5, 1.25)[..., None]
        a = a * (1 - e[..., None]) + cc * e[..., None]
    d = show(img, a)
    if hot > .3 and pf < .02:
        tag(d, (cx + 470, 790), "マグマ", 50, (255, 200, 150), hot * (1 - cl(s["truck"])))
    if pf > .4:
        for q in (-1, 1):
            arrow(d, (cx + q * 520, 330), (cx + q * 780, 360), (255, 220, 190), 14, pf, 50)
        tag(d, (cx + 560, 250), "火砕流", 60, (255, 200, 160), pf)
    if s["truck"] > .02:
        n_ = int(24 * cl(s["truck"]))
        for i in range(n_):
            x, y = 90 + (i % 12) * 150, 800 + (i // 12) * 66 - 30
            x += 3 * math.sin(t * 9 + i)
            d.rounded_rectangle([x, y - 34, x + 76, y], 5, fill=A((226, 160, 60)))
            d.rounded_rectangle([x + 80, y - 26, x + 108, y], 5, fill=A((70, 110, 160)))
            for q in (18, 58, 92):
                d.ellipse([x + q - 9, y - 6, x + q + 9, y + 12], fill=(28, 28, 32, 255))
        tag(d, (480, 700), "10トン積み 5億7000万台", 48, YEL, s["truck"])
    end(img, c, "しくみを見せる概念図。マグマの量は林信太郎の講演（2015）")


# ---- 京都の空 --------------------------------------------------------------------------------------------
@rgb
def draw_sun(img, t, c):
    s = S(c)
    k = cl(s["dim"])
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = (np.array([96, 134, 190], np.float32) * (1 - yy) + np.array([250, 196, 140], np.float32) * yy) * (1 - k) + (np.array([92, 92, 98], np.float32) * (1 - yy) + np.array([150, 140, 128], np.float32) * yy) * k
    n = drift(300, 60, 4, t * 14)[..., None]
    a = np.broadcast_to(a, (H, W, 3)) * (1 + .10 * n * k)
    sx, sy = 960, 400
    r = np.sqrt((X_ - sx) ** 2 + (Y_ - sy) ** 2)
    glow = np.exp(-r / (330 - 230 * k)) * (1 - .75 * k)
    a = a + np.array([255, 220, 150], np.float32) * glow[..., None]
    disk = np.clip((92 - r) / 3, 0, 1)[..., None]
    a = a * (1 - disk) + (np.array([255, 250, 225], np.float32) * (1 - k) + np.array([222, 214, 196], np.float32) * k) * disk
    d = show(img, a)
    f = 1 - .35 * k
    col = lambda *v: tuple(int(q * f) for q in v) + (255,)   # noqa: E731
    d.polygon([(x, 690 - 60 * abs(math.sin(x / 330 + 1)) - 30 * math.sin(x / 120)) for x in range(-20, W + 40, 20)] + [(W, H), (0, H)], fill=col(66, 84, 84))
    for i in range(9):                                           # 都の屋根
        x, y = 60 + i * 230, 850 - (i % 3) * 26
        d.rectangle([x - 80, y - 60, x + 80, y + 80], fill=col(150, 110, 84))
        d.polygon([(x - 120, y - 56), (x - 66, y - 116), (x + 66, y - 116), (x + 120, y - 56)], fill=col(52, 56, 66))
    if s["far"] > .02:
        q = cl(s["far"])
        d.rounded_rectangle([90, 250, 650, 420], 14, fill=A((14, 18, 24), .72 * q))
        d.line([(170, 350), (170 + 390 * q, 350)], fill=A(YEL), width=8)
        for x, nme in ((170, "十和田"), (560, "京都")):
            d.ellipse([x - 13, 337, x + 13, 363], fill=A(YEL, q))
            tx(d, (x, 392), nme, 34, WHITE, q)
        tx(d, (365, 302), "約750km", 52, YEL, q)
    tag(d, (1470, 400), "月のような 朝日", 54, WHITE, cl(k * 2 - 1))
    end(img, c, "『扶桑略記』の記録をもとにした想像図")


# ---- 古い紙 ----------------------------------------------------------------------------------------------
DOC = dict(masumi=("菅江真澄", ["江戸時代の旅人", "絵と日記を残す"], "荒谷由季子の論文をもとにした図"),
           mine=("一つめの考え", ["鉱山の町", "三百年前の金掘り"], "菅江真澄「にえのしがらみ」の内容。今の言葉に直した物"),
           quake=("二つめの考え", ["大地震", "天長五年（八二八）"], "菅江真澄「さくらがり」の内容。今の言葉に直した物"),
           mokkan=("木の札", ["米を配った記録", "玉作麻呂"], "奈良文化財研究所の解読をもとにした図"),
           fuso=("都への知らせ", ["出羽の国から", "灰が二寸つもる", "桑の葉が枯れた"], "『扶桑略記』の内容。今の言葉に直した物"),
           fuji=("真澄の書きこみ", ["藤の葉が", "くちもせで"], "菅江真澄「にえのしがらみ」の図にそえた文から"),
           hachiro=("八郎太郎", ["竜になった若者", "仲間の魚と水", "各地の川に伝わる"], "各地に伝わる伝説のあらすじ"))


@lru_cache(maxsize=1)
def paper():
    n = kit._vnoise(H, W, 220, 160, 4) * .05 + kit._vnoise(H, W, 5, 5, 5) * .03
    a = np.array([228, 208, 168], np.float32) * (1 + n)[..., None]
    r = np.clip(np.minimum(np.minimum(X_, W - X_)[None], np.minimum(Y_, H - Y_)) / 190, .72, 1)[..., None]
    return a * r


def vtext(d, x, y, s, size, col, k=1.0):
    from naze import stage as sg
    f = sg.F("yumindb.ttf", int(size))
    for i, ch in enumerate(s):
        q = cl(k * (len(s) + 2) - i)
        if q > .02:
            if ch in "（）":
                d.text((x, y), "︵" if ch == "（" else "︶", font=f, fill=A(col, q), anchor="mm")
            else:
                d.text((x, y), ch, font=f, fill=A(col, q), anchor="mm")
        y += size * 1.06


@rgb
def draw_doc(img, t, c):
    s = S(c)
    title, rows, cred = DOC[c.seg["scene"]["st"]["k"]]
    d = show(img, paper())
    vtext(d, 1560, 210, title, 76, (156, 44, 32), 1)
    for i, r in enumerate(rows):
        x = 1260 - i * 260
        d.line([(x + 130, 180), (x + 130, 820)], fill=A((150, 120, 90), .4), width=3)
        vtext(d, x, 220, r, min(104, 600 / len(r)), (40, 30, 26), cl(s["n"] - i))
    if s["leaf"] > .02 or c.seg["scene"]["st"]["k"] == "fuji":  # 藤の葉(羽の形にならぶ)
        k = max(cl(s["leaf"]), .55 * cl(s["n"]))
        for i in range(6):
            u = i / 5
            x, y = 420 + 60 * math.sin(u * 2), 300 + 400 * u
            for q in (-1, 1):
                ex, ey = x + q * (150 - 40 * abs(u - .4)), y + 46
                mx, my = (x + ex) / 2, (y + ey) / 2
                d.polygon([(x, y), (mx, my - 34), (ex, ey), (mx - q * 6, my + 30)], fill=A((86, 128, 62), k), outline=A((54, 88, 40), k))
        d.line([(420 + 60 * math.sin(u / 20 * 2), 270 + 22 * u) for u in range(21)], fill=A((92, 84, 48), k), width=8, joint="curve")
    if s["q"] > .02:
        tx(d, (430, 460), "噴火の 記憶？", 84, (190, 44, 34), cl(s["q"]) * (.75 + .25 * pulse(c)))
    end(img, c, cred)


# ---- 盆地とせまい谷 --------------------------------------------------------------------------------------
@rgb
def draw_valley(img, t, c):
    """川にそった断面。左の盆地に村、右の山にせまい谷。泥は左から来る。"""
    s = S(c)
    run, plug, rise = cl(s["run"]), cl(s["plug"]), cl(s["rise"])
    a = hills(0).copy()
    floor = 700 + 16 * np.sin(X_ / 210) + (X_ - 960) * .02
    ridge = 300 + 30 * np.sin(X_ / 90)                           # 奥の山(せまい谷の両がわ)
    k_ = np.clip((X_ - 1130) / 190, 0, 1) * np.clip((1900 - X_) / 200, 0, 1)
    k_ = k_ * k_ * (3 - 2 * k_)
    back = ridge * k_ + (620 - 20 * np.sin(X_ / 130)) * (1 - k_)
    a = np.where((Y_ >= back)[..., None], soil((92, 112, 72), 6), a)
    a = np.where((Y_ >= floor)[..., None], soil(SOIL, 3), a)
    # 高い台地(左)
    terr = np.where(X_ < 330, 470 + np.clip(X_ - 250, 0, 80) * 2.9, 1e4)
    a = np.where(((Y_ >= terr) & (Y_ < floor + 4))[..., None], soil((132, 112, 80), 8), a)
    a = np.where(((Y_ >= terr) & (Y_ < terr + 14))[..., None], np.array([104, 140, 66], np.float32), a)
    lv = floor - 16 * run - 150 * rise + 4 * np.sin(X_ / 50 + t * (5 if rise < .02 else 1.4))
    front = -100 + (W + 200) * run if plug < .02 else W + 100
    wet = (Y_ >= lv) & (Y_ < floor) & (X_ < front) & ((X_ < 1500) | (plug < .02) | (Y_ > floor - 14))
    wet &= Y_ < terr
    if run > .01:
        a = np.where(wet[..., None], soil(GREY, 9) * (1 + .06 * np.sin(X_ / 24 - t * (8 if plug < .02 else 1.5)))[..., None], a)
    d = show(img, a)
    for i, x in enumerate((520, 760, 1000)):                     # 村
        y = float(floor[x])
        thatch(d, x, y - 26, 86, 92)
        d.rectangle([x - 52, y - 28, x + 52, y], fill=A((92, 70, 50)))
        if rise > .02 or run > .4:
            yy = float(lv[x])
            b = np.asarray(img.crop((x - 95, int(yy), x + 95, int(y) + 1))).astype(np.float32)
            if b.shape[0] > 2:
                m = .82
                g = soil(GREY, 9)[int(yy):int(yy) + b.shape[0], x - 95:x + 95]
                img.paste(Image.fromarray((b * (1 - m) + g * m).clip(0, 255).astype(np.uint8)), (x - 95, int(yy)))
                d = pen(img)
    if s["up"] > .02:
        for i, x in enumerate((70, 170)):
            thatch(d, x, 446, 62, 66, cl(s["up"] * 2 - i))
        arrow(d, (470, 520), (300, 400), YEL, 14, cl(s["up"]), 48)
        tag(d, (210, 330), "新しい村", 48, YEL, cl(s["up"]))
    if plug > .02:                                               # つまった土と木
        rng = np.random.default_rng(5)
        for i in range(70):
            u = rng.uniform(-1, 1)
            h_ = rng.uniform(0, 190) * (1 - abs(u) * .7) * plug
            x, y = 1480 + u * 130, 712 - h_
            r = rng.uniform(12, 34)
            d.polygon([(x - r, y + r * .5), (x - r * .4, y - r * .8), (x + r, y - r * .3), (x + r * .6, y + r * .7)], fill=A(((116, 100, 84), (142, 124, 100), (98, 82, 66))[i % 3]))
        for i in range(7):
            x, y = 1400 + i * 26, 600 + (i * 47) % 90
            d.line([(x - 70, y + 20), (x + 60, y - 26)], fill=A((94, 66, 44), plug), width=13)
    if s["fast"] > .02 or (run > .02 and plug < .02):
        for i in range(12):
            u = (t * .55 + i / 12) % 1
            x = u * front
            if x < front - 60:
                y = float(floor[int(min(max(x, 0), W - 1))]) - 10
                arrow(d, (x, y - 14), (x + 90, y - 14), (240, 230, 206), 9, .9, 30)
    if rise > .02 and s["up"] < .02 and "rise" not in c.seg["scene"]["st"]:
        for x in (640, 1140):
            y = float(lv[x])
            arrow(d, (x, y + 70), (x, y - 26 - 10 * pulse(c)), YEL, 14, cl(rise * 3), 44)
    if plug < .5 and s["fast"] < .02:
        tag(d, (760, 460), "広い盆地", 48, WHITE, 1 - plug)
        tag(d, (1480, 460), "せまい谷", 48, WHITE, 1 - plug)
    end(img, c, "矢口（2016）の考えをもとにした概念図。高さは強調")


# ---- 泥の下の田んぼ --------------------------------------------------------------------------------------
@rgb
def draw_rice(img, t, c):
    """斜め上から見た田んぼ。mud 泥のおおい、foot 足あと、rice たおれた稲、tall 丈。"""
    s = S(c)
    hz = 330.0
    u = np.clip((Y_ - hz) / (H - hz), 0, 1)
    a = np.where((Y_ >= hz)[..., None], soil((112, 98, 74), 4) * (.75 + .35 * u)[..., None], hills())
    d = show(img, a)

    def P(x, z):                                                 # x -1〜1、z 0(手前)〜1(奥)
        y = H + 40 - (H + 40 - hz) * (z ** .62)
        return 960 + x * (1500 - 1080 * z ** .62), y
    for z in (.10, .34, .62, .88):                               # あぜ道
        p, q = P(-1.6, z), P(1.6, z)
        w = 44 * (1 - z) + 8
        d.line([p, q], fill=(150, 130, 92, 255), width=int(w))
        d.line([(p[0], p[1] - w * .4), (q[0], q[1] - w * .4)], fill=(120, 142, 74, 255), width=int(w * .4) + 1)
    for x in (-.95, -.1, .8):
        p, q = P(x, 0), P(x, 1)
        d.line([p, q], fill=(150, 130, 92, 255), width=22)
    if s["foot"] > .02:
        for i in range(12):
            k = cl(s["foot"] * 12 - i)
            x, y = P(-.62 + i * .035 + (.035 if i % 2 else -.02), .13 + i * .035)
            r = 26 * (1 - i * .045)
            d.ellipse([x - r * .55, y - r * .8, x + r * .55, y + r * .8], fill=A((62, 50, 38), k), outline=A((176, 156, 120), k * .7), width=3)
    if s["rice"] > .02:
        rng = np.random.default_rng(6)
        for i in range(70):
            k = cl(s["rice"] * 3 - rng.uniform(0, 2))
            x, z = rng.uniform(.05, .72), rng.uniform(.14, .58)
            px, py = P(x, z)
            L_ = 150 * (1 - z * .8)
            for q in range(4):
                an = .16 * k + (1 - k) * 1.4 + q * .07
                d.line([(px, py), (px + L_ * math.cos(an), py - L_ * math.sin(an) * .7)], fill=(176, 172, 84, 255), width=max(2, int(6 * (1 - z))))
    m = cl(s["mud"])
    if m > .01:
        b = np.asarray(img).astype(np.float32)
        k = ((Y_ >= hz + 20) & (X_[None] < W * m * 1.15 + 60 * np.sin(Y_ / 40))).astype(np.float32)[..., None]
        d = show(img, b * (1 - k) + soil(GREY, 9) * (.8 + .3 * u)[..., None] * k)
        tag(d, (960, 600), "十和田の泥", 54, WHITE, cl(m * 3 - 2))
    if s["tall"] > .02:
        k = cl(s["tall"])
        x, y = 1590, 820
        for q in range(9):
            d.line([(x + q * 7, y), (x + q * 13 - 26 + 6 * math.sin(t * 1.5 + q), y - 330 * k)], fill=A((186, 184, 90), k), width=7)
        d.line([(x - 60, y), (x - 60, y - 330 * k)], fill=A(YEL), width=9)
        for yy in (y, y - 330 * k):
            d.line([(x - 82, yy), (x - 38, yy)], fill=A(YEL), width=9)
        tag(d, (x - 230, y - 165), "60〜70cm", 54, YEL, k)
    end(img, c, "青森県 前川遺跡の調査（矢口 2016 が紹介）をもとにした図")


# ---- ポンペイとの比べ ------------------------------------------------------------------------------------
@rgb
def draw_pompe(img, t, c):
    s = S(c)
    d = tfig.bg(img, (44, 48, 58))
    for i, (x0, n, sub) in enumerate(((110, "ポンペイ", "イタリア"), (1000, "米代川の村", "秋田"))):
        k = cl(s["n"] - i)
        if k < .02:
            continue
        hot = i == 0
        g = cl(s["hot"]) if hot else 1.0
        sky, low = ((74, 54, 58), (190, 90, 54)) if hot else ((128, 156, 178), GREY)
        for j in range(24):
            y = 250 + j * 24
            u = j / 23
            col = tuple(int(p * (1 - u) + q * u) for p, q in zip(sky, (150, 160, 160)))
            d.rectangle([x0, y, x0 + 810, y + 24], fill=A(col, k))
        d.rectangle([x0, 700, x0 + 810, 826], fill=A((104, 84, 64), k))
        cx = x0 + 405
        if hot:
            d.rectangle([cx - 170, 520, cx + 170, 704], fill=A((206, 196, 176), k), outline=A((120, 108, 92), k), width=4)
            for p in (-150, -50, 50, 150):
                d.rectangle([cx + p - 14, 520, cx + p + 14, 704], fill=A((226, 218, 200), k), outline=A((140, 128, 108), k), width=2)
            rng = np.random.default_rng(3)
            for q in range(34):
                u = (t * .5 + rng.uniform()) % 1
                x, y = x0 + 60 + 690 * u, 690 - rng.uniform(0, 300) - 26 * math.sin(t * 3 + q)
                r = rng.uniform(26, 62)
                x, y = min(max(x, x0 + r), x0 + 810 - r), max(y, 250 + r)
                d.ellipse([x - r, y - r, x + r, y + r], fill=A((226, 120 + (q * 13) % 60, 70), .34 * g * k))
        else:
            thatch(d, cx, 660, 210, 170, k)
            for p in (-120, 120):
                d.rectangle([cx + p - 10, 600, cx + p + 10, 704], fill=A(WOOD, k))
            d.rectangle([x0, 612 + 5 * math.sin(t), x0 + 810, 704], fill=A(GREY, .93 * k))
        d.rectangle([x0, 250, x0 + 810, 826], outline=A(WHITE, k * .8), width=5)
        tx(d, (cx, 768), n, 56, WHITE, k)
        tx(d, (cx, 806), sub, 30, (206, 212, 220), k * .0)
        tag(d, (cx, 310), "熱い 火砕流" if hot else "冷えた 泥", 54, (255, 190, 150) if hot else (190, 226, 255), g * k)
        if not hot and s["keep"] > .02:
            tag(d, (cx, 420), "木が もえない", 50, YEL, s["keep"])
    end(img, c, "ちがいを見せる概念図")


# ---- 島のように残った丘 ----------------------------------------------------------------------------------
@rgb
def draw_hill(img, t, c):
    s = S(c)
    a = hills()
    gy = 700 + 8 * np.sin(X_ / 140)
    hill = gy - 210 * np.exp(-((X_ - 960) / 215) ** 2)
    a = np.where((Y_ >= hill)[..., None], soil((104, 122, 74), 4), a)
    a = np.where((Y_ >= gy + 6)[..., None], soil(SOIL, 3), a)
    pf = cl(s["pf"])
    if pf > .01:
        lv = 610 + 6 * np.sin(X_ / 60 + t * .8)
        fr = 1000 * pf
        side = np.where(X_ < 960, X_ < fr, X_ > W - fr)
        a = np.where(((Y_ >= lv) & (Y_ < hill) & side)[..., None], soil((176, 160, 146), 9), a)
    d = show(img, a)
    k = cl(s["shrine"])
    if k > .02:
        for x in (900, 1020):
            d.rectangle([x - 8, 402, x + 8, 496], fill=A((196, 62, 48), k))
        d.rectangle([872, 398, 1048, 414], fill=A((196, 62, 48), k))
        d.rectangle([888, 430, 1032, 440], fill=A((196, 62, 48), k))
        for x, h_ in ((800, 120), (1130, 130), (1200, 100), (740, 96)):
            y = float(hill[x])
            d.polygon([(x - 34, y), (x, y - h_), (x + 34, y)], fill=A((52, 88, 56), k))
        tag(d, (960, 330), "神さまたちが 集まった丘", 50, WHITE, k * (1 - cl(s["isl"])))
    if pf > .5:
        for x in (330, 1590):
            tag(d, (x, 690), "火砕流の あと", 46, (255, 214, 190), cl(pf * 2 - 1))
    if s["isl"] > .02:
        p = [(x, float(hill[x]) - 8) for x in range(720, 1201, 12)]
        d.line(p, fill=A(YEL, s["isl"] * (.6 + .4 * pulse(c))), width=9, joint="curve")
        tag(d, (960, 330), "うまらなかった", 54, YEL, s["isl"])
    end(img, c, "矢口（2016）の記述をもとにした概念図。鹿角市 集宮")
