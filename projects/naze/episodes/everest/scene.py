"""エベレストの回だけの図。mount(山の断面)・drift(インドが北へ動く地図)・crust(海の底が山の上まで上がる断面)・slab(熱い岩の上のふた)・rock(石の中のかけら)ほか。"""
from __future__ import annotations

import math
from functools import lru_cache, wraps

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from naze import kit
from naze import stage as sg
from naze import worldmap as wm
from naze.config import H, W
from naze.kit import common_fx, state

RED, ORANGE, TEAL, GREY, GREEN = (255, 92, 72), (255, 168, 76), (92, 196, 226), (150, 156, 168), (136, 176, 104)
_LAST = {}


def still(name, s, f):
    """同じ状態の絵は描き直さない。"""
    k = tuple(s.values())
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
    return tuple(col) + (int(255 * min(max(a, 0), 1)),)


def tx(d, xy, s, size=40, col=sg.WHITE, a=1.0, anchor="mm"):
    if a > 0.01:
        sg.stext(d, xy, s, sg.F("YuGothB.ttc", size), A(col, a), anchor=anchor)


def arrow(d, p, q, col, w=12, a=1.0):
    if a > 0.01:
        d.line([p, q], fill=A(col, a), width=w)
        sg.arrow_head(d, p, q, A(col, a), 36)


def lerp(a, b, k):
    return a + (b - a) * k


def mix(a, b, k):
    return tuple(int(lerp(x, y, k)) for x, y in zip(a, b))


def end(d, c, credit="概念図"):
    c.seg["_credit"] = credit
    common_fx(d, c)


@lru_cache(maxsize=None)
def noise(sx, sy, seed):
    n = cv2.GaussianBlur(np.random.default_rng(seed).random((H, W)).astype(np.float32), (0, 0), sigmaX=sx, sigmaY=sy)
    return (n - n.mean()) / (n.std() + 1e-6)


@lru_cache(maxsize=1)
def grain():
    """岩の地の濃淡(横に長い縞とつぶ)。"""
    return (1 + 0.07 * noise(60, 4, 1) + 0.05 * noise(3, 2, 2) + 0.03 * noise(1, 1, 3))[..., None]


@lru_cache(maxsize=1)
def sky():
    y = np.linspace(0, 1, H)[:, None, None]
    a = np.array((38, 74, 122)) * (1 - y) + np.array((158, 190, 212)) * y
    a = np.broadcast_to(a, (H, W, 3)).astype(np.uint8).copy()
    a.flags.writeable = False                                  # 使い回すので、書きかえる側で copy する
    return a


def dark():
    return Image.fromarray(sg.grade(sg.dark_bg((26, 36, 54)), 0.3))


def rocky(a, sk):
    """空でない所だけ岩の濃淡をかける。"""
    f = a.astype(np.float32)
    m = np.any(np.abs(f - sk.astype(np.float32)) > 6, axis=2, keepdims=True)
    return np.clip(np.where(m, f * grain(), f), 0, 255).astype(np.uint8)


# ---- エベレストのまわりの地図(衛星写真は粗いので、標高から色を塗る) ----
@lru_cache(maxsize=1)
def _snow(box):
    g = kit._area(box, ())[0]
    e = cv2.GaussianBlur(g.e, (0, 0), 1.2)
    gy, gx = np.gradient(e, g.ry, g.rx)
    u = np.clip((e - 5500 + 260 * cv2.resize(noise(6, 6, 41), e.shape[::-1])) / 500, 0, 1) * np.clip(1.5 - np.hypot(gx, gy), 0.15, 1)
    k = np.clip((e - 3000) / 2200, 0, 1)[..., None]
    low = np.array((74, 92, 58)) * (1 - k) + np.array((138, 116, 92)) * k
    sh = np.clip(1 + 0.55 * (gx * 0.7 - gy * 0.7), 0.45, 1.35)[..., None]
    g.rgb = np.clip((low * (1 - u[..., None]) + np.array((232, 238, 246)) * u[..., None]) * sh, 0, 255).astype(np.uint8)
    g.e = np.maximum(e - 3000, 30)                             # 低い所をそろえて、画面からはみ出さないようにする


def draw_map(img, t, c):
    a = c.seg["scene"].get("area")
    if a == "ev":
        _snow(tuple(c.st.ep["areas"]["ev"]["box"]))
    kit.draw_map(img, t, c)
    if a == "ev":
        c.seg["_credit"] = "標高: Terrain Tiles(色は、高さから塗った)"


# ---- 山の断面(南が左、北が右) ----
X0, Y0, YT = 1020.0, 900.0, 170.0                             # 頂上の x・海面の y・頂上の y
PPM = (Y0 - YT) / 8849


@lru_cache(maxsize=1)
def _ridge():
    """x(-1400〜3400)ごとの高さ(m)。"""
    x = np.arange(-1400, 3400)
    k = np.interp(x, [-1400, 0, 160, 420, 640, 800, 900, 1020, 1150, 1290, 1500, 1800, 3400], [0, 150, 900, 2800, 4300, 6100, 7600, 8849, 7750, 6600, 5500, 5000, 4900])
    r = np.random.default_rng(4)
    n = sum(np.interp(x, np.arange(-1400, 3500, st), r.normal(0, am, len(np.arange(-1400, 3500, st)))) for st, am in ((120, 170), (37, 80), (11, 32)))
    return x, k + n * np.clip(np.abs(x - X0) / 160, 0, 1) * np.clip(k / 1500, 0, 1)


@numba.njit(parallel=True, fastmath=True, cache=True)
def _mpaint(out, xs, ys, h, sn, n1, n2, n3, gr, lay, hot, hi, fault, grow, ysea, z):
    hh, ww = out.shape[:2]
    for j in numba.prange(hh):
        for i in range(ww):
            x, y = xs[i], ys[j]
            dep = y - (900.0 - h[i] * PPM)
            el = (900.0 - y) / PPM - 500 * grow * math.exp(-((x - 1020.0) / 220) ** 2)
            if dep > 0:
                side = min(max((1020.0 - x) / 60 + 0.5 + 0.5 * n1[j, i], 0), 1)         # 1 = 南の面(日が当たる)
                sh = 0.72 + 0.42 * side + 0.10 * math.sin(x * 0.05 + n1[j, i] * 1.6)
                c0, c1, c2 = 92 * sh, 92 * sh, 100 * sh
                snow = min(max((el - 4300) / 2600 + 0.55 * n2[j, i] - 0.25 * (1 - side), 0), 1) ** 0.7
                if lay > 0.01:
                    lv = el + (x - 1020.0) * 1.9                                       # 北へ傾いた層の、頂上の真下での高さ
                    if lv > 8600:
                        a0, a1, a2 = 182 - 32 * hi, 188 + 26 * hi, 190 + 46 * hi        # 海の石
                    elif lv > 8430:
                        a0, a1, a2 = 214.0, 172.0, 92.0                                # イエローバンド
                    elif lv > 7700:
                        a0, a1, a2 = 98.0, 112.0, 100.0                                # エベレスト層
                    else:
                        wv = (lv + 130 * n3[j, i]) % 1500                              # 片麻岩と、白い花こう岩
                        if lv < 7300 and abs(wv - 700) < 150:
                            a0, a1, a2 = 226.0, 218.0, 208.0
                        else:
                            a0, a1, a2 = 118.0, 84.0, 78.0
                        u = min(max((7700 - lv) / 3200, 0), 1)
                        k = 0.72 * hot
                        a0, a1, a2 = a0 * (1 - k) + (224 + 31 * u) * k, a1 * (1 - k) + (92 + 58 * u) * k, a2 * (1 - k) + (40 + 16 * u) * k
                    b = 1 + 0.05 * math.sin(lv / 26)
                    c0, c1, c2 = c0 * (1 - lay) + a0 * b * lay, c1 * (1 - lay) + a1 * b * lay, c2 * (1 - lay) + a2 * b * lay
                    snow *= 1 - lay
                    if fault > 0.01:
                        k = min(max(1.6 - abs(lv - 8600) * PPM * z / 4, 0), 1) * fault
                        c0, c1, c2 = c0 * (1 - k) + 255 * k, c1 * (1 - k) + 92 * k, c2 * (1 - k) + 72 * k
                w = 0.80 + 0.20 * side
                g = gr[j, i, 0]
                c0, c1, c2 = (c0 * (1 - snow) + 238 * w * snow) * g, (c1 * (1 - snow) + 243 * w * snow) * g, (c2 * (1 - snow) + 250 * (0.4 + 0.6 * w) * snow) * g
            else:
                c0, c1, c2 = sn[j, i, 0], sn[j, i, 1], sn[j, i, 2]
            if y > ysea:
                k = 0.82 if dep <= 0 else 0.35
                c0, c1, c2 = c0 * (1 - k) + 24 * k, c1 * (1 - k) + 88 * k, c2 * (1 - k) + 138 * k
            if abs(y - ysea) * z < 2.5:
                c0, c1, c2 = 214, 238, 250
            out[j, i, 0], out[j, i, 1], out[j, i, 2] = min(max(c0, 0), 255), min(max(c1, 0), 255), min(max(c2, 0), 255)


def _mount(s):
    z = s["z"] ** 1.7
    q = min(max((s["z"] - 1) / 0.6, 0), 1)
    cx, cy, ty = lerp(W / 2, X0, q), lerp(H / 2, YT + 190 / z, q), lerp(H / 2, 420, q)
    xs, ys = (np.arange(W) - W / 2) / z + cx, (np.arange(H) - ty) / z + cy
    rx, rh = _ridge()
    h = np.interp(xs, rx, rh) + 500 * s["grow"] * np.exp(-((xs - X0) / 220) ** 2) - 190 * s["cut"] * np.exp(-((xs - X0) / 60) ** 2)
    out = np.empty((H, W, 3), np.uint8)
    _mpaint(out, xs, ys, h, sky(), noise(16, 34, 7), noise(9, 22, 8), noise(50, 12, 9), grain().astype(np.float32), s["lay"], s["hot"], max(s["lime"], s["top"]), s["fault"], s["grow"],
            Y0 - 8849 * PPM * s["sea"] if s["sea"] > 0.001 else 1e9, z)

    def px(x, m):
        return (x - cx) * z + W / 2, (Y0 - m * PPM - cy) * z + ty
    return Image.fromarray(sg.grade(out, 0.25)), px, z


MT = dict(z=1.0, lay=0.0, sea=0.0, hot=0.0, top=0.0, lime=0.0, cut=0.0, grow=0.0, fault=0.0, core=0.0, gps=0.0, limit=0.0, wind=0.0, q=0.0)


@rgb_draw
def draw_mount(img, t, c):
    s = state(c, MT)
    im, px, z = still("mount", {k: s[k] for k in ("z", "lay", "sea", "hot", "top", "lime", "cut", "grow", "fault")}, lambda: _mount(s))
    img.paste(im, (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    T = c.seg["start"] + t
    sx, sy = px(X0, 8849 + 500 * s["grow"] - 190 * s["cut"])
    if s["lay"] > 0.5:                                        # 層の名前は右の余白に、線でつなぐ
        rows = [(8730, "海の石（石灰岩）", TEAL), (8515, "イエローバンド", (232, 192, 108)), (8060, "少し焼けた岩", (164, 186, 164)), (7000, "深くで焼けた岩", ORANGE if s["hot"] > 0.5 else (226, 176, 160))]
        n = 0
        for i, (m, name, col) in enumerate(rows):
            x, y = px(X0 - 4 - i * 3, m + 500 * s["grow"])
            if y > 800 or (z < 2 and i in (1, 2)):
                continue
            X, Y = 1400, sy + 70 + n * 100
            n += 1
            d.line([(x, y), (X - 60, Y), (X - 16, Y)], fill=A(col, 0.9), width=4)
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=A(col))
            tx(d, (X, Y), name, 40, col, 1, "lm")
    if s["wind"] > 0.01:
        for i in range(16):
            u = (T * 0.55 + i * 0.137) % 1
            y = sy - 60 + (i * 53) % 260
            x = sx - 620 + 1100 * u
            d.line([(x, y), (x + 120, y - 8)], fill=A((235, 244, 252), 0.75 * s["wind"] * math.sin(math.pi * u)), width=4)
        for i in range(10):
            u = (T * 0.5 + i * 0.1) % 1
            x, y = sx + 20 + 380 * u, sy + 20 + 60 * u + 90 * u * u + (i % 3) * 12
            d.rectangle([x - 4, y - 4, x + 4, y + 4], fill=A((206, 214, 216), s["wind"] * (1 - u)))
    if s["gps"] > 0.01 or s["grow"] > 0.02:
        k = max(s["gps"], min(1, s["grow"] * 3))
        for i in (-1, 0, 1):
            o = 12 * math.sin(T * 2.2 + i)
            arrow(d, (sx + i * 150, 800 + o), (sx + i * 150, 660 + o), sg.YEL, 14, k)
    if s["limit"] > 0.01:
        y = sy - 34
        for x in range(200, 1760, 44):
            d.line([(x, y), (x + 24, y)], fill=A(RED, s["limit"]), width=6)
        tx(d, (430, y + 44), "高さの、限り？", 46, RED, s["limit"])
    if s["core"] > 0.01:
        x, y = px(X0, 5600)
        k = s["core"]
        d.ellipse([x - 260 * k, y - 120 * k, x + 260 * k, y + 120 * k], outline=A(sg.YEL, k), width=8)
    if s["hot"] > 0.5 and z > 1.5:
        a = (s["hot"] - 0.5) * 2
        tx(d, (300, 400), "250℃以上", 54, TEAL, a)
        tx(d, (300, 800), "650℃以上", 60, ORANGE, a)
    if s["q"] > 0.01:
        tx(d, (300, 600), "？", 130, sg.YEL, s["q"])
    if s["fault"] > 0.5:
        x, y = px(X0 - 30, 8650)
        tx(d, (max(x - 260, 330), y + 10), "断層", 56, RED, (s["fault"] - 0.5) * 2)
    end(d, c, "概念図(横の長さと、層の傾きは、見やすく変えてある)")


# ---- 5 つの謎(説の札の代わり) ----
QS = ["海が来た？", "いつの海？", "なぜ沈まない？", "なぜ消えない？", "なぜ焼けない？"]


def _peak(d):
    x, h = _ridge()
    p = [(float(a), float(Y0 - b * PPM)) for a, b in zip(x[1400:3321:4], h[1400:3321:4])]
    d.polygon(p + [(W, H), (0, H)], fill=(44, 52, 68))
    d.line(p, fill=(190, 204, 220), width=5)


def _step(i):
    """i 番目の謎の場所(南の斜面。5 つ目は頂上)。"""
    if i == 4:
        return X0, YT
    x, h = _ridge()
    j = int(np.argmin(np.abs(h[1400:1400 + int(X0)] - (900 + i * 1900))))
    return float(j), float(Y0 - h[1400 + j] * PPM)


@rgb_draw
def draw_hypo(img, t, c):
    img.paste(dark(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    _peak(d)
    now = c.seg["scene"].get("now", 0)
    if now:
        a, b = _step(now - 1), _step(now)
        k = min(t / 1.6, 1)
        d.line([a, (lerp(a[0], b[0], k), lerp(a[1], b[1], k))], fill=A(sg.YEL, 0.9), width=10)
    for i, q in enumerate(QS):
        x, y = _step(i)
        r = 30 + (6 * math.sin(t * 3) if i == now else 0)
        d.ellipse([x - r, y - r, x + r, y + r], fill=A(sg.YEL if i == now else ((120, 220, 140) if i < now else GREY)))
        tx(d, (x, y), str(i + 1), 34)
        k = min(t / 0.5, 1)
        if i == now:
            tx(d, (x + 60 + 20 * k, y + (40 if i == 4 else -8)), q, 76, sg.YEL, k, "lm")
        elif i < now:
            tx(d, (x + 50, y + 6), q, 36, GREY, 1, "lm")
    end(d, c)


# ---- 1924 年の斜面 ----
@rgb_draw
def draw_climb(img, t, c):
    s = state(c, dict(steps=0.0, odell=0.0, look=0.0, pair=0.0, cloud=0.0, summit=0.0))
    T = c.seg["start"] + t
    if "steps" in str(c.seg["fx"]) or s["steps"] > 0.01:
        img.paste(dark(), (0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        _peak(d)
        for i in range(5):
            k = min(max(s["steps"] - i, 0), 1)
            x, y = _step(i)
            if k > 0.01:
                d.ellipse([x - 34 * k, y - 34 * k, x + 34 * k, y + 34 * k], fill=A(sg.YEL, k))
                tx(d, (x, y), str(i + 1), 40, sg.WHITE, k)
        return end(d, c)
    img.paste(Image.fromarray(sg.grade(sky(), 0.3)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def Y(m):                                                 # 高さ(m) → y
        return 190 + (8849 - m) * 0.40
    x = np.arange(0, W + 1, 12)
    h = np.interp(x, [0, 300, 620, 900, 1180, 1330, 1500, 1700, 1920], [7300, 7650, 7900, 7960, 8420, 8520, 8849, 8400, 7900]) + np.random.default_rng(11).normal(0, 12, len(x))
    h[125] = 8849
    p = [(int(a), Y(b)) for a, b in zip(x, h)]
    d.polygon(p + [(W, H), (0, H)], fill=(82, 88, 100))
    for q in range(1, 8):                                     # 斜面の岩の段
        for off, col, al, w in ((0, (58, 62, 74), 0.8, 7), (9, (216, 226, 236), 0.35, 5)):
            d.line([(a, b + q * 92 + off + 14 * math.sin(a * 0.011 + q * 2)) for a, b in p], fill=A(col, al), width=w)
    d.line(p, fill=(236, 242, 248), width=10)
    for m in (7500, 8000, 8500):
        d.line([(150, Y(m)), (196, Y(m))], fill=A(sg.WHITE), width=5)
        tx(d, (210, Y(m)), f"{m:,}m", 36, sg.WHITE, 1, "lm")
    ox, oy = 640, Y(7905)
    if s["odell"] > 0.01:
        k = s["odell"]
        d.ellipse([ox - 16, oy - 26, ox + 16, oy + 6], fill=A(sg.YEL, k))
        tx(d, (ox + 10, oy + 70), "オデル 約7,900m", 46, sg.YEL, k)
    px_, py_ = 1255, Y(8490)
    if s["look"] > 0.01:
        n = 24
        for i in range(0, int(n * s["look"]), 2):
            a, b = i / n, (i + 1) / n
            d.line([(lerp(ox + 30, px_ - 60, a), lerp(oy - 30, py_ - 20, a)), (lerp(ox + 30, px_ - 60, b), lerp(oy - 30, py_ - 20, b))], fill=A(sg.YEL, 0.9), width=6)
    if s["pair"] > 0.01:
        for i in (0, 1):
            X = px_ + i * 46 + 6 * ((T * 0.4) % 1)
            d.ellipse([X - 9, py_ - 34 - i * 12, X + 9, py_ - 8 - i * 12], fill=A((18, 20, 26), s["pair"]))
        d.ellipse([px_ - 60, py_ - 100, px_ + 110, py_ + 40], outline=A(sg.YEL, s["pair"]), width=6)
    cl = max(s["cloud"], 0.8 * (1 - s["pair"]) if s["odell"] > 0.01 and not s["summit"] else 0)
    if cl > 0.01:
        n = np.clip(0.75 + 0.35 * np.roll(noise(120, 50, 21), int(T * 22), 1), 0, 1)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        al = np.clip(n * np.exp(-(((xx - 1330) / 520) ** 2 + ((yy - 330) / 210) ** 2)) * 1.5 * cl, 0, 0.97)[..., None]
        img.paste(Image.fromarray((np.asarray(img) * (1 - al) + np.array((226, 232, 238)) * al).astype(np.uint8)), (0, 0))
        d = ImageDraw.Draw(img, "RGBA")
    if s["summit"] > 0.01:
        k = s["summit"]
        d.line([(1500, 190), (1500, 190 - 80 * k)], fill=A(sg.YEL, k), width=7)
        d.ellipse([1486, 176, 1514, 204], fill=A(sg.YEL, k))
        tx(d, (1535, 150), "頂上 8,849m", 46, sg.YEL, k, "lm")
    end(d, c, "概念図 ／ 1924年の記録: Merton College, Oxford")


# ---- 貝の歩み ----
def shell(d, x, y, r, a=1.0):
    pts = [(x + r * math.cos(v) * 1.15, y - r * 0.9 * math.sin(v)) for v in np.linspace(0, math.pi, 25)]
    pts += [(x - r * 1.15 + r * 2.3 * u, y + r * 0.3 * math.sin(math.pi * u)) for u in np.linspace(0, 1, 9)]
    d.polygon(pts, fill=A((232, 208, 172), a), outline=A((120, 90, 62), a), width=max(2, int(r / 16)))
    for v in np.linspace(0.25, math.pi - 0.25, 9):
        d.line([(x, y + r * 0.2), (x + r * math.cos(v) * 1.12, y - r * 0.87 * math.sin(v))], fill=A((150, 112, 78), a), width=max(2, int(r / 20)))


@lru_cache(maxsize=2)
def _ground(kind):
    if kind == "sand":
        a = np.full((H, W, 3), (206, 178, 130), np.float32) * grain()
        a[:430] = (36, 104, 142)
        a[430:450] = (120, 180, 196)
    else:
        a = np.zeros((H, W, 3), np.float32)
        yy = np.arange(H)[:, None] + 16 * np.sin(np.arange(W)[None] * 0.004)
        a[yy < 150] = (112, 142, 80)
        for i, q in enumerate([(196, 164, 118), (172, 138, 98), (206, 178, 132), (156, 124, 90), (188, 152, 110), (144, 112, 84)]):
            a[yy >= 150 + i * 130] = q
        a = a * grain()
    return sg.grade(np.clip(a, 0, 255).astype(np.uint8), 0.3)


@rgb_draw
def draw_cockle(img, t, c):
    s = state(c, dict(walk=0.0, days=0.0, layers=0.0))
    T = c.seg["start"] + t
    lay = s["layers"] > 0.01 or "layers" in str(c.seg["fx"])
    img.paste(Image.fromarray(_ground("layer" if lay else "sand")), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if lay:
        r = np.random.default_rng(2)
        for i in range(4):
            k = min(max(s["layers"] * 4 - i, 0), 1)
            y = 350 + i * 130
            for x in np.arange(420, 1800, 150) + r.uniform(-50, 50, 10):
                shell(d, x, y - 16 * math.sin(x * 0.004), 34, k)
            tx(d, (200, y), f"{i + 1}段目", 42, sg.YEL, k)
        return end(d, c, "概念図 ／ レオナルド・ダ・ビンチの手稿")
    x, y = 480 + 620 * s["walk"] + 8 * math.sin(T * 1.4), 640
    d.line([(440, y + 34), (x - 60, y + 34)], fill=A((150, 118, 80)), width=40)
    d.line([(440, y + 18), (x - 60, y + 18)], fill=A((232, 208, 160)), width=8)
    shell(d, x, y + 10, 110)
    if s["days"] > 0.01:
        d.rectangle([130, 745, 1790, 875], fill=A((14, 18, 28), 0.82))
        d.line([(170, 845), (1750, 845)], fill=A(GREY), width=8)
        tx(d, (1750, 795), "山 約400km先", 40, sg.WHITE, 1, "rm")
        d.ellipse([160, 835, 180, 855], fill=A(sg.YEL))
        tx(d, (170, 795), "海から、40日で、ここまで" if s["days"] > 0.6 else "海", 40, sg.YEL, 1, "lm")
    end(d, c, "概念図 ／ レオナルド・ダ・ビンチの手稿")


# ---- インドが北へ動く地図 ----
DB = (10.0, -62.0, 154.0, 52.0)
PD = 18.0


@lru_cache(maxsize=1)
def _dr():
    rgb = wm.bluemarble(DB, PD).astype(np.float32)
    h, w = rgb.shape[:2]
    land, cut = np.zeros((h, w), np.uint8), np.zeros((h, w), np.uint8)

    def P(q):
        return np.array([((x - DB[0]) * PD, (DB[3] - y) * PD) for x, y in q], np.int32)
    for k in ("IND", "PAK", "BGD", "NPL", "BTN", "LKA"):
        for q in wm.shapes(k):
            q = q[0] if np.ndim(q[0][0]) else q
            cv2.fillPoly(land, [P(q)], 1)
    cv2.fillPoly(cut, [P([(67, 27), (74, 31), (80, 29.5), (88, 27.5), (95, 27.5), (95, 3), (66, 3)])], 1)    # 山なみより南だけをインドとする
    ind = land * cut
    sea = np.array((12, 46, 84), np.float32) * (1 + 0.05 * cv2.resize(noise(30, 30, 31), (w, h)))[..., None]
    hole = cv2.dilate(ind, np.ones((15, 15), np.uint8))
    now = np.where((rgb.sum(2) < 120)[..., None], sea, np.clip(rgb * 1.5, 0, 255)).astype(np.float32)
    asia = np.where((hole > 0)[..., None], sea, now).astype(np.float32)
    tib = rgb[int((DB[3] - 37) * PD):int((DB[3] - 31) * PD), int((80 - DB[0]) * PD):int((94 - DB[0]) * PD)] * 1.35
    tib = tib.mean((0, 1)) * (1 + 0.10 * cv2.resize(noise(14, 8, 33), (w, h)) + 0.05 * cv2.resize(noise(3, 3, 34), (w, h)))[..., None]    # チベットの色の地
    return asia, now, ind.astype(np.float32), tib.astype(np.float32), P


def _drift(s):
    asia, now, ind, tib, P = _dr()
    h, w = ind.shape
    t = s["t"]
    v = np.float32(min(t / 8, 1))
    a = now * (1 - v) + asia * v if v < 1 else asia                # いまの形に着いたら、元の写真に戻す
    ext = 14 * min(t / 50, 1)                                 # 昔のアジアの南のふちは、いまより南にあった
    if ext > 0.05:
        m = np.zeros((h, w), np.float32)
        e = [(x, y - ext * max(math.sin(math.pi * min(max((x - 62) / 40, 0), 1)), 0) ** 0.8) for x, y in [(62, 27), (67, 27), (74, 29), (80, 29.5), (88, 28), (95, 27.5), (101, 25)]]
        cv2.fillPoly(m, [P([(62, 30), (74, 36), (101, 32)] + e[::-1])], 1.0)
        k = cv2.GaussianBlur(m, (0, 0), 3)[..., None] * (asia.sum(2) < 260)[..., None]
        a = a * (1 - k) + tib * k
    lat = 27.0 * min(t / 50, 1) + 30.6 * max((t - 50) / 30, 0)  # 8,000万年前で約 6,400km 南。5,000万年前に、北の岸がアジアのふちに着く
    M_ = cv2.getRotationMatrix2D(((79 - DB[0]) * PD, (DB[3] - 20) * PD), -26 * t / 80, 1.0)
    M_[0, 2] -= 5 * PD * t / 80
    M_[1, 2] += lat * PD
    g = 17 * min(t / 45, 1)                                    # 北の岸の、浅い海の底
    free = (a.sum(2) < 200)[..., None]
    if g > 0.1:
        sh = np.zeros((h, w), np.float32)
        cv2.fillPoly(sh, [P([(70, 24), (68.5, 25 + g), (76, 29 + g), (87, 26 + g), (92, 23)])], 1.0)
        sm = cv2.warpAffine(cv2.GaussianBlur(sh, (0, 0), 4), M_, (w, h))[..., None] * np.float32(0.85) * free
        a = a * (1 - sm) + np.array(mix((62, 128, 148), (110, 226, 236), s["shelf"]), np.float32) * sm
    im = cv2.warpAffine(ind, M_, (w, h))[..., None]
    a = a * (1 - im) + cv2.warpAffine(now, M_, (w, h), flags=cv2.INTER_LINEAR) * im
    q = min(max((s["z"] - 1) / 0.5, 0), 1)
    full = 104 + 32 * min(t / 60, 1)
    vw = lerp(full, 84, q)                        # 画面の幅(度)
    cy = lerp(lerp(16, -15, min(t / 80, 1)), 22 - lat, q)
    cx = lerp(92, 78, q)
    k = W / (vw * PD)
    V = np.array([[k, 0, W / 2 - (cx - DB[0]) * PD * k], [0, k, H / 2 - (DB[3] - cy) * PD * k]], np.float32)
    out = cv2.warpAffine(np.clip(a, 0, 255).astype(np.uint8), V, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)

    def px(lo, la):
        return (lo - DB[0]) * PD * k + V[0, 2], (DB[3] - la) * PD * k + V[1, 2]

    def ip(lo, la):
        r = M_ @ np.array([(lo - DB[0]) * PD, (DB[3] - la) * PD, 1])
        return r[0] * k + V[0, 2], r[1] * k + V[1, 2]
    return Image.fromarray(sg.grade(out, 0.3)), px, ip


@rgb_draw
def draw_drift(img, t, c):
    s = state(c, dict(t=80.0, z=1.0, shelf=0.0, ruler=0.0, japan=0.0))
    im, px, ip = still("drift", {k: s[k] for k in ("t", "z", "shelf")}, lambda: _drift(s))
    img.paste(im, (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    T = c.seg["start"] + t
    x, y = ip(79, 20)
    tx(d, (x, y), "インド", 54)
    x2, y2 = px(92, 36)
    if y2 > 170:
        tx(d, (x2, y2), "アジア", 54)
    if s["t"] > 2:
        xx, yy = ip(69, 24)
        o = 10 * math.sin(T * 3)
        arrow(d, (xx - 90, yy + 140 + o), (xx - 90, yy + 20 + o), sg.YEL, 14)
    if s["shelf"] > 0.01:
        xx, yy = ip(86, 35)
        tx(d, (xx + 60, yy), "浅い海の底", 46, TEAL, s["shelf"], "lm")
    if s["ruler"] > 0.01:
        a, b = ip(79, 28), px(86, 29)
        xx = max(a[0], b[0]) + 200
        yb = lerp(a[1], b[1], s["ruler"])
        d.line([(xx, a[1]), (xx, yb)], fill=A(sg.YEL), width=8)
        for yy in (a[1], yb):
            d.line([(xx - 24, yy), (xx + 24, yy)], fill=A(sg.YEL), width=8)
        tx(d, (xx + 34, (a[1] + b[1]) / 2), "約6,400km", 60, sg.YEL, s["ruler"], "lm")
    if s["japan"] > 0.01:
        k = s["japan"]
        sc = W / 104 / 111                                     # 1km の画素
        d.rectangle([1080, 600, 1880, 850], fill=A((10, 14, 22), 0.75 * k))
        for j, (n, km, col) in enumerate((("ぶつかったあとの、近づき", 3600, sg.YEL), ("日本列島の長さ 約3,000km", 3000, TEAL))):
            yy = 680 + j * 110
            d.rectangle([1130, yy, 1130 + km * sc * k, yy + 26], fill=A(col))
            tx(d, (1130, yy - 28), n, 36, col, k, "lm")
    yv = int(round(s["t"]))
    d.rounded_rectangle([W / 2 - 230, 34, W / 2 + 230, 128], 10, fill=(10, 12, 16, 190), outline=A(sg.YEL, 0.8), width=2)
    tx(d, (W / 2, 81), "いま" if yv < 1 else f"{yv * 100:,}万年前", 54)
    end(d, c, "概念図(海岸線は、いまの形)／ USGS・van Hinsbergen ほか 2012 ／ NASA Blue Marble")


# ---- 海の底が、山の上まで上がる断面 ----
CR = dict(up=0.0, old=0.0, sink=0.0, close=0.0, jam=0.0, push=0.0, double=0.0, thick=0.0, z=1.0, shovel=0.0, peel=0.0, skin=0.0)
SY = 430                                                       # 海面の y


def _crust(s, T):
    cl, pe = max(s["close"], s["up"]), max(s["peel"], s["up"])
    db = max(s["double"], 0.35 * s["jam"], 0.5 * s["up"])
    sk = sky()
    a = sk.copy()
    a[SY:] = (96, 50, 40)                                      # マントル
    im = Image.fromarray(a)
    d = ImageDraw.Draw(im)
    jx = 1180                                                  # アジアの端
    ix = lerp(520, jx - 10, cl)                                # インドの端
    d.polygon([(ix - 130, SY), (jx + 40, SY), (jx + 20, SY + 190), (ix - 40, SY + 130)], fill=(28, 96, 146))            # 海
    y0 = SY + 110
    fl = [(ix - 20, y0), (jx - 60, y0 + 30), (jx + 130, y0 + 130), (jx + 470, y0 + 470), (jx + 400, y0 + 530), (jx + 60, y0 + 190), (jx - 100, y0 + 88), (ix - 20, y0 + 66)]
    if cl > 0.5:                                               # 海が消えたあと、重い板は深くへ離れる
        fl = [(x, y + 520 * (cl - 0.5)) for x, y in fl]
    d.polygon(fl, fill=(58, 62, 76))
    if s["sink"] > 0.01:                                       # 板のしま(動いて見える)
        xs, ys = [p[0] for p in fl[:4]], [p[1] for p in fl[:4]]
        for i in range(22):
            xx = lerp(xs[0] + 40, xs[3], ((i / 22) + T * 0.03) % 1)
            yy = float(np.interp(xx, xs, ys))
            d.line([(xx, yy + 4), (xx - 34, yy + 56)], fill=(98, 104, 122), width=5)
    th = 150                                                   # ふつうの陸の厚さ
    tk = th * (1 + 0.15 * db)
    top = SY - 40 - 120 * max(db, 0.6 * pe)                    # チベットの地面
    d.polygon([(jx, SY + 10), (jx + 90, top + 10), (jx + 260, top), (W, top), (W, SY - 30 + tk), (jx + 60, SY - 30 + tk), (jx - 10, SY + 80)], fill=(150, 112, 86))
    nx = jx + 620 * db                                         # もぐりこんだインドの先
    yb = SY - 20 + tk * 0.98
    ic = (126, 98, 120)
    if db > 0.01:
        d.polygon([(ix - 60, SY + 20), (jx + 30, yb - 20), (nx, yb), (nx + 50, yb + 70), (nx - 20, yb + th * 0.9), (jx, yb + th * 0.9), (ix - 200, SY + th)], fill=ic)
    d.polygon([(0, SY - 22), (ix - 130, SY - 20), (ix - 60, SY + 22), (ix, SY + 96), (ix - 16, SY + th), (0, SY + th)], fill=ic)
    hi = max(s["old"], s["skin"])
    lc = mix((176, 180, 176), (120, 222, 240), hi)
    pk = None
    if pe < 0.98:                                              # 岸に積もった海の石(うすい皮)
        d.line([(ix - 60 - 420 * (1 - pe), SY - 8), (ix - 130, SY - 8), (ix - 56, SY + 28), (ix - 2, SY + 92)], fill=lc, width=int(16 + 6 * hi), joint="curve")
    n = 5
    for i in reversed(range(n)):                               # はがれた皮が重なって山になる(北の物ほど高い)
        k = min(max(pe * n - i, 0), 1)
        if k <= 0:
            continue
        bx = jx + 50 - i * 92
        hh = (300 - i * 52) * (0.35 + 0.65 * pe) * k
        p = [(bx - 170, SY + 70), (bx + 60, SY - 20 - hh), (bx + 170, SY - hh * 0.5), (bx + 80, SY + 110)]
        d.polygon(p, fill=mix((132, 104, 92), (160, 126, 100), i % 2), outline=(70, 52, 46))
        if i == 0:
            d.polygon([p[1], (p[1][0] + 70, p[1][1] + hh * 0.32 + 10), (p[1][0] + 40, p[1][1] + hh * 0.32 + 26), (p[1][0] - 34, p[1][1] + 46)], fill=lc)
            pk = p[1]
    g = rocky(np.asarray(im), sk)
    if s["z"] > 1.01:
        k = s["z"]
        g = cv2.warpAffine(g, np.array([[k, 0, W / 2 - (ix - 60) * k], [0, k, 590 - (SY - 30) * k]], np.float32), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    return Image.fromarray(sg.grade(g, 0.25)), ix, jx, pk, top, yb + th * 0.9


@rgb_draw
def draw_crust(img, t, c):
    s = state(c, CR)
    T = c.seg["start"] + t
    q = dict(s, T=int(T * 15) if s["sink"] > 0.01 else 0)
    for k in ("push", "thick", "shovel"):
        q.pop(k)
    im, ix, jx, pk, top, bot = still("crust", q, lambda: _crust(s, q["T"] / 15))
    img.paste(im, (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    z = s["z"]
    pe = max(s["peel"], s["up"])

    def P(x, y):
        return ((x - ix + 60) * z + W / 2, (y - SY + 30) * z + 590) if z > 1.01 else (x, y)
    x, y = P(ix - 330, SY + 60)
    tx(d, (max(x, 240), y), "インド", 50)
    x, y = P(1640 if z < 1.01 else jx + 300, (top + SY + 150) / 2)
    if x < W - 90:
        tx(d, (x, y), "アジア", 50)
    if max(s["close"], s["up"]) < 0.5 and z < 1.01:
        tx(d, ((ix + jx) / 2, SY + 62), "海", 46, (206, 232, 246))
    if s["old"] > 0.5 and pe < 0.3:
        x, y = P(ix - 130, SY - 10)
        tx(d, (x - 60, y - 84), "4億5千万年前の、海の底", 42, TEAL, 1)
        d.line([(x - 60, y - 56), (x - 20, y - 6)], fill=A(TEAL), width=4)
    if pk and pe > 0.6:
        x, y = P(*pk)
        tx(d, (x - 60, max(y - 20, 190)), "海の底だった石", 44, TEAL, min(1, (pe - 0.6) * 4), "rm")
    if s["sink"] > 0.3:
        for i in range(2):
            o = 14 * math.sin(T * 2 + i)
            arrow(d, (jx + 190 + i * 130 + o, SY + 200 + i * 130 + o), (jx + 260 + i * 130 + o, SY + 270 + i * 130 + o), sg.YEL, 12)
    if max(s["push"], s["jam"], s["close"]) > 0.05:
        o = 14 * math.sin(T * 2.4)
        x, y = P(ix - 560, SY + 110)
        x = max(x, 90)
        arrow(d, (x + o, y), (x + 200 + o, y), sg.YEL, 18, max(s["push"], s["jam"], min(1, s["close"] * 4)))
    if s["jam"] > 0.5 and s["double"] < 0.3 and pe < 0.1 and s["shovel"] < 0.2 and z < 1.01:
        r = 46 + 8 * math.sin(T * 5)
        d.ellipse([jx - 10 - r, SY + 60 - r, jx - 10 + r, SY + 60 + r], outline=A(RED), width=9)
    if s["double"] > 0.5:
        tx(d, (jx + 270, SY + 235), "もぐりこんだ、インド", 44, (236, 206, 232), (s["double"] - 0.5) * 2)
    if s["thick"] > 0.01:
        k = s["thick"]
        x, e = 1800, lerp(top, bot, k)
        d.line([(x, top), (x, e)], fill=A(sg.YEL), width=9)
        for yy in (top, e):
            d.line([(x - 26, yy), (x + 26, yy)], fill=A(sg.YEL), width=9)
        tx(d, (x - 10, top - 50), "約70km", 64, sg.YEL, k, "rm")
    if s["shovel"] > 0.01:
        x, y = P(jx + 60, SY - 10)
        k = s["shovel"]
        d.line([(x + 60, y - 230), (x + 10, y - 60), (x - 50, y + 50)], fill=A((240, 200, 60), k), width=24, joint="curve")
        d.line([(x + 46, y - 180), (x + 330, y - 300)], fill=A((214, 218, 226), k), width=20)
        tx(d, (x + 90, y - 110), "シャベル", 46, (240, 200, 60), k, "lm")
    if s["skin"] > 0.5 and pk:
        x, y = P(*pk)
        d.ellipse([x - 90, y - 40, x + 150, y + 150], outline=A(sg.YEL, (s["skin"] - 0.5) * 2), width=8)
    end(d, c, "概念図(縦と横の長さは、見やすく変えてある)")


# ---- 石の中のかけら(顕微鏡で見た形の図) ----
@lru_cache(maxsize=2)
def _cells(n, seed):
    r = np.random.default_rng(seed)
    sd = cv2.Subdiv2D((0, 0, W // 2 + 1, H // 2 + 1))
    sd.insert([tuple(map(float, p)) for p in r.uniform(0, 1, (n, 2)) * np.array([W / 2, H / 2])])
    a = np.zeros((H // 2, W // 2, 3), np.uint8)
    for f in sd.getVoronoiFacetList([])[0]:
        v = int(r.integers(150, 196))
        cv2.fillConvexPoly(a, f.astype(np.int32), (v, v - 6, v - 24), cv2.LINE_AA)
        cv2.polylines(a, [f.astype(np.int32)], True, (104, 100, 90), 1, cv2.LINE_AA)
    return cv2.resize(a, (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32)


def _rock(s):
    base = (_cells(1500, 3) * (1 - s["melt"]) + _cells(90, 5) * s["melt"] * np.array((0.96, 0.84, 0.78))) * grain()
    vis = (1 - s["fade"]) * (1 - 0.85 * s["melt"])
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    dk, lt = (70, 58, 50), (238, 232, 214)
    k = s["crinoid"] * vis
    if k > 0.01:                                               # ウミユリの茎: 輪切り(穴のある円い板)と、縦に並んだ板
        x, y, r = 690, 420, 120
        d.ellipse([x - r, y - r, x + r, y + r], fill=A(lt, k), outline=A(dk, k), width=7)
        for v in np.linspace(0, 2 * math.pi, 30, endpoint=False):
            d.line([(x + r * 0.66 * math.cos(v), y + r * 0.66 * math.sin(v)), (x + r * 0.92 * math.cos(v), y + r * 0.92 * math.sin(v))], fill=A((150, 138, 118), k), width=5)
        d.polygon([(x + (40 if i % 2 else 20) * math.sin(i * math.pi / 5), y - (40 if i % 2 else 20) * math.cos(i * math.pi / 5)) for i in range(10)], fill=A(dk, k))
        for i in range(7):
            xx, yy = 520 + i * 38, 690 + i * 11
            d.polygon([(xx, yy - 52), (xx + 32, yy - 43), (xx + 32, yy + 61), (xx, yy + 52)], fill=A(lt, k), outline=A(dk, k), width=5)
    k = s["trilo"] * vis
    if k > 0.01:                                               # 三葉虫: 3 つの山に並んだ、うすい殻の切り口と、背中のかけら
        pt = [(1090 + u * 400, 420 - 66 * abs(math.sin(u * 3 * math.pi)) ** 0.8) for u in np.linspace(0, 1, 70)]
        d.line(pt, fill=A(dk, k), width=20, joint="curve")
        d.line(pt, fill=A((244, 224, 180), k), width=9, joint="curve")
        for j in range(3):
            for i in range(5):
                xx, yy = 1130 + j * 106, 560 + i * 40 + (0 if j == 1 else 10)
                d.rounded_rectangle([xx, yy, xx + 98, yy + 32], 12, fill=A((218, 190, 142), k), outline=A(dk, k), width=4)
    o = np.asarray(ov).astype(np.float32)
    al = o[..., 3:] / 255
    a = (base * (1 - al) + o[..., :3] * al).astype(np.float32)
    if s["shear"] > 0.01:                                      # ずれて引きのばされる
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        q = s["shear"]
        a = cv2.remap(a, (xx + q * (0.9 * (yy - 560) + 60 * np.sin(yy * 0.05))).astype(np.float32), (560 + (yy - 560) * (1 + 1.3 * q) + q * 16 * np.sin(xx * 0.02)).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    m = np.zeros((H, W), np.uint8)
    cv2.circle(m, (1000, 510), 600, 255, -1, cv2.LINE_AA)      # 顕微鏡の丸い視野
    mk = cv2.GaussianBlur(m, (0, 0), 2)[..., None] / 255
    out = a * mk + np.array((12, 14, 20)) * (1 - mk) + np.array((46, 6, -16)) * s["melt"] * mk
    return Image.fromarray(sg.grade(np.clip(out, 0, 255).astype(np.uint8), 0.2))


@rgb_draw
def draw_rock(img, t, c):
    s = state(c, dict(crinoid=0.0, trilo=0.0, fade=0.0, melt=0.0, shear=0.0, sway=0.0))
    img.paste(still("rock", {k: s[k] for k in ("crinoid", "trilo", "fade", "melt", "shear")}, lambda: _rock(s)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    T = c.seg["start"] + t
    vis = (1 - s["fade"]) * (1 - s["melt"]) * (1 - s["shear"])
    tx(d, (350, 420), "ウミユリ", 52, sg.YEL, s["crinoid"] * vis, "rm")
    tx(d, (350, 478), "茎のかけら", 36, sg.WHITE, s["crinoid"] * vis, "rm")
    tx(d, (1620, 480), "三葉虫", 52, sg.YEL, s["trilo"] * vis, "lm")
    tx(d, (1620, 538), "殻のかけら", 36, sg.WHITE, s["trilo"] * vis, "lm")
    if s["sway"] > 0.01:                                       # 生きていたときの姿
        k = s["sway"]
        d.rectangle([1110, 250, 1850, 880], fill=A((16, 62, 96), 0.97 * k))
        sw = 26 * math.sin(T * 1.1)
        stem = [(1480 + sw * u ** 2, 870 - 330 * u) for u in np.linspace(0, 1, 24)]
        for x, y in stem:
            d.rounded_rectangle([x - 15, y - 6, x + 15, y + 7], 4, fill=A((236, 210, 160), k), outline=A((130, 96, 66), k))
        x, y = stem[-1]
        for i in range(-5, 6):
            q = [(x + i * 8 + math.sin(i * 0.28) * 210 * u ** 1.3 + sw * 0.8 * u, y - 10 - 215 * u * math.cos(i * 0.19)) for u in np.linspace(0, 1, 16)]
            d.line(q, fill=A((240, 170, 120), k), width=9, joint="curve")
            for u in range(3, 16):
                d.line([(q[u][0] - 15, q[u][1] - 9), q[u], (q[u][0] + 15, q[u][1] - 9)], fill=A((240, 190, 150), k), width=3)
        d.ellipse([x - 48, y - 34, x + 48, y + 30], fill=A((224, 140, 96), k))
        tx(d, (1140, 800), "ウミユリ", 50, sg.YEL, k, "lm")
        tx(d, (1140, 850), "海の底に立つ", 34, sg.WHITE, k, "lm")
    end(d, c, "形の図(実物の写真ではない)／ Sakai ほか 2005・Myrow ほか 2009")


# ---- 年代の帯 ----
@rgb_draw
def draw_age(img, t, c):
    s = state(c, dict(axis=0.0, trilo=0.0, india=0.0, gap=0.0, summit=0.0, dino=0.0, pre=0.0))
    if s["pre"]:                                   # 冒頭は、2 つの年を先に出しておく
        s["trilo"] = s["india"] = min(t / 0.8, 1)
    img.paste(dark(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def X(y):                                                 # y は億年前
        return 1750 - y / 5 * 1560
    k = max(s["axis"], min(t / 0.8, 1))
    arrow(d, (120, 640), (120 + 1720 * k, 640), GREY, 9)
    for y in range(0, 6):
        tx(d, (X(y), 696), f"{y}億年前" if y else "いま", 40, sg.WHITE, k)
        d.line([(X(y), 622), (X(y), 658)], fill=A(GREY, k), width=6)
    for y, n, sub, col, q, h in ((2.5, "三葉虫が、消える", "2億5千万年前", RED, s["trilo"], 230), (0.5, "インドが、ぶつかる", "5千万年前", TEAL, s["india"], 230), (4.5, "頂上の石", "4億5千万年前", sg.YEL, s["summit"], 300), (2.3, "最初の恐竜", "", GREEN, s["dino"], 90)):
        if q > 0.01:
            d.line([(X(y), 640), (X(y), 640 - h * q)], fill=A(col, q), width=10)
            d.ellipse([X(y) - 14, 626, X(y) + 14, 654], fill=A(col, q))
            if not sub:
                tx(d, (X(y) + 24, 640 - h), n, 42, col, q, "lm")
                continue
            xx = max(min(X(y), 1600), 330)
            tx(d, (xx, 640 - h - 40), n, 50, col, q)
            tx(d, (xx, 640 - h - 98), sub, 38, sg.WHITE, q)
    if s["trilo"] > 0.01:
        d.rectangle([X(5), 770, lerp(X(5), X(2.5), s["trilo"]), 826], fill=A((150, 62, 48)))
        tx(d, ((X(5) + X(2.5)) / 2, 798), "三葉虫がいた時代", 40, sg.WHITE, s["trilo"])
    if s["gap"] > 0.01:
        d.rectangle([X(2.5), 770, lerp(X(2.5), X(0.5), s["gap"]), 826], fill=A((168, 130, 30)))
        tx(d, ((X(2.5) + X(0.5)) / 2, 798), "2億年も、空いている", 44, sg.WHITE, s["gap"])
    end(d, c, "アメリカ自然史博物館・IUGS・Eos 2025")


# ---- 重さのつりあい ----
def _boat(d, s, T):
    y = 560 + 90 * (1 - s["boat"]) + 5 * math.sin(T * 1.6)
    d.polygon([(560, y - 130), (1360, y - 130), (1260, y + 90), (660, y + 90)], fill=(156, 58, 46))
    d.rectangle([1120, y - 260, 1250, y - 130], fill=(236, 236, 230))
    for i in range(6):
        k = min(max(s["boat"] * 1.6 - i * 0.1, 0), 1)
        if k < 1:
            x, yy = 640 + (i % 3) * 140, y - 214 - (i // 3) * 84 - 420 * k
            d.rectangle([x, yy, x + 128, yy + 78], fill=A([(220, 150, 60), (70, 130, 170), (110, 150, 80)][i % 3], 1 - k), outline=A((30, 30, 36), 1 - k), width=4)
    d.rectangle([0, 560, W, H], fill=A((26, 90, 138), 0.5))
    d.line([(0, 560), (W, 560)], fill=A((206, 232, 246)), width=5)
    arrow(d, (460, 660), (460, 520), sg.YEL, 18, s["boat"])


@rgb_draw
def draw_balance(img, t, c):
    s = state(c, dict(boat=0.0, river=0.0, rise=0.0, push=0.0, weight=0.0))
    T = c.seg["start"] + t
    if "boat" in str(c.seg["fx"]) or s["boat"] > 0.01:
        a = sky().copy()
        a[560:] = (26, 90, 138)
        img.paste(Image.fromarray(sg.grade(a, 0.25)), (0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        _boat(d, s, T)
        return end(d, c)
    sk = sky()
    im = Image.fromarray(sk)
    d = ImageDraw.Draw(im)
    up, sag = 70 * s["rise"] + 60 * s["weight"], 60 * s["weight"]
    low = [(W, 610), (1420, 620 + sag), (960, 700 + sag - 40 * s["rise"]), (500, 620 + sag), (0, 610)]
    d.polygon(low + [(0, H), (W, H)], fill=(190, 84, 46))
    x = np.linspace(0, W, 130)
    h = np.interp(x, [0, 360, 620, 800, 960, 1120, 1300, 1560, W], [0, 60, 150, 230, 290, 230, 170, 60, 0]) * (1 + 0.16 * s["weight"]) + np.random.default_rng(6).normal(0, 7, 130)
    top = 520 - h - up * np.exp(-((x - 960) / 420) ** 2) + 170 * s["river"] * np.exp(-((x - 1290) / 62) ** 2)
    d.polygon([(float(a), float(b)) for a, b in zip(x, top)] + low, fill=(126, 112, 106))
    img.paste(Image.fromarray(sg.grade(rocky(np.asarray(im), sk), 0.25)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    tx(d, (960, 810), "熱くて、ゆっくり流れる岩", 40, (255, 222, 190))
    if s["river"] > 0.01:
        yy = float(np.interp(1290, x, top))
        d.ellipse([1262, yy - 16, 1318, yy + 12], fill=A((60, 160, 220), s["river"]))
        tx(d, (1370, yy - 20), "アルン川", 44, TEAL, s["river"], "lm")
    arrow(d, (960, 600), (960, 440), sg.YEL, 18, s["rise"])
    if s["push"] > 0.01:
        o = 12 * math.sin(T * 2)
        arrow(d, (110 + o, 570), (370 + o, 570), sg.YEL, 26, s["push"])
        arrow(d, (1810 - o, 570), (1550 - o, 570), sg.YEL, 26, s["push"])
        tx(d, (240, 500), "押す力", 48, sg.YEL, s["push"])
    if s["weight"] > 0.01:
        arrow(d, (960, 330), (960, 330 + 250 * s["weight"]), RED, 26, s["weight"])
        tx(d, (1000, 430), "重さ", 52, RED, s["weight"], "lm")
    end(d, c, "概念図 ／ Dielforder ほか 2020・Han ほか 2024")


# ---- 熱い岩と、上の石 ----
@numba.njit(parallel=True, fastmath=True, cache=True)
def _spaint(out, sn, n1, gr, heat, sl, sq, lid):
    hh, ww = out.shape[:2]
    tip, edge = 1010 - 560 * sq, 230 + 330 * sl                # 熱い岩の南の先・上の石の南の端(北へずれる)
    fe = 430 + 0.17 * (edge - 960)
    for j in numba.prange(hh):
        for i in range(ww):
            f0 = 430 + 0.17 * (i - 960)                        # 断層の線(北へ下がる)
            if i > edge:
                top = f0 - 84 * min((i - edge) / 150, 1) - 7 * n1[300, i]
            else:
                top = fe + (edge - i) * 0.42 + 9 * n1[300, i]
            if j > top:
                u = min(max((j - 420) / 460, 0), 1)
                h0, h1, h2 = 214 + 41 * u, 90 + 78 * u, 44 + 26 * u
                k = 0.55 * heat * u
                c0, c1, c2 = 112 * (1 - k) + h0 * k, 104 * (1 - k) + h1 * k, 100 * (1 - k) + h2 * k
                if j <= f0 and i > edge:                       # 上の石
                    b = 1 + 0.05 * math.sin((j - f0) / 5)
                    c0, c1, c2 = (188 - 62 * lid) * b, (194 + 26 * lid) * b, (194 + 46 * lid) * b
                elif (sl > 0.001 or sq > 0.001) and f0 < j < f0 + 250 and i > tip + 0.9 * abs(j - f0 - 125):
                    b = 1 + 0.10 * math.sin((j - f0) / 11 + 0.02 * i)
                    c0, c1, c2 = h0 * b, h1 * b, h2 * b
                g = gr[j, i, 0]
                c0, c1, c2 = c0 * g, c1 * g, c2 * g
            else:
                c0, c1, c2 = sn[j, i, 0], sn[j, i, 1], sn[j, i, 2]
            if i > edge:
                k = min(max(1.5 - abs(j - f0) / 4, 0), 1) * min(sl * 2, 1)
                c0, c1, c2 = c0 * (1 - k) + 255 * k, c1 * (1 - k) + 92 * k, c2 * (1 - k) + 72 * k
            out[j, i, 0], out[j, i, 1], out[j, i, 2] = min(max(c0, 0), 255), min(max(c1, 0), 255), min(max(c2, 0), 255)


def _slab(s):
    out = np.empty((H, W, 3), np.uint8)
    _spaint(out, sky(), noise(16, 34, 7), grain().astype(np.float32), s["heat"], s["slide"], s["squeeze"], s["lid"])
    return Image.fromarray(sg.grade(out, 0.22))


def _tube(d, k):
    a = min(1, k * 3)
    sq = 70 * k
    d.rectangle([0, 0, W, H], fill=A((20, 28, 44), a * 0.94))
    d.polygon([(1640, 380), (1640, 740), (1180, 710 - sq), (760, 670), (700, 620), (700, 500), (760, 450), (1180, 410 + sq)], fill=A((232, 236, 240), a), outline=A((120, 130, 146), a), width=5)
    d.rectangle([1630, 364, 1676, 756], fill=A((190, 198, 208), a))
    d.rectangle([640, 506, 704, 614], fill=A((86, 150, 190), a))
    d.rounded_rectangle([640 - 480 * k, 520, 660, 600], 38, fill=A((255, 150, 70), a))
    arrow(d, (1180, 246), (1180, 256 + 120 * k), sg.YEL, 18, a)
    arrow(d, (1180, 866), (1180, 856 - 120 * k), sg.YEL, 18, a)
    tx(d, (400, 670), "熱い岩", 48, ORANGE, a)


@rgb_draw
def draw_slab(img, t, c):
    s = state(c, dict(heat=0.0, bury=0.0, slide=0.0, squeeze=0.0, tube=0.0, paths=0.0, lid=0.0))
    T = c.seg["start"] + t
    img.paste(still("slab", {k: s[k] for k in ("heat", "slide", "squeeze", "lid")}, lambda: _slab(s)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    tx(d, (90, 780), "南", 44)
    tx(d, (1830, 810), "北", 44)
    if s["heat"] > 0.01 and s["slide"] < 0.01:
        x = 1760
        for i in range(60):
            d.rectangle([x, 450 + i * 5, x + 34, 455 + i * 5], fill=A(mix((120, 190, 226), (255, 110, 50), i / 60), s["heat"]))
        tx(d, (x - 20, 470), "冷たい", 38, TEAL, s["heat"], "rm")
        tx(d, (x - 20, 730), "熱い", 38, ORANGE, s["heat"], "rm")
    if s["bury"] > 0.01:
        k = s["bury"]
        p, e = (560, 590), (lerp(560, 1250, k), lerp(590, 820, k))
        arrow(d, p, e, sg.YEL, 12)
        d.ellipse([e[0] - 34, e[1] - 26, e[0] + 34, e[1] + 26], fill=A(mix((160, 150, 140), (255, 140, 60), k)), outline=A((40, 30, 30)), width=5)
    o = 12 * math.sin(T * 2.2)
    if s["slide"] > 0.05:
        arrow(d, (1180 + o, 290), (1400 + o, 327), TEAL, 18, s["slide"])
        tx(d, (1160, 286), "上の石は、北へ", 46, TEAL, s["slide"], "rm")
        tx(d, (1740, 520), "断層", 48, RED, s["slide"])
    if s["squeeze"] > 0.05:
        x = 1010 - 560 * s["squeeze"]
        arrow(d, (x + 560 - o, 560), (x + 300 - o, 516), sg.YEL, 22, s["squeeze"] * 2)
        tx(d, (x + 600, 590), "熱い岩は、南へ", 48, sg.YEL, s["squeeze"] * 2, "lm")
    if s["paths"] > 0.01:
        k = s["paths"]
        for p, col in (([(1500, 480), (1300, 446), (1080, 408)], TEAL), ([(1700, 850), (1300, 720), (860, 540)], ORANGE)):
            q = [(lerp(p[0][0], x, k), lerp(p[0][1], y, k)) for x, y in p]
            d.line(q, fill=A(col), width=12, joint="curve")
            d.ellipse([q[0][0] - 18, q[0][1] - 18, q[0][0] + 18, q[0][1] + 18], fill=A(col))
    tx(d, (1260, 440), "海の石 ＝ ふた", 46, sg.WHITE, s["lid"])
    if s["tube"] > 0.01:
        _tube(d, s["tube"])
    end(d, c, "概念図 ／ Searle 1999・Searle ほか 2003")
