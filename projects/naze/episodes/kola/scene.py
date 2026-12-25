"""コラの穴の回の絵。shaft 穴の断面(深さの目もり・岩の層・管・事故・掘り直し・熱)／photo 現場の写真。
ball earth sus wave core rig clock は sfig.py、therm ktb squeeze press china ocean moon は kfig.py。深さの目もり以外の大きさは目安。"""
import math
import sys
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "tottori"), str(D.parent / "iide")]   # 図の部品(base)は飯豊山、tfig は鳥取の回の物
for _m in ("base", "tfig", "sfig", "kfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
import tfig  # noqa: E402
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, rgb, tag, tx  # noqa: E402,F401
from naze import kit  # noqa: E402
from naze import stage as sg  # noqa: E402

QF = "meiryob.ttc"
BLU, STEEL, BAS = (110, 190, 250), (196, 204, 212), (34, 36, 44)
C_BOOK = "コラの公式報告の要約（USGS 1986）と、現場の技術者の記事をもとにした図"
C_NOTE = "しくみを見せる概念図。大きさの比は目安"


class St(dict):
    def __missing__(self, k):
        return 0.0


def S(c, **base):
    """場面の状態。書いていない名前は 0 から始まる。"""
    z = {k: 0.0 for f in c.seg["fx"] if f["k"] == "m" for k in f["st"]}
    return St(kit.state(c, {**z, **base}))


def has(c, *ks):
    """この場面(行のまとまり)で使う名前か。"""
    u = set(c.seg["scene"].get("st", {})) | {k for f in c.seg["fx"] if f["k"] == "m" for k in f["st"]}
    return any(k in u for k in ks)


def pen(img):
    return ImageDraw.Draw(img, "RGBA")


def pulse(c, sp=3.0):
    return .5 + .5 * math.sin((c.seg["start"] + c.t) * sp)


def show(img, a):
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    return pen(img)


def plain(d, xy, s, size=40, col=WHITE, a=1.0):
    """いま話していない札(点検の「同時に 3 つまで」に数えない)。"""
    if a < .02:
        return
    f = sg.F("YuGothB.ttc", int(size))
    l, t, r, b = d.textbbox(xy, s, font=f, anchor="mm")
    d.rounded_rectangle([l - 16, t - 10, r + 16, b + 10], 10, fill=A((14, 18, 24), a * .6), outline=A(col, a * .45), width=2)
    d.text(xy, s, font=f, fill=A(col, a * .9), anchor="mm")


def cross(d, x, y, r, a=1.0, w=22):
    if a > .02:
        d.line([(x - r, y - r), (x + r, y + r)], fill=A((230, 50, 40), a), width=w)
        d.line([(x + r, y - r), (x - r, y + r)], fill=A((230, 50, 40), a), width=w)


def quest(d, c, k, xy=(960, 470), size=200):
    if k > .02:
        tx(d, xy, "？", size, YEL, cl(k) * (.65 + .35 * pulse(c)), font=QF)


# ---- 岩の模様 ----
@lru_cache(maxsize=8)
def noise(sx, sy, seed, h=H, w=W):
    n = kit._vnoise(h, w, sx, sy, seed)
    return n / max(np.abs(n).max(), 1e-6)


@lru_cache(maxsize=6)
def rock(kind, h=H, w=W):
    """kind: gn 片麻岩(しま) / up 上の古い溶岩と泥岩 / bas 玄武岩。"""
    n, f = noise(260, 60, 3, h, w), noise(7, 7, 5, h, w)
    x, y = np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32)[:, None]
    if kind == "gn":
        b = np.sin((y + x * .22) / 13 + n * 5) + .5 * np.sin((y + x * .22) / 31 + n * 7)
        a = np.array([150, 128, 122], np.float32) + b[..., None] * np.array([26, 21, 20], np.float32)
    elif kind == "up":
        b = np.sin((y + x * .9) / 46 + n * 2.4)
        a = np.array([92, 108, 100], np.float32) + b[..., None] * np.array([13, 13, 9], np.float32)
    else:
        a = np.array(BAS, np.float32) + n[..., None] * 8
    return (a * (1 + .10 * f[..., None])).astype(np.float32)


PX, Z0, Z1 = 240, -1.0, 21.0                                      # 1km の画素・絵の上と下の深さ


@lru_cache(maxsize=1)
def column():
    """空から 17km までの、たてに長い絵。"""
    h = int((Z1 - Z0) * PX)
    z = Z0 + np.arange(h, dtype=np.float32)[:, None] / PX
    wob = 6.84 + .10 * noise(300, 300, 8, h, W) + .06 * np.sin(np.arange(W) / 150)
    a = np.where((z < wob)[..., None], rock("up", h, W), rock("gn", h, W))
    a *= (1.02 - .022 * np.clip(z, 0, 21))[..., None]
    sky = np.array([150, 184, 214], np.float32) + (z[..., None] + 1) * np.array([60, 44, 26], np.float32)
    a = np.where((z < 0)[..., None], sky, a)
    a = np.where(((z >= 0) & (z < .05))[..., None], np.array([112, 128, 70], np.float32), a)
    return a.clip(0, 255).astype(np.uint8)


def derrick(d, x, y, h, a=1.0, col=(70, 76, 84)):
    w = h * .22
    d.line([(x - w, y), (x - w * .35, y - h), (x + w * .35, y - h), (x + w, y)], fill=A(col, a), width=max(3, int(h * .035)), joint="curve")
    for i in range(5):
        u, v = i / 5, (i + 1) / 5
        p, q = w * (1 - .65 * u), w * (1 - .65 * v)
        d.line([(x - p, y - h * u), (x + q, y - h * v)], fill=A(col, a), width=max(2, int(h * .018)))
        d.line([(x + p, y - h * u), (x - q, y - h * v)], fill=A(col, a), width=max(2, int(h * .018)))


def bit(d, x, y, w, t=0.0, a=1.0, col=YEL):
    """穴の先の刃。"""
    d.polygon([(x - w, y - w * 1.5), (x + w, y - w * 1.5), (x + w * 1.15, y - w * .3), (x + w * .6, y), (x - w * .6, y), (x - w * 1.15, y - w * .3)], fill=A(col, a), outline=A((60, 40, 20), a))
    for i in range(3):
        u = (t * 2.4 + i / 3) % 1
        xx = x - w + 1.8 * w * u
        d.line([(xx, y - w * 1.4), (xx + w * .2, y - w * .1)], fill=A((90, 66, 20), a * math.sin(math.pi * u)), width=max(2, int(w * .16)))


def cracks(d, x, y, n, seed, a, sp=1.0, wet=1.0):
    """割れ目と、中の水。"""
    rng = np.random.default_rng(seed)
    for _ in range(n):
        p = [(x + rng.uniform(-1, 1) * 430 * sp, y + rng.uniform(-1, 1) * 330 * sp)]
        an = rng.uniform(-.5, .5) + (0 if rng.random() < .6 else 1.3)
        for _ in range(5):
            an += rng.uniform(-.2, .2)
            q = rng.uniform(26, 62) * sp
            p.append((p[-1][0] + q * math.cos(an), p[-1][1] + q * math.sin(an)))
        d.line(p, fill=A((26, 24, 28), a), width=int(8 * sp) + 1, joint="curve")
        if wet > .02:
            d.line(p, fill=A(BLU, a * wet), width=int(4 * sp) + 1, joint="curve")


HX = 960                                                         # 穴の x
RIM, DARK = (236, 226, 200), (16, 16, 20)
LOST = (255, 120, 90)


@rgb
def draw_shaft(img, t, c):
    s = S(c, top=-1., span=14.)
    top, span, dep = s["top"], s["span"], s["dp"]
    k = 740 / span                                               # 画素/km

    def y(z):
        return 110 + (z - top) * k

    M = np.float32([[1, 0, 0], [0, PX / k, (top - 110 / k - Z0) * PX]])
    a = cv2.warpAffine(column(), M, (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
    zz = top + (np.arange(H, dtype=np.float32) - 110) / k
    if s["heat"] > .02:                                          # 深いほど赤く
        u = (np.clip(zz / 13, 0, 1) ** 1.4 * s["heat"] * (.70 + .08 * pulse(c, 2)))[:, None, None]
        a = a * (1 - u) + (np.array([255, 84, 30], np.float32) * (.55 + .45 * a.mean(-1, keepdims=True) / 128)) * u
    if s["bas"] > .02:                                           # あるはずだった玄武岩
        u = np.clip((zz - 7.0) / .06, 0, 1)[:, None, None] * s["bas"] * (.86 - .72 * cl(s["nob"]))
        a = a * (1 - u) + rock("bas") * u
    if s["wat"] > .02:
        u = np.clip((zz - 4.5) / .05, 0, 1)[:, None, None] * s["wat"] * .34
        a = a * (1 - u) + np.array(BLU, np.float32) * u
    d = show(img, a)
    if s["crk"] > .02:
        cracks(d, HX - 380, 560, 9, 3, s["crk"], .9)
        cracks(d, HX + 400, 560, 9, 4, s["crk"], .9)
    step = 1 if span > 2.2 else .5                               # 深さの目もり
    z = math.ceil((top + .02) / step) * step
    while y(z) < 850:
        if z >= 0 and y(z) > 120:
            d.line([(150, y(z)), (190, y(z))], fill=A(WHITE, .9), width=4)
            if span < 9 or int(z) % 2 == 0:
                tx(d, (142, y(z)), "0" if z == 0 else f"{z:g}km", 32, WHITE, .95, anchor="rm")
        z += step
    d.line([(190, max(110, y(0))), (190, 850)], fill=A(WHITE, .9), width=4)
    if y(0) > 60:
        derrick(d, HX, y(0), 110 if span > 9 else 130)
    w = 13 if span > 9 else 19
    y0, br, side = max(-30, y(0)), cl(s["broke"]), s["side"]
    d1 = min(dep, 12.066) if side > .001 or br > .001 else dep
    d.rectangle([HX - w, y0, HX + w, max(y0, y(d1))], fill=A(DARK))
    for q in (-1, 1):
        d.line([(HX + q * w, y0), (HX + q * w, max(y0, y(d1)))], fill=A(RIM, .8), width=3)
    if side > .001:                                              # 7km から横へ掘り直した道
        p = []
        for i in range(61):
            zi = 7 + (12.262 - 7) * side * i / 60
            p.append((HX + 170 * sg.ease((zi - 7) / 1.4), y(zi)))
        d.line(p, fill=A(RIM), width=2 * w + 6, joint="curve")
        d.line(p, fill=A(DARK), width=2 * w, joint="curve")
        d.line([(HX, y0), (HX, y(7))] + p, fill=A(STEEL), width=max(6, w // 2), joint="curve")
        bit(d, p[-1][0], p[-1][1], w * 1.3, t)
        d.line([(HX, y(7.07)), (HX, y(12.066))], fill=A(LOST), width=max(8, w * 2 // 3))
        if s["plus"] < .02 and span > 3:
            plain(d, (HX - 210, y(10.4)), "残った管", 42, (255, 180, 150))
    if s["wat"] > .02:
        yw = y(max(.35, 4.5 - 4.15 * cl(s["rise"])))
        d.rectangle([HX - w + 3, min(yw, y(d1)), HX + w - 3, y(d1)], fill=A(BLU, .85 * cl(s["wat"])))
    if has(c, "tool"):
        _tool(d, c, s, y, y0)
    elif side <= .001 and dep > .01:
        lo = y(d1)
        if br > .02:                                             # ちぎれて残った管
            d.line([(HX, y0), (HX, y(7.07 - .8 * br))], fill=A(STEEL), width=max(6, w // 2))
            d.line([(HX, y(7.07)), (HX, lo)], fill=A(LOST), width=max(8, w * 2 // 3))
        else:
            d.line([(HX, y0), (HX, max(y0, lo - 4))], fill=A(STEEL), width=max(6, w // 2))
        if s["wat"] < .02:
            bit(d, HX, lo, w * 1.3, t * (1 - cl(s["stuck"])), 1, YEL if br < .5 else LOST)
        if max(s["stuck"], br, s["ev"], s["quake"], s["goal"], s["crk"]) < .02 and lo < 880:
            tx(d, (HX + 60, lo - 16), f"{dep * 1000:,.0f}m", 44, YEL, 1, anchor="lm")
    if s["stuck"] > .02 and br < .02:
        r = 46 + 14 * pulse(c, 5)
        d.ellipse([HX - r, y(12.0) - r, HX + r, y(12.0) + r], outline=A(RED, s["stuck"]), width=9)
        tag(d, (HX + 260, y(12.0)), "動かない", 56, RED, s["stuck"])
    if s["tower"] > .02:                                         # 東京タワー 15 本
        for i in range(15):
            q = cl(s["tower"] * 16 - i)
            yb, hh = y(12.066 - i / 3), k / 3 * .94
            x = HX + 190
            d.polygon([(x - hh * .28, yb), (x - hh * .05, yb - hh * .7), (x, yb - hh), (x + hh * .05, yb - hh * .7), (x + hh * .28, yb)], fill=A((232, 84, 50), q))
        tag(d, (HX + 440, y(9.6)), "東京タワー 15本", 50, ORG, s["tower"])
    if s["fish"] > .02:
        yy = y(6.3 + .7 * abs(math.sin(c.t * 1.3)))
        d.line([(HX, y0), (HX, yy)], fill=A(YEL), width=8)
        d.arc([HX - 26, yy - 26, HX + 26, yy + 26], 20, 200, fill=A(YEL), width=9)
        tag(d, (HX + 290, y(6.7)), "7か月、取れない", 50, YEL, s["fish"])
    if s["plus"] > .02:
        p, q = y(12.066), y(12.262)
        x = HX + 330
        d.line([(HX - 60, p), (x + 20, p)], fill=A((255, 160, 130)), width=5)
        d.line([(HX + 60, q), (x + 20, q)], fill=A(YEL), width=5)
        arrow(d, (x, p), (x, q), YEL, 10, s["plus"], 34)
        tag(d, (x + 200, (p + q) / 2), "＋196m", 72, YEL, s["plus"])
        plain(d, (HX - 290, p), "事故の深さ 12,066m", 40, (255, 190, 170), s["plus"])
    if s["ev"] > .02:
        _peaks(d, s, y, k)
    for i, (z_, n) in enumerate(((13.4, "計画 13.4km"), (15, "その先 15km"))):
        q = cl(s["goal"] - i)
        if q > .02:
            for xx in range(240, 1700, 60):
                d.line([(xx, y(z_)), (xx + 34, y(z_))], fill=A(YEL, q), width=6)
            tag(d, (1500, y(z_) - 6), n, 46, YEL, q)
    if s["ore"] > .02 and y(1.75) > 260:
        q = cl(s["ore"])
        for i, x in enumerate(np.linspace(560, 1360, 26)):
            if abs(x - HX) > 30:
                r = 14 + 7 * math.sin(x)
                yy = y(1.75) + 13 * math.sin(x / 40)
                d.polygon([(x - r, yy), (x - r * .2, yy - r), (x + r, yy - r * .2), (x + r * .3, yy + r)], fill=A((226, 176, 70) if i % 2 else (120, 200, 170), q * (.7 + .3 * pulse(c, 4))))
        tag(d, (1480, y(1.75) - 90), "銅とニッケルの鉱石", 50, YEL, cl(s["ore"] - 1))
    if s["bas"] > .02:
        d.line([(210, y(7)), (W, y(7))], fill=A(YEL, s["bas"] * .9), width=5)
        if y(7) < 780:
            tag(d, (1530, y(7) + 80), "玄武岩が あるはず", 52, WHITE, s["bas"])
            cross(d, 1530, y(7) + 80, 70, s["nob"] * s["bas"], 16)
    elif s["nob"] > .02:
        tag(d, (1500, 520), "玄武岩は 出ない", 58, YEL, s["nob"])
    if s["rise"] > .02:
        _rise(d, s)
    if s["quake"] > .02:
        x, yy = 1380, y(10)
        for i in range(4):
            r = ((c.t * .5 + i / 4) % 1) * 230
            d.ellipse([x - r, yy - r, x + r, yy + r], outline=A(RED, s["quake"] * (1 - r / 230)), width=7)
        d.ellipse([x - 15, yy - 15, x + 15, yy + 15], fill=A(RED, s["quake"]))
        d.line([(HX, yy), (x, yy)], fill=A(YEL, s["quake"]), width=5)
        tag(d, (x + 200, yy - 90), "震源の深さ 10km", 50, YEL, s["quake"])
    if s["q"] > .02:
        quest(d, c, s["q"], (1360, 560), 220)
    tfig.base_end(img, c, "同じ縮尺でくらべた図。富士山 3,776m・エベレスト 8,849m" if has(c, "ev") else C_BOOK)


def _tool(d, c, s, y, y0):
    """はかる道具とケーブル。snap 1 切れて底へ、2 つり上げ。"""
    sn = s["snap"]
    zt = 11 * s["tool"]
    cut = cl(sn) * (1 - cl((sn - 1) * 6))
    if sn > 1:
        zt = 11.9 - 9 * cl(sn - 1)
    elif sn > .01:
        zt = 8.2 + 3.7 * sn
    d.line([(HX, y0), (HX, y(2.9) if cut > .02 else y(zt))], fill=A(WHITE), width=4)
    if cut > .02:
        d.line([(HX + 8 * math.sin(i * 1.3), y(3.6 + (zt - 3.6) * i / 14)) for i in range(15)], fill=A((255, 150, 120)), width=5, joint="curve")
        tag(d, (HX + 250, y(5.5)), "8kmのケーブル", 46, (255, 180, 150), cut)
    r = 12 + 6 * pulse(c, 5)
    d.ellipse([HX - r, y(zt) - 22, HX + r, y(zt) + 22], fill=A(YEL), outline=A(WHITE), width=3)
    if sn < .02:
        tx(d, (HX + 60, y(zt)), f"{zt:.0f}km", 44, YEL, 1, anchor="lm")


def _peaks(d, s, y, k):
    """エベレストと富士山(同じ縮尺)。"""
    x, yb, e = 1400, y(12.262), cl(s["ev"])
    hh = 8.849 * k * e
    d.polygon([(x - 260, yb), (x - 150, yb - hh * .45), (x - 90, yb - hh * .62), (x, yb - hh), (x + 70, yb - hh * .72), (x + 160, yb - hh * .4), (x + 280, yb)], fill=A((86, 98, 122)), outline=A(WHITE, .6))
    d.polygon([(x - 62, yb - hh * .74), (x, yb - hh), (x + 58, yb - hh * .76), (x + 20, yb - hh * .70), (x - 12, yb - hh * .78), (x - 36, yb - hh * .69)], fill=A((238, 244, 250), e))
    tag(d, (x, yb - 90), "エベレスト 8,849m", 44, WHITE, cl(e * 2 - 1))
    f = cl(s["fj"])
    if s["rest"] > .02 and f < .5:
        arrow(d, (x + 60, y(3.413)), (x + 60, y(0)), YEL, 9, s["rest"], 32)
        tag(d, (x + 270, y(1.7)), "まだ 3,413m", 50, YEL, s["rest"] * (1 - cl(f * 2)))
    if f > .02:
        hh, yb = 3.776 * k, y(3.413) - 60 * (1 - f)
        d.polygon([(x - 230, yb), (x - 40, yb - hh), (x + 40, yb - hh), (x + 230, yb)], fill=A((74, 104, 150), f), outline=A(WHITE, f * .7))
        d.polygon([(x - 92, yb - hh * .72), (x - 40, yb - hh), (x + 40, yb - hh), (x + 92, yb - hh * .72), (x + 40, yb - hh * .78), (x, yb - hh * .68), (x - 40, yb - hh * .78)], fill=A((244, 248, 252), f))
        tag(d, (x, yb - 50), "富士山 3,776m", 40, WHITE, f)


def _rise(d, s):
    """水面の上がり方(拡大)と、25 階建てのビル。"""
    x0, x1, yb = 1270, 1840, 850
    d.rounded_rectangle([x0, 170, x1, yb + 24], 18, fill=A((18, 26, 38), .92), outline=A(WHITE, .6), width=3)
    r = cl(s["rise"])
    lv = 760 - 460 * r
    d.rectangle([x0 + 90, 200, x0 + 170, yb], fill=A((40, 44, 52)), outline=A(WHITE, .8), width=4)
    d.rectangle([x0 + 94, lv, x0 + 166, yb - 4], fill=A(BLU))
    d.line([(x0 + 60, 760), (x0 + 250, 760)], fill=A(WHITE, .7), width=4)
    arrow(d, (x0 + 215, 760), (x0 + 215, 300), YEL, 10, r, 36)
    if s["bld"] > .02:
        bx = x0 + 330
        for i in range(25):
            if s["bld"] * 26 > i:
                yy = 760 - (i + 1) * 460 / 25
                d.rectangle([bx, yy, bx + 170, yy + 16], fill=A((150, 164, 184)))
                for j in range(5):
                    d.rectangle([bx + 12 + j * 32, yy + 4, bx + 30 + j * 32, yy + 13], fill=A((255, 236, 160)))
        tag(d, (bx + 85, 806), "25階建て", 40, WHITE, s["bld"])


# ---- 写真 ----
PIC = {}


@rgb
def draw_photo(img, t, c):
    n = c.seg["scene"]["pic"]
    s = S(c, z=1., x=.5, y=.5)
    if n not in PIC:
        a = np.asarray(Image.open(D / "assets" / f"{n}.jpg").convert("RGB"))
        if n == "stamp":                                         # 切手は、台紙の上に置く
            b = tfig.tex((62, 70, 82), 4, 240, .2).astype(np.uint8).copy()
            h = 700
            q = cv2.resize(a, (int(a.shape[1] * h / a.shape[0]), h), interpolation=cv2.INTER_CUBIC)
            x0 = (W - q.shape[1]) // 2
            b[150:150 + h, x0:x0 + q.shape[1]] = q
            a = b
        k = max(W / a.shape[1], H / a.shape[0]) * 1.02
        PIC[n] = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    a = PIC[n]
    z = s["z"] * (1 + .008 * min(t, 16))
    x0, y0 = (a.shape[1] - W / z) * s["x"], (a.shape[0] - H / z) * s["y"]
    f = cv2.warpAffine(a, np.float32([[1 / z, 0, x0], [0, 1 / z, y0]]), (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REFLECT).astype(np.float32)
    if s["night"] > .02:                                         # 極夜(写真を暗く)
        f = f * (1 - .72 * s["night"]) + np.array([10, 18, 44], np.float32) * s["night"] * .6
    img.paste(Image.fromarray(sg.grade(f.clip(0, 255).astype(np.uint8), .3)), (0, 0))
    if s["night"] > .3:
        tag(pen(img), (960, 210), "11月23日 〜 1月23日", 60, WHITE, s["night"])
    tfig.base_end(img, c, c.st.media.credit(f"assets/{n}.jpg"))


from kfig import draw_china, draw_ktb, draw_moon, draw_ocean, draw_pmap, draw_press, draw_squeeze, draw_therm  # noqa: E402,F401
from sfig import draw_ball, draw_clock, draw_core, draw_earth, draw_rig, draw_sus, draw_wave  # noqa: E402,F401
