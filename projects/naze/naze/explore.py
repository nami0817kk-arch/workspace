"""地形の中を飛ぶ「探検」の絵を描く(試作)。標高の格子を、画素ごとに光線をたどって描く。

座標は km(x 東・y 北・z 上、原点は origin)。高さは ex 倍。水面 w(km、実寸)を下げると海の水が抜ける。
近くの細かいざらつきは見た目だけの模様で、データではない。
"""
import numpy as np
from numba import njit, prange
from scipy.ndimage import gaussian_filter


class Terrain:
    def __init__(self, h_m, west, north, dlon, dlat, origin, ex=2.5, sun=(222, 24)):
        k = np.cos(np.radians(origin[1]))
        self.dx, self.dy, self.ex = dlon * 111.32 * k, dlat * 110.6, ex
        self.x0, self.y0 = (west - origin[0]) * 111.32 * k, (north - origin[1]) * 110.6
        z = (h_m / 1000 * ex).astype(np.float32)
        self.mips = [z]
        for _ in range(6):
            a = self.mips[-1]
            a = a[:a.shape[0] // 2 * 2, :a.shape[1] // 2 * 2]
            self.mips.append((a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]) / 4)
        self.mips = tuple(np.ascontiguousarray(m) for m in self.mips)
        az, el = np.radians(sun[0]), np.radians(sun[1])
        self.sun = np.array([np.sin(az) * np.cos(el), np.cos(az) * np.cos(el), np.sin(el)])
        g = self.mips[1]
        self.shadow = gaussian_filter(_shadow(g, self.dx * 2, self.dy * 2, self.sun), 1.0)
        ao = np.ones_like(g)                       # くぼみほど暗い(まわりの平均より低いところ)
        for s, a in ((4, 1.6), (16, .6), (60, .22)):
            ao *= np.clip(1 - a * np.maximum(gaussian_filter(g, s) - g, 0), .35, 1)
        self.ao = ao.astype(np.float32)

    def height(self, x, y):
        return _samp(self.mips[0], (x - self.x0) / self.dx, (self.y0 - y) / self.dy) / self.ex

    def render(self, pos, look, w, t, W=1920, H=1080, fov=62):
        """pos・look は (x, y, 実寸の高さ km)。"""
        p = np.array([pos[0], pos[1], pos[2] * self.ex], float)
        f = np.array([look[0], look[1], look[2] * self.ex], float) - p
        f /= np.linalg.norm(f)
        r = np.cross(f, (0, 0, 1.)); r /= np.linalg.norm(r)
        img = _render(self.mips, self.shadow, self.ao, self.x0, self.y0, self.dx, self.dy, self.ex,
                      p, f, r, np.cross(r, f), self.sun, w * self.ex, t, W, H, np.tan(np.radians(fov / 2)))
        return (np.clip(img, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)


@njit(fastmath=True, inline="always")
def _samp(a, u, v):
    u = min(max(u, 0.0), a.shape[1] - 1.001); v = min(max(v, 0.0), a.shape[0] - 1.001)
    i, j = int(v), int(u); fv, fu = v - i, u - j
    return (a[i, j] * (1 - fu) + a[i, j + 1] * fu) * (1 - fv) + (a[i + 1, j] * (1 - fu) + a[i + 1, j + 1] * fu) * fv


@njit(parallel=True, fastmath=True)
def _shadow(z, dx, dy, s):
    out = np.ones(z.shape, np.float32); top = z.max()
    for i in prange(z.shape[0]):
        for j in range(z.shape[1]):
            h = z[i, j] + .02; d = .15; lit = 1.0
            while d < 60:
                zz = h + s[2] * d
                if zz > top: break
                u, v = j + s[0] * d / dx, i - s[1] * d / dy
                if u < 0 or v < 0 or u > z.shape[1] - 2 or v > z.shape[0] - 2: break
                g = zz - _samp(z, u, v)
                lit = min(lit, .5 + g / d * 14)     # 影のふちをぼかす
                if lit <= 0: lit = 0.0; break
                d += max(.12, g * .6)
            out[i, j] = max(lit, 0.0)
    return out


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
def _noise3(x, y, z):
    k = int(np.floor(z)); w = z - k; w = w * w * (3 - 2 * w)
    return _noise(x + k * 57, y - k * 91) * (1 - w) + _noise(x + k * 57 + 57, y - k * 91 - 91) * w


@njit(fastmath=True, inline="always")
def _sky(d, s):
    k = max(d[2], 0.0) ** .5
    g = max(d[0] * s[0] + d[1] * s[1] + d[2] * s[2], 0.0)
    a = .22 * g ** 6 + .9 * g ** 260
    return .34 - .33 * k + a, .40 - .33 * k + a * .70, .50 - .22 * k + a * .34


@njit(parallel=True, fastmath=True)
def _render(mips, sh, ao, x0, y0, dx, dy, ex, p, f, r, up, s, w, t, W, H, tf):
    out = np.zeros((H, W, 3), np.float32); pix = 2 * tf / W
    for yi in prange(H):
        d = np.zeros(3)
        for xi in range(W):
            a, b = ((xi + .5) / W * 2 - 1) * tf, (1 - (yi + .5) / H * 2) * tf * H / W
            for k in range(3): d[k] = f[k] + r[k] * a + up[k] * b
            d /= np.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
            tw = (p[2] - w) / -d[2] if d[2] < -1e-5 and p[2] > w else 1e9
            q, hit = .02, False
            while q < 260:
                z = p[2] + d[2] * q
                if z > 2 and d[2] > 0: break
                lv = min(max(np.log2(max(q * pix * 1.3 / dx, 1.0)), 0.0), 5.99); l = int(lv); c = 2 ** l
                u, v = (p[0] + d[0] * q - x0) / dx, (y0 - p[1] - d[1] * q) / dy
                g = _samp(mips[l], u / c, v / c)
                if lv > l: g += (_samp(mips[l + 1], u / c / 2, v / c / 2) - g) * (lv - l)
                g = z - g
                if g < q * pix * .5: hit = True; break
                q += max(g * .33, q * pix * .6)
            sr, sg, sb = _sky(d, s)
            hr, hg, hb = _sky(np.array([d[0], d[1], 0.0]), s)  # 遠くのかすみは地平線の空の色
            if hit:
                x, y, z = p[0] + d[0] * q, p[1] + d[1] * q, p[2] + d[2] * q
                u, v = (x - x0) / dx, (y0 - y) / dy
                l = min(max(int(np.log2(max(q * pix * 1.3 / dx, 1.0))), 0), 5); c = 2 ** l; m = mips[l]
                nx = -(_samp(m, u / c + 1, v / c) - _samp(m, u / c - 1, v / c)) / (2 * dx * c)
                ny = (_samp(m, u / c, v / c + 1) - _samp(m, u / c, v / c - 1)) / (2 * dy * c)
                slope = np.sqrt(nx * nx + ny * ny)
                tex = 0.0
                for o in range(7):                  # 近いところだけのざらつき(見た目)
                    fr = 1.5 * 2.1 ** o; fade = min(max(1.4 - q * pix * fr * 2.2, 0.0), 1.0)
                    if fade <= 0: break
                    n0 = _noise3(x * fr + 37 * o, y * fr, z * fr); e = .35
                    amp = fade * (.07 + .12 * min(slope, 1.2))
                    nx += (n0 - _noise3(x * fr + 37 * o + e, y * fr, z * fr)) * amp / e
                    ny += (n0 - _noise3(x * fr + 37 * o, y * fr + e, z * fr)) * amp / e
                    tex += (n0 - .5) * fade * .22
                nn = 1 / np.sqrt(nx * nx + ny * ny + 1)
                dif = max((nx * s[0] + ny * s[1] + s[2]) * nn, 0.0) * _samp(sh, u / 2, v / 2)
                oc = _samp(ao, u / 2, v / 2); st = min(max((slope - .22) * 1.7 + tex * .8, 0.0), 1.0)
                dp = min(max(-z / ex / 11, 0.0), 1.0)
                kr, kg, kb = (.30 - .19 * st) * (1 + tex), (.225 - .135 * st) * (1 + tex), (.16 - .085 * st) * (1 + tex)
                kr *= 1 - .30 * dp; kg *= 1 - .18 * dp
                amb = (.35 + .65 * nn) * oc
                sr = kr * (dif * 3.0 + amb * .26); sg = kg * (dif * 2.35 + amb * .36); sb = kb * (dif * 1.6 + amb * .58)
                fg = 1 - np.exp(-(q / 118) ** 1.8 - q / 700)
                sr += (hr - sr) * fg; sg += (hg - sg) * fg; sb += (hb - sb) * fg
            if tw < (q if hit else 1e8):
                x, y = p[0] + d[0] * tw, p[1] + d[1] * tw; nx = ny = 0.0
                for o in range(6):
                    fr = .5 * 2.2 ** o; fade = min(max(1.3 - tw * pix * fr * 1.5 / max(-d[2], .08) ** .5, 0.0), 1.0)
                    if fade <= 0: break
                    n0 = _noise(x * fr + t * .25, y * fr + t * .13 * o)
                    nx += (n0 - _noise(x * fr + t * .25 + .3, y * fr + t * .13 * o)) * fade * .16
                    ny += (n0 - _noise(x * fr + t * .25, y * fr + t * .13 * o + .3)) * fade * .16
                T = np.exp(-((q - tw) if hit else 400.) / ex / .35) * .75
                cr, cg, cb = .006 + sr * T * .35, .035 + sg * T * .75, .085 + sb * T * .8
                co = max(-(d[0] * nx + d[1] * ny + d[2]), .02); F = .03 + .97 * (1 - min(co, 1.0)) ** 5
                rz = abs(d[2]) + .05; R = _sky(np.array([d[0] + 2 * co * nx, d[1] + 2 * co * ny, rz]), s)
                gl = max((d[0] + 2 * co * nx) * s[0] + (d[1] + 2 * co * ny) * s[1] + rz * s[2], 0.0) ** 420 * .16
                cr += (R[0] - cr) * F + gl; cg += (R[1] - cg) * F + gl * .9; cb += (R[2] - cb) * F + gl * .7
                fg = 1 - np.exp(-(min(tw, 2000.) / 118) ** 1.8)
                sr, sg, sb = cr + (hr - cr) * fg, cg + (hg - cg) * fg, cb + (hb - cb) * fg
            out[yi, xi, 0], out[yi, xi, 1], out[yi, xi, 2] = sr, sg, sb
    for yi in prange(H):                             # 明るい所をつぶさない
        for xi in range(W):
            for k in range(3):
                c = out[yi, xi, k] * .95
                out[yi, xi, k] = c * (2.51 * c + .03) / (c * (2.43 * c + .59) + .14) if c > 0 else 0.0
    return out
