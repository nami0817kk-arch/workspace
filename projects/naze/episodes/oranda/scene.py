"""オランダの回の舞台。地図(draw_nl)・断面(draw_cut)・泥炭の拡大(draw_peat)・説の札(draw_hypo)。

どれも「状態」(数の辞書)で描く。行の scene の st が始まりの形、その後の fx dict(k="m", st={...}, d=秒, on=?) で次の形へなめらかに移る。
地図の座標はオランダの平面座標(EPSG:28992)の km。高さは AHN(政府の標高)そのまま。高さの強調は ex(1m あたりの画素)。
データは sim/fetch.py で cache/nl/ に取る。
"""
from __future__ import annotations

import json
import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

from naze import stage as sg
from naze import worldmap as wm
from naze.config import CACHE, H, W
from naze.kit import Grid, _tex, common_fx, draw_cut, draw_hypo, ease, ghosts, relief, state  # noqa: F401  (draw_* は ep.py が拾う)

NL = CACHE / "nl"
BASES = dict(nl=(10000, 305000, 280000, 620000, 200), west=(60000, 415000, 205000, 575000, 80),
             schok=(160000, 500000, 200000, 530000, 20), haar=(88000, 462000, 128000, 497000, 20), rott=(83000, 420000, 127000, 458000, 20))
CRED_NL = "標高: AHN(オランダ政府)・空中写真: Beeldmateriaal.nl"
CRED_JP = "標高・空中写真: 国土地理院"
MASKS = ["wm", "nop", "of", "zf", "haar", "lakes", "west", "dijk", "isl"]       # 干拓地 4 つ・ハールレム湖・西の低い干拓地・海岸の平野
POLDER = ["wm", "nop", "of", "zf"]
COL = dict(wm=(255, 214, 64), nop=(255, 214, 64), of=(255, 214, 64), zf=(255, 214, 64), haar=(255, 170, 90), lakes=(255, 150, 80), west=(120, 220, 255), dijk=(255, 112, 72), isl=(255, 112, 72))


def rd(lon, lat):
    """経度・緯度 → オランダの平面座標(m)。近似式(誤差は数十 m)。"""
    p, l = 0.36 * (lat - 52.1551744), 0.36 * (lon - 5.38720621)
    x = 155000 + 190094.945 * l - 11832.228 * p * l - 114.221 * p * p * l - 32.391 * l ** 3 - .705 * p - 2.340 * p ** 3 * l
    y = 463000 + 309056.544 * p + 3638.893 * l * l + 73.077 * p * p - 157.984 * p * l * l + 59.788 * p ** 3
    return x, y


def ll(lon, lat):
    x, y = rd(lon, lat)
    return x / 1000, y / 1000


DIJK1 = [(133300, 553400), (134800, 551600), (149300, 564200), (156200, 568900), (155000, 571000), (147800, 566600)]
DIJK2 = [(148800, 524200), (150400, 526400), (160400, 504300), (158600, 503600)]
ISLAND = [(181000, 519500), (181700, 519500), (181900, 517500), (181500, 515600), (181100, 514600), (180700, 515200), (181000, 517400)]


# ---- 地図のもと ---------------------------------------------------------------------------------------
def _fill(polys, box, r, w, h):
    a = np.zeros((h, w), np.uint8)
    for rings in polys:
        cv2.fillPoly(a, [np.int32([[(x - box[0]) / r, (box[3] - y) / r] for x, y in ring]) for ring in rings], 1)
    return a > 0


@lru_cache(maxsize=None)
def _gem():
    res = {}
    for f in json.loads((NL / "gem.json").read_text(encoding="utf-8"))["features"]:
        g = f["geometry"]
        res[f["properties"]["naam"]] = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    return res


def _comp(a, box, r, seed):
    """種の点を含む、つながった面。"""
    k = max(3, int(600 / r)) | 1
    a = cv2.morphologyEx(a.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((k, k), np.uint8))
    a = cv2.morphologyEx(a, cv2.MORPH_OPEN, np.ones((k, k), np.uint8))
    _, lab = cv2.connectedComponents(a)
    c, q = int((seed[0] - box[0]) / r), int((box[3] - seed[1]) / r)
    if not (0 <= q < a.shape[0] and 0 <= c < a.shape[1]) or not lab[q, c]:
        return np.zeros(a.shape, bool)
    return lab == lab[q, c]


@lru_cache(maxsize=None)
def grid(name: str) -> Grid:
    return _tokyo() if name == "tokyo" else _nl(name)


def _nl(name):
    from scipy.ndimage import distance_transform_edt
    x0, y0, x1, y1, r = BASES[name]
    box, w, h = (x0, y0, x1, y1), (x1 - x0) // r, (y1 - y0) // r
    rgb = cv2.cvtColor(cv2.imdecode(np.fromfile(NL / f"{name}.jpg", np.uint8), 1), cv2.COLOR_BGR2RGB)
    cp = NL / f"{name}_v4.npz"
    if cp.exists():
        z = np.load(cp)
        return Grid(box, r, r, z["e"], rgb, z["sea"], z["out"], z["m"])
    e = cv2.imdecode(np.fromfile(NL / f"{name}.tif", np.uint8), cv2.IMREAD_UNCHANGED).astype(np.float32)
    ok = np.abs(e) < 1000
    gem = _fill([p for ps in _gem().values() for p in ps], box, r, w, h)
    foreign = _fill([[[rd(*q) for q in ring]] for c in ("DEU", "BEL") for ring in wm.shapes(c)], box, r, w, h) & ~gem
    foreign = cv2.morphologyEx(foreign.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8)) > 0
    foreign &= ~gem
    n, lab, st, _ = cv2.connectedComponentsWithStats((~ok).astype(np.uint8), connectivity=4)
    big = np.isin(lab, [i for i in range(1, n) if float(st[i, 4]) * r * r > 1.2e6])
    i = distance_transform_edt(~ok, return_distances=False, return_indices=True)
    e = e[i[0], i[1]]
    sea = big & ~foreign
    # ポルダーの中の大きな建物・池は水面にしない(まわりが -2m より低い所)
    sea &= ~(gem & (cv2.blur(e, (9, 9)) < -2.0) & (cv2.blur((~big).astype(np.float32), (2 * int(1500 / r) + 1,) * 2) > 0.5))
    e[sea] = 0.0
    e[foreign] = 4.0
    yy, xx = np.mgrid[0:h, 0:w]
    X, Y = x0 + xx * r, y1 - yy * r
    g = _gem()

    def muni(*ns):
        return _fill([p for n_ in ns for p in g[n_]], box, r, w, h) & ~sea
    m = np.zeros((len(MASKS), h, w), np.uint8)
    low = ~sea & gem
    m[0] = _comp(low & (e < -2.0) & (X > 118000) & (X < 138000) & (Y > 527000) & (Y < 548500), box, r, (130000, 540000))
    m[1] = muni("Noordoostpolder") & (X > 160000)
    m[2] = muni("Dronten", "Lelystad") & (X > 140000) & (e < 1.5)
    m[3] = muni("Zeewolde", "Almere") & (e < 1.5)
    m[4] = _comp(muni("Haarlemmermeer") & (cv2.blur(e, (5, 5)) < -1.8), box, r, rd(4.69, 52.30))
    pol = m[:4].any(0)
    a = cv2.morphologyEx((low & (e < -2.6) & ~pol & (X < 137000) & (Y < 530000) & (Y > 428000)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(a)
    m[5] = np.isin(lab, [i for i in range(1, n) if float(st[i, 4]) * r * r > 6e6])
    m[6] = low & ~pol & (e < 1.0) & (X < 150000) & (Y > 415000)
    m[7] = _fill([[DIJK1], [DIJK2]], box, r, w, h)                                  # 締切大堤防と、東の湖を分ける堤防(どちらも 20 世紀)
    isl = _fill([[ISLAND]], box, r, w, h)                                           # 昔の島スホクラント(空中写真の林の帯から読んだ形)
    m[1] &= ~isl
    m[8] = isl
    np.savez(cp, e=e, sea=sea.astype(np.uint8), out=foreign.astype(np.uint8), m=m)
    return _nl(name)


TOKYO = (139.56, 35.52, 140.02, 35.84)


def _tokyo():
    lo0, la0, lo1, la1 = TOKYO
    kx = 111320 * math.cos(math.radians((la0 + la1) / 2))
    ppd = 4600
    cp = NL / "tokyo.npz"
    if not cp.exists():
        e, p = wm._gsi_grid(TOKYO, 13, ppd, "dem"), wm._gsi_grid(TOKYO, 13, ppd, "photo")
        sea = ~np.isfinite(e)
        np.savez(cp, e=np.where(sea, -0.5, e).astype(np.float32), p=p.astype(np.uint8), sea=sea.astype(np.uint8))
    z = np.load(cp)
    e, sea = z["e"], z["sea"]
    w, h = e.shape[1], e.shape[0]
    return Grid((0, 0, (lo1 - lo0) * kx, (la1 - la0) * 110950), (lo1 - lo0) * kx / w, (la1 - la0) * 110950 / h, e, z["p"], sea,
                np.zeros_like(sea), np.zeros((len(MASKS),) + e.shape, np.uint8))


def tokyo_xy(lon, lat):
    lo0, la0, _, la1 = TOKYO
    return (lon - lo0) * 111.320 * math.cos(math.radians((la0 + la1) / 2)), (lat - la0) * 110.95


# ---- 状態 --------------------------------------------------------------------------------------------
NL0 = dict(x=150, y=462, w=330, L=-8.0, ex=5.0, dim=0.0, old=0.0, zee=0.0, nodijk=0.0, lake=0.0, haarw=0.0, sunk=0.0,
           **{"hi_" + k: 0.0 for k in MASKS})


# ---- 地図を描く --------------------------------------------------------------------------------------
def pick(s, area):
    if area != "nl":
        return grid(area)
    hw, hy = s["w"] / 2, s["w"] / W * H / 2 / math.cos(math.radians(50)) * 1.05
    best = "nl"
    for n, b in BASES.items():
        x0, y0, x1, y1 = (v / 1000 for v in b[:4])
        if s["w"] * 1000 / W < b[4] * 3.0 and b[4] < BASES[best][4] and s["x"] - hw >= x0 and s["x"] + hw <= x1 and s["y"] - hy >= y0 and s["y"] + hy <= y1:
            best = n
    return grid(best)


def land_map(s, t, area="nl"):
    g = pick(s, area)
    nl = area == "nl"
    return relief(g, s, t, MASKS, COL, lush=nl, outside=_outside if nl else None, mod=lambda *a: _old(g, *a))


def _outside(sea, out, mx, my, inside, g):
    sea = np.where(inside, sea, np.where(mx < g.e.shape[1] * 0.45, 1.0, 0.0))   # 西と北の外は海、東と南の外はよその国
    sea = np.where(~inside & (my < 0) & (mx < g.e.shape[1] * 0.9), 1.0, sea)
    sea = np.where(~inside & (my > g.e.shape[0] * 0.785 - mx * 0.25), 0.0, sea)
    out = np.where(inside, out, 1 - sea)
    return sea, out


def _old(g, samp, v, s, e, sea, water):
    """昔の形: 干拓の前の海(zee)・堤防の前(nodijk)・湖(lake, haarw)・千年前の海岸の平野(old)。"""
    M = {n: samp(n, g.m[i]) for i, n in enumerate(MASKS) if (n in POLDER and s["zee"] > 0) or (n == "dijk" and s["nodijk"] > 0) or (n == "isl" and s["zee"] > 0) or (n == "lakes" and s["lake"] > 0)
         or (n == "haar" and (s["haarw"] > 0 or s["lake"] > 0)) or (n == "west" and (s["old"] > 0 or s["sunk"] != 0))}
    if s["zee"] > 0:
        kz = int(0.8 * v.k) | 1                                # 干拓地のふちの堤防まで消す(約 800m ふとらせる)
        q = cv2.dilate(np.maximum.reduce([M[n] for n in POLDER]), np.ones((kz, kz), np.uint8)) * (1 - M["isl"])
        sea = np.maximum(sea, q * s["zee"])
        e = e * (1 - q * s["zee"])
    if s["nodijk"] > 0:
        sea = np.maximum(sea, M["dijk"] * s["nodijk"])
    if s["lake"] > 0:
        water = np.maximum(water, np.maximum(M["lakes"], M["haar"]) * s["lake"])
    if s["haarw"] > 0:
        water = np.maximum(water, M["haar"] * s["haarw"])
    if s["old"] > 0:
        e = e * (1 - M["west"] * s["old"]) + 1.2 * M["west"] * s["old"]
    return e, sea, water, M["west"] * s["old"] if s["old"] > 0 else np.zeros_like(e)


def draw_nl(img, t, c):
    s = state(c, NL0)
    s["w"] *= 1 - 0.0035 * min(c.t, 14)                       # 止めない(ゆっくり寄る)
    area = c.seg["scene"].get("area", "nl")
    key = ("nl", id(c.seg), round(t * 30))
    a, v = c.st.cache_get(key, lambda: land_map(s, c.seg["start"] + t, area))
    c.view = v
    img.paste(Image.fromarray(sg.grade(a, 0.28)), (0, 0))
    c.seg["_credit"] = CRED_NL if area == "nl" else CRED_JP
    d = ImageDraw.Draw(img, "RGBA")
    d = ghosts(img, c)
    common_fx(d, c)


# ---- 泥炭の拡大 ---------------------------------------------------------------------------------------
PEAT0 = dict(wl=1.0, cp=0.0, air=0.0, gas=0.0)                # 水の高さ(1 = いちばん上)・縮み・入る空気・抜けるガス


@lru_cache(maxsize=None)
def _fibers():
    im = Image.new("RGBA", (W, 900), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(12)
    for i in range(1500):
        x, y, L, an = rng.uniform(-60, W), rng.uniform(0, 900), rng.uniform(60, 330), rng.normal(0, 0.28)
        b = rng.uniform(-60, 60)
        p = [(x + L * u * math.cos(an), y + L * u * math.sin(an) + b * u * (1 - u) * 2) for u in np.linspace(0, 1, 14)]
        c = np.array([(150, 112, 66), (112, 78, 46), (176, 140, 84), (92, 96, 50), (72, 50, 34)][rng.integers(5)]) * rng.uniform(.55, 1.15)
        d.line(p, fill=tuple(int(v) for v in np.clip(c, 0, 255)) + (235,), width=int(rng.integers(3, 13)), joint="curve")
    return np.asarray(im.filter(sg.ImageFilter.GaussianBlur(0.8)))


def draw_peat(img, t, c):
    s = state(c, PEAT0)
    T = c.seg["start"] + t
    hp = int(820 * (1 - 0.42 * s["cp"]))
    top = H - hp
    z = 1.0 + 0.004 * t
    f = cv2.resize(_fibers(), (int(W * z), hp))[:, :W].astype(np.float32)
    a = _tex()[3] * 0.92
    body = np.array([40, 30, 22], np.float32)
    al = f[..., 3:] / 255
    lay = body * (1 - al) + f[..., :3] * al
    dark = 1 - 0.28 * s["cp"]
    a[top:] = lay * dark
    edge = np.clip(1 - np.abs(np.arange(H) - top) / 16, 0, 1)[:, None, None]
    a = a * (1 - edge) + np.array([104, 140, 60], np.float32) * edge
    yw = top + (1 - s["wl"]) * hp + 5 * math.sin(T * 1.4)
    x = np.arange(W)
    ws = yw + 4 * np.sin(x / 60 + T * 1.5)
    q = (np.clip(np.arange(H)[:, None] - ws, 0, 1) * 0.5)[..., None] * (np.arange(H) >= top)[:, None, None]
    a = a * (1 - q) + np.array([48, 120, 186], np.float32) * q
    img.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rng = np.random.default_rng(3)
    if s["air"] > 0:                                          # 空気の粒が上から入る
        for px, py, r in zip(rng.uniform(40, W - 40, 70), rng.uniform(0, 1, 70), rng.uniform(7, 19, 70)):
            y = top - 60 + ((py + T * 0.10) % 1) * max(yw - top + 60, 1)
            d.ellipse([px - r, y - r, px + r, y + r], fill=(235, 245, 255, int(120 * s["air"])), outline=(255, 255, 255, int(230 * s["air"])), width=2)
    if s["gas"] > 0:                                          # ガスが上へ抜ける
        for px, py, r in zip(rng.uniform(40, W - 40, 80), rng.uniform(0, 1, 80), rng.uniform(5, 14, 80)):
            y = H - 120 - ((py + T * 0.16) % 1) * (H - 160)
            k = min(1.0, (H - y) / 200) * min(1.0, max(y, 0) / 260)
            d.ellipse([px - r, y - r, px + r, y + r], fill=(255, 190, 90, int(215 * k * s["gas"])))
    c.seg["_credit"] = "図: 泥炭のしくみ"
    c.view = None
    common_fx(d, c)


# ---- ポンプを止めたら(5 つの干拓地) --------------------------------------------------------------------
def draw_five(img, t, c):
    """5 つの牧草地の箱。fx の fillup で、3 つが水の下に入る(地名は出さない。場所ごとの値は使っていない)。"""
    img.paste(Image.fromarray(sg.grade(sg.dark_bg((22, 28, 40)), 0.2)), (0, 0))
    peat, _, grass, _ = _tex()
    up = max([c.k(f, 1.8) for f in c.active("fillup")] + [0.0])
    T = c.seg["start"] + t
    bw, gap, y0, bh = 320, 36, 450, 340
    x0 = (W - bw * 5 - gap * 4) / 2
    a = np.asarray(img)[..., :3].astype(np.float32)
    for i in range(5):
        k = ease((t - 0.15 * i) / 0.5)
        X = int(x0 + i * (bw + gap))
        y = int(y0 + 30 * (1 - k))
        g = cv2.resize(grass[:, X:X + bw], (bw, 70))
        a[y - 70:y] [:, X:X + bw] = a[y - 70:y][:, X:X + bw] * (1 - k) + g * k
        a[y:y + bh][:, X:X + bw] = a[y:y + bh][:, X:X + bw] * (1 - k) + peat[:bh, X:X + bw] * k
        lv = up * (1.0 if i in (0, 2, 3) else 0.25)           # 3 つは草の面まで水がくる
        if lv > 0:
            h = int((bh + 0) * lv)
            yy = np.arange(h)[:, None, None]
            a[y + bh - h:y + bh][:, X:X + bw] = a[y + bh - h:y + bh][:, X:X + bw] * 0.45 + np.array([48, 122, 190]) * 0.55 * (1 + 0.05 * np.sin(yy / 9 + T * 2))
            if lv > 0.9:
                q = (lv - 0.9) * 10 * 0.8
                a[y - 70:y][:, X:X + bw] = a[y - 70:y][:, X:X + bw] * (1 - q) + np.array([74, 150, 214]) * (1 + 0.06 * np.sin((np.arange(70)[:, None, None] * 2 + np.arange(bw)[None, :, None] + T * 40) / 14)) * q
    img.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (0, 0))
    c.seg["_credit"] = "図: Vernooij & Vermaat 2009 の計算をもとに作成"
    common_fx(ImageDraw.Draw(img, "RGBA"), c)
