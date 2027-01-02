"""ベルロック灯台の回の絵。rock 岩と灯台と潮(横から)／puz かみ合う石(上から)／tren 木の栓とくさび／tide 1日の潮と働ける時間／seat 32人と舟の席／cmp 量の比べ。
高さは 1824年の工事記録の数字(基礎から大潮の満潮まで約4.4m など)。塔・小屋・石の形と動きは、記録と版画をもとにした目安。"""
import importlib.util
import math
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
_sp = importlib.util.spec_from_file_location("vent_scene", D.parent / "vent" / "scene.py")
_v = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(_v)
S, rgb, tfig, tag, pen, show = _v.S, _v.rgb, _v.tfig, _v.tag, _v.pen, _v.show   # 寄り・揺れ・札は深海の回と同じ物
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, tx  # noqa: E402

C_ROCK = "高さ・日付：スティーブンソンの工事記録（1824年）。形と動きは概念図"
C_PUZ = "石の組み方：工事記録（1824年）をもとにした概念図。形と数は目安"
C_NOTE = "工事記録（1824年）をもとにした図"
SHADE = np.clip(np.linspace(.35, 1.25, 90), 0, 1)[:, None, None].astype(np.float32)
HW_, LW_ = 4.4, -1.2                                               # 大潮の満潮・干潮(基礎の石の底から m)


@lru_cache(maxsize=24)
def _bg(top, bot):
    g = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    return (np.array(top, np.float32) * (1 - g) + np.array(bot, np.float32) * g) * np.ones((1, W, 1), np.float32)


def _end(img, c, cr):
    a = np.asarray(img.convert("RGB").crop((0, 0, W, 90))).astype(np.float32) * SHADE
    img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))
    tfig.end(img, c, cr)


def man(d, x, y, k, col=(70, 60, 54), a=1.0):
    """k = 1m の画素。足もとが (x, y)。つばのある帽子の人。"""
    d.rounded_rectangle([x - .26 * k, y - 1.3 * k, x + .26 * k, y], .12 * k, fill=A(col, a))
    d.ellipse([x - .2 * k, y - 1.72 * k, x + .2 * k, y - 1.3 * k], fill=A((236, 200, 170), a))
    d.rectangle([x - .34 * k, y - 1.66 * k, x + .34 * k, y - 1.56 * k], fill=A((34, 30, 30), a))
    d.rectangle([x - .2 * k, y - 1.9 * k, x + .2 * k, y - 1.6 * k], fill=A((34, 30, 30), a))


RND = np.random.RandomState(3).rand(150, 3)
RAD = lambda z: 2.3 + 4.1 * math.exp(-z / 7.5)                     # 塔の半径(底 直径12.8m)
ROCKTOP = [(-100, -4.2), (-70, -3.2), (-58, -1.4), (-44, -.7), (-34, .2), (-24, .7), (-14, .5), (-9, .9), (-7, .1), (7, .1), (9, .8), (16, .5), (26, .9), (36, .1), (50, -.9), (64, -1.6), (100, -4.2)]


@lru_cache(maxsize=1)
def _noise():
    rng = np.random.RandomState(5)
    return cv2.GaussianBlur(rng.rand(H, W).astype(np.float32), (0, 0), 2) * 2.2 + cv2.resize(cv2.GaussianBlur(rng.rand(H // 12, W // 12).astype(np.float32), (0, 0), 2), (W, H)) * 1.2 - 1.7


@rgb
def draw_rock(img, t, c):
    s = S(c, sc=14, mx=0, my=12, wl=0)
    now = c.seg["start"] + c.t
    k, st, ng = s["sc"], cl(s["st"]), cl(s["ng"])
    P = lambda x, e: (960 + (x - s["mx"]) * k, 560 - (e - s["my"]) * k)
    mix = lambda a, b, u: tuple(int(p + (q - p) * u) for p, q in zip(a, b))
    top, bot = mix((96, 158, 214), (70, 80, 94), st), mix((226, 236, 236), (140, 148, 152), st)
    top, bot = mix(top, (10, 16, 36), ng), mix(bot, (36, 48, 78), ng)
    d = show(img, _bg(top, bot))
    for i in range(7):                                             # 雲
        x, y = (i * 340 + now * (8 + 40 * st)) % 2400 - 240, 130 + (i * 71) % 190
        for j in range(4):
            r = 46 + (i * 13 + j * 17) % 40
            d.ellipse([x + j * 62 - r * 1.3, y - r * .5, x + j * 62 + r * 1.3, y + r * .5], fill=A(mix((255, 255, 255), (84, 92, 104), st), .5 * (1 - .8 * ng)))
    amp = .12 + 1.5 * st
    wl = s["wl"]
    wave = lambda x, q=0: wl + amp * (math.sin(x * .32 + now * 1.6 + q) * .6 + math.sin(x * .13 - now * .9 + q * 2) * .5)
    sea, deep = mix((58, 128, 168), (66, 92, 104), st), mix((16, 58, 96), (26, 44, 56), st)
    sea, deep = mix(sea, (22, 44, 80), ng * .8), mix(deep, (8, 16, 36), ng * .8)
    x0, x1 = s["mx"] - 960 / k - 3, s["mx"] + 960 / k + 3
    xs = np.linspace(x0, x1, 90)
    hy = P(0, wl + 1.2)[1]
    d.polygon([(0, hy), (W, hy), (W, H), (0, H)], fill=mix(sea, (200, 220, 230), .12 * (1 - ng)))
    if s["ship"] > .02:
        sail(d, *P(s["sx"] or 40, wl + .5), k * 1.1, now, cl(s["ship"]))
    # 岩
    pts = [P(*p) for p in ROCKTOP]
    m = Image.new("L", (W, H))
    ImageDraw.Draw(m).polygon(pts + [(P(100, 0)[0], H + 5), (P(-100, 0)[0], H + 5)], fill=255)
    a = np.array(mix((116, 98, 78), (40, 42, 52), ng * .7), np.float32) * (1 + _noise()[..., None] * .5)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0), m)
    d = pen(img)
    d.line(pts, fill=A((84, 104, 62)), width=max(4, int(.3 * k)), joint="curve")   # 海そう
    if s["pit"] > .02:                                             # 基礎の穴とたまった水
        q = cl(s["pit"])
        d.rectangle([*P(-6.6, .2), *P(6.6, -.7)], fill=A((70, 58, 48), q))
        d.rectangle([*P(-6.6, -.7 + .8 * cl(s["pw"])), *P(6.6, -.7)], fill=A((70, 150, 200), q))
    if s["hut"] > .02:
        hut(d, P, k, cl(s["hut"]), s, now)
    th = s["th"]
    if th > .05:
        tower(d, P, k, th, s, now, ng)
    if s["br"] > .02:
        q = cl(s["br"])
        d.line([P(-13.6, 13.4), P(-RAD(12.5), 12.6)], fill=A((110, 78, 46), q), width=max(5, int(.5 * k)))
        for i in range(8):
            u = -13.6 + i * 1.35
            d.line([P(u, 13.4 - i * .1), P(u, 14.5 - i * .1)], fill=A((110, 78, 46), q), width=3)
    if s["cr"] > .02:                                              # 腕の動くクレーン
        q, b = cl(s["cr"]), max(th, .1)
        x = 0
        sw = 3.6 + .8 * math.sin(now * .6)
        d.line([P(x, b), P(x, b + 6)], fill=A((80, 62, 46), q), width=max(6, int(.5 * k)))
        d.line([P(x, b + .8), P(x + sw, b + 4.2)], fill=A((110, 84, 58), q), width=max(5, int(.4 * k)))
        d.line([P(x, b + 6), P(x + sw, b + 4.2)], fill=A((40, 40, 44), q), width=3)
        y = b + 1.4 + .8 * math.sin(now * .9)
        d.line([P(x + sw, b + 4.2), P(x + sw, y)], fill=A((40, 40, 44), q), width=3)
        d.rectangle([*P(x + sw - .8, y), *P(x + sw + .8, y - .7)], fill=A((206, 200, 184), q), outline=A((60, 56, 50), q), width=2)
    n = int(round(s["men"]))
    for i in range(n):                                             # 岩の上で働く人
        x = -40 + (i * 7.3) % 70 if n > 12 else -8 + i * 16 / max(n - 1, 1)
        e = np.interp(x, *zip(*ROCKTOP)) if abs(x) > 6.9 or th < .1 else th
        if e > wl - 1.1:
            man(d, *P(x, e + .05 * abs(math.sin(now * 3 + i))), k, ((70, 60, 54), (48, 66, 92), (112, 62, 48))[i % 3])
    if s["tor"] > .02:                                             # たいまつ
        for x in (-22, -11, 11, 21):
            e = np.interp(x, *zip(*ROCKTOP))
            u, v = P(x, e + 2.3)
            d.line([P(x, e), (u, v)], fill=A((90, 64, 40)), width=max(3, int(.15 * k)))
            r = k * (.5 + .1 * math.sin(now * 9 + x))
            for z, al in ((5, .10), (3, .18), (1, 1)):
                d.ellipse([u - r * z, v - r * z, u + r * z, v + r * z], fill=A((255, 190, 80) if z > 1 else (255, 236, 160), al * cl(s["tor"])))
    # 手前の水。沈んだ物がすけて見える
    d.polygon([P(x, wave(x)) for x in xs] + [(W, H), (0, H)], fill=A(sea, .58))
    d.polygon([P(x, wave(x, 2) - 4) for x in xs] + [(W, H), (0, H)], fill=A(deep, .34))
    d.line([P(x, wave(x)) for x in xs], fill=A(mix((220, 240, 250), (120, 150, 190), ng * .7)), width=max(4, int(.22 * k)), joint="curve")
    if st > .15:                                                   # しぶき
        g = s["spr"] or 8
        for j in range(150):
            q, v, g1 = RND[j]
            u = (now * (.4 + .3 * v) + q) % 1
            x = (-RAD(wl) - .5 + (g1 - .5) * (3 + 8 * u)) if th > 1 else (-45 + 90 * g1)
            e = wl + (g if th > 1 else 2.5) * (.25 + .75 * v) * 4 * u * (1 - u)
            r = k * (.16 + .3 * u)
            X, Y = P(x, e)
            d.ellipse([X - r, Y - r, X + r, Y + r], fill=A((236, 244, 248), st * (.85 - .6 * u)))
        for j in range(70):                                        # 横なぐりの雨
            x, y = (j * 173 - now * 900) % 2100 - 90, (j * 97 + now * 700) % 860
            d.line([(x, y), (x - 20, y + 26)], fill=A((214, 224, 232), .35 * st), width=2)
    if s["hl"] > .02:
        q = cl(s["hl"])
        for e, nm, col in ((HW_, "満潮の水面", (150, 220, 255)), (LW_, "干潮の水面", YEL)):
            y = P(0, e)[1]
            d.line([(120, y), (1800, y)], fill=A(col, q), width=4)
            tag(d, (1620, y - 40 if e > 0 else y + 46), nm, 42, col, q)
    if s["dp"] > .02:                                              # 基礎が満潮でどれだけ沈むか
        q, x = cl(s["dp"]), P(-9.5, 0)[0]
        arrow(d, (x, P(0, 2.2)[1]), (x, P(0, HW_)[1]), YEL, 6, q, 24)
        arrow(d, (x, P(0, 2.2)[1]), (x, P(0, .1)[1]), YEL, 6, q, 24)
        tag(d, (x - 190, P(0, 2.2)[1]), "満潮で 約3.7m", 50, YEL, q)
    if s["hh"] > .02:
        q, x = cl(s["hh"]), P(9.5, 0)[0]
        arrow(d, (x, P(0, th / 2)[1]), (x, P(0, th)[1]), YEL, 7, q, 28)
        arrow(d, (x, P(0, th / 2)[1]), (x, P(0, 0)[1]), YEL, 7, q, 28)
        tag(d, (x + 190, P(0, th / 2)[1]), f"石の部分 約{th:.0f}m", 50, YEL, q)
    if s["hb"] > .02:
        x, y = P(-17, 22)
        tag(d, (x - 270, y), "逃げこむ小屋", 50, WHITE, cl(s["hb"]))
    if s["sol"] > .02:
        q = cl(s["sol"])
        y = P(0, 9.6)[1]
        d.line([(P(-6, 0)[0], y), (P(9, 0)[0], y)], fill=A(YEL, q), width=5)
        tag(d, (P(9, 0)[0] + 200, P(0, 5.6)[1]), "ここまで 石だけ", 50, YEL, q)
    _end(img, c, C_ROCK)


def tower(d, P, k, th, s, now, ng):
    zs = [i * .5 for i in range(int(th / .5) + 1)] + [th]
    L = [P(-RAD(z), z) for z in zs]
    R = [P(RAD(z), z) for z in zs]
    wh = cl(s["wh"])                                               # 今の白い塔
    base_ = (178, 168, 150)
    d.polygon(L + R[::-1], fill=A(base_), outline=A((60, 56, 50)))
    if wh > .02 and th > 9:
        zz = [z for z in zs if z > 9]
        d.polygon([P(-RAD(z), z) for z in zz] + [P(RAD(z), z) for z in zz[::-1]], fill=A((240, 240, 236), wh))
    for j, z in enumerate(np.arange(.35, th, .35 if k > 11 else .9)):
        r = RAD(z)
        d.line([P(-r, z), P(r, z)], fill=A((120, 112, 98), .8), width=2)
        if k > 16:
            for i in range(int(r * 1.2) + 1):
                x = -r + ((i + .5 * (j % 2)) * 1.7)
                if x < r:
                    d.line([P(x, z), P(x, min(z + .35, th))], fill=A((120, 112, 98), .8), width=2)
    sh = [P(RAD(z) * .45, z) for z in zs] + [P(RAD(z), z) for z in zs[::-1]]
    d.polygon(sh, fill=A((30, 28, 34), .22))
    if s["sec"] > .02 and th > 10:                                 # 中の部屋
        for z in np.arange(10, th - 3, 3.6):
            r = RAD(z + 1.5) * .66
            d.rounded_rectangle([*P(-r, z + 3.1), *P(r, z)], .3 * k, fill=A((64, 50, 44), cl(s["sec"])))
            d.ellipse([P(0, 0)[0] - .2 * k, P(0, z + 2.4)[1] - .2 * k, P(0, 0)[0] + .2 * k, P(0, z + 2.4)[1] + .2 * k], fill=A((255, 210, 120), cl(s["sec"])))
    if s["lan"] > .02:
        q = cl(s["lan"])
        d.rectangle([*P(-2.9, th + .5), *P(2.9, th)], fill=A((70, 66, 64), q))
        d.rectangle([*P(-1.7, th + 3), *P(1.7, th + .5)], fill=A((255, 236, 170) if ng > .3 else (150, 180, 196), q), outline=A((44, 44, 48), q), width=4)
        d.polygon([P(-2, th + 3), P(0, th + 4.6), P(2, th + 3)], fill=A((50, 48, 50), q))
        if s["lit"] > .02:                                          # 白と赤の光が回る
            g = .5 + .5 * math.cos(now * 1.1)
            red = math.sin(now * .55) > 0
            for sg_ in (-1, 1):
                x, y = P(0, th + 1.8)
                d.polygon([(x, y - 10), (x + sg_ * 1500, y - 190 - 60 * g), (x + sg_ * 1500, y + 120)], fill=A((255, 90, 70) if red else (255, 244, 200), cl(s["lit"]) * (.14 + .3 * g)))
            r = 34 + 30 * g
            d.ellipse([x - r, y - r, x + r, y + r], fill=A((255, 120, 90) if red else (255, 250, 220), cl(s["lit"]) * .8))


def hut(d, P, k, q, s, now):
    """6本の太い木の足と、上の小屋。q が大きくなるほど組み上がる。"""
    w = (118, 84, 50)
    u = min(q * 1.6, 1)
    for i, x in enumerate((-25, -22, -19, -15, -12, -9.5)):
        e0 = np.interp(x, *zip(*ROCKTOP))
        d.line([P(x, e0 - .5), P(x + (-17 + (i - 2.5) * .5 - x) * u, e0 + (15 - e0) * u)], fill=A(w), width=max(6, int(.5 * k)))
    if q > .6:
        for e in (5, 9):
            a = (15 - e) / 15
            d.line([P(-17 - 8 * a, e), P(-17 + 7.5 * a, e)], fill=A(w), width=max(5, int(.35 * k)))
    if q > .85:
        d.rectangle([*P(-20, 13.8), *P(-13.6, 13.2)], fill=A((92, 64, 38)))
        d.rectangle([*P(-19.3, 20.4), *P(-14.3, 13.8)], fill=A((164, 126, 82)), outline=A((60, 40, 24)), width=3)
        for e in (15, 18):
            d.rectangle([*P(-17.6, e + 1.3), *P(-16, e)], fill=A((255, 214, 130) if s["ng"] > .3 else (70, 84, 96)))
        d.polygon([P(-20, 20.4), P(-16.8, 23.2), P(-13.6, 20.4)], fill=A((84, 60, 44)))


def sail(d, x, y, k, now, a=1.0):
    y += 4 * math.sin(now * 1.5)
    d.polygon([(x - 5 * k, y - 1.2 * k), (x + 5 * k, y - 1.5 * k), (x + 3.8 * k, y + .7 * k), (x - 4.2 * k, y + .7 * k)], fill=A((64, 46, 36), a))
    d.line([(x, y - 1.2 * k), (x, y - 12 * k)], fill=A((84, 62, 44), a), width=max(3, int(.3 * k)))
    d.polygon([(x - .3 * k, y - 11 * k), (x - .3 * k, y - 2.2 * k), (x - 5 * k, y - 2.4 * k)], fill=A((236, 228, 206), a))
    d.polygon([(x + .3 * k, y - 11 * k), (x + .3 * k, y - 2.2 * k), (x + 4.6 * k, y - 2.8 * k)], fill=A((220, 210, 186), a))


# ---- かみ合う石を上から ----
def _stone(r0, r1, a0, a1, dr, sh):
    """扇の形の石。内側に、先の広がった出っぱりがつく。sh = 中心から外へずらす量。"""
    am = (a0 + a1) / 2
    ox, oy = sh * math.cos(am), sh * math.sin(am)
    p = [(r1, a0 + (a1 - a0) * i / 8) for i in range(9)] + [(r0, a1)]
    w = (a1 - a0) * .17
    p += [(r0, am + w), (r0 - dr, am + w * 1.7), (r0 - dr, am - w * 1.7), (r0, am - w), (r0, a0)]
    return [(ox + r * math.cos(a), oy + r * math.sin(a)) for r, a in p]


RINGS = [(0, 84, 1), (84, 168, 8), (168, 250, 14), (250, 330, 22)]


@rgb
def draw_puz(img, t, c):
    s = S(c, n=45)
    now = c.seg["start"] + c.t
    sea = cl(s["sea"])
    d = show(img, _bg((214, 196, 160), (182, 160, 124)) * (1 - sea) + _bg((70, 120, 140), (34, 70, 92)) * sea)
    cx, cy = 960 + s["dx"], 440
    if sea < .5:                                                   # 陸の作業場の丸い台
        for y in range(60, H, 90):
            d.line([(0, y), (W, y)], fill=A((168, 146, 112)), width=3)
        d.ellipse([cx - 356, cy - 356, cx + 356, cy + 356], fill=A((150, 116, 76)), outline=A((96, 70, 42)), width=8)
    else:
        a = np.array((112, 96, 76), np.float32) * (1 + _noise()[..., None] * .5)
        m = Image.new("L", (W, H))
        ImageDraw.Draw(m).ellipse([cx - 560, cy - 400, cx + 560, cy + 400], fill=255)
        img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0), m)
        d = pen(img)
        d.ellipse([cx - 350, cy - 350, cx + 350, cy + 350], fill=A((64, 54, 46)))
    i, over = 0, []                                                 # 番号と栓は、となりの石に隠れないよう最後に描く
    for ri, (r0, r1, q) in enumerate(RINGS):
        for j in range(q):
            v = cl(s["n"] - i)
            i += 1
            if v < .01:
                continue
            a0 = 2 * math.pi * j / q + ri * .21
            a1 = a0 + 2 * math.pi / q
            ex = s["ex"] * (44 + 50 * ri) + (1 - v) * 320
            if q == 1:
                p = [(r1 * math.cos(u), r1 * math.sin(u)) for u in np.linspace(0, 2 * math.pi, 9)[:-1] + .39]
            else:
                p = _stone(r0, r1, a0, a1, 26, ex)
            g = 196 + (i * 37) % 30
            sel = s["sel"] > .02 and ri == 2 and j == 3
            col = (255, 206, 70) if sel else (g, g - 6, g - 20)
            if sel:                                                # 1つだけ引っぱる。抜けない
                u = 7 * math.sin(now * 6) * cl(s["pull"])
                am = (a0 + a1) / 2
                p = [(x + u * math.cos(am), y + u * math.sin(am)) for x, y in p]
            d.polygon([(cx + x, cy + y) for x, y in p], fill=A(col, v), outline=A((70, 62, 52), v))
            d.line([(cx + x, cy + y) for x, y in p + p[:1]], fill=A((70, 62, 52), v), width=4)
            if s["num"] > .02 and q > 1:
                am, rm = (a0 + a1) / 2, (r0 + r1) / 2 + 8
                x, y = cx + (rm + ex) * math.cos(am), cy + (rm + ex) * math.sin(am)
                over.append((x, y, str(i)))
            if s["pin"] > .02 and q > 1:
                am, rm = (a0 + a1) / 2, (r0 + r1) / 2 + 12
                for w in (-.24, .24):
                    x, y = cx + rm * math.cos(am + (a1 - a0) * w), cy + rm * math.sin(am + (a1 - a0) * w)
                    over.append((x, y, None))
    for x, y, n in over:
        if n:
            tx(d, (x, y), n, 30, (196, 40, 30), cl(s["num"]))
        else:
            d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=A((120, 76, 34), cl(s["pin"])), outline=A((50, 30, 12), cl(s["pin"])), width=2)
    if s["pull"] > .02:
        am = 2 * math.pi * 3.5 / 14 + 2 * .21
        x, y = cx + 262 * math.cos(am), cy + 262 * math.sin(am)
        arrow(d, (x, y), (x + 130 * math.cos(am), y + 130 * math.sin(am)), RED, 16, cl(s["pull"]), 46)
    if s["dia"] > .02:
        q = cl(s["dia"])
        arrow(d, (cx, 812), (cx - 340, 812), (150, 40, 20), 7, q, 28)
        arrow(d, (cx, 812), (cx + 340, 812), (150, 40, 20), 7, q, 28)
        tag(d, (cx, 790), "直径 約12.8m", 52, YEL, q)
    if s["yd"] > .02:
        tag(d, (330, 200), "アーブロースの作業場", 46, WHITE, cl(s["yd"]))
    if s["rk"] > .02:
        tag(d, (330, 200), "岩の上", 50, WHITE, cl(s["rk"]))
    if s["same"] > .02:
        tag(d, (1600, 200), "印のとおりに はめる", 46, YEL, cl(s["same"]))
    _end(img, c, C_PUZ)


# ---- 木の栓 ----
@rgb
def draw_tren(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = show(img, _bg((66, 84, 104), (30, 40, 54)))
    lift = 26 * cl(s["lift"]) * (.8 + .2 * math.sin(now * 5))
    for j, (y, dy) in enumerate(((560, 0), (270, -lift))):
        for i in range(2):
            x = 420 + i * 545
            d.rectangle([x, y + dy, x + 530, y + 280 + dy], fill=A((204, 196, 176) if j else (176, 168, 150)), outline=A((70, 62, 52)), width=6)
            for q in range(14):
                u, v = x + 30 + (q * 97) % 470, y + 20 + (q * 61) % 240
                d.ellipse([u - 4, v - 4, u + 4, v + 4], fill=A((150, 142, 124)))
    mo = cl(s["mor"])
    if mo > .02:                                                   # 石の間のモルタル
        for i in range(2):
            x = 420 + i * 545
            d.rectangle([x, 549 - lift, x + 530, 562], fill=A((236, 232, 220), mo))
    if s["wash"] > .02:                                            # 波が洗い流す
        for j in range(60):
            u = (now * .7 + j * .618) % 1
            x, y = 400 - 300 * u, 556 + (j * 31 % 60 - 30) * (.3 + u)
            r = 5 + j % 4 * 3
            d.ellipse([x - r, y - r, x + r, y + r], fill=A((238, 234, 222), cl(s["wash"]) * (1 - u)))
        for j in range(3):
            pts = [(x, 556 + (j - 1) * 26 + 16 * math.sin(x * .02 + now * 4 + j)) for x in range(60, 1900, 30)]
            d.line(pts, fill=A((120, 196, 236), .5 * cl(s["wash"])), width=12, joint="curve")
    for i in range(2):                                             # 穴 → 栓 → くさび
        for x in (420 + i * 545 + 140, 420 + i * 545 + 390):
            if s["hole"] > .02:
                d.rectangle([x - 20, 270 - lift, x + 20, 270 + 420 * cl(s["hole"])], fill=A((44, 38, 34)))
            if s["peg"] > .02:
                dy = -340 * (1 - cl(s["peg"]))
                d.rectangle([x - 17, 274 + dy, x + 17, 686 + dy], fill=A((176, 116, 56)), outline=A((90, 54, 20)), width=3)
                for q in range(4):
                    d.line([(x - 9 + q * 6, 280 + dy), (x - 9 + q * 6, 680 + dy)], fill=A((140, 88, 40)), width=2)
            if s["wed"] > .02:
                q = cl(s["wed"])
                d.polygon([(x - 11, 272 - 60 * (1 - q)), (x + 11, 272 - 60 * (1 - q)), (x, 350 - 60 * (1 - q))], fill=A((255, 220, 120)))
                d.polygon([(x - 11, 686), (x + 11, 686), (x, 686 - 72 * q)], fill=A((255, 220, 120)))
    if s["l1"] > .02:
        x = 560
        d.line([(x - 20, 420), (270, 360)], fill=A(WHITE, cl(s["l1"])), width=4)
        tag(d, (210, 330), "かしの木の栓", 48, YEL, cl(s["l1"]))
    if s["l2"] > .02:
        d.line([(1355, 290), (1620, 210)], fill=A(WHITE, cl(s["l2"])), width=4)
        tag(d, (1660, 180), "くさびで 広げる", 48, YEL, cl(s["l2"]))
    if s["l3"] > .02:
        tag(d, (960, 200), "石が 約7.5cm 持ち上がった", 54, YEL, cl(s["l3"]))
    if s["l4"] > .02:
        tag(d, (1690, 556), "モルタル", 46, WHITE, cl(s["l4"]))
    _end(img, c, "木の栓：工事記録（1824年）をもとにした断面。大きさは目安")


# ---- 1日の潮 ----
@rgb
def draw_tide(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = show(img, _bg((34, 54, 92), (18, 28, 50)))
    x0, x1, ym, am = 200, 1720, 420, 210
    f = lambda h: ym - am * math.cos((h - 1.5) / 12.4 * 2 * math.pi)
    u = cl(s["run"])
    hs = np.linspace(0, 24, 200)
    px = lambda h: x0 + (x1 - x0) * h / 24
    yr = ym + am * .87                                             # 岩の高さ
    d.polygon([(px(h), f(h)) for h in hs] + [(x1, 740), (x0, 740)], fill=A((46, 118, 178)))
    d.rectangle([x0, yr, x1, 740], fill=A((128, 106, 82), .9))
    for a, b in ((6.7, 8.7), (19.1, 21.1)):
        if u * 24 > a:
            e = min(u * 24, b)
            q = .75 + .25 * math.sin(now * 3)
            d.rectangle([px(a), 200, px(e), 740], fill=A(YEL, .34 * q))
            d.line([(px(a), 200), (px(a), 740)], fill=A(YEL), width=4)
            if u * 24 >= b:
                d.line([(px(b), 200), (px(b), 740)], fill=A(YEL), width=4)
                if s["lab"] > .02:
                    tag(d, ((px(a) + px(b)) / 2, 170), "約2時間", 54, YEL, cl(s["lab"]))
    d.line([(px(h), f(h)) for h in hs if h <= max(u * 24, .2)], fill=A((210, 240, 255)), width=9, joint="curve")
    h = u * 24
    d.ellipse([px(h) - 15, f(h) - 15, px(h) + 15, f(h) + 15], fill=A(WHITE))
    for h in (0, 6, 12, 18, 24):
        d.line([(px(h), 740), (px(h), 756)], fill=A(WHITE), width=4)
        tx(d, (px(h), 784), f"{h}時", 36, WHITE)
    tx(d, (x0 + 130, yr + 46), "岩の高さ", 38, WHITE)
    tx(d, (x0 + 150, 300), "海の水面", 38, (200, 234, 255))
    _end(img, c, "働けた時間：工事記録（1824年）。潮の曲線は、ある1日の形を表す概念図")


# ---- 32人と舟の席 ----
@rgb
def draw_seat(img, t, c):
    s = S(c, boats=3)
    now = c.seg["start"] + c.t
    d = show(img, _bg((120, 134, 146), (62, 84, 100)))
    lv = 700 - 60 * cl(s["up"])
    d.polygon([(300, 620), (520, 440), (1400, 440), (1640, 620), (1700, 860), (240, 860)], fill=A((104, 90, 72)))
    n = 32
    go = s["go"]
    for i in range(n):
        x, y = 560 + (i % 16) * 52, 470 + (i // 16) * 92
        red = s["red"] > .02 and i >= 16
        man(d, x, y + 3 * math.sin(now * 2 + i), 44, mixc((70, 60, 54), (214, 60, 44), cl(s["red"])) if red else (60, 66, 84), 1 - .8 * cl(go - i / 8))
    d.polygon([(0, lv)] + [(x, lv + 9 * math.sin(now * 2 + x * .012)) for x in range(0, W + 30, 30)] + [(W, H), (0, H)], fill=A((38, 88, 116), .9))
    for i in range(3):
        a = cl(s["boats"] - i)
        if a < .02:
            continue
        x, y = (420, 960, 1500)[i] + (1 - a) * 300, lv + 40 + 7 * math.sin(now * 2 + i * 2)
        d.polygon([(x - 190, y - 34), (x + 190, y - 34), (x + 140, y + 40), (x - 140, y + 40)], fill=A((126, 84, 48), a), outline=A((60, 38, 20), a))
        for j in range(8):
            d.ellipse([x - 150 + j * 40, y - 52, x - 130 + j * 40, y - 32], fill=A(YEL, a))
        if s["lab"] > .02:
            tag(d, (x, y + 84), "8人まで", 42, YEL, a * cl(s["lab"]))
    if s["t32"] > .02:
        tag(d, (960, 250), "岩の上に 32人", 64, WHITE, cl(s["t32"]))
    if s["t16"] > .02:
        tag(d, (960, 250), "16人 乗れない", 68, (255, 150, 130), cl(s["t16"]))
    if s["sp"] > .02:                                              # 手紙を届けに来た舟
        q = cl(s["sp"])
        sail(d, 1900 - 300 * q, lv - 20, 20, now)
        tag(d, (1560, 330), "手紙を届けに来た舟", 46, YEL, q)
    _end(img, c, "1807年9月2日：工事記録（1824年）をもとにした図")


def mixc(a, b, u):
    return tuple(int(p + (q - p) * u) for p, q in zip(a, b))


# ---- 量の比べ ----
@rgb
def draw_cmp(img, t, c):
    s = S(c)
    md, a, b = int(s["md"]), cl(s["a"]), cl(s["b"])
    d = show(img, _bg(*(((96, 76, 58), (44, 34, 30)), ((40, 88, 100), (18, 42, 54)), ((60, 64, 92), (28, 30, 48)))[(md - 1) % 3]))
    if md == 1:                                                    # 1808年: 岩で働けた265時間のうち、石積み80時間
        x0, w = 260, 1400
        d.rectangle([x0, 380, x0 + w * a, 520], fill=A((130, 150, 170)))
        d.rectangle([x0, 380, x0 + w * 80 / 265 * b, 520], fill=A(YEL))
        tag(d, (960, 250), "1808年に 岩で働けた時間 約265時間", 54, WHITE, a)
        if b > .02:
            tag(d, (x0 + 211, 590), "石を積んだのは 約80時間", 50, YEL, b)
        _end(img, c, C_NOTE)
    elif md == 2:                                                  # 石の数
        n = int(2835 * a)
        for i in range(0, n, 9):
            j = i // 9
            x, y = 170 + (j % 45) * 35, 300 + (j // 45) * 62
            d.rectangle([x, y, x + 30, y + 40], fill=A((206, 196, 174)), outline=A((90, 80, 66)), width=2)
        tag(d, (960, 200), f"石 {n}個" if a < .999 else "石 2835個", 72, YEL, cl(a * 3))
        if b > .02:
            tag(d, (960, 790), "合わせて 約2100トン", 58, WHITE, b)
        tx(d, (1600, 770), "1つの絵 ＝ 9個", 34, WHITE, cl(a * 3))
        _end(img, c, "石の数と重さ：工事記録（1824年）の材料の表")
    else:                                                          # ほった岩で136個を7回の潮で
        for i in range(7):
            x = 250 + i * 236
            q = cl(a * 7 - i) if a > .1 else 0
            d.rectangle([x - 90, 356, x + 90, 514], outline=A((140, 200, 236)), width=6)
            d.rectangle([x - 86, 510 - 150 * q, x + 86, 510], fill=A((214, 204, 180), q))
            tx(d, (x, 560), f"{i + 1}回目", 38, WHITE, cl(a * 8 - .5))
        tag(d, (960, 220), "干潮 7回で 石136個" if a > .1 else "石 136個", 66, YEL, cl(a * 20))
        if b > .02:
            tag(d, (960, 690), "重さ 約152トン", 56, WHITE, b)
        _end(img, c, "1808年8月の2段目：工事記録（1824年）。重さは当時のトン")
