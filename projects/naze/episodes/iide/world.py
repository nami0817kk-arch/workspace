"""飯豊山の地形を、足もとから福島県全体まで 1 つの絵で描く(画素ごとに光線をたどる)。座標は km(x 東・y 北・z 上)、原点は飯豊山。
材料は build.py が cache/iide に作る(国土地理院の標高・空中写真・県境)。"""
import json
import math
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from numba import carray, float32, float64, njit, prange, types, uint8
from numba.core import cgutils
from numba.extending import intrinsic
from scipy.ndimage import gaussian_filter1d

from naze.config import CACHE

D, C = Path(__file__).parent, CACHE / "iide"


@lru_cache(maxsize=None)
def data():
    M = json.load(open(C / "meta.json"))

    def fam(n, k):
        """縮めた段を 1 本の配列につなぐ。段ごとにタプルで渡すと、並列の中で参照の数えなおしが詰まって 20 倍おそい。"""
        f = C / f"{n}_flat.npy"
        a = [np.load(C / f"{n}{i}.npy", mmap_mode="r") for i in range(k)]
        if not f.exists():
            np.save(f, np.concatenate([np.ascontiguousarray(x).ravel() for x in a]))
        off = np.r_[0, np.cumsum([x.size for x in a])][:k]
        return np.asarray(np.load(f, mmap_mode="r")), np.array([[o, x.shape[0], x.size // x.shape[0], *M[f"{n}{i}"]] for i, (o, x) in enumerate(zip(off, a))], float)
    one = lambda n: np.asarray(np.load(C / f"{n}.npy", mmap_mode="r"))
    H = [fam("g_n", 5), fam("g_m", 4), fam("g_w", 3)]
    P = [fam("c_t", 6), fam("c_n", 6), fam("c_m", 6), fam("c_w", 6)]
    L = [(one("lab_" + k), one("bd_" + k), one("old_" + k), np.array(M["lab_" + k])) for k in "nmw"]
    S = (one("st_t"), one("st_b"), np.array(M["st_t"]))
    return H, P, L, S


# ---- 取り出し ----
@intrinsic
def _ptr(typingctx, src):
    """住所(整数)をそのまま配列の先頭にする。参照の数えなおしをしない配列になり、並列でも詰まらない(もとの配列は data() が持ち続ける)。"""
    def gen(context, builder, sig, args):
        return builder.inttoptr(args[0], cgutils.voidptr_t)
    return types.voidptr(src), gen


def adr(a):
    return a.ctypes.data, a.shape[0], (a.shape[1] if a.ndim > 1 else 1)


@njit(fastmath=True, inline="always")
def _bi(a, u, v):
    u = min(max(u, 0.0), a.shape[1] - 1.001); v = min(max(v, 0.0), a.shape[0] - 1.001)
    i, j = int(v), int(u); fv, fu = v - i, u - j
    return (a[i, j] * (1 - fu) + a[i, j + 1] * fu) * (1 - fv) + (a[i + 1, j] * (1 - fu) + a[i + 1, j + 1] * fu) * fv


@njit(fastmath=True, inline="always")
def _edge(h, w, x0, y0, r, x, y, e):
    """格子の中なら 1、外なら 0。ふちは e 画素かけて薄める。"""
    u, v = (x - x0) / r, (y0 - y) / r
    return min(max(min(u, v, w - 1 - u, h - 1 - v) / e, 0.0), 1.0)


@njit(fastmath=True, inline="always")
def _in(a, m, x, y, e):
    return _edge(a.shape[0], a.shape[1], m[0], m[1], m[2], x, y, e)


@njit(fastmath=True, inline="always")
def _fb(A, M, l, x, y):
    o, h, w = int(M[l, 0]), int(M[l, 1]), int(M[l, 2])
    u = min(max((x - M[l, 3]) / M[l, 5], 0.0), w - 1.001); v = min(max((M[l, 4] - y) / M[l, 5], 0.0), h - 1.001)
    i, j = int(v), int(u); fv, fu = v - i, u - j; k = o + i * w + j
    return (A[k] * (1 - fu) + A[k + 1] * fu) * (1 - fv) + (A[k + w] * (1 - fu) + A[k + w + 1] * fu) * fv


@njit(fastmath=True, inline="always")
def _lod(A, M, x, y, fp):
    lv = min(max(np.log2(max(fp / M[0, 5], 1.0)), 0.0), M.shape[0] - 1.001); l = int(lv); f = lv - l
    g = _fb(A, M, l, x, y)
    if f > .02:
        g += (_fb(A, M, l + 1, x, y) - g) * f
    return g


@njit(fastmath=True, inline="always")
def hgt(Hn, mn, Hm, mm, Hw, mw, x, y, fp):
    a = _edge(mn[0, 1], mn[0, 2], mn[0, 3], mn[0, 4], mn[0, 5], x, y, 150.0)
    g = 0.0
    if a > 0: g = _lod(Hn, mn, x, y, fp)
    if a < 1:
        b = _edge(mm[0, 1], mm[0, 2], mm[0, 3], mm[0, 4], mm[0, 5], x, y, 60.0)
        q = 0.0
        if b > 0: q = _lod(Hm, mm, x, y, fp)
        if b < 1:
            q = q * b + _lod(Hw, mw, x, y, fp) * (1 - b)
        g = g * a + q * (1 - a)
    return g


@njit(fastmath=True, inline="always")
def _rgb(A, M, x, y, fp):
    lv = min(max(np.log2(max(fp / M[0, 5], 1.0)), 0.0), M.shape[0] - 1.001); l = int(lv + .5)
    o, h, w = int(M[l, 0]), int(M[l, 1]), int(M[l, 2]) // 3
    u = min(max((x - M[l, 3]) / M[l, 5], 0.0), w - 1.001); v = min(max((M[l, 4] - y) / M[l, 5], 0.0), h - 1.001)
    i, j = int(v), int(u); fv, fu = v - i, u - j; k = o + (i * w + j) * 3; n = w * 3
    w0, w1, w2, w3 = (1 - fu) * (1 - fv), fu * (1 - fv), (1 - fu) * fv, fu * fv
    return (A[k] * w0 + A[k + 3] * w1 + A[k + n] * w2 + A[k + n + 3] * w3,
            A[k + 1] * w0 + A[k + 4] * w1 + A[k + n + 1] * w2 + A[k + n + 4] * w3,
            A[k + 2] * w0 + A[k + 5] * w1 + A[k + n + 2] * w2 + A[k + n + 5] * w3)


@njit(fastmath=True, inline="always")
def _hash(i, j):
    n = (i * 374761393 + j * 668265263) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0


@njit(fastmath=True, inline="always")
def _noise(x, y):
    i, j = int(np.floor(x)), int(np.floor(y)); u, v = x - i, y - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (_hash(i, j) * (1 - u) + _hash(i + 1, j) * u) * (1 - v) + (_hash(i, j + 1) * (1 - u) + _hash(i + 1, j + 1) * u) * v


@njit(fastmath=True, inline="always")
def _near(a, m, x, y):
    i = int(min(max((m[1] - y) / m[2] + .5, 0), a.shape[0] - 1)); j = int(min(max((x - m[0]) / m[2] + .5, 0), a.shape[1] - 1))
    return a[i, j]


TINT = np.array([[0, 0, 0], [226, 120, 84], [92, 146, 205], [120, 178, 104], [150, 150, 146], [92, 146, 205]], np.float64)
#        0 tint 1 border 2 strip 3 strip_w(km) 4 old 5 fog(km) 6 ex 7 mono(帯の外を暗く) 8 split(2 本の線) 9 bulge 10 blink 11 agano 12 snow 13 lee 14 island 15 cut 16 rise
NP = 20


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
    Lo = carray(_ptr(Z[16, 0]), (Z[16, 1], Z[16, 2]), float32)
    lm = carray(_ptr(Z[17, 0]), (Z[17, 1],), float64)
    Ma = carray(_ptr(Z[18, 0]), (Z[18, 1], Z[18, 2]), uint8)
    Mb = carray(_ptr(Z[19, 0]), (Z[19, 1], Z[19, 2]), float32)
    Mo = carray(_ptr(Z[20, 0]), (Z[20, 1], Z[20, 2]), float32)
    km_ = carray(_ptr(Z[21, 0]), (Z[21, 1],), float64)
    Wa = carray(_ptr(Z[22, 0]), (Z[22, 1], Z[22, 2]), uint8)
    Wb = carray(_ptr(Z[23, 0]), (Z[23, 1], Z[23, 2]), float32)
    Wo = carray(_ptr(Z[24, 0]), (Z[24, 1], Z[24, 2]), float32)
    wm_ = carray(_ptr(Z[25, 0]), (Z[25, 1],), float64)
    St = carray(_ptr(Z[26, 0]), (Z[26, 1], Z[26, 2]), float32)
    Sb = carray(_ptr(Z[27, 0]), (Z[27, 1], Z[27, 2]), float32)
    sm = carray(_ptr(Z[28, 0]), (Z[28, 1],), float64)
    tint = carray(_ptr(Z[29, 0]), (Z[29, 1], Z[29, 2]), float64)
    p = carray(_ptr(Z[30, 0]), (Z[30, 1],), float64)
    f = carray(_ptr(Z[31, 0]), (Z[31, 1],), float64)
    r = carray(_ptr(Z[32, 0]), (Z[32, 1],), float64)
    up = carray(_ptr(Z[33, 0]), (Z[33, 1],), float64)
    sun = carray(_ptr(Z[34, 0]), (Z[34, 1],), float64)
    K = carray(_ptr(Z[35, 0]), (Z[35, 1],), float64)
    cp = carray(_ptr(Z[36, 0]), (Z[36, 1],), float64)
    cn = carray(_ptr(Z[37, 0]), (Z[37, 1],), float64)
    pix = 2 * tf / W; ex = K[6]; top = 2.2 * ex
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
            if K[15] > .5:                                   # 切った面から向こうだけを描く
                dn = d[0] * cn[0] + d[1] * cn[1]; s0 = (p[0] - cp[0]) * cn[0] + (p[1] - cp[1]) * cn[1]
                if s0 < 0:
                    t0 = -s0 / dn if dn > 1e-6 else 1e6
                    if t0 < 1e5 and p[2] + d[2] * t0 < hgt(Hn, mn, Hm, mm, Hw, mw, p[0] + d[0] * t0, p[1] + d[1] * t0, t0 * pix) * ex:
                        face = True
                    q = max(q, t0)
            if pas == 1 and not face:
                g0 = min(hz[yi // 8, xi // 8], hz[yi // 8 + 1, xi // 8], hz[yi // 8, xi // 8 + 1], hz[yi // 8 + 1, xi // 8 + 1])
                q = max(q, g0)
            if not face:
                while q < far:
                    z = p[2] + d[2] * q
                    if z > top and d[2] > 0: q = 1e6; break
                    g = z - hgt(Hn, mn, Hm, mm, Hw, mw, p[0] + d[0] * q, p[1] + d[1] * q, q * pix * 1.2) * ex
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
                    h0 = hgt(Hn, mn, Hm, mm, Hw, mw, x, y, fp) * ex; de = (h0 - z) / ex
                    s1 = (x - cp[0]) * -cn[1] + (y - cp[1]) * cn[0]
                    wv = _noise(s1 * 6, 3.3) * .12 + _noise(s1 * 23, z * 9) * .03
                    bn = _noise(0.5, (de * .55 + z / ex * .45 + wv) * 34) * .5 + _noise(s1 * 160, z / ex * 160) * .25 + _noise(s1 * 40, z / ex * 90) * .25
                    sr, sg, sb = 92 + 62 * bn, 78 + 50 * bn, 66 + 40 * bn
                    if de < .006 + fp * 1.5: sr, sg, sb = 96., 116., 58.
                    elif de < .016 + fp * 3: sr, sg, sb = 74., 54., 38.
                    k = min(de / .9, 1.0) * .45
                    sr *= 1 - k; sg *= 1 - k; sb *= 1 - k
                else:
                    e = max(fp * 1.5, .004)
                    nx = -(hgt(Hn, mn, Hm, mm, Hw, mw, x + e, y, fp) - hgt(Hn, mn, Hm, mm, Hw, mw, x - e, y, fp)) / (2 * e) * ex
                    ny = -(hgt(Hn, mn, Hm, mm, Hw, mw, x, y + e, fp) - hgt(Hn, mn, Hm, mm, Hw, mw, x, y - e, fp)) / (2 * e) * ex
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
                    if K[12] > 0:                              # 雪。風下(東)の斜面に厚い
                        fc = (nx * .9 - ny * .45) * nn
                        sn = min(max(K[12] * 1.25 - .25 - .9 * np.sqrt(nx * nx + ny * ny) * .5 + K[13] * fc * 2.0 + (_noise(x * 60, y * 60) - .5) * .5, 0.0), 1.0)
                        cr += (232 - cr) * sn; cg += (238 - cg) * sn; cb += (246 - cb) * sn
                    # 県の塗り分け
                    a = _in(La, lm, x, y, 60.0); b = _in(Ma, km_, x, y, 60.0)
                    if a > 0: l0 = int(_near(La, lm, x, y)); bd = _bi(Lb, (x - lm[0]) / lm[2], (lm[1] - y) / lm[2]); ol = _bi(Lo, (x - lm[0]) / lm[2], (lm[1] - y) / lm[2])
                    elif b > 0: l0 = int(_near(Ma, km_, x, y)); bd = _bi(Mb, (x - km_[0]) / km_[2], (km_[1] - y) / km_[2]); ol = _bi(Mo, (x - km_[0]) / km_[2], (km_[1] - y) / km_[2])
                    else: l0 = int(_near(Wa, wm_, x, y)); bd = _bi(Wb, (x - wm_[0]) / wm_[2], (wm_[1] - y) / wm_[2]); ol = _bi(Wo, (x - wm_[0]) / wm_[2], (wm_[1] - y) / wm_[2])
                    sea = l0 == 0
                    if sea: cr, cg, cb = 34., 66., 98.; li = 1.0
                    if K[0] > 0 and not sea:
                        t1, t2, t3 = tint[l0, 0], tint[l0, 1], tint[l0, 2]
                        if l0 == 5:
                            t1 += (tint[1, 0] - t1) * K[4]; t2 += (tint[1, 1] - t2) * K[4]; t3 += (tint[1, 2] - t3) * K[4]
                            if K[11] > 0: t1 += (250 - t1) * K[11]; t2 += (205 - t2) * K[11]; t3 += (90 - t3) * K[11]
                        lu = (cr * .35 + cg * .5 + cb * .15) / 95.
                        k = K[0] * (.62 if l0 != 5 or K[11] <= 0 else .62 + .2 * K[11])
                        cr += (t1 * (.35 + .65 * lu) - cr) * k; cg += (t2 * (.35 + .65 * lu) - cg) * k; cb += (t3 * (.35 + .65 * lu) - cb) * k
                    # 細い福島県
                    s0 = 1e3; si = 1e3
                    if _in(St, sm, x, y, 3.0) > 0:
                        u, v = (x - sm[0]) / sm[2], (sm[1] - y) / sm[2]
                        s0 = _bi(St, u, v); si = _bi(Sb, u, v)
                    hw = max(K[3], fp * 2.2)
                    inside = min(s0 - hw, si - .0015)
                    sr, sg, sb = cr * li, cg * li, cb * li
                    if K[7] > 0:
                        sr *= 1 - .45 * K[7]; sg *= 1 - .45 * K[7]; sb *= 1 - .45 * K[7]
                    if K[1] > 0 and not sea:                   # 県境の線
                        bb = bd * (1 - K[4]) + ol * K[4] if abs(bd - ol) < 1e-6 else (bd if K[4] < .5 else ol)
                        k = min(max(1.6 - bb / max(fp * 1.1, .0012), 0.0), 1.0) * K[1]
                        if K[2] > .3 and inside < fp * 3: k = 0.0
                        sr += (255 - sr) * k; sg += (250 - sg) * k; sb += (235 - sb) * k
                    if K[2] > 0 or K[14] > 0:
                        i2 = si - .0015 if K[2] <= K[14] else inside
                        al = min(max(.5 - i2 / max(fp, 1e-5), 0.0), 1.0) * max(K[2], K[14]) * (K[9] if s0 > hw + fp else 1.0)
                        gl = min(max(1 - i2 / (fp * 14 + .004), 0.0), 1.0) ** 2 * .30 * max(K[2], K[14])
                        lu = .62 + .38 * min((cr * .35 + cg * .5 + cb * .15) / 120., 1.4)
                        cc = .80
                        sr += (255 * lu - sr) * al * cc; sg += (84 * lu - sg) * al * cc; sb += (48 * lu - sb) * al * cc
                        if al < .5: sr += (255 - sr) * gl; sg += (110 - sg) * gl; sb += (70 - sb) * gl
                        if K[8] > 0:                           # 帯の両わきの線
                            k = min(max(1.5 - abs(i2) / (fp * 1.1), 0.0), 1.0) * K[8]
                            sr += (255 - sr) * k; sg += (252 - sg) * k; sb += (236 - sb) * k
                fg = 1 - np.exp(-(q / K[5]) ** 1.2)
                sr += (hr - sr) * fg; sg += (hg - sg) * fg; sb += (hb - sb) * fg
            out[yi, xi, 0], out[yi, xi, 1], out[yi, xi, 2] = sr, sg, sb


SUN = (lambda a, e: np.array([math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)]))(math.radians(215), math.radians(42))


class Cam:
    """pos・look は (x, y, 高さ km)。px(x, y, z) で画面の点になる。"""
    def __init__(self, pos, look, W, H, fov=58, ex=1.0):
        self.W, self.H, self.ex = W, H, ex
        self.p = np.array([pos[0], pos[1], pos[2] * ex], float)
        f = np.array([look[0], look[1], look[2] * ex], float) - self.p
        self.f = f / np.linalg.norm(f)
        r = np.cross(self.f, (0, 0, 1.))
        self.r = r / np.linalg.norm(r)
        self.u = np.cross(self.r, self.f)
        self.tf = math.tan(math.radians(fov / 2))
        self.dep = None

    def px(self, x, y, z):
        v = np.array([x, y, z * self.ex]) - self.p
        w = v @ self.f
        if w < 1e-5:
            return None
        s = self.W / 2 / self.tf
        return self.W / 2 + v @ self.r / w * s, self.H / 2 - v @ self.u / w * s, w

    def seen(self, x, y, z, slack=.02):
        """地形にかくれていないか。"""
        q = self.px(x, y, z)
        if q is None or not (0 <= q[0] < self.W and 0 <= q[1] < self.H):
            return False
        a = self.dep
        k = a.shape[1] / self.W
        d = np.linalg.norm(np.array([x, y, z * self.ex]) - self.p)
        return a[min(int(q[1] * k), a.shape[0] - 1), min(int(q[0] * k), a.shape[1] - 1)] > d * (1 - slack) - .002


@njit(cache=True)
def _hg(a, b, c, d, e, f, x, y, fp):
    return hgt(a, b, c, d, e, f, x, y, fp)


def ground(x, y, fp=.004):
    H, _, _, _ = data()
    return _hg(*H[0], *H[1], *H[2], float(x), float(y), float(fp))


def render(cam, q=.75, cut=None, far=400., **k):
    """q は描く細かさ(1 で画面と同じ)。"""
    K = np.zeros(NP)
    for i, n in enumerate("tint border strip strip_w old fog ex mono split bulge blink agano snow lee island".split()):
        K[i] = k.get(n, dict(fog=70., strip_w=.0012, bulge=1.).get(n, 0.))
    K[6] = cam.ex
    cp, cn = np.zeros(2), np.array([1., 0.])
    if cut is not None:
        K[15], cp, cn = 1., np.array(cut[0], float), np.array(cut[1], float)
    H, P, L, S = data()
    w, h = int(cam.W * q), int(cam.H * q)
    A = [*H[0], *H[1], *H[2], *P[0], *P[1], *P[2], *P[3], *L[0], *L[1], *L[2], *S, TINT, cam.p, cam.f, cam.r, cam.u, SUN, K, cp, cn]
    Z = np.array([adr(a) for a in A], np.int64)
    hz, o, dep = np.zeros((h // 8 + 2, w // 8 + 2), np.float32), np.zeros((h, w, 3), np.float32), np.full((h, w), 1e6, np.float32)
    for i in (0, 1):
        _draw(Z, w, h, cam.tf, far, i, hz, o, dep)
    cam.dep = dep
    o = cv2.resize(np.clip(o, 0, 255).astype(np.uint8), (cam.W, cam.H), interpolation=cv2.INTER_CUBIC) if q != 1 else np.clip(o, 0, 255).astype(np.uint8)
    b = cv2.GaussianBlur(o, (0, 0), 1.6)
    return cv2.addWeighted(o, 1.45, b, -.45, 0)


# ---- 道 ----
@lru_cache(maxsize=None)
def trail():
    """道の点(10m おき): 三国岳からの km → x, y。なめらかにした物も。"""
    from build import km
    t = np.array(json.load(open(D / "data" / "trail.json")))
    x, y = km(t[:, 0], t[:, 1])
    s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
    g = np.arange(0, s[-1], .01)
    p = np.c_[np.interp(g, s, x), np.interp(g, s, y)]
    return g, p, {k: gaussian_filter1d(p, k * 100, axis=0, mode="nearest") for k in (.03, .08, .25)}


def on_trail(s, k=None):
    g, p, sm = trail()
    a = p if k is None else sm[k]
    if s < 0 or s > g[-1]:                                       # 端の先は、まっすぐのばす
        e = 0 if s < 0 else -1
        d = a[3] - a[0] if s < 0 else a[-1] - a[-4]
        d = d / np.linalg.norm(d)
        return a[e] + d * (s if s < 0 else s - g[-1])
    return np.array([np.interp(s, g, a[:, 0]), np.interp(s, g, a[:, 1])])
