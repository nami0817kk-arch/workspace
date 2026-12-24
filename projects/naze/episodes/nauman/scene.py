"""ナウマンゾウの回の絵(地図・森・写真・部品)。seto 瀬戸内海の立体／japan 日本の地図と点／photo 写真／forest 森とゾウ。
年代の帯や炭素などの図は nfig.py。ゾウの絵は、2025 年の DNA の論文の復元画(府高航平、CC BY 4.0)を切り抜いた物。"""
import math
import sys
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "tottori"), str(D.parent / "iide")]   # 図の部品(base)は飯豊山、tfig は鳥取の回の物
for _m in ("base", "tfig", "nfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
import tfig  # noqa: E402
from base import A, H, RED, W, WHITE, YEL, cl, paste, rgb, tag, tx  # noqa: E402
from naze import kit  # noqa: E402
from naze import stage as sg  # noqa: E402
from naze import worldmap as wm  # noqa: E402
from naze.kit import state  # noqa: E402

ART = "ゾウの絵：府高航平（CC BY 4.0）を加工"
JCRED = "点の数と位置は、しくみを見せる概念図。海岸線は今の物。地図: NASA Blue Marble"


# ---- 部品 ------------------------------------------------------------------------------------------------
@lru_cache(maxsize=96)
def sprite(name, h, flip=False, col=None, dark=1.0):
    """assets の絵を高さ h に。col があれば影絵をその色で塗る(上を明るく)。"""
    im = Image.open(D / "assets" / f"{name}.png").convert("RGBA")
    im = im.resize((max(1, int(im.width * h / im.height)), int(h)), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32).copy()
    if col:
        a[..., :3] = np.clip(np.array(col, np.float32) * np.linspace(1.35, .75, a.shape[0], dtype=np.float32)[:, None, None], 0, 255)
    a[..., :3] *= dark
    im = Image.fromarray(a.astype(np.uint8), "RGBA")
    return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im


def put(img, name, x, y, h, a=1.0, **kw):
    """足もとの真ん中を (x, y) に置く。"""
    if a > .02 and h >= 2:
        s = sprite(name, int(h), **kw)
        paste(img, s, x - s.width / 2, y - s.height, a)


def pulse(c, sp=3.0):
    return .5 + .5 * math.sin((c.seg["start"] + c.t) * sp)


def bone(d, x, y, ln, u, col, a=1.0, w=26):
    dx, dy = math.cos(u) * ln / 2, math.sin(u) * ln / 2
    d.line([(x - dx, y - dy), (x + dx, y + dy)], fill=A(col, a), width=w)
    for q in (-1, 1):
        for e in (-1, 1):
            xx, yy = x + q * dx - e * math.sin(u) * w * .5, y + q * dy + e * math.cos(u) * w * .5
            r = w * .62
            d.ellipse([xx - r, yy - r, xx + r, yy + r], fill=A(col, a))


# ---- 写真 ------------------------------------------------------------------------------------------------
PIC = {}


def draw_photo(img, t, c):
    n = c.seg["scene"]["pic"]
    s = state(c, dict(z=1.0, x=.5, y=.5, dim=0., name=0.))
    if n not in PIC:
        a = np.asarray(Image.open(D / "assets" / f"{n}.jpg").convert("RGB"))
        k = max(W / a.shape[1], H / a.shape[0]) * 1.02
        PIC[n] = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    a = PIC[n]
    z = s["z"] * (1 + .008 * min(t, 16))
    x0, y0 = (a.shape[1] - W / z) * s["x"], (a.shape[0] - H / z) * s["y"]
    f = cv2.warpAffine(a, np.float32([[1 / z, 0, x0], [0, 1 / z, y0]]), (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REFLECT)
    img.paste(Image.fromarray(sg.grade((f * (1 - .55 * s["dim"])).astype(np.uint8), .3)), (0, 0))
    if s["name"] > .02:
        tag(ImageDraw.Draw(img, "RGBA"), (400, 170), "ナウマンゾウ", 60, YEL, s["name"])
    tfig.base_end(img, c, c.st.media.credit(f"assets/{n}.jpg"))


# ---- 瀬戸内海 --------------------------------------------------------------------------------------------
def draw_seto(img, t, c):
    ar = c.st.ep["areas"]["seto"]
    g, _ = kit._area(tuple(ar["box"]), ())
    top = max(float(np.percentile(g.e, 99.8)), 20.0)
    s = state(c, dict(kit.MAP0, x=133.10, y=34.22, w=62.0, ex=95 / top, sea=0., zoom=0., bone=0., elep=0., glow=0.))
    s["w"], s["L"] = 62 - 26 * s["zoom"] - .10 * min(t, 14), s["sea"]
    s["x"], s["y"] = g.geo(s["x"], s["y"])
    key = ("seto", id(c.seg), round(c.t * 30))
    a, v = c.st.cache_get(key, lambda: kit.relief(g, s, c.seg["start"] + t, [], {}))
    c.view = v
    img.paste(Image.fromarray(sg.grade(a, .28)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x, y = v.px(133.13, 34.24)
    if s["bone"] > .01:                                         # 網と骨
        k = cl(s["bone"])
        r = 34 + 14 * pulse(c)
        d.ellipse([x - r, y - r * .6, x + r, y + r * .6], outline=A(YEL, k), width=5)
        d.line([(x, y), (x, y - 150 * k)], fill=A(WHITE, k * .9), width=4)
        d.ellipse([x - 92, y - 150 * k - 118, x + 92, y - 150 * k + 30], fill=A((20, 30, 40), .55 * k), outline=A(WHITE, k), width=4)
        bone(d, x, y - 150 * k - 44, 104, -.35, (240, 226, 192), k, 26)
    if s["elep"] > .01:
        for i, (xx, yy, h) in enumerate(((1130, 560, 120), (1620, 640, 170), (1330, 800, 250))):
            put(img, "ele", xx - t * 6, yy, h, cl(s["elep"] * 1.6 - i * .3))
    if s["glow"] > .01:
        d = ImageDraw.Draw(img, "RGBA")
        for i in range(3):
            r = (c.t * 90 + i * 130) % 390
            d.ellipse([x - r, y - r * .6, x + r, y + r * .6], outline=A(YEL, s["glow"] * (1 - r / 390)), width=4)
    tfig.base_end(img, c, "標高・空中写真: 国土地理院。海の底の深さ: Terrain Tiles" + ("。" + ART if s["elep"] > .01 else ""))


# ---- 日本の地図 ------------------------------------------------------------------------------------------
@lru_cache(maxsize=1)
def jbase():
    """地図の下地・画面の位置に直す関数・陸の面。"""
    g, _ = kit._area((122, 24, 146, 46), ())
    s = dict(kit.MAP0, w=2040.0, ex=90 / 2600, dim=.35)
    s["x"], s["y"] = g.geo(134.55, 38.0)
    a, v = kit.relief(g, s, 0, [], {})
    m = np.zeros((H, W), np.uint8)
    for k, rs in wm.provinces().items():
        if k.startswith("JPN:"):
            for r in rs:
                if len(r) > 25 and min(p[1] for p in r) > 30:
                    cv2.fillPoly(m, [np.int32([v.px(*p) for p in r])], 1)
    k = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.2)[..., None]
    a = a.astype(np.float32) * (.62 + .55 * k) + k * np.array([12, 16, 6], np.float32)
    return np.clip(a, 0, 255).astype(np.uint8), v, m


REG = dict(kyushu=(130.8, 32.5), chugoku=(132.8, 34.8), kinki=(135.7, 34.6), chubu=(137.9, 36.0), kanto=(139.7, 36.0), tohoku=(140.7, 39.2), hokkaido=(142.8, 43.3), shikoku=(133.6, 33.7))
WT = dict(kyushu=1., chugoku=.12, kinki=.3, chubu=1., kanto=.9, tohoku=.12, hokkaido=0., shikoku=.25)   # 論文にある地方ごとの多い少ないだけ


@lru_cache(maxsize=4)
def spots(n, kind):
    """陸の上に散らした点。遺跡(site)は九州・中部・関東に多く、東北・中国に少なくする。1 つずつの位置は実際の場所ではない。"""
    _, v, m = jbase()
    rng = np.random.default_rng(7 if kind == "ele" else 11)
    ys, xs = np.where(cv2.erode(m, np.ones((5, 5), np.uint8)) > 0)
    cen = {k: v.px(*p) for k, p in REG.items()}
    out = []
    while len(out) < n:
        i = rng.integers(len(xs))
        x, y = float(xs[i]), float(ys[i])
        r = min(cen, key=lambda k: (cen[k][0] - x) ** 2 + (cen[k][1] - y) ** 2)
        if (kind != "site" or rng.random() < WT[r]) and all((x - p) ** 2 + (y - q) ** 2 > (11 if n > 200 else 16) ** 2 for p, q in out):
            out.append((x, y))
    return out


@lru_cache(maxsize=1)
def woods():
    n = kit._vnoise(H, W, 90, 90, 31) + kit._vnoise(H, W, 30, 30, 32) * .5
    return (n - n.min()) / (n.max() - n.min())


@lru_cache(maxsize=1)
def coast():
    cs, _ = cv2.findContours(cv2.dilate(jbase()[2], np.ones((13, 13), np.uint8)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    return [[(int(p[0][0]), int(p[0][1])) for p in q[::4]] for q in cs if len(q) > 90]


JP0 = dict(dots=0., glow=0., site=0., one=0., ash=0., lab=0., aomori=0., shimane=0., gap=0., move=-1., elep=1., sea=0., hokk=0., south=0., kanto=0.)


@rgb
def draw_japan(img, t, c):
    s = state(c, JP0)
    a, v, m = jbase()
    a = a.astype(np.float32)
    wood_on = c.seg["scene"]["st"].get("move") is not None or s["move"] > -.98
    wa = cl(s["move"] + 1) if c.seg["scene"]["st"].get("move") is None else 1.0
    if wood_on:                                                 # 森: 寒いほど、せまく切れ切れに
        n = woods()
        yy = np.arange(H, dtype=np.float32)[:, None] / H
        k = np.clip((n + (yy - .5) * .5 - (.22 + .42 * cl(s["move"], 0, 1.2))) * 9, 0, 1) * m * wa
        dry = ((1 - k) * m * wa * .42)[..., None]                # 森でない所は、寒い草地の色
        a = a * (1 - dry) + np.array([190, 192, 172], np.float32) * dry
        a = a * (1 - .74 * k[..., None]) + np.array([40, 140, 52], np.float32) * (.74 * k)[..., None] * (1 + .25 * (n[..., None] - .5))
    if s["ash"] > .01:                                          # 火山灰: 鹿児島から北東へ
        x0, y0 = v.px(130.66, 31.67)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        r = np.sqrt((xx - x0) ** 2 * .55 + (yy - y0 + (xx - x0) * .55) ** 2 * 1.3)
        k = np.clip((s["ash"] * 1300 - r) / 200, 0, 1) * (.72 + .2 * tfig.tex((1, 1, 1), 9, 60, .5)[..., 0]) * .72
        a = a * (1 - k[..., None]) + np.array([196, 190, 184], np.float32) * k[..., None]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for rs in coast() if s["sea"] > .01 else []:                 # まわりは海
        for i in range(3):
            d.line(rs + rs[:1], fill=A((150, 215, 255), cl(s["sea"]) * (.55 - .15 * i) * (.6 + .4 * math.sin(t * 2 - i))), width=3 + i * 7)
    P, Q = spots(300, "ele"), spots(100, "site")
    for i, (x, y) in enumerate(P):
        k = cl(s["dots"] * len(P) - i)
        if k > .02:
            r = 6 + 2.4 * s["glow"] * (.5 + .5 * math.sin(t * 3 + i))
            d.ellipse([x - r, y - r, x + r, y + r], fill=A(YEL, .9 * k), outline=A((90, 60, 0), k), width=1)
    for i, (x, y) in enumerate(Q):
        k = cl(s["site"] * len(Q) - i)
        if k > .02:
            d.polygon([(x, y - 11), (x + 10, y + 8), (x - 10, y + 8)], fill=A(RED, .92 * k), outline=A(WHITE, k))
    if s["one"] > .01:
        x, y = v.px(138.2, 36.8)
        r = 40 + 10 * pulse(c)
        d.ellipse([x - r, y - r, x + r, y + r], outline=A(RED, s["one"]), width=8)
        tag(d, (x + 190, y - 70), "野尻湖", 40, WHITE, s["one"])
    for k_, ll, rr in (("south", (131.0, 32.6), 120), ("kanto", (138.6, 35.9), 150), ("hokk", (142.9, 43.3), 190)):
        if s[k_] > .01:
            x, y = v.px(*ll)
            r = rr + 6 * math.sin(t * 3)
            d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=A(RED if k_ != "hokk" else YEL, cl(s[k_]) * .13), outline=A(RED if k_ != "hokk" else YEL, cl(s[k_])), width=7)
    for k_, ll, name, dx, dy in (("aomori", (141.2, 41.0), "青森のゾウ", 230, -30), ("shimane", (132.9, 35.7), "島根のゾウ", -210, -90)):
        k = cl(s[k_])
        if k > .01:
            x, y = v.px(*ll)
            put(img, "ele", x, y + 34, 130, k)
            d = ImageDraw.Draw(img, "RGBA")
            tag(d, (x + dx, y + dy), name, 40, YEL, k)
    if s["lab"] > .01:
        for i, (ll, name, dx, dy) in enumerate((((141.2, 41.3), "青森", 110, 0), ((133.0, 36.2), "島根", -90, -40), ((133.1, 34.2), "瀬戸内海", -190, 40))):
            k = cl(s["lab"] * 2 - i * .4)
            x, y = v.px(*ll)
            r = 13 + 3 * math.sin(t * 3 + i)
            d.ellipse([x - r, y - r, x + r, y + r], fill=A(YEL, k), outline=A(WHITE, k), width=3)
            tx(d, (x + dx, y + dy), name, 38, WHITE, k)
    if s["gap"] > .01:
        r = 26 * cl(s["gap"])
        for p, q in ((v.px(138.6, 35.9), v.px(141.2, 40.8)), (v.px(131.0, 32.6), v.px(132.9, 35.4))):
            x, y = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
            for e in (-1, 1):
                d.line([(x - r, y - r * e), (x + r, y + r * e)], fill=A(WHITE, cl(s["gap"])), width=9)
    if wood_on and s["elep"] > .01:                              # 森の中のゾウの数
        for i, ll in enumerate(((142.8, 43.4), (140.8, 39.3), (133.6, 33.6), (135.9, 35.0), (131.2, 32.6), (140.0, 36.4), (133.2, 34.9), (138.0, 36.1))):
            x, y = v.px(*ll)
            put(img, "ele", x + 10 * math.sin(t * .5 + i), y + 24, 78, cl(s["elep"] * 8 - i) * wa)
    d = ImageDraw.Draw(img, "RGBA")
    leg = ([("▲ 人の遺跡", RED, s["site"])] if s["site"] > .05 else []) + ([("● ゾウの化石", YEL, s["dots"])] if s["site"] > .05 and s["dots"] > .05 else [])
    leg += [("緑：ゾウのすめる森（イメージ）", (150, 230, 150), wa)] if wood_on else []
    for i, (n, col, k) in enumerate(leg):
        tx(d, (1860, 740 + i * 52), n, 34, col, cl(k * 3), anchor="rm")
    tfig.end(img, c, JCRED + ("。" + ART if s["aomori"] + s["shimane"] > .02 or wood_on else ""))


# ---- 森とゾウ --------------------------------------------------------------------------------------------
GY = 800                                                         # 地面の y


@lru_cache(maxsize=2)
def wood(warm):
    """森の背景。warm 1 は葉の落ちる木と針葉樹、0 は雪と針葉樹。"""
    rng = np.random.default_rng(5)
    im = Image.fromarray(tfig.sky(0 if warm else 1).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    for j, (y0, amp, col) in enumerate(((470, 90, (120, 150, 160)), (560, 60, (98, 132, 126) if warm else (150, 164, 174)))):
        p = [(x, y0 - amp * (math.sin(x / 260 + j * 2) + .5 * math.sin(x / 97 + j))) for x in range(-20, W + 40, 20)]
        d.polygon(p + [(W + 40, H), (-20, H)], fill=col + (255,))
    for layer, (yb, hs, k, n) in enumerate(((640, 170, .62, 46), (715, 270, .8, 30), (GY - 5, 400, 1.0, 15))):
        for i in range(n):
            x = (i + rng.uniform(.1, .9)) * (W + 200) / n - 100
            h, y, leaf = hs * rng.uniform(.75, 1.2), yb + rng.uniform(-8, 14), rng.random() < (.55 if warm else 0)
            if layer == 2 and 420 < x < 1500:
                continue
            if leaf:
                d.rectangle([x - h * .03, y - h * .5, x + h * .03, y], fill=tuple(int(v * k) for v in (98, 76, 58)) + (255,))
                for _ in range(26):
                    bx, by, br = x + rng.normal(0, h * .15), y - h * rng.uniform(.42, .92), h * rng.uniform(.07, .14)
                    g = rng.uniform(.8, 1.25) * (1.1 - (by - (y - h)) / h * .4)
                    col = np.array(((104, 146, 58), (150, 158, 60), (126, 152, 70))[rng.integers(3)]) * k * g
                    d.ellipse([bx - br, by - br * .85, bx + br, by + br * .85], fill=tuple(int(cl(v, 0, 255)) for v in col) + (255,))
            else:
                d.rectangle([x - h * .02, y - h * .15, x + h * .02, y], fill=(70, 54, 44, 255))
                for q in range(9):
                    u = q / 9
                    ww, yy = h * .19 * (1 - u) + 4, y - h * (.1 + .9 * u)
                    col = np.array((44, 92, 66)) * k * (.85 + .5 * u)
                    d.polygon([(x - ww, yy), (x, yy - h * .2), (x + ww, yy)], fill=tuple(int(cl(v, 0, 255)) for v in col) + (255,))
                    if not warm:
                        d.polygon([(x - ww * .8, yy - 3), (x, yy - h * .19), (x + ww * .25, yy - h * .05)], fill=(232, 238, 244, 220))
        im = Image.blend(im, Image.new("RGB", im.size, (206, 218, 216) if warm else (214, 222, 230)), (.22, .12, 0)[layer])
        d = ImageDraw.Draw(im, "RGBA")
    a = np.asarray(im).astype(np.float32)
    gr = tfig.tex((112, 134, 62) if warm else (226, 232, 238), 6, 14, .28 if warm else .06)
    k = np.clip((np.arange(H, dtype=np.float32) - (GY - 26)) / 14, 0, 1)[:, None, None]
    return a * (1 - k) + gr * k * np.linspace(1.1, .7, H, dtype=np.float32)[:, None, None]


@lru_cache(maxsize=2)
def tufts(warm):
    """手前の草(ゾウの足もとをかくす)。"""
    rng = np.random.default_rng(8)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(1500):
        x, y, h, g = rng.uniform(0, W), GY + rng.uniform(4, 34), rng.uniform(16, 44), rng.uniform(.65, 1.15)
        d.line([(x, y), (x + rng.normal(0, 8), y - h)], fill=tuple(int(cl(v * g, 0, 255)) for v in ((104, 132, 54) if warm else (214, 220, 224))) + (255,), width=3)
    return im


FO0 = dict(warm=1., elep=0., man=0., deer=0., snow=0., lucky=0., walk=0., trees=0.)


@rgb
def draw_forest(img, t, c):
    s = state(c, FO0)
    w = cl(s["warm"])
    a = wood(1) * w + wood(0) * (1 - w) if 0.01 < w < .99 else wood(1 if w > .5 else 0)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    wx = -110 * s["walk"] - t * 9
    for i, x, h, dk in ((2, 520, 300, .88), (1, 1560, 340, .94), (0, 1010, 465, 1.0)):
        k = cl(s["elep"] * 1.6 - i * .75)
        put(img, "ele", x + wx * (h / 465), GY + 16 - (465 - h) * .2 + 2.5 * math.sin(t * 2.1 + i * 2), h, k, dark=dk)
    d = ImageDraw.Draw(img, "RGBA")
    if s["lucky"] > .01:
        d.ellipse([1010 + wx - 370, GY - 490, 1010 + wx + 370, GY + 40], outline=A(YEL, s["lucky"]), width=7)
    for i in range(int(math.ceil(s["man"] * 4 - .01))):
        x, k = 330 - i * 82 + t * 6, cl(s["man"] * 4 - i)
        put(img, "man", x, GY + 14, 200, k, col=(66, 48, 40))
        d = ImageDraw.Draw(img, "RGBA")
        d.line([(x + 44, GY - 225), (x + 66, GY + 6)], fill=A((92, 66, 40), k), width=6)
    if s["deer"] > .01:
        h = 440 + 80 * cl(s["deer"] - 1)
        put(img, "deer", 1080 - t * 6, GY + 14, h, cl(s["deer"]), col=(110, 78, 52))
        if s["deer"] > 1.05:
            tx(ImageDraw.Draw(img, "RGBA"), (1240 - t * 6, GY - h * .9), "手のひらのような角", 40, YEL, cl(s["deer"] - 1), anchor="lm")
    im = tufts(1 if w > .5 else 0)
    img.paste(im, (0, 0), im)
    d = ImageDraw.Draw(img, "RGBA")
    if s["trees"] > .01:
        tag(d, (240, 330), "葉の落ちる木", 40, (190, 230, 130), s["trees"])
        tag(d, (1660, 330), "葉のとがった木", 40, (150, 220, 190), s["trees"])
    k = max(s["snow"], (.35 - w) / .35)
    if k > .01:
        T = c.seg["start"] + t
        for i, (x, y, r, v) in enumerate(np.random.default_rng(3).uniform((0, 0, 2, 90), (W, H, 6, 190), (220, 4))):
            yy, xx = (y + T * v) % 860, (x + 40 * math.sin(T + i)) % W
            d.ellipse([xx - r, yy - r, xx + r, yy + r], fill=A(WHITE, .85 * k))
    tfig.end(img, c, "概念図。" + ART + ("・シカの影絵：Zimices（CC BY 3.0）" if s["deer"] > .01 else ""))


from nfig import draw_carbon, draw_climate, draw_hokkaido, draw_nojiri, draw_road, draw_sieve, draw_suspect, draw_timeline, draw_tool, draw_tree  # noqa: E402,F401
