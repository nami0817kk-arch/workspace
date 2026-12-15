"""足もとの絵: 幅 1m の尾根の道。地面は計算で作った見本(イメージ図)、奥の山は国土地理院の地形。1 枚だけ描いて使い回す。"""
import math
from functools import lru_cache

import numpy as np
from numba import njit, prange
from PIL import Image

import world as w
from naze.config import CACHE

BW, BH = 2880, 1400                                              # 左右に見回せるように、画面より大きく描く
EYE, LOOK, FOV = (0.0, -5.6, 3.1), (0.0, 3.2, .35), 79.5


@njit(fastmath=True, inline="always")
def _mid(y):
    return .22 * np.sin(y * .42) + .5 * np.sin(y * .13 + .3) - .5 * np.sin(.3)


@njit(fastmath=True, inline="always")
def _h(x, y, fine):
    u = abs(x - _mid(y)) - .5 + (w._noise(y * 2.2 + (40 if x > 0 else 0), 7.7) - .5) * .13
    g = min(max(u / .35, 0.0), 1.0)
    z = -.62 * max(u, 0.0) ** 1.12 - .0035 * max(y, 0.0) ** 2 + (w._noise(x * .5 + 9, y * .5) - .5) * .5 * min(max(u / 3, 0.0), 1.0)
    z += g * (.10 + .16 * w._noise(x * 2.3, y * 2.3))
    if fine:
        z += g * .085 * (w._noise(x * 17, y * 17) - .5) + g * .06 * (w._noise(x * 55, y * 55) - .5) + .014 * (w._noise(x * 26 + 5, y * 26) - .5)
        s = w._noise(x * 7.5 + 70, y * 7.5 + 11)
        z += max(s - .74, 0.0) * .34 * (1 - g * .75)                # 小石
    return z, g


@njit(parallel=True, fastmath=True, cache=True)
def _draw(W, H, p, f, r, up, tf, sun):
    o = np.zeros((H, W, 4), np.float32)
    for yi in prange(H):
        for xi in range(W):
            a, b = ((xi + .5) / W * 2 - 1) * tf, (1 - (yi + .5) / H * 2) * tf * H / W
            dx, dy, dz = f[0] + r[0] * a + up[0] * b, f[1] + r[1] * a + up[1] * b, f[2] + r[2] * a + up[2] * b
            n = np.sqrt(dx * dx + dy * dy + dz * dz); dx /= n; dy /= n; dz /= n
            q = 1.0; hit = False
            while q < 45:
                z = p[2] + dz * q
                g = z - _h(p[0] + dx * q, p[1] + dy * q, q < 22)[0]
                if g < q * .0006: hit = True; break
                q += max(g * .45, q * .0008)
            if not hit: continue
            x, y = p[0] + dx * q, p[1] + dy * q; e = max(q * .0012, .004)
            z, g = _h(x, y, True)
            nx = -(_h(x + e, y, True)[0] - _h(x - e, y, True)[0]) / (2 * e); ny = -(_h(x, y + e, True)[0] - _h(x, y - e, True)[0]) / (2 * e)
            nn = 1 / np.sqrt(nx * nx + ny * ny + 1); li = .42 + .78 * max((nx * sun[0] + ny * sun[1] + sun[2]) * nn, 0.0)
            t = w._noise(x * 60, y * 22) * .5 + w._noise(x * 9, y * 9) * .5; k = w._noise(x * 1.1 + 3, y * 1.1)
            pr, pg, pb = 178 + 34 * (t - .5), 158 + 32 * (t - .5), 126 + 30 * (t - .5)
            st = min(max((w._noise(x * 7.5 + 70, y * 7.5 + 11) - .72) * 14, 0.0), 1.0)
            pr += (170 - pr) * st; pg += (168 - pg) * st; pb += (162 - pb) * st
            gr, gg, gb = 84 + 66 * t + 34 * k, 112 + 62 * t + 10 * k, 44 + 30 * t
            g = min(max(g * 1.7 - .35 + (w._noise(x * 30, y * 30) - .5) * .7, 0.0), 1.0)
            o[yi, xi, 0] = (pr + (gr - pr) * g) * li; o[yi, xi, 1] = (pg + (gg - pg) * g) * li; o[yi, xi, 2] = (pb + (gb - pb) * g) * li
            o[yi, xi, 3] = 1 if q < 30 else max(0.0, 1 - (q - 30) / 12)
    return o


def cam():
    return w.Cam(EYE, LOOK, BW, BH, FOV)


@lru_cache(maxsize=None)
def picture():
    """(絵, 奥行きの無い下地)。cache に 1 度だけ作る。"""
    f = CACHE / "iide" / "close.png"
    if not f.exists():
        c = cam()
        o = _draw(BW, BH, c.p, c.f, c.r, c.u, c.tf, w.SUN)
        P, Q = w.on_trail(3.35, .08), w.on_trail(4.2, .25)
        z = w.ground(*P) + .05
        d = np.array([*(Q - P), 0.]); d /= np.linalg.norm(d)
        dz = c.f[2] / math.hypot(c.f[0], c.f[1])
        b = w.render(w.Cam((*P, z), (*(P + d[:2]), z + dz), BW, BH, FOV), q=1, far=120., fog=60.).astype(np.float32)
        a = o[..., 3:]
        Image.fromarray(np.clip(b * (1 - a) + o[..., :3] * a, 0, 255).astype(np.uint8)).save(f)
    return np.asarray(Image.open(f).convert("RGB"))


def gz(x, y):
    return _h(x, y, False)[0]


def mid(y):
    return _mid(y)
