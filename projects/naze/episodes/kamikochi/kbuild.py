"""上高地の回の地形をまとめて作る(1 回だけ。cache/kami に置く): 標高 3 段・空中写真 4 段・県境・川の道・昔の地形の想像図。
python episodes/kamikochi/kbuild.py   (出典：国土地理院 標高タイル・全国最新写真(シームレス)・ベクトルタイル。飯豊山の build.py の部品を使う)"""
import heapq
import json
import math
import sys
from pathlib import Path

import cv2
import numba
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.interpolate import PchipInterpolator

D = Path(__file__).parent
sys.path[:0] = [str(D.parent / "iide"), str(D.parents[1])]
import build as b  # noqa: E402
from naze import dem  # noqa: E402
from naze.config import CACHE  # noqa: E402

OUT = b.OUT = CACHE / "kami"
LON0, LAT0 = b.LON0, b.LAT0 = 137.6192, 36.2297                  # 原点(大正池)
KM = b.KM = 40075.016686 * math.cos(math.radians(LAT0))
META = b.META
km = b.km
BOX = dict(n=(137.50, 36.135, 137.73, 36.325), m=(136.95, 35.95, 138.30, 36.95), w=(136.1, 35.2, 140.4, 38.7))
TBOX = (137.538, 36.178, 137.652, 36.262)
PT = dict(yokoo=(137.6935, 36.2975), tokusawa=(137.691, 36.265), myojin=(137.663, 36.2535), kappa=(137.6378, 36.2487), taisho=(137.6192, 36.2297), kama=(137.6121, 36.2118), naka=(137.6013, 36.2048), hirayu=(137.5542, 36.1914), abo=(137.5842, 36.1944),
          yake=(137.5871, 36.227), shira=(137.5733, 36.2106), akan=(137.5727, 36.2003), aboyama=(137.5949, 36.1908), kasumi=(137.6406, 36.2212), hotaka=(137.648, 36.2892), sawando=(137.6614, 36.1667), matsumoto=(137.972, 36.238), takayama=(137.2523, 36.1461))
#  昔の川の道(推定): 経度・緯度・昔の川底の高さ(m)。大正池の下 1200m だけが穴の記録、ほかは下り坂になるように置いた値
OLD = [(137.6935, 36.2975, 1500), (137.691, 36.265, 1400), (137.663, 36.2535, 1300), (137.6378, 36.2487, 1240), (137.6192, 36.2297, 1200), (137.6121, 36.2125, 1175), (137.6005, 36.2055, 1155), (137.5842, 36.1965, 1130), (137.5680, 36.1925, 1105), (137.5560, 36.1960, 1085), (137.5535, 36.2120, 1040), (137.5480, 36.2300, 985), (137.5420, 36.2480, 920)]


def old_path():
    """昔の川の道を 20m おきに: x, y(km)、川底(m)、河童橋からの km。"""
    p = np.array(OLD)
    x, y = km(p[:, 0], p[:, 1])
    s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
    g = np.arange(0, s[-1], .02)
    return np.interp(g, s, nd.gaussian_filter1d(x, .01)), PchipInterpolator(s, x)(g), PchipInterpolator(s, y)(g), PchipInterpolator(s, p[:, 2])(g), g - s[3]


def border():
    src = {}
    exec((D / "mvt.py").read_text(encoding="utf-8"), src)
    o = dict(wide=src["boundary"](10, BOX["w"], CACHE / "bvmap"), near=src["boundary"](13, BOX["n"], CACHE / "bvmap"))
    e = [(i, p) for i, l in enumerate(o["wide"]) for p in (l[0], l[-1])]
    for i, p in e:                                               # 線の切れ目(タイルの継ぎ目・未定の所)をつなぐ
        q = min((c for j, c in e if j != i), key=lambda c: (p[0] - c[0]) ** 2 + (p[1] - c[1]) ** 2)
        if 0 < math.dist(p, q) < .04:
            o["wide"].append([p, q])
    r = {k: [[[round(x, 5), round(y, 5)] for x, y in l] for l in v if len(l) > 1] for k, v in o.items()}
    json.dump(r, open(D / "data" / "border.json", "w"), separators=(",", ":"))
    print({k: len(v) for k, v in r.items()})
    return r


@numba.njit(cache=True)
def _down(h, sea):
    """海から逆に水をためていき、どの画素も次に流れる先を持つ(くぼ地はあふれる所まで埋める)。"""
    R, C = h.shape
    nxt = np.full(R * C, -1, np.int64)
    done = np.zeros(R * C, np.uint8)
    q = [(h[0, 0], np.int64(0))]
    q.pop()
    for i in range(R):
        for j in range(C):
            if sea[i, j] and 0 < i < R - 1 and 0 < j < C - 1 and not (sea[i - 1, j] and sea[i + 1, j] and sea[i, j - 1] and sea[i, j + 1]):
                done[i * C + j] = 1
                heapq.heappush(q, (np.float32(0), np.int64(i * C + j)))
            elif sea[i, j]:
                done[i * C + j] = 1
    while q:
        z, k = heapq.heappop(q)
        i, j = k // C, k % C
        for a in (-1, 0, 1):
            for c in (-1, 0, 1):
                y, x = i + a, j + c
                if 0 <= y < R and 0 <= x < C and not done[y * C + x]:
                    done[y * C + x] = 1
                    nxt[y * C + x] = k
                    heapq.heappush(q, (max(z, h[y, x]), np.int64(y * C + x)))
    return nxt


def rivers(h, ok, u, v, z):
    sea, _ = nd.label(~ok)
    sea = sea == np.argmax(np.bincount(sea.ravel())[1:]) + 1
    nxt = _down(np.where(ok, h, 0).astype(np.float32), sea)
    o = {}
    for n, p in (("now", PT["yokoo"]), ("old", (137.5420, 36.2480)), ("miya", PT["takayama"]), ("takahara", PT["hirayu"])):
        x, y = b.uv(*p, z)
        k = int(y - v) * h.shape[1] + int(x - u)
        l = []
        while k >= 0:
            l.append((k % h.shape[1], k // h.shape[1]))
            k = nxt[k]
        l = np.array(l, float)
        u0, v0 = b.uv(LON0, LAT0, z)
        r = KM / (2 ** z * 256)
        l = np.c_[(l[:, 0] + .5 + u - u0) * r, (v0 - v - l[:, 1] - .5) * r]
        l = nd.gaussian_filter1d(l, 2.0, axis=0, mode="nearest")
        o[n] = l
        print("river", n, len(l), np.hypot(*np.diff(l, axis=0).T).sum().round(1), "km", l[-1].round(1))
    return o


def field(box, r, lines, along=False):
    """線からの距離(km)。along なら、いちばん近い点の道のり(km)も。"""
    x0, y0, w, h = box
    im = np.zeros((h, w), np.int32)
    n = 0
    al = [0.]
    for l in lines:
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]
        g = np.arange(0, s[-1], r * .5)
        X = ((np.interp(g, s, l[:, 0]) - x0) / r).round().astype(int)
        Y = ((y0 - np.interp(g, s, l[:, 1])) / r).round().astype(int)
        k = (X >= 0) & (X < w) & (Y >= 0) & (Y < h)
        im[Y[k], X[k]] = np.arange(n + 1, n + 1 + len(g))[k]
        n += len(g)
        al += g.tolist()
    if not along:
        return (nd.distance_transform_edt(im == 0) * r).astype(np.float32)
    dd, ii = nd.distance_transform_edt(im == 0, return_indices=True)
    return (dd * r).astype(np.float32), np.array(al, np.float32)[im[tuple(ii)]]


def main():
    OUT.mkdir(exist_ok=True)
    Bd = border()
    hs = {}
    for k, z in (("n", 14), ("m", 11), ("w", 10)):
        d = dem.load(*BOX[k], z)
        h, ok = np.where(np.isfinite(d.h), d.h, 0.0).astype(np.float32), np.isfinite(d.h)
        u, v = int(d.x0 * 256), int(d.y0 * 256)
        hs[k] = (h, ok, u, v, z)
        b.save("h_" + k, h, z, u, v)
    for k, z in (("n", 15), ("m", 12), ("w", 10)):
        a, u, v = b.photo(BOX[k], z)
        b.save("p_" + k, a, z, u, v)
    _, ox, oy, oz, os_ = old_path()
    u0, v0 = b.uv(LON0, LAT0, 17)
    rr = KM / (2 ** 17 * 256)
    tx, ty = ox / rr + u0, v0 - oy / rr
    a, u, v = b.photo(TBOX, 17, lambda x, y: np.hypot(tx - (x + .5) * 256, ty - (y + .5) * 256).min() < 1100)
    c, u2, v2 = b.photo(TBOX, 15)
    c = cv2.resize(c, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC)[v - v2 * 4:v - v2 * 4 + a.shape[0], u - u2 * 4:u - u2 * 4 + a.shape[1]]
    a = a[:c.shape[0], :c.shape[1]]
    m = nd.binary_erosion(cv2.resize((a.max(2) > 0).astype(np.uint8), None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA) > 0, iterations=3).astype(np.float32)
    m = np.clip(cv2.resize(cv2.GaussianBlur(m, (0, 0), 12), (a.shape[1], a.shape[0]))[..., None] * 2 - 1, 0, 1)
    b.save("p_t", (a * m + c * (1 - m)).astype(np.uint8), 17, u, v)
    # 川(海までは z10 の標高、近くは z14)
    rv = rivers(*hs["w"])
    h, ok, u, v, z = hs["n"]
    x0, y0, r = META["h_n"]
    json.dump(META, open(OUT / "meta.json", "w"))
    # 近くの梓川: いちばん低い所をつなぐ
    nx = _down(h, np.pad(np.zeros((h.shape[0] - 2, h.shape[1] - 2), bool), 1, constant_values=False) | _edge_low(h, x0, y0, r))
    x, y = km(*PT["yokoo"])
    k = int((y0 - y) / r) * h.shape[1] + int((x - x0) / r)
    l = []
    while k >= 0:
        l.append((k % h.shape[1], k // h.shape[1]))
        k = nx[k]
    l = np.array(l, float)
    near = nd.gaussian_filter1d(np.c_[x0 + l[:, 0] * r, y0 - l[:, 1] * r], 3, axis=0, mode="nearest")
    e = near[-1]
    far = rv["now"]
    i = np.argmin(np.hypot(*(far - e).T))
    rv["now"] = np.r_[near[::4], far[i + 2:]]
    rv["old"] = np.r_[np.c_[ox, oy][::3], rv["old"][2:]]
    for n in rv:
        np.save(OUT / f"rv_{n}.npy", rv[n])
    print("near river", len(near), near[-1])
    # 近くの格子(15m)に、川・県・昔の地形
    s = 2
    hh = cv2.resize(h, None, fx=1 / s, fy=1 / s, interpolation=cv2.INTER_AREA)
    G = (x0, y0, hh.shape[1], hh.shape[0])
    R = r * s
    dn, an = field(G, R, [near], True)
    do, ao = field(G, R, [np.c_[ox, oy]], True)
    fz = np.interp(ao, os_ - os_[0], oz)
    sa = ao + os_[0]
    np.save(OUT / "old_path.npy", np.c_[ox, oy, oz, os_])
    META["fld"] = [x0, y0, R]
    for n, a in (("dn", dn), ("an", an), ("do", do), ("ao", ao)):
        np.save(OUT / f"f_{n}.npy", cv2.GaussianBlur(a, (0, 0), 1.0))
    # 昔の谷: 底から 0.62 の坂。いまの地面より低い所だけ掘る
    rng = cv2.GaussianBlur(np.random.default_rng(4).standard_normal(hh.shape).astype(np.float32), (0, 0), 14) * 14 * 45
    tgt = fz + np.maximum(do * 1000 - 70, 0) * .58 + rng * np.clip(do / .4, 0, 1)
    cv = np.minimum(tgt - hh, 0) * np.clip((2.2 - do) / .5, 0, 1)
    cv = cv2.GaussianBlur(cv.astype(np.float32), (0, 0), 1.5)
    naka_s = sa.ravel()[np.argmin(np.hypot(*(np.mgrid[0:hh.shape[0], 0:hh.shape[1]] - np.array([(y0 - km(*PT["naka"])[1]) / R, (km(*PT["naka"])[0] - x0) / R])[:, None, None])).ravel())]
    g = np.clip((sa - naka_s + .35) / .9, 0, 1)
    g = g * g * (3 - 2 * g)
    np.save(OUT / "f_floor.npy", (cv * (1 - g) / 1000).astype(np.float32))
    np.save(OUT / "f_gorge.npy", (cv * g / 1000).astype(np.float32))
    # 霞沢岳〜中ノ湯の上〜安房山の尾根(低い所 1500m)
    A, B = np.array(km(*PT["kasumi"])), np.array(km(*PT["aboyama"]))
    yy, xx = np.mgrid[0:hh.shape[0], 0:hh.shape[1]]
    X, Y = x0 + xx * R, y0 - yy * R
    v = (B - A) / np.linalg.norm(B - A)
    al = (X - A[0]) * v[0] + (Y - A[1]) * v[1]
    ac = np.abs(-(X - A[0]) * v[1] + (Y - A[1]) * v[0])
    nl = near[np.argmin(np.abs(-(near[:, 0] - A[0]) * v[1] + (near[:, 1] - A[1]) * v[0]) + 9 * (np.hypot(*(near - km(*PT["naka"])).T) > 2.2))]
    low = (nl - A) @ v
    print("ridge low at", nl, "along", low, "of", np.linalg.norm(B - A))
    crest = 1516 + np.maximum(np.abs(al - low) * 1000 - 60, 0) * .45
    rd = np.maximum(crest - np.maximum(ac * 1000 - 40, 0) * .62 + rng * .5 * np.clip(ac / .2, 0, 1) - hh, 0) * np.clip(np.minimum(al + .2, np.linalg.norm(B - A) + .2 - al) / .2, 0, 1)
    rd = cv2.GaussianBlur(rd.astype(np.float32), (0, 0), 1.5)
    np.save(OUT / "f_ridge.npy", rd / 1000)
    META["low"] = [float(nl[0]), float(nl[1]), 0]
    lake_h = hh + cv * (1 - g) + rd
    lab, _ = nd.label(lake_h < 1497)
    tx, ty = km(*PT["taisho"])
    q = lab[int((y0 - ty) / R), int((tx - x0) / R)]
    mk = lab == q
    print("lake km2", mk.sum() * R * R, "touches edge", mk[0].any() or mk[-1].any() or mk[:, 0].any() or mk[:, -1].any(), "len", np.ptp(sa[mk]))
    np.save(OUT / "f_lake.npy", cv2.GaussianBlur(nd.binary_dilation(mk, iterations=5).astype(np.float32), (0, 0), 1))
    # 県: 1 岐阜 2 長野 4 ほか 0 海
    for k, ls in (("n", Bd["near"]), ("m", Bd["wide"]), ("w", Bd["wide"])):
        h, ok, u, v, z = hs[k]
        zz = z if k != "n" else 13
        sc = 2.0 ** (zz - z)
        shp = (int(h.shape[0] * sc), int(h.shape[1] * sc))
        im = Image.new("L", shp[::-1], 1)
        b.lines(ImageDraw.Draw(im), ls, u * sc, v * sc, zz, 2)
        sea = cv2.resize((~ok).astype(np.uint8), shp[::-1], interpolation=cv2.INTER_NEAREST) > 0
        if k == "n":
            sea[:] = False
        lab, _ = nd.label((np.asarray(im) > 0) & ~sea)
        o = np.full(shp, 4, np.uint8)
        o[sea] = 0
        for i, pts in ((1, [PT["hirayu"]] + ([PT["takayama"]] if k != "n" else [])), (2, [PT["kappa"]] + ([PT["matsumoto"]] if k != "n" else []))):
            for p in pts:
                q = b.seed(lab, *p, u * sc, v * sc, zz)
                print(k, i, q, (lab == q).mean().round(3))
                if q:
                    o[lab == q] = i
        ln = np.asarray(im) == 0
        ix = nd.distance_transform_edt(ln, return_distances=False, return_indices=True)
        o = np.where(ln & ~sea, o[tuple(ix)], o).astype(np.uint8)
        b.save("lab_" + k, o, zz, u * sc, v * sc)
        np.save(OUT / f"bd_{k}.npy", (nd.distance_transform_edt(~ln) * KM / (2 ** zz * 256)).astype(np.float32))
    json.dump(META, open(OUT / "meta.json", "w"))
    pond()
    tone()


def pond():
    """1915 年にできた大正池の、できたばかりの広さ(標高 1499.5m より低い川原。見本)。"""
    M = json.load(open(OUT / "meta.json"))
    h = cv2.resize(np.load(OUT / "h_n.npy"), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
    s = np.load(OUT / "f_ao.npy") + np.load(OUT / "old_path.npy")[0, 3]
    m = (h < 1499.5) & (s > 1.75) & (s < 3.25) & (np.load(OUT / "f_do.npy") < .6)
    print("pond km2", m.sum() * M["fld"][2] ** 2)
    np.save(OUT / "f_pond.npy", cv2.GaussianBlur(nd.binary_dilation(m, iterations=1).astype(np.float32), (0, 0), 1))


def _edge_low(h, x0, y0, r):
    """梓川が範囲の外へ出る所(東か南のふちで、沢渡の先のいちばん低い所)を出口にする。"""
    o = np.zeros(h.shape, bool)
    j = h.shape[1] - 3
    x, y = km(*PT["sawando"])
    i0 = int((y0 - y) / r)
    col = h[i0 - 250:, j]
    row = h[h.shape[0] - 3, int((x - x0) / r) - 100:]
    if col.min() < row.min():
        o[i0 - 250 + int(col.argmin()), j] = True
    else:
        o[h.shape[0] - 3, int((x - x0) / r) - 100 + int(row.argmin())] = True
    print("exit", col.min(), row.min())
    return o


def tone():
    META.update(json.load(open(OUT / "meta.json")))
    gains = {}
    for k, sig, amt in (("n", 60, .62), ("m", 12, .7), ("w", 5, .6)):
        a = np.load(OUT / f"p_{k}.npy").astype(np.float32)
        s = cv2.resize(a, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
        hk = np.load(OUT / f"h_{k}.npy")
        x0, y0, r = META["p_" + k]
        h = b.at("h_" + k, hk, s.shape[:2], (x0, y0, r * 4))
        u = np.clip((h - 2250) / 500, 0, 1)[..., None]
        w = np.clip((700 - h) / 500, 0, 1)[..., None] * .6
        tgt = np.array([66, 92, 50], np.float32) * (1 - u) + np.array([142, 138, 126], np.float32) * u
        tgt = tgt * (1 - w) + np.array([118, 126, 92], np.float32) * w
        B = cv2.GaussianBlur(np.minimum(s, 150), (0, 0), sig / 4)
        g = 1 + (np.clip(tgt / np.maximum(B, 12), .45, 2.4) - 1) * amt
        if k != "n":
            g[h < .5] = 1
        gains[k] = (g, (x0, y0, r * 4))
        G = cv2.resize(g, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_LINEAR)
        b.mips("c_" + k, np.clip(a * G, 0, 250).astype(np.uint8), x0, y0, r)
    a = np.load(OUT / "p_t.npy")
    x0, y0, r = META["p_t"]
    # 撮った日がちがう写真の境目: 細かい写真の明るさを、150m ごとの平均で z15 の写真にそろえる
    sm = cv2.resize(a, None, fx=1 / 16, fy=1 / 16, interpolation=cv2.INTER_AREA).astype(np.float32)
    lo = cv2.GaussianBlur(np.minimum(sm, 170), (0, 0), 9)
    nrm = np.clip(np.array([62, 80, 54], np.float32) / np.maximum(lo, 10), .5, 2.2) ** .6
    nrm = cv2.resize(nrm, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_LINEAR)
    g, (gx, gy, gr) = gains["n"]
    for i in range(0, a.shape[0], 1024):
        t = a[i:i + 1024] * nrm[i:i + 1024]
        X = ((x0 + np.arange(a.shape[1]) * r - gx) / gr).astype(np.float32)
        Y = ((gy - (y0 - (i + np.arange(t.shape[0])) * r)) / gr).astype(np.float32)
        a[i:i + 1024] = np.clip(t * cv2.remap(g, np.broadcast_to(X, t.shape[:2]), np.broadcast_to(Y[:, None], t.shape[:2]), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE), 0, 250)
    b.mips("c_t", a, x0, y0, r)
    for k, n in (("n", 5), ("m", 4), ("w", 3)):
        b.mips("g_" + k, np.load(OUT / f"h_{k}.npy") / 1000, *META["h_" + k], n)
    for f in OUT.glob("*_flat.npy"):
        f.unlink()
    json.dump(META, open(OUT / "meta.json", "w"))


if __name__ == "__main__":
    {"tone": tone, "pond": pond}.get(sys.argv[-1], main)()
