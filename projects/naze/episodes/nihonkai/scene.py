"""日本海の回だけの絵: rift(日本を大陸へ戻す地図)・crust(陸と海の地面の断面)・fault(割れ目)・stone(石の中の磁石)・clock(40 度)。"""
from __future__ import annotations

import math
from functools import lru_cache, wraps

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from naze import stage as sg
from naze import kit
from naze.config import H, W
from naze.kit import _area, common_fx, draw_map, state  # noqa: F401  (draw_* は ep.py が拾う)

BOX = (120, 22, 152, 50)
# 西の板・東の板・北海道の輪郭(この中の陸だけを動かす)
PW = [(128.6, 30.8), (132.6, 30.8), (136.2, 33.2), (137.4, 34.4), (138.35, 34.6), (138.2, 36.0), (137.9, 37.1), (137.6, 37.9), (136.4, 37.7), (133.0, 36.6), (130.6, 34.9), (129.5, 34.1), (128.5, 32.8)]
PE = [(138.35, 34.6), (139.0, 34.3), (141.2, 34.6), (142.6, 39.0), (142.0, 41.2), (141.6, 41.56), (140.95, 41.6), (140.4, 41.3), (139.2, 40.0), (138.0, 38.4), (137.6, 37.9), (137.9, 37.1), (138.2, 36.0)]
PH = [(139.2, 41.6), (140.4, 41.32), (141.0, 41.62), (143.6, 41.6), (146, 43.2), (146, 44.4), (143.6, 44.6), (141.9, 45.65), (140.8, 45.5), (139.2, 42.6)]
# 大陸の側の岸と、日本の側の岸(あいだを、閉じたとき陸で埋める)
COAST = [(129.2, 35.3), (129.5, 36.5), (129.4, 37.1), (128.4, 38.4), (127.6, 39.5), (129.7, 40.9), (130.7, 42.3), (132.3, 43.2), (134.0, 43.0), (135.6, 44.2), (137.5, 46.0)]
EDGE = [("w", (129.6, 33.4)), ("w", (130.9, 34.3)), ("w", (132.6, 35.3)), ("w", (135.2, 35.6)), ("w", (136.4, 36.6)), ("w", (137.6, 36.9)), ("e", (138.8, 37.8)), ("e", (139.9, 39.4)), ("e", (140.0, 40.6)), ("h", (140.1, 42.0)), ("h", (141.5, 43.6)), ("h", (141.8, 45.3))]
PIV = dict(w=(129.0, 34.0), e=(146.0, 44.0), h=(143.0, 43.0))
ROT = dict(w=40.0, e=-26.0, h=-6.0)                    # 閉じるときに回す角度(反時計回りが +)
SLIDE = dict(w=(-35, 95), e=(-60, 135), h=(-250, 90))     # 閉じるときにずらす km。e・h の量は見せるための概念図


@numba.njit(cache=True)
def _mix(out, col, al):
    """out を col へ al だけ寄せる(その場で書きかえる)。"""
    for i in range(out.shape[0]):
        for j in range(out.shape[1]):
            k = al[i, j]
            if k > 0.002:
                for n in range(3):
                    out[i, j, n] += (col[i % col.shape[0], j % col.shape[1], n] - out[i, j, n]) * k


def _c(*rgb):
    return np.array([[rgb]], np.float32)


_LAST = {}


def still(name, s, f):
    """同じ状態の絵は描き直さない(動いていない場面が多い)。"""
    k = tuple(s.values())
    if _LAST.get(name, (None,))[0] != k:
        _LAST[name] = (k, f())
    return Image.fromarray(_LAST[name][1])


def rgb_draw(f):
    """RGB の上で描く(RGBA の絵に半透明で描くと、混ざらずに穴が開く)。"""
    @wraps(f)
    def g(img, t, c):
        a = Image.new("RGB", img.size)
        f(a, t, c)
        img.paste(a, (0, 0))
    return g


def _km(lon, lat):
    return _grid()[0].geo(lon, lat)


@lru_cache(maxsize=1)
def _grid():
    return _area(BOX, ())


@lru_cache(maxsize=1)
def _layers():
    g, _ = _grid()
    e = g.e
    h, w = e.shape
    land = cv2.GaussianBlur((e > 0).astype(np.float32), (0, 0), 1.0)
    sh = np.clip(1 + (cv2.Sobel(e, cv2.CV_32F, 1, 0, ksize=3) + cv2.Sobel(e, cv2.CV_32F, 0, 1, ksize=3)) * 0.0011, 0.6, 1.4)[..., None]
    rgb = np.clip(g.rgb.astype(np.float32) * sh, 0, 255)
    k = np.clip(-cv2.GaussianBlur(e, (0, 0), 4) / 3800, 0, 1)[..., None] ** 0.55
    sea = np.array([74, 150, 178], np.float32) * (1 - k) + np.array([14, 48, 96], np.float32) * k
    deep = np.array([30, 78, 128], np.float32)

    def poly(p):
        m = np.zeros((h, w), np.uint8)
        cv2.fillPoly(m, [np.array([((a - BOX[0]) / (BOX[2] - BOX[0]) * w, (BOX[3] - b) / (BOX[3] - BOX[1]) * h) for a, b in p], np.int32)], 1)
        return m.astype(np.float32)
    mk = dict(w=poly(PW) * land, e=poly(PE) * land, h=poly(PH) * land)
    gone = np.clip(cv2.GaussianBlur(sum(mk.values()), (0, 0), 1.5) * 1.6, 0, 1)
    base = rgb * land[..., None] + sea * (1 - land[..., None])
    hole = np.clip(cv2.GaussianBlur((gone > 0.2).astype(np.float32), (0, 0), 3) * 2, 0, 1)[..., None]
    base = base * (1 - hole) + deep * hole
    tex = np.array([84, 108, 58], np.float32)
    return base, rgb, mk, tex


class RView:
    def __init__(self, s):
        self.s, self.k = s, W / s["w"]
        self.cx, self.cy = _km(s["x"], s["y"])

    def u(self, p):
        return self.s["u"] if p == "h" else self.s["u"] * self.s["u" + p]

    def move(self, p, lon, lat):
        """板 p の上の点 → いまの km。"""
        q = 1 - self.u(p)
        sl = 1 - self.s["slide"] if self.s["u"] < 1 else 0
        a = math.radians(ROT[p] * q)
        px, py = _km(*PIV[p])
        x, y = _km(lon, lat)
        dx, dy = x - px, y - py
        return (px + dx * math.cos(a) - dy * math.sin(a) + SLIDE[p][0] * min(q, 1) * sl,
                py + dx * math.sin(a) + dy * math.cos(a) + SLIDE[p][1] * min(q, 1) * sl)

    def scr(self, x, y):
        return W / 2 + (x - self.cx) * self.k, H * 0.46 - (y - self.cy) * self.k

    def px(self, lon, lat, up=0.0):
        return self.scr(*_km(lon, lat))


@lru_cache(maxsize=1)
def _mud():
    n = cv2.GaussianBlur(np.random.default_rng(3).random((H, W)).astype(np.float32), (0, 0), 9)
    return _layers()[3] * (1 + 0.10 * ((n - n.mean()) / (n.std() + 1e-6)))[..., None].astype(np.float32)


RIFT0 = dict(x=135.2, y=37.2, w=2350, u=1.0, uw=1.0, ue=1.0, slide=0.0, hi=0.0, west=0.0, east=0.0, arrows=0.0, gap=0.0, isles=0.0, kyoto=0.0, crack=0.0, ring=0.0, dim=0.0)


def rift(s):
    base, rgb, mk, tex = _layers()
    g, _ = _grid()
    v = RView(s)
    sc = v.k * g.rx / 1000
    sy = v.k * g.ry / 1000
    ox, oy = v.scr(0, g.box[3] / 1000)
    A = np.float32([[sc, 0, ox], [0, sy, oy]])
    out = cv2.warpAffine(base, A, (W, H), flags=cv2.INTER_AREA if sc < 1 else cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    op = (v.u("w") + v.u("e")) / 2
    fill = np.zeros((H, W), np.uint8)
    pts = [v.px(*p) for p in COAST] + [v.scr(*v.move(p, *q)) for p, q in reversed(EDGE)]
    cv2.fillPoly(fill, [np.array(pts, np.int32)], 255)
    f = cv2.GaussianBlur(fill, (0, 0), 7).astype(np.float32) / 255
    # 閉じている: 陸の色 → 裂けて浅い海 → いまの海
    a = f * float(np.clip(1.25 - op * 1.7, 0, 1))
    _mix(out, _mud(), a)
    if s["gap"] > 0.01:
        _mix(out, _c(255, 170, 70), f * np.float32(0.45 * s["gap"]))
    for p in ("h", "e", "w"):
        x0, y0 = v.scr(*v.move(p, BOX[0], BOX[3]))
        x1, y1 = v.scr(*v.move(p, BOX[2], BOX[3]))
        x2, y2 = v.scr(*v.move(p, BOX[0], BOX[1]))
        hh, ww = rgb.shape[:2]
        T = cv2.getAffineTransform(np.float32([[0, 0], [ww, 0], [0, hh]]), np.float32([[x0, y0], [x1, y1], [x2, y2]]))
        m = cv2.warpAffine(mk[p], T, (W, H))
        c = cv2.warpAffine(rgb, T, (W, H))
        tint = max(s["hi"] * 0.55, s["west"] * 0.6 if p == "w" else 0, s["east"] * 0.6 if p == "e" else 0)
        if tint > 0:
            _mix(c, _c(255, 190, 70) if p != "e" or s["east"] < 0.01 else _c(255, 130, 110), np.minimum(m * 9, 1) * np.float32(tint))
        edge = np.minimum(cv2.GaussianBlur(m, (0, 0), 3) * 2 * (1 - m), 1) * np.float32(0.5)
        _mix(out, _c(255, 255, 255), edge)
        _mix(out, c, m)
    return np.clip(out * np.float32(1 - 0.55 * s["dim"]), 0, 255).astype(np.uint8), v


def _arrow(d, x, y, ang, r, col, w=10):
    """ang 度: 0 が上(北)、時計回りが +。"""
    a = math.radians(ang)
    ux, uy = math.sin(a), -math.cos(a)
    tip = (x + ux * r, y + uy * r)
    d.line([(x - ux * r, y - uy * r), (tip[0] - ux * 18, tip[1] - uy * 18)], fill=(20, 20, 24, 200), width=w + 6)
    d.line([(x - ux * r, y - uy * r), (tip[0] - ux * 18, tip[1] - uy * 18)], fill=col, width=w)
    hw = w * 2.2
    b = (tip[0] - ux * 34, tip[1] - uy * 34)
    d.polygon([tip, (b[0] - uy * hw, b[1] + ux * hw), (b[0] + uy * hw, b[1] - ux * hw)], fill=col, outline=(20, 20, 24, 220))


@rgb_draw
def draw_rift(img, t, c):
    s = state(c, RIFT0)
    s["w"] *= 1 - 0.003 * min(c.t, 14)
    a, v = rift(s)
    c.view = v
    img.paste(Image.fromarray(sg.grade(a, 0.28)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    k = s["arrows"]
    if k > 0.01:
        for p, at, col in (("w", (133.6, 34.9), sg.YEL), ("w", (131.0, 33.0), sg.YEL), ("e", (140.3, 37.4), (255, 140, 120)), ("e", (140.8, 39.9), (255, 140, 120))):
            x, y = v.scr(*v.move(p, *at))
            _arrow(d, x, y, -ROT[p] * (1 - v.u(p)) + ROT[p], 62, col + (int(255 * k),))
    if s["isles"] > 0.01:
        for p, n in (((133.2, 36.2), "隠岐"), ((129.7, 33.8), "壱岐"), ((129.3, 34.4), "対馬")):
            x, y = v.px(*p)
            r = 22
            d.ellipse([x - r, y - r, x + r, y + r], outline=sg.YEL + (int(255 * s["isles"]),), width=5)
    if s["kyoto"] > 0.01:
        path = []
        for i in range(25):
            w2 = RView(dict(s, u=s["u"] * i / 24, slide=1))
            path.append(v.scr(*w2.move("w", 135.77, 35.0)))
        if s["u"] > 0.02:
            d.line(path, fill=sg.YEL + (255,), width=9)
        for q, col in ((path[0], sg.WHITE), (path[-1], sg.YEL)):
            d.ellipse([q[0] - 15, q[1] - 15, q[0] + 15, q[1] + 15], fill=col + (255,), outline=(20, 20, 24, 255), width=4)
    if s["crack"] > 0.01:
        for ln in ([(138.6, 38.0), (139.9, 37.2), (140.9, 36.4)], [(139.8, 39.6), (140.8, 39.2), (141.9, 39.0)]):
            d.line([v.scr(*v.move("e", *q)) for q in ln], fill=(255, 92, 72, int(255 * s["crack"])), width=8)
    c.seg["_credit"] = "概念図(高橋 2017・星 2018 をもとに作成)"
    common_fx(d, c)


# ---- 地面の断面 ----
# gap 0〜1 裂けて開いた幅・sink まん中の陸が沈む・water 海・thin 開いた底に海の地面・slab 沈む太平洋の板・back 沖へ下がる・pull 引く矢印・push 押す矢印・
# drill 0〜1 船からの管・ship 船・hi_c 陸の地面を塗る・hi_o 海の地面を塗る・wave 地震の波・rise 下から上がる熱い岩
CR0 = dict(gap=0.0, sink=0.0, water=1.0, slab=0.0, back=0.0, pull=0.0, push=0.0, drill=0.0, ship=0.0, hi_c=0.0, hi_o=0.0, wave=0.0, rise=0.0, dim=0.0, names=0.0, bank=0.0, sub=0.0, oil=0.0)
SEA_Y, CT = 400, 210                                             # 海面の y、陸の地面の厚さ


def _tx(h, w, col, seed, amp=0.16, sx=26, sy=5):
    n = cv2.GaussianBlur(np.random.default_rng(seed).random((h, w)).astype(np.float32), (0, 0), sigmaX=sx, sigmaY=sy)
    n = (n - n.mean()) / (n.std() + 1e-6)
    return np.clip(np.array(col, np.float32) * (1 + amp * n[..., None] * 0.6), 0, 255)


@lru_cache(maxsize=1)
def _crtex():
    return dict(land=_tx(H, W, (150, 116, 84), 1), oce=_tx(H, W, (66, 72, 84), 2), man=_tx(H, W, (132, 58, 40), 3, 0.2, 60, 14), slab=_tx(H, W, (58, 76, 92), 4))


def _crust(s, t):
    T = _crtex()
    xs = np.arange(W, dtype=np.float32)
    yy = np.arange(H, dtype=np.float32)[:, None]
    g = s["gap"]
    L, R = 960 - 400 * g, 960 + 270 * g - 130 * (1 - g) + 60 * s["back"]          # 裂け目の左右(いまの日本海の幅)
    JP = R + 330                                                                # 日本の太平洋側の端
    sg_ = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))  # noqa: E731
    hole = sg_(xs, L - 110, L + 70) * (1 - sg_(xs, R - 70, R + 110)) * min(g * 2.2, 1)       # 裂けた所
    bowl = sg_(xs, 520, 780) * (1 - sg_(xs, 1010, 1180)) * s["sink"]
    off = sg_(xs, JP - 30, JP + 170)                                             # 太平洋
    bump = 26 * np.sin(xs / 61) + 15 * np.sin(xs / 23 + 1)
    top = SEA_Y - 46 - bump * 0.7
    top = top * (1 - bowl) + (SEA_Y + 110 + bump * 0.3) * bowl
    top = top * (1 - hole) + (SEA_Y + 165 + bump * 0.15) * hole
    top = top * (1 - off) + (SEA_Y + 190 + bump * 0.1) * off
    th = CT * (1 - hole * 0.72) * (1 - off * 0.75)
    th = th * (1 - 0.15 * bowl)
    bot = np.maximum(top + th, top + 50)
    bk = np.exp(-((xs - 850) / 85) ** 4) * s["bank"]                               # 大和堆: 海のまん中に残った陸のかけら
    top = top - 95 * bk
    th = th + 100 * bk
    bot = np.maximum(top + th, top + 50)
    kind = np.clip(hole * (1 - bk) * 1.6 + off * 1.6 - 0.5, 0, 1)                             # 1 = 海の地面
    a = np.broadcast_to(np.linspace(0, 1, H)[:, None, None] * np.array([40, 60, 70]) + np.array([120, 160, 190]), (H, W, 3)).astype(np.float32).copy()
    sea = ((yy > SEA_Y) & (yy < top[None])).astype(np.float32)[..., None] * s["water"]
    dep = np.clip((yy - SEA_Y) / 220, 0, 1)[..., None]
    a = a * (1 - sea) + (np.array([60, 140, 176]) * (1 - dep) + np.array([14, 54, 100]) * dep) * sea
    cr = T["land"] * (1 - kind[None, :, None]) + T["oce"] * kind[None, :, None]
    cr = cr * (1 - 0.5 * s["hi_c"] * (1 - kind[None, :, None])) + np.array([255, 190, 80]) * 0.5 * s["hi_c"] * (1 - kind[None, :, None])
    cr = cr * (1 - 0.55 * s["hi_o"] * kind[None, :, None]) + np.array([90, 190, 255]) * 0.55 * s["hi_o"] * kind[None, :, None]
    man = T["man"]
    if s["rise"] > 0.01:
        mid = (L + R) / 2
        gl = np.exp(-((xs[None] - mid) / (170 + 60 * np.sin(t * 1.2))) ** 2 - ((yy - (SEA_Y + 330)) / 170) ** 2)[..., None] * s["rise"]
        man = man * (1 - 0.8 * gl) + np.array([255, 140, 50]) * 0.8 * gl
    a = np.where((yy >= bot[None])[..., None], man, a)
    mc = np.clip(yy - top[None] + 0.5, 0, 1) * np.clip(bot[None] - yy + 0.5, 0, 1)
    a = a * (1 - mc[..., None]) + cr * mc[..., None]
    grass = (np.clip(1 - np.abs(yy - top[None] - 5) / 9, 0, 1) * (top[None] < SEA_Y))[..., None]
    a = a * (1 - grass) + np.array([92, 132, 70]) * grass
    if s["slab"] > 0.01:                                                        # 太平洋の板が、日本の下へ曲がりこむ
        x0 = JP + 120 + 90 * s["back"]
        steep = 1.0 + 0.5 * s["back"]
        dy = np.where(xs < x0, (x0 - xs) * 0.2 * steep + ((x0 - xs) / 100) ** 2 * 10 * steep, 0)
        st = SEA_Y + 205 + dy
        m = (np.clip(yy - st[None], 0, 1) * np.clip(st[None] + 84 - yy, 0, 1))[..., None] * s["slab"]
        ph = np.roll(T["slab"], int(-t * 22), axis=1)
        a = a * (1 - m) + ph * m
    a *= 1 - 0.5 * s["dim"]
    return sg.grade(np.clip(a, 0, 255).astype(np.uint8), 0.25)


@rgb_draw
def draw_crust(img, t, c):
    s = state(c, CR0)
    q = {k: s[k] for k in ("gap", "sink", "water", "slab", "back", "hi_c", "hi_o", "rise", "dim", "bank")}
    if s["slab"] > 0.01 or s["rise"] > 0.01:
        q["t"] = int(t * 15)                                     # 流れる板と熱い岩だけは動かす(2 コマに 1 回)
    img.paste(still("crust", q, lambda: _crust(s, q.get("t", 0) / 15)), (0, 0))
    g = s["gap"]
    R = 960 + 270 * g - 130 * (1 - g) + 60 * s["back"]
    JP = R + 330
    d = ImageDraw.Draw(img, "RGBA")
    al = lambda k: int(255 * min(max(k, 0), 1))  # noqa: E731
    if s["wave"] > 0.01:
        for i in range(5):
            r = ((t * 170 + i * 150) % 750)
            d.arc([960 - r, SEA_Y - r, 960 + r, SEA_Y + r], 8, 172, fill=(255, 250, 220, int(150 * s["wave"] * (1 - r / 750))), width=5)
    if s["ship"] > 0.01:
        x, y = 890, SEA_Y + 4 * math.sin(t * 1.6)
        k = al(s["ship"])
        if s["drill"] > 0.01:
            d.line([(x, y - 40), (x, y - 40 + 390 * s["drill"])], fill=(235, 235, 240, k), width=6)
        d.polygon([(x - 130, y - 26), (x + 140, y - 26), (x + 112, y + 14), (x - 108, y + 14)], fill=(176, 52, 44, k))
        d.rectangle([x - 112, y - 64, x - 60, y - 26], fill=(240, 240, 236, k))
        for q in (-1, 1):
            d.line([(x + q * 26, y - 26), (x + q * 6, y - 170)], fill=(240, 240, 236, k), width=5)
        for j in range(4):
            d.line([(x - 26 + j * 5, y - 26 - j * 36), (x + 22 - j * 5, y - 62 - j * 36)], fill=(240, 240, 236, k), width=3)
    if s["oil"] > 0.01:
        x, y = 890, SEA_Y + 168
        d.ellipse([x - 120, y + 26, x + 130, y + 78], fill=(10, 9, 8, al(s["oil"])))
        for i in range(9):
            q = (t * 0.28 + i / 9) % 1
            d.ellipse([x + 22 * math.sin(i * 2 + t) - 11, y + 30 - 170 * q - 11, x + 22 * math.sin(i * 2 + t) + 11, y + 30 - 170 * q + 11], fill=(12, 10, 9, al(s["oil"] * (1 - q * 0.6))))
    if s["sub"] > 0.01:
        x, y = 1010, SEA_Y + 20 + 100 * s["sub"]
        d.polygon([(x - 40, y + 6), (x - 170, y - 4), (x - 160, y + 66)], fill=(255, 244, 190, 70))
        d.ellipse([x - 52, y - 24, x + 56, y + 26], fill=(245, 245, 240, 255), outline=(40, 50, 60, 255), width=3)
        d.rectangle([x - 12, y - 42, x + 22, y - 20], fill=(224, 84, 60, 255))
        d.ellipse([x - 46, y - 10, x - 22, y + 14], fill=(60, 130, 170, 255))
        d.polygon([(x + 48, y), (x + 80, y - 22), (x + 80, y + 22)], fill=(224, 84, 60, 255))
    if s["pull"] > 0.01:
        _arrow(d, JP - 150 + 14 * math.sin(t * 2), SEA_Y - 130, 90, 90, sg.YEL + (al(s["pull"]),), 14)
    if s["push"] > 0.01:
        o = 12 * math.sin(t * 2)
        _arrow(d, 330 + o, SEA_Y - 130, 90, 90, (255, 112, 72, al(s["push"])), 14)
        _arrow(d, 1640 - o, SEA_Y - 130, 270, 90, (255, 112, 72, al(s["push"])), 14)
    if s["names"] > 0.01:
        f = sg.F("YuGothB.ttc", 42)
        for n, x in (("大陸", 260), ("日本", (R + JP) / 2 + 40)):
            sg.stext(d, (x, SEA_Y + 60), n, f, sg.WHITE + (al(s["names"]),), anchor="mm", reg="label")
    c.seg["_credit"] = "概念図(縦の長さは大きくしてある)"
    common_fx(d, c)


# ---- 割れ目 ----
FA0 = dict(drop=0.0, cracks=0.0, water=0.0, push=0.0, pull=0.0, hi=0.0, dim=0.0)


@rgb_draw
def draw_fault(img, t, c):
    """斜めの割れ目 3 本。drop + で間の地面がずり落ち、- で持ち上がる。"""
    s = state(c, FA0)
    S = 2
    a = sg.dark_bg((104, 140, 168))
    a = cv2.resize(a, (W * S, H * S))
    cols = [(112, 140, 80), (176, 140, 98), (148, 110, 78), (190, 158, 118), (124, 94, 74), (100, 76, 66)]
    y0, hs = 380, [18, 80, 90, 74, 110, 420]
    cut = [430, 880, 1330]                                   # 地表での割れ目の x。下へ行くほど右へ(右側が上の壁)
    slope = 0.62
    dr = s["drop"]
    off = [0, 78 * dr, 156 * dr, 234 * dr] if dr >= 0 else [0, 60 * dr, 120 * dr, 180 * dr]
    sea = y0 + 10
    if s["water"] > 0.01:
        cv2.rectangle(a, (0, sea * S), (W * S, H * S), tuple(int(v) for v in np.array([40, 110, 156]) * s["water"] + np.array([104, 140, 168]) * (1 - s["water"])), -1)
    edge = [-400] + cut + [W + 900]
    for i in range(4):
        oy = off[i]
        sx = oy * slope
        y = y0 + oy
        for h, col in zip(hs, cols):
            def X(e, yy, e0=edge):
                return e0[e] + (yy - y0) * slope if 0 < e < 4 else e0[e]
            q = [(X(i, y), y), (X(i + 1, y), y), (X(i + 1, y + h), y + h), (X(i, y + h), y + h)]
            cv2.fillPoly(a, [np.array([(int(px * S), int(py * S)) for px, py in q], np.int32)], tuple(int(v) for v in col), cv2.LINE_AA)
            y += h
        del sx
    k = max(s["cracks"], s["hi"])
    a = cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)
    yy = np.arange(H)[:, None, None]
    a *= np.where(yy > y0 + (8 if dr >= 0 else 190 * dr), _crtex()["land"].mean(-1, keepdims=True) / 117, 1)
    img.paste(Image.fromarray(sg.grade(np.clip(a * (1 - 0.5 * s["dim"]), 0, 255).astype(np.uint8), 0.25)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if k > 0.01:
        col = tuple(int(x * (1 - s["hi"]) + y * s["hi"]) for x, y in zip((24, 18, 16), (255, 80, 56)))
        for i, x in enumerate(cut):
            ya = y0 + min(off[i], off[i + 1])
            d.line([(x + (ya - y0) * slope, ya), (x + (H - y0) * slope * k, y0 + (H - y0) * k)], fill=col + (255,), width=int(7 + 5 * s["hi"]))
    o = 12 * math.sin(t * 2)
    for key, a1, a2, col in (("pull", 270, 90, sg.YEL), ("push", 90, 270, (255, 112, 72))):
        if s[key] > 0.01:
            _arrow(d, 250 + o, 230, a1, 100, col + (int(255 * s[key]),), 16)
            _arrow(d, 1670 - o, 230, a2, 100, col + (int(255 * s[key]),), 16)
    c.seg["_credit"] = "概念図"
    common_fx(d, c)


# ---- 石の中の磁石 ----
ST0 = dict(hot=0.0, align=0.0, flip=0.0, grain=1.0, lock=0.0)


@rgb_draw
def draw_stone(img, t, c):
    s = state(c, ST0)
    T = _crtex()["oce"]
    h = s["hot"]
    a = lambda: T * 1.25 * (1 - h) + np.array([206, 74, 26], np.float32) * (0.75 + 0.35 * (T.mean(-1, keepdims=True) / 74 - 0.7)) * h
    img.paste(still("stone", dict(h=h), lambda: sg.grade(np.clip(a(), 0, 255).astype(np.uint8), 0.45)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rng = np.random.default_rng(5)
    for j in range(4):
        for i in range(8):
            x = 190 + i * 192 + rng.uniform(-34, 34)
            y = 190 + j * 168 + rng.uniform(-26, 26)
            a0, sp = rng.uniform(0, 360), rng.uniform(40, 110)
            ra = a0 + (t * sp if h > 0.5 else 0) + 30 * math.sin(t * 2 + i) * h
            ra = (ra + 180) % 360 - 180
            goal = 180 * s["flip"]
            ang = ra * (1 - s["align"]) + goal * s["align"] + 2 * math.sin(t * 3 + i + j) * (1 - s["lock"])
            _arrow(d, x, y, ang, 44, (255, 236, 190, int(255 * s["grain"])), 9)
    if s["align"] > 0.5:
        k = (s["align"] - 0.5) * 2
        _arrow(d, 1800, 250, 0, 70, (255, 92, 72, int(255 * k)), 14)
        sg.stext(d, (1800, 350), "いまの北", sg.F("YuGothB.ttc", 36), sg.WHITE + (int(255 * k),), anchor="mm")
    c.seg["_credit"] = "概念図"
    common_fx(d, c)


@rgb_draw
def draw_clock(img, t, c):
    """短い針が 40 度(1 時間 20 分ぶん)進む。"""
    s = state(c, dict(a=0.0))
    img.paste(Image.fromarray(sg.grade(sg.dark_bg((30, 40, 58)), 0.3)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    X, Y, R = 700, 470, 320
    d.ellipse([X - R, Y - R, X + R, Y + R], fill=(246, 242, 232, 255), outline=(60, 60, 70, 255), width=14)
    for i in range(12):
        q = math.radians(i * 30)
        d.line([(X + math.sin(q) * 270, Y - math.cos(q) * 270), (X + math.sin(q) * 298, Y - math.cos(q) * 298)], fill=(50, 50, 60, 255), width=10)
    ang = 40 * s["a"]
    if ang > 1:
        d.pieslice([X - 215, Y - 215, X + 215, Y + 215], -90, -90 + ang, fill=(255, 190, 70, 190))
    q = math.radians(ang)
    d.line([(X, Y), (X + math.sin(q) * 210, Y - math.cos(q) * 210)], fill=(30, 30, 38, 255), width=22)
    d.ellipse([X - 20, Y - 20, X + 20, Y + 20], fill=(30, 30, 38, 255))
    common_fx(d, c)


# ---- 7 個の石 ----
@rgb_draw
def draw_seven(img, t, c):
    """しんかい2000 が拾った 7 個。3 個は泥岩、4 個は陸の溶岩(four で塗る)。"""
    s = state(c, dict(four=0.0))
    img.paste(Image.fromarray(sg.grade(sg.dark_bg((40, 54, 70)), 0.3)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rng = np.random.default_rng(11)
    for i in range(7):
        k = min(max((t - 0.12 * i) / 0.4, 0), 1) if not c.seg["scene"].get("st", {}).get("four") else 1
        x, y = (360 + i * 400, 370) if i < 4 else (560 + (i - 4) * 400, 640)
        y -= 40 * (1 - k)
        lava = i < 4
        col = np.array((104, 96, 100) if lava else (150, 130, 106), float)
        col = col * (1 - 0.6 * s["four"]) + (np.array((255, 170, 70)) if lava else np.array((60, 64, 72))) * 0.6 * s["four"]
        pts = [(x + math.cos(a) * 125 * q, y + math.sin(a) * 92 * q) for a, q in zip(np.linspace(0, 2 * math.pi, 11)[:-1], rng.uniform(0.82, 1.08, 10))]
        d.polygon([(a + 10, b + 14) for a, b in pts], fill=(0, 0, 0, int(110 * k)))
        d.polygon(pts, fill=tuple(int(v) for v in col) + (int(255 * k),), outline=(20, 20, 24, int(255 * k)), width=5)
        d.polygon([((a - x) * 0.55 + x - 22, (b - y) * 0.45 + y - 24) for a, b in pts], fill=tuple(int(min(v * 1.22, 255)) for v in col) + (int(200 * k),))
    c.seg["_credit"] = "概念図(石の形は実物と違う)"
    common_fx(d, c)


# ---- 水あめと粉 ----
@rgb_draw
def draw_syrup(img, t, c):
    """水あめに浮かべた粉の膜が、流れ(flow 0→1)で本体から離れ、あいだにかけらが並ぶ。"""
    s = state(c, dict(flow=0.0, powder=1.0, dim=0.0))
    img.paste(Image.fromarray(sg.grade(sg.dark_bg((70, 50, 38)), 0.3)), (0, 0))
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.rounded_rectangle([250, 230, 1670, 830], 46, fill=(224, 226, 222, 255))
    d.rounded_rectangle([276, 254, 1644, 806], 34, fill=(214, 146, 44, 255))
    f = s["flow"]
    for i in range(12):                                         # 流れの筋
        y = 290 + i * 43
        x = 300 + ((t * 60 * (0.3 + f) + i * 137) % 1200)
        d.line([(x, y), (min(x + 130, 1620), y)], fill=(240, 184, 90, 130), width=6)
    pw = tuple(int(a + (b - a) * s["powder"]) for a, b in zip((214, 146, 44), (250, 248, 240))) + (255,)
    rng = np.random.default_rng(4)
    jag = rng.uniform(-26, 26, 15)
    ys = np.linspace(282, 778, 15)
    d.polygon([(300, 282)] + [(600 + j, y) for j, y in zip(jag, ys)] + [(300, 778)], fill=pw)
    X = 600 + 620 * f
    d.polygon([(X + j, y) for j, y in zip(jag, ys)] + [(X + 250 + j * 0.8, y) for j, y in zip(jag[::-1], ys[::-1])], fill=pw)
    for i in range(16):                                         # 取り残されたかけら
        u = rng.uniform(0.18, 0.62)
        y, q = 300 + i * 30, rng.uniform(16, 34)
        x = 600 + 620 * f * u
        if f > 0.12:
            d.polygon([(x + math.cos(a) * q * m_, y + math.sin(a) * q * 0.8 * m_) for a, m_ in zip(np.linspace(0, 6.28, 8)[:-1], rng.uniform(0.7, 1.2, 7))], fill=pw)
        else:
            rng.uniform(0.7, 1.2, 7)
    img.paste(lay, (0, 0), lay)
    d = ImageDraw.Draw(img, "RGBA")
    if s["dim"] > 0.01:
        d.rectangle([0, 0, W, H], fill=(0, 0, 0, int(150 * s["dim"])))
    c.seg["_credit"] = "概念図(泊 2010 の説明をもとに作成)"
    common_fx(d, c)


# ---- 沼から深い海へ ----
@rgb_draw
def draw_swamp(img, t, c):
    """deep 0 マングローブの沼 → 1 深い海。地面が沈み、上に泥がたまっていく。"""
    s = state(c, dict(deep=0.0, shell=0.0, clam=0.0))
    q = s["deep"]
    xs = np.arange(W, dtype=np.float32)
    yy = np.arange(H, dtype=np.float32)[:, None]
    sea = 400
    g0 = sea + 26 + 12 * np.sin(xs / 90) - np.clip(520 - xs, 0, 520) * 0.5 * (1 - 0.35 * q) + 300 * q * np.clip((xs - 150) / 500, 0, 1)
    mud = 120 * q * np.clip((xs - 420) / 400, 0, 1)
    top = g0 - mud
    a = np.broadcast_to(np.array([150, 186, 200], np.float32), (H, W, 3)).copy()
    dep = np.clip((yy - sea) / 340, 0, 1)[..., None]
    a = np.where((yy > sea)[..., None], np.array([84, 150, 150]) * (1 - dep) + np.array([14, 44, 88]) * dep, a)
    T = _crtex()
    a = np.where((yy > top[None])[..., None], T["oce"] * 1.3, a)
    a = np.where((yy > g0[None])[..., None], T["land"], a)
    a = np.where((yy > g0[None] + 130)[..., None], T["land"] * 0.72, a)
    img.paste(Image.fromarray(sg.grade(np.clip(a, 0, 255).astype(np.uint8), 0.25)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    tr = max(0.0, 1 - q * 2.2)
    for i, x in enumerate(range(620, 1860, 170)):
        if tr <= 0.02:
            break
        y, A = float(g0[x]), int(255 * tr)
        b = y - 84
        for o in (-46, -24, 0, 24, 46):                              # 支柱根
            d.line([(x, b), (x + o * 0.8, b + 40), (x + o, y + 6)], fill=(92, 62, 44, A), width=8)
        d.line([(x, b), (x + 6, b - 110)], fill=(92, 62, 44, A), width=15)
        for ox, oy, r in ((-46, -130, 58), (40, -140, 62), (0, -182, 62)):
            w2 = 4 * math.sin(t * 1.3 + i)
            d.ellipse([x + ox - r + w2, b + oy - r * 0.7, x + ox + r + w2, b + oy + r * 0.7], fill=(58, 112, 58, A))
    rng = np.random.default_rng(8)
    for i in range(14):                                              # 沼の貝(巻き貝)は下の層
        x = int(560 + i * 95 + rng.uniform(-20, 20))
        y = float(g0[min(x, W - 1)]) + 62 + rng.uniform(-18, 18)
        A = int(255 * s["shell"])
        d.polygon([(x - 34, y + 13), (x + 34, y), (x - 34, y - 13)], fill=(255, 222, 150, A), outline=(70, 46, 30, A))
        for j in range(3):
            d.line([(x - 20 + j * 16, y - 11 + j * 3), (x - 20 + j * 16, y + 11 - j * 3)], fill=(120, 84, 50, A), width=3)
    for i in range(9):                                               # 深い海の貝(二枚貝)は上の層
        x = int(860 + i * 112)
        y = float(top[min(x, W - 1)]) + 60 + 14 * math.sin(i * 2.1)
        A = int(255 * s["clam"])
        d.pieslice([x - 28, y - 24, x + 28, y + 24], 180, 360, fill=(210, 236, 255, A), outline=(40, 60, 80, A), width=3)
    c.seg["_credit"] = "概念図(柳沢 1999 をもとに作成)"
    common_fx(d, c)


def draw_hypo(img, t, c):
    kit.draw_hypo(img, t, c)
    c.seg["_credit"] = "概念図"
