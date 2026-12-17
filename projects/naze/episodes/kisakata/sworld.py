"""象潟の地形を、島の足もとから鳥海山まで 1 つの絵で描く。光線をたどる仕組みは飯豊山の world.py の部品を使い、
ここでは 昔の海(水面の高さ)・昔の緑・島の色・田植え前の水・くずれる前の山と岩なだれ(想像図)を足す。座標は km、原点は昔の海の真ん中。"""
import json
from functools import lru_cache

import cv2
import numpy as np
from numba import carray, float32, float64, njit, prange, uint8

from naze.config import CACHE
from world import SUN, Cam, _bi, _edge, _in, _lod, _noise, _ptr, _rgb, adr  # noqa: F401  飯豊山の部品

C = CACHE / "kisakata"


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
    one = lambda n: np.ascontiguousarray(np.load(C / f"{n}.npy").astype(np.float32))
    return ([fam("g_n", 5), fam("g_m", 5), fam("g_w", 4)], [fam("c_n", 6), fam("c_m", 6), fam("c_w", 6)], [one("f_" + k) for k in ("lake", "isle", "cone", "run", "bed")],
            np.array(M["fl"], float), np.array(M["fm"], float))


@njit(fastmath=True, inline="always")
def hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone, bed, x, y, fp):
    a = _edge(mn[0, 1], mn[0, 2], mn[0, 3], mn[0, 4], mn[0, 5], x, y, 120.0)
    g = 0.0
    if a > 0:
        g = _lod(Hn, mn, x, y, fp)
        if bed > 0: g += _bi(Be, (x - fl[0]) / fl[2], (fl[1] - y) / fl[2]) * bed
    if a < 1:
        b = _edge(mm[0, 1], mm[0, 2], mm[0, 3], mm[0, 4], mm[0, 5], x, y, 60.0)
        q = 0.0
        if b > 0:
            q = _lod(Hm, mm, x, y, fp)
            if cone > 0: q += _bi(Co, (x - fm[0]) / fm[2], (fm[1] - y) / fm[2]) * cone
        if b < 1: q = q * b + _lod(Hw, mw, x, y, fp) * (1 - b)
        g = g * a + q * (1 - a)
    return g


KEYS = "fog ex level time mono old hcol glow paddy cone run tint dusk refl mud recl green".split()
HC = np.array([[.0, 24, 74, 150], [.0011, 40, 120, 216], [.0017, 84, 166, 240], [.0023, 132, 206, 240], [.0030, 190, 232, 205], [.0042, 150, 214, 146], [.0065, 90, 172, 92], [.010, 190, 150, 70], [.020, 176, 104, 60], [.05, 130, 74, 56], [9., 120, 70, 56]], float)


@njit(parallel=True, fastmath=True, cache=True)
def _draw(Z, W, H, tf, far, pas, hz, out, dep):
    Hn = carray(_ptr(Z[0, 0]), (Z[0, 1],), float32)
    mn = carray(_ptr(Z[1, 0]), (Z[1, 1], Z[1, 2]), float64)
    Hm = carray(_ptr(Z[2, 0]), (Z[2, 1],), float32)
    mm = carray(_ptr(Z[3, 0]), (Z[3, 1], Z[3, 2]), float64)
    Hw = carray(_ptr(Z[4, 0]), (Z[4, 1],), float32)
    mw = carray(_ptr(Z[5, 0]), (Z[5, 1], Z[5, 2]), float64)
    Pn = carray(_ptr(Z[6, 0]), (Z[6, 1],), uint8)
    qn = carray(_ptr(Z[7, 0]), (Z[7, 1], Z[7, 2]), float64)
    Pm = carray(_ptr(Z[8, 0]), (Z[8, 1],), uint8)
    qm = carray(_ptr(Z[9, 0]), (Z[9, 1], Z[9, 2]), float64)
    Pw = carray(_ptr(Z[10, 0]), (Z[10, 1],), uint8)
    qw = carray(_ptr(Z[11, 0]), (Z[11, 1], Z[11, 2]), float64)
    Lk = carray(_ptr(Z[12, 0]), (Z[12, 1], Z[12, 2]), float32)
    Is = carray(_ptr(Z[13, 0]), (Z[13, 1], Z[13, 2]), float32)
    Co = carray(_ptr(Z[14, 0]), (Z[14, 1], Z[14, 2]), float32)
    Ru = carray(_ptr(Z[15, 0]), (Z[15, 1], Z[15, 2]), float32)
    Be = carray(_ptr(Z[16, 0]), (Z[16, 1], Z[16, 2]), float32)
    fl = carray(_ptr(Z[17, 0]), (Z[17, 1],), float64)
    fm = carray(_ptr(Z[18, 0]), (Z[18, 1],), float64)
    hc = carray(_ptr(Z[19, 0]), (Z[19, 1], Z[19, 2]), float64)
    p = carray(_ptr(Z[20, 0]), (Z[20, 1],), float64)
    f = carray(_ptr(Z[21, 0]), (Z[21, 1],), float64)
    r = carray(_ptr(Z[22, 0]), (Z[22, 1],), float64)
    up = carray(_ptr(Z[23, 0]), (Z[23, 1],), float64)
    sun = carray(_ptr(Z[24, 0]), (Z[24, 1],), float64)
    K = carray(_ptr(Z[25, 0]), (Z[25, 1],), float64)
    pix = 2 * tf / W; ex = K[1]; top = 2.6 * ex; lev = K[2] * ex; tm = K[3]; cone_ = K[9]; bed_ = K[5]
    st = 8 if pas == 0 else 1
    nr, nc = (H // 8 + 2, W // 8 + 2) if pas == 0 else (H, W)
    for yi in prange(nr):
        d = np.zeros(3)
        for xi in range(nc):
            a, b = ((xi * st + .5) / W * 2 - 1) * tf, (1 - (yi * st + .5) / H * 2) * tf * H / W
            for k in range(3): d[k] = f[k] + r[k] * a + up[k] * b
            d /= np.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
            q = .002; hit = False; cone = pix * (7.0 if pas == 0 else .5)
            if p[2] > top: q = (top - p[2]) / d[2] if d[2] < -1e-6 else 1e6
            if pas == 1:
                g0 = min(hz[yi // 8, xi // 8], hz[yi // 8 + 1, xi // 8], hz[yi // 8, xi // 8 + 1], hz[yi // 8 + 1, xi // 8 + 1])
                q = max(q, g0)
            lo = -1.0
            while q < far:
                z = p[2] + d[2] * q
                if z > top and d[2] > 0: q = 1e6; break
                u, v = p[0] + d[0] * q, p[1] + d[1] * q
                g = z - hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, u, v, q * pix * 1.2) * ex
                if lev > 0 and _in(Lk, fl, u, v, 2.0) > 0 and _bi(Lk, (u - fl[0]) / fl[2], (fl[1] - v) / fl[2]) > .5: g = min(g, z - lev)
                if g < q * cone:
                    if pas == 0 or g > 0 or lo < 0: hit = True; break
                    for _b in range(5):                        # 行きすぎたぶんを、半分ずつもどす
                        qm_ = (lo + q) * .5; z = p[2] + d[2] * qm_; u, v = p[0] + d[0] * qm_, p[1] + d[1] * qm_
                        g = z - hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, u, v, qm_ * pix * 1.2) * ex
                        if lev > 0 and _in(Lk, fl, u, v, 2.0) > 0 and _bi(Lk, (u - fl[0]) / fl[2], (fl[1] - v) / fl[2]) > .5: g = min(g, z - lev)
                        if g < 0: q = qm_
                        else: lo = qm_
                    hit = True; break
                lo = q
                q += max(g * .85, q * pix * 1.1) if pas == 0 else max(g * 1.5, q * pix * 5)
            if pas == 0:
                hz[yi, xi] = q * .985 if hit else (min(q, far) * .985)
                continue
            sk = max(d[2], 0.0) ** .6; du = K[12]
            hr, hg, hb = 196. + 50 * du, 214. - 12 * du, 226. - 66 * du
            sr, sg, sb = hr - (118 + 8 * du) * sk, hg - (88 - 21 * du) * sk, hb - (36 - 51 * du) * sk
            mir = 0.0
            if hit:
                x, y, z = p[0] + d[0] * q, p[1] + d[1] * q, p[2] + d[2] * q
                fp = q * pix / max(min(-d[2] * 2.2 + .12, 1.0), .12) ** .5
                dep[yi, xi] = q
                h0 = hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, x, y, fp); hs = h0
                e = max(fp * 1.5, .0016)
                nx = -(hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, x + e, y, fp) - hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, x - e, y, fp)) / (2 * e) * ex
                ny = -(hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, x, y + e, fp) - hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, x, y - e, fp)) / (2 * e) * ex
                w = _edge(qn[0, 1], qn[0, 2] / 3, qn[0, 3], qn[0, 4], qn[0, 5], x, y, 400.0); cr = cg = cb = 0.0
                if w > 0: cr, cg, cb = _rgb(Pn, qn, x, y, fp)
                if w < 1:
                    w2 = _edge(qm[0, 1], qm[0, 2] / 3, qm[0, 3], qm[0, 4], qm[0, 5], x, y, 500.0); a1 = a2 = a3 = 0.0
                    if w2 > 0: a1, a2, a3 = _rgb(Pm, qm, x, y, fp)
                    if w2 < 1:
                        c1, c2, c3 = _rgb(Pw, qw, x, y, fp)
                        a1 = a1 * w2 + c1 * (1 - w2); a2 = a2 * w2 + c2 * (1 - w2); a3 = a3 * w2 + c3 * (1 - w2)
                    cr = cr * w + a1 * (1 - w); cg = cg * w + a2 * (1 - w); cb = cb * w + a3 * (1 - w)
                sl = np.sqrt(nx * nx + ny * ny) / ex
                nn_ = _in(Lk, fl, x, y, 6.0); lk = 0.0; il = 0.0
                if nn_ > 0:
                    u, v = (x - fl[0]) / fl[2], (fl[1] - y) / fl[2]; lk = _bi(Lk, u, v); il = _bi(Is, u, v)
                sea = h0 < .00012 and lk < .3
                if K[5] > 0 and not sea:                       # 昔の緑(今の町と道を消す。見本)
                    far_ = min(max((x * x + y * y) ** .5 / 5 - .6, 0.0), 1.0); k = K[5] * (1 - far_) if h0 < .3 else K[5] * .3 * (1 - far_)
                    n1 = _noise(x * 9, y * 9) * .5 + _noise(x * 47, y * 47) * .3 + _noise(x * 260, y * 260) * .2
                    g1, g2, g3 = 82 + 50 * n1, 104 + 44 * n1, 54 + 26 * n1
                    if il > .4: g1, g2, g3 = 40 + 44 * n1, 70 + 48 * n1, 34 + 22 * n1
                    elif h0 < .0035 and lk < .5 and x < .3: g1, g2, g3 = g1 * .5 + 92, g2 * .5 + 80, g3 * .5 + 58
                    cr += (g1 - cr) * k; cg += (g2 - cg) * k; cb += (g3 - cb) * k
                if K[16] > 0 and nn_ > 0:                      # 夏の稲と、島の林(見本の色)
                    if il > .35:
                        k = K[16] * min((il - .35) * 4, 1.0) * .7; n1 = _noise(x * 260, y * 260) * .6 + _noise(x * 900, y * 900) * .4
                        cr += (34 + 34 * n1 - cr) * k; cg += (62 + 44 * n1 - cg) * k; cb += (34 + 20 * n1 - cb) * k
                    elif lk > .5 and h0 < .0034:
                        lu = min(max((cr + cg + cb) / 270., .75), 1.25); n1 = _noise(x * 22, y * 22)
                        ux, uy = (x * .94 + y * .34) * 26, (y * .94 - x * .34) * 11; ln = min(.5 - abs(ux % 1 - .5), (.5 - abs(uy % 1 - .5)) * 2.4)
                        k = K[16] * .78; g1 = (92 + 34 * n1) * lu; g2 = (128 + 24 * n1) * lu; g3 = 56 * lu
                        bl = min(max((.05 + fp * 8 - ln) / (.02 + fp * 10), 0.0), 1.0) * max(1 - fp * 60, 0.0)
                        g1 += (126 - g1) * bl; g2 += (118 - g2) * bl; g3 += (78 - g3) * bl
                        if fp < .0012 and bl < .5: n2 = _noise(ux * 22, uy * 1.2); g1 *= .82 + .36 * n2; g2 *= .82 + .36 * n2
                        cr += (g1 - cr) * k; cg += (g2 - cg) * k; cb += (g3 - cb) * k
                if fp < .0011:                                 # 写真より近い所だけの、見た目のざらつき
                    k = min((.0011 - fp) / .0008, 1.0); n1 = 0.0
                    for o in range(4):
                        fr = 800. * 2.3 ** o; fa = min(max(1.3 - fp * fr * 1.6, 0.0), 1.0)
                        if fa <= 0: break
                        n0 = _noise(x * fr + 31 * o, y * fr); n1 += (n0 - .5) * fa * .34
                    cr *= 1 + n1 * k; cg *= 1 + n1 * k; cb *= 1 + n1 * k
                nn = 1 / np.sqrt(nx * nx + ny * ny + 1)
                li = .56 + .64 * max((nx * sun[0] + ny * sun[1] + sun[2]) * nn, 0.0)
                if sea:
                    n1 = _noise(x * 30 + tm * .5, y * 30) + _noise(x * 110, y * 110 - tm * 1.1)
                    k = max(1 - max(-d[2], 0.0), 0.0) ** 3
                    cr, cg, cb = 30. + 96 * k, 74. + 92 * k, 116. + 84 * k; li = 1 + .10 * (n1 - 1) * min(.03 / max(fp, 1e-4), 1.0)
                if K[6] > 0 and not sea and nn_ > 0:           # 標高で色分け
                    j = 0
                    while j < 9 and h0 > hc[j + 1, 0]: j += 1
                    t = (h0 - hc[j, 0]) / (hc[j + 1, 0] - hc[j, 0]); k = K[6] * nn_ * .88
                    cr += (hc[j, 1] + (hc[j + 1, 1] - hc[j, 1]) * t - cr) * k; cg += (hc[j, 2] + (hc[j + 1, 2] - hc[j, 2]) * t - cg) * k; cb += (hc[j, 3] + (hc[j + 1, 3] - hc[j, 3]) * t - cb) * k
                if K[10] > 0 and not sea and _in(Ru, fm, x, y, 4.0) > 0:     # 岩なだれ
                    a0 = _bi(Ru, (x - fm[0]) / fm[2], (fm[1] - y) / fm[2]) + (_noise(x * 3, y * 3) - .5) * .05
                    k = min(max((K[10] - a0) * 26, 0.0), 1.0) * min(max((1.12 - a0) * 12, 0.0), 1.0) * K[11]
                    gr = .62 + .55 * _noise(x * 5, y * 5) + .35 * _noise(x * 24, y * 24)
                    ed = max(1 - abs(K[10] - a0) * 22, 0.0) * (1.0 if K[10] < 1.1 else 0.0)
                    cr += ((150 + 70 * ed) * gr - cr) * k; cg += ((108 + 36 * ed) * gr - cg) * k; cb += ((76 + 10 * ed) * gr - cb) * k
                if K[7] > 0 and il > 0:                        # 島の色
                    k = il * K[7] * .62; cr += (255 - cr) * k; cg += (176 - cg) * k; cb += (52 - cb) * k
                wet = lev > 0 and lk > .5 and hs * ex < lev and z < lev + (.0012 + fp * 2.5) * ex
                if wet:
                    n1 = _noise(x * 90 + tm * .9, y * 90) + _noise(x * 300, y * 300 - tm * 1.6)
                    k = max(1 - max(-d[2], 0.0), 0.0) ** 3; dp = min(max((lev / ex - hs) / .0016, 0.0), 1.0)
                    cr = 70 - 34 * dp + (126 + 60 * du) * k; cg = 146 - 40 * dp + 70 * k; cb = 168 - 12 * dp + (64 - 50 * du) * k
                    li = .94 + .12 * (n1 - 1) * min(.02 / max(fp, 1e-4), 1.0)
                    mir = .62
                elif lk > .5 and il < .4 and K[14] > 0:        # 水が引いた底。北から田んぼになる
                    n1 = _noise(x * 70, y * 70) * .6 + _noise(x * 330, y * 330) * .4; k = K[14]
                    c1, c2, c3 = 112 + 44 * n1, 100 + 36 * n1, 78 + 24 * n1
                    if y > K[15] + .03 * _noise(x * 9, 1.0):
                        ln = min(abs((x * 16) % 1 - .5), abs((y * 16) % 1 - .5)); c1, c2, c3 = 118 + 40 * n1, 156 + 34 * n1, 62 + 20 * n1
                        if .5 - max(abs((x * 16) % 1 - .5), abs((y * 16) % 1 - .5)) < .04 + fp * 8: c1, c2, c3 = 150., 140., 92.
                    cr += (c1 - cr) * k; cg += (c2 - cg) * k; cb += (c3 - cb) * k
                elif K[8] > 0 and lk > .5 and h0 < .0031 and il < .3 and sl < .16:      # 田植え前の水
                    k = max(1 - max(-d[2], 0.0), 0.0) ** 2; n1 = _noise(x * 260 + tm * .7, y * 260)
                    bl = min(max((.16 - sl) / .06, 0.0), 1.0) * min(max((.0031 - h0) / .0003, 0.0), 1.0) * K[8] * .86
                    c1, c2, c3 = 84 + (hr - 84) * k, 128 + (hg - 128) * k, 158 + (hb - 158) * k
                    cr += (c1 - cr) * bl; cg += (c2 - cg) * bl; cb += (c3 - cb) * bl; li = li * (1 - bl) + (.95 + .07 * n1) * bl; mir = .72 * bl
                sr, sg, sb = cr * li, cg * li, cb * li
                if mir > 0 and K[13] > 0 and d[2] < 0:         # 水にうつる山と空
                    wv = .010 * min(.004 / max(fp, 1e-5), 1.0)
                    ex_ = d[0] + wv * (_noise(x * 500, y * 500 + tm) - .5); ey = d[1]; ez = -d[2] + wv * 1.6 * (_noise(x * 420 + tm * .8, y * 900) - .5)
                    if ez < .002: ez = .002
                    qq = .02; hh = False
                    while qq < 40.0:
                        zz = z + ez * qq; gg = zz - hgt(Hn, mn, Hm, mm, Hw, mw, Co, fm, Be, fl, cone_, bed_, x + ex_ * qq, y + ey * qq, qq * pix * 3 + .003) * ex
                        if zz > top: break
                        if gg < 0: hh = True; break
                        qq += max(gg * 1.2, qq * .03 + .003)
                    s2 = min(ez, 1.0) ** .6
                    m1, m2, m3 = hr - (118 + 8 * du) * s2, hg - (88 - 21 * du) * s2, hb - (36 - 51 * du) * s2
                    if hh:
                        fg = 1 - np.exp(-(qq / K[0]) ** 1.2); m1 = 62 + (hr - 62) * fg; m2 = 84 + (hg - 84) * fg; m3 = 66 + (hb - 66) * fg
                    k = mir * K[13] * max(1 - max(-d[2], 0.0) * 1.5, 0.25)
                    sr += (m1 * .95 - sr) * k; sg += (m2 * .95 - sg) * k; sb += (m3 * .95 - sb) * k
                if du > 0: sr *= 1 + .03 * du; sg *= 1 - .08 * du; sb *= 1 - .16 * du
                if K[4] > 0: k = 1 - .5 * K[4]; sr *= k; sg *= k; sb *= k
                fg = 1 - np.exp(-(q / K[0]) ** 1.2)
                sr += (hr - sr) * fg; sg += (hg - sg) * fg; sb += (hb - sb) * fg
            out[yi, xi, 0], out[yi, xi, 1], out[yi, xi, 2] = sr, sg, sb


@njit(cache=True)
def _hg(a, b, c, d, e, f, g, h, i, j, k, l, x, y, fp):
    return hgt(a, b, c, d, e, f, g, h, i, j, k, l, x, y, fp)


def ground(x, y, fp=.004, cone=0., old=0.):
    H, _, F, fl, fm = data()
    return _hg(*H[0], *H[1], *H[2], F[2], fm, F[4], fl, float(cone), float(old), float(x), float(y), float(fp))


def render(cam, q=.75, far=400., **k):
    """q は描く細かさ(1 で画面と同じ)。"""
    K = np.array([k.get(n, dict(fog=70., tint=1., recl=99.).get(n, 0.)) for n in KEYS], float)
    K[1] = cam.ex
    H, P, F, fl, fm = data()
    w, h = int(cam.W * q), int(cam.H * q)
    A = [*H[0], *H[1], *H[2], *P[0], *P[1], *P[2], *F, fl, fm, HC, cam.p, cam.f, cam.r, cam.u, SUN, K]
    Z = np.array([adr(a) for a in A], np.int64)
    hz, o, dep = np.zeros((h // 8 + 2, w // 8 + 2), np.float32), np.zeros((h, w, 3), np.float32), np.full((h, w), 1e6, np.float32)
    for i in (0, 1):
        _draw(Z, w, h, cam.tf, far, i, hz, o, dep)
    cam.dep = dep
    o = np.clip(o, 0, 255).astype(np.uint8)
    if q != 1:
        o = cv2.resize(o, (cam.W, cam.H), interpolation=cv2.INTER_CUBIC)
    b = cv2.GaussianBlur(o, (0, 0), 1.6)
    return cv2.addWeighted(o, 1.35, b, -.35, 0)


@lru_cache(maxsize=None)
def pines():
    return np.load(C / "pines.npy")
