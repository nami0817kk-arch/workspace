"""鳥取砂丘の回の図: grain 砂つぶと花崗岩／pool プールの数／wind 風で動く砂(横から)／cut 砂丘の断面／bowl すり鉢／years 年表／cliff 浜のがけ／flow 雨→川→波→風。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

from base import A, BLUE, GRN, H, ORG, RED, W, WHITE, YEL, arrow, cl, end as base_end, lerp, rgb, tag, tx  # noqa: F401
from naze import kit
from naze.kit import state

MIN = "yumindb.ttf"
SAND = (222, 196, 150)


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
def sky(k=0):
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a, b = ((112, 156, 204), (222, 232, 236)) if not k else ((84, 96, 112), (176, 184, 190))
    return np.broadcast_to(np.array(a, np.float32) * (1 - yy) + np.array(b, np.float32) * yy, (H, W, 3)).copy()


def bg(img, col=(30, 36, 46)):
    a = tex(col, 4, 240, .25) * np.linspace(1.1, .75, H, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    return ImageDraw.Draw(img, "RGBA")


# ---- 砂つぶと花崗岩 ----
GRAIN0 = dict(glass=0., rock=0., crack=0., rain=0., fall=0., src=0.)


@lru_cache(maxsize=1)
def grains():
    rng = np.random.default_rng(5)
    G = []
    for _ in range(900):
        x, y = rng.uniform(-60, W + 60), rng.uniform(80, H + 40)
        r = rng.uniform(16, 38)
        kind = rng.choice(3, p=[.42, .38, .20])                  # 0 すきとおった石英 1 長石(白〜うす桃) 2 黒い雲母
        pts = [(x + r * (1 + .25 * math.sin(3 * u + x)) * math.cos(u), y + r * .82 * (1 + .2 * math.cos(2 * u + y)) * math.sin(u)) for u in np.linspace(0, 6.283, 9)[:-1]]
        G.append((y, kind, pts, x, r))
    G.sort(key=lambda g: g[0])
    return G


@rgb
def draw_grain(img, t, c):
    s = state(c, GRAIN0)
    if s["rock"] < .5:
        d = bg(img, (150, 130, 104))
        for y, kind, pts, x, r in grains():
            if kind == 0:
                g = s["glass"]
                d.polygon(pts, fill=A((176 + 50 * g, 182 + 46 * g, 184 + 44 * g), .55 + .25 * g), outline=A((236, 240, 240), .6 + .4 * g))
                d.ellipse([x - r * .45, y - r * .45, x - r * .1, y - r * .1], fill=A(WHITE, .35 + .5 * g))
            elif kind == 1:
                d.polygon(pts, fill=(226, 204, 186), outline=(170, 150, 130))
            else:
                d.polygon(pts, fill=(58, 52, 50), outline=(30, 28, 28))
        if s["glass"] > .5:
            tag(d, (960, 180), "すきとおった つぶ（石英）", 54, YEL, cl(s["glass"] * 2 - 1))
        end(img, c, "見本の図")
        return
    # 花崗岩のかたまりが、雨で砂になる
    d = bg(img, (40, 50, 62))
    a = sky(1)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    gy = 840
    d.rectangle([0, gy, W, H], fill=(96, 84, 70))
    rng = np.random.default_rng(9)
    fall = s["fall"]
    cx, top = 960, 260 + 120 * fall
    blk = [(560, gy), (600, top + 120), (760, top), (1160, top + 20), (1330, top + 140), (1380, gy)]
    d.polygon(blk, fill=(196, 178, 166), outline=(120, 108, 100))
    for _ in range(500):                                         # 石英・長石・雲母のまだら
        x, y = rng.uniform(580, 1360), rng.uniform(top + 40, gy - 8)
        k = rng.choice(3, p=[.4, .4, .2])
        col = ((214, 214, 210), (232, 206, 192), (50, 46, 44))[k]
        r = rng.uniform(5, 13)
        if cv2.pointPolygonTest(np.array(blk, np.float32), (x, y), False) > 0:
            d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=col)
    for i in range(int(14 * s["crack"])):                       # ひび
        x, y = rng.uniform(640, 1300), rng.uniform(top + 60, gy - 60)
        p = [(x, y)]
        for _ in range(5):
            x += rng.uniform(-40, 40)
            y += rng.uniform(20, 50)
            p.append((x, y))
        d.line(p, fill=(70, 60, 56), width=4)
    if fall > .01:                                               # くずれて砂の山
        n = int(1400 * fall)
        for _ in range(n):
            u = rng.uniform(-1, 1)
            x = 960 + u * (560 + 260 * fall)
            y = gy - (1 - abs(u)) ** 1.4 * 110 * fall * rng.uniform(.2, 1.0)
            k = rng.choice(3, p=[.45, .4, .15])
            d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=((210, 208, 200), (230, 204, 188), (60, 54, 50))[k])
    if s["rain"] > .01:
        for i in range(160):
            x = (i * 131 + t * 900) % (W + 200) - 100
            y = (i * 271 + t * 1800) % H
            d.line([(x, y), (x - 10, y + 44)], fill=A((200, 220, 240), .55 * s["rain"]), width=3)
    tag(d, (960, 150), "花崗岩", 60, YEL, cl(1 - fall * 2))
    if fall > .5:
        tag(d, (960, 150), "ぼろぼろの 砂に", 60, YEL, cl(fall * 2 - 1))
    end(img, c, "見本の図")


# ---- プール ----
POOL0 = dict(n=0., lost=0., num=0.)


@rgb
def draw_pool(img, t, c):
    s, sc = state(c, POOL0), c.seg["scene"]["st"]
    N, cols = sc.get("N", 220), sc.get("cols", 22)
    d = bg(img)
    rows = math.ceil(N / cols)
    pw = min(1640 / cols, 120)
    ph = pw * .48
    x0, y0 = 960 - cols * pw / 2, 500 - rows * (ph + 10) / 2
    n = s["n"] * N
    for i in range(N):
        k = cl(n - i)
        if k <= 0:
            break
        x, y = x0 + (i % cols) * pw, y0 + (i // cols) * (ph + 10)
        gone = i >= N - s["lost"] * N if s["lost"] > 0 else False
        col = (90, 170, 230) if not gone else (200, 80, 70)
        d.rectangle([x + 3, y, x + pw - 3, y + ph], fill=A(col, .9 * k), outline=A(WHITE, .8 * k), width=2)
        for j in (1, 2, 3):
            d.line([(x + 5, y + ph * j / 4), (x + pw - 5, y + ph * j / 4)], fill=A(WHITE, .35 * k), width=1)
    tx(d, (960, 140), sc.get("title", "25メートルプール"), 56, WHITE)
    tx(d, (960, 820), f"{int(round(n))} 杯", 96, YEL, s["num"] if sc.get("wait") else cl(s["n"] * 4), font=MIN)
    end(img, c, sc.get("cred", "出典：安本・宇多・松原（2006）の計算をもとに作成"))


# ---- 風で動く砂(横から) ----
WIND0 = dict(farm=0., wind=0., hop=0., wet=0., speed=0., nw=0., ripple=0., ridge=1., pine=0., grass=0., weak=0., hum=0., sea=1.)


def dune_y(x, s):
    """浜から陸へ、砂の高まり(3 列)。"""
    base = np.interp(x, [0, 520, 640, 1920], [700, 700, 690, 610])
    r = s["ridge"]
    for cx, h, w in ((900, 150, 220), (1260, 210, 240), (1620, 170, 230)):
        base = base - h * r * np.clip(1 - ((x - cx) / w) ** 2, 0, 1) ** 1.3 * (1 + .25 * np.sign(x - cx) * -1)
    return base


@rgb
def draw_wind(img, t, c):
    s = state(c, WIND0)
    a = sky(0).copy()
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    X = np.arange(0, W + 8, 8, dtype=np.float32)
    Y = dune_y(X, s)
    d.polygon([(0, 700), (560, 700), (560, H), (0, H)], fill=(60, 110, 150))       # 海
    for i in range(6):
        y = 712 + i * 50
        d.line([(0, y), (540, y)], fill=A((150, 196, 220), .4), width=3)
    wave = 20 * math.sin(t * 1.6)
    d.polygon([(0, 700), (520 + wave, 700), (560 + wave, 712), (0, 712)], fill=A((230, 240, 244), .8))
    pts = [(float(x), float(y)) for x, y in zip(X, Y)]
    wet = s["wet"]
    sand = tuple(int(v * (1 - .35 * wet)) for v in SAND)
    d.polygon([(560, 700)] + [p for p in pts if p[0] >= 560] + [(W, H), (560, H)], fill=sand)
    if s["ripple"] > .01:                                        # 風紋
        for x in range(600, W, 26):
            y = float(np.interp(x, X, Y))
            d.arc([x - 14, y + 4, x + 14, y + 20], 200, 340, fill=A((176, 150, 110), s["ripple"]), width=3)
    if s["grass"] > .01:
        rng = np.random.default_rng(3)
        for x in rng.uniform(700, W, int(500 * s["grass"])):
            y = float(np.interp(x, X, Y))
            h = rng.uniform(14, 34)
            d.line([(x, y + 4), (x + rng.uniform(-6, 6), y - h)], fill=(84, 132, 64), width=3)
    if s["pine"] > .01:                                          # 松林
        for i, x in enumerate(range(1000, 1500, 48)):
            y = float(np.interp(x, X, Y))
            h = 150 * s["pine"]
            d.line([(x, y), (x, y - h)], fill=(90, 66, 48), width=8)
            d.ellipse([x - 46, y - h - 50, x + 46, y - h + 26], fill=(46, 84, 50))
            d.ellipse([x - 34, y - h - 90, x + 34, y - h - 26], fill=(54, 96, 56))
    if s["farm"] > .01:                                          # 砂がふりこむ畑と家
        f = s["farm"]
        for x in range(1560, 1900, 26):
            y = float(np.interp(x, X, Y))
            d.line([(x, y + 2), (x - 4, y - 26 * (1 - .7 * f))], fill=(84, 132, 64), width=4)
        for x in (1640, 1800):
            y = float(np.interp(x, X, Y))
            d.rectangle([x - 50, y - 70, x + 50, y], fill=(150, 120, 90), outline=(90, 70, 52), width=3)
            d.polygon([(x - 66, y - 70), (x + 66, y - 70), (x, y - 120)], fill=(96, 70, 52))
            d.polygon([(x - 54, y), (x - 54, y - 40 * f), (x - 10, y)], fill=SAND)
    if s["hop"] > .01:                                           # はねる砂
        for i in range(60):
            u = ((t * .5 + i * .137) % 1)
            x0 = 600 + (i * 97) % 900
            x = x0 + u * 180
            y = float(np.interp(x, X, Y)) - math.sin(u * math.pi) * (40 + (i % 5) * 12)
            d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=A((150, 120, 80), s["hop"]))
    if s["wind"] > .01:
        k = s["wind"] * (1 - .6 * s["weak"])
        for j, y in enumerate((250, 360, 470)):
            off = (t * 320 + j * 200) % 400
            for x in range(-400, W, 400):
                xx = x + off
                L = 220 * k
                if s["pine"] > .5 and xx > 1000:
                    L *= .45
                arrow(d, (xx, y), (xx + L, y + 20), WHITE, 10, .85 * s["wind"], 34)
    if s["speed"] > .01:
        tag(d, (960, 140), "砂が動き出す風：秒速 4〜9m", 56, YEL, s["speed"])
    if s["nw"] > .01:
        tag(d, (520, 150), "冬から春：北西の季節風", 52, WHITE, s["nw"])
    if s["hum"] > .01:
        tag(d, (1440, 150), "湿り気 50年で 1割ふえた", 50, WHITE, s["hum"])
    tx(d, (300, 780), "日本海", 50, (200, 230, 250), s["sea"])
    end(img, c, "出典：大槻ほか（1999）・神近（水の文化21号）をもとにした見本の図")


# ---- 砂丘の断面 ----
CUT0 = dict(open=0., new=0., ash=0., old=0., pum=0., grow=1.)


@rgb
def draw_cut(img, t, c):
    s = state(c, CUT0)
    img.paste(Image.fromarray(sky(0).clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    X = np.arange(0, W + 10, 10, dtype=np.float32)
    top = 780 - 420 * np.clip(1 - ((X - 1000) / 820) ** 2, 0, 1) ** .8
    oldt = 860 - 220 * np.clip(1 - ((X - 980) / 760) ** 2, 0, 1) ** .9
    asht = oldt - 70
    newt = top * s["grow"] + asht * (1 - s["grow"])
    poly = lambda up, lo: [(float(x), float(y)) for x, y in zip(X, up)] + [(float(x), float(y)) for x, y in zip(X[::-1], lo[::-1])]
    bot = np.full_like(X, H)
    o = s["open"]
    d.polygon(poly(oldt, bot), fill=(196, 172, 128) if o > .5 else SAND)
    d.polygon(poly(asht, oldt), fill=(70, 58, 50) if o > .5 else SAND)
    d.polygon(poly(np.minimum(newt, asht), asht), fill=SAND)
    if o > .5:
        rng = np.random.default_rng(2)
        for _ in range(int(220 * cl(s["pum"]))):
            x = rng.uniform(160, 1840)
            y0 = float(np.interp(x, X, asht))
            y = rng.uniform(y0 + 8, y0 + 42)
            d.ellipse([x - 6, y - 5, x + 6, y + 5], fill=(236, 230, 214))
        for k, (nm, yy, x, col) in enumerate((("新しい砂丘の砂", .5 * (newt + asht), 1000, YEL), ("黒っぽい土（火山灰）", .5 * (asht + oldt), 1520, ORG), ("古い砂丘の砂", oldt + 120, 700, WHITE))):
            a = (s["new"], s["ash"], s["old"])[k]
            tag(d, (x, float(np.interp(x, X, yy))), nm, 50, col, a)
        if s["pum"] > .5:
            tag(d, (420, 250), "大山の軽石 約5万年前", 50, YEL, cl(s["pum"] * 2 - 1) * (1 - s["old"]))  # 古い砂丘の札が出たら消す(札は3つまで)
    end(img, c, "出典：国土交通省 殿ダム周辺の地質資料・山陰海岸ジオパークをもとにした見本の図")


# ---- すり鉢 ----
BOWL0 = dict(depth=0., bld=0., water=0., ang=0.)


@rgb
def draw_bowl(img, t, c):
    s = state(c, BOWL0)
    img.paste(Image.fromarray(sky(0).clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rim, M = 330, 16.0                                           # ふちの y、1m の画素
    bot = rim + 30 * M
    X = np.arange(0, W + 10, 10, dtype=np.float32)
    k = math.tan(math.radians(32))
    Y = np.minimum(bot, rim + np.maximum(0, 30 * M - np.maximum(np.abs(X - 960) - 70, 0) * k * .95))
    Y = np.where(np.abs(X - 960) > 70 + 30 * M / k / .95, rim - 10 * np.sin(X * .01), Y)
    d.polygon([(float(x), float(y)) for x, y in zip(X, Y)] + [(W, H), (0, H)], fill=SAND)
    if s["water"] > .01:
        w = 110 * s["water"]
        d.ellipse([960 - w, bot - 14, 960 + w, bot + 10], fill=(80, 150, 200))
    if s["bld"] > .01:                                           # 10 階建て(約 30m)
        b = s["bld"]
        x0, x1 = 900, 1020
        hh = 30 * M * b
        d.rectangle([x0, bot - hh, x1, bot], fill=A((150, 160, 176), .92), outline=A((80, 86, 96)), width=3)
        for f in range(1, 10):
            y = bot - hh * f / 10
            d.line([(x0, y), (x1, y)], fill=A((90, 96, 106), .8), width=2)
        tag(d, (1180, bot - hh / 2), "10階建て", 48, WHITE, cl(b * 2 - 1))
    if s["depth"] > .01:
        x = 640
        d.line([(x, rim), (x, rim + (bot - rim) * s["depth"])], fill=A(YEL), width=8)
        for y in (rim, bot):
            d.line([(x - 22, y), (x + 22, y)], fill=A(YEL, s["depth"]), width=6)
        tag(d, (x - 150, (rim + bot) / 2), "深さ 30m", 54, YEL, cl(s["depth"] * 2 - 1))
    if s["ang"] > .01:
        x0 = 960 + 70
        d.line([(x0, bot), (x0 + 320, bot)], fill=A(WHITE, s["ang"]), width=4)
        d.arc([x0 - 240, bot - 240, x0 + 240, bot + 240], 360 - 32 * s["ang"], 360, fill=A(YEL), width=7)
        tag(d, (x0 + 330, bot - 70), "32度", 56, YEL, s["ang"])
    end(img, c, "出典：国土交通省 殿ダム周辺の地質資料をもとにした見本の図")


# ---- 年表 ----
YEAR0 = dict(y=1910., foc=1935., z=1.)
EV = [(1918, "砂をふせぐ木を植える", 0, 150), (1927, "県の八景に入らない", 1, 90), (1951, "全体に木を植えると決める", 0, 130), (1952, "一面の砂の海", 1, 90),
      (1953, "砂地を畑にする法律", 0, 250), (1955, "30ヘクタールが天然記念物", 1, 110), (1972, "松林を切り始める", 0, 150), (1975, "千代川の改修が終わる", 1, 90),
      (1991, "草を抜く実験", 0, 150), (2011, "殿ダムの完成", 1, 90)]


@rgb
def draw_years(img, t, c):
    s = state(c, YEAR0)
    d = bg(img, (34, 44, 58))
    X = lambda y: 960 + (y - s["foc"]) * 17 * s["z"]
    by = 560                                                     # 上の大きな字(y=170)に札がかからない高さ
    d.line([(0, by), (W, by)], fill=A((150, 160, 170), .5), width=8)
    d.line([(0, by), (X(s["y"]), by)], fill=A(YEL), width=8)
    for y in range(1900, 2021, 5):
        if 0 < X(y) < W:
            d.line([(X(y), by - (16 if y % 10 == 0 else 8)), (X(y), by + (16 if y % 10 == 0 else 8))], fill=A(WHITE, .7), width=3)
            if y % 10 == 0:
                tx(d, (X(y), by + 46), str(y), 34, (170, 180, 190))
    only = c.seg["scene"]["st"].get("only")
    for y, nm, lo, hh in EV:
        if only and y not in only:
            continue
        k = cl((s["y"] - y) + .5)                                # 止まる位置が年+0.5を過ぎれば札は出きる
        x = X(y)
        if k < .02 or not 60 < x < W - 60:
            continue
        hh *= k
        yy = by + hh + 30 if lo else by - hh
        d.line([(x, by), (x, yy)], fill=A(YEL, .8), width=4)
        r = 12 + (6 * math.sin(c.t * 4) if abs(s["y"] - y) < 3 else 0)
        d.ellipse([x - r, by - r, x + r, by + r], fill=A(YEL))
        tx(d, (x, yy + (-36 if not lo else 36)), str(y) + "年", 42, YEL, k)
        tx(d, (x, yy + (-84 if not lo else 84)), nm, 46, WHITE, k)
    end(img, c, "出典：大槻ほか（1999）・神近（水の文化21号）・国土交通省", .6)


# ---- 浜のがけ ----
CLIFF0 = dict(h=0., cut=0.)


@rgb
def draw_cliff(img, t, c):
    s = state(c, CLIFF0)
    img.paste(Image.fromarray(sky(0).clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    M = 52.0                                                     # 1m の画素
    beach = 860
    top = beach - 7 * M * (.25 + .75 * s["cut"])
    xc = 820
    d.polygon([(0, beach + 20), (xc - 40, beach), (W, beach), (W, H), (0, H)], fill=(60, 110, 150))
    d.polygon([(0, beach + 30), (xc - 60, beach + 4), (xc + 40, beach), (xc + 40, H), (0, H)], fill=(206, 184, 142))
    d.polygon([(xc, beach), (xc + 20, top), (W, top - 30), (W, H), (xc, H)], fill=SAND)
    for y in np.arange(top + 20, beach, 22):                     # がけの層の模様
        d.line([(xc + 6 + (y - top) * .02, y), (W, y - 20)], fill=A((180, 156, 116), .8), width=2)
    for x in range(xc + 20, xc + 220, 30):                       # 根が出ている
        d.line([(x, top + 2), (x + 8, top + 50)], fill=(110, 90, 60), width=3)
    if s["h"] > .01:
        x = xc - 140
        d.line([(x, beach), (x, beach - (beach - top) * s["h"])], fill=A(YEL), width=8)
        for y in (beach, top):
            d.line([(x - 22, y), (x + 22, y)], fill=A(YEL, s["h"]), width=6)
        tag(d, (x - 170, (beach + top) / 2), "約 7m", 58, YEL, cl(s["h"] * 2 - 1))
    p, hp = xc + 360, 1.7 * M                                    # 人(1.7m)
    y = top - 30 * (360 / (W - xc))
    d.ellipse([p - 12, y - hp, p + 12, y - hp + 24], fill=(40, 40, 46))
    d.line([(p, y - hp + 24), (p, y - hp * .45)], fill=(40, 40, 46), width=10)
    d.line([(p, y - hp * .45), (p - 14, y)], fill=(40, 40, 46), width=8)
    d.line([(p, y - hp * .45), (p + 14, y)], fill=(40, 40, 46), width=8)
    end(img, c, "出典：安本・宇多・松原（2006）をもとにした見本の図")


# ---- 雨→川→波→風 ----
FLOW0 = dict(n=0., stop=0.)
STEP = [("雨", "山をくずす", (130, 186, 246)), ("川", "運ぶ", (100, 160, 220)), ("波", "浜に上げる", (150, 210, 230)), ("風", "積み上げる", (240, 220, 160))]


@rgb
def draw_flow(img, t, c):
    s, sc = state(c, FLOW0), c.seg["scene"]["st"]
    d = bg(img)
    for i, (a, b, col) in enumerate(STEP):
        k = cl(s["n"] - i)
        x = 300 + i * 440
        r = 150 + 8 * math.sin(t * 2 + i) * k
        d.ellipse([x - r, 480 - r, x + r, 480 + r], fill=A(col, .25 + .7 * k), outline=A(WHITE, .4 + .6 * k), width=5)
        tx(d, (x, 460), a, 120, WHITE, .3 + .7 * k, font=MIN)
        tx(d, (x, 690), b, 48, YEL, k)
        if i < 3:
            arrow(d, (x + 170, 480), (x + 270, 480), WHITE, 10, .3 + .7 * cl(s["n"] - i - 1), 34)
    if s["stop"] > .01:                                          # どれか 1 つが止まると
        i = sc.get("which", 1)
        x = 300 + i * 440
        d.line([(x - 120, 360), (x + 120, 600)], fill=A(RED, s["stop"]), width=18)
        d.line([(x + 120, 360), (x - 120, 600)], fill=A(RED, s["stop"]), width=18)
    tx(d, (960, 820), "鳥取砂丘", 64, WHITE, cl(s["n"] - 3), font=MIN)
    end(img, c, "")
