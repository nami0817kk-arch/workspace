"""平安の家の回の地図。emap 米代川と十和田湖の立体の地図(川の道すじ・泥がたまった盆地・せまい谷・火砕流)。図は hfig.py。
川の道すじと盆地の範囲は build.py が標高から計算した目安。"""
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
for _m in ("base", "tfig", "hfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
import tfig  # noqa: E402
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, rgb, tag, tx  # noqa: E402,F401
from naze import kit  # noqa: E402
from naze import stage as sg  # noqa: E402

BOX = (139.95, 40.02, 141.08, 40.66)
R_ = json.loads((D / "data" / "river.json").read_text(encoding="utf-8"))
MUD, BLUE = (196, 176, 146), (70, 160, 240)
MS = ("lake", "f1", "f2", "f3", "hot")
COL = dict(lake=(34, 112, 214), f1=MUD, f2=MUD, f3=MUD, hot=(255, 92, 40))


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


@lru_cache(maxsize=1)
def grid():
    """写真は季節の境目と雪が目立つので、標高の色を重ねてならす。"""
    g, _ = kit._area(BOX, ())
    e = np.maximum(g.e, 0)
    xs = np.array([0, 60, 160, 400, 800, 1400], np.float32)
    cols = np.array([(150, 168, 108), (134, 158, 96), (88, 130, 74), (66, 110, 66), (84, 112, 82), (150, 158, 146)], np.float32)
    tone = np.stack([np.interp(e, xs, cols[:, i]) for i in range(3)], -1).astype(np.float32)
    ph = g.rgb.astype(np.float32)
    lum = np.clip(ph.mean(-1, keepdims=True) / 90, .55, 1.35)
    out = tone * (.45 + .55 * lum)
    out = out * .82 + out.mean(-1, keepdims=True) * .18      # 緑を少しおさえる
    sea = (g.e <= .5)[..., None]
    out = np.where(sea, np.array([40, 92, 150], np.float32), out)
    g.rgb = np.clip(out, 0, 255).astype(np.uint8)
    m = np.load(D / "data" / "masks.npz")["m"]
    h, w = g.e.shape
    g.m = np.stack([cv2.GaussianBlur(cv2.resize(k.astype(np.float32), (w, h), interpolation=cv2.INTER_LINEAR), (0, 0), 2) for k in m])
    return g


# 見る場所: (経度, 緯度, 幅 km) を zoom 0 と 1 で
VIEW = dict(kishi=((140.50, 40.235, 40), (140.505, 40.232, 17)), odate=((140.47, 40.232, 38), (140.47, 40.232, 34)), trace=((140.70, 40.345, 66), (140.70, 40.345, 64)),
            lake=((140.87, 40.44, 34), (140.885, 40.452, 17)), all=((140.555, 40.32, 78), (140.555, 40.32, 74)))
CRATER = (140.8955, 40.4495)
OBI, KATA, KURU, SUE, NANA = (140.4900, 40.2415), (140.540, 40.232), (140.365, 40.235), (140.7276, 40.2243), (140.262, 40.213)
DOTS = [(OBI, "大披"), (KATA, ""), (KURU, "胡桃館"), ((140.348, 40.208), "小勝田"), ((140.632, 40.206), "道目木"), ((140.44, 40.262), "")]
RIV = [tuple(p) for p in R_["river"]]
SIDE = [tuple(p) for p in R_["side"]]


def _len(pts):
    return [math.hypot((a[0] - b[0]) * 84.9, (a[1] - b[1]) * 110.95) for a, b in zip(pts, pts[1:])]


CUM = np.concatenate([[0], np.cumsum(_len(RIV))])


def along(pts, k0, k1, n=150):
    """道すじの k0〜k1(0〜1)を n 点で。"""
    c_ = CUM if pts is RIV else np.concatenate([[0], np.cumsum(_len(pts))])
    s = np.linspace(k0, k1, n) * c_[-1]
    a = np.array(pts)
    return list(zip(np.interp(s, c_, a[:, 0]), np.interp(s, c_, a[:, 1])))


def near(ll):
    return float(CUM[int(np.argmin([math.hypot((p[0] - ll[0]) * 84.9, (p[1] - ll[1]) * 110.95) for p in RIV]))] / CUM[-1])


K_SUE, K_OBI, K_NANA = near(SUE), near((140.46, 40.246)), near(NANA)


def ribbon(d, v, pts, col, w, a=1.0, edge=True):
    p = [v.px(*q) for q in pts]
    if len(p) > 1:
        if edge:
            d.line(p, fill=A((12, 30, 50), .5 * a), width=int(w + 8), joint="curve")
        d.line(p, fill=A(col, a), width=int(w), joint="curve")
    return p


def draw_emap(img, t, c):
    sc = c.seg["scene"]
    s = S(c)
    v0, v1 = VIEW[sc["view"]]
    vn = sc["view"]
    g = grid()
    z = cl(s["zoom"])
    w = math.exp(math.log(v0[2]) * (1 - z) + math.log(v1[2]) * z) * (1 - .004 * min(t, 14))
    hi = dict(hi_lake=.85, hi_f1=cl(s["f1"]) * .9, hi_f2=cl(s["f2"]) * .9, hi_f3=cl(s["f3"]) * .9, hi_hot=cl(s["hot"]) * .95)
    q = dict(kit.MAP0, w=w, ex=.085 * (74 / w) ** .55, dim=.10, **hi)
    q["x"], q["y"] = g.geo(v0[0] + (v1[0] - v0[0]) * z, v0[1] + (v1[1] - v0[1]) * z)
    # 立体の下地は重い。動いている間は 1 秒に 10 枚、止まっている間は 2 枚だけ描き、あいだは寄り引きを合わせて使い回す
    busy = any(f["k"] == "m" and 0 <= c.t - c.when(f) < f.get("d", 1.4) + .1 for f in c.seg["fx"])
    key = ("emap", id(c.seg), int(t * 10) / 10 if busy else int(t * 2) / 2)

    def base():
        a_, _v = kit.relief(g, q, c.seg["start"] + t, list(MS), COL)
        return sg.grade(a_, .26), q["x"], q["y"], q["w"]
    a, qx, qy, qw = c.st.cache_get(key, base)
    v = kit.View(g, q)
    c.view = v
    z_ = qw / q["w"]
    ox, oy = W / 2 + (qx - q["x"]) * v.k, H * .47 - (qy - q["y"]) * v.k * v.cos
    a = cv2.warpAffine(a, np.float32([[z_, 0, ox - W / 2 * z_], [0, z_, oy - H * .47 * z_]]), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    img.paste(Image.fromarray(a), (0, 0))
    d = pen(img)
    if vn == "all" and s["basin"] < .02 and s["f1"] < .02:
        ribbon(d, v, along(RIV, .12, 1), (96, 170, 230), 6, .8, False)
    if s["side"] > .02:
        ribbon(d, v, along(SIDE, 0, 1), (110, 200, 255), 14, cl(s["side"]))
        ribbon(d, v, along(RIV, .3, 1), (80, 160, 225), 14, cl(s["side"]))
        x, y = v.px(140.42, 40.243)
        tx(d, (x, y + 44), "米代川", 36, (200, 230, 255), cl(s["side"]) * (1 if vn != "kishi" else 0))
    if s["basin"] > .02:
        for n, ll in (("花輪の盆地", (140.76, 40.235)), ("大館の盆地", (140.545, 40.262)), ("鷹巣の盆地", (140.345, 40.225))):
            x, y = v.px(*ll)
            r = 118 + 6 * pulse(c)
            d.ellipse([x - r, y - r * .52, x + r, y + r * .52], fill=A((255, 240, 170), .22 * s["basin"]), outline=A(YEL, s["basin"]), width=5)
            tx(d, (x, y - 84), n, 36, WHITE, s["basin"])
    if s["riv"] > .02 or s["drag"] > .02 or s["up"] > .02:
        if s["riv"] > .02:                                       # 泥が川をくだる
            p = ribbon(d, v, along(RIV, 0 if vn == "all" else .19, max(.2, s["riv"]) if vn != "all" else s["riv"]), MUD, 18, .97)
            for i in range(10):
                x, y = p[int((t * 26 + i * len(p) / 10) % len(p))]
                d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=A((90, 74, 56)))
        if s["up"] > .02:                                        # 家から上流へさかのぼる
            k = cl(s["up"])
            p = ribbon(d, v, along(RIV, K_OBI + (0 - K_OBI) * k, K_OBI), YEL, 13, .95)
            x, y = p[0]
            r = 17 + 5 * pulse(c, 5)
            d.ellipse([x - r, y - r, x + r, y + r], fill=A(YEL), outline=A(WHITE), width=4)
        if s["drag"] > .02:                                      # 竜のくだった道
            p = ribbon(d, v, along(RIV, 0, s["drag"]), (214, 60, 60), 15, .95)
            if len(p) > 8:
                sg.arrow_head(d, p[-9], p[-1], A((214, 60, 60)), 58)
            tag(d, (p[-1][0], p[-1][1] - 74), "八郎太郎", 40, (255, 210, 200), cl(s["drag"] * 8) * (1 - cl((s["drag"] - .74) * 12)))
    d = pen(img)
    if s["half"] > .02:
        x, y = v.px(*OBI)
        tag(d, (x + 60, y - 100), "うまった村", 44, YEL, s["half"])
    chk = [(SUE, max(s["choke"], s["c1"]), "せまい谷"), (NANA, max(s["choke"], s["c2"]), "せまい谷")]
    for ll, k, n in chk:
        if k > .02:
            x, y = v.px(*ll)
            r = 40 + 9 * pulse(c, 4)
            d.ellipse([x - r, y - r * .8, x + r, y + r * .8], outline=A(RED, cl(k)), width=9)
            tag(d, (x, y + 84), n, 38, WHITE, cl(k) * (1 - cl(s["same"])))
            if s["same"] > .02:
                tag(d, (x, y + 84), "竜がせきとめた谷", 34, YEL, cl(s["same"]))
    if s["clue"] > .02:
        for i, (n, xy) in enumerate((("1 江戸の人の考え", (330, 640)), ("2 家の年代", (560, 500)), ("3 うめた土", (900, 700)), ("4 竜の伝説", (1500, 330)))):
            now = i == int(min(3.9, max(0, s["clue"] - .01)))
            (tag if now else plain)(d, xy, n, 46, YEL if now else WHITE, cl(s["clue"] - i))
    n_ = s["dots"]
    for i, (ll, n) in enumerate(DOTS):
        k = cl(n_ - i)
        if k > .02:
            x, y = v.px(*ll)
            u = 26
            d.polygon([(x - u, y - 6), (x, y - 6 - u * 1.15 * k), (x + u, y - 6)], fill=A((255, 214, 90), k), outline=A((60, 40, 20), k))
            d.rectangle([x - u * .62, y - 6, x + u * .62, y + 12], fill=A((236, 224, 196), k), outline=A((60, 40, 20), k))
    if s["place"] > .02:
        x, y = v.px(*OBI)
        d.ellipse([x - 16, y - 12, x + 16, y + 12], fill=A(YEL, s["place"]), outline=A(WHITE, s["place"]), width=4)
        tag(d, (x - 10, y - 66), "大披", 48, YEL, s["place"])
    if s["kata"] > .02:
        x, y = v.px(*KATA)
        d.ellipse([x - 16, y - 12, x + 16, y + 12], fill=A((255, 170, 90), s["kata"]), outline=A(WHITE, s["kata"]), width=4)
        tag(d, (x + 30, y + 64), "2015年の発掘", 42, (255, 206, 150), s["kata"])
    if s["vil"] > .02:
        x, y = v.px(*KATA)
        for i in range(12):
            q = cl(s["vil"] * 13 - i)
            xx, yy = x - 60 + (i % 4) * 44 + (i // 4) * 12, y - 100 + (i // 4) * 32
            d.polygon([(xx - 15, yy), (xx, yy - 18), (xx + 15, yy)], fill=A((255, 214, 90), q), outline=A((60, 40, 20), q))
    if s["kuru"] > .02:
        x, y = v.px(*KURU)
        r = 34 + 10 * pulse(c, 4)
        d.ellipse([x - r, y - r * .8, x + r, y + r * .8], outline=A(YEL, s["kuru"]), width=8)
        d.ellipse([x - 12, y - 9, x + 12, y + 9], fill=A(YEL, s["kuru"]))
    if s["dist"] > .02:
        a_, b_ = v.px(*OBI), v.px(*CRATER)
        k = cl(s["dist"])
        e = (a_[0] + (b_[0] - a_[0]) * k, a_[1] + (b_[1] - a_[1]) * k)
        d.line([a_, e], fill=A(WHITE), width=8)
        for x, y in (a_, e):
            d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=A(WHITE), outline=A((20, 30, 40)), width=3)
        tag(d, ((a_[0] + b_[0]) / 2 - 190, (a_[1] + b_[1]) / 2 - 40), "まっすぐ 約40km", 46, WHITE, cl(k * 2 - 1))
    if vn in ("lake", "trace", "all") and s["lake"] > .02 and s["crater"] < .02:
        x, y = v.px(140.862, 40.485)
        tx(d, (x, y - (12 if vn != "lake" else 60)), "十和田湖", 40 if vn != "lake" else 58, WHITE, cl(s["lake"]) * (1 - cl(s["dragon"] + s["fight"])))
    if s["crater"] > .02:
        x, y = v.px(*CRATER)
        r = (92 if vn == "lake" else 40) * (1 + .5 * z) + 8 * pulse(c)
        d.ellipse([x - r, y - r * .72, x + r, y + r * .72], outline=A(YEL, s["crater"]), width=9)
        tag(d, (x, y + r * .72 + 50), "深さ 300m以上", 48, YEL, s["crater"] * (1 - cl(s["red"])))
    if s["red"] > .02:
        x, y = v.px(140.9105, 40.4600)
        d.ellipse([x - 54, y - 40, x + 54, y + 40], fill=A((220, 50, 40), .55 * s["red"] * (.7 + .3 * pulse(c))), outline=A((255, 150, 130), s["red"]), width=5)
        tag(d, (x + 260, y - 30), "赤い岩のがけ", 46, (255, 190, 170), s["red"])
    if s["dragon"] > .02:                                        # 湖にうずまく波(竜はすがたを描かない)
        x, y = v.px(140.862, 40.478)
        for i in range(4):
            r = 60 + i * 52
            a0 = t * (90 - i * 14) + i * 80
            d.arc([x - r, y - r * .5, x + r, y + r * .5], a0, a0 + 220, fill=A(WHITE if i % 2 else (150, 210, 255), s["dragon"] * .85), width=10 - i)
        tag(d, (x + 400, y + 30), "湖の主 八郎太郎", 46, WHITE, s["dragon"] * (1 - cl(s["fight"])))
    if s["fight"] > .02:
        fl = s["fight"] * max(0, math.sin(t * 7) * math.sin(t * 2.3))
        if fl > .3:
            img.paste(Image.fromarray(np.clip(np.asarray(img).astype(np.float32) * (1 + .5 * fl), 0, 255).astype(np.uint8)), (0, 0))
            d = pen(img)
            rng = np.random.default_rng(int(t * 2.3 / math.pi))
            x, y = 500 + rng.uniform(0, 900), 90
            pt = [(x, y)]
            while pt[-1][1] < 460:
                pt.append((pt[-1][0] + rng.uniform(-60, 60), pt[-1][1] + 60))
            d.line(pt, fill=A((255, 250, 200), .95), width=9)
    if s["q"] > .02:
        tx(d, (960, 470), "？", 210, YEL, cl(s["q"]) * (.65 + .35 * pulse(c)), font="meiryob.ttc")
    cr = "標高: 国土地理院。"
    guess = max(s["f1"], s["f2"], s["f3"], s["hot"], s["riv"], s["drag"], s["up"]) > .02
    tfig.base_end(img, c, cr[:-1] + ("。泥の範囲と道すじは、地形から計算した目安" if guess else "。家の位置は目安" if n_ > .02 else ""))


from hfig import plain, draw_bank, draw_doc, draw_erupt, draw_field, draw_hill, draw_kuru, draw_mono, draw_pompe, draw_rice, draw_sun, draw_tl, draw_valley  # noqa: E402,F401
