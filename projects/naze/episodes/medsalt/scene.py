"""地中海の塩の回だけの絵。basin(斜め上から見た地中海。水を抜く・戻す・塩の底)、sec(大西洋から東の端までの断面)、石・川・なべなどの図は figs.py。

basin の使い方: x, y 見る所(経度, 緯度)／w 見る所の幅(km)／pitch 見下ろす角度／yaw 向き(0=北 90=東)／lw, le 西と東の海の水面(m)／op 水の濃さ／salt 底の塩／up 入口の盛り上がり／flood 流れ込む水
"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from naze import kit
from naze import stage as sg
from naze import worldmap as wm
from naze.config import H, W
from naze.kit import common_fx, state

WHITE, YEL, RED = sg.WHITE, (255, 214, 64), (255, 92, 72)
BOX = dict(main=(-12, 22, 38, 48), gib=(-9.5, 33.6, 1.5, 38.9))


def A(col, a):
    return tuple(col[:3]) + (int(255 * min(max(a, 0), 1)),)


def tx(d, xy, s, size=40, col=WHITE, a=1.0, anchor="mm"):
    if a > 0.01:
        sg.stext(d, xy, s, sg.F("YuGothB.ttc", size), A(col, a), anchor=anchor)


def arrow(d, p, q, col, w=10, a=1.0, head=34):
    if a > 0.01:
        d.line([p, q], fill=A(col, a), width=w)
        sg.arrow_head(d, p, q, A(col, a), head)


def noise(h, w, sig, seed):
    r = cv2.GaussianBlur(np.random.default_rng(seed).normal(0, 1, (h, w)).astype(np.float32), (0, 0), sig)
    return r / r.std()


def over(img, f):
    """半透明の重ね描き。RGB の上で描く(RGBA の上に半透明で描くと穴が開く)。"""
    a = img.convert("RGB")
    f(ImageDraw.Draw(a, "RGBA"))
    img.paste(a, (0, 0))


def end(img, c, credit="概念図"):
    c.seg["_credit"] = credit
    common_fx(ImageDraw.Draw(img, "RGBA"), c)


# ---- 斜め上から見た地中海 ---------------------------------------------------------------------------------
@lru_cache(maxsize=None)
def grid(area):
    b = BOX[area]
    g = kit._area(b, ())[0]
    e = g.e.astype(np.float32)
    h, w = e.shape
    lo = b[0] + (np.arange(w) + 0.5) / w * (b[2] - b[0])
    la = b[3] - (np.arange(h) + 0.5) / h * (b[3] - b[1])
    LO, LA = np.meshgrid(lo, la)
    land = cv2.resize(wm.bluemarble(b, 2600 / max(b[2] - b[0], b[3] - b[1])), (w, h)).astype(np.float32) * np.array([1.22, 1.17, 1.08], np.float32)
    u = np.clip(-e / 3600, 0, 1)[..., None] ** 0.7
    bed = np.array([196, 168, 124], np.float32) * (1 - u) + np.array([128, 104, 88], np.float32) * u
    sea = e < 0
    for x0, y0, x1, y1 in ((25, 27, 30.6, 30.78), (4.5, 32.8, 9.9, 34.8), (34.9, 30, 36.5, 33.4)):     # 海より低い内陸
        sea &= ~((LO > x0) & (LO < x1) & (LA > y0) & (LA < y1))
    other = (LO < -5.62) | ((LO < -0.5) & (LA > 43)) | ((LO > 26.6) & (LA > 40.25)) | ((LO > 32.2) & (LA < 30.3)) | ((LO < 5) & (LA > 45))
    west = np.zeros((h, w), np.uint8)
    ring = [(-5.62, 28), (10.6, 28), (10.6, 36.2), (11.05, 37.05), (12.5, 37.9), (15.62, 38.22), (16.4, 39), (15.5, 41), (12, 44), (9, 46), (-5.62, 46)]
    cv2.fillPoly(west, [np.array([((x - b[0]) / (b[2] - b[0]) * w, (b[3] - y) / (b[3] - b[1]) * h) for x, y in ring], np.int32)], 1)
    rid = np.where(sea, np.where(other, 3, np.where(west > 0, 1, 2)), 0).astype(np.uint8)
    rgb = np.where(sea[..., None], bed, land)
    res = (b[3] - b[1]) * 110.95 / h                                     # km / 格子
    eb = cv2.GaussianBlur(e, (0, 0), 1.0)
    k = 0.00105 * (2.0 / res) ** 0.4
    sh = np.clip(1 + (cv2.Sobel(eb, cv2.CV_32F, 1, 0, ksize=3) + cv2.Sobel(eb, cv2.CV_32F, 0, 1, ksize=3)) * k, 0.55, 1.5)
    rgb = np.clip(rgb * sh[..., None], 0, 255).astype(np.float32)
    n = noise(h, w, 18, 5) * 160
    salt = np.where(rid == 1, np.clip((-2350 + n - e) / 160, 0, 1), np.where(rid == 2, np.clip((-1750 + n - e) / 220, 0, 1), 0)).astype(np.float32)
    salt *= 1 + noise(h, w, 2.2, 6) * 0.03 + noise(h, w, 14, 7) * 0.03
    bump = np.exp(-(((LO + 5.62) / 0.30) ** 2)) * np.clip(1 - np.abs(LA - 35.95) / 0.7, 0, 1) ** 0.4
    kx, ky = 111.32 * math.cos(math.radians((b[1] + b[3]) / 2)), 110.95
    return eb, rgb, rid, np.clip(salt, 0, 1.1).astype(np.float32), bump.astype(np.float32), b, kx, ky


@numba.njit(parallel=True, fastmath=True, cache=True)
def _render(e, rgb, rid, salt, bump, gx, gy, cam, lev, out, bgc):
    """列ごとに手前から奥へ進み、高さのある地面を描く(奥の物は手前に隠れる)。"""
    cxk, cyk, cz, dx, dy, f, sp, cp, ve, dmax, zmax = cam
    lw, le, op, sk, up, cyr = lev
    H_, W_ = out.shape[:2]
    gh, gw = e.shape
    for col in numba.prange(W_):
        for r in range(H_):
            for ch in range(3):
                out[r, col, ch] = int(bgc[r, ch])
        yb = H_
        tanx = (col - W_ / 2) / f
        tv = (H_ + 60 - cyr) / f                                         # 画面の下の端が見る地面から始める
        d = max(cz * (cp - tv * sp) / (sp + tv * cp), 0.0)
        while d < dmax and yb > 0:
            dep0 = d * cp + cz * sp
            lat = tanx * dep0
            fx = (cxk + dx * d + dy * lat) / gx - 0.5
            fy = gh - (cyk + dy * d - dx * lat) / gy - 0.5
            step = min(dep0 * dep0 / (f * cz) * 0.8, dep0 * 0.0035)
            d0 = d
            d += step
            if fx < 0 or fy < 0 or fx >= gw - 1 or fy >= gh - 1:
                continue
            ix, iy = int(fx), int(fy)
            u, v = fx - ix, fy - iy
            w00, w01, w10, w11 = (1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v
            z = e[iy, ix] * w00 + e[iy, ix + 1] * w01 + e[iy + 1, ix] * w10 + e[iy + 1, ix + 1] * w11
            if up > 0:
                z += bump[iy, ix] * up * 620
            R = rid[iy if v < 0.5 else iy + 1, ix if u < 0.5 else ix + 1]
            c0 = rgb[iy, ix, 0] * w00 + rgb[iy, ix + 1, 0] * w01 + rgb[iy + 1, ix, 0] * w10 + rgb[iy + 1, ix + 1, 0] * w11
            c1 = rgb[iy, ix, 1] * w00 + rgb[iy, ix + 1, 1] * w01 + rgb[iy + 1, ix, 1] * w10 + rgb[iy + 1, ix + 1, 1] * w11
            c2 = rgb[iy, ix, 2] * w00 + rgb[iy, ix + 1, 2] * w01 + rgb[iy + 1, ix, 2] * w10 + rgb[iy + 1, ix + 1, 2] * w11
            if R > 0:
                if sk > 0 and R < 3:
                    a = (salt[iy, ix] * w00 + salt[iy, ix + 1] * w01 + salt[iy + 1, ix] * w10 + salt[iy + 1, ix + 1] * w11) * sk
                    b = min(a, 1.0)
                    s = 1 + (a - b)
                    c0, c1, c2 = c0 * (1 - b) + 240 * b * s, c1 * (1 - b) + 240 * b * s, c2 * (1 - b) + 238 * b * s
                L = lw if R == 1 else (le if R == 2 else 0.0)
                if z < L:
                    q = min((L - z) / 2600.0, 1.0) ** 0.55
                    w0, w1, w2 = 74 * (1 - q) + 14 * q, 168 * (1 - q) + 58 * q, 186 * (1 - q) + 112 * q
                    o = (1.0 if R == 3 else op) * min((L - z) / 25.0, 1.0)
                    oa = o * 0.94
                    c0, c1, c2 = c0 * (1 - oa) + w0 * oa, c1 * (1 - oa) + w1 * oa, c2 * (1 - oa) + w2 * oa
                    z = z + (L - z) * o
            hz = cz - z * ve / 1000
            row = cyr - f * (d0 * sp - hz * cp) / (d0 * cp + hz * sp)
            ir = int(row)
            if ir < yb:
                hk = min(max((dep0 / (cz / sp) - 1.0) * 0.30, 0.0), 0.75)
                ed = min(min(fx, gw - 1 - fx), min(fy, gh - 1 - fy)) / 70.0
                if ed < 1:
                    hk = 1 - (1 - hk) * ed
                for r in range(max(ir, 0), yb):
                    out[r, col, 0] = int(min(c0 * (1 - hk) + bgc[r, 0] * hk, 255.0))
                    out[r, col, 1] = int(min(c1 * (1 - hk) + bgc[r, 1] * hk, 255.0))
                    out[r, col, 2] = int(min(c2 * (1 - hk) + bgc[r, 2] * hk, 255.0))
                yb = max(ir, 0)


class V3:
    def __init__(self, s, area):
        self.s = s
        self.e, self.rgb, self.rid, self.salt, self.bump, self.b, self.kx, self.ky = grid(area)
        self.f = W * 1.1
        p, yw = math.radians(s["pitch"]), math.radians(s["yaw"])
        self.sp, self.cp = math.sin(p), math.cos(p)
        self.dx, self.dy = math.sin(yw), math.cos(yw)
        D_ = 1.1 * s["w"]
        X, Y = (s["x"] - self.b[0]) * self.kx, (s["y"] - self.b[1]) * self.ky
        self.cx, self.cy, self.cz = X - self.dx * D_ * self.cp, Y - self.dy * D_ * self.cp, D_ * self.sp
        self.ve = 6 + s["w"] * 0.0095                                     # 高さの強調
        self.yr = H * 0.47

    def image(self):
        s = self.s
        out = np.zeros((H, W, 3), np.uint8)
        gh, gw = self.e.shape
        k = np.linspace(0, 1, H)[:, None]
        bgc = (np.array([[92, 122, 152]]) * k + np.array([[34, 52, 80]]) * (1 - k)).astype(np.float32)
        _render(self.e, self.rgb, self.rid, self.salt, self.bump, (self.b[2] - self.b[0]) * self.kx / gw, (self.b[3] - self.b[1]) * self.ky / gh,
                tuple(map(float, (self.cx, self.cy, self.cz, self.dx, self.dy, self.f, self.sp, self.cp, self.ve, min(self.cz / self.sp * 4, 7000), 0))),
                tuple(map(float, (s["lw"], s["le"], s["op"], s["salt"], s["up"], self.yr))), out, bgc)
        return out

    def z(self, lo, la):
        gh, gw = self.e.shape
        c = min(max(int((lo - self.b[0]) / (self.b[2] - self.b[0]) * gw), 0), gw - 1)
        r = min(max(int((self.b[3] - la) / (self.b[3] - self.b[1]) * gh), 0), gh - 1)
        R = self.rid[r, c]
        z = float(self.e[r, c]) + float(self.bump[r, c]) * self.s["up"] * 620
        return max(z, (z, self.s["lw"], self.s["le"], 0.0)[R]) if self.s["op"] > 0.5 else z

    def px(self, lo, la, up=0.0):
        X, Y = (lo - self.b[0]) * self.kx - self.cx, (la - self.b[1]) * self.ky - self.cy
        d, lat = X * self.dx + Y * self.dy, X * self.dy - Y * self.dx
        hz = self.cz - (self.z(lo, la) + up) * self.ve / 1000
        dep0, dep = d * self.cp + self.cz * self.sp, d * self.cp + hz * self.sp
        if dep0 < 1 or dep < 1:
            return -9999.0, -9999.0
        return W / 2 + self.f * lat / dep0, self.yr - self.f * (d * self.sp - hz * self.cp) / dep


FLOW = [(-6.6, 35.93), (-5.9, 35.95), (-5.55, 35.97), (-5.0, 36.02), (-4.4, 36.05), (-3.7, 36.05), (-3.0, 36.02), (-2.3, 36.12), (-1.6, 36.4), (-0.9, 36.8), (0.1, 37.3), (1.2, 37.8)]


def _along(pts, u):
    n = len(pts) - 1
    i = min(int(u * n), n - 1)
    k = u * n - i
    return tuple(pts[i][j] * (1 - k) + pts[i + 1][j] * k for j in (0, 1))


def _flood(v, t, a):
    """入口から西の底へ流れ込む水。(水のある所, 泡) を 0〜1 で返す。水の帯の上に、流れる泡の筋を重ねる。"""
    path = [p for p in FLOW if p[0] < v.b[2] - 0.2]
    last = len(path) - 1

    def wide(u):
        return (0.030 + 0.16 * max(u * last / 11 - 0.16, 0) ** 1.1) * (0.45 + 0.55 * a)
    wet, lay = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    us = np.linspace(1.9 / last, 1, 70)                                   # 入口(西経 5.6 度)から先
    L, R = [], []
    for i, u in enumerate(us):
        x, y = _along(path, u)
        w = wide(u) * (1.9 + 0.35 * math.sin(i * 0.9 - t * 2) * min(i / 20, 1))
        L.append(v.px(x, y + w, 8))
        R.append(v.px(x, y - w, 8))
    cv2.fillPoly(wet, [np.clip(np.array(L + R[::-1]), -4000, 6000).astype(np.int32)], 1.0)
    wet = cv2.GaussianBlur(wet, (0, 0), max(1200 / v.s["w"], 1.5))
    rng = np.random.default_rng(8)
    wpx = max(1, min(int(800 / v.s["w"]), 3))
    for _ in range(int(1500 * min(a * 1.2, 1))):
        r0, r1, r2, r3, side = *rng.random(4), rng.normal(0, 0.95)
        u = (r0 + t * (0.10 + 0.07 * r1)) % 1.0
        p, q = _along(path, u), _along(path, min(u + 0.008 + 0.022 * r2, 1))
        w = wide(u) * side
        P0, P1 = v.px(p[0], p[1] + w, 12), v.px(q[0], q[1] + w, 12)
        if min(P0[0], P1[0]) < -500 or max(P0[0], P1[0]) > W + 500 or max(P0[1], P1[1]) > H + 500:
            continue
        al = (0.25 + 0.6 * r3) * min((1 - u) / 0.25, 1) * (0.22 if p[0] < -5.66 else 1)
        cv2.line(lay, (int(P0[0] * 8), int(P0[1] * 8)), (int(P1[0] * 8), int(P1[1] * 8)), float(al), wpx, cv2.LINE_AA, 3)
    glow = cv2.resize(cv2.GaussianBlur(cv2.resize(lay, (W // 4, H // 4), interpolation=cv2.INTER_AREA), (0, 0), 3), (W, H))
    k = min(a * 2.5, 1)
    return wet * 0.92 * k, np.clip(cv2.GaussianBlur(lay, (0, 0), 0.8) * 0.75 + glow * 0.45, 0, 0.9) * k


BASIN0 = dict(x=16, y=36.2, w=3700, pitch=47, yaw=0, lw=0, le=0, op=1, salt=0, up=-1, flood=0, push=0, fire=0)
FIRES = [(-2.0, 37.0), (-3.0, 35.3), (10.9, 42.8), (14.9, 37.2), (24.4, 36.8), (27.6, 38.6)]


def draw_basin(img, t, c):
    s = state(c, BASIN0)
    if s["up"] < 0:                                                   # 水面が下がるときは入口が閉じている
        s["up"] = min(max(-s["lw"] / 300, 0), 1)
    s["w"] *= 1 - 0.006 * min(c.t, 12)                                # 止めない(ゆっくり寄る)
    s["yaw"] += 0.25 * min(c.t, 12)
    v = V3(s, c.seg["scene"].get("area", "main"))
    a = v.image()
    if s["flood"] > 0.01:
        wet, foam = (q[..., None] for q in _flood(v, c.seg["start"] + t, s["flood"]))
        a = a * (1 - wet) + np.array([52, 138, 172], np.float32) * wet
        a = (a * (1 - foam) + np.array([238, 247, 250], np.float32) * foam).astype(np.uint8)
    c.view = v
    img.paste(Image.fromarray(sg.grade(a, 0.28)), (0, 0))

    def f(d):
        for p in c.active("path"):
            k = c.k(p, 2.2)
            pts = [v.px(*_along(p["pts"], i / 60 * k)) for i in range(61)]
            d.line(pts, fill=(255, 214, 64, 90), width=26, joint="curve")
            d.line(pts, fill=(255, 224, 96, 255), width=9, joint="curve")
            x, y = pts[-1]
            d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(255, 255, 255, 255))
        for p in c.active("gap"):
            k = c.k(p, 0.8)
            q0, q1 = v.px(-5.60, 36.0, 30), v.px(-5.47, 35.91, 30)
            mx, my = (q0[0] + q1[0]) / 2, (q0[1] + q1[1]) / 2
            for q in (q0, q1):
                arrow(d, (mx, my), (mx + (q[0] - mx) * k, my + (q[1] - my) * k), YEL, 8, 1, 22)
            tx(d, (mx + 20, my - 150), "約14km", 76, YEL, k)
            d.line([(mx + 10, my - 106), (mx, my - 12)], fill=A(YEL, k), width=4)
        if s["push"] > 0.01:
            for p, q, n in (((-4.6, 37.1), (-5.1, 36.4), "ヨーロッパ"), ((-4.9, 34.95), (-5.2, 35.55), "アフリカ")):
                P0, P1 = v.px(*p), v.px(*q)
                u = (0.88 + (0.5 + 0.5 * math.sin(t * 2.4)) * 0.12) * s["push"]
                arrow(d, P0, (P0[0] + (P1[0] - P0[0]) * u, P0[1] + (P1[1] - P0[1]) * u), RED, 30, s["push"], 74)
                tx(d, (P0[0], P0[1] - 50), n, 46, WHITE, s["push"])
        if s["fire"] > 0.01:
            for i, p in enumerate(FIRES):
                x, y = v.px(*p)
                r = 30 + 8 * math.sin(t * 5 + i * 2)
                for j in range(5, 0, -1):
                    rr = r * j / 3
                    d.ellipse([x - rr, y - rr * 0.8, x + rr, y + rr * 0.8], fill=(255, 90 + 24 * (5 - j), 30, int(60 * s["fire"])))
                d.ellipse([x - 8, y - 7, x + 8, y + 7], fill=A((255, 240, 190), s["fire"]))
            tx(d, (960, 240), "強まった、マグマの活動", 64, (255, 200, 130), s["fire"])
            tx(d, (960, 306), "場所はおおよそ", 32, WHITE, s["fire"])
    over(img, f)
    end(img, c, "地図: NASA Blue Marble・標高: Terrain Tiles" + ("(水面と塩は概念図)" if s["salt"] or s["lw"] or s["flood"] else ""))


# ---- 断面(左が大西洋、右が東の端) ------------------------------------------------------------------------
SC, Y0 = 0.11, 285
XS = [0, 170, 330, 440, 560, 680, 900, 985, 1050, 1180, 1300, 1660, 1790, 1860, 1920]
ZS = [-2600, -2500, -1300, 0, -1500, -3800, -3800, -1700, 0, -2600, -5150, -5150, -2200, 120, 420]
SILLX, SICX = 440, 1050
SEC0 = dict(lw=0, le=0, sill=-300, salt=0, salte=0, mud=0, ship=0, drill=0, glow=0, grains=0, inflow=0, spill=0, spill2=0, evap=0, rain=0, sun=0, br=0, q=0, scale=0, lift=0, magma=0, sonar=0, hard=0, block=0)


def _y(m):
    return Y0 - m * SC


@lru_cache(maxsize=None)
def _prof(sill):
    x = np.arange(W, dtype=np.float32)
    z = np.interp(x, XS, ZS).astype(np.float32)
    z = cv2.GaussianBlur(z[None], (0, 0), 20)[0]
    for cx, h in ((SILLX, sill), (SICX, -400)):                          # 2 つの敷居
        k = np.exp(-((x - cx) / 70) ** 2)
        z = z * (1 - k) + h * k
    n = np.interp(x, np.arange(0, W + 30, 30), np.random.default_rng(4).normal(0, 34, W // 30 + 1))
    n = cv2.GaussianBlur(n.astype(np.float32)[None], (0, 0), 9)[0]
    return z + n * np.clip((np.abs(x - SILLX) - 40) / 100, 0, 1) * np.clip((np.abs(x - SICX) - 40) / 100, 0, 1)


@lru_cache(maxsize=None)
def _tex():
    yy = np.arange(H, dtype=np.float32)[:, None]
    warp = noise(H, W, 60, 11) * 16
    rock = np.sin((yy + warp) * 0.11) * 0.06 + noise(H, W, 3, 12) * 0.05 + noise(H, W, 26, 13) * 0.05
    salt = np.sin((yy + warp * 0.8) * 0.22) * 0.035 + noise(H, W, 1.2, 14) * 0.03 + noise(H, W, 10, 15) * 0.02
    return rock.astype(np.float32), salt.astype(np.float32), (noise(H, W, 34, 16) * 0.03).astype(np.float32)


@numba.njit(parallel=True, fastmath=True, cache=True)
def _sec(out, base, stop, mtop, wy, bra, rock, salt, wat, glow, warm):
    H_, W_ = out.shape[:2]
    for y in numba.prange(H_):
        for x in range(W_):
            if y < mtop[x]:
                k = min(y / 420.0, 1.0)
                c0, c1, c2 = 126 + 74 * k + 30 * warm, 170 + 40 * k + 4 * warm, 206 + 18 * k - 34 * warm
                if y > wy[x]:
                    q = min((y - wy[x]) / 420.0, 1.0)
                    w0, w1, w2 = 46 * (1 - q) + 12 * q, 136 * (1 - q) + 48 * q, 176 * (1 - q) + 92 * q
                    b = bra[x] * (0.35 + 0.65 * q)
                    s = 1 + wat[y, x]
                    c0, c1, c2 = (w0 * (1 - b) + 132 * b) * s, (w1 * (1 - b) + 178 * b) * s, (w2 * (1 - b) + 160 * b) * s
                    if y - wy[x] < 4:
                        c0, c1, c2 = 214.0, 238.0, 246.0
            elif y < stop[x]:
                s = 1 + rock[y, x] * 1.2
                c0, c1, c2 = 132 * s, 112 * s, 88 * s
            elif y < base[x]:
                s = (1 + salt[y, x]) * (0.95 + 0.05 * glow)
                c0, c1, c2 = 240 * s, 243 * s, (246 - 40 * glow) * s
            else:
                s = (1 + rock[y, x]) * max(1 - (y - base[x]) / 900.0, 0.45)
                c0, c1, c2 = 108 * s, 84 * s, 70 * s
            out[y, x, 0] = int(min(max(c0, 0.0), 255.0))
            out[y, x, 1] = int(min(max(c1, 0.0), 255.0))
            out[y, x, 2] = int(min(max(c2, 0.0), 255.0))


def draw_sec(img, t, c):
    s = state(c, SEC0)
    z = _prof(round(s["sill"]))
    x = np.arange(W)
    T = c.seg["start"] + t
    west, east = (x > 560) & (x < SICX), (x >= SICX) & (x < 1840)
    base = _y(z)
    stop = np.where(west, np.minimum(base, _y(-3900 + 950 * s["salt"])), np.where(east, np.minimum(base, _y(-5230 + 2080 * max(s["salt"], s["salte"]))), base))
    mtop = stop - np.clip((-z - 900) / 900, 0, 1) * s["mud"] * 34 * (x > SILLX)
    wy = np.where(x < SILLX, _y(0), np.where(x < SICX, _y(s["lw"]), _y(s["le"]))).astype(np.float32)
    bra = np.where(x < SILLX, 0, s["br"]).astype(np.float32)
    a = np.zeros((H, W, 3), np.uint8)
    _sec(a, base.astype(np.float32), stop.astype(np.float32), mtop.astype(np.float32), wy, bra, *_tex(), float(s["glow"] * (0.6 + 0.4 * math.sin(t * 4))), float(s["sun"]))
    img.paste(Image.fromarray(sg.grade(a, 0.22)), (0, 0))

    def f(d):
        for x_, y_, n in ((150, 200, "大西洋"), (790, 240, "西の地中海"), (1460, 240, "東の地中海")):
            if s["ship"] < 1 or abs(x_ - s["ship"]) > 220:
                tx(d, (x_, y_), n, 36, WHITE, 1 - s["evap"])
        tx(d, (SILLX, _y(max(s["sill"], 0)) - 62), "ジブラルタル", 34)
        if s["sun"] > 0.01:
            for r in range(6, 0, -1):
                d.ellipse([1640 - 22 * r, 130 - 22 * r, 1640 + 22 * r, 130 + 22 * r], fill=(255, 226, 140, int(50 * s["sun"])))
            d.ellipse([1590, 80, 1690, 180], fill=A((255, 240, 190), s["sun"]))
        if s["grains"] > 0.01:
            rng = np.random.default_rng(2)
            for _ in range(420):
                gx, r0 = int(rng.integers(575, 1800)), rng.random()
                y0, y1 = wy[gx] + 12, mtop[gx] - 6
                if y1 > y0:
                    gy = y0 + (y1 - y0) * ((r0 + T * 0.10) % 1.0)
                    d.rectangle([gx - 4, gy - 4, gx + 4, gy + 4], fill=A(WHITE, s["grains"] * 0.9))
        if s["rain"] > 0.01:
            for i in range(46):
                gx, gy = 600 + (i * 137) % 1180, 70 + ((i * 53) % 150 + T * 260) % 150
                d.line([(gx, gy), (gx - 5, gy + 26)], fill=A((190, 226, 250), 0.9 * s["rain"]), width=4)
            tx(d, (700, 120), "雨と川", 48, (206, 234, 255), s["rain"])
        if s["evap"] > 0.01:
            for i, gx in enumerate(list(range(610, 970, 90)) + list(range(1180, 1780, 90))):
                if wy[gx] > mtop[gx]:
                    continue
                for j in range(2):
                    u = (T * 0.45 + i * 0.37 + j * 0.5) % 1
                    pts = [(gx + 10 * math.sin(q * 0.9 + T * 2), wy[gx] - 14 - u * 120 - q * 11) for q in range(7)]
                    d.line(pts, fill=A((255, 246, 224), s["evap"] * math.sin(u * math.pi) * 0.95), width=8, joint="curve")
            if s["rain"] > 0.01:
                tx(d, (1330, 120), "蒸発", 60, YEL, s["evap"])
        if s["inflow"] > 0.01 and s["sill"] < -20:
            top, sy = _y(0), _y(s["sill"])
            for i in range(60):
                u = (T * 0.22 + i / 60) % 1
                gx = 190 + u * 420
                gy = top + 8 + (i * 37 % 100) / 100 * max(min(sy - top - 12, 34), 2)
                if gx < SILLX + 24 or s["spill"] < 0.1:
                    d.line([(gx, gy), (gx + 34, gy)], fill=A((226, 246, 255), s["inflow"] * math.sin(u * math.pi)), width=5)
            arrow(d, (190, top - 30), (310, top - 30), (206, 236, 255), 12, s["inflow"], 34)
        for k, x0, lv in (("spill", SILLX, s["lw"]), ("spill2", SICX, s["le"])):
            if s[k] > 0.01:
                rng = np.random.default_rng(5)
                for _ in range(int(700 * s[k])):
                    r0, r1 = rng.random(), rng.random()
                    gx = x0 + 6 + ((r0 + T * 0.55) % 1) * 190
                    if mtop[int(gx)] > _y(lv) + 46:
                        continue
                    g0, g1 = (min(mtop[int(q)], _y(lv)) - 26 * s[k] * r1 for q in (gx, gx + 12))
                    d.line([(gx, g0), (gx + 12, g1)], fill=(240, 250, 255, 210), width=4)
        if s["ship"] > 1:
            sx, sy = s["ship"], _y(0) + 5 + 2 * math.sin(T * 1.6)
            if s["drill"] > 0:
                yb = sy + (stop[int(sx)] + 74 - sy) * s["drill"]
                d.line([(sx, sy - 80), (sx, yb)], fill=(38, 42, 50, 255), width=9)
                d.line([(sx - 1, sy - 80), (sx - 1, yb)], fill=(176, 184, 196, 255), width=4)
                d.polygon([(sx - 13, yb - 12), (sx + 13, yb - 12), (sx, yb + 14)], fill=(255, 214, 64, 255))
            d.polygon([(sx - 96, sy - 24), (sx + 96, sy - 24), (sx + 76, sy + 6), (sx - 78, sy + 6)], fill=(36, 42, 52, 255))
            d.rectangle([sx + 40, sy - 50, sx + 78, sy - 24], fill=(236, 238, 240, 255))
            for q in (-1, 1):
                d.line([(sx + 22 * q, sy - 24), (sx + 5 * q, sy - 112)], fill=(60, 66, 76, 255), width=5)
            for q in range(4):
                yq = sy - 24 - q * 22
                d.line([(sx - 22 + q * 4, yq), (sx + 22 - q * 4, yq)], fill=(60, 66, 76, 255), width=3)
        if s["hard"] > 0.01 or s["sonar"] > 0.01:
            d.line([(i, float(stop[i])) for i in range(640, 930, 6)], fill=A(YEL, s["hard"]), width=10)
            tx(d, (800, 575), "かたい層", 50, YEL, s["hard"])
            for i in range(4):
                u = (T * 0.5 + i * 0.25) % 1
                k = u * 2 if u < 0.5 else 2 - u * 2
                yy, r = _y(0) + 10 + (float(stop[int(s["ship"])]) - _y(0) - 10) * k, 30 + 44 * k
                d.arc([s["ship"] - r, yy - 22, s["ship"] + r, yy + 22], 20 if u < 0.5 else 200, 160 if u < 0.5 else 340, fill=A(WHITE, s["sonar"]), width=6)
        tx(d, (1470, 745), "塩", 110, (70, 92, 120), s["glow"])
        if s["block"] > 0.01:
            arrow(d, (820, 560), (600, 470), (190, 226, 200), 18, s["block"], 46)
            tx(d, (600, 452), "×", 130, RED, s["block"])
        if s["lift"] > 0.01:
            for gx in (790, 1400, 1580):
                y = float(mtop[gx]) + 130 - 12 * math.sin(T * 3)
                arrow(d, (gx, y + 70), (gx, y - 40 * s["lift"]), (226, 120, 60), 22, s["lift"], 54)
        if s["magma"] > 0.01:
            for gx in (700, 1120, 1780):
                for j in range(6, 0, -1):
                    r = 24 * j + 5 * math.sin(T * 4 + gx)
                    d.ellipse([gx - r * 1.3, 800 - r, gx + r * 1.3, 800 + r], fill=(255, 70 + 26 * (6 - j), 26, int(54 * s["magma"])))
        if s["scale"] > 0.01:
            gx = 1150
            d.line([(gx, _y(0)), (gx, _y(-2500))], fill=A(WHITE, s["scale"]), width=5)
            for m in range(0, 2501, 500):
                d.line([(gx - 16, _y(-m)), (gx + 16, _y(-m))], fill=A(WHITE, s["scale"]), width=5)
                if m in (1000, 2000):
                    tx(d, (gx + 28, _y(-m)), f"{m:,}m", 34, WHITE, s["scale"], "lm")
        tx(d, (800, 500), "？", 170, YEL, s["q"])
        tx(d, (1500, 560), "？", 170, YEL, s["q"])
    over(img, f)
    end(img, c, "概念図(高さは大きく強調)")
