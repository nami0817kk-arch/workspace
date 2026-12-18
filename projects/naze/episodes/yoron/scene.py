"""与論島の回の絵。map 立体の地図(kit)／lens 島の断面(石灰岩・古い岩・海水の上に浮く真水)／pool プールの数(鳥取の回の物)。"""
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "tottori"), str(D.parent / "iide")]   # 図の部品(base)は飯豊山、pool は鳥取の回の物
for _m in ("base", "tfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
import tfig  # noqa: E402
from base import A, BLUE, H, RED, W, WHITE, YEL, arrow, cl, tag, tx  # noqa: E402,F401
from naze import kit  # noqa: E402
from naze.kit import state  # noqa: E402

LENS_CRED = "図：『日本の地下水』与論島（山本昭夫）をもとにした概念図。地下水の面の高さは強調"


def draw_map(img, t, c):
    """kit の地図。大きな字は、その行が終わったら消す(場面が続いても重ならない)。"""
    for f in c.seg["fx"]:
        if f["k"] == "big" and "end" not in f:
            f["end"] = next((l["end"] for l in c.seg["lines"] if l["end"] > f["_at"]), f["_at"] + 4) - f["_at"] + .2
    kit.draw_map(img, t, c)


def draw_pool(img, t, c):
    sc = c.seg["scene"]
    sc["st"].setdefault("cred", sc.get("cred", "図：自分で計算（25mプール1杯＝360m³）"))
    tfig.draw_pool(img, t, c)


# ---- 島の断面 ----
# 島は西(左)から東(右)へ切った形。茶花(西)は古い岩が浅く、古里(東)の下は深い谷。
# rain 雨・seep しみこむ矢印・dol くぼ地・base 古い岩・fill 真水がたまる・sea 下の海水・h 地下水の面の高さ(m)・pump くみ上げ・
# well 井戸・salty 海べの井戸が塩からい・dam 地下ダム・fault 断層・lab 地名・ow 外の海の流れこみ
LENS0 = dict(rain=0., seep=0., dol=0., base=1., fill=1., sea=1., h=1.0, pump=0., well=0., salty=0., dam=0., fault=0., lab=1., ow=0., zoom=0.)
Y0, PPM = 430.0, 3.0                                            # 海面の画面の y・1m の画素(地下)
X0, X1 = 260.0, 1660.0                                          # 島の西のはし・東のはし
XW = 1180.0                                                     # 水道の井戸


def ground(x):
    """地面の高さ(m)。ゆるいおわんをふせた形(最高 97m)。"""
    u = np.clip((x - X0) / (X1 - X0), 0, 1)
    g = 8 + 80 * np.sin(np.pi * u) ** 1.4 + 6 * np.sin(u * 23)
    return np.where((x < X0) | (x > X1), -30.0, g)


def basement(x):
    """古い岩の上の面(m)。西は浅く、東(古里)は深い谷が海へ開く。"""
    u = (x - X0) / (X1 - X0)
    return -25 - 25 * u - 115 * np.exp(-((u - .72) / .13) ** 2) * (u < .72) - 115 * (u >= .72) * np.exp(-((u - .72) / .5) ** 2)


@lru_cache(maxsize=1)
def tex():
    lime = tfig.tex((214, 204, 176), 3, 40, .16)
    rock = tfig.tex((92, 84, 80), 5, 90, .18)
    rng = np.random.default_rng(4)
    holes = np.zeros((H, W), np.float32)
    for x, y, r in zip(rng.uniform(0, W, 900), rng.uniform(0, H, 900), rng.uniform(2, 6, 900)):
        holes[int(max(0, y - r)):int(y + r), int(max(0, x - r)):int(x + r)] = 1
    return lime * (1 - .35 * holes[..., None]), rock


def draw_lens(img, t, c):
    s = state(c, LENS0)
    T = c.seg["start"] + t
    lime, rock = tex()
    x = np.arange(W, dtype=np.float32)
    g, b = ground(x), basement(x)
    isl = (x >= X0) & (x <= X1)
    h = s["h"] - s["pump"] * 1.6 * np.exp(-((x - XW) / 150) ** 2)            # くむと井戸のまわりの面が下がる
    h = h + s["dam"] * .8 * np.clip((x - 900) / 300, 0, 1) * (x < 1500)      # 地下ダムの上流は面が上がる
    edge = np.clip(np.minimum(x - X0, X1 - x) / 260, 0, 1)                    # 海べでは面が海面に近づく
    hh = h * edge
    wt = Y0 - hh * 30 * s["fill"]                                            # 地下水の面(画面、高さは強調)
    itf = Y0 + 40 * hh * PPM * s["fill"]                                     # 真水と海水の境(40 倍)
    yg, yb = Y0 - g * 1.6, Y0 - b * PPM
    yy = np.arange(H, dtype=np.float32)[:, None]
    sky = tfig.sky()
    out = sky.copy()
    sea = (yy > Y0) & ~isl[None, :] | (yy > Y0) & (yy > yg[None, :])
    out[sea] = (out[sea] * .15 + np.array([36, 96, 150], np.float32) * .85)
    land = isl[None, :] & (yy >= yg[None, :])
    out = np.where(land[..., None], lime, out)
    fresh = land & (yy >= wt[None, :]) & (yy < np.minimum(itf, yb)[None, :]) & (yy < 900)
    salt = land & (yy >= np.maximum(itf, Y0)[None, :]) & (yy < yb[None, :])
    out = np.where(fresh[..., None], out * .45 + np.array([90, 190, 240], np.float32) * .55, out)
    out = np.where(salt[..., None], out * (1 - .6 * s["sea"]) + np.array([30, 70, 120], np.float32) * .6 * s["sea"], out)
    bm = (yy >= yb[None, :]) & (isl[None, :] | (yy > yg[None, :]))
    out = np.where(bm[..., None], out * (1 - s["base"]) + rock * s["base"], out)
    img.paste(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.line([(0, Y0), (W, Y0)], fill=A(WHITE, .35), width=2)
    if s["dol"] > .01:                                                       # くぼ地に雨が集まる
        for xd in (420, 560, 700):
            d.ellipse([xd - 46, yg[xd] - 10, xd + 46, yg[xd] + 18], fill=A((80, 70, 56), .8 * s["dol"]))
            tx(d, (xd, yg[xd] - 40), "くぼ地", 30, WHITE, s["dol"])
    if s["rain"] > .01:
        for i in range(70):
            xr = X0 + (i * 97.3) % (X1 - X0)
            yr = 120 + ((T * 420 + i * 53) % 260)
            if yr < yg[int(xr)]:
                d.line([(xr, yr), (xr - 6, yr + 22)], fill=A((200, 225, 255), .8 * s["rain"]), width=3)
    if s["seep"] > .01:
        for xs in range(int(X0) + 120, int(X1) - 60, 170):
            k = (T * .5 + xs / 300) % 1
            y1 = yg[xs] + 20 + k * max(20, wt[xs] - yg[xs] - 30)
            arrow(d, (xs, y1 - 40), (xs, y1), (120, 200, 255), 6, s["seep"] * (1 - k * .5), 22)
    if s["well"] > .01:
        top = yg[int(XW)]
        bot = wt[int(XW)] + 60
        d.rectangle([XW - 9, top - 30, XW + 9, bot], fill=A((60, 60, 70), s["well"]))
        tx(d, (XW + 120, top + 40), "水道の井戸", 30, WHITE, s["well"])
        if s["pump"] > .01:
            arrow(d, (XW + 40, bot - 10), (XW + 40, top - 20), YEL, 8, s["pump"])
    if s["salty"] > .01:
        for xs in (330, 450, 1580):
            d.rectangle([xs - 6, yg[xs] - 18, xs + 6, Y0 + 70], fill=A((60, 60, 70), s["salty"]))
            tx(d, (xs, yg[xs] - 44), "しょっぱい", 28, (255, 140, 120), s["salty"])
    if s["dam"] > .01:
        xd = 1500
        d.rectangle([xd - 10, yb[xd] - (yb[xd] - wt[xd] + 20) * s["dam"], xd + 10, yb[xd]], fill=A((170, 170, 176), .95))
        tx(d, (xd - 150, Y0 + 60), "地下ダムの壁", 30, WHITE, s["dam"])
    if s["fault"] > .01:
        for xf in (760,):
            d.line([(xf, yg[xf]), (xf + 40, 880)], fill=A(RED, s["fault"]), width=5)
        tx(d, (840, 840), "断層", 32, RED, s["fault"])
    if s["ow"] > .01:
        for i in range(4):
            k = (T * .4 + i / 4) % 1
            xa = X1 + 140 - k * 300
            arrow(d, (xa + 60, 640), (xa, 640), (150, 210, 255), 6, s["ow"] * (1 - k), 22)
    if s["lab"] > .01:
        tx(d, (X0 + 120, 150), "西（茶花）", 34, WHITE, s["lab"])
        tx(d, (X1 - 120, 150), "東（古里）", 34, WHITE, s["lab"])
        tx(d, (520, 330), "石灰岩（サンゴの石）", 30, WHITE, s["lab"] * s["base"])
        tx(d, (430, 760), "古い岩", 30, WHITE, s["lab"] * s["base"])
        if s["fill"] > .3:
            tx(d, (980, Y0 + 40), "真水", 32, (150, 220, 255), s["lab"] * cl(s["fill"] * 2 - .6))
        if s["sea"] > .3 and s["fill"] > .3:
            tx(d, (1260, min(870, Y0 + 40 * s["h"] * PPM + 70)), "海水", 32, (170, 210, 250), s["lab"] * s["sea"])
    tfig.end(img, c, LENS_CRED, sway=.6)
