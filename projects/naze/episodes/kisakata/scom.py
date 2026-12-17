"""象潟の回の絵で共通に使う物: 場所・出典・松・舟・地名。"""
from __future__ import annotations

import json
import math
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import sworld as w
from base import A, BLUE, GRN, ORG, RED, WHITE, YEL, arrow, cl, end, lerp, paste, rgb, tag, tx  # noqa: F401
from naze import stage as sg
from naze.config import H, W

D = Path(__file__).parent
GSI = "出典：国土地理院（標高・空中写真）をもとに作成"
PAST = "出典：国土地理院の標高をもとに作成。昔の海と緑は想像図"
P = dict(tera=(-.483, -.211), chokai=(12.20, -13.15), eki=(-.526, -.89), shio=(-.75, -.62), dome=(0., 0.))
NAME = dict(tera="蚶満寺", chokai="鳥海山", shio="塩越村", eki="象潟駅")


def clear(c, q):
    """大きな字と重なる地名は出さない。"""
    for f in c.active("big"):
        x, y = f.get("xy", (960, 220))
        z = f.get("size", 100)
        if abs(q[1] - y) < z * .5 + 60 and abs(q[0] - x) < z * .5 * len(f["text"]) + 70:
            return False
    return True


@lru_cache(maxsize=None)
def pine0(v):
    """松 1 本(400px)。"""
    rng = np.random.default_rng(v + 11)
    im = Image.new("RGBA", (400, 400), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    lean = rng.uniform(-40, 40)
    tr = [(200 + lean * (u ** 1.5), 396 - 330 * u) for u in np.linspace(0, 1, 9)]
    for i in range(8):
        d.line([tr[i], tr[i + 1]], fill=(86, 62, 46, 255), width=int(20 - i * 1.8))
    for i in range(7):                                           # 枝ごとの葉のかたまり(平たい)
        u = .42 + i * .095
        x, y = 200 + lean * u ** 1.5, 396 - 330 * u
        s = (-1) ** i
        r = 118 * (1.25 - u) + 26
        cx, cy = x + s * r * .55, y - 8
        d.line([(x, y + 14), (cx, cy + 6)], fill=(86, 62, 46, 255), width=8)
        for j in range(34):
            a, q = rng.uniform(0, 6.283), rng.uniform(0, 1) ** .5
            px, py = cx + r * q * math.cos(a), cy + r * .30 * q * math.sin(a)
            g = rng.uniform(.75, 1.2) * (1.15 - .5 * (py - cy + r * .3) / (r * .6))
            z = rng.uniform(13, 25)
            d.ellipse([px - z, py - z * .62, px + z, py + z * .62], fill=(int(52 * g), int(88 * g), int(48 * g), 255))
    return im


@lru_cache(maxsize=256)
def pine(v, h):
    return pine0(v).resize((h, h), Image.LANCZOS)


def pines(img, cam, dusk=0.0, far=1.3, dark=0.0, dim=0.0):
    """島の上の松(場所は見本)。"""
    L = w.pines()
    v = np.c_[L[:, :2], (L[:, 2]) * cam.ex] - cam.p
    z = v @ cam.f
    s = cam.W / 2 / cam.tf
    X, Y = cam.W / 2 + v @ cam.r / np.maximum(z, 1e-4) * s, cam.H / 2 - v @ cam.u / np.maximum(z, 1e-4) * s
    h = L[:, 3] * cam.ex / np.maximum(z, 1e-4) * s
    for i in np.argsort(-z):
        if not (.012 < z[i] < far and h[i] > 5 and -200 < X[i] < W + 200 and -50 < Y[i] < H + 500) or h[i] > 1000:
            continue
        if 0 <= X[i] < W and 0 <= Y[i] < H and not cam.seen(L[i, 0], L[i, 1], L[i, 2] + .003, .04):
            continue
        q = int(h[i] // 4 * 4 if h[i] < 120 else h[i] // 12 * 12)
        paste(img, pine(i % 5, max(q, 4)), X[i] - q / 2, Y[i] - q * .97)


def boat(img, cam, x, y, lev, t, az=0., who=True):
    """小さな舟と、乗る人。"""
    q = cam.px(x, y, lev)
    if not q:
        return
    u = .0062 / q[2] * W / 2 / cam.tf
    if u < 6 or not (-300 < q[0] < W + 300):
        return
    d = ImageDraw.Draw(img, "RGBA")
    X, Y = q[0], q[1] + u * .03 * math.sin(t * 1.8)
    d.ellipse([X - u * 1.0, Y - u * .02, X + u * 1.0, Y + u * .22], fill=A((20, 46, 66), .4))
    d.polygon([(X - u * .98, Y - u * .20), (X + u * 1.02, Y - u * .24), (X + u * .7, Y + u * .10), (X - u * .72, Y + u * .10)], fill=(112, 78, 50))
    d.line([(X - u * .98, Y - u * .20), (X + u * 1.02, Y - u * .24)], fill=(176, 132, 88), width=max(2, int(u * .05)))
    if who:
        for k, col, hat in ((-.18, (74, 78, 92), 1), (.22, (96, 84, 72), 1), (.78, (60, 70, 84), 0)):
            h = u * (.46 if hat else .86)
            bx, by = X + k * u, Y - u * .16
            d.polygon([(bx - u * .13, by), (bx + u * .13, by), (bx + u * .07, by - h * .72), (bx - u * .07, by - h * .72)], fill=col)
            d.ellipse([bx - u * .07, by - h * .95, bx + u * .07, by - h * .68], fill=(214, 178, 148))
            if hat:
                d.polygon([(bx - u * .17, by - h * .82), (bx + u * .17, by - h * .82), (bx, by - h * 1.14)], fill=(206, 180, 122))
        d.line([(X + u * .84, Y - u * .62), (X + u * 1.16, Y + u * .16)], fill=(150, 116, 74), width=max(2, int(u * .035)))


def temple(img, cam, h0=None):
    """寺の屋根(見本の形)。"""
    x, y = P["tera"]
    q = cam.px(x, y, w.ground(x, y, .01) if h0 is None else h0)
    if not q or not cam.seen(x, y, w.ground(x, y, .01) + .008, .06):
        return
    u = .012 / q[2] * W / 2 / cam.tf * cam.ex
    if u < 8:
        return
    d = ImageDraw.Draw(img, "RGBA")
    X, Y = q[0], q[1]
    d.rectangle([X - u * .8, Y - u * .42, X + u * .8, Y], fill=(196, 178, 148))
    for i in range(-3, 4):
        d.rectangle([X + i * u * .25 - u * .03, Y - u * .42, X + i * u * .25 + u * .03, Y], fill=(92, 66, 48))
    d.polygon([(X - u * 1.12, Y - u * .38), (X + u * 1.12, Y - u * .38), (X + u * .62, Y - u * .92), (X + u * .5, Y - u * 1.02), (X - u * .5, Y - u * 1.02), (X - u * .62, Y - u * .92)], fill=(74, 80, 90))
    d.line([(X - u * 1.12, Y - u * .38), (X + u * 1.12, Y - u * .38)], fill=(44, 48, 56), width=max(2, int(u * .05)))


def isles():
    return json.load(open(D / "data" / "isles.json"))


def tone(img, k):
    """夜の色。"""
    if k < .01:
        return
    a = np.asarray(img).astype(np.float32)
    n = a.mean(2, keepdims=True) * np.array([.20, .27, .46], np.float32) + a * .10
    img.paste(Image.fromarray((a * (1 - k) + n * k).clip(0, 255).astype(np.uint8)), (0, 0))


_ = (cv2, sg)
