"""どの回でも使える舞台の部品(2026-12-14、オランダの回から共通にした。利用量を減らすため、新しい回で絵を一から描かない)。

ep.py(または parts.py)で `from naze.kit import *` すると、draw_map・draw_cut・draw_hypo と、行を短く書く道具がそろう。
  M(**st)     立体の地図。EP に areas=dict(main=dict(box=(西, 南, 東, 北), masks=dict(名前=dict(ring=[(経度, 緯度), …], color=(r, g, b)))))
              状態: x, y 真ん中の経度・緯度／w 画面の幅(km)／L 水面の高さ(m。0 → -200 と下げると海を抜く)／ex 高さ 1m あたりの画素／dim 暗く／hi_<名前> 塗る
              日本は国土地理院の空中写真と標高、ほかは NASA Blue Marble と Terrain Tiles。海の底は浅く出ることがある(狭い海峡は値を別に確かめる)。海より低い内陸は L=0 で水をかぶる
  C(**st)     地面の断面(海・堤防・溝・風車・家・人・柱・井戸)。状態の意味は CUT0 の上
  HY(**kw)    説の札(EP に hypo=[(名前, 絵), …, ("？", None)])
  IM(name)    差し込みの絵
  m(秒, on=言葉, **st)  次の形へなめらかに移す／big 大きな字／pin 立てた棒と地名／note 細い線と小さな札
題材だけの絵が要るときは、その回の scene.py に draw_<名前>(img, t, c) を足す(見本は episodes/oranda/scene.py)。
"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw

from . import stage as sg
from . import worldmap as wm
from .config import CACHE, H, W

# ---- 行を短く書く道具 ---------------------------------------------------------------------------------
def L(id, text, scene=None, *fx, **kw):
    """台本の 1 行。scene を書けば絵が替わり、None なら fx で前の絵を育てる。"""
    d = dict(id=id, text=text, **kw)
    if scene:
        d["scene"] = scene
    if fx:
        d["fx"] = list(fx)
    return d


def custom(fn, **st):
    """自分で描く場面。area・place・cred は場面の側、残りは状態。"""
    kw = {k: st.pop(k) for k in ("area", "place", "cred") if k in st}
    return dict(kind="custom", fn=fn, st=st, **kw)


def M(**st):
    return custom("map", **st)


def C(**st):
    return custom("cut", **st)


def HY(**kw):
    return dict(kind="custom", fn="hypo", **kw)


def IM(name, move="in", place=None):
    return dict(kind="photo", src=f"assets/{name}.jpg", move=move, **({"place": place} if place else {}))


def _fx(k, on, **kw):
    return dict(k=k, **kw, **({"on": on} if on else {}))


def m(d=1.4, on=None, **st):
    return _fx("m", on, st=st, d=d)


def big(text, sub=None, on=None, **kw):
    return _fx("big", on, text=text, **({"sub": sub} if sub else {}), **kw)


def pin(text, at, on=None, **kw):
    return _fx("pin", on, text=text, ll=at, **kw)


def note(text, at, off=(110, -110), on=None, **kw):
    return _fx("note", on, text=text, ll=at, off=off, **kw)


# ---- 状態 ----
def ease(u):
    return sg.ease(u)


def state(c, base):
    """場面の頭から今までの fx(k="m") を順に当てた状態。"""
    s = dict(base, **c.seg["scene"].get("st", {}))
    for f in c.seg["fx"]:
        if f["k"] != "m" or c.t < c.when(f):
            continue
        k = ease((c.t - c.when(f)) / f.get("d", 1.4))
        for n, v in f["st"].items():
            s[n] = math.exp(math.log(s[n]) * (1 - k) + math.log(v) * k) if n == "w" else s[n] * (1 - k) + v * k
    return s


# ---- 立体の地図 ----
class Grid:
    """1 枚の格子: e(m)・rgb・sea(海と大きな水面)・out(よその国)・m(塗り分けの面)。"""

    def __init__(self, box, rx, ry, e, rgb, sea, out, m, flat=True, geo=None, depth=6.0):
        self.box, self.rx, self.ry = box, rx, ry
        self.flat, self.geo, self.depth = flat, geo, depth      # flat: 平らな国用(11m より上を縮めて見せる)。depth: 水の色がいちばん濃くなる深さ(m)
        self.e, self.rgb, self.sea, self.out, self.m = e, rgb, sea, out, m


PADY = 170
_SRC = {}                                                     # 縮めてぼかした元の格子(何度も使う)


@numba.njit(cache=True)
def _gather(lift, hh, ww):
    """手前(下)の行から順に、持ち上げた高さまでを埋める。戻り値は各画素が見ている元の行。"""
    R = lift.shape[0]
    idx = np.zeros((hh, ww), np.int32)
    for x in range(ww):
        top = hh
        for r in range(R - 1, -1, -1):
            y = int(r - lift[r, x])
            if y < 0:
                y = 0
            if y < top:
                for q in range(y, top):
                    idx[q, x] = r
                top = y
                if top == 0:
                    break
        for q in range(0, top):
            idx[q, x] = 0
    return idx


@numba.njit(cache=True, fastmath=True)
def _paint(rgb, sh, nz, dr, nl, old, dim, under, dep, cols, alps, water, out, sea):
    """下地の写真に、昔の緑・水・塗り分け・湖・よその国・海をこの順で重ねる。"""
    R, C = sh.shape
    res = np.empty((R, C, 3), np.uint8)
    gain, off = (1.32, 14.0) if nl else (1.1, 0.0)
    tint = (0.93, 1.06, 0.90) if nl else (1.0, 1.0, 1.0)
    G, A0, A1, K, O, S = (96., 168., 84.), (84., 172., 236.), (18., 78., 190.), (40., 104., 158.), (44., 48., 54.), (22., 52., 86.)
    for r in range(R):
        for x in range(C):
            w1 = nz[(r + dr) % 1800, (x + dr * 2) % 2400]
            rp = w1 * 0.6 + nz[(r * 2 - dr) % 1800, (x * 2 + dr) % 2400] * 0.4
            o = min(max(out[r, x] * 1.6 - 0.3, 0.0), 1.0)
            se = min(max(sea[r, x] * 2 - 0.5, 0.0), 1.0)
            shore = max(0.0, 1 - abs(sea[r, x] - 0.5) * 4) * 0.35
            for k in range(3):
                v = min(max(rgb[r, x, k] * gain - off, 0.0), 235.0) * sh[r, x] * tint[k]
                a = old[r, x] * 0.55
                v = v * (1 - a) + G[k] * (1 + 0.15 * w1) * a
                v *= 1 - 0.6 * dim
                u = under[r, x] * 0.86
                v = v * (1 - u) + (A0[k] * (1 - dep[r, x]) + A1[k] * dep[r, x]) * (1 + 0.12 * rp) * u
                for m in range(alps.shape[0]):
                    q = alps[m, r, x]
                    v = v * (1 - q) + cols[m, k] * (0.75 + 0.25 * sh[r, x]) * q
                v = v * (1 - water[r, x]) + K[k] * (1 + 0.20 * rp) * water[r, x]
                v = v * (1 - o) + O[k] * (1 + 0.05 * w1) * o
                v = v * (1 - se) + S[k] * (1 + 0.22 * rp) * se
                v = v * (1 - shore) + 225 * shore
                res[r, x, k] = int(min(max(v, 0.0), 255.0))
    return res


_NOISE = None


def _noise():
    global _NOISE
    if _NOISE is None:
        rng = np.random.default_rng(4)
        n = sum(cv2.resize(rng.normal(0, 1, (s * 3, s * 4)).astype(np.float32), (2400, 1800), interpolation=cv2.INTER_CUBIC) * a for s, a in ((9, 1.0), (40, .5), (140, .35)))
        _NOISE = n / np.abs(n).max()
    return _NOISE


class View:
    """画面の位置を返す(stage の route・note・q の ll がそのまま使える)。"""

    def __init__(self, g, s, tilt=50):
        self.g, self.s, self.cos = g, s, math.cos(math.radians(tilt))
        self.k = W / s["w"]                     # 画素 / km
        self.geo = g.geo                        # (経度, 緯度) → km。None なら座標はもともと km

    def h(self, x, y):
        g = self.g
        c, r = int((x * 1000 - g.box[0]) / g.rx), int((g.box[3] - y * 1000) / g.ry)
        e = float(np.median(g.e[max(r - 2, 0):r + 3, max(c - 2, 0):c + 3])) if 0 <= r < g.e.shape[0] and 0 <= c < g.e.shape[1] else 0.0
        if not g.flat:
            return max(e, self.s["L"])
        return max(e, self.s["L"]) if e < 20 else 20

    def px(self, x, y, up=0.0):
        if self.geo:
            x, y = self.geo(x, y)
        return W / 2 + (x - self.s["x"]) * self.k, H * 0.47 - (y - self.s["y"]) * self.k * self.cos - (self.h(x, y) + up) * self.s["ex"]


def relief(g, s, t, masks, col, lush=False, outside=None, mod=None):
    """格子 g を斜め上から見た立体の地図。masks は g.m の並び順の名前、col は塗る色(状態 hi_<名前> で出す)、L より低い所は水。
    題材だけの決まり(昔の形・端の外の扱い)は outside(sea, out, ...) と mod(samp, v, s, e, sea, water) に渡す。"""
    v = View(g, s)
    R = H + 2 * PADY
    # 画面の行 r(持ち上げる前)・列 x → 元の格子
    xs = (s["x"] + (np.arange(W) - W / 2) / v.k) * 1000
    ys = (s["y"] - (np.arange(R) - PADY - H * 0.47) / v.k / v.cos) * 1000
    mx = np.tile(((xs - g.box[0]) / g.rx - 0.5).astype(np.float32), (R, 1))
    my = np.tile(((g.box[3] - ys) / g.ry - 0.5).astype(np.float32)[:, None], (1, W))
    shrink = 1000 / v.k / g.rx                       # 1 画素が格子いくつぶんか(縮めるときは先にぼかす)

    kb = (int(shrink) | 1) if shrink > 1.6 else 0

    def samp(name, a, inter=cv2.INTER_LINEAR):
        key = (id(g), name, kb)
        if key not in _SRC:
            a = a if name == "rgb" else a.astype(np.float32)
            _SRC[key] = cv2.blur(a, (kb, kb)) if kb else a
        return cv2.remap(_SRC[key], mx, my, inter, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    e = samp("e", g.e)
    rgb = samp("rgb", g.rgb, cv2.INTER_CUBIC if shrink < 1 else cv2.INTER_LINEAR)
    sea = samp("sea", g.sea)
    out = samp("out", g.out)
    inside = (mx >= 0) & (mx < g.e.shape[1] - 1) & (my >= 0) & (my < g.e.shape[0] - 1)
    if outside:
        sea, out = outside(sea, out, mx, my, inside, g)
    else:
        rgb[~inside] = (34, 40, 46)
    # 水をかぶる・昔の形
    water = np.zeros_like(e)                                  # 昔の海や湖(1 = 水面)
    old = np.zeros_like(e)
    if mod:
        e, sea, water, old = mod(samp, v, s, e, sea, water)
    e = e * (1 - water) - 0.3 * water
    e2 = cv2.GaussianBlur(e, (0, 0), 5) if not g.flat else cv2.blur(cv2.medianBlur(e, 5), (5, 5))              # 堤防や盛り土の細いとげをならす(塗り分けの境は e のまま)
    hh = np.where(e2 < 2, e2, 2 + np.minimum((e2 - 2) * 0.22, 9)) if g.flat else e2
    L = s["L"]
    under = np.clip((L - e) * (3.0 if g.flat else 0.5), 0, 1) * (1 - sea) * (1 - water) * (1 - np.clip(out * 2, 0, 1))
    surf = np.where(under > 0, np.maximum(hh, L), hh)
    # 色
    hs = hh if g.flat else hh * s["ex"] * 0.5                # 山の国は、見た目の傾きで陰影を付ける
    sh = np.clip(1 + (cv2.Sobel(hs, cv2.CV_32F, 1, 0, ksize=3) + cv2.Sobel(hs, cv2.CV_32F, 0, 1, ksize=3)) * 0.05, 0.6, 1.45)
    dr = int(t * 9)
    cols, alps = [], []
    for i, k in enumerate(masks):
        a = s.get("hi_" + k, 0)
        mk = samp(k, g.m[i]) if a > 0.003 else None
        if mk is not None and mk.max() > 0:
            cols.append(col[k])
            alps.append(np.clip(mk * 0.80 * a + np.clip(cv2.GaussianBlur(mk, (0, 0), 3) * (1 - mk) * 3, 0, 1) * 0.5 * a, 0, 1))
    img = _paint(rgb, sh, _noise(), dr, lush, old, s["dim"], under, np.clip((L - e) / g.depth, 0, 1),
                 np.array(cols or [(0, 0, 0)], np.float32), np.array(alps if alps else [np.zeros_like(e)], np.float32), water, out.astype(np.float32), sea.astype(np.float32))
    lift = surf * np.clip(1 - sea, 0, 1) * s["ex"]
    idx = _gather(lift.astype(np.float32), R, W)[PADY:PADY + H]
    res = np.take_along_axis(img, idx[..., None], 0)
    return res, v


def ghosts(img, c):
    """fx ghost: 日本の県の形を同じ縮尺で重ねる。dict(k="ghost", code="JPN:Aomori", at=(x, y), text="青森県（同じ縮尺）")"""
    v, s = c.view, c.view.s
    for f in c.active("ghost"):                               # 県の形を同じ縮尺で重ねる
        k = c.k(f, 0.8)
        rings = [r for r in wm.provinces()[f["code"]] if len(r) > 60]
        pts = [p for r in rings for p in r]
        lo, la = (min(p[0] for p in pts) + max(p[0] for p in pts)) / 2, (min(p[1] for p in pts) + max(p[1] for p in pts)) / 2
        lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(lay)
        ax, ay = v.geo(*f["at"]) if v.geo else f["at"]
        for r in rings:
            q = [(W / 2 + (ax + (p[0] - lo) * 111.32 * math.cos(math.radians(la)) - s["x"]) * v.k,
                  H * 0.47 - (ay + (p[1] - la) * 110.95 - s["y"]) * v.k * v.cos - 40 * k) for p in r]
            ld.polygon([(x + 8, y + 40 * k + 10) for x, y in q], fill=(0, 0, 0, int(90 * k)))
            ld.polygon(q, fill=(255, 150, 90, int(205 * k)), outline=(255, 240, 220, int(255 * k)))
        img.alpha_composite(lay)
        d = ImageDraw.Draw(img, "RGBA")
        sg.stext(d, (W / 2 + (ax - s["x"]) * v.k, H * 0.47 - (ay - s["y"]) * v.k * v.cos - 20), f["text"], sg.F("YuGothB.ttc", 42), sg.WHITE + (int(255 * k),), anchor="mm", reg="label")
    return ImageDraw.Draw(img, "RGBA")


def common_fx(d, c):
    """big(大きな字の札)と pin(立てた棒と札)。"""
    for f in c.active("big"):
        if f.get("end") and c.t > c.when(f) + f["end"]:
            continue
        a = c.k(f, 0.35)
        x, y = f.get("xy", (W * 0.76, 300))
        sg.stext(d, (x, y), f["text"], sg.F("yumindb.ttf", int(f.get("size", 110) * (0.9 + 0.1 * a))), f.get("color", sg.YEL) + (int(255 * a),), anchor="mm", reg="label")
        if f.get("sub"):
            sg.stext(d, (x, y + f.get("size", 110) * 0.85), f["sub"], sg.F("YuGothB.ttc", 36), sg.WHITE + (int(255 * a),), anchor="mm")
    for f in c.active("pin"):
        if f.get("end") and c.t > c.when(f) + f["end"]:
            continue
        a = c.k(f, 0.45)
        x, y = c.view.px(*f["ll"])
        up = f.get("up", 120) * a
        col = f.get("color", sg.WHITE)
        d.ellipse([x - 12, y - 6, x + 12, y + 6], fill=col + (int(230 * a),))
        d.line([(x, y), (x, y - up)], fill=col + (int(255 * a),), width=4)
        sg.stext(d, (x, y - up - 8), f["text"], sg.F("YuGothB.ttc", f.get("size", 40)), col + (int(255 * a),), anchor="ms", reg="label")


# ---- どこでもの地図 ------------------------------------------------------------------------------------
MAP0 = dict(x=None, y=None, w=None, L=0.0, ex=None, dim=0.0)


@lru_cache(maxsize=None)
def _area(box, masks):
    """box=(西, 南, 東, 北) の格子。幅 2600 画素まで。masks は ((名前, 輪郭), …)。"""
    lo0, la0, lo1, la1 = box
    kx, ky = 111.320 * math.cos(math.radians((la0 + la1) / 2)), 110.95
    wkm, hkm = (lo1 - lo0) * kx, (la1 - la0) * ky
    jp = wm.in_japan(box) and wkm < 400
    ppd = min(2600 / (lo1 - lo0), 2600 / (la1 - la0))
    z = int(min(max(math.ceil(math.log2(ppd * 360 / 256)), 3), 14))
    key = CACHE / "kit" / ("_".join(f"{v:.3f}" for v in box) + ".npz")
    if not key.exists():
        e = wm.heights(box, min(z, 12), ppd)
        rgb = wm.gsi_photo(box, z, ppd) if jp else wm.bluemarble(box, ppd)
        e = wm.gsi_land(box, z, ppd, e) if jp and wkm < 60 else e
        rgb = rgb.astype(np.float32) * (1.0 if jp else 1.7)
        u = np.clip(-e / max(-float(e.min()), 1), 0, 1)[..., None] ** 0.5      # 海の底は砂の色(深いほど暗い)。写真の海のままだと、抜いたとき真っ黒になる
        k = np.clip(-e / 4, 0, 1)[..., None]
        rgb = np.clip(rgb * (1 - k) + (np.array([206, 184, 146], np.float32) * (1 - u) + np.array([96, 88, 92], np.float32) * u) * k, 0, 255).astype(np.uint8)
        key.parent.mkdir(parents=True, exist_ok=True)
        np.savez(key, e=e.astype(np.float32), rgb=rgb)
    q = np.load(key)
    e, rgb = q["e"], q["rgb"]
    h, w = e.shape
    mk = np.zeros((max(len(masks), 1), h, w), np.uint8)
    for i, (_, ring) in enumerate(masks):
        cv2.fillPoly(mk[i], [np.array([((lo - lo0) / (lo1 - lo0) * w, (la1 - la) / (la1 - la0) * h) for lo, la in ring], np.int32)], 1)
    no = np.zeros((h, w), np.uint8)
    flat = float(np.percentile(e, 99)) < 60
    return Grid((0, 0, wkm * 1000, hkm * 1000), wkm * 1000 / w, hkm * 1000 / h, e, rgb, no, no, mk, flat=flat,
                geo=lambda lo, la: ((lo - lo0) * kx, (la - la0) * ky), depth=max(6.0, -float(e.min()) * 0.6)), jp


def draw_map(img, t, c):
    sc = c.seg["scene"]
    A = c.st.ep["areas"][sc.get("area", "main")]
    ms = A.get("masks", {})
    g, jp = _area(tuple(A["box"]), tuple((k, tuple(map(tuple, v["ring"]))) for k, v in ms.items()))
    lo0, la0, lo1, la1 = A["box"]
    top = max(float(np.percentile(g.e, 99.8)), 20.0)
    base = dict(MAP0, x=(lo0 + lo1) / 2, y=(la0 + la1) / 2, w=g.box[2] / 1000 * 0.9, ex=5.0 if g.flat else 90 / top, **{"hi_" + k: 0.0 for k in ms})
    s = state(c, base)
    s["w"] *= 1 - 0.0035 * min(c.t, 14)                       # 止めない(ゆっくり寄る)
    s["x"], s["y"] = g.geo(s["x"], s["y"])
    a, v = c.st.cache_get(("map", id(c.seg), round(t * 30)), lambda: relief(g, s, c.seg["start"] + t, list(ms), {k: v["color"] for k, v in ms.items()}))
    c.view = v
    img.paste(Image.fromarray(sg.grade(a, 0.28)), (0, 0))
    c.seg["_credit"] = "標高・空中写真: 国土地理院" if jp else "地図: NASA Blue Marble・標高: Terrain Tiles"
    common_fx(ghosts(img, c), c)


# ---- 断面 --------------------------------------------------------------------------------------------
# g 地面の高さ(m)・s 海面・peat 泥炭の底の高さ・dike 堤防(0〜1)・ditch 溝の深さ(m)・wi 陸の中の水面(m、地面より低ければ見えない)・gw 地下水の線(0〜1)・mill 風車の数・
# person/house/post/well/fact 0〜1・pit 掘った穴の深さ・pw 穴の半分の幅(画素)・sea 海があるか・line 海面の点線・flow 溝から海への流れ・lift 風車で上げる流れ・rain・seep・year 年(0 なら出さない)・
# old 元の地面の線(0〜1)・og 元の高さ・ppm 1m の画素・y0 海面 0m の画面の y・bank 右にも堤防
CUT0 = dict(g=-1.8, s=0.0, peat=-6.0, dike=1.0, ditch=0.0, wi=-30.0, gw=0.0, gwl=-30.0, mill=0.0, person=0.0, house=0.0, post=0.0, well=0.0, fact=0.0, pit=0.0, pw=300.0, sea=1.0, line=1.0, flow=0.0, lift=0.0,
            rain=0.0, seep=0.0, year=0.0, old=0.0, og=1.2, ppm=62.0, y0=470.0, bank=0.0, px=1000.0, clay=0.0, mud=0.0, canal=0.0)
DITCH = (880, 1180, 1480, 1800)
BAND = 84                                                     # 上の面(奥行き)の画素


def _vnoise(h, w, sx, sy, seed):
    a = np.random.default_rng(seed).normal(0, 1, (max(2, h // sy), max(2, w // sx))).astype(np.float32)
    return cv2.resize(a, (w, h), interpolation=cv2.INTER_CUBIC)


@lru_cache(maxsize=None)
def _tex():
    peat = np.array([66, 44, 30], np.float32) * (1 + 0.16 * _vnoise(1400, W, 60, 5, 1) + 0.10 * _vnoise(1400, W, 14, 3, 2))[..., None]
    clay = np.array([112, 116, 118], np.float32) * (1 + 0.06 * _vnoise(1400, W, 300, 10, 3) + 0.05 * _vnoise(1400, W, 6, 6, 4))[..., None]
    grass = np.array([104, 152, 66], np.float32) * (1 + 0.12 * _vnoise(BAND + 1, W, 12, 2, 5) + 0.08 * _vnoise(BAND + 1, W, 160, 20, 6))[..., None]
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    sky = np.array([96, 132, 164], np.float32) * (1 - yy) + np.array([214, 214, 200], np.float32) * yy
    cl = np.clip(_vnoise(H, W, 420, 90, 8) * 0.6 + _vnoise(H, W, 120, 40, 9) * 0.3, 0, 1)[..., None] * (1 - yy)
    sky = sky * (1 - 0.55 * cl) + 245 * 0.55 * cl
    return peat, clay, grass, np.broadcast_to(sky, (H, W, 3)).copy()


def _sm(x, a, b):
    u = np.clip((x - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def profile(s):
    """列ごとの地面の高さ(m)。"""
    x = np.arange(W, dtype=np.float32)
    g = np.full(W, s["g"], np.float32)
    for c in DITCH:
        g -= s["ditch"] * (_sm(x, c - 34, c - 18) - _sm(x, c + 18, c + 34))
    if s["pit"] > 0:
        rough = 30 * np.sin(x / 47) * min(s["pw"] / 400, 1)
        g -= s["pit"] * (_sm(x, 1150 - s["pw"] - 26 + rough, 1150 - s["pw"] + rough) - _sm(x, 1150 + s["pw"] + rough, 1150 + s["pw"] + 26 + rough))
    if s["sea"] > 0:
        beach = _sm(x, 250, 470)
        g = -7.5 * s["sea"] * (1 - beach) + g * (beach if s["sea"] == 1 else 1 - s["sea"] * (1 - beach))
        crest = _sm(x, 360, 440) - _sm(x, 480, 600)
        g = np.maximum(g, g * (1 - s["dike"] * crest) + (s["s"] + 3.2) * s["dike"] * crest)
    if s["canal"] > 0:                                        # 堤防の内側の、1 段高い水路(海面より少し上)
        up = _sm(x, 570, 600) - _sm(x, 715, 750)
        g = np.maximum(g, g * (1 - up) + (s["s"] + 0.95) * up - 50 * (up <= 0)) * s["canal"] + g * (1 - s["canal"])
        g -= 1.1 * s["canal"] * (_sm(x, 618, 632) - _sm(x, 688, 702))
    if s["bank"] > 0:
        crest = _sm(x, 1640, 1740) - _sm(x, 1790, 1860)
        g = np.where(x > 1765, -4.5 * s["bank"] + g * (1 - s["bank"]), g)
        g = np.maximum(g, (s["s"] + 3.2) * crest * s["bank"] - 20 * (1 - crest * s["bank"]) * (crest < 0.02) - 0 + np.where(crest < 0.02, 0, g * (1 - crest)))
    return g


class CutView:
    def __init__(self, s, yt):
        self.s, self.yt = s, yt

    def px(self, x, e):
        return x, self.s["y0"] - e * self.s["ppm"]


def _mill(d, x, y, t, a, size=1.0):
    """レンガの風車。足元の真ん中が (x, y)。"""
    A = int(255 * a)
    h, b, q = 200 * size, 46 * size, 27 * size
    for i in range(int(h)):
        u = i / h
        hw = b + (q - b) * u
        sh = 0.9 + 0.1 * math.sin(i * 0.9)
        d.line([(x - hw, y - i), (x - hw * 0.1, y - i)], fill=(int(150 * sh), int(88 * sh), int(62 * sh), A))
        d.line([(x - hw * 0.1, y - i), (x + hw, y - i)], fill=(int(108 * sh), int(62 * sh), int(46 * sh), A))
    d.polygon([(x - q * 1.25, y - h), (x + q * 1.25, y - h), (x + q * 0.7, y - h - 34 * size), (x - q * 0.7, y - h - 34 * size)], fill=(58, 48, 44, A))
    d.rectangle([x - 9 * size, y - 40 * size, x + 9 * size, y], fill=(44, 34, 30, A))
    hx, hy = x - 4 * size, y - h - 12 * size
    for j in range(4):
        an = t * 0.9 + x * 0.01 + j * math.pi / 2
        ux, uy = math.cos(an), math.sin(an)
        vx, vy = -uy, ux
        r = 150 * size
        d.line([(hx, hy), (hx + ux * r, hy + uy * r)], fill=(60, 48, 40, A), width=max(3, int(6 * size)))
        p = [(hx + ux * r * 0.22, hy + uy * r * 0.22), (hx + ux * r, hy + uy * r), (hx + ux * r + vx * 26 * size, hy + uy * r + vy * 26 * size), (hx + ux * r * 0.22 + vx * 26 * size, hy + uy * r * 0.22 + vy * 26 * size)]
        d.polygon(p, fill=(236, 226, 204, int(225 * a)), outline=(90, 76, 62, A))
        for m in range(1, 6):
            w = 0.22 + 0.78 * m / 6
            d.line([(hx + ux * r * w, hy + uy * r * w), (hx + ux * r * w + vx * 26 * size, hy + uy * r * w + vy * 26 * size)], fill=(120, 100, 80, A), width=1)
    d.ellipse([hx - 7, hy - 7, hx + 7, hy + 7], fill=(40, 32, 28, A))


def _person(d, x, y, h, a=1.0):
    """立つ人(身長 h 画素)。"""
    A, c, k = int(255 * a), (38, 46, 60), h / 170
    d.ellipse([x - 11 * k, y - 170 * k, x + 11 * k, y - 146 * k], fill=(226, 190, 160, A))
    d.pieslice([x - 12 * k, y - 173 * k, x + 12 * k, y - 147 * k], 180, 360, fill=(52, 40, 34, A))
    d.rounded_rectangle([x - 20 * k, y - 145 * k, x + 20 * k, y - 84 * k], 9 * k, fill=(196, 84, 60, A))
    for q in (-1, 1):
        d.rounded_rectangle([x + q * 24 * k - 5 * k, y - 142 * k, x + q * 24 * k + 5 * k, y - 80 * k], 4 * k, fill=(176, 72, 52, A))
        d.rounded_rectangle([x + q * 10 * k - 8 * k, y - 88 * k, x + q * 10 * k + 8 * k, y], 4 * k, fill=c + (A,))


def _house(d, x, y, ppm, a):
    """2 階建て(軒 5.4m・屋根の頂 7m)。"""
    A = int(255 * a)
    w, e, r = 4.2 * ppm, 4.9 * ppm, 6.5 * ppm
    d.rectangle([x - w, y - e, x + w, y], fill=(222, 206, 178, A), outline=(110, 92, 74, A))
    d.rectangle([x + w * 0.35, y - e, x + w, y], fill=(190, 172, 146, A))
    d.polygon([(x - w * 1.08, y - e), (x + w * 1.08, y - e), (x + w * 0.5, y - r), (x - w * 0.5, y - r)], fill=(150, 72, 54, A), outline=(90, 44, 34, A))
    for fl in (0, 1):
        for q in (-0.68, -0.2, 0.62):
            if fl == 0 and q == -0.2:
                d.rectangle([x + q * w - 0.45 * ppm, y - 2.0 * ppm, x + q * w + 0.45 * ppm, y], fill=(86, 60, 44, A))
                continue
            yy = y - (0.9 + 2.55 * fl) * ppm
            d.rectangle([x + q * w - 0.6 * ppm, yy - 1.2 * ppm, x + q * w + 0.6 * ppm, yy], fill=(96, 130, 150, A), outline=(245, 240, 230, A), width=3)


def _arrow(d, p, q, col, w=9, a=1.0):
    d.line([p, q], fill=col + (int(255 * a),), width=w)
    sg.arrow_head(d, p, q, col + (int(255 * a),), 30)


def draw_cut(img, t, c):
    s = state(c, CUT0)
    s["y0"] += 5 * math.sin((c.seg["start"] + t) * 0.5)        # ごくゆっくり揺らす(止めない)
    T = c.seg["start"] + t
    peat, clay, grass, sky = _tex()
    x = np.arange(W, dtype=np.float32)
    e = profile(s)
    yt = s["y0"] - e * s["ppm"]
    yy = np.arange(H, dtype=np.float32)[:, None]
    a = sky.copy()
    # 上の面(奥行き)
    back = yt - BAND
    bi = np.clip(yy - back, 0, BAND).astype(np.int32)
    g = grass[bi, np.arange(W)[None]]
    mud = np.clip((-0.2 - (e - s["g"])) * 3, 0, 1)[None, :, None] * (x[None, :, None] < 1900)
    mud = np.maximum(mud, s["mud"] * np.clip((s["g"] + 0.6 - e) * 3, 0, 1)[None, :, None])
    g = g * (1 - mud) + np.array([92, 72, 54], np.float32) * (0.85 + 0.15 * grass[bi, np.arange(W)[None]][..., :1] / 104) * mud
    sl = np.gradient(yt)[None, :, None]
    g = g * np.clip(1 - sl * 0.10, 0.62, 1.25)
    m = np.clip(yy - back + 0.5, 0, 1)[..., None]
    a = a * (1 - m) + g * m
    # 手前の切り口
    ty = np.clip(yy - yt + 0, 0, 1399).astype(np.int32)
    soil = peat[ty, np.arange(W)[None]]
    ypb = s["y0"] - min(s["peat"], s["g"] - 0.3) * s["ppm"] + 10 * np.sin(x / 130)
    cm = np.clip((yy - ypb) / 3 + 0.5, 0, 1)[..., None]
    cm = np.maximum(cm, s["clay"])
    soil = soil * (1 - cm) + clay[np.clip(yy, 0, 1399).astype(np.int32), np.arange(W)[None]] * cm
    top = np.clip(1 - (yy - yt) / 9, 0, 1)[..., None]
    soil = soil * (1 - top) + np.array([84, 124, 52], np.float32) * top
    soil = soil * (1 - 0.28 * np.clip((yy - yt) / 700, 0, 1))[..., None]
    m = np.clip(yy - yt + 0.5, 0, 1)[..., None]
    a = a * (1 - m) + soil * m
    # 地下水の線より下を青く
    if s["gw"] > 0:
        yg = s["y0"] - s["gwl"] * s["ppm"] + 3 * np.sin(x / 60 + T)
        q = (np.clip(yy - yg, 0, 1) * np.clip(yy - yt, 0, 1) * 0.34 * s["gw"])[..., None]
        a = a * (1 - q) + np.array([60, 130, 200], np.float32) * q

    def water(level, mask, col, top_a=0.94, front_a=0.62):
        nonlocal a
        ys = s["y0"] - level * s["ppm"] + 3 * np.sin(x / 70 + T * 1.6) + 2 * np.sin(x / 31 - T * 2.1)
        wet = (mask & (ys < yt)).astype(np.float32)
        wet = cv2.blur(wet[None], (5, 1))[0]
        tp = (np.clip(yy - (ys - BAND), 0, 1) * np.clip(ys - yy, 0, 1) * np.clip(yy - (back - 0), 0, 1) * wet * top_a)[..., None]
        sh = 1 + 0.10 * np.sin((x[None] + 60 * T) / 38 + yy / 5) * np.sin(yy / 3.3 - T * 2)
        a = a * (1 - tp) + np.array(col, np.float32) * 1.28 * sh[..., None] * tp
        fr = (np.clip(yy - ys, 0, 1) * np.clip(yt - yy, 0, 1) * wet * front_a)[..., None]
        dd = np.clip((yy - ys) / 420, 0, 1)[..., None]
        # 切り口の水は奥の面ではなく水の色だけで
        a = a * (1 - fr) + np.array(col, np.float32) * (1 - 0.45 * dd) * fr
    if s["sea"] > 0:
        water(s["s"], x < 455, (44, 112, 170), front_a=0.9)
    if s["bank"] > 0.5:
        water(s["s"], x > 1770, (44, 112, 170), front_a=0.9)
    if s["canal"] > 0.5:
        water(s["s"] + 0.55, (x > 600) & (x < 720), (58, 130, 186), front_a=0.86)
    if s["wi"] > -20:
        lo = np.full(W, True) if s["sea"] <= 0 else x > (740 if s["canal"] > 0.5 else 440)
        if s["bank"] > 0.5:
            lo &= x < 1770
        water(s["wi"], lo, (58, 130, 186), front_a=0.86)
    img.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    v = c.view = CutView(s, yt)
    c.seg["_credit"] = c.seg["scene"].get("cred", "図: 高さは本当の比、横は縮めてある")
    ys = s["y0"] - s["s"] * s["ppm"]
    gy = s["y0"] - s["g"] * s["ppm"]
    if s["fact"] > 0:                                          # 工場(煙突)
        A = int(255 * s["fact"])
        bx, by = 860, gy - 50
        d.rectangle([bx - 150, by - 120, bx + 150, by], fill=(120, 112, 108, A))
        for j in range(5):
            d.polygon([(bx - 150 + j * 60, by - 120), (bx - 150 + j * 60, by - 165), (bx - 90 + j * 60, by - 120)], fill=(96, 88, 86, A))
        d.rectangle([bx + 170, by - 300, bx + 200, by], fill=(150, 92, 74, A))
        for j in range(7):
            u = ((T * 0.25 + j / 7) % 1)
            rr = 16 + 50 * u
            d.ellipse([bx + 185 + 170 * u - rr, by - 320 - 130 * u - rr, bx + 185 + 170 * u + rr, by - 320 - 130 * u + rr], fill=(90, 90, 94, int(110 * (1 - u) * s["fact"])))
    if s["well"] > 0:                                          # 井戸と、くみ上げる水
        A = int(255 * min(s["well"] * 2, 1))
        for wx in (820, 900):
            d.rectangle([wx - 8, gy - 60, wx + 8, 960], fill=(200, 204, 210, A), outline=(80, 86, 94, A))
            if s["well"] > 0.9:
                for j in range(9):
                    yy_ = 940 - ((T * 260 + j * 110) % 900)
                    if yy_ > gy - 60:
                        d.ellipse([wx - 5, yy_ - 12, wx + 5, yy_ + 12], fill=(90, 180, 250, 255))
    if s["house"] > 0:
        _house(d, s["px"] + 250, gy - 6, s["ppm"], s["house"])
    if s["mill"] > 0:
        for j in range(int(math.ceil(s["mill"]))):
            k = min(1.0, s["mill"] - j)
            _mill(d, 800 + j * 185, gy - 40, T, k, 0.8)
    if s["post"] > 0:                                          # ホルムの柱。頭の高さは og のまま動かない
        A = int(255 * s["post"])
        x0, yh = 1180, s["y0"] - s["og"] * s["ppm"]
        d.rectangle([x0 - 13, yh, x0 + 13, max(yh, gy - 4)], fill=(96, 66, 52, A))
        d.rectangle([x0 - 13, yh, x0 - 4, max(yh, gy - 4)], fill=(146, 102, 80, A))
        d.rectangle([x0 - 18, yh - 10, x0 + 18, yh + 8], fill=(110, 76, 60, A))
        d.rectangle([x0 - 13, gy - 4, x0 + 13, min(s["y0"] - (s["og"] - 6.5) * s["ppm"], 1000)], fill=(96, 66, 52, int(120 * s["post"])), outline=(220, 190, 160, int(150 * s["post"])))
    if s["person"] > 0:
        _person(d, s["px"], gy - 4, 1.7 * s["ppm"], s["person"])
    if s["old"] > 0:
        yo = s["y0"] - s["og"] * s["ppm"]
        for xx in range(620, W, 34):
            d.line([(xx, yo), (xx + 20, yo)], fill=(170, 235, 140, int(255 * s["old"])), width=5)
    if s["line"] > 0 and s["sea"] > 0:                          # 海面の高さ
        for xx in range(int(455), W, 30):
            d.line([(xx, ys), (xx + 17, ys)], fill=(130, 215, 255, int(240 * s["line"])), width=5)
        sg.stext(d, (40, ys - 22), "海面", sg.F("YuGothB.ttc", 40), (170, 226, 255, int(255 * s["line"])), anchor="ls", reg="fig")
    if s["flow"] > 0:
        for j in range(8):
            u = (T * 0.22 + j / 8) % 1
            xx = 1800 - u * 1480
            yf = s["y0"] - (s["g"] + (s["s"] - s["g"]) * max(0, u - 0.72) / 0.28) * s["ppm"] - 40
            _arrow(d, (xx + 60, yf), (xx, yf), (120, 205, 255), 8, s["flow"] * min(1, 4 * u, 4 * (1 - u)))
    if s["lift"] > 0:                                          # 風車が 1 段高い水路へ上げる
        for j in range(3):
            u = (T * 0.35 + j / 3) % 1
            p0, p1 = (870, gy + 10), (665, ys - 50)
            q = (p0[0] + (p1[0] - p0[0]) * u, p0[1] + (p1[1] - p0[1]) * u - 60 * math.sin(math.pi * u))
            r = (p0[0] + (p1[0] - p0[0]) * min(u + 0.12, 1), p0[1] + (p1[1] - p0[1]) * min(u + 0.12, 1) - 60 * math.sin(math.pi * min(u + 0.12, 1)))
            _arrow(d, q, r, (120, 205, 255), 10, s["lift"] * min(1, 5 * u, 5 * (1 - u)))
    if s["rain"] > 0:
        rng = np.random.default_rng(5)
        for px, py, sp in zip(rng.uniform(440, W, 130), rng.uniform(0, 1, 130), rng.uniform(.8, 1.3, 130)):
            yr = ((py + T * 1.3 * sp) % 1) * (gy - 60)
            d.line([(px, yr), (px - 5, yr + 26)], fill=(210, 232, 255, int(170 * s["rain"])), width=3)
    if s["seep"] > 0:
        for j in range(7):
            u = (T * 0.4 + j * 0.37) % 1
            xx = 640 + j * 190
            y1 = gy + 190 - 130 * u
            _arrow(d, (xx, y1 + 46), (xx, y1), (120, 205, 255), 9, s["seep"] * min(1, 4 * u, 4 * (1 - u)))
    if s["year"] > 1:
        yv = int(round(s["year"]))
        f = sg.F("yumindb.ttf", 74)
        d.rounded_rectangle([W / 2 - 190, 34, W / 2 + 190, 134], 10, fill=(10, 12, 16, 185), outline=sg.YEL + (190,), width=2)
        d.text((W / 2, 84), f"{yv}年" if yv < 2026 else "いま", font=f, fill=sg.WHITE, anchor="mm")
        sg.ov.BOXES.append(("corner", (W / 2 - 190, 34, W / 2 + 190, 134), "年", 1.0))
    common_fx(d, c)


# ---- 説の札 ----
def draw_hypo(img, t, c):
    """考えられる説の札。EP に hypo=[("海が上がった", "assets/storm.jpg"), …, ("？", None)]。scene: n 札の数、marks={番号: "×"|"△"|"○"}(出したまま)、now=見ている番号。fx: mark(i, s)・card4(4 枚目を出す)。"""
    sc = c.seg["scene"]
    items = c.st.ep["hypo"]
    n0 = sum(1 for _, src in items if src)                     # 絵のある札。「？」の札は card4 か n で出す
    img.paste(Image.fromarray(sg.grade(sg.dark_bg((22, 28, 40)), 0.2)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    four = max([c.k(f, 0.6) for f in c.active("card4")] + [1.0 if sc.get("n", n0) > n0 else 0.0])
    marks = {int(k): (v, 1.0) for k, v in sc.get("marks", {}).items()}
    for f in c.active("mark"):
        marks[f["i"]] = (f["s"], c.k(f, 0.35))
    now = sc.get("now")
    n = n0 + four
    gap = 50 - 14 * min(max(n - 3, 0), 1)
    bw = min(520, (1748 - gap * (n - 1)) / n)
    bh = bw * 0.66
    x = W / 2 - (bw * n + gap * (n - 1)) / 2
    for i, (name, src) in enumerate(items):
        a = ease((t - 0.18 * i) / 0.45) if i < n0 and sc.get("intro") else (1.0 if i < n0 else four)
        if a <= 0:
            continue
        up = 18 * math.sin((c.seg["start"] + t) * 0.8 + i) * 0.35 + (26 if now == i else 0)
        X, Y = x + i * (bw + gap), 350 - up
        w, h = int(bw), int(bh)
        if src:
            pic = c.st.media.image(src)
            z = 1 + 0.01 * t
            cw, ch = int(W / z), int(W / z * h / w)
            cy = max(0, (H - ch) // 2)
            tile = cv2.resize(pic[cy:cy + ch, (W - cw) // 2:(W - cw) // 2 + cw], (w, h), interpolation=cv2.INTER_AREA)
            if (now is not None and now != i) or (i in marks and marks[i][0] == "×"):
                tile = (tile * 0.42).astype(np.uint8)
        else:
            tile = np.full((h, w, 3), (30, 36, 50), np.uint8)
        img.paste(Image.fromarray(tile), (int(X), int(Y)), Image.new("L", (w, h), int(255 * a)))
        d = ImageDraw.Draw(img, "RGBA")
        d.rectangle([X, Y, X + w, Y + h], outline=(sg.YEL if now == i else sg.WHITE) + (int(230 * a),), width=6 if now == i else 3)
        if src:
            sg.stext(d, (X + w / 2, Y + h + 24), name, sg.F("YuGothB.ttc", 44), (sg.YEL if now == i else sg.WHITE) + (int(255 * a),), anchor="ma", reg="fig")
        else:
            sg.stext(d, (X + w / 2, Y + h / 2), "？", sg.F("meiryob.ttc", 150), sg.YEL + (int(255 * a),), anchor="mm")
        if i in marks:
            m, k = marks[i]
            col = {"×": (255, 92, 72), "△": (255, 214, 64), "○": (120, 220, 140)}[m]
            sg.stext(d, (X + w / 2, Y + h / 2), m, sg.F("meiryob.ttc", int(230 * (1.3 - 0.3 * k))), col + (int(255 * k),), anchor="mm")
    c.seg["_credit"] = "イメージ(AI で作成)"
    common_fx(d, c)
