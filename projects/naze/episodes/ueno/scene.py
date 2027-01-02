"""上野駅の回の絵。sec 駅を縦に切った図(地下水・おもり・アンカー)／tub お風呂と洗面器／city 井戸と下がる地下水／lv 水位の年表／cmp 大きさと重さの比べ／kod 新小平駅／pond 不忍池への道。
駅の大きさと階は工事の論文(深さ30m・幅48m・長さ840m)から。地層の境・アンカーの長さ・浮き上がりは目安の図。"""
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

BLU, IRON, DOWN, CON = (96, 184, 255), (118, 136, 164), (236, 92, 60), (176, 180, 184)
C_SEC = "駅の形：国鉄の工事報告（1982・1985年）／地下水位：東京都環境局。地層と動きは概念図"
C_NOTE = "しくみを見せる概念図。大きさ・動きは目安"
C_LV = "水位：東京都環境局／JR東日本の報告（2006年）の図から読み取り。1997年より前は点を結んだ目安"
C_KOD = "1991年の記録：東京都地質調査業協会 技術ノート No.52。形と動きは概念図"
C_CITY = "東京都環境局の資料をもとにした概念図"
C_POND = "JR東日本の報告（2006年）・東京都の事例をもとにした概念図"


@lru_cache(maxsize=12)
def _bg(top, bot):
    g = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    return (np.array(top, np.float32) * (1 - g) + np.array(bot, np.float32) * g) * np.ones((1, W, 1), np.float32)


SHADE = np.clip(np.linspace(.35, 1.25, 90), 0, 1)[:, None, None].astype(np.float32)



def _end(img, c, cr):
    """出典の字が明るい空に埋もれないように、上の帯を暗くしてから終える。"""
    a = np.asarray(img.convert("RGB").crop((0, 0, W, 90))).astype(np.float32) * SHADE
    img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))
    tfig.end(img, c, cr)


def base(img, top=(40, 52, 78), bot=(18, 24, 38)):
    return show(img, _bg(top, bot))


# ---- 駅を縦に切った図。横 x(m)・深さ y(m) ----
PX, X0, Y0 = 16, -75.0, -42.0                                     # 地面の絵: 1m=16px


@lru_cache(maxsize=1)
def _ground():
    w, h = int(200 * PX), int(112 * PX)
    y = np.linspace(Y0, Y0 + 112, h, dtype=np.float32)[:, None]
    x = np.linspace(X0, X0 + 200, w, dtype=np.float32)[None, :]
    rng = np.random.RandomState(4)
    wav = 1.1 * np.sin(x / 13) + .7 * np.sin(x / 5.1 + 2)
    yy = y + wav
    a = np.zeros((h, w, 3), np.float32)
    for lo, c in ((-99, (150, 130, 102)), (2, (190, 160, 112)), (16, (128, 118, 112)), (28.6, (170, 142, 92)), (35, (196, 168, 120))):
        a[yy >= lo] = c
    n = cv2.GaussianBlur(rng.rand(h, w).astype(np.float32), (0, 0), 1.2)
    n2 = cv2.GaussianBlur(rng.rand(h, w).astype(np.float32), (0, 0), 14)
    a *= (1 + (n - .5) * 1.1 + (n2 - .5) * 5)[..., None]
    gr = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(gr)
    for _ in range(1500):                                          # れきの層の小石
        px, py, r = rng.uniform(0, w), rng.uniform(29.2, 34.4), rng.uniform(3, 8)
        v = int(rng.uniform(130, 205))
        d.ellipse([px - r, (py - Y0) * PX - r * .7, px + r, (py - Y0) * PX + r * .7], fill=(v, int(v * .93), int(v * .82)))
    a = np.asarray(gr).astype(np.float32)
    sky = np.array((150, 196, 232), np.float32) * (1 - np.clip((y - Y0) / 42, 0, 1))[..., None] + np.array((232, 240, 244), np.float32) * np.clip((y - Y0) / 42, 0, 1)[..., None]
    return np.where((y < 0)[..., None], sky * np.ones((1, w, 1), np.float32), a).astype(np.uint8)


def train(d, P, k, x, y, a=1.0):
    """正面を向いた新幹線。足もとの真ん中が (x, y)。"""
    u, v = P(x, y)
    w, h = 3.3 * k, 3.7 * k
    d.rounded_rectangle([u - w / 2, v - h, u + w / 2, v], .8 * k, fill=A((238, 242, 246), a))
    d.pieslice([u - w / 2, v - h, u + w / 2, v - h * .2], 180, 360, fill=A((30, 130, 96), a))
    d.rounded_rectangle([u - w * .3, v - h * .82, u + w * .3, v - h * .52], .3 * k, fill=A((24, 30, 42), a))
    d.rectangle([u - w / 2, v - h * .34, u + w / 2, v - h * .28], fill=A((226, 90, 150), a))
    for q in (-.3, .3):
        d.ellipse([u + q * w - .18 * k, v - h * .2, u + q * w + .18 * k, v - h * .2 + .36 * k], fill=A((255, 244, 190), a))


def man(d, P, k, x, y, col=(50, 60, 84)):
    u, v = P(x, y)
    d.ellipse([u - .2 * k, v - 1.7 * k, u + .2 * k, v - 1.3 * k], fill=A(col))
    d.rounded_rectangle([u - .26 * k, v - 1.25 * k, u + .26 * k, v], .12 * k, fill=A(col))


ROOMS = [(3.6, 8.6), (9.6, 13.8), (14.8, 19.4), (20.4, 28.2)]
PLAT = [(6.6, 18.0), (30.0, 41.4)]
ANCX = (8.2, 11.0, 13.6, 16.6, 31.4, 34.2, 36.8, 39.8)


def station(img, s, P, k, dy, c):
    d = pen(img)
    iron, lab = cl(s["irn"]), cl(s["lab"])

    def R(x0, y0, x1, y1, **q):
        (a, b), (e, f) = P(x0, y0 + dy), P(x1, y1 + dy)
        d.rectangle([a, b, e, f], **q)
    R(0, 2.5, 48, 30, fill=A(CON), outline=A((60, 64, 70)), width=3)
    for i, (a, b) in enumerate(ROOMS):
        R(1, a, 47, b, fill=A((252, 238, 206) if i < 3 else (216, 214, 206)))
        for x in range(4, 47, 4):                                    # 天井の明かり
            R(x, a, x + 2, a + .25, fill=A((255, 255, 240)))
    for x in (12.3, 24.0, 35.7):
        for a, b in ROOMS[:3] if x == 24.0 else ROOMS:
            R(x - .45, a, x + .45, b, fill=A((150, 156, 164)))
    Q = lambda x, y: P(x, y + dy)
    for i, x in enumerate((6, 9, 17, 20, 29, 33, 40, 44)):
        man(d, Q, k, x + .5 * math.sin(c.t * .6 + i), 19.4, ((60, 70, 96), (120, 66, 60), (66, 100, 80))[i % 3])
    for x0, x1 in PLAT:
        R(x0, 26.9, x1, 28.2, fill=A((38, 40, 46)))                   # ホームの下のすきま
        if iron > .01:
            n, m_ = 18, 3
            for j in range(m_):
                for i in range(n):
                    if (i + j * n) / (n * m_) < iron:
                        bx, by = x0 + (x1 - x0) * i / n, 28.2 - (j + 1) * .42
                        R(bx + .04, by + .03, bx + (x1 - x0) / n - .04, by + .4, fill=A(IRON), outline=A((34, 42, 56)), width=2)
                        R(bx + .1, by + .07, bx + (x1 - x0) / n - .1, by + .13, fill=A((206, 220, 238)))
        R(x0 - .25, 26.6, x1 + .25, 26.95, fill=A((232, 232, 228)))
        R(x0 - .25, 26.6, x0 + .25, 26.95, fill=A((246, 200, 40)))
        R(x1 - .25, 26.6, x1 + .25, 26.95, fill=A((246, 200, 40)))
        for i in range(3):
            man(d, Q, k, x0 + 2 + 3.4 * i, 26.6, ((60, 70, 96), (120, 66, 60), (66, 100, 80))[i])
    for i, x in enumerate((3.9, 21.0, 27.0, 44.2)):
        train(d, Q, k, x, 28.1)
    if lab > .02:
        for (a, b), nm in zip(ROOMS, ("地下1階", "地下2階", "地下3階 改札", "地下4階 ホーム")):
            x, y = P(24, (a + b) / 2 - (.3 if b < 28 else 2.4))
            tx(d, (x, y), nm, 34, (255, 255, 255), lab)


def above(img, s, P, k, dy):
    """地上: 今までの駅と線路、道路と建物。"""
    d = pen(img)

    def R(x0, y0, x1, y1, col, **q):
        (a, b), (e, f) = P(x0, y0), P(x1, y1)
        d.rectangle([a, b, e, f], fill=A(col), **q)
    for x0, x1, h_, col in ((60, 72, 16, (150, 156, 170)), (74, 84, 24, (128, 138, 156)), (86, 100, 13, (168, 160, 150)), (102, 120, 20, (140, 148, 160)), (-72, -60, 9, (150, 158, 160))):
        R(x0, -h_, x1, 0, col)
        for j in range(int(h_ / 3)):
            for i in range(int((x1 - x0) / 2.4)):
                R(x0 + .7 + i * 2.4, -h_ + .9 + j * 3, x0 + 2 + i * 2.4, -h_ + 2.4 + j * 3, (222, 232, 240))
    for i, x in enumerate((-50, -38, -26, -14)):                   # 地上の線路とホーム
        R(x, -1.1, x + 8, 0, (206, 206, 200))
        R(x - .6, -6.6, x + 8.6, -6.1, (108, 116, 128))
        R(x + 3.7, -6.1, x + 4.3, -1.1, (130, 136, 146))
        u, v = P(x + 10, 0)
        d.rounded_rectangle([u - 1.4 * k, v - 3.7 * k, u + 1.4 * k, v - .2 * k], .5 * k, fill=A((214, 218, 222)))
        d.rectangle([u - 1.0 * k, v - 3.1 * k, u + 1.0 * k, v - 1.9 * k], fill=A((40, 50, 66)))
        d.rectangle([u - 1.4 * k, v - 1.6 * k, u + 1.4 * k, v - 1.3 * k], fill=A(((60, 170, 90), (40, 130, 210), (240, 130, 40), (60, 170, 90))[i]))
    R(-2, -11 + dy, 40, -3.4 + dy, (196, 200, 204))
    R(-2, -11.6 + dy, 40, -11 + dy, (120, 126, 136))
    for i in range(13):
        R(-.6 + i * 3.1, -9.6 + dy, 1.5 + i * 3.1, -5 + dy, (120, 160, 190))
    for x in (1, 12, 24, 37):
        R(x, -3.4 + dy, x + 1, 2.5 + dy, (150, 156, 164))
    x, y = P(19, -7.3 + dy)
    if k > 9:
        d.rounded_rectangle([x - 92, y - 30, x + 92, y + 30], 8, fill=A((20, 120, 70)))
        tx(d, (x, y), "上野駅", 46, WHITE)
    R(44, -.1, 58, .35, (70, 74, 80))


@rgb
def draw_sec(img, t, c):
    s = S(c, sc=13.6, mx=26, my=15.5, wl=18)
    now = c.seg["start"] + c.t
    k = s["sc"]
    P = lambda x, y: (960 + (x - s["mx"]) * k, 470 + (y - s["my"]) * k)
    f = k / PX
    ox, oy = P(X0, Y0)
    g = cv2.warpAffine(_ground(), np.float32([[f, 0, ox], [0, f, oy]]), (W, H), flags=cv2.INTER_LINEAR if f > .7 else cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
    wl, hid = s["wl"], cl(s["dry"])
    yy = np.arange(H, dtype=np.float32)[:, None]
    xx = np.arange(W, dtype=np.float32)[None, :]
    yw = P(0, wl)[1] + 3 * np.sin(xx / 60 + now * 1.6)
    wet = np.clip((yy - yw) / 3, 0, 1)[..., None] * .5 * (1 - hid)
    rip = 1 + .10 * np.sin(yy / 15 - now * 1.4 + 1.6 * np.sin(xx / 120 + now * .5))[..., None]
    g = g * (1 - wet) + np.array((26, 112, 206), np.float32) * wet * rip * 1.15
    d = show(img, g)
    if not hid:
        x = np.arange(0, W + 20, 20)
        y = P(0, wl)[1] + 3 * np.sin(x / 60 + now * 1.6)
        d.line(list(zip(x.tolist(), y.tolist())), fill=A((190, 232, 255)), width=5)
    li = s["lift"]
    dy = -li * (1 + .05 * math.sin(now * 2))
    if li > .05:
        (a, b), (e, q) = P(0, 30 + dy), P(48, 30.1)
        d.rectangle([a, b, e, q], fill=A((40, 140, 236), .9))
    anc = s["anc"]
    for i, x in enumerate(ANCX):                                    # 床から真下へのびるアンカー
        if anc > .01:
            n = 18 * cl(anc * 1.25 - i * .03)
            (a, b), (e, q) = P(x, 29.2 + dy), P(x, 30 + n)
            d.line([(a, b), (e, q)], fill=A((30, 34, 44)), width=max(5, int(.34 * k)))
            d.line([(a, b), (e, q)], fill=A(YEL), width=max(3, int(.16 * k)))
            if n > 9:
                (a, b), (e, q) = P(x - .55, 30 + 9), P(x + .55, 30 + n)
                d.rounded_rectangle([a, b, e, q], .3 * k, fill=A((190, 190, 186)), outline=A((60, 60, 60)), width=2)
    above(img, s, P, k, dy)
    station(img, s, P, k, dy, c)
    d = pen(img)
    for i, x in enumerate(ANCX):
        if anc > .3:
            (a, b) = P(x, 28.8 + dy)
            d.rounded_rectangle([a - .7 * k, b - .3 * k, a + .7 * k, b + .3 * k], 4, fill=A(YEL), outline=A((80, 60, 0)), width=2)
    up = cl(s["up"])
    if up > .02:
        ln = max(30 - wl, 1) * .32 * up + .6
        for i in range(7):
            x = 4 + i * 6.7
            bob = .25 * math.sin(now * 4 + i)
            arrow(d, P(x, 31.2 + ln + bob + dy), P(x, 30.5 + bob + dy), (150, 220, 255), max(8, int(.55 * k)), 1, max(26, int(1.9 * k)))
    dn = cl(s["down"])
    if dn > .02:
        for x in (12.3, 35.7):
            b = .3 * math.sin(now * 3)
            arrow(d, P(x, 29.2 + b), P(x, 32.6 + b), DOWN, max(12, int(1.0 * k)), dn, max(34, int(2.4 * k)))
    dw = cl(s["dw"])
    if dw > .02:                                                    # 水をくみ上げる井戸
        for x in (-5, 53):
            (a, b), (e, q) = P(x - .5, -1), P(x + .5, 30 * dw + 7)
            d.rectangle([a, b, e, q], fill=A((226, 230, 236)), outline=A((60, 70, 84)), width=2)
            for j in range(7):
                v = (now * .5 + j / 7) % 1
                u, w_ = P(x, 36 * (1 - v))
                d.ellipse([u - .3 * k, w_ - .3 * k, u + .3 * k, w_ + .3 * k], fill=A((60, 160, 245), dw))
    rl = cl(s["rul"])
    if rl > .02:                                                    # 深さの目もり
        xr = s["rx"] or 64
        a, b = P(xr, 0), P(xr, 42)
        d.line([a, b], fill=A(WHITE, rl), width=5)
        for v in range(0, 41, 10):
            u, w_ = P(xr, v)
            d.line([(u - 14, w_), (u + 14, w_)], fill=A(WHITE, rl), width=5)
            tx(d, (u + 30, w_), "地面" if v == 0 else f"{v}m", 36, WHITE, rl, anchor="lm")
    ws = cl(s["ws"])
    if ws > .02:
        u, w_ = P(s["wx"] or -19, wl)
        tag(d, (u, w_ + 46), f"地下水の高さ 地下{wl:.0f}m", 44, (170, 224, 255), ws)
    if s["bot"] > .02:
        u, w_ = P(s["bx"] or 24, 30)
        tag(d, (u, w_ + 42), "駅の底 地下30m", 44, WHITE, cl(s["bot"]))
    if s["size"] > .02:
        q = cl(s["size"])
        a, b = P(0, 32.2), P(48, 32.2)
        arrow(d, ((a[0] + b[0]) / 2, a[1]), a, YEL, 6, q, 26)
        arrow(d, ((a[0] + b[0]) / 2, a[1]), b, YEL, 6, q, 26)
        tag(d, ((a[0] + b[0]) / 2, a[1] + 44), "幅 48m ／ 長さ 840m", 46, YEL, q)
    if s["ilab"] > .02:
        u, w_ = P(12.3, 27.6)
        q = cl(s["ilab"])
        d.line([(u, w_), (u - 250, w_ + 130)], fill=A(IRON, q), width=6)
        tag(d, (u - 260, w_ + 150), "鉄のおもり", 50, (214, 228, 248), q)
    if s["alab"] > .02:
        u, w_ = P(64, 39)
        tag(d, (u, w_), "地面につなぐアンカー", 46, YEL, cl(s["alab"]))
    if s["soil"] > .02:
        for v, nm in ((9, "砂の層"), (22, "水を通しにくい層"), (32.4, "小石の層")):
            u, w_ = P(-19, v)
            tx(d, (u, w_), nm, 40, WHITE, cl(s["soil"]))
    if s["wall"] > .02:
        for x in (-1.2, 49.2):
            for j in range(4):
                v = (now * .6 + j * .25) % 1
                q = cl(s["wall"]) * math.sin(v * 3.14)
                u, w_ = P(x if x < 0 else 48.2, 22 + j * 2)
                r = .35 * k
                sg = 1 if x < 0 else -1
                d.ellipse([u + sg * v * 2.6 * k - r, w_ + v * v * 5 * k - r, u + sg * v * 2.6 * k + r, w_ + v * v * 5 * k + r], fill=A((60, 160, 245), q))
    _end(img, c, C_SEC)


# ---- お風呂と洗面器 ----
@rgb
def draw_tub(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = base(img, (196, 222, 226), (150, 186, 194))
    for i in range(0, W, 120):
        d.line([(i, 0), (i, 800)], fill=A(WHITE, .35), width=3)
    for j in range(0, 800, 120):
        d.line([(0, j), (W, j)], fill=A(WHITE, .35), width=3)
    x0, x1, y1 = 330, 1590, 780
    lv = 640 - 300 * s["lev"]                                        # 水面
    d.rectangle([x0, lv, x1, y1], fill=A((70, 160, 226), .85))
    for i in range(0, x1 - x0, 30):
        y = lv + 5 * math.sin(now * 2 + i * .03)
        d.line([(x0 + i, y), (x0 + i + 30, lv + 5 * math.sin(now * 2 + (i + 30) * .03))], fill=A((214, 242, 255)), width=6)
    push, wt, tie = cl(s["push"]), s["wt"], cl(s["tie"])
    bh, w0, w1 = 190, 300, 220
    dr = 34 + 130 * push + 62 * wt                                   # 水につかる深さ
    rest = y1 - 34
    yb = min(lv + dr, rest)
    if tie > .5:
        yb = rest - 120
    yb += 4 * math.sin(now * 2.2) * (1 - tie) * (1 if yb < rest - 1 else 0)
    cx = 960
    if tie > .02:
        for q in (-150, 0, 150):
            d.line([(cx + q, yb), (cx + q, y1)], fill=A(YEL, tie), width=10)
            d.ellipse([cx + q - 16, y1 - 20, cx + q + 16, y1 + 10], fill=A((90, 70, 20), tie))
    top = yb - bh
    d.polygon([(cx - w0, top), (cx + w0, top), (cx + w1, yb), (cx - w1, yb)], fill=A((250, 206, 92)), outline=A((170, 120, 20)))
    d.polygon([(cx - w0 + 30, top + 8), (cx + w0 - 30, top + 8), (cx + w1 - 16, yb - 24), (cx - w1 + 16, yb - 24)], fill=A((255, 240, 196)))
    n = int(round(wt * 5))
    for i in range(n):
        x = cx + (i - (n - 1) / 2) * 76
        d.rounded_rectangle([x - 34, yb - 74, x + 34, yb - 26], 6, fill=A(IRON), outline=A((34, 42, 56)), width=3)
    if push > .05:
        for q in (-170, 170):
            arrow(d, (cx + q, top - 190), (cx + q, top - 16), (60, 70, 90), 30, push, 62)
        tag(d, (cx, max(top - 130, 190)), "押しこむ", 54, WHITE, push)
    if s["up"] > .02:
        for q in (-160, 0, 160):
            y = min(yb + 130, y1 + 40) + 8 * math.sin(now * 4)
            arrow(d, (cx + q, y), (cx + q, yb + 14), (230, 248, 255), 22, cl(s["up"]), 48)
    d.line([(x0 - 14, 250), (x0 - 14, y1 + 20), (x1 + 14, y1 + 20), (x1 + 14, 250)], fill=A((246, 248, 250)), width=42, joint="curve")
    if s["nm"] > .02:
        tag(d, (cx, top + 74), "洗面器 ＝ 駅", 46, WHITE, cl(s["nm"]))
        tag(d, (x0 + 180, (lv + y1) / 2 + 30), "水 ＝ 地下水", 42, (200, 234, 255), cl(s["nm"]))
    _end(img, c, C_NOTE)


# ---- 井戸と下がる地下水 ----
@rgb
def draw_city(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    law = cl(s["law"])
    d = base(img, (166, 188, 206) if law < .5 else (150, 204, 240), (226, 226, 214))
    sk = s["sk"] * 46
    gy = 380 + sk
    d.rectangle([0, gy, W, H], fill=A((176, 148, 104)))
    for i in range(7):
        d.line([(0, gy + 50 + i * 70), (W, gy + 50 + i * 70 + 14 * math.sin(i))], fill=A((150, 122, 82), .7), width=6)
    yw = 440 + 330 * s["low"]
    d.rectangle([0, yw, W, H], fill=A((40, 124, 214), .62))
    d.line([(x, yw + 4 * math.sin(now * 2 + x * .02)) for x in range(0, W + 20, 20)], fill=A((206, 238, 255)), width=6)
    if s["sk"] > .05:
        d.line([(0, 380), (W, 380)], fill=A(RED, .8), width=4)
    pw = cl(s["pump"])
    for i, x in enumerate((240, 620, 1300, 1680)):
        h_ = (150, 120, 130, 160)[i]
        d.polygon([(x - 120, gy), (x - 120, gy - h_), (x - 60, gy - h_ - 46), (x - 60, gy - h_), (x, gy - h_ - 46), (x, gy - h_), (x + 60, gy - h_ - 46), (x + 60, gy - h_), (x + 120, gy - h_ - 30), (x + 120, gy)], fill=A(((126, 116, 116), (110, 120, 132), (132, 120, 108), (116, 112, 124))[i]))
        for q in range(3):
            d.rectangle([x - 92 + q * 66, gy - h_ + 50, x - 54 + q * 66, gy - h_ + 88], fill=A((250, 226, 150)))
        if pw > .05:
            for q in range(6):                                       # けむり
                v = (now * .16 + q / 6 + i * .2) % 1
                r = 14 + 46 * v
                d.ellipse([x + 84 + 60 * v - r, gy - h_ - 60 - 190 * v - r, x + 84 + 60 * v + r, gy - h_ - 60 - 190 * v + r], fill=A((120, 120, 124), .35 * (1 - v) * pw))
        xp = x + 30
        d.rectangle([xp - 11, gy - 10, xp + 11, 820], fill=A((228, 232, 238)), outline=A((70, 78, 90)), width=3)
        if pw > .05:
            for q in range(8):
                v = (now * .45 + q / 8) % 1
                y = 810 - (810 - gy) * v
                d.ellipse([xp - 9, y - 9, xp + 9, y + 9], fill=A((40, 140, 240), pw))
        if law > .05:
            d.line([(xp - 46, gy + 24), (xp + 46, gy + 96)], fill=A(RED, law), width=16)
            d.line([(xp + 46, gy + 24), (xp - 46, gy + 96)], fill=A(RED, law), width=16)
    st = cl(s["sta"])
    if st > .02:
        y0 = gy + 20
        d.rectangle([800, y0, 1120, y0 + 230 * st], fill=A(CON), outline=A((60, 64, 70)), width=5)
        for q in range(4):
            if 230 * st > 60 + q * 54:
                d.rectangle([814, y0 + 12 + q * 54, 1106, y0 + 52 + q * 54 - 6], fill=A((252, 238, 206)))
        tx(d, (960, y0 + 110), "新しい駅", 46, WHITE, st)
    if s["sk"] > .05:
        tag(d, (960, 334), "もとの地面", 40, WHITE, cl(s["sk"]))
    if s["wlab"] > .02:
        tag(d, (440, yw + np.interp(yw, (450, 650), (130, 48))), "地下水の高さ", 44, (190, 230, 255), cl(s["wlab"]))
    if s["cm"] > .02:
        d.rounded_rectangle([1180, 190, 1700, 300], 12, fill=A((20, 24, 34), .8 * cl(s["cm"])))
        tx(d, (1440, 245), "1年で 約24センチ", 60, YEL, cl(s["cm"]))
    _end(img, c, C_CITY)


# ---- 水位の年表 ----
JR = [(1997.3, 15), (1998, 13.7), (1998.5, 14.2), (1998.95, 18.2), (1999.5, 17.3), (2000.3, 15.7), (2000.9, 14.2), (2001.2, 13.4), (2002.3, 13), (2002.9, 12), (2003.7, 11.8), (2005.7, 11.9), (2005.85, 10.2), (2006, 10.2)]
PT = [(1978, 38), (1985, 18)] + JR


@rgb
def draw_lv(img, t, c):
    s = S(c, yr=1978)
    now = c.seg["start"] + c.t
    d = base(img, (64, 74, 104), (34, 40, 62))
    X = lambda y: 300 + (y - 1976) / 31 * 1400
    Y = lambda v: 200 + v / 42 * 560
    d.rectangle([X(1976), Y(0), X(2007), Y(42)], fill=A((168, 140, 98)))
    d.rectangle([X(1983.2), Y(2.5), X(2007), Y(30)], fill=A((190, 196, 204), .55))
    tx(d, (X(2001.5), Y(5.6)), "上野駅（新幹線の地下の駅）", 38, WHITE)
    yr = s["yr"]
    xs = [p[0] for p in PT]
    ys = [p[1] for p in PT]
    q = [(X(v), Y(np.interp(v, xs, ys))) for v in np.linspace(1978, max(yr, 1978.01), 160)]
    d.polygon(q + [(q[-1][0], Y(42)), (q[0][0], Y(42))], fill=A((40, 130, 224), .72))
    d.line(q, fill=A((206, 238, 255)), width=8, joint="curve")
    for v in range(0, 41, 10):
        d.line([(X(1976), Y(v)), (X(2007), Y(v))], fill=A(WHITE, .28), width=2)
        tx(d, (X(1976) - 20, Y(v)), "地面" if v == 0 else f"{v}m", 38, WHITE, anchor="rm")
    d.line([(X(1983.2), Y(30)), (X(2007), Y(30))], fill=A(ORG), width=7)
    tx(d, (X(1989), Y(27.6)), "駅の底", 40, ORG)
    for v in (1980, 1985, 1990, 1995, 2000, 2005):
        tx(d, (X(v), Y(42) + 34), str(v), 36, WHITE)
    for a, v, yy, nm, dx, dy in (("p1", 1978, 38, "設計のころ 38m", 190, 2), ("p2", 1985, 18, "完成のころ 18m", -40, -46), ("p3", 2006, 10.2, "2005年 約10m", -150, 58)):
        k = cl(s[a])
        if k > .02:
            r = 15 + 4 * math.sin(now * 5)
            d.ellipse([X(v) - r, Y(yy) - r, X(v) + r, Y(yy) + r], fill=A(YEL, k))
            tag(d, (X(v) + dx, Y(yy) + dy), nm, 42, YEL, k)
    if s["i1"] > .02:
        k = cl(s["i1"])
        d.rectangle([X(1995), Y(26.4), X(1997.9), Y(30)], fill=A(IRON, k))
        tag(d, (X(1995.2), Y(23.4)), "鉄のおもり", 40, (214, 228, 248), k)
    if s["i2"] > .02:
        k = cl(s["i2"])
        for j in range(4):
            x = X(2004.4) + j * 18
            d.line([(x, Y(30)), (x, Y(30) + 90 * k)], fill=A(YEL), width=7)
        tag(d, (X(1999.6), Y(36.4)), "地面につなぐ 2004〜2005年", 40, YEL, k)
    _end(img, c, C_LV)


# ---- 大きさと重さの比べ ----
def box3(d, x, y, w, h, dp, col, a=1.0):
    """手前の面の左下が (x, y)。奥行き dp の箱。"""
    f = lambda m_: tuple(int(v * m_) for v in col)
    d.polygon([(x, y - h), (x + dp, y - h - dp * .5), (x + w + dp, y - h - dp * .5), (x + w, y - h)], fill=A(f(1.18 if max(col) < 215 else 1), a))
    d.polygon([(x + w, y), (x + w + dp, y - dp * .5), (x + w + dp, y - h - dp * .5), (x + w, y - h)], fill=A(f(.66), a))
    d.rectangle([x, y - h, x + w, y], fill=A(f(.9), a))


@rgb
def draw_cmp(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    md = int(s["md"])
    a, b = cl(s["a"]), cl(s["b"])
    d = base(img, *(((50, 78, 120), (24, 40, 66)), ((86, 70, 56), (44, 36, 30)), ((40, 90, 110), (20, 46, 60)), ((80, 84, 96), (40, 42, 52)), ((60, 60, 104), (28, 28, 54)))[(md - 1) % 5])
    d.rectangle([0, 770, W, H], fill=A((20, 24, 32), .7))
    if md == 1:                                                    # 同じ大きさの水 85万t と、駅のコンクリート 42万t
        h1, h2 = 440 * a, 440 * 42 / 85 * b
        box3(d, 360, 760, 380, h1, 90, (70, 160, 236))
        box3(d, 1130, 760, 380, max(h2, 2), 90, (176, 180, 184), b)
        tx(d, (550, 700), "駅と同じ大きさの水", 40, WHITE, a)
        tx(d, (1320, 700), "駅のコンクリート", 40, WHITE, b)
        tag(d, (590, 220), f"{int(85 * a)}万トン", 74, (190, 230, 255), a)
        tag(d, (1365, 460), f"{int(42 * b + .01)}万トン", 74, YEL, b)
        _end(img, c, "自分で計算：掘った土85万m³・コンクリート17.5万m³（国鉄の報告）から。目安")
    elif md == 2:                                                  # 水面1m ぶんの押し上げと、おもりの重さ
        u = s["a"]
        x, y = 300, 640
        box3(d, x, y, 1050, 46, 330, (176, 180, 184))
        for i in range(8):
            for j in range(2):
                px, py = x + 90 + i * 130 + j * 130, y + 140 - j * 66 + 8 * math.sin(now * 4 + i)
                arrow(d, (px, py), (px, py - 74), (150, 220, 255), 16, cl(u), 40)
        tx(d, (x + 560, y - 128), "ホームのある所の床 幅48m × 長さ400m", 42, WHITE, 1 - cl(s["b"] * 4))
        tag(d, (560, 270), f"水面が {max(u, .01):.1f}m 上がる", 58, (190, 230, 255), cl(u * 3))
        tag(d, (1290, 270), f"押す力 ＋{1.9 * u:.1f}万トン", 58, YEL, cl(u * 3))
        if s["b"] > .02:
            n = int(36 * b)
            for i in range(n):
                box3(d, x + 60 + (i % 12) * 84 + (i // 12) * 84, y - 52 - (i // 12) * 42, 62, 32, 20, IRON)
            tag(d, (960, 390), "鉄 3万7000トン ＝ 水面 約2m ぶん", 56, (214, 228, 248), b)
        _end(img, c, "自分で計算：幅47.6m × 長さ400m × 水の重さ。ホームのある区間だけで考えた目安")
    elif md == 3:                                                  # 25m プール12杯
        n = 12 * a
        for i in range(12):
            x, y = 250 + (i % 4) * 380, 360 + (i // 4) * 170
            d.polygon([(x, y), (x + 60, y - 80), (x + 330, y - 80), (x + 270, y)], fill=A((240, 244, 248)))
            if i < n:
                d.polygon([(x + 14, y - 6), (x + 64, y - 74), (x + 314, y - 74), (x + 264, y - 6)], fill=A(IRON))
                d.line([(x + 30, y - 40), (x + 290, y - 40)], fill=A((206, 220, 238), .8), width=4)
        tag(d, (960, 196), "鉄だけで、25mプール 約12杯", 60, YEL, cl(a * 2))
        _end(img, c, "自分で計算：3万7000トン ÷ 鉄の重さ（1m³ 7.85トン）。プールは375m³")
    elif md == 4:                                                  # 畳1枚に車20台
        d.polygon([(700, 700), (860, 600), (1240, 600), (1080, 700)], fill=A((150, 180, 100)), outline=A((60, 90, 40)))
        tx(d, (970, 742), "畳 1枚ぶんの床", 46, WHITE)
        n = int(20 * a)
        for i in range(n):
            x, y = 250 + (i % 10) * 145, 290 + (i // 10) * 130
            col = ((214, 70, 60), (236, 236, 236), (70, 130, 210), (240, 190, 60))[i % 4]
            d.rounded_rectangle([x, y, x + 122, y + 36], 10, fill=A(col))
            d.polygon([(x + 24, y), (x + 42, y - 30), (x + 88, y - 30), (x + 104, y)], fill=A(col))
            d.polygon([(x + 34, y - 2), (x + 48, y - 24), (x + 84, y - 24), (x + 94, y - 2)], fill=A((40, 50, 66)))
            for q in (28, 94):
                d.ellipse([x + q - 13, y + 24, x + q + 13, y + 50], fill=A((24, 24, 28)))
        for q in (-120, 0, 120):
            arrow(d, (970 + q, 690 + 6 * math.sin(now * 5)), (970 + q, 530), (150, 220, 255), 22, b, 50)
        tag(d, (1470, 650), "約30トン", 76, YEL, b)
        _end(img, c, "自分で計算：水位 地下10m・床 地下30m・畳1.62m²・車1.5トンとして")
    elif md == 5:                                                  # 同じ大きさで比べる重さ
        for i, (nm, w_, col, k) in enumerate((("水", 1.0, (70, 160, 236), 1), ("コンクリート", 2.4, (176, 180, 184), a), ("鉄", 7.85, IRON, b))):
            x = 330 + i * 480
            box3(d, x, 700, 210, 210, 70, col, k)
            tx(d, (x + 105, 738), nm, 48, WHITE, k)
            tag(d, (x + 130, 370), f"{w_:g}トン", 66, YEL if i == 2 else WHITE, k)
        tx(d, (960, 240), "同じ 1立方メートルの重さ", 54, WHITE)
        _end(img, c, C_NOTE)


# ---- 新小平駅 ----
@rgb
def draw_kod(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    rain = cl(s["rain"])
    d = base(img, (70, 78, 96) if rain > .5 else (136, 176, 210), (120, 126, 136) if rain > .5 else (214, 226, 232))
    gy = 330
    d.rectangle([0, gy, W, H], fill=A((168, 128, 84)))
    for i in range(6):
        d.line([(0, gy + 70 + i * 80), (W, gy + 84 + i * 80)], fill=A((142, 104, 66), .8), width=5)
    d.rectangle([0, gy - 12, W, gy + 6], fill=A((96, 140, 70)))
    yw = 740 - 290 * s["wat"]
    d.rectangle([0, yw, W, H], fill=A((40, 124, 214), .62))
    d.line([(x, yw + 4 * math.sin(now * 2 + x * .02)) for x in range(0, W + 20, 20)], fill=A((206, 238, 255)), width=6)
    x0, x1, yb = 560, 1360, 700 - 74 * s["lift"]
    d.rectangle([x0, gy - 20, x1, 700], fill=A((70, 78, 96) if rain > .5 else (190, 210, 224)))
    if s["lift"] > .03:
        d.rectangle([x0, yb, x1, 702], fill=A((40, 140, 236)))
    lt = yb - 700
    d.polygon([(x0, gy - 26 + lt), (x0 + 44, gy - 26 + lt), (x0 + 44, yb - 44), (x1 - 44, yb - 44), (x1 - 44, gy - 26 + lt), (x1, gy - 26 + lt), (x1, yb), (x0, yb)], fill=A(CON), outline=A((60, 64, 70)))
    for a, b in ((x0 + 60, x0 + 220), (x1 - 220, x1 - 60)):
        d.rectangle([a, yb - 104, b, yb - 44], fill=A((214, 214, 208)))
        d.rectangle([a - 30, yb - 300, b + 10, yb - 286], fill=A((100, 108, 120)))
        d.rectangle([(a + b) / 2 - 7, yb - 286, (a + b) / 2 + 7, yb - 104], fill=A((130, 136, 146)))
    for x in (870, 1050):
        d.rounded_rectangle([x - 74, yb - 230, x + 74, yb - 54], 14, fill=A((220, 224, 228)))
        d.rectangle([x - 74, yb - 130, x + 74, yb - 112], fill=A((240, 130, 40)))
        d.rectangle([x - 56, yb - 206, x + 56, yb - 144], fill=A((40, 50, 66)))
    if s["leak"] > .02:
        for x, sg in ((x0 + 46, 1), (x1 - 46, -1)):
            for j in range(9):
                v = (now * .8 + j / 9) % 1
                xx, y = x + sg * 150 * v, yb - 250 + 200 * v * v
                r = 15 * (1 - .4 * v)
                d.ellipse([xx - r, y - r, xx + r, y + r], fill=A((120, 100, 70) if j % 3 == 0 else (60, 150, 236), cl(s["leak"])))
    if s["up"] > .02:
        for i in range(5):
            x = x0 + 90 + i * 155
            y = 800 + 8 * math.sin(now * 4 + i)
            arrow(d, (x, y), (x, yb + 12), (200, 236, 255), 18, cl(s["up"]), 44)
    if rain > .02:
        for i in range(150):
            x, y = (i * 137 + now * 60) % W, (i * 211 + now * 1500 + i * i * 7) % gy
            d.line([(x, y), (x - 7, y + 34)], fill=A((206, 220, 236), .75 * rain), width=3)
    if s["cm"] > .02:
        k = cl(s["cm"])
        d.line([(x1 + 30, 700), (x1 + 260, 700)], fill=A(YEL, k), width=5)
        d.line([(x1 + 30, yb), (x1 + 260, yb)], fill=A(YEL, k), width=5)
        tag(d, (x1 + 240, yb - 60), "最大 1.3m", 62, YEL, k)
    _end(img, c, C_KOD)


# ---- 不忍池へ ----
@rgb
def draw_pond(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = base(img, (150, 202, 236), (226, 238, 240))
    if s["day"] > 0:                                               # 池の水と、毎日送る水
        d = base(img, (60, 112, 104), (28, 58, 56))
        k = cl(s["day"] / 352)
        x0, x1, y0, y1 = 420, 1500, 300, 720
        d.polygon([(x0, y0), (x1, y0), (x1 - 130, y1), (x0 + 130, y1)], fill=A((34, 50, 46)))
        y = y1 - (y1 - y0 - 20) * k
        q = 130 * (y - y0) / (y1 - y0)
        d.polygon([(x0 + q, y), (x1 - q, y), (x1 - 130, y1), (x0 + 130, y1)], fill=A((64, 160, 230)))
        d.line([(x0, y0), (x0 + 130, y1), (x1 - 130, y1), (x1, y0)], fill=A((180, 210, 190)), width=8, joint="curve")
        d.rounded_rectangle([230, 236, 470, 290], 12, fill=A((170, 178, 190)))
        for j in range(6):
            v = (now * 1.1 + j / 6) % 1
            yy = 290 + (y - 290) * v
            d.ellipse([470 + 26 * v - 15, yy - 15, 470 + 26 * v + 15, yy + 15], fill=A((90, 184, 250)))
        tag(d, (960, 560), f"{int(s['day'])}日め", 78, WHITE)
        tag(d, (1310, 226), "1日 約270トン", 56, YEL)
        _end(img, c, "自分で計算：3つの池の水 9万5000m³ ÷ 1日270m³ ＝ 約352日")
        return
    gy = 350
    d.rectangle([0, gy, W, H], fill=A((170, 142, 98)))
    d.rectangle([0, 500, W, H], fill=A((40, 124, 214), .45))
    for i in range(6):
        d.line([(0, gy + 60 + i * 80), (W, gy + 72 + i * 80)], fill=A((140, 114, 76), .6), width=5)
    cln = cl(s["cln"])
    pc = tuple(int(a * (1 - cln) + b * cln) for a, b in zip((112, 128, 76), (70, 160, 200)))
    d.pieslice([170, gy - 120, 790, gy + 120], 0, 180, fill=A(pc))
    d.rectangle([150, gy - 6, 810, gy + 2], fill=A((96, 150, 80)))
    d.rectangle([182, gy - 6, 778, gy + 4], fill=A(pc))
    for i in range(11):                                             # ハスの葉
        x, y = 220 + i * 52, gy - 8 - 16 * (i % 3) + 3 * math.sin(now * 1.5 + i)
        d.line([(x, gy + 8), (x, y)], fill=A((70, 120, 60)), width=5)
        d.ellipse([x - 30, y - 10, x + 30, y + 8], fill=A((88, 160, 80)))
    tx(d, (480, gy + 58), "不忍池", 50, WHITE)
    d.rectangle([1000, gy + 24, 1500, 740], fill=A(CON), outline=A((60, 64, 70)), width=5)
    for j in range(4):
        d.rectangle([1016, gy + 42 + j * 88, 1484, gy + 116 + j * 88], fill=A((252, 238, 206)))
    for x in (1090, 1410):
        d.rounded_rectangle([x - 32, 644, x + 32, 720], 10, fill=A((238, 242, 246)))
        d.rectangle([x - 20, 656, x + 20, 680], fill=A((30, 40, 54)))
    tx(d, (1250, gy + 78), "上野駅", 46, WHITE)
    d.rectangle([1500, 630, W, 740], fill=A((90, 96, 106)), outline=A((60, 64, 70)), width=5)
    tx(d, (1665, 598), "新幹線のトンネル", 36, WHITE)
    lk = cl(s["leak"])
    if lk > .02:
        for j in range(12):
            v = (now * .7 + j * .083) % 1
            x = 1540 + j * 32
            y = 640 + 84 * v * v
            d.ellipse([x - 8, y - 12, x + 8, y + 12], fill=A((70, 170, 250), lk))
        d.rectangle([1500, 722, W, 738], fill=A((60, 160, 245), lk))
    fl = s["flow"]
    if fl > .02:
        q = [(1470, 728), (900, 728), (900, gy + 150), (640, gy + 150), (640, gy + 60)]
        d.line(q, fill=A((228, 232, 238)), width=34, joint="curve")
        d.line(q, fill=A((110, 118, 130)), width=24, joint="curve")
        L = [0]
        for a, b in zip(q, q[1:]):
            L.append(L[-1] + math.dist(a, b))
        for j in range(26):
            v = (now * .09 + j / 26) % 1 * L[-1]
            if v > fl * L[-1]:
                continue
            i = max(n for n in range(4) if L[n] <= v)
            u = (v - L[i]) / (L[i + 1] - L[i])
            x, y = q[i][0] + (q[i + 1][0] - q[i][0]) * u, q[i][1] + (q[i + 1][1] - q[i][1]) * u
            d.ellipse([x - 11, y - 11, x + 11, y + 11], fill=A((90, 190, 255)))
    if s["no"] > .02:
        tag(d, (480, 236), "流れこむ川が ない", 50, WHITE, cl(s["no"]))
    if s["sew"] > .02:
        k = cl(s["sew"])
        d.rectangle([1830, gy, 1890, 630], fill=A((96, 100, 92), k))
        arrow(d, (1860, 610), (1860, gy + 30), (110, 190, 250), 16, k, 42)
        tag(d, (1780, gy - 50), "下水道へ", 46, WHITE, k)
    _end(img, c, C_POND)
