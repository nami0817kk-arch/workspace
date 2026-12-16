"""上高地の地形を、川のそばから日本海まで 1 つの絵で描く。光線をたどる仕組みは飯豊山の world.py の部品を使い、
ここでは 今の川・昔の川・湖の水・昔の地形(掘った谷・火山のふた・長野側の尾根。想像図)を足す。座標は km、原点は大正池。"""
import json
from functools import lru_cache

import cv2
import numpy as np
from numba import carray, float32, float64, njit, prange, uint8

from naze.config import CACHE
from world import SUN, Cam, _bi, _edge, _in, _lod, _near, _noise, _ptr, _rgb, adr  # noqa: F401  飯豊山の部品

C = CACHE / "kami"


@lru_cache(maxsize=None)
def data():
    M = json.load(open(C / "meta.json"))

    def fam(n, k):
        f = C / f"{n}_flat.npy"
        a = [np.load(C / f"{n}{i}.npy", mmap_mode="r") for i in range(k)]
        if not f.exists():
            np.save(f, np.concatenate([np.ascontiguousarray(x).ravel() for x in a]))
        off = np.r_[0, np.cumsum([x.size for x in a])][:k]
        return np.asarray(np.load(f, mmap_mode="r")), np.array([[o, x.shape[0], x.size // x.shape[0], *M[f"{n}{i}"]] for i, (o, x) in enumerate(zip(off, a))], float)
    one = lambda n: np.ascontiguousarray(np.load(C / f"{n}.npy"))
    H = [fam("g_n", 5), fam("g_m", 4), fam("g_w", 3)]
    P = [fam("c_t", 6), fam("c_n", 6), fam("c_m", 6), fam("c_w", 6)]
    L = [(one("lab_" + k), one("bd_" + k), np.array(M["lab_" + k], float)) for k in "nmw"]
    F = [one("f_" + k) for k in ("dn", "an", "do", "ao", "lake", "floor", "gorge", "ridge", "pond")]
    return H, P, L, F, np.array(M["fld"], float)


@lru_cache(maxsize=None)
def rv(n):
    return np.load(C / f"rv_{n}.npy")


@njit(fastmath=True, inline="always")
def hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x, y, fp):
    a = _edge(mn[0, 1], mn[0, 2], mn[0, 3], mn[0, 4], mn[0, 5], x, y, 150.0)
    g = 0.0
    if a > 0:
        g = _lod(Hn, mn, x, y, fp) + _bi(Dl, (x - fm[0]) / fm[2], (fm[1] - y) / fm[2])
    if a < 1:
        b = _edge(mm[0, 1], mm[0, 2], mm[0, 3], mm[0, 4], mm[0, 5], x, y, 60.0)
        q = 0.0
        if b > 0: q = _lod(Hm, mm, x, y, fp)
        if b < 1:
            q = q * b + _lod(Hw, mw, x, y, fp) * (1 - b)
        g = g * a + q * (1 - a)
    return g


TINT = np.array([[0, 0, 0], [232, 150, 84], [104, 176, 112], [0, 0, 0], [150, 150, 146]], np.float64)
KEYS = "tint border now old fog ex level time debris mono snow cut front cover fill".split()


@njit(parallel=True, fastmath=True, cache=True)
def _draw(Z, W, H, tf, far, pas, hz, out, dep):
    Hn = carray(_ptr(Z[0, 0]), (Z[0, 1],), float32)
    mn = carray(_ptr(Z[1, 0]), (Z[1, 1], Z[1, 2]), float64)
    Hm = carray(_ptr(Z[2, 0]), (Z[2, 1],), float32)
    mm = carray(_ptr(Z[3, 0]), (Z[3, 1], Z[3, 2]), float64)
    Hw = carray(_ptr(Z[4, 0]), (Z[4, 1],), float32)
    mw = carray(_ptr(Z[5, 0]), (Z[5, 1], Z[5, 2]), float64)
    Pt = carray(_ptr(Z[6, 0]), (Z[6, 1],), uint8)
    qt = carray(_ptr(Z[7, 0]), (Z[7, 1], Z[7, 2]), float64)
    Pn = carray(_ptr(Z[8, 0]), (Z[8, 1],), uint8)
    qn = carray(_ptr(Z[9, 0]), (Z[9, 1], Z[9, 2]), float64)
    Pm = carray(_ptr(Z[10, 0]), (Z[10, 1],), uint8)
    qm = carray(_ptr(Z[11, 0]), (Z[11, 1], Z[11, 2]), float64)
    Pw = carray(_ptr(Z[12, 0]), (Z[12, 1],), uint8)
    qw = carray(_ptr(Z[13, 0]), (Z[13, 1], Z[13, 2]), float64)
    La = carray(_ptr(Z[14, 0]), (Z[14, 1], Z[14, 2]), uint8)
    Lb = carray(_ptr(Z[15, 0]), (Z[15, 1], Z[15, 2]), float32)
    lm = carray(_ptr(Z[16, 0]), (Z[16, 1],), float64)
    Ma = carray(_ptr(Z[17, 0]), (Z[17, 1], Z[17, 2]), uint8)
    Mb = carray(_ptr(Z[18, 0]), (Z[18, 1], Z[18, 2]), float32)
    km_ = carray(_ptr(Z[19, 0]), (Z[19, 1],), float64)
    Wa = carray(_ptr(Z[20, 0]), (Z[20, 1], Z[20, 2]), uint8)
    Wb = carray(_ptr(Z[21, 0]), (Z[21, 1], Z[21, 2]), float32)
    wm_ = carray(_ptr(Z[22, 0]), (Z[22, 1],), float64)
    Dn = carray(_ptr(Z[23, 0]), (Z[23, 1], Z[23, 2]), float32)
    An = carray(_ptr(Z[24, 0]), (Z[24, 1], Z[24, 2]), float32)
    Do = carray(_ptr(Z[25, 0]), (Z[25, 1], Z[25, 2]), float32)
    Ao = carray(_ptr(Z[26, 0]), (Z[26, 1], Z[26, 2]), float32)
    Lk = carray(_ptr(Z[27, 0]), (Z[27, 1], Z[27, 2]), float32)
    Go = carray(_ptr(Z[28, 0]), (Z[28, 1], Z[28, 2]), float32)
    Fl = carray(_ptr(Z[29, 0]), (Z[29, 1], Z[29, 2]), float32)
    Dl = carray(_ptr(Z[30, 0]), (Z[30, 1], Z[30, 2]), float32)
    fm = carray(_ptr(Z[31, 0]), (Z[31, 1],), float64)
    tint = carray(_ptr(Z[32, 0]), (Z[32, 1], Z[32, 2]), float64)
    p = carray(_ptr(Z[33, 0]), (Z[33, 1],), float64)
    f = carray(_ptr(Z[34, 0]), (Z[34, 1],), float64)
    r = carray(_ptr(Z[35, 0]), (Z[35, 1],), float64)
    up = carray(_ptr(Z[36, 0]), (Z[36, 1],), float64)
    sun = carray(_ptr(Z[37, 0]), (Z[37, 1],), float64)
    K = carray(_ptr(Z[38, 0]), (Z[38, 1],), float64)
    cp = carray(_ptr(Z[39, 0]), (Z[39, 1],), float64)
    cn = carray(_ptr(Z[40, 0]), (Z[40, 1],), float64)
    pix = 2 * tf / W; ex = K[5]; top = 3.25 * ex; lev = K[6] * ex
    st = 8 if pas == 0 else 1                                   # 1 回目は 8 画素おきに、ぶつかる手前までの距離だけを見つもる
    nr, nc = (H // 8 + 2, W // 8 + 2) if pas == 0 else (H, W)
    for yi in prange(nr):
        d = np.zeros(3)
        for xi in range(nc):
            a, b = ((xi * st + .5) / W * 2 - 1) * tf, (1 - (yi * st + .5) / H * 2) * tf * H / W
            for k in range(3): d[k] = f[k] + r[k] * a + up[k] * b
            d /= np.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
            q = .003; hit = False; face = False; cone = pix * (7.0 if pas == 0 else .5)
            if p[2] > top:
                q = (top - p[2]) / d[2] if d[2] < -1e-6 else 1e6
            if K[11] > .5:                                   # 切った面から向こうだけを描く
                dn = d[0] * cn[0] + d[1] * cn[1]; s0 = (p[0] - cp[0]) * cn[0] + (p[1] - cp[1]) * cn[1]
                if s0 < 0:
                    t0 = -s0 / dn if dn > 1e-6 else 1e6
                    if t0 < 1e5 and p[2] + d[2] * t0 < hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, p[0] + d[0] * t0, p[1] + d[1] * t0, t0 * pix) * ex:
                        face = True
                    q = max(q, t0)
            if pas == 1 and not face:
                g0 = min(hz[yi // 8, xi // 8], hz[yi // 8 + 1, xi // 8], hz[yi // 8, xi // 8 + 1], hz[yi // 8 + 1, xi // 8 + 1])
                q = max(q, g0)
            if not face:
                while q < far:
                    z = p[2] + d[2] * q
                    if z > top and d[2] > 0: q = 1e6; break
                    u, v = p[0] + d[0] * q, p[1] + d[1] * q
                    g = z - hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, u, v, q * pix * 1.2) * ex
                    if lev > 0 and _in(Lk, fm, u, v, 2.0) > 0 and _near(Lk, fm, u, v) > .5: g = min(g, max(z - lev, 0.0))
                    if g < q * cone: hit = True; break
                    q += max(g * .5, q * pix * .7)
            if pas == 0:
                hz[yi, xi] = q * .985 if hit else (min(q, far) * .985)
                continue
            sk = max(d[2], 0.0) ** .6
            hr, hg, hb = 196., 214., 226.
            sr, sg, sb = hr - 118 * sk, hg - 88 * sk, hb - 36 * sk
            if hit or face:
                x, y, z = p[0] + d[0] * q, p[1] + d[1] * q, p[2] + d[2] * q
                fp = q * pix / max(min(-d[2] * 2.2 + .12, 1.0), .12) ** .5
                dep[yi, xi] = q
                if face:                                      # 切り口
                    h0 = hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x, y, fp) * ex; de = (h0 - z) / ex
                    s1 = (x - cp[0]) * -cn[1] + (y - cp[1]) * cn[0]
                    wv = _noise(s1 * 6, 3.3) * .12 + _noise(s1 * 23, z * 9) * .03
                    bn = _noise(0.5, (de * .55 + z / ex * .45 + wv) * 34) * .5 + _noise(s1 * 160, z / ex * 160) * .25 + _noise(s1 * 40, z / ex * 90) * .25
                    sr, sg, sb = 92 + 62 * bn, 78 + 50 * bn, 66 + 40 * bn
                    if de < .006 + fp * 1.5: sr, sg, sb = 96., 116., 58.
                    elif de < .016 + fp * 3: sr, sg, sb = 74., 54., 38.
                    if K[14] > 0:                           # 上高地の地下をうめた泥と砂。いちばん下が昔の川原
                        dq = -_bi(Fl, (x - fm[0]) / fm[2], (fm[1] - y) / fm[2])
                        dp = min(h0 / ex, 1.5) - z / ex
                        if dq > .012 and dp > .004 and de < dq:
                            ly = _noise(.3, (z / ex) * 70 + wv * 2); gr = .86 + .28 * _noise(s1 * 240, z / ex * 240)
                            if dp < .115: t1, t2, t3 = 196 - 26 * ly, 170 - 24 * ly, 122 - 22 * ly
                            else: t1, t2, t3 = 128 - 34 * ly, 130 - 28 * ly, 124 - 16 * ly
                            if dq - de < .012:
                                c0 = _noise(s1 * 130, z / ex * 130); t1, t2, t3 = 120 + 90 * c0, 116 + 86 * c0, 110 + 80 * c0
                            e1 = K[14] * min((dq - de) / .002, 1.0)
                            sr += (t1 * gr - sr) * e1; sg += (t2 * gr - sg) * e1; sb += (t3 * gr - sb) * e1
                    k = min(de / .9, 1.0) * .45
                    sr *= 1 - k; sg *= 1 - k; sb *= 1 - k
                else:
                    e = max(fp * 1.5, .004)
                    nx = -(hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x + e, y, fp) - hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x - e, y, fp)) / (2 * e) * ex
                    ny = -(hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x, y + e, fp) - hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x, y - e, fp)) / (2 * e) * ex
                    w = _edge(qt[0, 1], qt[0, 2] / 3, qt[0, 3], qt[0, 4], qt[0, 5], x, y, 500.0); cr = cg = cb = 0.0
                    if w > 0:
                        cr, cg, cb = _rgb(Pt, qt, x, y, fp)
                    if w < 1:
                        w2 = _edge(qn[0, 1], qn[0, 2] / 3, qn[0, 3], qn[0, 4], qn[0, 5], x, y, 1000.0); a1 = a2 = a3 = 0.0
                        if w2 > 0: a1, a2, a3 = _rgb(Pn, qn, x, y, fp)
                        if w2 < 1:
                            w3 = _edge(qm[0, 1], qm[0, 2] / 3, qm[0, 3], qm[0, 4], qm[0, 5], x, y, 600.0); b1 = b2 = b3 = 0.0
                            if w3 > 0: b1, b2, b3 = _rgb(Pm, qm, x, y, fp)
                            if w3 < 1:
                                c1, c2, c3 = _rgb(Pw, qw, x, y, fp)
                                b1 = b1 * w3 + c1 * (1 - w3); b2 = b2 * w3 + c2 * (1 - w3); b3 = b3 * w3 + c3 * (1 - w3)
                            a1 = a1 * w2 + b1 * (1 - w2); a2 = a2 * w2 + b2 * (1 - w2); a3 = a3 * w2 + b3 * (1 - w2)
                        cr = cr * w + a1 * (1 - w); cg = cg * w + a2 * (1 - w); cb = cb * w + a3 * (1 - w)
                    if fp < .0012:                             # 写真より近い所だけの、見た目のざらつき(草と石)
                        k = min((.0012 - fp) / .0009, 1.0); n1 = 0.0
                        for o in range(4):
                            fr = 900. * 2.3 ** o
                            fa = min(max(1.3 - fp * fr * 1.6, 0.0), 1.0)
                            if fa <= 0: break
                            n0 = _noise(x * fr + 31 * o, y * fr); n1 += (n0 - .5) * fa * .34
                            nx += (n0 - _noise(x * fr + 31 * o + .4, y * fr)) * fa * .5 * k; ny += (n0 - _noise(x * fr + 31 * o, y * fr + .4)) * fa * .5 * k
                        cr *= 1 + n1 * k; cg *= 1 + n1 * k; cb *= 1 + n1 * k
                    nn = 1 / np.sqrt(nx * nx + ny * ny + 1)
                    li = .58 + .62 * max((nx * sun[0] + ny * sun[1] + sun[2]) * nn, 0.0)
                    if K[10] > 0:
                        sn = min(max(K[10] * 1.3 - .62 * np.sqrt(nx * nx + ny * ny) / ex + (_noise(x * 60, y * 60) - .5) * .5, 0.0), 1.0)
                        cr += (232 - cr) * sn; cg += (238 - cg) * sn; cb += (246 - cb) * sn
                    a = _in(La, lm, x, y, 8.0); b = _in(Ma, km_, x, y, 20.0)
                    if a > 0: l0 = int(_near(La, lm, x, y)); bd = _bi(Lb, (x - lm[0]) / lm[2], (lm[1] - y) / lm[2])
                    elif b > 0: l0 = int(_near(Ma, km_, x, y)); bd = _bi(Mb, (x - km_[0]) / km_[2], (km_[1] - y) / km_[2])
                    else: l0 = int(_near(Wa, wm_, x, y)); bd = _bi(Wb, (x - wm_[0]) / wm_[2], (wm_[1] - y) / wm_[2])
                    sea = l0 == 0
                    if sea: cr, cg, cb = 34., 72., 108.; li = 1.0
                    if K[0] > 0 and not sea:
                        lu = (cr * .35 + cg * .5 + cb * .15) / 95.; k = K[0] * .5
                        cr += (tint[l0, 0] * (.35 + .65 * lu) - cr) * k; cg += (tint[l0, 1] * (.35 + .65 * lu) - cg) * k; cb += (tint[l0, 2] * (.35 + .65 * lu) - cb) * k
                    nr_ = _in(Dn, fm, x, y, 4.0)
                    u, v = (x - fm[0]) / fm[2], (fm[1] - y) / fm[2]
                    if nr_ > 0 and (K[8] > 0 or K[13] > 0):    # 火山のふた: くずれた土と岩
                        k = min(max(-_bi(Go, u, v) * 9, 0.0), 1.0)
                        gr = .75 + .5 * _noise(x * 28, y * 28) * .6 + .3 * _noise(x * 110, y * 110)
                        e1 = k * K[8]; cr += (138 * gr - cr) * e1; cg += (112 * gr - cg) * e1; cb += (92 * gr - cb) * e1
                        e1 = k * K[13]; cr += (214 * gr - cr) * e1; cg += (92 * gr - cg) * e1; cb += (58 * gr - cb) * e1
                    wet = lev > 0 and nr_ > 0 and _near(Lk, fm, x, y) > .5 and z < lev + (.003 + fp * 2.5) * ex and hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x, y, fp) * ex < lev
                    if wet:                                    # 湖の水
                        n1 = _noise(x * 90 + K[7] * .9, y * 90) + _noise(x * 210, y * 210 - K[7] * 1.6)
                        k = max(1 - max(-d[2], 0.0), 0.0) ** 3
                        dp = min(max((lev - hgt(Hn, mn, Hm, mm, Hw, mw, Dl, fm, x, y, fp) * ex) / ex / .12, 0.0), 1.0)
                        cr = 58 - 34 * dp + 130 * k; cg = 132 - 52 * dp + 92 * k; cb = 158 - 24 * dp + 74 * k
                        li = .92 + .10 * (n1 - 1) * min(.02 / max(fp, 1e-4), 1.0)
                    sr, sg, sb = cr * li, cg * li, cb * li
                    if K[9] > 0:
                        k = 1 - .5 * K[9]; sr *= k; sg *= k; sb *= k
                    if K[1] > 0 and not sea:                   # 県境の線
                        k = min(max(1.7 - bd / max(fp * 1.2, .0012), 0.0), 1.0) * K[1]
                        sr += (255 - sr) * k; sg += (250 - sg) * k; sb += (235 - sb) * k
                    if nr_ > 0:
                        if K[2] > 0 and not wet:                # 今の川
                            dd = _bi(Dn, u, v); hw = max(.022, fp * 2.6)
                            k = min(max((hw - dd) / max(fp, .004) + .5, 0.0), 1.0) * K[2]
                            st_ = .5 + .5 * np.sin(_bi(An, u, v) * 6.283 / max(hw * 9, .12) - K[7] * 5)
                            gl = min(max(1 - dd / (hw * 4), 0.0), 1.0) ** 2 * .35 * K[2]
                            sr += (30 - sr) * gl; sg += (110 - sg) * gl; sb += (190 - sb) * gl
                            sr += (96 + 90 * st_ ** 3 - sr) * k; sg += (196 + 44 * st_ ** 3 - sg) * k; sb += (255 - sb) * k
                        if K[3] > 0:                           # 昔の川(想像の道。だいだい色)
                            s1 = _bi(Ao, u, v)
                            if s1 < K[12]:
                                dd = _bi(Do, u, v); hw = max(.026, fp * 3.2)
                                st_ = .5 + .5 * np.sin(s1 * 6.283 / max(hw * 9, .12) - K[7] * 5)
                                k = min(max((hw - dd) / max(fp, .004) + .5, 0.0), 1.0) * K[3] * .92
                                gl = min(max(1 - dd / (hw * 6), 0.0), 1.0) ** 2 * .5 * K[3]
                                sr += (255 - sr) * gl; sg += (150 - sg) * gl; sb += (40 - sb) * gl
                                sr += (255 - sr) * k; sg += (176 + 70 * st_ ** 3 - sg) * k; sb += (46 + 150 * st_ ** 3 - sb) * k
                fg = 1 - np.exp(-(q / K[4]) ** 1.2)
                sr += (hr - sr) * fg; sg += (hg - sg) * fg; sb += (hb - sb) * fg
            out[yi, xi, 0], out[yi, xi, 1], out[yi, xi, 2] = sr, sg, sb


@njit(cache=True)
def _hg(a, b, c, d, e, f, g, h, x, y, fp):
    return hgt(a, b, c, d, e, f, g, h, x, y, fp)


_D = {}


def delta(floor=0., gorge=0., ridge=0.):
    """昔の地形: floor 上高地の深い谷、gorge 岐阜へ抜ける谷、ridge 長野側の尾根。0〜1。"""
    k = tuple(round(float(v), 3) for v in (floor, gorge, ridge))
    if k not in _D:
        if len(_D) > 3:
            _D.clear()
        F = data()[3]
        _D[k] = np.ascontiguousarray(F[5] * np.float32(k[0]) + F[6] * np.float32(k[1]) + F[7] * np.float32(k[2]))
    return _D[k]


def ground(x, y, fp=.004, past=(0., 0., 0.)):
    H, _, _, _, fm = data()
    return _hg(*H[0], *H[1], *H[2], delta(*past), fm, float(x), float(y), float(fp))


def render(cam, q=.75, cut=None, far=400., past=(0., 0., 0.), mud=None, **k):
    """q は描く細かさ(1 で画面と同じ)。mud は 1915 年の泥の広がり(火山のふたの代わりに塗る)。"""
    K = np.array([k.get(n, dict(fog=70., front=99.).get(n, 0.)) for n in KEYS], float)
    K[5] = cam.ex
    cp, cn = np.zeros(2), np.array([1., 0.])
    if cut is not None:
        K[11], cp, cn = 1., np.array(cut[0], float), np.array(cut[1], float)
    H, P, L, F, fm = data()
    w, h = int(cam.W * q), int(cam.H * q)
    A = [*H[0], *H[1], *H[2], *P[0], *P[1], *P[2], *P[3], *L[0], *L[1], *L[2], *F[:4], F[8 if k.get("pond") else 4], F[6] if mud is None else mud, F[5], delta(*past), fm, TINT, cam.p, cam.f, cam.r, cam.u, SUN, K, cp, cn]
    Z = np.array([adr(a) for a in A], np.int64)
    hz, o, dep = np.zeros((h // 8 + 2, w // 8 + 2), np.float32), np.zeros((h, w, 3), np.float32), np.full((h, w), 1e6, np.float32)
    for i in (0, 1):
        _draw(Z, w, h, cam.tf, far, i, hz, o, dep)
    cam.dep = dep
    o = np.clip(o, 0, 255).astype(np.uint8)
    if q != 1:
        o = cv2.resize(o, (cam.W, cam.H), interpolation=cv2.INTER_CUBIC)
    b = cv2.GaussianBlur(o, (0, 0), 1.6)
    return cv2.addWeighted(o, 1.45, b, -.45, 0)


@lru_cache(maxsize=None)
def _path():
    from scipy.ndimage import gaussian_filter1d
    a = np.load(C / "old_path.npy")
    return a[:, 3], {k: gaussian_filter1d(a[:, :2], k * 50, axis=0, mode="nearest") for k in (.1, .5)}


def on_old(s, k=.1):
    """昔の川の道の上の点。s は河童橋からの km(大正池 約2.7、中ノ湯 約6、安房峠 約8、平湯 約10.5)。"""
    g, p = _path()
    return np.array([np.interp(s, g, p[k][:, 0]), np.interp(s, g, p[k][:, 1])])


def low():
    """長野側の尾根の、低くなった所。"""
    return json.load(open(C / "meta.json"))["low"][:2]
