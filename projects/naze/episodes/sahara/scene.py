"""サハラの回だけの絵。sahara(砂漠を緑にして湖を入れる地図)・figure(岩の絵の実物の写真)と、骨・手形・谷・地球の道などの図。"""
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
from naze.kit import _area, common_fx, draw_hypo, state  # noqa: F401  (draw_* は ep.py が拾う)

D = Path(__file__).parent
BOX = (-22, -2, 52, 40)
GILF = (24.2, 22.4, 27.4, 24.6)
SITE, TAKA, GOBERO = (25.23, 23.60), (10.5, 24.5), (9.55, 17.1)
LAKE_Z = 325
TEAL, RED, OCHRE, GREEN, GREY = (92, 196, 226), (255, 92, 72), (122, 44, 36), (126, 178, 84), (150, 156, 168)
_LAST = {}


def still(name, s, f):
    """同じ状態の絵は描き直さない。"""
    k = tuple(s.values())
    if _LAST.get(name, (None,))[0] != k:
        _LAST[name] = (k, f())
    return _LAST[name][1]


@lru_cache(maxsize=1)
def _tone():
    """台地の地図の明るさを直す(kit の 1.7 倍だと砂漠が白く飛ぶ)。"""
    g = _area(GILF, ())[0]
    a = cv2.resize(wm.bluemarble(GILF, 2600 / (GILF[2] - GILF[0])), g.rgb.shape[1::-1]).astype(np.float32)
    g.rgb = np.clip(a * np.array([1.06, 1.0, 0.92], np.float32), 0, 255).astype(np.uint8)


def draw_map(img, t, c):
    _tone()
    kit.draw_map(img, t, c)


def rgb_draw(f):
    """RGB の上で描く(RGBA に半透明で描くと穴が開く)。"""
    @wraps(f)
    def g(img, t, c):
        a = Image.new("RGB", img.size)
        f(a, t, c)
        img.paste(a, (0, 0))
    return g


def A(col, a):
    return tuple(col) + (int(255 * min(max(a, 0), 1)),)


def tx(d, xy, s, size=40, col=sg.WHITE, a=1.0, anchor="mm"):
    if a > 0.01:
        sg.stext(d, xy, s, sg.F("YuGothB.ttc", size), A(col, a), anchor=anchor)


def arrow(d, p, q, col, w=10, a=1.0):
    if a > 0.01:
        d.line([p, q], fill=A(col, a), width=w)
        sg.arrow_head(d, p, q, A(col, a), 34)


@lru_cache(maxsize=None)
def noise(sig, seed):
    n = cv2.GaussianBlur(np.random.default_rng(seed).random((H, W)).astype(np.float32), (0, 0), sig)
    return (n - n.mean()) / (n.std() + 1e-6)


@lru_cache(maxsize=None)
def bg(kind):
    if kind == "night":
        return sg.grade(sg.dark_bg((26, 36, 54)), 0.3)
    col, k = dict(rock=((196, 146, 98), 0.09), sand=((206, 172, 118), 0.05))[kind]
    n = noise(40, 1) * 0.5 + noise(3, 2) * 0.5 + noise(1, 3) * 0.4
    return sg.grade(np.clip(np.array(col, np.float32) * (1 + k * n[..., None]), 0, 255).astype(np.uint8), 0.35)


@lru_cache(maxsize=1)
def _sky():
    return sg.grade(kit._tex()[3].astype(np.uint8), 0.25)


def start(img, kind):
    img.paste(Image.fromarray(_sky() if kind == "sky" else bg(kind)), (0, 0))
    return ImageDraw.Draw(img, "RGBA")


def end(d, c, credit="概念図"):
    c.seg["_credit"] = credit
    common_fx(d, c)


# ---- 地図 ----
def _ll(g, lon, lat):
    h, w = g.e.shape
    return (lon - BOX[0]) / (BOX[2] - BOX[0]) * w, (BOX[3] - lat) / (BOX[3] - BOX[1]) * h


@lru_cache(maxsize=1)
def _layers():
    g, _ = _area(BOX, ())
    e = g.e.astype(np.float32)
    h, w = e.shape
    sh = np.clip(1 + (cv2.Sobel(e, cv2.CV_32F, 1, 0, ksize=3) + cv2.Sobel(e, cv2.CV_32F, 0, 1, ksize=3)) * 0.0007, 0.65, 1.35)[..., None]
    land = cv2.GaussianBlur((e > 0).astype(np.float32), (0, 0), 1.0)
    rgb = cv2.resize(wm.bluemarble(BOX, 2600 / (BOX[2] - BOX[0])), (w, h)).astype(np.float32)      # kit の明るさ(1.7 倍)だと砂漠が白く飛ぶ
    rgb = np.clip(rgb * np.array([1.06, 1.0, 0.92], np.float32) * sh, 0, 255)
    sea = np.array([22, 66, 104], np.float32)
    base = rgb * land[..., None] + sea * (1 - land[..., None])
    n = cv2.GaussianBlur(np.random.default_rng(4).random((h, w)).astype(np.float32), (0, 0), 5)
    n = (n - n.mean()) / n.std()
    green = np.clip(np.array([92, 124, 54], np.float32) * (sh ** 1.3) * (1 + 0.10 * n[..., None]), 0, 255)
    # 湖: 標高 325m 以下で、ボデレの低い所とつながっている範囲
    lab = cv2.connectedComponents((e < LAKE_Z).astype(np.uint8), connectivity=4)[1]
    x, y = _ll(g, 17.0, 17.0)
    m = (lab == lab[int(y), int(x)]).astype(np.uint8)
    cs = [c for c in cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0] if len(c) > 300]
    lk = np.where(cv2.dilate(m, np.ones((3, 3), np.uint8)) > 0, e, 9999).astype(np.float32)
    # 緑の濃さ: 東サハラ(エジプト)は雨が少なかったので薄くする
    lo = np.linspace(BOX[0], BOX[2], w, dtype=np.float32)[None, :]
    la = np.linspace(BOX[3], BOX[1], h, dtype=np.float32)[:, None]
    dry = 1 - 0.62 / (1 + np.exp(-(lo - 21) / 1.5)) / (1 + np.exp(-(la - 20.5) / 1.0))
    dens = (land * np.clip(0.82 + 0.10 * n, 0, 1) * dry * (la < 36)).astype(np.float32)
    front = (la + 0.7 * n).astype(np.float32)                 # 緑の北のはしを、でこぼこにする
    return g, base.astype(np.uint8), green.astype(np.uint8), np.dstack([lk, dens, front]), [c[:, 0, :].astype(np.float32) for c in cs]


@numba.njit(cache=True)
def _blend(base, green, q, lim, level, fill, warm, k0, pal):
    h, w = base.shape[0], base.shape[1]
    out = np.empty((h, w, 3), np.uint8)
    for i in range(h):
        for j in range(w):
            g = min(max((lim - q[i, j, 2]) / 3.0 + 0.5, 0.0), 1.0) * q[i, j, 1]
            u = min(max((level - q[i, j, 0]) / 4.0, 0.0), 1.0) * fill
            dp = min(max((level - q[i, j, 0]) / 150.0, 0.0), 1.0)
            for n in range(3):
                v = base[i, j, n] * (1 - g) + green[i, j, n] * g
                v = v * (1 - u) + (pal[0, n] * (1 - dp) + pal[1, n] * dp) * u
                v = v * (1 - 0.35 * warm) + pal[2, n] * 0.35 * warm
                out[i, j, n] = int(min(max(v * k0, 0.0), 255.0))
    return out


PAL = np.array([(70, 156, 188), (18, 74, 132), (255, 190, 90)], np.float32)      # 浅い水・深い水・日ざし


class View:
    def __init__(self, s):
        self.s, self.g = s, _layers()[0]
        self.geo = self.g.geo
        self.k = W / s["w"]
        self.cx, self.cy = self.km(s["x"], s["y"])

    def km(self, lon, lat):
        return self.geo(lon, lat)

    def px(self, lon, lat, up=0.0):
        x, y = self.km(lon, lat)
        return W / 2 + (x - self.cx) * self.k, H * 0.46 - (y - self.cy) * self.k


SA0 = dict(x=15.0, y=20.5, w=5600, wet=0.0, fill=0.0, south=0.0, sun=0.0, dim=0.0)
MARK = dict(taka=("タカルコリ", TAKA), gobero=("ゴベロ", GOBERO), yoa=("ヨーア湖", (20.5, 19.05)), bakht=("ワディ・バフト", (26.3, 23.2)), second=("獣のいる岩かげ", (25.17, 23.67)), nile=("ナイル川", (32.6, 25.8)), pyramid=("ピラミッド", (31.13, 29.98)), now=("いまのチャド湖", (14.1, 13.1)))
LINES = dict(shore=0, japan=0, measure=0, rivers=0, walk=0, monsoon=0, pond=0)


def _path(v, pts, k, col, d, w=8):
    """lon/lat の線を k まで伸ばして、矢の先を付ける。"""
    q = [v.px(*p) for p in pts]
    if len(q) == 2:
        q[1] = (q[0][0] + (q[1][0] - q[0][0]) * k, q[0][1] + (q[1][1] - q[0][1]) * k)
    else:
        q = q[:max(2, int(len(q) * k + 0.999))]
    d.line(q, fill=A((20, 20, 24), 0.7), width=w + 6)
    d.line(q, fill=A(col, 1), width=w)
    if k > 0.1:
        sg.arrow_head(d, q[-2], q[-1], A(col, 1), 30)


@rgb_draw
def draw_sahara(img, t, c):
    s = state(c, dict(SA0, **{k: 0.0 for k in MARK}, **{k: 0.0 for k in LINES}))
    s["w"] *= 1 - 0.0035 * min(c.t, 14)
    g, base, green, q, cs = _layers()
    v = c.view = View(s)
    sc, sy = v.k * g.rx / 1000, v.k * g.ry / 1000
    x0, y0 = v.px(BOX[0], BOX[3])

    def paint():
        M = np.float32([[sc, 0, x0], [0, sy, y0]])
        f = cv2.INTER_AREA if sc < 1 else cv2.INTER_LINEAR
        b, gr, qq = (cv2.warpAffine(a, M, (W, H), flags=f, borderMode=cv2.BORDER_REPLICATE) for a in (base, green, q))
        lim = 9 + 25 * s["wet"] - 14 * s["south"] * (s["wet"] > 0)
        a = _blend(b, gr, qq, float(lim), float(170 + (LAKE_Z - 170) * s["fill"] ** 0.6), float(min(s["fill"] * 8, 1)), float(s["sun"]), float(1 - 0.6 * s["dim"]), PAL)
        return sg.grade(a, 0.26)
    img.paste(Image.fromarray(still("sahara", {k: round(s[k], 5) for k in SA0}, paint)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["shore"] > 0.01:
        for ct in cs:
            p = ct[: max(2, int(len(ct) * s["shore"]))]
            d.line([(x0 + a * sc, y0 + b * sy) for a, b in p], fill=A(sg.YEL, 1), width=6)
    if s["japan"] > 0.01:                                     # 日本を同じ縮尺で、湖の横に置く
        ax, ay = v.px(28.5, 13.5)
        lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
        e = ImageDraw.Draw(lay)
        for k, rr in wm.provinces().items():
            if k.startswith("JPN:"):
                for r in rr:
                    if len(r) > 20 and r[0][1] > 30:
                        e.polygon([(ax + (p[0] - 137) * 111.32 * math.cos(math.radians(37)) * v.k, ay - (p[1] - 37) * 110.95 * v.k) for p in r], fill=A((255, 150, 90), 0.92 * s["japan"]))
        img.paste(lay, (0, 0), lay)
        d = ImageDraw.Draw(img, "RGBA")
        tx(d, (ax - 70, ay - 150), "日本（同じ縮尺）", 40, sg.WHITE, s["japan"])
    if s["rivers"] > 0.01:
        for p in ([(9.2, 23.2), (9.7, 24.2), (10.2, 25.0), (10.3, 26.0)], [(7.5, 24.5), (6.5, 22.5), (5.8, 20.5), (5.2, 18.0), (4.5, 16.0)], [(12.5, 23.0), (13.2, 21.0), (14.5, 19.4), (16.0, 18.2)]):
            p = np.array(p)
            u = np.linspace(0, len(p) - 1, 30)
            _path(v, list(zip(np.interp(u, range(len(p)), p[:, 0]), np.interp(u, range(len(p)), p[:, 1]))), s["rivers"], TEAL, d, 10)
    if s["pond"] > 0.01:
        x, y = v.px(25.7, 22.2)
        r = 130 * s["pond"]
        d.ellipse([x - r * 1.5, y - r * 0.7, x + r * 1.5, y + r * 0.7], fill=A(TEAL, 0.85))
        tx(d, (x, y), "湖？", 54, sg.WHITE, s["pond"])
    if s["measure"] > 0.01:
        _path(v, [SITE, (19.48, 18.03)], s["measure"], sg.YEL, d, 8)
    if s["walk"] > 0.01:
        for a, b in (((25.5, 24.0), (31.8, 25.8)), ((25.0, 22.5), (25.0, 17.5)), ((13, 23), (13.2, 18.5))):
            _path(v, [a, b], s["walk"], (255, 214, 120), d, 8)
    if s["monsoon"] > 0.01:
        for x, y in ((-8, 3), (0, 1.5), (8, 1), (16, 4)):
            _path(v, [(x, y), (x + 6, y + 17)], s["monsoon"], TEAL, d, 16)
    for n, (name, ll) in MARK.items():
        if s[n] > 0.01:
            x, y = v.px(*ll)
            up = (200 if n in ("bakht", "second") else 100) * s[n]
            d.ellipse([x - 12, y - 8, x + 12, y + 8], fill=A(sg.YEL, s[n]))
            d.line([(x, y), (x, y - up)], fill=A(sg.YEL, s[n]), width=4)
            tx(d, (x, y - up - 26), name, 38, sg.YEL, s[n])
    end(d, c, "地図: NASA Blue Marble・標高: Terrain Tiles ／ 緑の範囲は概念図" if s["wet"] > 0.02 else "地図: NASA Blue Marble・標高: Terrain Tiles")


# ---- 岩の絵(実物の写真) ----
PH = dict(one="WadiSuraSingleSwimmer.jpg", many="WadiSuraSwimmers.jpg", people="WadiSuraHumans.jpg", hand="WadiSuraHandHumans.jpg", caves="WadiSuraCaves.jpg", cliff="GilfKebir1.jpg")


@lru_cache(maxsize=None)
def _photo(n):
    a = cv2.cvtColor(cv2.imdecode(np.fromfile(D / "assets" / PH[n], np.uint8), 1), cv2.COLOR_BGR2RGB)
    return cv2.resize(a, None, fx=2.4, fy=2.4, interpolation=cv2.INTER_CUBIC)


@rgb_draw
def draw_figure(img, t, c):
    """src 写真・x, y 見る所(0〜1)・z 寄り・rot 回す角度・water 青い水・sand 砂・grass 緑・dim"""
    s = state(c, dict(src="one", x=0.5, y=0.5, z=1.0, rot=0.0, water=0.0, sand=0.0, grass=0.0, dim=0.0))
    a = _photo(s["src"])
    h, w = a.shape[:2]
    z = max(W / w, H / h) * s["z"] * (1 + 0.006 * min(c.t, 14)) * (1 + 0.25 * abs(math.sin(math.radians(s["rot"]))))
    M = cv2.getRotationMatrix2D((0, 0), s["rot"], z)
    px = min(max(s["x"], W / 2 / z / w), 1 - W / 2 / z / w) * w
    py = min(max(s["y"], H / 2 / z / h), 1 - H / 2 / z / h) * h
    M[:, 2] = (W / 2 - M[0, 0] * px - M[0, 1] * py, H / 2 - M[1, 0] * px - M[1, 1] * py)
    o = cv2.warpAffine(a, M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    d8 = 1 - 0.6 * s["dim"]
    if s["water"] > 0.01 or s["sand"] > 0.01 or s["grass"] > 0.01:
        o = o.astype(np.float32)
        yy = np.arange(H, dtype=np.float32)[:, None]
        xx = np.arange(W, dtype=np.float32)[None, :]
        if s["water"] > 0.01:
            k = np.clip((yy - (H * (1 - 0.82 * s["water"]) + 14 * np.sin(xx / 130 + t * 1.6))) / 5, 0, 1)[..., None] * 0.48
            o = o * (1 - k) + np.array([40, 130, 176], np.float32) * k
        for key, col, ph in (("grass", (98, 140, 62), 7), ("sand", (222, 186, 128), 9)):
            if s[key] > 0.01:
                k = np.clip((yy - (H * (1.04 - 0.46 * s[key]) + 46 * np.sin(xx / 330 + ph) + 22 * np.sin(xx / 140 + ph * 2))) / (6 if key == "sand" else 40), 0, 1)[..., None] * 0.97
                o = o * (1 - k) + np.array(col, np.float32) * (1 + 0.05 * noise(2, ph)[..., None]) * k
    o = cv2.convertScaleAbs(o, alpha=d8)
    img.paste(Image.fromarray(sg.grade(o, 0.28)), (0, 0))
    end(ImageDraw.Draw(img, "RGBA"), c, "写真: Clemens Schmillen（CC BY-SA 4.0）" if s["src"] == "cliff" else "写真: Roland Unger（CC BY-SA 3.0）")


# ---- 小さな形 ----
def fishbone(d, x, y, r, col, a=1.0):
    d.line([(x - r, y), (x + r * 0.7, y)], fill=A(col, a), width=max(2, int(r / 7)))
    for i in range(5):
        u = x - r * 0.65 + i * r * 0.28
        q = r * (0.28 + 0.06 * i)
        d.line([(u - q * 0.4, y - q), (u, y), (u - q * 0.4, y + q)], fill=A(col, a), width=max(2, int(r / 9)))
    d.polygon([(x + r * 0.7, y - r * 0.36), (x + r * 1.15, y), (x + r * 0.7, y + r * 0.36)], fill=A(col, a))
    d.line([(x - r * 1.25, y - r * 0.34), (x - r, y), (x - r * 1.25, y + r * 0.34)], fill=A(col, a), width=max(2, int(r / 7)))


def bone(d, x, y, r, col, a=1.0, th=0.5):
    dx, dy = math.cos(th) * r, math.sin(th) * r
    d.line([(x - dx, y - dy), (x + dx, y + dy)], fill=A(col, a), width=max(3, int(r / 3)))
    for q in (-1, 1):
        for p in (-1, 1):
            u, v, e = x + q * dx - p * dy * 0.2, y + q * dy + p * dx * 0.2, r * 0.2
            d.ellipse([u - e, v - e, u + e, v + e], fill=A(col, a))


def cow(d, x, y, k, col=(120, 74, 48), a=1.0):
    d.rounded_rectangle([x - 70 * k, y - 100 * k, x + 60 * k, y - 46 * k], 18 * k, fill=A(col, a))
    for q in (-60, -38, 34, 52):
        d.rectangle([x + (q - 6) * k, y - 60 * k, x + (q + 6) * k, y], fill=A(col, a))
    d.polygon([(x + 50 * k, y - 96 * k), (x + 84 * k, y - 58 * k), (x + 112 * k, y - 44 * k), (x + 104 * k, y - 26 * k), (x + 70 * k, y - 36 * k), (x + 44 * k, y - 60 * k)], fill=A(col, a))
    d.arc([x + 62 * k, y - 112 * k, x + 100 * k, y - 60 * k], 180, 330, fill=A((236, 226, 200), a), width=max(2, int(6 * k)))


# ---- 岩かげの床と骨 ----
@lru_cache(maxsize=1)
def _bones():
    r = np.random.default_rng(8)
    o = []
    for _ in range(190):
        x, u = r.uniform(260, 1660), r.uniform(0, 1)
        o.append((x, 400 + u * 420, u, r.random(), r.uniform(0, 3.1), r.random()))
    return o


@rgb_draw
def draw_bones(img, t, c):
    s = state(c, dict(dig=0.0, n=0.0, fish=0.0, layer=0.0, dry=0.0))
    d = start(img, "rock")
    d.rectangle([0, 0, W, 330], fill=(64, 46, 36, 150))
    d.polygon([(0, 0), (W, 0), (W, 210), (1500, 150), (900, 190), (400, 130), (0, 240)], fill=(58, 40, 32, 255))
    for i, col in enumerate(((150, 116, 78), (124, 92, 62), (98, 70, 50))):
        d.rectangle([0, 360 + i * 160, W, 520 + i * 160 if i < 2 else H], fill=col + (255,))
    e = s["dig"]
    if e > 0.01:
        d.rectangle([220, 360, 1700, 360 + 490 * e], fill=(44, 32, 26, 130), outline=(230, 214, 180, int(200 * e)), width=4)
    if s["dry"] > 0.01:
        for i in range(160):
            d.rectangle([0, 360 + i * 3, W, 362 + i * 3], fill=A((222, 186, 120), 0.55 * s["dry"] * (1 - i / 160)))
            d.rectangle([0, 840 - i * 3, W, 842 - i * 3], fill=A((40, 130, 176), 0.5 * s["dry"] * (1 - i / 160)))
    hi = max(s["fish"], s["layer"])
    for x, y, u, r, th, o in _bones():
        if o > s["n"] or (e > 0 and y > 350 + 490 * e):
            continue
        f = r < 0.795 * (1 - s["layer"]) + (0.45 + 0.47 * u) * s["layer"]
        col = tuple(int(a * (1 - hi) + b * hi) for a, b in zip((236, 226, 204), TEAL if f else (226, 150, 96)))
        if f:
            fishbone(d, x, y, 25, col)
        else:
            bone(d, x, y, 22, col, th=th)
    if hi > 0.3:
        tx(d, (960, 320), "青 ＝ 魚　オレンジ ＝ けもの・鳥", 40, a=hi)
    if s["layer"] > 0.3:
        tx(d, (110, 420), "新しい", 40, a=s["layer"])
        tx(d, (110, 790), "古い", 40, a=s["layer"])
        arrow(d, (110, 740), (110, 470), sg.YEL, 8, s["layer"])
    end(d, c, "概念図 ／ Van Neer ほか 2020 PLOS ONE")


@rgb_draw
def draw_ten(img, t, c):
    """10 個のうち魚は何個か。"""
    s = state(c, dict(fish=0.0, beef=0.0))
    d = start(img, "night")
    for i in range(10):
        x, y = 300 + (i % 5) * 330, 350 + (i // 5) * 270
        k = min(max(s["fish"] - i, 0), 1)
        d.rounded_rectangle([x - 135, y - 105, x + 135, y + 105], 22, fill=(44, 58, 80, 255), outline=A(TEAL if k > 0.5 else GREY, 0.8), width=4)
        if k > 0.01:
            fishbone(d, x, y, 78, TEAL, k)
        if k < 0.99:
            bone(d, x, y, 62, tuple(int(a * (1 - s["beef"]) + b * s["beef"]) for a, b in zip(GREY, (226, 150, 96))), 1 - k)
    tx(d, (960, 790), "オレンジ ＝ 牛や羊など、けものの骨", 44, (255, 190, 130), s["beef"])
    end(d, c, "Van Neer ほか 2020 PLOS ONE")


@rgb_draw
def draw_fish(img, t, c):
    s = state(c, dict(two=0.0))
    d = start(img, "night")
    for x, name, a in ((540, "ナマズ", 1.0), (1380, "ティラピア", s["two"])):
        y = 450 + 12 * math.sin(t * 2 + x)
        w = 14 * math.sin(t * 5 + x)
        if x < 900:
            d.polygon([(x - 90, y - 60), (x + 220, y - 20 + w / 2), (x + 200, y - 66 + w / 2), (x - 40, y - 104)], fill=A((74, 86, 92), a))
            d.polygon([(x - 300, y - 10), (x - 250, y - 62), (x - 130, y - 70), (x + 60, y - 52), (x + 250, y - 16 + w), (x + 340, y - 62 + w), (x + 350, y + 62 + w), (x + 250, y + 22 + w), (x + 40, y + 62), (x - 150, y + 78), (x - 270, y + 40)], fill=A((104, 118, 122), a))
            for q in (-44, -20, 22, 44):
                d.line([(x - 290, y + q * 0.3), (x - 370, y + q), (x - 420, y + q * 1.9 + w)], fill=A((170, 180, 180), a), width=5)
        else:
            d.polygon([(x + 130, y - 40), (x + 280, y - 100 + w), (x + 250, y + w), (x + 280, y + 100 + w), (x + 130, y + 40)], fill=A((104, 120, 98), a))
            d.polygon([(x - 120, y - 90), (x - 60, y - 178), (x + 120, y - 150), (x + 140, y - 60)], fill=A((104, 120, 98), a))
            d.ellipse([x - 230, y - 125, x + 170, y + 125], fill=A((130, 150, 120), a))
            for q in range(5):
                d.line([(x - 90 + q * 50, y - 94 + abs(q - 2) * 14), (x - 90 + q * 50, y + 70 - abs(q - 2) * 10)], fill=A((92, 110, 86), 0.7 * a), width=12)
        ex = x - (236 if x < 900 else 160)
        d.ellipse([ex - 13, y - 33, ex + 13, y - 7], fill=A((240, 236, 220), a))
        d.ellipse([ex - 7, y - 27, ex + 7, y - 13], fill=A((20, 20, 24), a))
        tx(d, (x, 700), name, 60, a=a)
    end(d, c, "概念図 ／ Van Neer ほか 2020 PLOS ONE")


# ---- 手形 ----
def hand_mask(x, y, k, kind="adult", rot=0.0):
    """kind: adult / baby(短く太い指) / small(細く長い指) / lizard(細く、先がとがる)"""
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    ln, wd, pw = dict(adult=(1.0, 0.24, 0.56), baby=(0.78, 0.27, 0.62), small=(1.25, 0.13, 0.36), lizard=(1.3, 0.12, 0.34))[kind]
    r = math.radians(rot)

    def P(u, v):
        return x + k * (u * math.cos(r) - v * math.sin(r)), y + k * (u * math.sin(r) + v * math.cos(r))
    d.polygon([P(pw * math.cos(a), 0.62 * math.sin(a)) for a in np.linspace(0, 6.28, 28)], fill=255)
    for a, q in ((-62, 0.72), (-24, 0.94), (-4, 1.0), (16, 0.95), (36, 0.78)):
        b = math.radians(a)
        n = pw * 0.75 + ln * q
        s0, s1 = (pw * 0.75 * math.sin(b), -0.35 * math.cos(b)), (n * math.sin(b), -(0.35 + ln * q) * math.cos(b))
        w = max(int(k * wd), 3)
        d.line([P(*s0), P(*s1)], fill=255, width=w)
        ex, ey = P(*s1)
        if kind in ("small", "lizard"):
            cs, sn = wd / 2 * math.cos(b), wd / 2 * math.sin(b)
            d.polygon([P(s1[0] - cs, s1[1] - sn), P(s1[0] + 0.24 * math.sin(b), s1[1] - 0.24 * math.cos(b)), P(s1[0] + cs, s1[1] + sn)], fill=255)
        else:
            d.ellipse([ex - w / 2, ey - w / 2, ex + w / 2, ey + w / 2], fill=255)
    return np.asarray(m, np.float32) / 255


@lru_cache(maxsize=None)
def _stencil(cmp_):
    r = np.random.default_rng(3)
    if cmp_:
        big = hand_mask(960, 560, 190, "small")
    else:
        big = sum(hand_mask(x, y, 150, "adult", rt) for x, y, rt in ((420, 540, -12), (960, 570, 6), (1500, 530, 14)))
    small = sum(hand_mask(170 + i * 133 + r.uniform(-20, 20), (230, 790)[i % 2] + r.uniform(-20, 20), 34, "small", r.uniform(-30, 30)) for i in range(13))
    o = []
    for m, sig in ((big, 46), (small, 15)):
        m = np.clip(m, 0, 1)
        o.append(np.clip(cv2.GaussianBlur(m, (0, 0), sig) * 2.6, 0, 0.92) * (1 - cv2.GaussianBlur(m, (0, 0), 1.5)) * np.clip(0.85 + 0.12 * noise(2, 6), 0, 1))
    return o


@lru_cache(maxsize=None)
def _hm(x, kind):
    return hand_mask(x, 560, 190, kind)


@rgb_draw
def draw_hands(img, t, c):
    s = state(c, dict(spray=0.0, small=0.0, cmp=0.0, finger=0.0, lizard=0.0))

    def paint():
        b, sm = _stencil(bool(s["cmp"]))
        k = (b if s["cmp"] else np.clip(b * s["spray"] + sm * s["small"], 0, 0.92))[..., None]
        o = bg("rock") * (1 - k) + np.array([112, 40, 30], np.float32) * k
        if s["cmp"]:
            for x, kind, col, a in ((400, "baby", (236, 190, 158), 1.0), (1520, "lizard", (106, 112, 78), s["lizard"])):
                q = _hm(x, kind)[..., None] * a
                o = o * (1 - q) + np.array(col, np.float32) * q
        return np.clip(o, 0, 255).astype(np.uint8)
    img.paste(Image.fromarray(still("hands", {k: round(s[k], 3) for k in ("spray", "small", "cmp", "lizard")}, paint)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["cmp"]:
        tx(d, (400, 750), "赤ちゃんの手", 44)
        tx(d, (960, 750), "岩の小さな手", 44)
        tx(d, (1520, 750), "オオトカゲの前足", 44, a=s["lizard"])
        if s["finger"] > 0.01:
            for x, y in ((610, 345), (1120, 255)):
                d.line([(x, 490), (x, 490 - (490 - y) * s["finger"])], fill=A(sg.YEL, 1), width=9)
            tx(d, (1240, 372), "細く長い", 46, sg.YEL, s["finger"])
    end(d, c, "概念図（実物の写しではない）／ Honoré ほか 2016")


@rgb_draw
def draw_beast(img, t, c):
    """頭のない獣と、手足をのばした人がいる、ということだけを見せる図。"""
    s = state(c, dict(beast=0.0))
    d = start(img, "rock")
    for i in range(4):
        x, y = 260 + i * 185, 330 + 90 * (i % 2)
        d.ellipse([x - 58, y - 18, x + 48, y + 18], fill=A(OCHRE, 1))
        d.ellipse([x + 40, y - 44, x + 70, y - 14], fill=A(OCHRE, 1))
        for q in (-1, 1):
            d.line([(x + 40, y), (x + 84, y + q * 5 - 8), (x + 124, y - 34 + q * 8)], fill=A(OCHRE, 1), width=8)
            d.line([(x - 50, y), (x - 92, y + q * 7), (x - 130, y - 22 + q * 8)], fill=A(OCHRE, 1), width=8)
    b = s["beast"]
    x, y = 1440, 560
    d.polygon([(x - 250, y - 70), (x - 190, y - 150), (x + 150, y - 140), (x + 240, y - 60), (x + 230, y + 40), (x - 240, y + 50)], fill=A(OCHRE, b))
    for q in (-210, -130, 120, 195):
        d.polygon([(x + q - 34, y + 49), (x + q + 34, y + 41), (x + q + 18, y + 240), (x + q + 40, y + 262), (x + q - 22, y + 262)], fill=A(OCHRE, b))
    d.line([(x + 230, y - 60), (x + 320, y - 170), (x + 335, y - 250)], fill=A(OCHRE, b), width=22)
    d.ellipse([x - 340, y - 190, x - 210, y - 60], outline=A(sg.YEL, b), width=7)
    tx(d, (x - 275, y - 225), "頭がない", 44, sg.YEL, b)
    end(d, c, "概念図（実物の写しではない）")


# ---- 墓 ----
@rgb_draw
def draw_grave(img, t, c):
    s = state(c, dict(three=0.0, arms=0.0))
    d = start(img, "sand")
    k = s["three"]
    r = np.random.default_rng(2)
    for i in range(200):
        x, y = r.uniform(120, 1800), r.uniform(170, 820)
        a = min(max(t * 1.2 - i / 130, 0), 1) * (1 - k)
        if a > 0.01:
            d.ellipse([x - 17, y - 11, x + 17, y + 11], fill=A((112, 78, 50), a))
    if k > 0.01:
        d.ellipse([330, 160, 1590, 840], fill=A((138, 100, 66), k), outline=A((92, 64, 42), k), width=10)
        bn = (238, 228, 206)

        def body(x, y, h, f):                                 # 横になり、ひざを曲げた人。f: 向き
            d.ellipse([x - h * 0.13, y - h * 0.62, x + h * 0.13, y - h * 0.34], fill=A(bn, k))
            d.line([(x, y - h * 0.34), (x - f * h * 0.06, y), (x, y + h * 0.16)], fill=A(bn, k), width=int(h * 0.13), joint="curve")
            d.line([(x, y + h * 0.16), (x + f * h * 0.32, y + h * 0.2), (x + f * h * 0.1, y + h * 0.52)], fill=A(bn, k), width=int(h * 0.075), joint="curve")
            e = s["arms"]
            d.line([(x, y - h * 0.24), (x + f * h * (0.16 + 0.14 * e), y - h * (0.02 + 0.06 * e)), (x + f * h * (0.1 + 0.42 * e), y - h * (0.2 + 0.02 * e))], fill=A(bn, k), width=int(h * 0.06), joint="curve")
        body(1200, 510, 480, -1)
        body(860, 450, 330, 1)
        body(700, 590, 270, 1)
        tx(d, (1370, 360), "女性", 42, a=k)
        tx(d, (740, 240), "8歳くらい", 42, a=k)
        tx(d, (540, 530), "5歳くらい", 42, a=k)
    end(d, c, "概念図 ／ Sereno ほか 2008 PLOS ONE")


# ---- 湖の岸・深さ ----
@rgb_draw
def draw_shore(img, t, c):
    """deep=0: 岸の高まり(wave 波)。deep=1: 深い湖の断面(tower 40階建て・drain 水が減る)"""
    s = state(c, dict(deep=0.0, wave=0.0, tower=0.0, drain=0.0))
    d = start(img, "sky")
    if s["deep"]:
        y0 = 270 + 470 * s["drain"]
        d.rectangle([0, y0, W, H], fill=(30, 110, 160, 255))
        for i in range(12):
            if y0 + i * 40 < 780:
                d.rectangle([0, y0 + i * 40, W, y0 + i * 40 + 39], fill=A((8, 40, 84), 0.05 * i))
        d.polygon([(0, 220), (160, 262), (420, 520), (760, 750), (1200, 760), (1560, 560), (1780, 262), (W, 210), (W, H), (0, H)], fill=(150, 116, 78, 255))
        k = s["tower"]
        if k > 0.01:
            x, hh = 980, 480 * k
            d.rectangle([x - 70, 757 - hh, x + 70, 757], fill=(206, 210, 218, 255), outline=(90, 96, 110, 255), width=3)
            for i in range(int(40 * k)):
                d.rectangle([x - 58, 747 - i * 12, x + 58, 753 - i * 12], fill=(86, 116, 146, 255))
            tx(d, (x + 220, 520), "40階建て", 46, a=k)
        if s["drain"] < 0.05:
            arrow(d, (620, 280), (620, 655), sg.YEL, 8)
            tx(d, (500, 460), "160m", 60, sg.YEL)
    else:
        w = s["wave"]
        x1 = 960 + 50 * math.sin(t * 2.2)
        d.polygon([(0, 600), (x1, 600), (x1, 800), (0, H)], fill=(34, 118, 164, 255))
        ridge = [(900, 690), (1040, 640 - 70 * w), (1150, 560 - 90 * w), (1260, 600 - 60 * w), (1400, 600), (W, 570)]
        d.polygon([(0, 900), (600, 800)] + ridge + [(W, H), (0, H)], fill=(196, 160, 106, 255))
        r = np.random.default_rng(1)
        for i in range(90):
            x, y = r.uniform(1010, 1290), r.uniform(650, 760)
            d.ellipse([x - 9, y - 7, x + 9, y + 7], fill=(132, 112, 88, 255))
        for i in range(3):
            q = (t * 0.45 + i / 3) % 1
            d.arc([q * 760 - 90, 560, q * 760 + 130, 640], 190, 350, fill=(236, 246, 250, 230), width=9)
        arrow(d, (640, 520), (940, 520), sg.WHITE, 12, w)
        tx(d, (1180, 400), "打ち寄せられた、砂と石", 44, sg.YEL, w)
    end(d, c, "概念図 ／ Armitage ほか 2015 PNAS" if s["deep"] else "概念図")


# ---- 砂丘がふさいだ谷 ----
@rgb_draw
def draw_dam(img, t, c):
    s = state(c, dict(dune=0.0, water=0.0, mud=0.0, house=0.0, people=0.0))
    d = start(img, "sky")
    ppm = 24

    def fy(x):
        return 480 + x * 0.22
    k = s["dune"]
    if s["water"] > 0.01:
        y = 825 - 270 * s["water"]
        d.polygon([(max(0, (y - 480) / 0.22), y), (1480, y), (1480, 840), (0, 480)], fill=(44, 130, 172, 245))
    if s["mud"] > 0.01:
        y = 800 - 8.3 * ppm * s["mud"]
        d.polygon([(max(0, (y - 480) / 0.22), y), (1480, y), (1480, 860), (900, 800)], fill=(122, 86, 56, 255))
        for i in range(1, 9):
            yy = y + i * 24
            if yy < fy(1440):
                d.line([((yy - 480) / 0.22, yy), (1440, yy)], fill=A((170, 130, 90), 0.7 * s["mud"]), width=3)
    if k > 0.01:
        d.polygon([(1240, 800), (1380, 800 - 190 * k), (1490, 800 - 330 * k), (1580, 800 - 300 * k), (1700, 860), (1500, 900)], fill=(226, 184, 118, 255))
        d.polygon([(1490, 800 - 330 * k), (1580, 800 - 300 * k), (1700, 860), (1590, 870)], fill=(196, 152, 94, 255))
        tx(d, (1560, 420), "砂丘", 48, sg.YEL, k)
    d.polygon([(0, fy(0)), (W, fy(W)), (W, H), (0, H)], fill=(134, 92, 62, 255))
    for i in range(5):
        d.line([(0, fy(0) + 40 + i * 60), (W, fy(W) + 40 + i * 60)], fill=(110, 74, 50, 255), width=5)
    if 0.02 < s["water"] < 0.98:
        for i in range(90):
            x, y = (i * 97) % 1400, (i * 61 + t * 700) % 560
            d.line([(x, y), (x - 8, y + 34)], fill=(190, 220, 240, 170), width=3)
    arrow(d, (1290, 800 - 8.3 * ppm), (1290, 762), sg.YEL, 7, s["mud"])
    if s["house"] > 0.01:
        kit._house(d, 1060, 795, ppm, s["house"])
    if s["people"] > 0.01:
        for i in range(4):
            x = 60 + i * 80
            kit._person(d, x, fy(x) + 4, 84, s["people"])
    end(d, c, "概念図 ／ Linstädter・Kröpelin 2004")


# ---- 湖の底の泥 ----
@rgb_draw
def draw_core(img, t, c):
    s = state(c, dict(down=0.0, pollen=0.0, change=0.0))
    d = start(img, "night")
    d.rectangle([90, 250, 760, 560], fill=(30, 104, 148, 255))
    d.rectangle([90, 560, 760, 850], fill=(96, 74, 54, 255))
    for i in range(14):
        d.line([(90, 575 + i * 20), (760, 575 + i * 20)], fill=(126, 100, 74, 255), width=4)
    d.polygon([(340, 250), (510, 250), (480, 284), (370, 284)], fill=(220, 220, 214, 255))
    k = s["down"]
    d.rectangle([410, 284, 440, 290 + 520 * k], fill=(232, 214, 130, 255))
    x0, x1, y0, y1 = 980, 1200, 190, 840
    if k > 0.02:
        r = np.random.default_rng(6)
        e = s["change"]
        for i in range(60):
            u = i / 60                                        # 0 上(新しい) 1 下(古い)
            col = np.array((104, 96, 60)) * u + np.array((206, 170, 112)) * (1 - u)
            col = (np.array((112, 88, 64)) * (1 - e) + col * e) * (1 + 0.08 * (-1) ** i)
            yy = y1 - (y1 - y0) * (1 - u) * k
            d.rectangle([x0, yy - 11, x1, yy], fill=tuple(int(v) for v in col) + (255,))
        d.rectangle([x0, y1 - (y1 - y0) * k, x1, y1], outline=(240, 236, 224, 255), width=5)
        tx(d, (x0 - 100, y0 + 20), "新しい", 38, a=k)
        tx(d, (x0 - 110, y1 - 20), "6,000年前", 38, a=k)
        for i in range(int(70 * s["pollen"])):
            a, b = r.uniform(x0 + 15, x1 - 15), r.uniform(y0 + 15, y1 - 15)
            d.ellipse([a - 7, b - 7, a + 7, b + 7], fill=(255, 220, 110, 255))
        tx(d, (1090, 150), "黄色い点 ＝ 花粉", 38, sg.YEL, s["pollen"])
        if e > 0.01:
            for i, (n, col, w0, w1, pw) in enumerate((("木", (86, 150, 84), 80, 8, 0.8), ("草", (166, 190, 90), 84, 16, 1.6), ("砂ぼこり", (226, 184, 118), 6, 84, 1.3))):
                x = 1340 + i * 190
                p = [(x + w0 + (w1 - w0) * u ** pw, y1 - (y1 - y0) * u) for u in np.linspace(0, e, 30)]
                d.polygon([(x, y1)] + p + [(x, p[-1][1])], fill=A(col, 1))
                tx(d, (x + 45, y0 - 30), n, 40, a=min(e * 3, 1))
    end(d, c, "概念図 ／ Kröpelin ほか 2008 Science")


# ---- 雨の線 ----
def _axes(d, x0, y0, x1, y1, a="雨", b="時間"):
    arrow(d, (x0, y1), (x0, y0), GREY, 6)
    arrow(d, (x0, y1), (x1, y1), GREY, 6)
    tx(d, (x0 + 20, y0 - 34), a, 40)
    tx(d, (x1 - 20, y1 + 40), b, 40)


def _curve(d, f, x0, y0, x1, y1, k, col, w=11):
    p = [(x0 + (x1 - x0) * u, y1 - (y1 - y0) * f(u)) for u in np.linspace(0, max(k, 0.02), 80)]
    d.line(p, fill=A(col, 1), width=w, joint="curve")
    d.ellipse([p[-1][0] - 12, p[-1][1] - 12, p[-1][0] + 12, p[-1][1] + 12], fill=A(col, 1))


def _fall(at, sharp):
    return lambda u: 0.06 + 0.82 / (1 + math.exp((u - at) * sharp))


@rgb_draw
def draw_graph(img, t, c):
    """two=0: ゆるい線と、1 つの場所の急な線(drop)。two=1: 計算だけの予想と、人と家畜がいた実際(late)"""
    s = state(c, dict(drop=0.0, two=0.0, late=0.0))
    d = start(img, "night")
    b = (240, 230, 1680, 790)
    if s["two"]:
        _axes(d, *b, a="緑の広さ")
        _curve(d, _fall(0.42, 13), *b, min(t / 1.6, 1) if s["late"] < 0.01 else 1, GREY)
        tx(d, (520, 620), "計算だけの予想", 42, GREY)
        if s["late"] > 0.01:
            _curve(d, _fall(0.58, 13), *b, s["late"], GREEN, 14)
            tx(d, (1390, 480), "実際の緑", 46, GREEN, s["late"])
            if s["late"] > 0.6:
                y = 790 - 560 * 0.47
                arrow(d, (240 + 1440 * 0.43, y), (240 + 1440 * 0.575, y), sg.YEL, 9)
    else:
        _axes(d, *b)
        _curve(d, _fall(0.5, 5), *b, min(t / 1.6, 1), GREY)
        tx(d, (1330, 400), "広い地域でならすと、ゆっくり", 40, GREY)
        if s["drop"] > 0.01:
            _curve(d, _fall(0.47, 60), *b, s["drop"], RED, 14)
            tx(d, (620, 620), "1つの場所では、急に", 44, RED, s["drop"])
    end(d, c, "概念図 ／ Brierley ほか 2018" if s["two"] else "概念図 ／ deMenocal 2015")


@rgb_draw
def draw_both(img, t, c):
    s = state(c, dict(both=0.0))
    d = start(img, "night")
    for x, f, n, col in ((150, _fall(0.45, 60), "湖の岸の記録：急", RED), (1040, _fall(0.5, 5), "湖の底の記録：ゆっくり", TEAL)):
        b = (x, 300, x + 720, 710)
        _axes(d, *b)
        _curve(d, f, *b, min(t / 1.2, 1), col, 13)
        tx(d, (x + 380, 210), n, 46, col)
        d.rectangle([x - 40, 160, x + 760, 790], outline=A(sg.YEL, s["both"]), width=8)
    end(d, c, "概念図 ／ Armitage ほか 2015・Kröpelin ほか 2008")


# ---- 牛と草 ----
@rgb_draw
def draw_herd(img, t, c):
    s = state(c, dict(eat=0.0, dim=0.0))
    d = start(img, "sky")
    e = s["eat"]
    d.rectangle([0, 600, W, H], fill=tuple(int(a * (1 - e) + b * e) for a, b in zip((112, 150, 70), (214, 178, 118))) + (255,))
    for i, (x, y, k) in enumerate(((330, 690, 1.3), (760, 660, 1.0), (1120, 720, 1.5), (1560, 670, 1.1))):
        cow(d, x + 14 * math.sin(t * 0.8 + i), y, k, ((120, 74, 48), (70, 56, 48), (150, 104, 70), (206, 190, 166))[i])
    r = np.random.default_rng(7)
    for i in range(420):
        x, y = r.uniform(0, W), r.uniform(620, 880)
        h = r.uniform(26, 54) * max(1 - e * 1.15, 0.05)
        d.line([(x, y), (x + 5 * math.sin(t * 2 + x / 90), y - h)], fill=A((78, 122, 48), 1 - 0.7 * e), width=5)
    kit._person(d, 560, 700, 170)
    if s["dim"] > 0.01:
        d.rectangle([0, 0, W, H], fill=(0, 0, 0, int(150 * s["dim"])))
    end(d, c, "概念図")


# ---- 太陽と地球 ----
def earth(d, x, y, r, lean, a=1.0, axis=1.0):
    """lean: 北の軸の傾き(度、右が +)"""
    th = math.radians(lean)

    def R(u, v):
        return x + r * (u * math.cos(th) - v * math.sin(th)), y + r * (u * math.sin(th) + v * math.cos(th))
    d.ellipse([x - r, y - r, x + r, y + r], fill=A((46, 116, 176), a), outline=A((200, 226, 244), a), width=3)
    d.polygon([R(*p) for p in ((-0.45, -0.55), (0.15, -0.6), (0.35, -0.2), (0.6, -0.12), (0.2, 0.5), (0.02, 0.62), (-0.1, 0.05), (-0.5, -0.1))], fill=A((120, 160, 84), a))
    if axis > 0.01:
        d.line([R(0, -1.55), R(0, -1.0)], fill=A(sg.YEL, axis), width=8)
        d.line([R(0, 1.0), R(0, 1.4)], fill=A(sg.YEL, axis), width=8)
        tx(d, R(0, -1.85), "北", 34, sg.YEL, axis)


@lru_cache(maxsize=1)
def _sun():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    g = np.exp(-(np.hypot(xx - 780, yy - 480) / 190) ** 1.3)[..., None]
    b = bg("night").astype(np.float32) * 0.55
    r = np.random.default_rng(9)
    b[r.integers(0, H, 260), r.integers(0, W, 260)] = 220
    return np.clip(b + np.array([255, 178, 70], np.float32) * g, 0, 255).astype(np.uint8)


@rgb_draw
def draw_orbit(img, t, c):
    """oval 道・pos いちばん近い所・tilt 軸・swing 0 いま → 0.5 1万年前 → 1 ひとまわり・hi 札を光らせる・japan。ゆがみは大げさに描く"""
    s = state(c, dict(far=0.0, oval=0.0, pos=0.0, tilt=0.0, swing=0.0, hi=0.0, japan=0.0))
    img.paste(Image.fromarray(_sun()), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([780 - 84, 480 - 84, 780 + 84, 480 + 84], fill=(255, 214, 110, 255))
    tx(d, (780, 480), "太陽", 44)
    cx, cy, rx, ry = 1000, 480, 620, 300
    o = s["oval"]
    if o > 0.01:
        d.line([(cx - rx * math.cos(a), cy - ry * math.sin(a)) for a in np.linspace(0, 2 * math.pi * o, 120)], fill=(200, 214, 236, 220), width=5)
    moving = not (s["pos"] or s["tilt"] or s["swing"])
    a = t * 0.8 if moving else 0.0
    co = math.cos(2 * math.pi * s["swing"])
    ax = max(s["tilt"], min(s["swing"] * 9, 1), s["hi"])
    x, y = cx - rx * math.cos(a), cy - ry * math.sin(a)
    earth(d, x, y, 74, -23.4 * co, axis=ax)
    if not moving:
        far = cx + rx
        arrow(d, (x + 86, y), (690, y), sg.YEL, 6)
        tx(d, (575, y - 34), "近い", 38, sg.YEL)
        earth(d, far, cy, 60, -23.4 * co, 0.75, axis=ax * 0.8)
        tx(d, (far - 160, cy - 34), "遠い", 38)
        near, opp = ("冬", "夏") if co > 0 else ("夏", "冬")
        q = min(abs(co) * 3, 1) * max(ax, s["japan"])
        cols = {"冬": (150, 210, 255), "夏": (255, 170, 90)}
        tx(d, (x, y + 200), f"北半球は{near}", 50, cols[near], q)
        tx(d, (far, cy + 180), f"北半球は{opp}", 42, cols[opp], q * 0.9)
    if s["hi"] > 0.01:
        d.rectangle([x - 190, y + 155, x + 190, y + 245], outline=A(sg.YEL, s["hi"]), width=7)
    end(d, c, "概念図（道のゆがみは、大げさに描いてある）")


@rgb_draw
def draw_top(img, t, c):
    """首を振るコマと地球。"""
    s = state(c, dict(swing=0.0))
    d = start(img, "night")
    ph = 2 * math.pi * s["swing"] + t * 0.5
    th = math.radians(23 * math.sin(ph))
    sn, cs = math.sin(th), math.cos(th)
    for x, n in ((560, "コマ"), (1360, "地球")):
        top = 165 if x > 900 else 190
        d.arc([x - 140, top - 34, x + 140, top + 34], 0, 360, fill=A(sg.YEL, 0.75), width=5)
        if x > 900:
            y = 490
            d.line([(x - 250 * sn, y + 250 * cs), (x + 330 * sn, y - 330 * cs)], fill=A(sg.YEL, 1), width=10)
            earth(d, x, y, 150, math.degrees(th), axis=0)
        else:
            def P(u, v):
                return x + u * cs + v * sn, 770 + u * sn - v * cs
            d.line([P(0, 250), P(0, 590)], fill=(250, 240, 214, 255), width=16)
            d.polygon([P(-190, 250), P(190, 250), P(150, 190), P(0, 0), P(-150, 190)], fill=(206, 84, 62, 255), outline=(90, 34, 26, 255))
            d.polygon([P(-190, 250), P(190, 250), P(176, 284), P(-176, 284)], fill=(240, 196, 110, 255))
            for i in range(4):
                u = -180 + (t * 900 + i * 90) % 360
                d.line([P(u, 252), P(u * 0.93, 283)], fill=(120, 60, 30, 255), width=9)
        tx(d, (x, 825), n, 48)
    end(d, c, "概念図")


# ---- 陸と海の風 ----
@rgb_draw
def draw_wind(img, t, c):
    s = state(c, dict(hot=0.0, blow=0.0, grass=0.0))
    d = start(img, "sky")
    g = s["grass"]
    d.rectangle([1080, 660, W, H], fill=(30, 108, 156, 255))
    d.polygon([(0, 610), (820, 620), (1130, 680), (1180, H), (0, H)], fill=tuple(int(a * (1 - g) + b * g) for a, b in zip((212, 174, 112), (104, 150, 66))) + (255,))
    for i in range(6):
        x = 1200 + i * 130 + 20 * math.sin(t * 1.5 + i)
        d.arc([x - 60, 690 + (i % 2) * 70, x + 60, 730 + (i % 2) * 70], 200, 340, fill=(190, 226, 240, 200), width=5)
    tx(d, (420, 800), "陸", 60)
    tx(d, (1560, 800), "海", 60)
    h = s["hot"]
    if h > 0.01:
        for i in range(10):
            d.rectangle([0, 600 - i * 12, 900, 611 - i * 12], fill=A((255, 96, 50), 0.30 * h * (1 - i / 10)))
        for i in range(3):
            q = (t * 0.5 + i / 3) % 1
            arrow(d, (250 + i * 230, 580 - q * 60), (250 + i * 230, 420 - q * 120), RED, 14, h * (1 - q * 0.6))
        tx(d, (480, 570), "熱い", 48, (255, 220, 190), h)
    b = s["blow"]
    if b > 0.01:
        for i in range(3):
            q = (t * 0.4 + i / 3) % 1
            x = 1660 - q * 620
            arrow(d, (x + 160, 600 - i * 46), (x - 60, 600 - i * 46), TEAL, 16, b * math.sin(math.pi * q))
        tx(d, (1480, 440), "しめった風", 50, TEAL, b)
        for x, y, r in ((230, 250, 80), (340, 210, 105), (470, 240, 92), (590, 260, 72)):
            d.ellipse([x - r, y - r * 0.62, x + r, y + r * 0.62], fill=A((234, 238, 242), b))
        for i in range(46):
            x, y = 190 + (i * 83) % 440, 320 + (i * 47 + t * 520) % 260
            d.line([(x, y), (x - 6, y + 28)], fill=A((120, 180, 226), b), width=4)
    if g > 0.01:
        r = np.random.default_rng(5)
        for i in range(230):
            x, y = r.uniform(0, 1000), r.uniform(630, 780)
            d.line([(x, y), (x + 5 * math.sin(t * 2 + x), y - 46 * g * r.uniform(0.6, 1))], fill=(70, 116, 44, 255), width=5)
        arrow(d, (760, 560), (700, 330), GREEN, 12, g)
        tx(d, (880, 480), "しめり気", 42, (190, 230, 150), g)
    end(d, c)


# ---- 1981 年の計算 ----
@rgb_draw
def draw_calc(img, t, c):
    s = state(c, dict(strong=0.0))

    def paint():
        m = cv2.resize((_layers()[0].e > 0).astype(np.uint8) * 255, (1300, 740), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        a = np.full((H, W, 3), (34, 36, 42), np.float32)
        a[110:850, 310:1610] = np.array([8, 26, 18]) + m[..., None] * np.array([18, 74, 46])
        a[110:850:6, 310:1610] *= 0.6
        return sg.grade(a.astype(np.uint8), 0.25)
    img.paste(Image.fromarray(still("calc", dict(a=0), paint)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([306, 106, 1614, 854], outline=(120, 124, 132, 255), width=10)
    k, q = s["strong"], 0.75 + 0.25 * math.sin(t * 4)
    for i in range(8):
        for j in range(4):
            x, y = 560 + i * 110, 770 - j * 115
            arrow(d, (x, y), (x + 22 + 14 * k, y - 46 - 34 * k), (130, 255, 170), 6 + int(6 * k), q * (1.0 if j < 2 else k))
    tx(d, (500, 160), "9,000年前の日ざしで計算", 36, (150, 255, 190), anchor="lm")
    end(d, c, "概念図 ／ Kutzbach 1981 Science")


# ---- 年表 ----
@rgb_draw
def draw_timeline(img, t, c):
    s = state(c, dict(art=0.0, pyramid=0.0, gobero=0.0, lake=0.0, cycle=0.0))
    d = start(img, "night")
    if s["cycle"]:                                            # 230 回(間隔は実際の年代ではない)
        r = np.random.default_rng(12)
        xs = np.cumsum(r.uniform(0.5, 1.5, 232))
        xs = 130 + xs / xs[-1] * 1660
        d.rectangle([120, 330, 1800, 620], fill=(206, 172, 118, 255))
        for x in xs[::-1][:int(230 * s["cycle"])]:
            d.rectangle([x - 2, 330, x + 2, 620], fill=(70, 130, 54, 255))
        tx(d, (190, 680), "800万年前", 42)
        tx(d, (1750, 680), "いま", 42)
        tx(d, (960, 740), "緑の線 ＝ サハラが緑になった時代", 44, (170, 214, 120))
        return end(d, c, "概念図（間隔は実際の年代ではない）／ Larrasoaña ほか 2013")

    def X(y):
        return 1780 - y / 12000 * 1640
    arrow(d, (120, 560), (1830, 560), GREY, 8)
    for y in (12000, 9000, 6000, 3000, 0):
        d.line([(X(y), 545), (X(y), 575)], fill=A(GREY, 1), width=6)
        tx(d, (X(y), 612), f"{y:,}年前" if y else "いま", 38)

    def bar(a, b, y, n, col, k):
        if k > 0.01:
            d.rectangle([X(a), y, X(a) + (X(b) - X(a)) * k, y + 76], fill=A(col, 1))
            tx(d, ((X(a) + X(b)) / 2, y + 38), n, 42, sg.WHITE, k)
    bar(11500, 5000, 300, "巨大な湖が、いっぱいだった", (36, 110, 160), s["lake"])
    bar(9000, 6000, 430, "岩の絵", (150, 62, 48), s["art"])
    for n, y, k in (("ピラミッド", 4600, s["pyramid"]), ("3人の墓", 5300, s["gobero"])):
        if k > 0.01:
            d.line([(X(y), 560), (X(y), 560 - 170 * k)], fill=A(sg.YEL, k), width=7)
            tx(d, (X(y) + 40, 360), n, 46, sg.YEL, k)
    end(d, c, "Armitage ほか 2015・Sereno ほか 2008 ほか")
