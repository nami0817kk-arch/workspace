"""象潟の回の地形をまとめて作る(1 回だけ。cache/kisakata に置く): 標高 3 段・空中写真 3 段・昔の海の範囲・島・くずれる前の鳥海山と岩なだれの道(想像図)。
python episodes/kisakata/sbuild.py   (出典：国土地理院 標高タイル 1m・5m・10m・全国最新写真(シームレス)。飯豊山の build.py の部品を使う)"""
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage as nd

D = Path(__file__).parent
sys.path[:0] = [str(D.parent / "iide"), str(D.parents[1])]
import build as b  # noqa: E402
from naze import dem  # noqa: E402
from naze.config import CACHE  # noqa: E402

OUT = b.OUT = CACHE / "kisakata"
LON0, LAT0 = b.LON0, b.LAT0 = 139.9075, 39.2175                  # 原点(昔の海の真ん中)
KM = b.KM = 40075.016686 * math.cos(math.radians(LAT0))
META, km = b.META, b.km
BOX = dict(n=(139.885, 39.195, 139.93, 39.238), m=(139.84, 39.06, 140.14, 39.34), w=(137.6, 37.6, 142.4, 41.2))
PT = dict(tera=(139.9019, 39.2156), eki=(139.9014, 39.2095), chokai=(140.0489, 39.0992), nikaho=(139.9625, 39.2925), kuchi=(139.8965, 39.2138))


def lagoon(h, r):
    """昔の海の範囲(想像): 標高 3m より低い、つながった低地を、ふちをなめらかにして取る。"""
    x0, y0, _ = META["h_n"]
    X = x0 + np.arange(h.shape[1]) * r
    Y = y0 - np.arange(h.shape[0]) * r
    low = (h < .0031) & (h > .0002)
    west = np.interp(Y, [-1.9, -1.1, -.85, -.5, -.2, .3, .9, 1.5, 2.0], [-.9, -.75, -.62, -.48, -.46, -.42, -.28, -.1, .1])   # 海側の砂丘と町の線(外の海へあふれない)
    rng = np.random.default_rng(3)                               # 岸はまっすぐにしない(見本)
    wob = nd.gaussian_filter1d(rng.normal(0, 1, len(Y) // 8 + 2), 14) * 14 * .035
    west = west + np.interp(np.arange(len(Y)), np.arange(len(wob)) * 8, wob)
    low &= X[None] > west[:, None]
    lab, _ = nd.label(low)
    k = np.bincount(lab[int((y0 + .1) / r) - 4:int((y0 + .1) / r) + 5, int((.1 - x0) / r) - 4:int((.1 - x0) / r) + 5].ravel())
    k[0] = 0
    m = lab == k.argmax()
    s = cv2.resize(nd.binary_fill_holes(nd.binary_closing(m, iterations=6)).astype(np.float32), None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
    s = cv2.GaussianBlur(s, (0, 0), 7) > .5                      # 田んぼの四角い角を丸める
    return cv2.resize(s.astype(np.float32), (h.shape[1], h.shape[0])) > .5


def main():
    OUT.mkdir(exist_ok=True)
    h = np.load(OUT / "h.npy")                                   # 1m と 5m を合わせた物(z17)
    u, v = (int(q) // 256 * 256 for q in b.uv(BOX["n"][0], BOX["n"][3], 17))
    z = np.where(np.isfinite(h), np.maximum(h, .25), 0).astype(np.float32)
    pond = ~np.isfinite(h)                                       # 池も「測れない所」なので、海とは分ける
    lab, n = nd.label(pond)
    c = np.bincount(lab.ravel())
    c[0] = 0
    idx = nd.distance_transform_edt(pond, return_distances=False, return_indices=True)
    z = np.where(pond & (lab != c.argmax()), z[tuple(idx)], z)
    b.save("h_n", z, 17, u, v)
    for k, zz in (("m", 14), ("w", 9)):
        d = dem.load(*BOX[k], zz)
        a = np.where(np.isfinite(d.h), np.maximum(d.h, .25), 0.0).astype(np.float32)
        b.save("h_" + k, a, zz, int(d.x0 * 256), int(d.y0 * 256))
    for k, zz in (("n", 17), ("m", 15), ("w", 9)):
        a, uu, vv = b.photo(BOX[k], zz)
        b.save("p_" + k, a, zz, uu, vv)
    json.dump(META, open(OUT / "meta.json", "w"))
    after()


def after():
    META.update(json.load(open(OUT / "meta.json")))
    z = np.load(OUT / "h_n.npy") / 1000
    x0, y0, r = META["h_n"]
    m = lagoon(z, r)
    print("lagoon km2", m.sum() * r * r)
    s = cv2.resize(m.astype(np.float32), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
    np.save(OUT / "f_lake.npy", cv2.GaussianBlur(s, (0, 0), 2))
    META["fl"] = [x0 + r / 2, y0 - r / 2, r * 2]
    isl = (z > .0032) & m
    il, n = nd.label(nd.binary_opening(isl, iterations=2))
    L = []
    for i, q in enumerate(nd.find_objects(il), 1):
        a = il[q] == i
        ar, top = a.sum() * r * r * 1e6, z[q][a].max() * 1000
        if ar >= 60 and top >= 4.0:
            cy, cx = nd.center_of_mass(a)
            L.append([round(x0 + (q[1].start + cx) * r, 4), round(y0 - (q[0].start + cy) * r, 4), round(float(top), 1), int(ar)])
        else:
            il[q][a] = 0
    L.sort(key=lambda e: -e[2])
    print("islands", len(L), L[:12])
    json.dump(L, open(D / "data" / "isles.json", "w"))
    s = cv2.resize((il > 0).astype(np.float32), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
    np.save(OUT / "f_isle.npy", s)
    # 昔の海の底: 道と水路の段をならす(島はそのまま)。今の高さに足す値
    s2 = lambda a, i=cv2.INTER_AREA: cv2.resize(a.astype(np.float32), None, fx=.25, fy=.25, interpolation=i)
    zz, mm, ii = s2(z), s2(m) > .3, s2(il > 0) > .05
    ii = nd.binary_dilation(ii, iterations=2)
    o = nd.grey_opening(zz, size=(17, 17))
    o = cv2.GaussianBlur(np.minimum(o, .0022), (0, 0), 6) - .0005
    dl = np.where(mm & ~ii, np.minimum(o - zz, .0005), 0)
    np.save(OUT / "f_bed.npy", cv2.resize(cv2.GaussianBlur(dl.astype(np.float32), (0, 0), 1), (s.shape[1], s.shape[0])))
    # 松の位置: 島の上に、8m ほどおき
    rng, T = np.random.default_rng(4), []
    for x, y, top, ar in L:
        R = math.sqrt(ar / math.pi) * 1.5 / 1000
        for _ in range(int(min(ar / 18, 220)) + 2):
            p = (x + rng.uniform(-R, R), y + rng.uniform(-R, R))
            i, j = int((y0 - p[1]) / r), int((p[0] - x0) / r)
            if 0 <= i < il.shape[0] and 0 <= j < il.shape[1] and il[i, j] and all((p[0] - a) ** 2 + (p[1] - c) ** 2 > .0045 ** 2 for a, c, *_ in T[-220:]):
                T.append([p[0], p[1], float(z[i, j]), rng.uniform(.006, .012)])
    np.save(OUT / "pines.npy", np.array(T))
    print("pines", len(T))
    slide()
    for k, lv in (("n", 5), ("m", 5), ("w", 4)):
        b.mips("g_" + k, np.load(OUT / f"h_{k}.npy") / 1000, *META["h_" + k], lv)
    tone()
    for f in OUT.glob("*_flat.npy"):
        f.unlink()
    json.dump(META, open(OUT / "meta.json", "w"))


def tone():
    """写真の色をそろえる(撮った日で明るさが違う)。"""
    for k, sig in (("n", 160), ("m", 90), ("w", 8)):
        a = np.load(OUT / f"p_{k}.npy")
        s = cv2.resize(a, None, fx=1 / 8, fy=1 / 8, interpolation=cv2.INTER_AREA).astype(np.float32)
        x0, y0, r = META["p_" + k]
        h = b.at("h_" + k, np.load(OUT / f"h_{k}.npy"), s.shape[:2], (x0 + r * 3.5, y0 - r * 3.5, r * 8))
        g0 = cv2.GaussianBlur(np.minimum(s, 170), (0, 0), sig / 8)
        u = np.clip((h - 900) / 900, 0, 1)[..., None]
        tgt = np.array([92, 112, 70], np.float32) * (1 - u) + np.array([120, 128, 84], np.float32) * u
        g = 1 + (np.clip(tgt / np.maximum(g0, 14), .5, 2.4) - 1) * (.95 if k == "w" else .6)
        g[h < .2] = 1
        G = cv2.resize(g, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_LINEAR)
        b.mips("c_" + k, np.clip(a * G, 0, 250).astype(np.uint8), x0, y0, r)


def slide():
    """くずれる前の山(足す高さ)と、岩なだれの通り道(着く順 0〜1)。どちらも想像図。"""
    h = np.load(OUT / "h_m.npy")
    k = 4
    h = cv2.resize(h[:h.shape[0] // k * k, :h.shape[1] // k * k], None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA)
    x0, y0, r = META["h_m"]
    x0, y0, r = x0 + r * (k - 1) / 2, y0 - r * (k - 1) / 2, r * k
    META["fm"] = [x0, y0, r]
    Y, X = np.mgrid[0:h.shape[0], 0:h.shape[1]]
    X, Y = x0 + X * r, y0 - Y * r
    cx, cy = (float(q) for q in km(*PT["chokai"]))
    q = np.hypot(X - cx, Y - (cy + .1))
    cone = np.interp(q, [0, .4, 1.2, 2.4, 3.6, 5.0, 6.5], [2380, 2260, 1960, 1560, 1180, 820, 560])
    an = np.degrees(np.arctan2(X - cx, Y - cy))                  # 北が 0
    w = np.clip((62 - np.abs(an + 8)) / 22, 0, 1) * np.clip((5.6 - q) / 1.6, 0, 1)
    d = np.maximum(cone - h, 0) * w
    d = cv2.GaussianBlur(d.astype(np.float32), (0, 0), 3)
    print("くずれた量(絵の上) km3", d.sum() * r * r / 1000, "いちばん厚い m", d.max())
    np.save(OUT / "f_cone.npy", (d / 1000).astype(np.float32))
    from scipy.spatial import cKDTree
    from skimage.graph import route_through_array
    s = cv2.GaussianBlur(h, (0, 0), 2)
    rel = s - cv2.GaussianBlur(h, (0, 0), 30)                    # 谷は低い
    cost = np.exp(np.clip(rel / 40, -2.5, 5)) + .05
    cost[h < .2] = 50
    ij = lambda a, c: np.unravel_index(np.argmin(np.hypot(X - a, Y - c)), h.shape)
    way, _ = route_through_array(cost, ij(cx, cy + .9), ij(*km(139.925, 39.245)))
    way = np.array(way)
    w2 = nd.gaussian_filter1d(np.c_[X[0, way[:, 1]], Y[way[:, 0], 0]], 12, axis=0, mode="nearest")
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(w2, axis=0).T))]
    v = w2[-1] - w2[-40]
    w2 = np.r_[w2, w2[-1] + v / np.linalg.norm(v) * np.arange(.05, 2.5, .05)[:, None]]
    L = np.r_[L, L[-1] + np.arange(.05, 2.5, .05)]
    print("なだれの道 km", L[-1], w2[::120].round(1).tolist())
    np.save(OUT / "run_path.npy", np.c_[w2, L])
    dd, k2 = cKDTree(w2).query(np.c_[X.ravel(), Y.ravel()])
    dd, u = dd.reshape(h.shape), (L[k2] / L[-1]).reshape(h.shape)
    wid = np.interp(u, [0, .2, .45, .62, .78, 1], [1.5, 1.5, 1.7, 2.8, 5.2, 5.6])
    zw = np.interp(u, np.linspace(0, 1, len(w2)), [s[ij(*q)] for q in w2])
    over = np.clip((s - zw - 90) / 160, 0, 1) * (u > .15)
    f = u * .9 + .12 * dd / wid + np.clip(dd / wid - .85, 0, 9) * 3 + over * 1.5
    np.save(OUT / "f_run.npy", cv2.GaussianBlur(np.minimum(f, 9).astype(np.float32), (0, 0), 1.2))


if __name__ == "__main__":
    (D / "data").mkdir(exist_ok=True)
    after() if "after" in sys.argv else main()
