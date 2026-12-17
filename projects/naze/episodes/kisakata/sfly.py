"""fly: 島のあいだを進む絵。x・y(km)、up 海からの高さ(m)、az 向き(北 0・東 90)、dip 下向き。s を 0〜1 にすると、海から鳥海山までの道を飛ぶ。"""
from __future__ import annotations

import math
from functools import lru_cache

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter1d

import sworld as w
from naze.kit import state
from scom import A, GSI, H, P, PAST, W, WHITE, YEL, boat, cl, clear, end, pines, rgb, tag, temple, tone, tx

FLY0 = dict(x=-.1, y=-.5, up=25., az=0., dip=.05, v=.012, lev=0., old=0., paddy=0., dusk=0., glow=0., names=1., boat=0., s=-1., cone=0., run=0., night=0., hgt=0., farm=0., mud=0., recl=99., hill=0., fov=60., name=0.)


@lru_cache(maxsize=1)
def _way():
    g = np.load(w.C / "run_path.npy")
    g = g[g[:, 1] < 99][::-1]
    i = int(np.argmin(np.hypot(g[:, 0] - 2.2, g[:, 1] - 2.2)))
    p = np.r_[np.array([[-.1 + 2.3 * u, .2 + 2.0 * u] for u in np.linspace(0, 1, 60)]), g[i:, :2]]
    p = gaussian_filter1d(p, 18, axis=0, mode="nearest")
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    z = gaussian_filter1d(np.array([w.ground(*q, .2) for q in p]), 25, mode="nearest")
    return p, L / L[-1], z


def way(s):
    p, L, z = _way()
    return np.array([np.interp(s, L, p[:, 0]), np.interp(s, L, p[:, 1])]), float(np.interp(s, L, z))


@rgb
def draw_fly(img, t, c):
    s, sc = state(c, FLY0), c.seg["scene"]["st"]
    tt = c.t + c.seg["start"]
    lev = s["lev"] / 1000
    if s["s"] >= 0:
        k = s["s"] + .0012 * c.t
        p, z = way(k)
        q, _ = way(k + .07) if not sc.get("to") else (np.array(sc["to"]), 0)
        v = (q - p) / max(np.linalg.norm(q - p), 1e-6)
        z += s["up"] / 1000
    else:
        a = math.radians(s["az"] + 1.5 * math.sin(tt * .3))
        v = np.array([math.sin(a), math.cos(a)])
        p = np.array([s["x"], s["y"]]) + v * s["v"] * c.t
        z = max(s["up"] / 1000, w.ground(*p, .008) + .004, lev + .003)
    cam = w.Cam((*p, z), (*(p + v * 2), z - s["dip"] * 2), W, H, s["fov"])
    arr = w.render(cam, q=.66, far=120., fog=42., level=lev if s["lev"] > .02 else 0., old=s["old"], paddy=s["paddy"], dusk=s["dusk"], time=c.t, glow=s["glow"], refl=1., cone=s["cone"], run=s["run"], mud=s["mud"], recl=s["recl"], green=cl(1 - s["old"]))
    img.paste(Image.fromarray(arr), (0, 0))
    temple(img, cam)
    pines(img, cam, far=2.2)
    if s["boat"] > .5:
        b = sc.get("bt", (.05, .1))
        b = np.array(b) + np.array(sc.get("bv", (.004, .002))) * c.t
        boat(img, cam, *b, lev, c.t)
    tone(img, s["night"])
    d = ImageDraw.Draw(img, "RGBA")
    if s["names"] > .01:
        g = w.ground(*P["chokai"], .05)
        q = cam.px(*P["chokai"], g)
        if q and 150 < q[0] < W - 150 and 150 < q[1] < 800 and clear(c, (q[0], q[1] - 60)) and cam.seen(*P["chokai"], g + .02, .1) and sc.get("chokai", 1):
            tx(d, (q[0], q[1] - 54), "鳥海山" + (" 2,236m" if sc.get("elev") else ""), 46, WHITE, s["names"])
        q = cam.px(*P["tera"], w.ground(*P["tera"], .01) + .016)
        if sc.get("tera") and q and 150 < q[0] < W - 150 and not any("蚶満寺" in f["text"] for f in c.active("big")) and clear(c, (q[0], q[1] - 40)):
            tx(d, (q[0], q[1] - 40), "蚶満寺", 50, WHITE, s["names"])
    if s["hgt"] > .01:                                           # 島の高さ
        x, y = sc.get("isle", (-.2173, .0887))
        top, base = w.ground(x, y, .004), max(lev, .0018)
        b, e = cam.px(x, y, base), cam.px(x, y, top)
        if b and e:
            X = b[0] + sc.get("dx", 260)
            d.line([(X, b[1]), (X, b[1] + (e[1] - b[1]) * cl(s["hgt"]))], fill=A(YEL), width=9)
            for yy in (b[1], e[1]):
                d.line([(X - 26, yy), (X + 26, yy)], fill=A(YEL), width=6)
            tag(d, (X + 60 + 28 * len(sc.get("htext", "約14m")), (b[1] + e[1]) / 2), sc.get("htext", "約14m"), 56, YEL, cl(s["hgt"] * 2 - 1))
    if s["hill"] > .01:
        tag(d, (960, 250), "谷のまわりにも、同じような丘", 54, YEL, s["hill"])
    end(img, c, sc.get("src", "") + (PAST + "。松と舟は見本の絵" if max(s["old"], s["mud"]) > .01 else GSI + "。松は見本の絵"))
