"""桜島の回の絵。map 立体の地図(kit)／sec 湾の奥(姶良カルデラ)から桜島・瀬戸海峡・大隅半島へ切った断面。"""
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "tottori"), str(D.parent / "iide")]   # 図の部品(base)は飯豊山、tfig は鳥取の回の物
for _m in ("base", "tfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
import tfig  # noqa: E402
from base import A, H, RED, W, WHITE, YEL, arrow, cl, tx  # noqa: E402,F401
from naze import kit  # noqa: E402
from naze.kit import state  # noqa: E402

SEC_CRED = "図：内閣府『1914 桜島噴火報告書』の図をもとにした概念図。高さと深さは強調"


def draw_map(img, t, c):
    """kit の地図。大きな字は、その行が終わったら消す(場面が続いても重ならない)。"""
    for f in c.seg["fx"]:
        if f["k"] == "big" and "end" not in f:
            f["end"] = next((l["end"] for l in c.seg["lines"] if l["end"] > f["_at"]), f["_at"] + 4) - f["_at"] + .2
    kit.draw_map(img, t, c)


# ---- 断面 ----
# 左が北(湾の奥・姶良カルデラ)、右が南東(桜島・瀬戸海峡・大隅半島)。高さと深さは強調した概念図。
# seto 海峡の札・lava 海峡を埋める溶岩(0→1)・well 井戸・hot 海べのお湯・erupt 山腹の火・plume 噴煙・flow マグマの通り道・
# cham マグマのたまり場・drain たまり場が空になる(負はふくらむ)・sink 地面が沈む・caldera カルデラの札・collapse くぼみの深さ・
# sakura 桜島の札・wall カルデラの壁・cut は台本の目印(絵は同じ)
SEC0 = dict(cut=1., seto=0., lava=0., well=0., hot=0., erupt=0., plume=0., flow=0., cham=0., drain=0., sink=0.,
            caldera=0., collapse=1., sakura=0., wall=0.)
SL = 380.0                                                       # 海面の画面の y
XC, XS, XT = 520.0, 1110.0, 1420.0                               # カルデラの真ん中・桜島の頂・瀬戸海峡


def surf(x, collapse):
    """地面と海の底の画面の y。"""
    y = np.full_like(x, SL + 50)
    y = np.where(x < 150, SL - 50, y)
    y = np.where((x >= 150) & (x < 210), SL - 50 + (x - 150) / 60 * 100, y)
    bowl = np.clip(np.cos((x - XC) / 330 * math.pi / 2), 0, 1) ** .7 * ((x > 190) & (x < 850))
    y = y + bowl * (20 + 90 * collapse)
    cone = np.clip(1 - np.abs(x - XS) / 250, 0, 1) ** 1.25
    y = np.where((x > 860) & (x < 1360), np.minimum(y, SL + 40 - cone * 290), y)
    y = np.where((x >= 1360) & (x < 1490), SL + 60, y)
    y = np.where(x >= 1490, SL - 40 - np.clip((x - 1490) / 430, 0, 1) * 80, y)
    return y


@lru_cache(maxsize=1)
def tex():
    return tfig.tex((96, 84, 78), 5, 90, .18), tfig.tex((52, 50, 54), 3, 60, .2), tfig.tex((60, 58, 62), 7, 40, .3)


def draw_sec(img, t, c):
    s = state(c, SEC0)
    T = c.seg["start"] + t
    rock, lavat, dark = tex()
    x = np.arange(W, dtype=np.float32)
    bell = np.exp(-((x - XC) / 520) ** 2)
    dy = (24 * s["sink"] - 16 * max(0.0, -s["drain"])) * bell     # 沈む(+)・ふくらむ(-)
    g = surf(x, s["collapse"]) + dy
    yy = np.arange(H, dtype=np.float32)[:, None]
    out = tfig.sky().copy()
    sea = (yy > SL) & (yy < g[None, :])
    out[sea] = out[sea] * .15 + np.array([36, 96, 150], np.float32) * .85
    land = yy >= g[None, :]
    out = np.where(land[..., None], rock * (1 - .25 * np.clip((yy - SL) / 500, 0, 1))[..., None], out)
    top = SL + 60 - (SL + 60 - (SL - 6)) * s["lava"]                 # 海峡の溶岩の上の面
    lv = (x[None, :] >= 1360) & (x[None, :] < 1490) & (yy >= top) & (yy < SL + 60)
    out = np.where(lv[..., None], lavat, out)
    img.paste(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    wet = np.where(g > SL + 2)[0]                                       # 海面の線は水の上だけ
    for seg in np.split(wet, np.where(np.diff(wet) > 1)[0] + 1):
        if len(seg) > 1:
            d.line([(float(seg[0]), SL), (float(seg[-1]), SL)], fill=A(WHITE, .3), width=2)
    if s["lava"] > .01:                                              # 東の山腹を下る溶岩の帯
        pts = [(xx, float(g[int(xx)]) - 4) for xx in np.linspace(1190, 1360, 18)]
        d.line(pts, fill=A((70, 40, 36), cl(s["lava"] * 2)), width=16)
        d.line(pts, fill=A((255, 110, 40), cl(s["lava"] * 2) * (.5 + .3 * math.sin(T * 3))), width=5)
    cy = 760 + 6 * s["sink"]
    f = 1 - .5 * s["drain"]                                          # たまり場の大きさ
    if s["cham"] > .01:
        a = s["cham"]
        rx, ry = 250 * f, 70 * f
        d.ellipse([XC - rx, cy - ry, XC + rx, cy + ry], fill=A((230, 90, 40), a * (.55 + .3 * min(1, f))), outline=A((255, 170, 90), a), width=4)
        d.ellipse([XS - 60, 560, XS + 60, 600], fill=A((230, 90, 40), a * .8), outline=A((255, 170, 90), a), width=3)
        tx(d, (XC, cy), "主なマグマのたまり場", 32, WHITE, a)
    if s["flow"] > .01:                                              # たまり場から桜島の下へ
        P = [(XC + 200 * f, cy - 30), (820, 700), (980, 640), (XS - 40, 590)]
        d.line(P, fill=A((255, 140, 60), s["flow"] * .8), width=10)
        for i in range(6):
            k = (T * .35 + i / 6) % 1
            j = min(int(k * 3), 2)
            u = k * 3 - j
            px, py = P[j][0] + (P[j + 1][0] - P[j][0]) * u, P[j][1] + (P[j + 1][1] - P[j][1]) * u
            d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=A((255, 220, 120), s["flow"]))
    vents = [(1015, float(g[1015])), (1210, float(g[1210]))]
    if s["erupt"] > .01:
        for i, (vx, vy) in enumerate(vents):
            a = cl(s["erupt"] * 2 - i)
            r = 22 + 6 * math.sin(T * 9 + i)
            d.ellipse([vx - r, vy - r, vx + r, vy + r], fill=A((255, 120, 30), a * .9))
            d.line([(vx, vy), (XS - 60 + 120 * i, 600)], fill=A((255, 120, 30), a * .6), width=6)
    if s["plume"] > .01:
        for i in range(14):
            k = (T * .25 + i / 14) % 1
            px = 1110 + 60 * math.sin(i * 2.1 + T * .4) + k * 160
            py = 130 - k * 140
            r = 40 + 70 * k
            d.ellipse([px - r, py - r, px + r, py + r], fill=A((90, 86, 84), s["plume"] * .55 * (1 - k * .6)))
    if s["well"] > .01:
        xw = 960
        tp = float(g[xw])
        lvl = tp + 70 + 50 * cl((T - c.seg["start"]) / 4)
        d.rectangle([xw - 9, tp - 24, xw + 9, tp + 150], fill=A((60, 60, 70), s["well"]))
        d.rectangle([xw - 6, lvl, xw + 6, tp + 148], fill=A((110, 200, 255), s["well"]))
        tx(d, (xw - 90, tp - 50), "井戸", 32, WHITE, s["well"])
    if s["hot"] > .01:
        for i in range(5):
            k = (T * .6 + i / 5) % 1
            px = 1345 + 14 * math.sin(T * 3 + i)
            d.ellipse([px - 14, SL - 10 - k * 90 - 14, px + 14, SL - 10 - k * 90 + 14], fill=A((240, 240, 240), s["hot"] * (1 - k) * .7))
        tx(d, (1300, SL - 140), "お湯", 32, WHITE, s["hot"])
    if s["sink"] > .01 or s["drain"] < -.01:
        up = s["drain"] < -.01
        a = s["sink"] if not up else -s["drain"]
        for xa in (330, 520, 710):
            y0 = float(g[int(xa)]) - 60
            arrow(d, (xa, y0 - 50), (xa, y0), (255, 230, 120), 7, a) if not up else arrow(d, (xa, y0), (xa, y0 - 50), (255, 230, 120), 7, a)
    if s["wall"] > .01:
        for xw in (200, 850):
            d.line([(xw, float(g[xw])), (xw, float(g[xw]) + 160)], fill=A(YEL, s["wall"]), width=6)
        tx(d, (200, SL - 120), "カルデラの壁", 30, YEL, s["wall"])
    if s["caldera"] > .01:
        tx(d, (XC, SL - 60), "姶良カルデラ（湾の奥）", 34, WHITE, s["caldera"])
        yb = float(g[int(XC)]) + 30
        d.line([(200, yb + 40), (850, yb + 40)], fill=A(WHITE, s["caldera"] * .7), width=3)
        tx(d, (XC, yb + 70), "差しわたし 約20km", 28, WHITE, s["caldera"] * .9)
    if s["sakura"] > .01:
        tx(d, (XS, float(g[int(XS)]) - 40), "桜島", 36, WHITE, s["sakura"])
    if s["seto"] > .01:
        tx(d, (XT, SL - 40), "瀬戸海峡", 32, WHITE, s["seto"])
        tx(d, (1720, SL - 170), "大隅半島", 32, WHITE, s["seto"] * (1 - s["caldera"]))
    tfig.end(img, c, SEC_CRED, sway=.6)
