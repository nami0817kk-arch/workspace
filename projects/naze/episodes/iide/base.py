"""飯豊山の回の絵で共通に使う小さな道具。"""
from __future__ import annotations

from functools import wraps

import numpy as np
from PIL import Image, ImageDraw

from naze import stage as sg
from naze.config import H, W
from naze.kit import common_fx

YEL, WHITE, RED = sg.YEL, sg.WHITE, (255, 92, 60)
BLUE, GRN, ORG = (130, 186, 246), (158, 222, 136), (255, 160, 118)
GSI = "出典：国土地理院（標高・空中写真・県境）をもとに作成"


def rgb(f):
    """RGB の上で描く(RGBA に半透明で描くと穴が開く)。"""
    @wraps(f)
    def g(img, t, c):
        a = Image.new("RGB", (W, H))
        f(a, t, c)
        img.paste(a, (0, 0))
    return g


def A(col, a=1.0):
    return tuple(int(v) for v in col[:3]) + (int(255 * min(max(a, 0), 1)),)


def cl(v, a=0.0, b=1.0):
    return min(max(v, a), b)


def lerp(p, q, u):
    return tuple(a + (b - a) * u for a, b in zip(p, q))


def tx(d, xy, s, size=40, col=WHITE, a=1.0, anchor="mm", font="YuGothB.ttc", reg=None):
    if a > 0.01:
        sg.stext(d, xy, s, sg.F(font, int(size)), A(col, a), anchor=anchor, reg=reg)


def tag(d, xy, s, size=40, col=WHITE, a=1.0, bg=(14, 18, 24)):
    """下地つきの札。"""
    if a < .02:
        return
    f = sg.F("YuGothB.ttc", int(size))
    l, t, r, b = d.textbbox(xy, s, font=f, anchor="mm")
    d.rounded_rectangle([l - 18, t - 12, r + 18, b + 12], 10, fill=A(bg, a * .74), outline=A(col, a * .9), width=3)
    d.text(xy, s, font=f, fill=A(col, a), anchor="mm")
    if a > .5:
        sg.ov.BOXES.append(("label", (l - 18, t - 12, r + 18, b + 12), s, 1.0))


def arrow(d, p, q, col, w=10, a=1.0, size=34):
    if a > .01:
        d.line([p, q], fill=A(col, a), width=w)
        sg.arrow_head(d, p, q, A(col, a), size)


def paste(img, im, x, y, a=1.0):
    """im を左上 (x, y) に。a で薄く。"""
    m = im.getchannel("A")
    img.paste(im, (int(x), int(y)), m if a > .98 else m.point(lambda v: int(v * max(a, 0))))


def end(img, c, credit=GSI):
    a = np.asarray(img.crop((0, 0, W, 100))).astype(np.float32) * np.linspace(.5, 1, 100, dtype=np.float32)[:, None, None]
    img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))       # 右上の出典の字が読めるように
    c.seg["_credit"] = credit
    for f in c.seg["fx"]:                                        # 大きな字は、その行が終わったら消す
        if f["k"] == "big" and "end" not in f:
            f["end"] = next((l["end"] for l in c.seg["lines"] if l["end"] > f["_at"]), f["_at"] + 4) - f["_at"] + .2
    common_fx(ImageDraw.Draw(img, "RGBA"), c)
