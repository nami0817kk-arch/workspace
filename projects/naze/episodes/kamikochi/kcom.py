"""上高地の回の絵で共通に使う物: 地名の場所・出典・流れる線。"""
from __future__ import annotations

import math

import numpy as np

import kworld as w
from base import A, WHITE, cl, lerp
from kbuild import PT, km
from naze import stage as sg
from naze.config import H, W

GSI = "出典：国土地理院（標高・空中写真・県境）をもとに作成"
PAST = "出典：国土地理院の標高・空中写真をもとに作成。昔の地形と川の道は想像図"
NOW, OLD = (120, 205, 255), (255, 178, 50)                       # 今の川は水色、昔の川はだいだい色
P = {k: np.array([float(v) for v in km(*p)]) for k, p in PT.items()}
NAME = dict(kappa="河童橋", taisho="大正池", naka="中ノ湯", abo="安房峠", hirayu="平湯", yake="焼岳", shira="白谷山", akan="アカンダナ山", aboyama="安房山", kasumi="霞沢岳", hotaka="穂高", matsumoto="松本", takayama="高山", kama="釜トンネル")


def clear(c, q):
    """大きな字と重なる地名は出さない。"""
    for f in c.active("big"):
        x, y = f.get("xy", (960, 220))
        z = f.get("size", 100)
        if abs(q[1] - y) < z * .5 + 60 and abs(q[0] - x) < z * .5 * len(f["text"]) + 70:
            return False
    return True


def past(s):
    return (s["fl"], s["go"], s["ri"])


def flow(d, pts, col, t, wd=9, a=1.0):
    """流れる線。"""
    if len(pts) < 2 or a < .02:
        return
    d.line(pts, fill=A((14, 30, 60), .6 * a), width=wd + 7, joint="curve")
    d.line(pts, fill=A(col, a), width=wd, joint="curve")
    L = np.r_[0, np.cumsum([math.dist(p, q) for p, q in zip(pts, pts[1:])])]
    for q in np.arange((t * 90) % 60, L[-1], 60):
        i = max(int(np.searchsorted(L, q)) - 1, 0)
        g = max(L[i + 1] - L[i], 1e-6)
        d.line([lerp(pts[i], pts[i + 1], (q - L[i]) / g), lerp(pts[i], pts[i + 1], min((q - L[i] + 16) / g, 1))], fill=A(WHITE, .9 * a), width=max(3, wd // 3))


def part(pts, k):
    """線の初めから k(0〜1)まで。"""
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(np.array(pts), axis=0).T))]
    q = L[-1] * cl(k)
    n = int(np.searchsorted(L, q))
    if n < 1:
        return []
    g = max(L[n] - L[n - 1], 1e-6)
    return [tuple(p) for p in pts[:n]] + [lerp(pts[n - 1], pts[n], (q - L[n - 1]) / g)]


def smoke(img, x, y, size, t, a=1.0, lean=.5, dark=.0):
    """噴煙。(x, y) が火口。"""
    from PIL import Image
    if a < .02:
        return
    n = 46
    rng = np.random.default_rng(8)
    r0 = rng.uniform(0, 1, (n, 3))
    out = np.asarray(img).astype(np.float32)
    for i in sorted(range(n), key=lambda i: -((r0[i, 0] + t * .10) % 1)):
        u = (r0[i, 0] + t * .10) % 1
        r = size * (.10 + .42 * u ** .8) * (.7 + .6 * r0[i, 1])
        cx = x + size * (lean * u ** 1.4 * 1.4 + (r0[i, 2] - .5) * .5 * u) + 8 * math.sin(t + i)
        cy = y - size * 1.9 * u ** .75
        x0, x1, y0, y1 = int(max(cx - r, 0)), int(min(cx + r, W)), int(max(cy - r, 0)), int(min(cy + r, H))
        if x1 - x0 < 2 or y1 - y0 < 2:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        q = np.clip(1 - ((xx - cx) ** 2 + (yy - cy) ** 2) / r ** 2, 0, 1)
        li = np.clip(.78 - ((xx - cx) * .5 + (yy - cy) * .6) / r * .35, .35, 1.1) * (1 - .55 * dark)
        al = (np.minimum(q * 1.7, 1) ** 1.3 * .55 * a * min(1, (1 - u) * 3) * min(u * 12, 1))[..., None]
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1 - al) + (np.array([214, 208, 204], np.float32) * li[..., None]) * al
    img.paste(Image.fromarray(out.clip(0, 255).astype(np.uint8)), (0, 0))


__all__ = [n for n in dir() if n[0] != "_" and n != "annotations"]
sg = sg
