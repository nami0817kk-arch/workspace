"""琵琶湖の回の図。sec 地面の断面(沈む・うまる)／lake いまの湖の東西の断面／time 440万年の帯／fossil 河原の地層と化石／
fish ナマズ／bore 掘った柱／snail 巻き貝／bucket バケツ。scene.py の終わりから読む(部品は scene.py)。"""
import math
import sys
from functools import lru_cache

import cv2
import numpy as np
import tfig
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, lerp, rgb, tag, tx
from naze import kit
from PIL import Image, ImageDraw

_s = sys.modules["scene"]                                         # 読みかけの scene.py
S, pen, pulse, put, STEG = _s.S, _s.pen, _s.pulse, _s.put, _s.STEG
end = tfig.end
WATER = (52, 132, 206)


# ---- 地面の断面 ------------------------------------------------------------------------------------------
GY = 430                                                          # 地面の高さ
X_ = np.arange(W, dtype=np.float32)
Y_ = np.arange(H, dtype=np.float32)[:, None]


@lru_cache(maxsize=1)
def _tex():
    lay = np.array([176, 150, 108], np.float32) * (1 + .16 * np.sin(Y_ / 7.5 + kit._vnoise(H, W, 260, 60, 3) * 1.6))[..., None]
    return tfig.tex((92, 84, 82), 5, 90, .2), lay.astype(np.float32), tfig.tex((116, 140, 70), 6, 30, .2)


def bowl(xc, hw):
    return np.clip(np.cos(np.clip((X_ - xc) / hw, -1, 1) * math.pi / 2), 0, 1) ** .75


def ground(img, basins, t, shift=0.0):
    """basins: [(真ん中 x, 半分の幅, 沈んだ深さ, うまった割合)]。地面・うめた土の層・水を塗る。"""
    rock, lay, _ = _tex()
    base = np.full(W, GY, np.float32) + 5 * np.sin(X_ / 90) + 3 * np.sin(X_ / 33)
    floor, fill = base.copy(), base.copy()
    for xc, hw, dep, f in basins:
        b = bowl(xc, hw) * dep
        floor = np.maximum(floor, base + b)
        fill = np.where(b > .5, base + np.maximum(b * (1 - min(f, 1)), 0), fill)
    out = tfig.sky().copy()
    out = np.where((Y_ >= floor)[..., None], rock, out)
    # 層は、底の形に沿ってたわむ
    d = floor - base
    yy = np.clip(Y_ - d * np.clip((Y_ - base) / np.maximum(d, 1), 0, 1) * .55, 0, H - 1)
    lay2 = cv2.remap(lay, np.tile(X_, (H, 1)).astype(np.float32), yy.astype(np.float32), cv2.INTER_LINEAR)
    out = np.where(((Y_ >= fill) & (Y_ < floor))[..., None], lay2, out)
    wl = base + 10
    wet = (Y_ >= wl) & (Y_ < fill)
    depth = np.clip((Y_ - wl) / 220, 0, 1)[..., None]
    out = np.where(wet[..., None], np.array(WATER, np.float32) * (1.1 - .55 * depth) + 8 * np.sin(X_ / 40 + t * 2)[None, :, None], out)
    grass = (Y_ >= base - 8) & (Y_ < base + 6) & ~(fill > base + 14)[None]
    out = np.where(grass[..., None], np.array([104, 140, 66], np.float32), out)
    if abs(shift) > .5:
        out = np.roll(out, int(shift), axis=1)
    img.paste(Image.fromarray(out.clip(0, 255).astype(np.uint8)), (0, 0))
    return base, floor, fill


def cross(d, x, y, r, k):
    for q in (-1, 1):
        d.line([(x - r * k, y - r * k * q), (x + r * k, y + r * k * q)], fill=A(RED, k), width=20)


@rgb
def draw_sec(img, t, c):
    s = S(c)
    st = int(round(c.seg["scene"]["st"]["st"]))
    if st == 0:                                                  # 2 つの考え
        sl = s["slide"]
        x1 = 480 + 330 * cl(sl) + 260 * cl(sl - 1)
        ground(img, [(x1, 250, 150, .35), (1500, 280, 170, .3)] if sl < .02 or sl > .02 else [], t)
        d = pen(img)
        tx(d, (480, 380), "伊賀", 46, WHITE)
        tx(d, (1500, 380), "いまの琵琶湖", 46, WHITE)
        tx(d, (90, 800), "南", 44, (220, 226, 232))
        tx(d, (1830, 800), "北", 44, (220, 226, 232))
        if s["flow"] > .02:
            for i in range(9):
                u = (t * .3 + i / 9) % 1
                x, y = 640 + 700 * u, GY - 26 - 40 * math.sin(u * math.pi)
                d.ellipse([x - 16, y - 11, x + 16, y + 11], fill=A((90, 180, 250), cl(s["flow"])))
            arrow(d, (660, 290), (1280, 290), (110, 200, 255), 16, cl(s["flow"]), 54)
            tag(d, (960, 230), "水が 流れた？", 52, WHITE, cl(s["flow"]) * (1 - cl(s["x1"])))
        if sl > .02:
            arrow(d, (620, 640), (1260, 640), ORG, 24, cl(sl), 66)
            tag(d, (960, 720), "地面ごと すべった？", 52, WHITE, cl(sl) * (1 - cl(s["x2"])))
            if sl > 1.02:
                d.rounded_rectangle([330, 455, 630, 590], 16, outline=A(YEL, cl(sl - 1)), width=7)
                tx(d, (480, 520), "何も 残らない", 40, YEL, cl(sl - 1))
        for k, y, n in ((s["x1"], 312, "水が 流れた"), (s["x2"], 700, "地面が すべった")):
            if k > .02:
                tag(d, (960, y), n, 52, (190, 196, 204), cl(k))
                cross(d, 960, y, 46, cl(k))
        return end(img, c, "しくみを見せる概念図")
    if st == 1:                                                  # 1 つの湖がうまる
        dep = 250 + 20 * s["sink"]
        f = min(.12 + .44 * s["fill"], 1.0)
        base, floor, fill = ground(img, [(960, 620, dep, f)], t)
        d = pen(img)
        if f < .97:
            tx(d, (960, GY + 44 + 0 * f), "湖", 54, WHITE, cl((.8 - f) * 5))
        else:
            tx(d, (960, GY - 60), "陸になった", 54, WHITE, cl((f - .97) * 40))
        if s["fill"] > .02 and f < .97 or s["river"] > .02:      # 川が運ぶ土
            for i in range(26):
                u = (t * .35 + i / 26) % 1
                x = 120 + 700 * u
                y = GY - 12 if x < 400 else GY + 10 + (x - 400) * .5 * (1 - f)
                d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=A((206, 170, 110)))
            arrow(d, (90, 370), (380, 370), (206, 170, 110), 16, 1, 50)
            tx(d, (230, 320), "川が運ぶ 土と砂", 42, WHITE)
        if s["deep"] > .02:
            tag(d, (1500, 330), "波が とどかない", 46, WHITE, s["deep"])
            arrow(d, (1370, 370), (1080, 610), WHITE, 8, s["deep"], 34)
            for i in range(30):
                u = (t * .12 + i / 30) % 1
                x = 700 + (i * 97) % 520
                yb = float(fill[int(x)])
                d.ellipse([x - 4, GY + 20 + (yb - GY - 24) * u, x + 4, GY + 28 + (yb - GY - 24) * u], fill=A((226, 214, 190), .85 * s["deep"]))
        if s["stop"] > .02:
            tag(d, (960, 790), "沈みが 止まる", 50, YEL, s["stop"])
        elif s["sink"] > .02:
            for x in (720, 960, 1200):
                arrow(d, (x, 720), (x, 790 + 10 * pulse(c)), YEL, 12, 1, 40)
        return end(img, c, "しくみを見せる概念図")
    if st == 2:                                                  # いまの湖: 沈む・うまる
        k = s["sink"]
        dep = 150 + 95 * k
        filled = cl(s["fill"])
        f = filled * (dep - 118) / dep
        base, floor, fill = ground(img, [(960, 640, dep, f)], t)
        d = pen(img)
        tx(d, (960, GY + 56), "琵琶湖", 50, WHITE)
        if k > .02:
            for x in (700, 960, 1220):
                y = min(float(floor[x]) + 20, 760)
                arrow(d, (x, y), (x, y + 62 + 10 * pulse(c)), YEL, 12, cl(k * 2), 40)
        labs = ((.02, 1.2, "1年に 1〜2mm"), (1.4, 2.02, "1万年で 10〜20m"))
        if filled < .3:
            for a_, b_, n in labs:
                if a_ < k <= b_:
                    tag(d, (960, 250), n, 58, YEL, cl((k - a_) * 3))
        else:
            for i in range(20):
                u = (t * .35 + i / 20) % 1
                x = 60 + 760 * u
                y = GY - 12 if x < 330 else GY + 14 + (x - 330) * .22
                d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=A((206, 170, 110)))
            tx(d, (210, 350), "川が運ぶ 土", 42, WHITE, filled)
            tx(d, (960, float(fill[960]) + 40), "かくれた 厚い泥", 42, WHITE, cl((dep - 300) / 60) * filled)
        return end(img, c, "しくみを見せる概念図。高さと深さは強調")
    # st 3: 4 つの場所が、順に沈んで、うまる
    xs, ns = (250, 710, 1170, 1630), ("伊賀", "甲賀", "湖東", "いまの琵琶湖")
    act = [1.0, s["s2"], s["s3"], s["s4"]]
    bs = []
    for i, a in enumerate(act):
        nxt = act[i + 1] if i < 3 else 0
        bs.append((xs[i], 215, 185 * cl(a * 2), .22 + .78 * kit.ease(cl(nxt * 1.4))))
    base, floor, fill = ground(img, bs, t)
    d = pen(img)
    for i, a in enumerate(act):
        nxt = act[i + 1] if i < 3 else 0
        tx(d, (xs[i], 370), ns[i], 44, WHITE)
        live = cl(a * 2) * (1 - cl(nxt * 1.6))
        if live > .02:
            for dx in (-60, 60):
                arrow(d, (xs[i] + dx, 660), (xs[i] + dx, 730 + 10 * pulse(c)), YEL, 13, live, 42)
            tx(d, (xs[i], 780), "沈む", 44, YEL, live)
        elif a > .3 or i == 0:
            tx(d, (xs[i], 700), "止まった", 38, (206, 212, 220), cl(nxt * 2 - .4))
    if s["s4"] > .3:
        arrow(d, (300, 300), (1600, 300), YEL, 14, cl(s["s4"]), 54)
    tx(d, (60, 840), "南", 40, (220, 226, 232))
    tx(d, (1860, 840), "北", 40, (220, 226, 232))
    if s["q"] > .02:
        tx(d, (960, 600), "？", 230, YEL, cl(s["q"]) * (.6 + .4 * pulse(c)), font="meiryob.ttc")
    end(img, c, "しくみを見せる概念図。じっさいの移り変わりは、もっとこみ入っている")


# ---- いまの湖の東西の断面 --------------------------------------------------------------------------------
@rgb
def draw_lake(img, t, c):
    s = S(c)
    p = cl(s["p"])
    up, dn = 36 * s["up"], 30 * s["down"]
    rock, lay, _ = _tex()
    wl = 470 + 0 * dn
    xf = 640                                                     # 断層(西の岸)
    mt = np.interp(X_, [0, 120, 330, 480, 600, 640], [250, 210, 230, 330, 440, 462]) - up + 6 * np.sin(X_ / 34)
    fl = np.interp(X_, [640, 700, 800, 950, 1250, 1500, 1640, 1700, W], [476, 640, 700, 690, 610, 540, 480, 462, 446]) + dn * np.interp(X_, [640, 900, 1700, W], [1, 1, .1, 0])
    surf = np.where(X_ < xf, mt, fl)
    a = tfig.sky().copy()
    a = np.where((Y_ >= surf)[..., None], rock, a)
    mud = np.where(X_ >= xf, surf + np.interp(X_, [640, 800, 1500, 1800], [130, 170, 90, 30]), 0)
    a = np.where(((Y_ >= surf) & (Y_ < mud))[..., None], lay, a)
    wet = (Y_ >= wl) & (Y_ < fl) & (X_ >= xf - 4)
    a = np.where(wet[..., None], np.array(WATER, np.float32) * (1.1 - .6 * np.clip((Y_ - wl) / 240, 0, 1))[..., None] + 7 * np.sin(X_ / 44 + t * 2)[None, :, None], a)
    gr = (Y_ >= surf - 6) & (Y_ < surf + 12) & ((X_ < xf - 10) | (X_ > 1690))
    a = np.where(gr[..., None], np.array([84, 120, 62], np.float32), a)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    tx(d, (70, 830), "西", 44, (224, 230, 236))
    tx(d, (1850, 830), "東", 44, (224, 230, 236))
    tx(d, (1240, 510), "琵琶湖", 44, WHITE, p * (1 - cl(s["deep"] * 2) * .0))
    if s["deep"] > .02:
        k = cl(s["deep"])
        d.line([(840, wl), (840, wl + (float(fl[840]) - wl) * k)], fill=A(YEL), width=8)
        for y in (wl, wl + (float(fl[840]) - wl) * k):
            d.line([(818, y), (862, y)], fill=A(YEL), width=8)
        tx(d, (866, 590), "約104m", 46, YEL, k * (1 - cl(s["west"] * 2)), anchor="lm")
    if s["bld"] > .02:
        k = cl(s["bld"])
        h = (float(fl[1010]) - wl) * k
        d.rectangle([1090, float(fl[1090]) - h * .94, 1160, float(fl[1090])], fill=A((206, 214, 224), .95 * k))
        for i in range(30):
            y = float(fl[1090]) - h * .94 * (i + .5) / 30
            d.line([(1096, y), (1154, y)], fill=A((70, 90, 120), k), width=2)
        tx(d, (1176, 650), "30階建て", 40, WHITE, k, anchor="lm")
    if s["west"] > .02:
        r = 120 + 10 * pulse(c)
        d.ellipse([800 - r, 640 - r * .75, 800 + r, 640 + r * .75], outline=A(YEL, s["west"] * (1 - cl(s["fault"]) * .6)), width=8)
    if s["mt"] > .02:
        tag(d, (240, 300 - up), "西の山", 46, WHITE, s["mt"] * (1 - cl(s["up"] * 3) * .0))
    if s["fault"] > .02 or s["up"] > .02 or s["down"] > .02:
        k = max(cl(s["fault"]), cl(s["up"] * 3), cl(s["down"] * 3))
        d.line([(xf, 470), (xf - 110 * k, 470 + 400 * k)], fill=A(RED, k), width=12)
        tx(d, (xf - 60, 660), "断層", 44, (255, 150, 130), k, anchor="rm")
    if s["up"] > .02:
        for x in (330, 460):
            arrow(d, (x, 620), (x, 500 - 12 * pulse(c)), YEL, 16, cl(s["up"] * 2), 48)
    if s["down"] > .02:
        for x in (800, 960):
            arrow(d, (x, 760), (x, 830 + 8 * pulse(c)), YEL, 16, cl(s["down"] * 2), 44)
    if s["house"] > .02:
        k = cl(s["house"])
        d.line([(690, 400), (690, 280)], fill=A(YEL, k), width=7)
        d.rectangle([740, 310, 880, 400], fill=A((224, 206, 176), k))
        d.polygon([(720, 312), (810, 262), (900, 312)], fill=A((150, 84, 66), k))
        d.line([(740, 356), (880, 356)], fill=A((120, 100, 80), k), width=4)
        for x in (770, 830):
            for y in (324, 368):
                d.rectangle([x, y, x + 24, y + 20], fill=A((120, 160, 200), k))
        tx(d, (920, 340), "2階建ての 屋根ほど", 42, WHITE, k, anchor="lm")
    if s["q"] > .02:
        tx(d, (1330, 680), "？", 190, YEL, cl(s["q"]) * (.6 + .4 * pulse(c)), font="meiryob.ttc")
        tx(d, (1330, 800), "残りの 300m以上は？", 42, WHITE, cl(s["q"]))
    end(img, c, "しくみを見せる概念図。高さと深さは強調（最大の深さは滋賀県の値）")


# ---- 年代の帯 --------------------------------------------------------------------------------------------
def kx(v):
    return 150 + (440 - v) / 440 * 1620


BARS = [(400, 350, 455, 44, "伊賀の湖"), (350, 260, 455, 84, "大きな湖"), (260, 180, 455, 26, "小さな湖と沼"), (180, 90, 455, 26, ""), (90, 43, 455, 48, "南の湖"), (43, 0, 455, 92, "いまの琵琶湖")]


@rgb
def draw_time(img, t, c):
    s = S(c)
    seg = c.seg["scene"]["st"]
    d = tfig.bg(img, (30, 40, 52))
    now = s["t"]
    link = "link" in s or any("link" in f["st"] for f in c.seg["fx"] if f["k"] == "m")
    d.line([(kx(440), 700), (kx(0), 700)], fill=A(WHITE, .8), width=4)
    for v in (400, 300, 200, 100, 0):
        d.line([(kx(v), 688), (kx(v), 712)], fill=A(WHITE, .9), width=4)
        tx(d, (kx(v), 738), f"{v}万年前" if v else "いま", 32, (214, 220, 228))
    for a, b, y, h, n in BARS:
        if now >= a:
            continue
        e = max(b, now)
        k = 1.0
        if n == "":
            gone = cl(s["hole"]) if not link else cl(s["hole"])
            k = 1 - gone
            if b == 90 and now > 130 and not link and s["hole"] < .02 and s["cat"] < .02:
                k = 1.0
            if gone > .02:                                       # 湖が無いとされた時代
                x0, x1 = kx(180), kx(130)
                for x in range(int(x0), int(x1) - 8, 26):
                    d.line([(x, y - 30), (min(x + 14, x1), y - 30)], fill=A(RED, gone), width=5)
                    d.line([(x, y + 30), (min(x + 14, x1), y + 30)], fill=A(RED, gone), width=5)
                tx(d, ((x0 + x1) / 2, y - 64), "湖が 無い？", 40, (255, 150, 130), gone * (1 - cl(s["link"] * 4)))
        wv = 3 * math.sin(t * 2 + a)
        d.rounded_rectangle([kx(a) + 2, y - h / 2 + wv * .5, max(kx(e) - 2, kx(a) + 6), y + h / 2 + wv * .5], 8, fill=A(WATER, .95 * k), outline=A((150, 210, 255), k), width=3)
        if n and kx(e) - kx(a) > 60:
            up = {"小さな湖と沼": 80, "南の湖": 96}.get(n, 78)
            tx(d, ((kx(a) + kx(e)) / 2, y + (up if n in ("小さな湖と沼", "南の湖") else -h / 2 - 40)), n, 38, WHITE, .95)
    x = kx(max(now, 0))
    d.line([(x, 340), (x, 700)], fill=A(YEL, .9), width=5)
    r = 11 + 3 * pulse(c)
    d.ellipse([x - r, 700 - r, x + r, 700 + r], fill=A(YEL))
    if s["mark"] > .02:
        d.line([(kx(400), 580), (kx(350), 580)], fill=A(YEL, s["mark"]), width=7)
        for v in (400, 350):
            d.line([(kx(v), 562), (kx(v), 598)], fill=A(YEL, s["mark"]), width=7)
        tx(d, ((kx(400) + kx(350)) / 2, 630), "50万年", 46, YEL, s["mark"])
    if s["q"] > .02:
        tx(d, (kx(330), 480), "？", 150, YEL, cl(s["q"]) * (.6 + .4 * pulse(c)), font="meiryob.ttc")
    if s["link"] > .02:
        k = cl(s["link"])
        d.rounded_rectangle([kx(182), 410, kx(128), 500], 12, outline=A(YEL, k), width=7)
        tx(d, (kx(155), 370), "小さな湖が あった", 40, YEL, k)
    if s["cat"] > .02:
        put(img, "cat", kx(268), 640, 52, cl(s["cat"]), col=(230, 214, 170))
        d = pen(img)
        d.line([(kx(268), 500), (kx(268), 580)], fill=A(YEL, cl(s["cat"])), width=5)
        tx(d, (kx(268), 662), "ナマズの化石", 34, YEL, cl(s["cat"]))
    if seg.get("day"):                                           # 24 時間にちぢめた時計
        h = 24 * (1 - max(now, 0) / 440 * 1.1 if now > 400 else 24 * 0 + 1 - now / 400)
        h = max(0.0, min(24.0, 24 * (1 - now / 400)))
        cx, cy, R = 960, 235, 110
        d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(18, 24, 34, 235), outline=A(WHITE), width=6)
        for i in range(12):
            u = i / 12 * 2 * math.pi
            d.line([(cx + 92 * math.sin(u), cy - 92 * math.cos(u)), (cx + 102 * math.sin(u), cy - 102 * math.cos(u))], fill=A(WHITE), width=5)
        for v, ln, w in ((h % 12 / 12, 56, 11), (h % 1, 84, 7)):
            u = v * 2 * math.pi
            d.line([(cx, cy), (cx + ln * math.sin(u), cy - ln * math.cos(u))], fill=A(YEL), width=w)
        tx(d, (cx + 150, cy), f"{int(h):02d}:{int(h % 1 * 60 / 5) * 5:02d}" if h < 24 else "24:00", 78, YEL, anchor="lm")
    end(img, c, "里口保文（2025）の年代をもとにした図。帯の太さは湖の大きさの目安")


# ---- 河原の地層と化石 ------------------------------------------------------------------------------------
@lru_cache(maxsize=1)
def _bed():
    a = tfig.sky().copy()
    im = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 330), (300, 280), (700, 310), (1100, 270), (1500, 300), (W, 260), (W, 420), (0, 420)], fill=(88, 122, 78))
    a = np.asarray(im).astype(np.float32).copy()
    g = tfig.tex((122, 126, 128), 9, 160, .14) * (1 + .05 * np.sin(Y_ / 13))[..., None]
    riv = tfig.tex((86, 140, 160), 4, 140, .2)
    top = 400 + 14 * np.sin(X_ / 130)
    a = np.where((Y_ >= top)[..., None], riv, a)
    b = 470 + 20 * np.sin(X_ / 210 + 1)
    a = np.where((Y_ >= b)[..., None], g, a)
    return a


def shell(d, x, y, r, a=1.0, col=(232, 220, 196)):
    """巻き貝(タニシのような丸い形)。"""
    for i, (dx, dy, k) in enumerate(((0, 0, 1), (.42, -.42, .72), (.72, -.74, .48), (.92, -.98, .28))):
        q = r * k
        cx, cy = x + dx * r, y + dy * r
        d.ellipse([cx - q, cy - q * .82, cx + q, cy + q * .82], fill=A(tuple(int(v * (.82 + .06 * i)) for v in col), a), outline=A((120, 100, 76), a), width=max(2, int(r * .06)))
    d.ellipse([x - r * .75, y - r * .05, x + r * .05, y + r * .62], fill=A((96, 78, 60), a))


@rgb
def draw_fossil(img, t, c):
    s = S(c)
    a = _bed()
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    if s["shell"] > .02:
        k = cl(s["shell"])
        shell(d, 860, 640, 150 * (.7 + .3 * k), k)
        shell(d, 1270, 730, 76, cl(k * 2 - .8))
        shell(d, 560, 750, 62, cl(k * 2 - 1))
        return end(img, c, "想像図")
    if s["bed"] > .02 and not (s["n"] > 1.5):
        k = cl(s["bed"])
        tag(d, (960, 610), "ねずみ色の 泥の層" if s["bed"] < 1.3 else "湖の底に 積もった泥", 54, WHITE, k)
        if s["bed"] > 1.02:
            for i in range(60):
                u = (t * .13 + (i * .37) % 1) % 1
                x = (i * 211) % W
                d.ellipse([x - 4, 480 + u * 380, x + 4, 488 + u * 380], fill=A((214, 214, 208), .7 * cl(s["bed"] - 1)))
        return end(img, c, "想像図")
    dark = (54, 50, 48)
    if s["fish"] > .02:
        put(img, "carp", 360, 760, 150, cl(s["fish"]), col=dark)
        tx(pen(img), (360, 800), "コイの仲間", 40, WHITE, cl(s["fish"]))
    if s["turtle"] > .02:
        put(img, "turtle", 800, 760, 140, cl(s["turtle"]), col=dark)
        tx(pen(img), (800, 800), "カメ・スッポン", 40, WHITE, cl(s["turtle"]))
    if s["croc"] > .02:
        put(img, "croc", 1450 if s["fish"] > .02 else 520, 770, 330, cl(s["croc"]), col=dark)
        tx(pen(img), (1450 if s["fish"] > .02 else 520, 810), "ワニ", 44, YEL, cl(s["croc"]))
    if s["ele"] > .02:
        put(img, "steg", 1050, 770, 300, cl(s["ele"]), col=dark)
        tx(pen(img), (1050, 810), "ゾウ", 44, YEL, cl(s["ele"]))
    d = pen(img)
    if s["foot"] > .02:
        for i in range(6):
            x, y = 1420 + (i % 3) * 150, 600 + (i // 3) * 120 + (i % 3) * 16
            k = cl(s["foot"] * 2 - i * .18)
            d.ellipse([x - 54, y - 36, x + 54, y + 36], fill=A((74, 78, 80), .95 * k), outline=A((178, 182, 180), k), width=7)
        tx(d, (1570, 810), "足あと", 44, YEL, cl(s["foot"]))
    if s["warm"] > .02:
        tag(d, (960, 330), "いまより あたたかい", 54, ORG, s["warm"])
    if s["stay"] > .02:
        tag(d, (960, 330), "いまも 伊賀に ある", 60, YEL, s["stay"])
    if s["n"] <= 2.02 and s["fish"] < .02 and s["ele"] < .02 and s["croc"] < .02:
        for i, (x, y) in enumerate(((360, 640), (700, 730), (1050, 620), (1400, 720), (1650, 620))):
            k = cl(s["n"] * 2.5 - 2.5 - i * .3)
            tx(d, (x, y), "？", 90, WHITE, k * .8, font="meiryob.ttc")
    end(img, c, "想像図。" + STEG if s["ele"] > .02 else "想像図")


# ---- ナマズ ----------------------------------------------------------------------------------------------
PIC = {}


@rgb
def draw_fish(img, t, c):
    s = S(c)
    if s["man"] > .02 or (s["cat"] < .99 and s["fossil"] < .02 and s["dry"] < .02 and c.seg["scene"]["st"].get("cat", 1) == 0):
        if "cat" not in PIC:                                     # 実物の写真
            a = cv2.cvtColor(cv2.imdecode(np.fromfile(str(_s.D / "assets/cat.jpg"), np.uint8), cv2.IMREAD_COLOR), cv2.COLOR_BGR2RGB)
            PIC["cat"] = a[190:190 + 1080]
        a = PIC["cat"]
        z = 1.0 + .012 * min(t, 12)
        f = cv2.warpAffine(a, np.float32([[z, 0, W / 2 * (1 - z)], [0, z, 520 * (1 - z)]]), (W, H), borderMode=cv2.BORDER_REFLECT)
        dim = .45 + .5 * cl(s["cat"])
        img.paste(Image.fromarray((f * dim).clip(0, 255).astype(np.uint8)), (0, 0))
        d = pen(img)
        if s["man"] > .02:
            k = cl(s["man"])
            d.rounded_rectangle([1310, 640, 1840, 860], 16, fill=(10, 14, 20, int(190 * k)))
            for y, w_, n, col in ((700, 130, "ナマズ 約130cm", YEL), (790, 128, "小学3年生 約128cm", WHITE)):
                d.rectangle([1340, y + 14, 1340 + w_ * 3.5 * k, y + 30], fill=A(col, k))
                tx(d, (1340, y - 12), n, 34, col, k, anchor="lm")
        return end(img, c, "写真: " + c.st.media.sources["cat.jpg"]["by"] + " / Wikimedia Commons")
    if s["fossil"] > .02:
        a = _bed()
        img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
        put(img, "cat", 960, 780, 250, cl(s["fossil"]), col=(66, 60, 54))
        tag(pen(img), (960, 330), "甲賀の地層から", 54, YEL, cl(s["fossil"]))
        return end(img, c, "想像図")
    k = cl(s["dry"])
    a = np.array(WATER, np.float32) * np.linspace(1.15, .45, H, dtype=np.float32)[:, None, None] * np.ones((H, W, 3), np.float32)
    a += 6 * np.sin(X_ / 60 + t * 1.5 + Y_ / 40)[..., None]
    top = 180 + 400 * k                                          # 水が浅くなる
    a = np.where((Y_ < top)[..., None], tfig.sky(), a)
    bot = 850 - 130 * k + 16 * np.sin(X_ / 120)
    a = np.where((Y_ >= bot)[..., None], tfig.tex((150, 132, 98), 3, 50, .2), a)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    y = 660 - 0 * k + 12 * math.sin(t * 1.3)
    rel = cl(s["relay"])
    if rel > .02:
        for i in range(3):
            put(img, "cat", 330 + i * 560 + 60 * math.sin(t * .6 + i), 560 + i * 60 + 10 * math.sin(t * 1.3 + i), 120, cl(rel * 2 - i * .4), flip=True, col=(48, 56, 66))
        d = pen(img)
        for i, n in enumerate(("昔の湖", "小さな湖", "いまの琵琶湖")):
            tag(d, (330 + i * 560, 300), n, 46, WHITE, cl(rel * 2 - i * .4))
            if i < 2:
                arrow(d, (480 + i * 560, 300), (720 + i * 560, 300), YEL, 10, cl(rel * 2 - i * .4 - .3), 36)
    else:
        put(img, "cat", 960 + 60 * math.sin(t * .5), y + 60 * k, 230 - 60 * k, 1, col=(48, 56, 66))
    d = pen(img)
    if k > .05 and rel < .02 and s["q"] < .05:
        tag(d, (960, 300), "大きな川に 逃げた？" if s["dry"] < .7 else "湖が 無い時代？ 約50万年", 52, WHITE, cl(k * 2))
    if s["q"] > .02:
        tx(d, (1500, 480), "？", 200, YEL, cl(s["q"]) * (.6 + .4 * pulse(c)), font="meiryob.ttc")
    end(img, c, "想像図")


# ---- 掘った柱 --------------------------------------------------------------------------------------------
@rgb
def draw_bore(img, t, c):
    s = S(c)
    p, m = cl(s["p"]), s["mud"]
    a = tfig.sky().copy()
    rock, lay, _ = _tex()
    gy = 330
    a = np.where((Y_ >= gy)[..., None], tfig.tex((120, 104, 82), 7, 90, .18), a)
    wt = (Y_ >= gy + 6) & (Y_ < gy + 60) & (X_ > 1080)
    a = np.where(wt[..., None], np.array(WATER, np.float32) * np.ones((H, W, 3), np.float32), a)
    a = np.where(((Y_ >= gy - 4) & (Y_ < gy + 8) & (X_ <= 1080))[..., None], np.array([104, 140, 66], np.float32), a)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    x0, x1, yb = 820, 1000, 860
    y = gy + (yb - gy) * p
    d.polygon([(870, gy), (910, 130), (950, gy)], outline=A((60, 64, 72)), width=9)
    d.line([(910, 130), (910, gy)], fill=A((60, 64, 72)), width=7)
    rng = np.random.default_rng(5)
    n = 22
    for i in range(n):                                           # 上から 泥・砂・じゃり
        ya, yc = gy + (yb - gy) * i / n, gy + (yb - gy) * (i + 1) / n
        if ya > y:
            break
        yc = min(yc, y)
        sand = 11 <= i <= 18
        col = ((206, 178, 122), (188, 168, 130))[i % 2] if sand else ((126, 132, 136), (110, 118, 124))[i % 2]
        is_m = i in (14, 15) and m > .02
        if is_m:
            col = lerp(col, (92, 140, 190), cl(m))
        d.rectangle([x0, ya, x1, yc], fill=A(col))
        if sand and not (is_m and m > .5):
            for _ in range(9):
                px, py = rng.uniform(x0 + 8, x1 - 8), rng.uniform(ya + 2, max(yc - 2, ya + 3))
                d.ellipse([px - 4, py - 3, px + 4, py + 3], fill=A((140, 116, 84)))
    d.rectangle([x0, gy, x1, y], outline=A(WHITE, .9), width=5)
    tx(d, (x0 - 30, gy + 110), "湖の泥", 40, WHITE, cl(p * 3 - .6), anchor="rm")
    tx(d, (x0 - 30, gy + 380), "川の 砂と じゃり", 40, (240, 214, 160), cl(p * 5 - 3.2), anchor="rm")
    tx(d, (300, 240), "草津市の 湖の岸", 44, WHITE)
    if p > .83:
        tx(d, (x0 - 30, yb - 16), "915m", 44, YEL, cl(p * 6 - 5), anchor="rm")
    if m > .02:
        yy = gy + (yb - gy) * 15 / n
        k = cl(m)
        d.rounded_rectangle([x0 - 12, yy - 28, x1 + 12, yy + 28], 8, outline=A(YEL, k), width=8)
        tag(d, (1290, yy), "静かな水の 泥", 50, YEL, k)
        arrow(d, (1130, yy), (1024, yy), YEL, 9, k, 34)
    if m > 1.02:                                                 # 谷に水がたまる(小窓)
        k = cl((m - 1) * 2)
        d.rounded_rectangle([1240, 420, 1840, 600], 14, fill=(16, 22, 32, int(230 * k)), outline=A(WHITE, k), width=4)
        d.polygon([(1270, 450), (1430, 560), (1650, 560), (1810, 450), (1810, 585), (1270, 585)], fill=A((120, 104, 82), k))
        wl = 556 - 74 * cl((m - 1.1) * 2)
        u = (560 - wl) / 110
        d.polygon([(1430 - 160 * u, wl), (1650 + 160 * u, wl), (1650, 558), (1430, 558)], fill=A(WATER, k))
    end(img, c, "里口保文（2025）と 増田・里口の研究をもとにした概念図。層の厚さは目安")


# ---- 巻き貝 ----------------------------------------------------------------------------------------------
@lru_cache(maxsize=64)
def _shell(h, col, wide, band):
    """細長い巻き貝の殻。なめらかな円すいに、ななめの溝とつやを付ける(輪を重ねると幼虫に見える)。"""
    w = int(h * .62)
    x, y = np.meshgrid((np.arange(w, dtype=np.float32) - w * .5) / h, np.arange(h, dtype=np.float32) / h)
    r = (.012 + .185 * y ** 1.15) * wide * np.clip((1.0 - y) / .10, 0, 1) ** .45
    a = np.clip((r - np.abs(x)) * h / 1.6, 0, 1)
    u = x / np.maximum(r, 1e-3)
    q = np.log(np.maximum(y - .06 * u * (y + .15), .02)) / math.log(1.42)      # 下ほど幅の広い、ななめの巻き
    f = q - np.floor(q)
    groove = np.exp(-((f - .5) / .07) ** 2)
    light = 1.12 - .55 * np.abs(u + .25) ** 1.6 + .38 * np.exp(-((u + .38) / .13) ** 2)
    c = np.array(col, np.float32) * (light * (1 - .42 * groove) * (1 + band * .30 * np.exp(-((f - .0) / .10) ** 2)))[..., None]
    mouth = np.clip((1 - ((x - .045 * wide) / (.088 * wide)) ** 2 - ((y - .86) / .115) ** 2) * 6, 0, 1)
    lip = np.clip((1.45 - ((x - .045 * wide) / (.088 * wide)) ** 2 - ((y - .86) / .115) ** 2) * 6, 0, 1) - mouth
    c = c * (1 - lip[..., None]) + np.array([236, 222, 196], np.float32) * lip[..., None]
    c = c * (1 - mouth[..., None]) + np.array([92, 62, 44], np.float32) * mouth[..., None]
    a = np.maximum(a, np.maximum(lip, mouth))
    return Image.fromarray(np.dstack([c.clip(0, 255), a * 255]).astype(np.uint8), "RGBA")


def kawanina(img, x, y, h, col, a=1.0, band=0, wide=1.0):
    if a > .02:
        im = _shell(int(h), col, wide, band)
        _s.paste(img, im, x - im.width / 2, y - h, a)


SN = [((150, 116, 70), 0, 1.0), ((108, 92, 60), 5, .9), ((176, 142, 86), 0, 1.25), ((92, 84, 74), 7, 1.1), ((160, 124, 92), 3, .8), ((126, 110, 58), 0, 1.4), ((188, 160, 110), 6, 1.0), ((104, 76, 56), 4, 1.3), ((146, 134, 104), 0, .85),
      ((170, 120, 80), 8, 1.05), ((118, 104, 88), 2, 1.2), ((156, 140, 76), 5, .95)]


@rgb
def draw_snail(img, t, c):
    s = S(c)
    n = max(1.0, s["n"])
    a = tfig.tex((38, 92, 128), 6, 160, .16) * np.linspace(1.2, .6, H, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    if s["home"] > .02:
        for i, (nm, col) in enumerate((("岩場", (104, 104, 108)), ("砂地", (206, 186, 136)), ("浅い所", (120, 168, 150)), ("深い所", (34, 62, 92)))):
            x = 60 + i * 450
            b = tfig.tex(col, 3 + i, 40, .22)[640:850, int(x):int(x) + 440]
            if s["home"] > .5:
                img.paste(Image.fromarray(b.clip(0, 255).astype(np.uint8)), (int(x), 640))
            tx(pen(img), (x + 220, 820), nm, 42, WHITE, cl(s["home"] * 2 - i * .3))
        d = pen(img)
    if n < 1.5:
        z = 420 + 90 * cl(s["zoom"])
        kawanina(img, 960, 830, z, SN[0][0], 1, 0, 1)
        d = pen(img)
        tx(d, (1180, 560), "カワニナ", 56, WHITE, cl(s["zoom"]), anchor="lm")
    else:
        for i in range(12):
            k = cl(n - i)
            x = 180 + (i % 9) * 196 if n <= 9.01 else 110 + i * 154
            col, rb, wd = SN[i]
            kawanina(img, x, 640 + 10 * math.sin(t + i), 250, col, k, 1 if rb else 0, wd)
        d = pen(img)
    if s["dna"] > .02 and n < 1.5:
        k = cl(s["dna"])
        for i in range(34):
            u = i * .34 + t * .8
            y = 280 + i * 15
            xa, xb = 520 + 64 * math.sin(u), 520 - 64 * math.sin(u)
            d.line([(xa, y), (xb, y)], fill=A((200, 220, 236), .5 * k), width=3)
            for x, col in ((xa, (255, 210, 90)), (xb, (120, 200, 255))):
                d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=A(col, k))
        tx(d, (520, 830), "DNA", 44, WHITE, k)
    end(img, c, "ちがいを見せる概念図。貝の形は実物の種と対応しない")


# ---- バケツ ----------------------------------------------------------------------------------------------
@rgb
def draw_bucket(img, t, c):
    s = S(c)
    d = tfig.bg(img, (64, 70, 80))
    g = cl(s["grow"])
    top, bot = 330, 760 + 80 * g
    xa, xb = 700, 1220

    def side(y):
        u = (y - top) / (760 - top)
        return xa + 60 * min(u, 1), xb - 60 * min(u, 1)
    sand = cl(s["sand"])
    ys = 760 - 330 * sand + 0 * g if g < .02 else 760 - 330 * sand + 120 * g
    wl = top + 50
    l1, r1 = side(wl)
    lb, rb = side(min(bot, 760))
    if ys > wl:
        ls, rs = side(min(ys, 760))
        d.polygon([(l1, wl), (r1, wl), (rs, ys), (ls, ys)], fill=A(WATER, .92))
    ls, rs = side(min(max(ys, wl), 760))
    d.polygon([(ls, max(ys, wl)), (rs, max(ys, wl)), (rb, bot), (lb, bot)], fill=A((198, 168, 112)))
    d.line([(xa, top), (lb, 760), (lb, bot), (rb, bot), (rb, 760), (xb, top)], fill=A((206, 214, 224)), width=16, joint="curve")
    d.arc([xa, top - 190, xb, top + 190], 180, 360, fill=A((170, 180, 192)), width=9)
    if sand < .97 or g > .02:
        for i in range(24):
            u = (t * .8 + i / 24) % 1
            x = 960 + 40 * math.sin(i * 5)
            d.ellipse([x - 7, 190 + (max(ys, wl) - 190) * u, x + 7, 204 + (max(ys, wl) - 190) * u], fill=A((214, 184, 126)))
    if g > .02:
        for x in (860, 1060):
            arrow(d, (x, bot - 60), (x, bot - 4), YEL, 13, g, 40)
        tag(d, (1470, 700), "底が のびる", 56, YEL, g)
    else:
        tx(d, (1330, 300), "砂を ひとつかみずつ", 48, WHITE, 1, anchor="lm")
        tx(d, (1330, 520), "水の場所が なくなる", 48, YEL, cl(sand * 2 - 1), anchor="lm")
    end(img, c, "たとえの図")
