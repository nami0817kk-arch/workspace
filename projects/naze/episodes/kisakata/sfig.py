"""図: sec 昔の海の断面／rock 島の中の岩／ring 年輪／doc 古い文書／years 年表／homes 倒れた家／tank 水そう／who 3 つの「だれか」。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

import sworld as w
from base import end as base_end
from naze import kit
from naze.kit import state
from scom import A, BLUE, GRN, H, ORG, RED, W, WHITE, YEL, arrow, cl, lerp, paste, pine, pines, rgb, tag, tx
from naze import stage as sg

MIN = "yumindb.ttf"


def end(img, c, credit, sway=1.0):
    """図が止まって見えないように、ゆっくり寄り引きしてから出典をのせる。"""
    t, z = c.t, 1.016 + .012 * math.sin(c.t * .55) * sway
    M = np.float32([[z, 0, W / 2 * (1 - z) + 7 * math.cos(t * .55)], [0, z, H / 2 * (1 - z)]])
    img.paste(Image.fromarray(cv2.warpAffine(np.asarray(img), M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)), (0, 0))
    base_end(img, c, credit)


@lru_cache(maxsize=8)
def tex(col, seed=2, s=70, k=.22):
    n = kit._vnoise(H, W, s, 16, seed)
    n = n / np.abs(n).max()
    return np.clip(np.array(col, np.float32) * (1 + n * k)[..., None], 0, 255)


@lru_cache(maxsize=2)
def sky(night=0):
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a, b = ((126, 168, 212), (224, 234, 236)) if not night else ((14, 20, 44), (44, 56, 88))
    return np.broadcast_to(np.array(a, np.float32) * (1 - yy) + np.array(b, np.float32) * yy, (H, W, 3)).copy()


# ---- 海の断面 ----
SEC0 = dict(up=0., silt=0., sea=1., boat=0., man=0., depth=0., mouth=0., reed=0., rice=0., farm=0., dig=0., mudq=0., door=0., night=0., quake=0., bar=1., rain=0., slide=0., wave=0., z=1., cx=960., q=0., isle=1., stone=0., sink=0.)
SEA, M1 = 560, 72                                                # 海の面の y と、高さ 1m の画素
IS = [(590, 62, 130), (880, 130, 210), (1180, 84, 150), (1430, 56, 110)]   # 島: x・高さ・幅


def profile(s):
    x = np.arange(W, dtype=np.float32)
    bed = np.interp(x, [0, 120, 230, 330, 420, 520, 1540, 1640, 1760, 1920], [760, 730, 640, 520, 530, SEA + 2 * M1, SEA + 2 * M1, 520, 440, 360])
    bed = np.where((x < 420) & (s["bar"] < 1), bed + (1 - s["bar"]) * np.clip(1 - np.abs(x - 350) / 130, 0, 1) * 130, bed)
    bed = bed - np.clip((x - 470) / 60, 0, 1) * np.clip((1600 - x) / 60, 0, 1) * s["silt"] * 1.2 * M1
    for i, (cx, h, wd) in enumerate(IS):
        u = np.clip(1 - ((x - cx) / wd * 2) ** 2, 0, 1)
        k = 1 - (s["sink"] if i == 3 else 0) * .95 - (s["dig"] * .72 if i == 1 else 0)
        bed = np.minimum(bed, np.where(u > 0, SEA + 2 * M1 - (h * k + 2 * M1 * min(k * 1.2, 1)) * u ** .55 * s["isle"], 2000))
    bed += 5 * np.sin(x * .05) + 3 * np.sin(x * .13 + 1)
    return bed - s["up"] * 2 * M1


@rgb
def draw_sec(img, t, c):
    s = state(c, SEC0)
    g = profile(s)
    if s["quake"] > .01:
        g = g + s["quake"] * 7 * math.sin(c.t * 43)
    a = sky(1 if s["night"] > .5 else 0).copy()
    Y = np.arange(H)[:, None]
    de = Y - g[None]
    wl = np.full(W, float(SEA), np.float32) + 3 * np.sin(np.arange(W) * .03 + c.t * 1.6)
    ok = (Y > wl[None]) & (de <= 0)
    if s["up"] > .98 or s["mudq"] > .9:
        ok = ok & (np.arange(W)[None] < 330)
    u = np.clip((Y - SEA) / 200, 0, 1)[..., None]
    a = np.where(ok[..., None], a * .12 + (np.array((96, 182, 222), np.float32) * (1 - u) + np.array((34, 92, 150), np.float32) * u) * .88, a)
    a = np.where((de > 0)[..., None], tex((132, 112, 88)), a)
    isl = np.zeros(W, bool)
    for cx, h, wd in IS:
        isl |= np.abs(np.arange(W) - cx) < wd * .47
    sand = np.arange(W) < 440
    a = np.where(((de > 0) & (de < 900) & sand[None])[..., None], tex((206, 184, 138), 5, 50, .12), a)
    a = np.where(((de > 34) & (g[None] + de < SEA + 2 * M1 - s["up"] * 2 * M1 + 30) & isl[None])[..., None], tex((104, 92, 90), 8, 26, .42), a)   # 島の中の岩
    low = np.abs(g - (SEA + 2 * M1 - s["silt"] * 1.2 * M1 - s["up"] * 2 * M1)) < 14
    a = np.where(((de > 0) & (de < 60) & low[None] & ~sand[None])[..., None], tex((106, 92, 74), 6, 40, .15), a)
    top = np.where(g < SEA - 6, 12, 0)
    a = np.where(((de > 0) & (de < top[None]))[..., None], np.array((98, 138, 70), np.float32), a)
    if s["night"] > .01:
        a *= 1 - .45 * s["night"]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    gy = lambda x: float(g[int(cl(x, 0, W - 1))])
    if s["isle"] > .8:
        for i, (cx, h, wd) in enumerate(IS):
            for j, v in enumerate((-.2, .02, .24)):
                if i == 1 and (s["farm"] > .4 or s["dig"] > .3) and j != 0 or i == 3 and s["sink"] > .3:
                    continue
                x = cx + v * wd
                q = 74 + (i * 13 + j * 29) % 34
                paste(img, pine((i + j) % 5, q), x - q / 2, gy(x) - q * .95)
    if s["reed"] > .01:
        for i in range(150):
            x = 500 + (i * 61.8) % 1080
            if low[int(x)]:
                hh = (46 + (i * 17) % 34) * cl(s["reed"])
                q = 5 * math.sin(c.t * 1.5 + x * .02)
                d.line([(x, gy(x)), (x + q, gy(x) - hh)], fill=(132, 148, 78), width=4)
                d.line([(x + q, gy(x) - hh), (x + q * 1.6, gy(x) - hh - 11)], fill=(164, 130, 88), width=6)
    if s["rice"] > .01:
        for x in range(500, 1570, 15):
            if low[x]:
                for e in (-5, 0, 5):
                    d.line([(x, gy(x)), (x + e + 2 * math.sin(c.t * 2 + x), gy(x) - 26 * cl(s["rice"]))], fill=(128, 178, 72), width=3)
    if s["farm"] > .01:                                          # 島の上の畑
        cx, h, wd = IS[1]
        for i in range(7):
            x = cx - 40 + i * 21
            r = 30 * cl(s["farm"] * 3 - i * .3)
            for e in (-.6, 0, .6):                               # 葉の立った野菜
                d.line([(x, gy(x) + 2), (x + e * r, gy(x) - r)], fill=(150, 196, 84), width=5)
        tag(d, (cx, 350), "島の上を、畑に", 54, YEL, cl(s["farm"] * 2 - 1))
    if s["dig"] > .01:                                           # 土をはこぶ人
        for i in range(3):
            x = IS[1][0] + 60 + ((c.t * 46 + i * 95) % 290)
            man(d, x, gy(x), 70, c.t + i)
            d.rectangle([x - 24, gy(x) - 76, x + 6, gy(x) - 52], fill=(120, 86, 58))
    if s["boat"] > .01:
        x = 712 + 12 * math.sin(c.t * .8)
        d.polygon([(x - 62, SEA - 18), (x + 66, SEA - 20), (x + 44, SEA + 10), (x - 46, SEA + 10)], fill=A((116, 80, 52), s["boat"]))
        man(d, x - 10, SEA - 8, 56, 0, s["boat"])
        man(d, x + 34, SEA - 8, 78, 0, s["boat"])
    if s["depth"] > .01:
        x = 1045
        d.line([(x, SEA), (x, SEA + 2 * M1 * cl(s["depth"]))], fill=A(YEL), width=9)
        for yy in (SEA, SEA + 2 * M1):
            d.line([(x - 24, yy), (x + 24, yy)], fill=A(YEL), width=6)
        tag(d, (x + 4, SEA + 2 * M1 + 50), "深さ 約2m", 52, YEL, cl(s["depth"] * 2 - 1))
    if s["man"] > .01:
        man(d, 712, SEA + 2 * M1, 1.7 * M1, 0, s["man"])
    if s["mouth"] > .01:
        tag(d, (330, 420), "砂の丘と 細い口", 50, (240, 214, 160), s["mouth"])
        arrow(d, (150, SEA + 26), (150 + 250 * cl(s["mouth"]), SEA + 26), WHITE, 9, s["mouth"], 32)
    if s["mudq"] > .01:                                          # 藩の考え: 泥がわいて海をうめる
        for i in range(34):
            x = 500 + (i * 61.8) % 1070
            if low[int(x)]:
                u = (c.t * .5 + i * .37) % 1
                y = gy(x) - u * 80 * cl(s["mudq"])
                r = 12 + 16 * u
                d.ellipse([x - r, y - r, x + r, y + r], fill=A((110, 84, 58), (1 - u) * .9))
        tag(d, (960, 330), "下から 泥がわいた？", 58, (240, 196, 150), cl(s["mudq"] * 2))
    if .01 < s["up"] < .995:
        for x in (520, 760, 1050, 1310, 1560):
            y = 880 - 14 * math.sin(c.t * 3)
            arrow(d, (x, y), (x, y - 76), (255, 150, 90), 15, cl(s["up"] * 3), 42)
    if 0 < s["up"] < .98:                                        # 水が外へ
        for i in range(12):
            x = 520 - (c.t * 260 + i * 44) % 480
            d.line([(x, SEA + 4 + i % 4 * 4), (x + 34, SEA + 4 + i % 4 * 4)], fill=A(WHITE, .8), width=5)
    if s["door"] > .01:                                          # 部屋のドアと同じくらい
        x, hh = 330, 2 * M1 * cl(s["door"]) * 1.0
        yb = 420
        d.rectangle([x - 42, yb - hh, x + 42, yb], fill=(150, 104, 66), outline=(84, 56, 36), width=5)
        d.ellipse([x + 20, yb - hh * .5 - 6, x + 32, yb - hh * .5 + 6], fill=(230, 200, 120))
        man(d, x + 96, yb, 1.7 * M1, 0, cl(s["door"] * 2 - 1))
        tag(d, (x + 14, yb + 46), "ドア 約2m", 46, YEL, cl(s["door"] * 2 - 1))
    if s["slide"] > .01:                                         # 山のかたまりが運ばれてくる
        pass
    tx(d, (130, 660), "日本海", 46, (206, 230, 250))
    end(img, c, "昔の海のしくみの図。高さは大きく描いています")


def man(d, x, y, h, t=0., a=1.0):
    """立つ人の影絵。"""
    q = 3 * math.sin(t * 6) * h / 70
    col = A((34, 40, 54), a)
    d.ellipse([x - h * .085, y - h, x + h * .085, y - h * .82], fill=col)
    d.rounded_rectangle([x - h * .12, y - h * .80, x + h * .12, y - h * .42], int(h * .06), fill=col)
    for e in (-1, 1):
        d.line([(x + e * h * .05, y - h * .44), (x + e * (h * .07 + q), y)], fill=col, width=max(3, int(h * .085)))
        d.line([(x + e * h * .12, y - h * .74), (x + e * h * .17 - q * .6, y - h * .40)], fill=col, width=max(3, int(h * .06)))


# ---- 島の中の岩 ----
ROCK0 = dict(wave=0., sand=0., no=0., cut=0., whole=0., crack=0., names=0., age=0.)


@lru_cache(maxsize=1)
def _cells():
    """くだけた溶岩: 点ごとに、どのかけらか・ふちまでの遠さ。"""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(6)
    p = np.c_[rng.uniform(-50, W + 50, 620), rng.uniform(150, H + 50, 620)]
    yy, xx = np.mgrid[0:H:2, 0:W:2]
    n = kit._vnoise(H // 2, W // 2, 30, 10, 4)
    n = n / np.abs(n).max() * 16
    dd, k = cKDTree(p).query(np.c_[(xx + n).ravel(), (yy + n[::-1]).ravel()], k=2)
    e = (dd[:, 1] - dd[:, 0]).reshape(xx.shape).astype(np.float32)
    sh = rng.uniform(.72, 1.22, 620)[k[:, 0]].reshape(xx.shape).astype(np.float32)
    return cv2.resize(e, (W, H)), cv2.resize(sh, (W, H), interpolation=cv2.INTER_NEAREST)


@rgb
def draw_rock(img, t, c):
    s = state(c, ROCK0)
    x = np.arange(W, dtype=np.float32)
    u = np.clip(1 - ((x - 960) / 700) ** 2, 0, 1)
    g = 840 - 540 * u ** .62 + 9 * np.sin(x * .03) + 5 * np.sin(x * .09)
    a = sky().copy()
    Y = np.arange(H)[:, None]
    de = Y - g[None]
    a = np.where((de > 0)[..., None], tex((86, 116, 62), 3, 34, .3), a)
    a = np.where(((Y > 838) & (de > 0))[..., None], tex((126, 152, 78), 4, 60, .15), a)
    if s["cut"] > .01:                                           # 切り口(左からひらく)
        e, sh = _cells()
        k = cl(s["crack"])
        lava = np.array((128, 112, 108), np.float32)[None, None] * (1 + (sh - 1) * k)[..., None] * (tex((200, 200, 200), 9, 14, .3) / 200)
        gap = np.clip(1 - e / (1 + 7 * k), 0, 1)[..., None] * k
        lava = lava * (1 - gap) + np.array((58, 44, 38), np.float32) * gap
        mk = (de > 26) & (Y < 838) & (x[None] < 260 + 1400 * cl(s["cut"]))
        a = np.where(mk[..., None], lava, a)
        a = np.where(((de > 8) & (de <= 26) & (x[None] < 260 + 1400 * cl(s["cut"])))[..., None], tex((110, 82, 58), 6, 30, .2), a)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    for i, (px, q) in enumerate(((620, 190), (800, 230), (1010, 250), (1190, 220), (1350, 180))):
        paste(img, pine(i, q), px - q / 2, g[px] - q * .95)
    d = ImageDraw.Draw(img, "RGBA")
    if s["wave"] > .01 and s["cut"] < .5:
        for i in range(7):
            X = 120 + i * 36 + 46 * math.sin(c.t * 1.7 + i)
            d.arc([X - 70, 770 - i * 9, X + 70, 850 - i * 9], 180, 350, fill=A((70, 150, 210), s["wave"]), width=13)
    for i, (nm, k) in enumerate((("波が けずり残した岩？", s["wave"]), ("砂が つもった山？", s["sand"]))):
        o = cl(k) * cl(1 - s["cut"] * 2)
        q = (430, 250) if i == 0 else (1490, 250)
        tag(d, q, nm, 56, WHITE, o)
        if s["no"] > .01 and o > .1:
            for e in (-1, 1):
                d.line([(q[0] - 90, q[1] - e * 60), (q[0] + 90, q[1] + e * 60)], fill=A(RED, cl(s["no"]) * o), width=18)
    if s["names"] > .01:
        tag(d, (960, 660), "火山の岩（溶岩）", 60, (255, 190, 150), s["names"])
    if s["age"] > .01:
        tag(d, (960, 780), "ひびだらけ", 60, YEL, s["age"])
    end(img, c, "出典：中野俊（1993）をもとにした、島の中の図")


# ---- 年輪 ----
RING0 = dict(log=0., cut=0., slide=0., mark=0., count=0.)


@lru_cache(maxsize=1)
def widths():
    r = np.random.default_rng(466)
    return 13 + 9 * r.beta(1.4, 1.8, 150)


@rgb
def draw_ring(img, t, c):
    s = state(c, RING0)
    a = tex((94, 76, 58), 7, 60, .3) * np.linspace(1.15, .6, H, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    lo = cl(1 - s["cut"] * 1.6)
    if lo > .01:                                                 # 土にうまった木
        X0, Y0 = 420 - 260 * (1 - lo), 620
        for i in range(60):
            q = ((i * 197) % W, 240 + (i * 131) % 600)
            r = 12 + (i * 7) % 30
            d.ellipse([q[0] - r, q[1] - r * .8, q[0] + r, q[1] + r * .8], fill=A((122, 108, 98), .55))
        d.polygon([(X0, Y0 - 90), (X0 + 1080, Y0 - 190), (X0 + 1080, Y0 - 10), (X0, Y0 + 110)], fill=A((118, 80, 50), lo))
        for i in range(7):
            d.line([(X0 + 20, Y0 - 70 + i * 26), (X0 + 1070, Y0 - 172 + i * 25)], fill=A((84, 54, 34), lo), width=5)
        for i in range(9, 0, -1):
            r = i / 9
            d.ellipse([X0 - 70 * r, Y0 + 10 - 102 * r, X0 + 70 * r, Y0 + 10 + 102 * r], fill=A((206, 164, 110) if i % 2 else (166, 118, 74), lo))
        tag(d, (960, 280), "岩なだれに うまった木", 58, YEL, lo * cl(s["log"]))
    if s["cut"] > .3:
        o = cl((s["cut"] - .3) * 2)
        wd = widths()
        ed = np.r_[0, np.cumsum(wd)]
        off = 520 * (1 - cl(s["slide"]))

        def strip(x0, y, n0, n1, col, dk):
            for i in range(n0, n1):
                x = x0 + ed[i] - ed[0]
                if -40 < x < W:
                    d.rectangle([x, y, x + wd[i], y + 150], fill=A(col, o))
                    d.rectangle([x + wd[i] - 4, y, x + wd[i], y + 150], fill=A(dk, o))
        strip(150, 330, 0, 92, (222, 190, 140), (138, 92, 56))
        strip(150 + off, 560, 22, 70, (196, 150, 100), (104, 66, 40))
        tx(d, (150, 290), "年が わかっている木", 46, WHITE, o, "lm")
        tx(d, (150 + off + ed[22], 752), "うもれていた木", 46, WHITE, o, "lm")
        if s["slide"] > .9:
            for i in range(24, 70, 5):
                x = 150 + ed[i]
                d.line([(x, 484), (x, 556)], fill=A(YEL, cl(s["slide"] * 10 - 9)), width=5)
        if s["mark"] > .01:
            x = 150 + ed[70]
            d.line([(x, 320), (x, 320 + 400 * cl(s["mark"]))], fill=A(RED), width=9)
            tag(d, (min(x + 40, 1560), 800), "最後の年輪", 52, (255, 170, 150), cl(s["mark"] * 2 - 1))
    end(img, c, "年輪のしくみの図。出典：にかほ市の資料")


# ---- 古い文書 ----
DOC = {
    "y1690": ("1690年の 約束", ["島々を、", "畑には、", "いたしません。"], "塩越の村から、本荘藩へ"),
    "y1709": ("1709年の 島の名簿", [("駒留島", "喜楽院"), ("みさご島", "蚶満寺"), ("りうご島", "町　三郎兵衛"), ("めぐり島", "浄専寺"), ("さいの神森", "塩越惣村中"), ("妙見島", "東福院")], "島の名前と、番人"),
    "y1709b": ("同じ名簿の ただし書き", ["だんだん崩れて、", "石ばかり多く、", "土の所は、少し。"], "島のようす"),
    "y1804": ("幕府への とどけ", ["泥涌き出で", "埋まる"], "本荘藩から、江戸の幕府へ"),
    "y1790": ("1790年の 命令", ["崩した者は、", "もとの形に、もどす。", "石垣を、つむ。", "木を、植える。"], "本荘藩から、塩越へ"),
    "y1810": ("1810年 覚林の 手紙", ["寺の庭の前の、", "水たまりだけは、", "うめないでほしい。"], "蚶満寺の和尚から、本荘藩へ"),
    "ymiya": ("閑院宮家の 手紙", ["名高い景色を、", "田んぼにするとは、", "どういうことか。"], "京都の宮家から、本荘藩へ"),
}
DOC0 = dict(n=0., hl=0., sum=0., q=0.)


@lru_cache(maxsize=1)
def paper():
    n = kit._vnoise(H, W, 160, 12, 12)
    n = n / np.abs(n).max()
    n2 = cv2.GaussianBlur(np.random.default_rng(1).standard_normal((H, W)).astype(np.float32), (0, 0), 1.2)
    a = np.array((228, 210, 172), np.float32) * (1 + .07 * n + .05 * n2)[..., None]
    b = tex((70, 54, 42), 3, 200, .25) * np.linspace(1, .7, H, dtype=np.float32)[:, None, None]
    m = np.zeros((H, W), np.float32)
    cv2.rectangle(m, (170, 130), (1750, 850), 1, -1)
    m2 = cv2.GaussianBlur(m, (0, 0), 14)[..., None]
    b = b * (1 - .45 * np.roll(m2, (14, 10), (0, 1)))
    m = cv2.GaussianBlur(m, (0, 0), 1)[..., None]
    return Image.fromarray((a * m + b * (1 - m)).clip(0, 255).astype(np.uint8))


def vtext(d, x, y, text, size, col, a, pitch=1.12):
    """縦書き。"""
    if a < .02:
        return
    f, col = sg.F(MIN, size), lerp((228, 210, 172), col, a)      # 字の透明度は効かないので、紙の色から濃くする
    for ch in text:
        if ch in "、。":
            d.text((x + size * .62, y - size * .74), ch, font=f, fill=A(col), anchor="mm")
            y += size * .42
            continue
        if ch == "　":
            y += size * .5
            continue
        d.text((x, y), ch, font=f, fill=A(col), anchor="mm")
        y += size * pitch


@rgb
def draw_doc(img, t, c):
    s, st = state(c, DOC0), c.seg["scene"]["st"]
    title, rows, sub = DOC[st["doc"]]
    img.paste(paper(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    ink = (40, 30, 26)
    names = isinstance(rows[0], tuple)
    vtext(d, 1650, 210, title.split(" ")[0] if not names else "名簿", 62, (150, 40, 30), 1)
    if names:
        for i, (a0, b0) in enumerate(rows):
            k = cl(s["n"] - i * .5)
            x = 1480 - i * 218
            if s["hl"] > .01:
                d.rectangle([x - 52, 500, x + 52, 820], fill=A((255, 214, 90), .55 * cl(s["hl"] * 3 - i * .35)))
            vtext(d, x, 200, a0, 64 if len(a0) < 5 else 56, ink, k)
            d.line([(x, 486), (x, 500)], fill=A(ink, k * .5), width=3)
            vtext(d, x, 540, b0, 46, (60, 48, 110), cl(s["hl"] * 3 - i * .35), 1.06)
        if s["sum"] > .01:
            tag(d, (960, 112), "合わせて 81", 62, YEL, s["sum"])
    else:
        size, gap = (104, 250) if len(rows) < 4 else (84, 230)
        if max(len(r) for r in rows) < 6:
            size, gap = 120, 290
        x0 = 1330 if len(rows) > 2 else 1180
        for i, r in enumerate(rows):
            k = cl(s["n"] - i)
            x = x0 - i * gap
            d.line([(x + gap * .5, 180), (x + gap * .5, 800)], fill=A((150, 120, 90), .4), width=3)
            vtext(d, x, 230, r, min(size, int(590 / (len(r) * 1.02))), ink, k)
    if s["q"] > .01:
        tx(d, (570, 480), "なぜ？", 120, (200, 40, 30), s["q"])
    y = 884
    _ = y
    if not names:
        x = 300
        vtext(d, x, 220, sub.replace("、", "　"), 40, (110, 90, 74), .9)
    end(img, c, "出典：長谷川成一（1992・2009）。今の言葉に直した物" if st["doc"] != "y1804" else "出典：長谷川成一（1992）")


# ---- 年表 ----
EV = [(1689, "芭蕉が 来る", 0, 100), (1690, "畑にしない 約束", 1, 95), (1709, "島の名簿", 0, 200), (1770, "潮が 入らない", 1, 95), (1788, "古川古松軒", 0, 100), (1790, "崩すな の命令", 1, 215), (1804, "地震", 0, 200), (1806, "田んぼの工事", 1, 95), (1810, "覚林の手紙", 0, 100), (1818, "覚林 つかまる", 1, 215), (1934, "天然記念物", 0, 100)]
YEAR0 = dict(y=1680., z=1., foc=1750., guard=0., back=0.)


@rgb
def draw_years(img, t, c):
    s = state(c, YEAR0)
    a = tex((34, 44, 58), 4, 240, .25) * np.linspace(1.1, .75, H, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    X = lambda y: 960 + (y - s["foc"]) * 8.6 * s["z"]
    by = 470
    if s["guard"] > .01:                                         # 島を守ろうとした 100 年
        x0, x1 = X(1690), X(1690 + 100 * cl(s["guard"]))
        d.rectangle([x0, by - 20, x1, by + 20], fill=A((120, 190, 96), .9))
    d.line([(0, by), (W, by)], fill=A((150, 160, 170), .5), width=8)
    d.line([(0, by), (X(s["y"]), by)], fill=A(YEL), width=8)
    for y in range(1680, 1951, 10):
        if 0 < X(y) < W:
            d.line([(X(y), by - (16 if y % 50 == 0 else 9)), (X(y), by + (16 if y % 50 == 0 else 9))], fill=A(WHITE, .7), width=3)
            if y % 50 == 0:
                tx(d, (X(y), by + 46), str(y), 34, (170, 180, 190))
    only = c.seg["scene"]["st"].get("only")
    for y, nm, lo, hh in EV:
        if only and y not in only:
            continue
        k = cl((s["y"] - y) / 3 + .5)
        x = X(y)
        if k < .02 or not 60 < x < W - 60:
            continue
        hh *= k
        yy = by + hh + 30 if lo else by - hh
        d.line([(x, by), (x, yy)], fill=A(YEL, .8), width=4)
        r = 12 + (6 * math.sin(c.t * 4) if abs(s["y"] - y) < 4 else 0)
        col = (255, 130, 100) if y == 1804 else YEL
        d.ellipse([x - r, by - r, x + r, by + r], fill=A(col))
        tx(d, (x, yy + (-36 if not lo else 36)), str(y) + "年", 42, col, k)
        tx(d, (x, yy + (-84 if not lo else 84)), nm, 48, WHITE, k)
    end(img, c, "出典：長谷川成一（1992・2009）", .6)


# ---- 倒れた家 ----
HOME0 = dict(fall=0., num=0., shake=0.)


def house(d, x, y, u, k):
    """家 1 軒。k で倒れる。"""
    q = k * 1.0
    sk = u * .55 * q
    hh = u * (.46 - .34 * q)
    d.polygon([(x - u * .42, y), (x + u * .42, y), (x + u * .42 + sk, y - hh), (x - u * .42 + sk, y - hh)], fill=(176, 150, 116))
    d.rectangle([x - u * .10 + sk * .4, y - hh * .8, x + u * .10 + sk * .4, y], fill=(84, 62, 48))
    r = u * (.40 - .12 * q)
    d.polygon([(x - u * .60 + sk, y - hh), (x + u * .60 + sk, y - hh + u * .1 * q), (x + u * .24 + sk * 1.3, y - hh - r), (x - u * .24 + sk * 1.3, y - hh - r)], fill=(120, 98, 66) if k < .5 else (96, 78, 58), outline=(60, 46, 34))


@rgb
def draw_homes(img, t, c):
    s = state(c, HOME0)
    a = sky(1).copy()
    Y = np.arange(H)[:, None]
    a = np.where((np.broadcast_to(Y, (H, W)) > 330)[..., None], tex((66, 72, 66), 5, 80, .25), a)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    stay = {3, 11, 18}                                           # 20 軒のうち 3 軒が残る = 85% が倒れた
    for i in range(20):
        r, q = divmod(i, 7) if i < 14 else (2, i - 14)
        y = 470 + r * 165
        u = 170 + r * 22
        x = 220 + q * 248 + (124 if r == 2 else 0) + 8 * math.sin(c.t * 41 + i) * s["shake"]
        house(d, x, y, u, 0 if i in stay else sg.ease(cl(s["fall"] * 5 - (i * 7 % 20) * .2)))
    if s["num"] > .01:
        tag(d, (960, 250), "20軒のうち 17軒", 76, YEL, s["num"])
    end(img, c, "出典：長谷川成一（1992）の85％を、20軒の図にした物")


# ---- 水そう ----
TANK0 = dict(up=0., depth=1., out=0.)


@rgb
def draw_tank(img, t, c):
    s = state(c, TANK0)
    a = tex((58, 72, 88), 4, 260, .2) * np.linspace(1.2, .7, H, dtype=np.float32)[:, None, None]
    a[860:] = tex((104, 80, 60), 6, 90, .2)[860:]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x0, x1, top, bot = 480, 1440, 430, 800
    wl, f0 = 466, 640
    fl = f0 - (f0 - wl + 6) * cl(s["up"])
    d.rectangle([x0, fl, x1, bot], fill=(142, 116, 86))
    for i in range(60):
        q = (x0 + 12 + (i * 157) % (x1 - x0 - 24), fl + 12 + (i * 71) % max(int(bot - fl - 16), 1))
        d.ellipse([q[0] - 6, q[1] - 4, q[0] + 6, q[1] + 4], fill=(170, 144, 110))
    ll = wl - 22 * cl(s["up"] * 4) * cl((1 - s["up"]) * 8)       # 上がるとふちまで来て、こぼれる
    if fl > ll:
        d.polygon([(x0, ll + 4 * math.sin(c.t * 3)), (x1, ll + 4 * math.sin(c.t * 3 + 2)), (x1, fl), (x0, fl)], fill=A((84, 172, 222), .85))
    for h, x in ((225, 720), (262, 960), (212, 1200)):           # 島
        d.pieslice([x - 90, fl - h, x + 90, fl + h], 180, 360, fill=(88, 122, 66))
    if .03 < s["up"] < .99:
        for i in range(46):
            e = -1 if i % 2 else 1
            u = (c.t * 1.3 + i * .618) % 1
            x = (x0 if e < 0 else x1) + e * (14 + 44 * u ** .5 + (i % 5) * 5)
            y = top - 12 + (bot - top + 40) * u ** 2
            d.ellipse([x - 8, y - 12, x + 8, y + 12], fill=A((126, 200, 238), .85))
    d.line([(x0, top), (x0, bot), (x1, bot), (x1, top)], fill=A((214, 232, 240), .95), width=10)
    if s["depth"] > .01:
        o = cl(s["depth"]) * cl(1 - s["up"] * 4)
        d.line([(x0 + 70, wl), (x0 + 70, f0)], fill=A(YEL, o), width=8)
        tag(d, (x0 + 210, (wl + f0) / 2), "約2m", 56, YEL, o)
    if s["up"] > .01:
        for x in (600, 840, 1080, 1320):
            y = 900 - 12 * math.sin(c.t * 4)
            arrow(d, (x, y), (x, y - 80), (255, 150, 90), 16, cl(s["up"] * 3), 44)
        tag(d, (960, 730), "底が 約2m 上がる", 56, (255, 190, 150), cl(s["up"] * 2 - .4))
    end(img, c, "しくみの図")


# ---- 3 つの「だれか」 ----
WHO0 = dict(n=0., a=0., b=0., k=0.)


@lru_cache(maxsize=1)
def panels():
    def shot(pos, look, fov, **k):
        cam = w.Cam(pos, look, 600, 620, fov)
        im = Image.fromarray(w.render(cam, q=1, far=120., fog=60., **k))
        pines(im, cam)
        return im
    return [shot((9.6, -5.6, 1.15), (12.2, -13.15, 1.62), 40), shot((-.15, -.55, .06), (.1, .4, .0), 62, old=1., level=.0022, refl=1.), shot((-.30, -.03, .016), (-.2, .12, .009), 60, refl=1., green=1.)]


@rgb
def draw_who(img, t, c):
    s = state(c, WHO0)
    a = tex((30, 38, 50), 4, 260, .2)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for i, (q, ans) in enumerate((("島を 置いた", "山"), ("海を 消した", c.seg["scene"]["st"].get("ans", "地震と 時間")), ("島を 残した", "人"))):
        k = cl(s["n"] - i)
        if k < .02:
            continue
        x, y = 60 + i * 605, 170 + 60 * (1 - sg.ease(k))
        z = 1.04 + .03 * math.sin(c.t * .5 + i)
        im = panels()[i].resize((int(590 * z), int(610 * z)), Image.BILINEAR)
        o = int((im.width - 590) / 2)
        im = im.crop((o, o, o + 590, o + 610))
        an = cl((s["a"], s["b"], s["k"])[i])
        im = Image.blend(Image.new("RGB", im.size, (16, 20, 28)), im, .45 * k + .5 * an)
        img.paste(im, (int(x), int(y)))
        d.rectangle([x, y, x + 590, y + 610], outline=A(YEL if an > .5 else (170, 180, 190), k), width=5)
        tx(d, (x + 295, y + 70), q, 66, WHITE, k)
        if an < .5:
            tx(d, (x + 295, y + 350), "だれ？", 120, YEL, k * (1 - an * 2))
        else:
            tx(d, (x + 295, y + 520), ans, 110 if len(ans) < 3 else 84, YEL, an * 2 - 1)
    end(img, c, "出典：国土地理院（標高・空中写真）をもとに作成")


_ = (lerp, SEC0)
