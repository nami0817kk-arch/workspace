"""琵琶湖の回の絵(地図・部品・岸辺)。bmap 立体の地図と昔の湖／shore 岸辺／ash 火山灰の層／world 世界の古い湖。断面などの図は bfig.py。
昔の湖の形は、論文の「どのあたりにあったか」から置いた目安。"""
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "tottori"), str(D.parent / "iide")]   # 図の部品(base)は飯豊山、tfig は鳥取の回の物
for _m in ("base", "tfig", "bfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
import tfig  # noqa: E402
from base import A, H, RED, W, WHITE, YEL, arrow, cl, paste, rgb, tag, tx  # noqa: E402
from naze import kit  # noqa: E402
from naze import stage as sg  # noqa: E402
from naze import worldmap as wm  # noqa: E402

STEG = "ゾウの影絵：Zimices（CC BY-SA 3.0）"
SHAPE = "昔の湖の形と場所は目安"
LAKE = (44, 128, 226)


class St(dict):
    def __missing__(self, k):
        return 0.0


def S(c, **base):
    """場面の状態。書いていない名前は 0 から始まる。"""
    z = {k: 0.0 for f in c.seg["fx"] if f["k"] == "m" for k in f["st"]}
    return St(kit.state(c, {**z, **base}))


def pen(img):
    return ImageDraw.Draw(img, "RGBA")


def pulse(c, sp=3.0):
    return .5 + .5 * math.sin((c.seg["start"] + c.t) * sp)


@lru_cache(maxsize=96)
def sprite(name, h, flip=False, col=(60, 50, 44)):
    im = Image.open(D / "assets" / f"{name}.png").convert("RGBA")
    im = im.resize((max(1, int(im.width * h / im.height)), int(h)), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32).copy()
    a[..., :3] = np.clip(np.array(col, np.float32) * np.linspace(1.3, .78, a.shape[0], dtype=np.float32)[:, None, None], 0, 255)
    im = Image.fromarray(a.astype(np.uint8), "RGBA")
    return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im


def put(img, name, x, y, h, a=1.0, **kw):
    """足もとの真ん中を (x, y) に置く。"""
    if a > .02 and h >= 2:
        s = sprite(name, int(h), **kw)
        paste(img, s, x - s.width / 2, y - s.height, a)


# ---- 地図 ------------------------------------------------------------------------------------------------
def _blob(lo, la, rx, ry, seed, rot=0.0):
    """目安の湖の輪郭(km)。"""
    rng = np.random.default_rng(seed)
    p = rng.uniform(0, 6.28, 4)
    out = []
    for i in range(72):
        u = i / 72 * 2 * math.pi
        k = 1 + .13 * math.sin(2 * u + p[0]) + .09 * math.sin(3 * u + p[1]) + .06 * math.sin(5 * u + p[2])
        x, y = rx * k * math.cos(u), ry * k * math.sin(u)
        x, y = x * math.cos(rot) - y * math.sin(rot), x * math.sin(rot) + y * math.cos(rot)
        out.append((round(lo + x / 91.3, 5), round(la + y / 110.95, 5)))
    return out


NOW = [tuple(p) for p in json.loads((D / "lake.json").read_text(encoding="utf-8"))]
M_ = dict(now=dict(ring=NOW, color=LAKE),
          l1=dict(ring=_blob(136.225, 34.775, 4.6, 3.2, 1, .2), color=LAKE),
          l2=dict(ring=_blob(136.165, 34.88, 7.5, 13.5, 2, -.1), color=LAKE),
          l3a=dict(ring=_blob(136.13, 35.02, 3.2, 2.2, 3), color=LAKE), l3b=dict(ring=_blob(136.23, 35.05, 2.6, 2.0, 4), color=LAKE), l3c=dict(ring=_blob(136.19, 34.985, 1.9, 1.5, 5), color=LAKE),
          l4=dict(ring=_blob(135.965, 35.075, 3.0, 4.6, 6, -.3), color=LAKE), l5=dict(ring=_blob(136.045, 35.21, 6.5, 8.0, 7, -.5), color=LAKE))
AREAS = dict(big=dict(box=(135.55, 34.5, 136.65, 35.65), masks=M_), wide=dict(box=(134.3, 33.4, 138.3, 36.2)))
# 見る場所: 使う地図、(経度, 緯度, 幅 km) を zoom 0 と 1 で
VIEW = dict(iga=("big", (136.115, 34.98, 96), (136.21, 34.785, 30)), koka=("big", (136.15, 34.93, 70), (136.15, 34.89, 48)), koto=("big", (136.12, 35.02, 66), (136.12, 35.05, 46)),
            lake=("big", (136.10, 35.22, 92), (136.07, 35.20, 72)), all=("big", (136.10, 35.03, 98), (136.10, 35.03, 90)), wide=("wide", (136.3, 34.75, 330), (136.2, 34.9, 200)))
OYA, KOKA, KOTO, LAKEC = (136.225, 34.775), (136.165, 34.95), (136.17, 35.02), (136.08, 35.25)
PINS = [(OYA, "1 伊賀"), (KOKA, "2 甲賀"), (KOTO, "3 湖東"), (LAKEC, "4 いまの湖")]
RIV = [[(136.0, 35.05), (136.15, 34.95), (136.2, 34.78), (136.42, 34.72), (136.62, 34.55), (136.75, 34.35)],                      # 伊勢湾へ
       [(137.6, 35.75), (137.0, 35.5), (136.5, 35.2), (136.15, 35.05), (135.9, 34.9), (135.75, 34.75), (135.5, 34.45), (135.0, 34.15), (134.85, 33.8)],   # 中部の山から紀伊水道へ
       [(135.95, 35.1), (135.9, 34.97), (135.8, 34.9), (135.6, 34.8), (135.4, 34.66)]]                                            # いま: 京都から大阪湾へ


def _line(img, v, pts, k, col, t, w=16):
    """地図の上の道すじ(k まで)と、流れていく光の粒。"""
    p = [v.px(*q) for q in pts]
    seg = [math.dist(a, b) for a, b in zip(p, p[1:])]
    L_ = sum(seg)

    def at(s):
        for a, b, n in zip(p, p[1:], seg):
            if s <= n:
                return a[0] + (b[0] - a[0]) * s / n, a[1] + (b[1] - a[1]) * s / n
            s -= n
        return p[-1]
    n = max(2, int(60 * cl(k)))
    q = [at(L_ * cl(k) * i / (n - 1)) for i in range(n)]
    d = pen(img)
    d.line(q, fill=A((10, 30, 60), .55), width=w + 8, joint="curve")
    d.line(q, fill=A(col, .95), width=w, joint="curve")
    for i in range(9):
        x, y = at(L_ * cl(k) * ((t * .16 + i / 9) % 1))
        d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=A(WHITE, .9))
    if k > .97:
        sg.arrow_head(d, q[-6], q[-1], A(col), 46)


def _jp(img, c, s, t):
    """約 400 万年前の、大陸とつながった形(目安)。"""
    g, _ = kit._area((122, 24, 146, 46), ())
    ss = dict(kit.MAP0, w=2040.0 - 6 * min(t, 12), ex=90 / 2600, dim=.15)
    ss["x"], ss["y"] = g.geo(134.55, 38.0)
    a, v = c.st.cache_get(("jp", round(t * 15)), lambda: kit.relief(g, ss, 0, [], {}))
    img.paste(Image.fromarray(sg.grade(a, .25)), (0, 0))
    k = cl(s["pen"])
    if k > .01:
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).polygon([v.px(*p) for p in ((126.4, 34.6), (128.0, 35.0), (129.4, 35.6), (130.6, 35.0), (132.2, 35.6), (134.0, 35.7), (135.2, 35.8), (135.4, 34.5), (133.0, 33.0), (131.6, 31.2), (130.2, 30.6), (128.6, 31.6), (127.0, 32.8), (125.6, 33.6))], fill=255)
        m = np.asarray(m.resize((W // 4, H // 4)).resize((W, H), Image.BICUBIC)).astype(np.float32) / 255
        n = kit._vnoise(H, W, 40, 40, 9)
        m = np.clip((m + n * .10 - .45) * 6, 0, 1) * k * .85
        b = np.asarray(img)[..., :3].astype(np.float32)
        m = m * np.clip((b[..., 2] - b[..., 0] - 8) / 20, .12, 1)      # いまの陸は、そのまま見せる
        b = b * (1 - m[..., None]) + np.array([112, 136, 78], np.float32) * (1 + .12 * n[..., None]) * m[..., None]
        img.paste(Image.fromarray(b.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    x, y = v.px(*OYA)
    d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=A(YEL), outline=A(WHITE), width=3)
    tx(d, (x + 26, y + 34), "伊賀の湖", 36, YEL, anchor="lm")
    if s["walk"] > .02:
        p, q = v.px(127.8, 34.0), v.px(135.6, 34.7)
        for i in range(4):
            u = cl(s["walk"] * 1.3 - i * .18) * .92
            put(img, "steg", p[0] + (q[0] - p[0]) * u - i * 30, p[1] + (q[1] - p[1]) * u - 26 * math.sin(u * 3) + 14, 74, cl(s["walk"] * 4 - i), flip=True)
    tfig.base_end(img, c, "陸の形は目安。地図: NASA Blue Marble" + ("。" + STEG if s["walk"] > .02 else ""))


def draw_bmap(img, t, c):
    sc = c.seg["scene"]
    s = S(c)
    if sc["view"] == "jp":
        return _jp(img, c, s, t)
    area, v0, v1 = VIEW[sc["view"]]
    ar = AREAS[area]
    ms = ar.get("masks", {})
    g, _ = kit._area(tuple(ar["box"]), tuple((k, tuple(map(tuple, m["ring"]))) for k, m in ms.items()))
    z = cl(s["zoom"])
    top = float(np.percentile(g.e, 99.5))
    lon, lat = v0[0] + (v1[0] - v0[0]) * z, v0[1] + (v1[1] - v0[1]) * z
    w = math.exp(math.log(v0[2]) * (1 - z) + math.log(v1[2]) * z) * (1 - .004 * min(t, 14))
    hi = {f"hi_{k}": 0.0 for k in ms}
    for k in ("l1", "l2", "l4", "l5", "now"):
        if "hi_" + k in hi:
            hi["hi_" + k] = cl(s[k]) * .95
    for k in ("l3a", "l3b", "l3c"):
        if "hi_" + k in hi:
            hi["hi_" + k] = cl(s["l3"]) * .95
    q = dict(kit.MAP0, w=w, ex=(110 if area != "wide" else 70) / top * (96 / w) ** .5, dim=.12 if area != "wide" else .2, **hi)
    q["x"], q["y"] = g.geo(lon, lat)
    # 立体の下地は重い(1 枚 1 秒)。動いている間は 1 秒に 10 枚、止まっている間は 2 枚だけ描き、あいだは寄り引きを合わせて使い回す
    busy = any(f["k"] == "m" and 0 <= c.t - c.when(f) < f.get("d", 1.4) + .1 for f in c.seg["fx"])
    key = ("bmap", id(c.seg), int(t * 10) / 10 if busy else int(t * 2) / 2)

    def base():
        a_, _v = kit.relief(g, q, c.seg["start"] + t, list(ms), {k: m["color"] for k, m in ms.items()})
        return sg.grade(a_, .26), q["x"], q["y"], q["w"]
    a, qx, qy, qw = c.st.cache_get(key, base)
    v = kit.View(g, q)
    c.view = v
    z_ = qw / q["w"]
    ox, oy = W / 2 + (qx - q["x"]) * v.k, H * .47 - (qy - q["y"]) * v.k * v.cos
    a = cv2.warpAffine(a, np.float32([[z_, 0, ox - W / 2 * z_], [0, z_, oy - H * .47 * z_]]), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    img.paste(Image.fromarray(a), (0, 0))
    d = pen(img)
    old = max(s[k] for k in ("l1", "l2", "l3", "l4", "l5")) > .02

    def outline(name, k, col=WHITE, w=5):
        if k > .02:
            r = [v.px(*p) for p in M_[name]["ring"]]
            d.line(r + r[:1], fill=A(col, cl(k)), width=w, joint="curve")
    for n in ("l1", "l2", "l4", "l5"):
        outline(n, s[n] * .75)
    for n in ("l3a", "l3b", "l3c"):
        outline(n, s["l3"] * .75, w=4)
    if s["ring"] > .02:
        outline({1: "l1", 2: "l2", 4: "l4"}[max(1, min(4, round(s["ring"])))] if round(s["ring"]) != 3 else "l2", .55 + .45 * pulse(c, 4), YEL, 9)
    if s["wave"] > .02:
        x, y = v.px(*OYA)
        for i in range(3):
            r = (t * 60 + i * 110) % 330
            d.ellipse([x - r, y - r * .6, x + r, y + r * .6], outline=A(WHITE, s["wave"] * .7 * (1 - r / 330)), width=4)
    if s["grow"] > .02:
        for p, q_ in (((136.10, 35.31), (136.105, 35.42)), ((136.17, 35.27), (136.28, 35.29))):
            a_, b_ = v.px(*p), v.px(*q_)
            arrow(d, a_, (a_[0] + (b_[0] - a_[0]) * cl(s["grow"]), a_[1] + (b_[1] - a_[1]) * cl(s["grow"])), YEL, 16, 1, 50)
    for k, i, col in (("riv", 0, (96, 190, 255)), ("riv2", 1, (96, 190, 255)), ("riv3", 2, (255, 196, 90))):
        if s[k] > .02:
            pts = RIV[i] if sc["view"] != "koto" else [p for p in RIV[1] if 135.8 < p[0] < 136.6]
            if k == "riv2" and s[k] <= 1.02 and sc["view"] == "wide":
                _line(img, v, pts, s[k] * .62, col, t)
            else:
                _line(img, v, pts, s[k] - 1 + .62 if k == "riv2" and sc["view"] == "wide" and s[k] < 1.38 else 1 if s[k] > 1 else s[k], col, t, 16 if sc["view"] == "wide" else 26)
    d = pen(img)
    if sc["view"] == "wide":
        for n, ll, k in (("伊勢湾", (136.78, 34.62), max(s["riv"], s["src"])), ("大阪湾", (135.22, 34.52), s["riv3"]), ("紀伊水道", (134.9, 33.72), s["riv2"] - 1), ("中部の山", (137.5, 35.85), s["riv2"])):
            x, y = v.px(*ll)
            tx(d, (x, y + (24 if n != "中部の山" else -30)), n, 42, WHITE, cl(k))
        x, y = v.px(136.08, 35.25)
        tx(d, (x, y - 44), "いまの琵琶湖", 34, (190, 225, 255), .9)
        if s["src"] > .02:
            x, y = v.px(136.0, 35.05)
            r = 34 + 8 * pulse(c)
            d.ellipse([x - r, y - r, x + r, y + r], outline=A(YEL, s["src"]), width=7)
            tx(d, (x - 50, y), "いちばん上流", 42, YEL, s["src"], anchor="rm")
    if s["dist"] > .02 and s["path"] < .5:                       # 2 つの場所の間の距離
        e = KOKA if sc["view"] == "koka" else LAKEC
        a_, b_ = v.px(*OYA), v.px(*e)
        k = cl(s["dist"])
        b_ = (a_[0] + (b_[0] - a_[0]) * k, a_[1] + (b_[1] - a_[1]) * k)
        d.line([a_, b_], fill=A(YEL), width=9)
        for x, y in (a_, b_):
            d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=A(YEL), outline=A(WHITE), width=3)
        if s["dist"] > 1.02:
            tx(d, ((a_[0] + b_[0]) / 2 + 40, (a_[1] + b_[1]) / 2), "まっすぐ 約55km", 40, YEL, cl(s["dist"] - 1), anchor="lm")
    if s["hill"] > .02 and s["dist"] < 1.5:
        x, y = v.px(136.13, 34.99)
        tag(d, (x + 230, y - 20), "丘と 山", 46, WHITE, s["hill"] * cl(3 - s["dist"] * 2))
    np_ = s["pins"] if s["pins"] else 0
    for i, (ll, n) in enumerate(PINS):
        k = cl(np_ - i)
        if k > .02:
            x, y = v.px(*ll)
            d.line([(x, y), (x, y - 70 * k)], fill=A(WHITE, k), width=5)
            d.ellipse([x - 12, y - 8, x + 12, y + 8], fill=A(YEL, k))
            tx(d, (x + 22, y - 74 * k), n, 40, YEL, k, anchor="lm")
    if s["path"] > .02:
        p = [v.px(*ll) for ll, _ in PINS]
        k = cl(s["path"]) * 3
        for i in range(3):
            u = cl(k - i)
            if u > .02:
                a_, b_ = p[i], p[i + 1]
                arrow(d, a_, (a_[0] + (b_[0] - a_[0]) * u, a_[1] + (b_[1] - a_[1]) * u), YEL, 11, .95, 34)
    if s["rush"] > .02:                                          # 1185 年、水が北へ
        for i in range(5):
            u = (t * .35 + i / 5) % 1
            for lo in (135.985, 136.045, 136.105):
                x, y = v.px(lo + .06 * u, 35.17 + .20 * u)
                arrow(d, (x, y + 50), (x + 6, y), WHITE, 10, s["rush"] * math.sin(u * math.pi), 36)
    if s["pit"] > .02:
        x, y = v.px(136.12, 35.37)
        for i in range(4):
            r = (150 - i * 32)
            d.ellipse([x - r, y - r * .5, x + r, y + r * .5], fill=A((8, 30, 90), .22 * cl(s["pit"])), outline=A(YEL if i == 0 else (90, 150, 230), cl(s["pit"])), width=6 if i == 0 else 3)
        tx(d, (x + 180, y - 40), "底が 沈む", 44, YEL, cl(s["pit"]), anchor="lm")
    if s["town"] > .02:
        x, y = v.px(*OYA)
        tag(d, (x, y - 120), "いまは 田んぼと町", 44, WHITE, s["town"])
    if s["clay"] > .02:
        x, y = v.px(*KOKA)
        r = 120 + 10 * pulse(c)
        d.ellipse([x - r, y - r * .6, x + r, y + r * .6], outline=A((210, 200, 170), s["clay"]), width=8)
        tag(d, (x, y - 110), "湖の底の泥", 42, (240, 230, 200), s["clay"])
    if s["q"] > .02:
        x, y = v.px(*(LAKEC if sc["view"] == "lake" else KOTO))
        tx(d, (x - 330 if sc["view"] == "all" else x - 230, y - 20), "？", 190, YEL, cl(s["q"]) * (.65 + .35 * pulse(c)), font="meiryob.ttc")
    if s["low"] > .02:
        x, y = v.px(*OYA)
        for i in range(16):
            u = (t * .3 + i / 16) % 1
            an = i * 2.4
            r = 330 * (1 - u) + 40
            xx, yy = x + r * math.cos(an), y + r * .6 * math.sin(an)
            d.ellipse([xx - 17, yy - 11, xx + 17, yy + 11], fill=A((110, 200, 255), s["low"] * math.sin(u * math.pi)), outline=A(WHITE, s["low"] * math.sin(u * math.pi)), width=2)
    cr = "標高・空中写真: 国土地理院"
    tfig.base_end(img, c, cr + ("。" + SHAPE if old else "") + ("。川の道すじは目安" if max(s["riv"], s["riv2"], s["riv3"]) > .02 else ""))


# ---- 岸辺 ------------------------------------------------------------------------------------------------
@lru_cache(maxsize=2)
def land(dusk):
    """遠い山・空・陸。水は別に描く。"""
    a = tfig.sky(1 if dusk else 0).copy()
    if dusk:
        yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
        a = np.array([70, 74, 104], np.float32) * (1 - yy) + np.array([236, 170, 120], np.float32) * yy
        a = np.broadcast_to(a, (H, W, 3)).copy()
    im = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(im)
    for y0, amp, sd, col in ((470, 120, 1, (128, 146, 160)), (520, 80, 2, (92, 118, 116)), (560, 40, 3, (70, 98, 78))):
        col = tuple(int(v * (.62 if dusk else 1)) for v in col)
        d.polygon([(x, y0 - amp * abs(math.sin(x / (270 + 60 * sd) + sd)) - 20 * math.sin(x / 70 + sd)) for x in range(-20, W + 40, 20)] + [(W + 40, H), (-20, H)], fill=col)
    return np.asarray(im).astype(np.float32)


@rgb
def draw_shore(img, t, c):
    s = S(c)
    town = c.seg["scene"]["st"].get("town", 0) or s["town"]
    dusk = cl(s["dusk"])
    a = land(0) * (1 - dusk) + land(1) * dusk if 0.01 < dusk < .99 else land(1 if dusk > .5 else 0)
    a = a.copy()
    x = np.arange(W, dtype=np.float32)
    yy = np.arange(H, dtype=np.float32)[:, None]
    ebb = s["ebb"]
    # 岸の線: 左が陸、右が水。引くと右へ下がる
    bx = 860 + 560 * ebb + 40 * np.sin(yy[:, 0] / 60) + (yy[:, 0] - 560) * -.9
    water = (yy >= 560) & (x[None] >= bx[:, None])
    shore = (yy >= 560) & ~water
    old = 860 + 40 * np.sin(yy[:, 0] / 60) + (yy[:, 0] - 560) * -.9
    bed = shore & (x[None] >= old[:, None])
    k = (.62 if dusk > .5 else 1.0)
    sand, mud, wat = tfig.tex((150, 146, 92), 3, 40, .2) * k, tfig.tex((112, 104, 92), 5, 60, .25) * k, tfig.tex((62, 124, 168), 8, 120, .22) * k
    wat = np.roll(wat, int(t * 24), axis=1)
    a = np.where(shore[..., None], sand, a)
    a = np.where(bed[..., None], mud, a)
    a = np.where(water[..., None], wat, a)
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    d = pen(img)
    ys = np.arange(560, H, 12)
    d.line([(float(bx[y]) + 8 * math.sin(t * 2 + y / 40), int(y)) for y in ys], fill=A(WHITE, .75), width=6)
    if town:
        rng = np.random.default_rng(3)
        for i in range(7):
            hx, hy = 90 + i * 100 + rng.uniform(-10, 10), 640 + (i % 3) * 46
            col = tuple(int(v * k) for v in (150, 116, 78))
            d.rectangle([hx - 44, hy - 40, hx + 44, hy], fill=col + (255,))
            d.polygon([(hx - 62, hy - 38), (hx, hy - 92), (hx + 62, hy - 38)], fill=tuple(int(v * k) for v in (104, 88, 66)) + (255,))
        for i in range(3):                                       # 舟
            bx_ = 1120 + i * 230
            by = 660 + i * 60 + (6 * math.sin(t * 2 + i) if ebb < .3 or bx_ > 860 + 560 * ebb else 0)
            d.polygon([(bx_ - 80, by - 14), (bx_ + 80, by - 14), (bx_ + 56, by + 18), (bx_ - 56, by + 18)], fill=tuple(int(v * k) for v in (96, 66, 44)) + (255,))
    if s["ebb"] > .1:
        tag(d, (1180, 470), "岸が 何十mも 沖へ", 48, YEL, cl(s["ebb"] * 2))
        arrow(d, (900, 760), (900 + 420 * cl(ebb), 760), YEL, 12, cl(ebb * 2), 44)
    if s["ele"] > .02:
        e = cl(s["ele"])
        xe = 300 + 420 * min(1, t / 5)
        if s["foot"] > .02:
            for i in range(14):
                fx, fy = 180 + i * 46, 800 - (i % 2) * 34
                if fx < xe - 60:
                    d.ellipse([fx - 21, fy - 12, fx + 21, fy + 12], fill=A((78, 74, 48), .9), outline=A((180, 176, 120), .8), width=3)
        put(img, "steg", xe, 800, 330, e, flip=True, col=(92, 82, 76))
        d = pen(img)
        for i in range(26):
            gx = 760 + i * 17 + 5 * math.sin(i * 3)
            d.line([(gx, 840), (gx + 10 * math.sin(t + i), 730 + (i * 37) % 50)], fill=(86, 128, 62, 255), width=5)
    if s["shake"] > .02:
        kx = 14 * s["shake"] * math.exp(-max(0, t - 3) * .25)
        M = np.float32([[1, 0, kx * math.sin(t * 38)], [0, 1, kx * .6 * math.sin(t * 47)]])
        img.paste(Image.fromarray(cv2.warpAffine(np.asarray(img), M, (W, H), borderMode=cv2.BORDER_REFLECT)), (0, 0))
    tfig.end(img, c, ("記録をもとにした想像図" if town else "想像図") + ("。" + STEG if s["ele"] > .02 else ""))


# ---- 火山灰 ----------------------------------------------------------------------------------------------
@rgb
def draw_ash(img, t, c):
    s = S(c)
    n, tw = s["n"], s["tower"]
    d = tfig.bg(img, (54, 66, 82))
    x0, x1 = 660 - 330 * cl(tw), 1260 - 330 * cl(tw)
    y0, y1 = 300, 850
    a = tfig.tex((128, 118, 100), 3, 60, .16)[y0:y1, int(x0):int(x1)]
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (int(x0), y0))
    d = pen(img)
    rng = np.random.default_rng(6)
    ys = np.sort(rng.uniform(y0 + 14, y1 - 14, 33))
    order = np.random.default_rng(1).permutation(33)
    for i, y in enumerate(ys):
        k = cl(n - order[i])
        if k > .02:
            d.line([(x0, y), (x0 + (x1 - x0) * k, y + 5 * math.sin(i))], fill=A((240, 236, 226), k), width=6 if order[i] else 9)
    d.rectangle([x0, y0, x1, y1], outline=A(WHITE, .6), width=3)
    if tw < .02 and n < 32:                                      # 降る灰
        for i in range(70):
            u = (t * .25 + rng.uniform()) % 1
            fx = rng.uniform(x0 - 200, x1 + 200)
            d.ellipse([fx - 4, 100 + u * 195, fx + 4, 108 + u * 195], fill=A((225, 222, 216), .8 * (1 - u * .4)))
    if n > 30 and tw < .3:
        tag(d, (1500, 560), "少なくとも 33枚", 50, YEL, cl(n - 31))
    if tw > .02:
        k = cl(tw)
        u = (y1 - y0) / 1500
        for i in range(2):                                       # スカイツリー 634m × 2
            yb = y1 - i * 634 * u
            h = 634 * u * cl(k * 2 - i)
            xt = 1180
            d.polygon([(xt - 34, yb), (xt + 34, yb), (xt + 9, yb - h * .75), (xt - 9, yb - h * .75)], fill=A((190, 206, 222), k))
            d.rectangle([xt - 22, yb - h * .62, xt + 22, yb - h * .55], fill=A((160, 180, 200), k))
            d.line([(xt, yb - h * .75), (xt, yb - h)], fill=A((190, 206, 222), k), width=7)
        tx(d, (1240, 700), "スカイツリー 634m", 38, WHITE, k, anchor="lm")
        tx(d, (1240, 470), "2つ重ねても、届かない", 38, YEL, cl(k * 2 - 1), anchor="lm")
        arrow(d, ((x0 + x1) / 2, y1 - 30), ((x0 + x1) / 2, y0 + 20), YEL, 8, k, 34)
    tfig.end(img, c, "森・吉田（2014）がまとめた値をもとにした図。層の間かくは目安")


# ---- 世界の古い湖 ----------------------------------------------------------------------------------------
OLD = [(108, 53.5), (50.5, 41.5), (60, 45), (29.5, -6.5), (34.5, -12), (33, -1), (-69.3, -15.8), (20.7, 41), (22.6, 39.6), (100.5, 51), (77.2, 42.4), (43, 38.6), (120.6, -1.9), (122.6, -3.0), (124.2, 7.9),
       (-120, 39.1), (-73.7, 61.3), (-71.5, 9.8), (-1.4, 6.5)]


@lru_cache(maxsize=1)
def globe():
    im = Image.fromarray(tfig.tex((26, 48, 78), 4, 200, .15).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for rs in wm.countries().values():
        for r in rs:
            d.polygon([wxy(*p[:2]) for p in r], fill=(92, 118, 88), outline=(74, 98, 74))
    return im


def wxy(lo, la):
    return 960 + (lo - 20) * 5.0, 560 - (la - 14) * 5.4


@rgb
def draw_world(img, t, c):
    s = S(c)
    img.paste(globe(), (0, 0))
    d = pen(img)
    for i, p in enumerate(OLD):
        k = cl(s["n"] - i)
        x, y = wxy(*p)
        r = 11 + 3 * math.sin(t * 3 + i)
        d.ellipse([x - r, y - r, x + r, y + r], fill=A((110, 205, 255), k), outline=A(WHITE, k), width=3)
    if s["jp"] > .02:
        x, y = wxy(136.1, 35.2)
        r = 26 + 9 * pulse(c, 4)
        d.ellipse([x - r, y - r, x + r, y + r], outline=A(YEL, s["jp"]), width=8)
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=A(YEL, s["jp"]))
        tag(d, (x + 40, y - 80), "琵琶湖", 48, YEL, s["jp"])
    tfig.end(img, c, "世界の古い湖の例。位置と数は目安。地図: Natural Earth")


from bfig import draw_bore, draw_bucket, draw_fish, draw_fossil, draw_lake, draw_sec, draw_snail, draw_time  # noqa: E402,F401
