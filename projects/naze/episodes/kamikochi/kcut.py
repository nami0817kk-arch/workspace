"""cut: 大正池のそばで谷を輪切りにした立体(高さと幅は同じ縮尺)。掘った穴・川原の石・東京タワー。"""
from __future__ import annotations

import math

import cv2
import numpy as np
from PIL import Image, ImageDraw

import kworld as w
from base import A, WHITE, YEL, arrow, cl, end, lerp, paste, rgb, tag, tx
from kcom import OLD
from naze.config import H, W
from naze.kit import state


def tower(d, x, y, h, a=1.0):
    """赤と白の塔(333m)。(x, y) が足もと。"""
    if h < 8 or a < .02:
        return

    def hw(u):
        return h * (.14 * (1 - u) ** 2.2 + .012)
    for i in range(14):
        p, q = i / 14 * .94, (i + 1) / 14 * .94
        col = (238, 84, 48) if i % 2 == 0 or i < 3 else (246, 244, 240)
        g = [(x - hw(p), y - h * p), (x + hw(p), y - h * p), (x + hw(q), y - h * q), (x - hw(q), y - h * q)]
        for e in ((0, 3), (1, 2), (0, 2), (1, 3), (3, 2)):
            d.line([g[e[0]], g[e[1]]], fill=A(col, a), width=max(3, int(h * .012)))
    for u in (.36, .68):
        d.rectangle([x - hw(u) * 1.5, y - h * u - h * .022, x + hw(u) * 1.5, y - h * u + h * .012], fill=A((248, 248, 246), a))
    d.line([(x, y - h * .92), (x, y - h)], fill=A((238, 84, 48), a), width=max(3, int(h * .014)))


CUT0 = dict(z=1.45, up=.10, fl=0., fill=1., drill=0., marks=1., stone=0., tower=0., snow=0., v=0., q=0., bone=0., roll=0., flat=0.)
CS = 2.62                                                        # 切る所(河童橋からの km。大正池のそば)


@rgb
def draw_cut(img, t, c):
    s = state(c, CUT0)
    p = w.on_old(CS, .5)
    v = w.on_old(CS - .6, .5) - p                                # 奥が河童橋と穂高
    v = v / np.linalg.norm(v)
    r = np.array([v[1], -v[0]])
    sw = math.radians(3 * math.sin((c.t + c.seg["start"]) * .25))
    u = v * math.cos(sw) + r * math.sin(sw)
    L = s["z"] - .012 * min(c.t, 12)
    zc = 1.498 - .115
    cam = w.Cam((*(p - u * L), zc + s["up"]), (*p, zc), W, H, 60)
    a = w.render(cam, q=.75, far=90., fog=50., cut=(p, v), past=(s["fl"], 0., 0.), fill=s["fill"], snow=s["snow"], now=0.)
    img.paste(Image.fromarray(a), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def P(x, z):
        q = cam.px(*(p + r * x), z)
        return q[0], q[1]
    g0 = w.ground(*p, .004)
    top = P(0, g0)
    if s["flat"] > .01:
        e0, e1 = P(-.36, g0 + .012), P(.36, g0 + .012)
        for e in (e0, e1):
            arrow(d, lerp(e0, e1, .5), lerp(lerp(e0, e1, .5), e, s["flat"]), YEL, 9, s["flat"], 30)
        tag(d, (top[0], top[1] - 74), "平ら", 60, YEL, s["flat"])
    if s["v"] > .01:
        g = [P(x, 1.2 + max(abs(x) - .07, 0) * .58) for x in np.linspace(-.62, .62, 60)]
        d.line(g, fill=A(OLD, s["v"] * (.7 + .3 * math.sin(c.t * 4))), width=9, joint="curve")
    if s["bone"] > .01:                                          # うもれた谷を流れていた昔の川
        q = P(0, 1.2)
        ww = P(.07, 1.2)[0] - P(-.07, 1.2)[0]
        for i in range(3):
            d.ellipse([q[0] - ww * (.55 + .1 * i), q[1] - 16 - 5 * i, q[0] + ww * (.55 + .1 * i), q[1] + 14 + 5 * i], fill=A(OLD, .42 * s["bone"]))
        tag(d, (q[0] - 290, q[1] - 10), "昔の川", 54, OLD, s["bone"])
    if s["tower"] > .01:
        b, a0 = P(-.20, 1.205), P(-.20, 1.205 + .333)
        tower(d, b[0], b[1], (b[1] - a0[1]) * cl(s["tower"]))
        tx(d, (b[0] - 70, b[1] - (b[1] - a0[1]) * .55), "333m", 50, WHITE, cl(s["tower"] * 2 - 1), anchor="rm")
    if s["drill"] > 0:
        drill(d, s, c.t, P, top, g0)
    if s["stone"] > .01:
        stones(img, d, s, c.t, P)
    if s["q"] > .01:
        tx(d, P(0, 1.36), "？", 230, YEL, s["q"] * (.8 + .2 * math.sin(c.t * 4)))
    end(img, c, "出典：国土地理院の標高・空中写真と、信州大学の掘削の資料をもとに作成。地層の形は想像図")


def drill(d, s, t, P, top, g0):
    b = P(0, g0 - .3 * cl(s["drill"]))
    wd = 13
    d.line([top, b], fill=A((20, 18, 16)), width=wd + 8)
    d.line([top, b], fill=A((228, 232, 238)), width=wd)
    for i in range(int((b[1] - top[1]) / 26)):
        y = top[1] + (i * 26 + t * 40 * (s["drill"] < .999)) % max(b[1] - top[1], 1)
        d.line([(top[0] - wd / 2, y), (top[0] + wd / 2, y + 7)], fill=A((120, 128, 140)), width=3)
    d.polygon([(b[0] - 15, b[1]), (b[0] + 15, b[1]), (b[0], b[1] + 26)], fill=A((250, 206, 60)), outline=A((60, 40, 0)))
    for k in (-1, 1):                                            # やぐら
        d.line([(top[0] + k * 34, top[1]), (top[0], top[1] - 108)], fill=A((240, 90, 40)), width=8)
    for i in (.3, .6):
        d.line([(top[0] - 34 * (1 - i), top[1] - 108 * i), (top[0] + 34 * (1 - i), top[1] - 108 * i)], fill=A((240, 90, 40)), width=5)
    for m in (100, 200, 290):
        k = cl((.3 * cl(s["drill"]) * 1000 - m + 12) / 12) * s["marks"]
        if k > .01:
            x, y = P(0, g0 - m / 1000)
            d.line([(x - 64, y), (x + 64, y)], fill=A(WHITE, k), width=4)
            tx(d, (x - 84, y), f"{m}m", 46, WHITE if m < 290 else YEL, k, anchor="rm")


_ST = {}


def stone(r, seed, red=0.):
    """丸い川原の石 1 つ。red は穂高の石(色は見本)。"""
    key = (int(r), seed, red > .5)
    if key in _ST:
        return _ST[key]
    n = int(r * 2.3)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    x, y = (xx - n / 2) / r, (yy - n / 2) / r * 1.22
    an = np.arctan2(y, x)
    rg = np.random.default_rng(seed)

    def nz(sx, sy=0):
        a = cv2.GaussianBlur(rg.standard_normal((n, n)).astype(np.float32), (0, 0), sigmaX=max(sx, .7), sigmaY=max(sy or sx, .7))
        return a / a.std()
    q = np.hypot(x, y) / (.92 + .06 * np.sin(an * 2 + rg.uniform(0, 6)) + .035 * np.sin(an * 3 + rg.uniform(0, 6)))
    li = np.clip(1.06 - x * .26 - y * .46 - q ** 3 * .32, .28, 1.4) * (1 + nz(r / 60) * .07 + nz(r / 7) * .06)
    base = (196, 120, 100) if red else [(150, 152, 150), (126, 134, 140), (168, 160, 146), (138, 128, 118)][seed % 4]
    o = np.zeros((n, n, 4), np.uint8)
    o[..., :3] = np.clip(np.array(base, np.float32) * li[..., None], 0, 255)
    if red:                                                      # 白い粒と、つぶれた黒い筋
        o[nz(r / 45) > 1.9] = (238, 222, 206, 255)
        o[nz(r / 9, r / 60) > 2.0] = (96, 60, 54, 255)
    o[..., 3] = np.clip((1 - q) * r * .8, 0, 1) * 255
    _ST[key] = Image.fromarray(o, "RGBA")
    return _ST[key]


def stones(img, d, s, t, P):
    """虫めがねの中の川原の石。"""
    cx, cy, R = 1430, 500, int(300 * cl(s["stone"]))
    if R < 30:
        return
    b = P(0, 1.208)
    d.line([b, (cx - R * .8, cy + R * .5)], fill=A(WHITE, .9), width=5)
    m = Image.new("RGB", (R * 2, R * 2), (92, 82, 70))
    md = ImageDraw.Draw(m, "RGBA")
    rg = np.random.default_rng(6)
    for i in range(150):
        x, y, rr = rg.uniform(0, 2 * R), rg.uniform(0, 2 * R), rg.uniform(5, 20)
        md.ellipse([x - rr, y - rr * .8, x + rr, y + rr * .8], fill=(int(120 + rg.uniform(-26, 40)),) * 3 + (255,))
    for i, (x, y, r) in enumerate(((-.62, .42, .26), (.66, .50, .24), (-.60, -.42, .25), (.62, -.44, .27), (.02, .74, .22), (0, 0, .47))):
        st = stone(max(int(R * r), 12), i + 1)
        if s["roll"] > .01:
            st = st.rotate(-t * 60 * (1 if i % 2 else .7), resample=Image.BILINEAR)
        paste(m, st, R + x * R - st.width / 2, R + y * R - st.height / 2)
    if s["roll"] > .01:
        for i in range(26):
            y, x = (i * 83) % (2 * R), (i * 211 + t * 620) % (3 * R) - R * .5
            md.line([(x, y), (x + 90, y + 6)], fill=(170, 216, 250, int(150 * s["roll"])), width=5)
    mk = Image.new("L", (R * 4, R * 4), 0)
    ImageDraw.Draw(mk).ellipse([6, 6, R * 4 - 6, R * 4 - 6], fill=255)
    img.paste(m, (cx - R, cy - R), mk.resize((R * 2, R * 2), Image.LANCZOS))
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=A(WHITE), width=9)
    if s["stone"] > 1.01:                                        # さしわたし 50cm
        q = cl(s["stone"] - 1)
        x = R * .46
        d.line([(cx - x * q, cy), (cx + x * q, cy)], fill=A(YEL), width=9)
        for e in (-1, 1):
            d.line([(cx + e * x * q, cy - 24), (cx + e * x * q, cy + 24)], fill=A(YEL), width=9)
        tx(d, (cx, cy - 54), "約50cm", 62, YEL, q, reg="label")
