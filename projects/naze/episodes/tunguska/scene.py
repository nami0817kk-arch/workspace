"""ツングースカの回だけの絵。forest(斜め上から見た森と爆風)・field(倒れた向きの地図)・cutaway(空と地面の断面)と、沼の穴・湖・空・実験などの図(scene2.py)。
森の 1 本は、何百本ぶんの印(大きさは誇張)。倒れた範囲の形は、公表された地図(Longo ほか 2005)を簡略にした形で、面積を 2,150km2 にそろえてある。"""
from __future__ import annotations

import math
from functools import lru_cache, wraps
from pathlib import Path

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from naze import kit
from naze import stage as sg
from naze import worldmap as wm
from naze.config import H, W
from naze.kit import common_fx, state

D = Path(__file__).parent
E0 = (101.91, 60.90)
RED, ORG, TEAL, GREEN, ICE = (255, 92, 72), (255, 170, 70), (110, 206, 236), (120, 190, 100), (190, 226, 250)
AX = math.radians(-20)                 # 飛んできた側の向き(東から左回りの角。東南東)
_LAST = {}


def still(name, k, f):
    """同じ状態の絵は描き直さない。"""
    if _LAST.get(name, (None,))[0] != k:
        _LAST[name] = (k, f())
    return _LAST[name][1]


def rgb_draw(f):
    """RGB の上で描く(RGBA に半透明で描くと穴が開く)。"""
    @wraps(f)
    def g(img, t, c):
        a = Image.new("RGB", img.size)
        f(a, t, c)
        img.paste(a, (0, 0))
    return g


def A(col, a=1.0):
    return tuple(int(v) for v in col) + (int(255 * min(max(a, 0), 1)),)


def tx(d, xy, s, size=40, col=sg.WHITE, a=1.0, anchor="mm"):
    if a > 0.01:
        sg.stext(d, xy, s, sg.F("YuGothB.ttc", size), A(col, a), anchor=anchor)


def arrow(d, p, q, col, w=10, a=1.0, size=34):
    if a > 0.01:
        d.line([p, q], fill=A(col, a), width=w)
        sg.arrow_head(d, p, q, A(col, a), size)


def lerp(p, q, u):
    return p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u


def glow(img, x, y, r, col, a):
    """丸いにじんだ光を足す。"""
    x0, y0, x1, y1 = max(0, int(x - r)), max(0, int(y - r)), min(W, int(x + r)), min(H, int(y + r))
    if a < 0.01 or r < 2 or x1 <= x0 or y1 <= y0:
        return
    b = np.asarray(img.crop((x0, y0, x1, y1))).astype(np.float32)
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    k = np.minimum(np.clip(1 - np.sqrt((xx - x) ** 2 + (yy - y) ** 2) / r, 0, 1) ** 1.7 * a, 1)
    b += (np.array(col, np.float32) - b * .35) * k[..., None]
    img.paste(Image.fromarray(np.clip(b, 0, 255).astype(np.uint8)), (x0, y0))


@lru_cache(maxsize=None)
def noise(h, w, sx, sy, seed):
    a = kit._vnoise(h, w, sx, sy, seed)
    return a / max(float(np.abs(a).max()), 1e-6)


def end(img, c, credit="概念図", view=None):
    c.view = view
    c.seg["_credit"] = credit
    common_fx(ImageDraw.Draw(img, "RGBA"), c)


# ---- 倒れた範囲 ----
def _shape(th):
    ph = th - AX
    return .70 + .46 * np.abs(np.sin(ph)) ** 1.3 + .05 * np.cos(ph)


_th = np.linspace(0, 2 * math.pi, 721)
_K = math.sqrt(2150 / float(np.sum(.5 * _shape(_th[:-1]) ** 2) * (_th[1] - _th[0])))


def edge(th):
    """中心から角度 th の向きの、倒れた範囲の端(km)。"""
    return _K * _shape(th)


# ---- 斜め上から見た森 ----
@lru_cache(maxsize=1)
def _trees():
    r = np.random.default_rng(8)

    def grid(R, s):
        n = int(R / s)
        return (np.stack(np.meshgrid(np.arange(-n, n + 1), np.arange(-n, n + 1)), -1).reshape(-1, 2) + r.uniform(-.42, .42, ((2 * n + 1) ** 2, 2))) * s
    a, b = grid(17, .27), grid(62, .62)
    p = np.concatenate([a[np.hypot(*a.T) < 17], b[np.hypot(*b.T) >= 17]])
    rr, th = np.hypot(*p.T), np.arctan2(p[:, 1], p[:, 0])
    ed, q = edge(th), r.random(len(p))
    stand = (rr < 4.2) & (q < .72)                                           # 真下は枝を失って立つ
    fall = (rr < ed) & ~stand & (q < np.where(rr < ed * .8, .97, .62))
    jit = r.normal(0, .10, len(p)) + np.where(rr < 4.2, r.normal(0, .8, len(p)), 0)
    return np.stack([p[:, 0], p[:, 1], rr, th + jit, np.where(stand, 1, np.where(fall, 2, 0)), r.uniform(.78, 1.2, len(p)), r.random(len(p))], 1).astype(np.float64)


@numba.njit(cache=True, fastmath=True)
def _seg(img, x0, y0, x1, y1, w0, w1, cr, cg, cb):
    """太さの変わる線(端はなめらか)。"""
    h, w = img.shape[:2]
    dx, dy = x1 - x0, y1 - y0
    L2 = dx * dx + dy * dy + 1e-6
    m = max(w0, w1) + 1
    for y in range(max(0, int(min(y0, y1) - m)), min(h, int(max(y0, y1) + m) + 1)):
        for x in range(max(0, int(min(x0, x1) - m)), min(w, int(max(x0, x1) + m) + 1)):
            u = min(max(((x - x0) * dx + (y - y0) * dy) / L2, 0.0), 1.0)
            ex, ey = x - x0 - u * dx, y - y0 - u * dy
            a = (w0 + (w1 - w0) * u) * .5 + .5 - math.sqrt(ex * ex + ey * ey)
            if a > 0:
                a = min(a, 1.0)
                img[y, x, 0] += (cr - img[y, x, 0]) * a
                img[y, x, 1] += (cg - img[y, x, 1]) * a
                img[y, x, 2] += (cb - img[y, x, 2]) * a


@numba.njit(cache=True, fastmath=True)
def _ground(nz, C, Rt, f, R, stick, K, ax, boom):
    """地面と空。Rt は列が 右・上・前。"""
    img = np.empty((H // 2, W // 2, 3), np.float32)
    nh, nw = nz.shape
    for y in range(H // 2):
        for x in range(W // 2):
            a, b = (2 * x + .5 - W / 2) / f, (H * .5 - 2 * y - .5) / f
            dx = Rt[0, 2] + a * Rt[0, 0] + b * Rt[0, 1]
            dy = Rt[1, 2] + a * Rt[1, 0] + b * Rt[1, 1]
            dz = Rt[2, 2] + a * Rt[2, 0] + b * Rt[2, 1]
            if dz > -1e-4:
                el = max(dz / math.sqrt(dx * dx + dy * dy), 0.)
                if stick > .5:
                    img[y, x, 0], img[y, x, 1], img[y, x, 2] = 34., 38., 48.
                else:
                    img[y, x, 0], img[y, x, 1], img[y, x, 2] = max(176 - 330 * el, 40.), max(198 - 260 * el, 70.), max(214 - 170 * el, 100.)
                continue
            q = -C[2] / dz
            X, Y = C[0] + dx * q, C[1] + dy * q
            n = nz[int(Y * 23) % nh, int(X * 23) % nw] * .6 + nz[int(Y * 5 + 300) % nh, int(X * 5 + 500) % nw] * .4
            r = math.sqrt(X * X + Y * Y)
            if stick > .5:
                v = 1 + .10 * nz[int(Y * 60) % nh, int(X * 3) % nw]
                g0, g1, g2 = 92 * v, 70 * v, 50 * v
                if abs(X) > 48 or abs(Y) > 40:
                    g0, g1, g2 = 40., 44., 54.
            else:
                ph = math.atan2(Y, X) - ax
                ed = K * (.70 + .46 * abs(math.sin(ph)) ** 1.3 + .05 * math.cos(ph))
                k = min(max((ed * (1 + .05 * n) - r) / 2.5, 0.), 1.) * min(max((R - r) / 4, 0.), 1.)
                v = 1 + .28 * n
                g0, g1, g2 = (44 + 84 * k) * v, (72 + 44 * k) * v, (40 + 50 * k) * v
                wv = math.exp(-((r - R) / 1.3) ** 2) * boom * max(0., 1 - R / 42)
                g0, g1, g2 = g0 + (255 - g0) * wv * .9, g1 + (236 - g1) * wv * .9, g2 + (196 - g2) * wv * .9
                h = 1 - math.exp(-(q / 60) ** 2)
                g0, g1, g2 = g0 + (176 - g0) * h, g1 + (198 - g1) * h, g2 + (214 - g2) * h
            img[y, x, 0], img[y, x, 1], img[y, x, 2] = g0, g1, g2
    return img


@numba.njit(cache=True, fastmath=True)
def _pj(P, C, f, x, y, z):
    a, b, q = x - C[0], y - C[1], z - C[2]
    w = P[0, 2] * a + P[1, 2] * b + P[2, 2] * q
    if w < .05:
        w = .05
    return W / 2 + f * (P[0, 0] * a + P[1, 0] * b + P[2, 0] * q) / w, H * .5 - f * (P[0, 1] * a + P[1, 1] * b + P[2, 1] * q) / w, w


@numba.njit(cache=True, fastmath=True)
def _plant(img, T, idx, P, f, C, R, stick, ht):
    for i in idx:
        X, Y, r, th, kind, sz, rnd = T[i]
        h = ht * sz
        x0, y0, w = _pj(P, C, f, X, Y, 0.)
        if w < .4 or x0 < -200 or x0 > W + 200 or y0 < -100 or y0 > H + 400:
            continue
        hz = 0. if stick > .5 else 1 - math.exp(-(w / 60) ** 2)
        px = f / w
        u = min(max((R - r) / 2.6, 0.), 1.)
        sh = .85 + .3 * rnd
        a0, a1, a2 = 176 * hz, 198 * hz, 214 * hz
        k = 1 - hz
        wd = max(.027 * px, 1.0)
        if kind == 2 and u > 0:                                            # 倒れる(根もとは動かない)
            an = u * u * 1.50
            x1, y1, _ = _pj(P, C, f, X + math.cos(th) * math.sin(an) * h * 1.25, Y + math.sin(th) * math.sin(an) * h * 1.25, math.cos(an) * h)
            c0, c1, c2 = 112. * sh, 94. * sh, 74. * sh
            if stick > .5:
                c0, c1, c2 = 214., 168., 112.
            elif rnd > .6:
                c0, c1, c2 = 168. * sh, 152. * sh, 128. * sh
            _seg(img, x0 + wd * .6, y0 + wd * .8, x1 + wd * .6, y1 + wd * .8, wd, wd * .6, 34. * k + a0, 34. * k + a1, 28. * k + a2)
            _seg(img, x0, y0, x1, y1, wd, wd * .45, c0 * k + a0, c1 * k + a1, c2 * k + a2)
            continue
        x1, y1, _ = _pj(P, C, f, X, Y, h * (1.05 if kind == 1 else 1.))
        if stick > .5:
            _seg(img, x0, y0, x1, y1, wd, wd, 236., 204., 150.)
            _seg(img, x1, y1, x1, y1 + h * px * .06, wd * 1.5, wd * 1.5, 176., 64., 48.)
            continue
        if kind == 1 and u > .5:
            _seg(img, x0 + 1, y0, x1 + 1, y1, wd * 1.3, wd * .9, 52. * k + a0, 46. * k + a1, 40. * k + a2)
            _seg(img, x0, y0, x1, y1, wd * .8, wd * .5, 206. * sh * k + a0, 190. * sh * k + a1, 166. * sh * k + a2)
            continue
        fo = .17 * px * sz
        _seg(img, x0, y0, x0, y0 + (y1 - y0) * .25, wd, wd, 64. * k + a0, 48. * k + a1, 34. * k + a2)
        for j in range(3):
            a, b, s = (.10, .55, 1.) if j == 0 else ((.36, .78, .74) if j == 1 else (.60, 1.0, .5))
            v = (1 + .16 * j) * sh * k
            xa, ya, xb, yb = x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, x0 + (x1 - x0) * b, y0 + (y1 - y0) * b
            _seg(img, xa, ya, xb, yb, fo * s, .5, 32. * v + a0, 70. * v + a1, 42. * v + a2)
            _seg(img, xa - fo * s * .2, ya, xb, yb, fo * s * .4, .3, 52. * v + a0, 100. * v + a1, 60. * v + a2)


class Cam:
    """見る所(x, y)・距離・見下ろす角・向き。"""

    def __init__(self, s):
        el, az = math.radians(s["el"]), math.radians(s["az"])
        fw = np.array([math.cos(el) * math.sin(az), math.cos(el) * math.cos(az), -math.sin(el)])
        ri = np.array([math.cos(az), -math.sin(az), 0.0])
        self.M = np.stack([ri, np.cross(ri, fw), fw], 1)
        self.f = 1500.0
        self.C = np.array([s["x"], s["y"], 0.0]) - fw * s["dist"]

    def p3(self, x, y, z=0.0):
        a, b, w = (np.array([x, y, z]) - self.C) @ self.M
        w = max(w, .05)
        return W / 2 + self.f * a / w, H * .5 - self.f * b / w


def forest(s, stick=0.0, boom=1.0, keep=1.0):
    cam = Cam(s)
    R = s["R"] * 1.35 if s["R"] > 0 else -9.0
    nz = noise(900, 1600, 14, 14, 3) * .7 + noise(900, 1600, 4, 4, 5) * .3
    img = cv2.resize(_ground(nz, cam.C, cam.M, cam.f, R, stick, _K, AX, boom), (W, H), interpolation=cv2.INTER_LINEAR)
    T = _trees()
    if stick > .5:
        T = T[(np.abs(T[:, 0]) < 46) & (np.abs(T[:, 1]) < 38) & (np.arange(len(T)) % np.where(T[:, 2] < 17, 24, 5) == 0) & (T[:, 6] <= keep)]
    q = (np.column_stack([T[:, :2], np.zeros(len(T))]) - cam.C) @ cam.M[:, 2]
    idx = np.argsort(-q)
    _plant(img, T, idx[q[idx] > .4], cam.M, cam.f, cam.C, R, stick, 2.4 if stick > .5 else .46)
    return np.clip(img, 0, 255).astype(np.uint8), cam


@rgb_draw
def draw_forest(img, t, c):
    """R 爆風の届いた所・x, y, dist, el, az カメラ・tent 天幕・sky 空の上の爆発"""
    s = state(c, dict(R=0.0, x=0.0, y=0.0, dist=26.0, el=28.0, az=0.0, tent=0.0, sky=0.0))
    s["az"] += .5 * min(c.t, 14)                                             # 止めない(ゆっくり回る)
    a, cam = forest(s)
    img.paste(Image.fromarray(sg.grade(a, .28)), (0, 0))
    if s["sky"] > 0:
        x, y = cam.p3(0, 0, 7.5)
        k = max(math.exp(-s["R"] / 16), .5)
        glow(img, x, y, 900, (255, 214, 150), .75 * k)
        glow(img, x, y, 240 + 60 * (1 - k), (255, 252, 232), 1.3 * k + .15)
        d = ImageDraw.Draw(img, "RGBA")
        gx, gy = cam.p3(0, 0, 0)
        for yy in range(int(y + 60), int(gy), 26):
            d.line([(gx, yy), (gx, yy + 13)], fill=(255, 255, 255, 200), width=4)
        d.ellipse([x - 16, y - 16, x + 16, y + 16], outline=(255, 240, 200, 255), width=4)
    if s["tent"] > 0:
        d = ImageDraw.Draw(img, "RGBA")
        for X, Y in ((-.5, -1.4), (.35, -1.1), (1.1, -1.7)):                 # 円すい形の天幕
            x, y = cam.p3(X, Y)
            q = cam.p3(X, Y, .40)
            w = abs(y - q[1]) * .52
            d.ellipse([x - w * 1.2, y - w * .25, x + w * 1.3, y + w * .3], fill=(20, 26, 20, 110))
            d.polygon([(x - w, y), q, (x + w * .1, y + w * .16)], fill=(214, 190, 150, 255))
            d.polygon([(x + w * .1, y + w * .16), q, (x + w, y)], fill=(168, 142, 106, 255))
            d.polygon([(x - w * .35, y + w * .09), (x - w * .1, y - w * .7), (x + w * .02, y + w * .13)], fill=(70, 50, 38, 255))
            for k in (-.12, 0, .12):
                d.line([q, (q[0] + w * k * 2, q[1] - w * .28)], fill=(96, 74, 54, 255), width=4)
    end(img, c)


@rgb_draw
def draw_sticks(img, t, c):
    """棒を並べた模型と、ななめに張った火薬のひも。"""
    s = state(c, dict(cam=0.0, n=1.0, cord=0.0, boom=0.0, shape=0.0))
    u, bm = s["cam"], s["boom"]
    a, cam = forest(dict(R=bm * 34, x=0.0, y=0.0, dist=62 + 40 * u, el=24 + 50 * u, az=-16 + 16 * u + .35 * min(c.t, 12)), stick=1.0, boom=bm, keep=s["n"])
    img.paste(Image.fromarray(sg.grade(a, .25)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["shape"] > .01:
        pts = [cam.p3(edge(q) * math.cos(q), edge(q) * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 200)]
        d.line(pts[:max(2, int(len(pts) * s["shape"]))], fill=A(sg.YEL), width=8, joint="curve")
        tx(d, (1590, 330), "本物の森で倒れた範囲の形", 42, sg.YEL, (s["shape"] - .6) * 3)
    if s["cord"] > .01:
        P, Q, G = cam.p3(0, 0, 6), cam.p3(math.cos(AX) * 34, math.sin(AX) * 34, 21), cam.p3(0, 0, 0)
        d.line([P, G], fill=(255, 255, 255, int(120 * s["cord"])), width=3)
        d.line([Q, lerp(Q, P, s["cord"])], fill=(30, 30, 30, 255), width=13)
        d.line([Q, lerp(Q, P, s["cord"])], fill=(250, 120, 70, 255), width=7)
        if bm < .5:
            q = lerp(P, Q, .6)
            tx(d, (q[0], q[1] - 70), "火薬のひも", 42, sg.YEL, s["cord"] * (1 - bm * 2))
        fl = math.sin(math.pi * min(bm * 1.3, 1)) if bm < .77 else 0
        for k in np.linspace(0, 1, 7):
            glow(img, *lerp(Q, P, k), 150 + 120 * (k == 1), (255, 226, 170), .9 * fl)
    end(img, c, "概念図（Zotkin・Tsikulin 1966 をもとに）")


# ---- 倒れた向きの地図 ----
FBOX = (97.6, 59.35, 106.2, 62.3)
KX, KY = 111.32 * math.cos(math.radians(60.9)), 111.2


@lru_cache(maxsize=1)
def _fbase():
    e = cv2.GaussianBlur(wm.heights(FBOX, 10, 560).astype(np.float32), (0, 0), 1.4)
    h, w = int((FBOX[3] - FBOX[1]) * KY * 10), int((FBOX[2] - FBOX[0]) * KX * 10)           # 0.1km / 画素
    e = cv2.resize(e, (w, h), interpolation=cv2.INTER_AREA)
    sh = np.clip(1 + (cv2.Sobel(e, cv2.CV_32F, 1, 0) + cv2.Sobel(e, cv2.CV_32F, 0, 1)) * .0065, .5, 1.6)
    k = np.clip((e - 150) / 450, 0, 1)[..., None]
    a = (np.array([38, 74, 52], np.float32) * (1 - k) + np.array([104, 116, 78], np.float32) * k) * sh[..., None]
    a *= 1 + .10 * noise(h, w, 4, 4, 6)[..., None]
    return np.clip(a, 0, 255).astype(np.uint8)


class Flat:
    def __init__(self, s):
        self.s, self.k = s, W / s["w"]

    def km(self, x, y):
        return W / 2 + (x - self.s["x"]) * self.k, H * .46 - (y - self.s["y"]) * self.k

    def px(self, lon, lat):
        return self.km((lon - E0[0]) * KX, (lat - E0[1]) * KY)


@lru_cache(maxsize=1)
def _arrows():
    r = np.random.default_rng(4)
    out = []
    for st, lv in ((6.4, 0), (3.2, 1)):
        n = int(45 / st)
        for i in range(-n, n + 1):
            for j in range(-n, n + 1):
                x, y = (i + (.5 if j % 2 else 0)) * st, j * st
                rr, th = math.hypot(x, y), math.atan2(y, x)
                if 4.5 < rr < edge(th) - 1:
                    out.append((x, y, rr, th + float(r.normal(0, .07)), lv))
    return out


@lru_cache(maxsize=1)
def _tokyo():
    ring = max((q for q in wm.provinces()["JPN:Tokyo"] if min(p[1] for p in q) > 35.3), key=len)
    lo, la = (min(p[0] for p in ring) + max(p[0] for p in ring)) / 2, (min(p[1] for p in ring) + max(p[1] for p in ring)) / 2
    return [((p[0] - lo) * 111.32 * math.cos(math.radians(35.7)), (p[1] - la) * 110.95) for p in ring]


CHEKO = (-2.75, 6.6)
VAN = ((102.28 - E0[0]) * KX, (60.34 - E0[1]) * KY)


def _arrow_layer(v, s):
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    ln = 3.9 - 1.5 * min(s["dense"] * 2, 1)
    for x, y, rr, th, lv in _arrows():
        a = min(max((s["dense"] if lv else s["arr"]) * 46 - rr, 0) / 4, 1)
        p = v.km(x, y)
        if a <= 0 or not (-300 < p[0] < W + 300 and -300 < p[1] < H + 300):
            continue
        if s["trace"] > .01 and not lv:                                     # 根もとの側へのばす
            d.line([p, v.km(x - math.cos(th) * rr * s["trace"], y - math.sin(th) * rr * s["trace"])], fill=(255, 214, 64, 130), width=3)
        q = v.km(x + math.cos(th) * ln * a, y + math.sin(th) * ln * a)
        w = max(5, int(v.k * .28))
        d.line([(p[0] + 3, p[1] + 4), (q[0] + 3, q[1] + 4)], fill=(0, 0, 0, 120), width=w)
        d.line([p, q], fill=(236, 222, 194, 255), width=w)
        nx, ny = math.sin(th), math.cos(th)
        for u, b in ((.45, .9), (.65, .7), (.85, .45)):                     # 枝(先のほう)
            m0, tip, g = lerp(p, q, u), lerp(p, q, u - .18), v.k * b * .62 * a
            d.line([(tip[0] + nx * g, tip[1] + ny * g), m0, (tip[0] - nx * g, tip[1] - ny * g)], fill=(150, 196, 120, 255), width=max(3, w // 2))
        rd = w * .85
        d.ellipse([p[0] - rd, p[1] - rd, p[0] + rd, p[1] + rd], fill=(176, 112, 62, 255))
    return lay


def _plane(d, x, y, z):
    o = (40, 46, 56, 255)
    for pts in (((-46, 0), (40, -7), (52, 0), (40, 7)), ((2, -62), (20, -62), (26, 62), (2, 62)), ((-44, -20), (-32, -20), (-30, 20), (-44, 20))):
        d.polygon([(x + a * z, y + b * z) for a, b in pts], fill=(230, 235, 244, 255), outline=o)


@rgb_draw
def draw_field(img, t, c):
    s = state(c, dict(x=0.0, y=0.0, w=100.0, zone=0.0, tokyo=0.0, arr=0.0, trace=0.0, dense=0.0, village=0.0, line=0.0, people=0.0, route=0.0, snow=0.0, air=0.0, yam=0.0, cheko=0.0))
    s["w"] *= 1 - .004 * min(c.t, 14)
    v = Flat(s)
    M = np.array([[v.k / 10, 0, W / 2 - (s["x"] - (FBOX[0] - E0[0]) * KX) * v.k], [0, v.k / 10, H * .46 - ((FBOX[3] - E0[1]) * KY - s["y"]) * v.k]], np.float32)
    a = cv2.warpAffine(_fbase(), M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    if s["snow"] > .01:
        a = cv2.addWeighted(a, 1 - .5 * s["snow"], np.full_like(a, 226), .5 * s["snow"], 0)
    img.paste(Image.fromarray(sg.grade(a, .25)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["zone"] > .01:
        ring = [v.km(edge(q) * math.cos(q), edge(q) * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 180)]
        d.polygon(ring, fill=(232, 120, 60, int(105 * s["zone"])))
        d.line(ring + ring[:1], fill=(255, 186, 120, int(255 * s["zone"])), width=5)
    if s["arr"] > .01 or s["dense"] > .01:
        lay = _arrow_layer(v, s)
        img.paste(lay, (0, 0), lay)
        d = ImageDraw.Draw(img, "RGBA")
    if s["trace"] > .75:
        x, y = v.km(0, 0)
        for k in range(3):
            u = (t * .6 + k / 3) % 1
            r = (34 + 44 * u) * (s["trace"] - .75) * 4
            d.ellipse([x - r, y - r, x + r, y + r], outline=(255, 92, 72, int(230 * (1 - u))), width=6)
    if s["tokyo"] > .01:
        q, up, k = [v.km(*p) for p in _tokyo()], 26 * s["tokyo"], s["tokyo"]
        d.polygon([(x + 8, y + 10) for x, y in q], fill=(0, 0, 0, int(80 * k)))
        d.polygon([(x, y - up) for x, y in q], fill=(96, 190, 250, int(160 * k)))
        d.line([(x, y - up) for x, y in q + q[:1]], fill=(230, 246, 255, int(255 * k)), width=4)
        tx(d, (W / 2, v.km(0, 0)[1] - up), "東京都（島をのぞく）同じ縮尺", 40, sg.WHITE, k)
    if s["village"] > .01:
        x, y = v.km(*VAN)
        zx, zy = v.km(0, 0)
        if s["line"] > .01:
            d.line([(x, y), lerp((x, y), (zx, zy), s["line"])], fill=A(sg.YEL), width=7)
            tx(d, ((x + zx) / 2 - 40, (y + zy) / 2), "65km", 62, sg.YEL, (s["line"] - .6) * 3, "rm")
        if s["route"] > .01:
            pts = [(VAN[0] * (1 - u) + 7 * math.sin(u * 8) * math.sin(math.pi * u), VAN[1] * (1 - u) + 3 * math.sin(u * 11) * math.sin(math.pi * u)) for u in np.linspace(0, 1, 60)]
            d.line([v.km(*p) for p in pts[:max(2, int(60 * s["route"]))]], fill=(214, 60, 48, 255), width=9, joint="curve")
        d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=A(sg.WHITE), outline=(40, 40, 40, 255), width=3)
        tx(d, (x + 30, y), "ヴァナヴァラ村", 42, anchor="lm")
        d.ellipse([zx - 16, zy - 16, zx + 16, zy + 16], fill=A(RED), outline=A(sg.WHITE), width=4)
        tx(d, (zx + 34, zy), "爆発の真ん中", 42, anchor="lm")
    if s["people"] > .01:
        for i, (X, Y) in enumerate(((-4, -20), (6, -25), (17, -9), (19, 8), (-15, -8), (-11, 11), (10, 20), (-27, 4))):
            a = min(max(s["people"] * 9 - i, 0), 1)
            x, y = v.km(X, Y)
            d.polygon([(x - 26, y + 18), (x, y - 30), (x + 26, y + 18)], fill=(250, 232, 190, int(255 * a)), outline=(70, 50, 36, int(255 * a)))
            d.polygon([(x - 8, y + 18), (x, y - 4), (x + 8, y + 18)], fill=(90, 62, 42, int(255 * a)))
        tx(d, v.km(0, 2), "天幕（位置はイメージ）", 34, sg.WHITE, s["people"] * 2 - 1)
    if s["air"] > .01:
        a = min(s["air"] * 2, 1)
        (x0, y0), (x1, y1) = v.km(-7.9, 7.9), v.km(7.9, -7.9)
        d.rectangle([x0, y0, x1, y1], fill=(255, 255, 255, int(36 * a)), outline=(255, 255, 255, int(255 * a)), width=5)
        tx(d, ((x0 + x1) / 2, y0 - 34), "空から撮った広さのめやす", 38, sg.WHITE, a)
        T = t * .14
        k = int(T) % 2
        u = T % 1
        _plane(d, x0 + (x1 - x0) * u, y0 + (y1 - y0) * (.2 + .6 * k), 1.5)
    if s["yam"] > .01:
        r, (x, y) = math.sqrt(63 / math.pi) * v.k, v.km(0, 0)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(130, 220, 120, int(120 * s["yam"])), outline=(210, 255, 200, int(255 * s["yam"])), width=5)
        tx(d, (x, y), "山手線の内側の広さ", 40, sg.WHITE, s["yam"])
    s["cheko"] *= 1 - s["tokyo"]
    if s["cheko"] > .01:
        (x, y), (zx, zy) = v.km(*CHEKO), v.km(0, 0)
        d.line([(zx, zy), lerp((zx, zy), (x, y), s["cheko"])], fill=A(sg.YEL), width=6)
        d.ellipse([zx - 14, zy - 14, zx + 14, zy + 14], fill=A(RED), outline=A(sg.WHITE), width=4)
        if s["w"] < 45:
            tx(d, (zx + 30, zy + 10), "爆発の真ん中", 40, anchor="lm")
            tx(d, ((x + zx) / 2 + 34, (y + zy) / 2), "約8km", 54, sg.YEL, s["cheko"] * 2 - 1, "lm")
        r = max(12, .25 * v.k * 1.6)
        d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=(40, 120, 220, 255), outline=A(sg.WHITE), width=4)
        tx(d, (x - r - 18, y), "チェコ湖", 44, sg.WHITE, 1 - s["tokyo"], "rm")
    end(img, c, "概念図（Longo ほか 2005 をもとに）" if s["arr"] + s["zone"] + s["dense"] > 0 else "標高: Terrain Tiles", v)


# ---- 広い地図 ----
WBOX, WP = (-20, 22, 150, 80), 34


@lru_cache(maxsize=1)
def _wbase():
    return np.clip(wm.bluemarble(WBOX, WP).astype(np.float32) * 1.5 + 8, 0, 255).astype(np.uint8)


class World:
    def __init__(self, s):
        self.s = s
        self.cy = W / s["w"] * 111.2                                         # 画素 / 度(緯度)
        self.cx = self.cy * math.cos(math.radians(s["y"]))

    def px(self, lon, lat):
        return W / 2 + (lon - self.s["x"]) * self.cx, H * .47 - (lat - self.s["y"]) * self.cy


@rgb_draw
def draw_world(img, t, c):
    s = state(c, dict(x=100.0, y=57.0, w=4000.0, wave=0.0))
    s["w"] *= 1 - .004 * min(c.t, 14)
    v, b = World(s), _wbase()
    sx, sy = v.cx * (WBOX[2] - WBOX[0]) / b.shape[1], v.cy * (WBOX[3] - WBOX[1]) / b.shape[0]
    x0, y0 = v.px(WBOX[0], WBOX[3])
    a = cv2.warpAffine(b, np.array([[sx, 0, x0], [0, sy, y0]], np.float32), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    img.paste(Image.fromarray(sg.grade(a, .28)), (0, 0))
    if s["wave"] > 10:
        d = ImageDraw.Draw(img, "RGBA")
        la0, lo0 = math.radians(E0[1]), math.radians(E0[0])
        for i in range(6):
            R = s["wave"] - i * 420
            if R < 60:
                break
            q, pts = R / 6371, []
            for az in np.linspace(math.pi, 2 * math.pi, 90):
                la = math.asin(math.sin(la0) * math.cos(q) + math.cos(la0) * math.sin(q) * math.cos(az))
                lo = lo0 + math.atan2(math.sin(az) * math.sin(q) * math.cos(la0), math.cos(q) - math.sin(la0) * math.sin(la))
                pts.append(v.px(math.degrees(lo), math.degrees(la)))
            d.line(pts, fill=(255, 214, 64, int(255 * (1 - i / 6) * (1 if i == 0 else .6))), width=9 if i == 0 else 4, joint="curve")
    end(img, c, "地図: NASA Blue Marble", v)


from scene2 import *  # noqa: E402,F401,F403  (断面・沼・湖・写真など。1 つだと長すぎるので分けた)
