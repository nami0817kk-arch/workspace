"""飯豊山の回の地形をまとめて作る(1 回だけ。cache/iide に置く): 標高 3 段・空中写真 4 段・県の塗り分け・細い福島県からの距離。
python episodes/iide/build.py   (出典：国土地理院 標高タイル・全国最新写真(シームレス)・ベクトルタイル)"""
import json
import math
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

D = Path(__file__).parent
sys.path.insert(0, str(D.parents[1]))
from naze import dem  # noqa: E402
from naze.config import CACHE  # noqa: E402

OUT = CACHE / "iide"
LON0, LAT0 = 139.707, 37.8548                                   # 原点(飯豊山)
KM = 40075.016686 * math.cos(math.radians(LAT0))                # 地図の端から端まで(km、この緯度での長さ)
BOX = dict(n=(139.55, 37.73, 139.87, 37.95), m=(138.95, 37.15, 140.75, 38.35), w=(138.35, 36.55, 141.35, 39.0))
TR = np.array(json.load(open(D / "data" / "trail.json")))
Bd = json.load(open(D / "data" / "border.json"))
_e = [(i, p) for i, l in enumerate(Bd["wide"]) for p in (l[0], l[-1])]
for _i, _p in _e:                                              # 線の切れ目(県境が未定の所・タイルの継ぎ目)をつなぐ
    _q = min((b for j, b in _e if j != _i), key=lambda b: (_p[0] - b[0]) ** 2 + (_p[1] - b[1]) ** 2)
    if 0 < math.dist(_p, _q) < .03:
        Bd["wide"].append([_p, _q])


def uv(lon, lat, z):
    """全国の画素の座標(z のタイル)。"""
    n = 2 ** z * 256
    la = np.radians(lat)
    return (np.asarray(lon) + 180) / 360 * n, (1 - np.log(np.tan(la) + 1 / np.cos(la)) / math.pi) / 2 * n


def km(lon, lat):
    """原点からの km(x 東・y 北)。"""
    u, v = uv(lon, np.asarray(lat), 0)
    u0, v0 = uv(LON0, LAT0, 0)
    return (u - u0) / 256 * KM, (v0 - v) / 256 * KM


def photo(box, z, keep=None):
    u0, v0 = uv(box[0], box[3], z)
    u1, v1 = uv(box[2], box[1], z)
    x0, y0, x1, y1 = int(u0 // 256), int(v0 // 256), int(u1 // 256), int(v1 // 256)
    T = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if keep is None or keep(x, y)]
    print("photo", z, len(T), flush=True)

    def get(a):
        p = CACHE / "photo" / f"{z}_{a[0]}_{a[1]}.jpg"
        if not p.exists():
            try:
                p.write_bytes(urllib.request.urlopen(f"https://cyberjapandata.gsi.go.jp/xyz/seamlessphoto/{z}/{a[0]}/{a[1]}.jpg", timeout=40).read())
            except Exception:
                return a, None
        try:
            return a, np.asarray(Image.open(p).convert("RGB"))
        except Exception:
            return a, None
    o = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256, 3), np.uint8)
    with ThreadPoolExecutor(6) as ex:
        for (x, y), a in ex.map(get, T):
            if a is not None:
                o[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = a
    return o, x0 * 256, y0 * 256


META = {}


def save(name, a, z, u, v):
    """u, v は左上の画素(z の全国座標)。km の原点と 1 画素の km にして残す。"""
    u0, v0 = uv(LON0, LAT0, z)
    r = KM / (2 ** z * 256)
    np.save(OUT / f"{name}.npy", a)
    META[name] = [(u - u0) * r, (v0 - v) * r, r]
    print(name, a.shape, round(r * 1000, 2), "m", flush=True)


def lines(d, ls, u, v, z, w=1):
    for l in ls:
        a = np.array(l)
        x, y = uv(a[:, 0], a[:, 1], z)
        d.line([(float(p), float(q)) for p, q in zip(x - u, y - v)], fill=0, width=w)


def seed(lab, lon, lat, u, v, z):
    x, y = uv(lon, lat, z)
    return lab[int(y - v), int(x - u)]


def main(only=None):
    OUT.mkdir(exist_ok=True)
    hs = {}
    for k, z in (("n", 14), ("m", 11), ("w", 9)):
        d = dem.load(*BOX[k], z)
        h = np.where(np.isfinite(d.h), d.h, 0.0).astype(np.float32)
        u, v = int(d.x0 * 256), int(d.y0 * 256)
        hs[k] = (h, np.isfinite(d.h), u, v, z)
        save("h_" + k, h, z, u, v)
    # 写真
    for k, z in (("n", 15), ("m", 12), ("w", 9)):
        a, u, v = photo(BOX[k], z)
        save("p_" + k, a, z, u, v)
    tx, ty = uv(TR[:, 0], TR[:, 1], 18)
    box = (139.677, 37.8165, 139.7455, 37.8585)
    near = lambda r: (lambda x, y: np.hypot(tx - (x + .5) * 256, ty - (y + .5) * 256).min() < r)
    a, u, v = photo(box, 18, near(900))
    b, u2, v2 = photo(box, 16)
    b = cv2.resize(b, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC)
    b = b[v - v2 * 4:v - v2 * 4 + a.shape[0], u - u2 * 4:u - u2 * 4 + a.shape[1]]
    a = a[:b.shape[0], :b.shape[1]]
    m = nd.binary_erosion(cv2.resize((a.max(2) > 0).astype(np.uint8), None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA) > 0, iterations=3).astype(np.float32)
    m = cv2.resize(cv2.GaussianBlur(m, (0, 0), 12), (a.shape[1], a.shape[0]))[..., None]
    m = np.clip(m * 2 - 1, 0, 1)
    for i in range(0, a.shape[0], 512):
        a[i:i + 512] = (a[i:i + 512] * m[i:i + 512] + b[i:i + 512] * (1 - m[i:i + 512])).astype(np.uint8)
    save("p_t", a, 18, u, v)
    # 県(1 福島 2 新潟 3 山形 4 ほか 5 阿賀町)
    P = dict(F=(140.47, 37.75), N=(139.02, 37.75), Y=(140.33, 38.25), A=(139.45, 37.68))
    for k, zz, ls in (("w", 11, [Bd["wide"]]), ("m", 13, [Bd["wide"]]), ("n", 14, [Bd["near"], Bd["pref"]])):
        h, ok, u, v, z = hs[k]
        s = 2 ** (zz - z)
        u, v = u * s, v * s
        shp = (h.shape[0] * s, h.shape[1] * s)
        im = Image.new("L", shp[::-1], 1)
        for l in ls:
            lines(ImageDraw.Draw(im), l, u, v, zz, 2)
        sea = cv2.resize((~ok).astype(np.uint8), shp[::-1], interpolation=cv2.INTER_NEAREST) > 0
        lab, _ = nd.label((np.asarray(im) > 0) & ~(nd.binary_dilation(sea, iterations=12) if k == 'w' else sea))
        o = np.full(shp, 4, np.uint8)
        o[sea] = 0
        pts = dict(F=[P["F"]], N=[P["N"]], Y=[P["Y"]]) if k != "n" else dict(F=[(139.75, 37.76), (139.80, 37.80)], N=[(139.60, 37.80), (139.60, 37.90)], Y=[(139.75, 37.92), (139.83, 37.88)])
        for i, n in enumerate("FNY", 1):
            for lo, la in pts[n]:
                q = seed(lab, lo, la, u, v, zz)
                print(k, n, q, (lab == q).mean().round(3))
                o[lab == q] = i
        if k == "n":                                               # 阿賀町は中くらいの段で作った物を写す
            m5, (mx, my, mr) = np.load(OUT / "lab_m.npy"), META["lab_m"]
            nr = KM / (2 ** zz * 256)
            u0, v0 = uv(LON0, LAT0, zz)
            jj = ((np.arange(shp[1]) + u - u0) * nr - mx) / mr
            ii = (my - (v0 - v - np.arange(shp[0])) * nr) / mr
            o[(m5[np.ix_(ii.astype(int), jj.astype(int))] == 5) & (o == 2)] = 5
        else:
            im = Image.new("L", shp[::-1], 1)
            d = ImageDraw.Draw(im)
            lines(d, Bd["pref"], u, v, zz, 2)
            lines(d, Bd["town"], u, v, zz, 2)
            l2, _ = nd.label((np.asarray(im) > 0) & ~sea)
            q = seed(l2, *P["A"], u, v, zz)
            print(k, "A", q, (l2 == q).mean().round(4))
            g = nd.binary_dilation(l2 == q, iterations=3) & (o != 1) & (o != 3)
            o[g] = 5
        g, _ = nd.label(nd.binary_opening(o == 1, iterations=dict(w=2, m=6, n=6)[k]))   # 細い帯と山頂のまわりは別に描くので、塗りからは外す
        o[(o == 1) & (g != seed(g, *pts["F"][0], u, v, zz))] = 4
        line = (o == 4) & nd.binary_dilation((np.asarray(Image.fromarray(o)) != 4) & (o > 0), iterations=dict(w=3, m=12)[k]) if k != "n" else (o == 4)
        if k == "w":
            line |= (o == 4) & nd.binary_dilation(sea, iterations=16)
        idx = nd.distance_transform_edt(line, return_distances=False, return_indices=True)
        o = np.where(line, o[tuple(idx)], o).astype(np.uint8)
        save("lab_" + k, o, zz, u, v)

        def edge(a):
            e = np.zeros(a.shape, bool)
            e[:, 1:] |= a[:, 1:] != a[:, :-1]
            e[1:] |= a[1:] != a[:-1]
            e &= ~nd.binary_dilation(sea, iterations=2)
            return (nd.distance_transform_edt(~e) * KM / (2 ** zz * 256)).astype(np.float32)
        save("bd_" + k, edge(np.where(o == 5, 2, o)), zz, u, v)
        save("old_" + k, edge(np.where(o == 5, 1, o)), zz, u, v)
    # 細い福島県: 道からの距離。広い所(山頂のまわり)は、県境の形からの距離
    zz = 16
    u, v = uv(box[0], box[3], zz)
    u1, v1 = uv(box[2], box[1], zz)
    u, v, w, h = int(u), int(v), int(u1 - u), int(v1 - v)
    im = Image.new("L", (w, h), 1)
    lines(ImageDraw.Draw(im), Bd["near"], u, v, zz, 1)
    lab, n = nd.label(np.asarray(im) > 0)
    tu, tv = uv(TR[:, 0], TR[:, 1], zz)
    ids = np.bincount(lab[np.clip(tv - v, 0, h - 1).astype(int), np.clip(tu - u, 0, w - 1).astype(int)])
    print("strip ids", ids)
    ids[0] = 0
    st = lab == ids.argmax()
    r = KM / (2 ** zz * 256)
    print("strip area ha", st.sum() * (r * 10) ** 2)
    wide = nd.binary_opening(st, structure=nd.iterate_structure(nd.generate_binary_structure(2, 1), 1), iterations=int(.045 / r))
    big, nn = nd.label(wide)
    if nn > 1:
        wide = big == 1 + np.argmax(nd.sum(wide, big, range(1, nn + 1)))
    print("wide ha", wide.sum() * (r * 10) ** 2)
    im = Image.new("L", (w, h), 1)
    ImageDraw.Draw(im).line([(float(a), float(b)) for a, b in zip(tu - u, tv - v)], fill=0, width=1)
    save("st_t", (nd.distance_transform_edt(np.asarray(im) > 0) * r).astype(np.float32), zz, u, v)
    save("st_b", (nd.distance_transform_edt(~wide) * r).astype(np.float32), zz, u, v)
    json.dump(META, open(OUT / "meta.json", "w"))
    tone()


def at(name, hgt, shape, meta):
    """別の段の高さを、meta の格子に合わせて取り出す。"""
    x0, y0, r = meta
    a0, b0, q = META[name]
    X = ((x0 + np.arange(shape[1]) * r - a0) / q).astype(np.float32)
    Y = ((b0 - (y0 - np.arange(shape[0]) * r)) / q).astype(np.float32)
    return cv2.remap(hgt, np.broadcast_to(X, shape), np.broadcast_to(Y[:, None], shape), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def tone():
    """撮った年と季節で色が違う写真のつなぎ目を、高さで決めた緑にそろえ、縮めた写真も作る。"""
    META.update(json.load(open(OUT / "meta.json")))
    gains = {}
    for k, sig, amt in (("n", 60, .86), ("m", 12, .7), ("w", 3, .5)):
        a = np.load(OUT / f"p_{k}.npy").astype(np.float32)
        s = cv2.resize(a, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
        hk = np.load(OUT / f"h_{k}.npy")
        x0, y0, r = META["p_" + k]
        h = at("h_" + k, hk, s.shape[:2], (x0, y0, r * 4))
        u = np.clip((h - 1150) / 750, 0, 1)[..., None]
        w = np.clip((350 - h) / 300, 0, 1)[..., None] * .5
        tgt = np.array([62, 88, 46], np.float32) * (1 - u) + np.array([128, 140, 78], np.float32) * u
        tgt = tgt * (1 - w) + np.array([112, 122, 84], np.float32) * w
        b = cv2.GaussianBlur(np.minimum(s, 150), (0, 0), sig / 4)
        g = np.clip(tgt / np.maximum(b, 12), .4, 2.6)
        if k == "n":                                              # 日かげの面ごと明るくなりすぎないように
            lum = cv2.GaussianBlur(np.minimum(s, 150), (0, 0), 90)
            g = g * .65 + np.clip(tgt / np.maximum(lum, 12), .4, 2.6) * .35
        g = 1 + (g - 1) * amt
        sea = h < .5
        if k == "w" or k == "m":
            g[sea] = 1
        gains[k] = (g, (x0, y0, r * 4))
        G = cv2.resize(g, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_LINEAR)
        mips("c_" + k, np.clip(a * G, 0, 250).astype(np.uint8), x0, y0, r)
    a = np.load(OUT / "p_t.npy")
    x0, y0, r = META["p_t"]
    g, (gx, gy, gr) = gains["n"]
    for i in range(0, a.shape[0], 1024):
        t = a[i:i + 1024].astype(np.float32)
        X = ((x0 + np.arange(a.shape[1]) * r - gx) / gr).astype(np.float32)
        Y = ((gy - (y0 - (i + np.arange(t.shape[0])) * r)) / gr).astype(np.float32)
        G = cv2.remap(g, np.broadcast_to(X, t.shape[:2]), np.broadcast_to(Y[:, None], t.shape[:2]), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        a[i:i + 1024] = np.clip(t * G, 0, 250)
    mips("c_t", a, x0, y0, r)
    for k, n in (("n", 5), ("m", 4), ("w", 3)):
        mips("g_" + k, np.load(OUT / f"h_{k}.npy") / 1000, *META["h_" + k], n)
    json.dump(META, open(OUT / "meta.json", "w"))


def mips(name, a, x0, y0, r, n=6):
    for i in range(n):
        np.save(OUT / f"{name}{i}.npy", a)
        META[f"{name}{i}"] = [x0, y0, r]
        a = cv2.resize(a[:a.shape[0] // 2 * 2, :a.shape[1] // 2 * 2], None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
        x0, y0, r = x0 + r / 2, y0 - r / 2, r * 2
    print(name, "mips", flush=True)


if __name__ == "__main__":
    tone() if "tone" in sys.argv else main()
