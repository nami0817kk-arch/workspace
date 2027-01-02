"""鶴田ダムの回の絵。dam ダムを横から切った図(湖・箱・ほる穴・管・とびら)／face 湖の側から見たダム／dive 湖の底の仕事と圧力の部屋／blk 湖の上で箱をつなぐ／tub お風呂の栓／hole 穴の中から見た壁／cmp 量の比べ／shp 四角い穴と丸い穴。
高さは国交省の資料の標高(EL)をそのまま使う。ダムの断面の形・湖の底の形・動きは、資料の図をもとにした目安。"""
import importlib.util
import math
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
_sp = importlib.util.spec_from_file_location("vent_scene", D.parent / "vent" / "scene.py")
_v = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(_v)
S, rgb, tfig, tag, pen, show = _v.S, _v.rgb, _v.tfig, _v.tag, _v.pen, _v.show   # 寄り・揺れ・札は深海の回と同じ物
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, tx  # noqa: E402

BLU, STEEL, CON, GRN = (96, 184, 255), (92, 128, 160), (176, 180, 184), (120, 214, 130)
C_DAM = "標高と大きさ：国土交通省 川内川河川事務所の資料（2013・2014年）。断面の形と動きは概念図"
C_NOTE = "しくみを見せる概念図。大きさ・動きは目安"
C_DIVE = "飽和潜水：国土交通省の資料（2013・2014年）をもとにした概念図"
C_HOLE = "2013年11月22日の記録写真（国土交通省）をもとに描いた図"
SHADE = np.clip(np.linspace(.35, 1.25, 90), 0, 1)[:, None, None].astype(np.float32)


@lru_cache(maxsize=12)
def _bg(top, bot):
    g = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    return (np.array(top, np.float32) * (1 - g) + np.array(bot, np.float32) * g) * np.ones((1, W, 1), np.float32)


def _end(img, c, cr):
    a = np.asarray(img.convert("RGB").crop((0, 0, W, 90))).astype(np.float32) * SHADE
    img.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))
    tfig.end(img, c, cr)


def base(img, top=(40, 52, 78), bot=(18, 24, 38)):
    return show(img, _bg(top, bot))


def man(d, x, y, k, col=(50, 60, 84), hat=(250, 210, 50)):
    """k = 1m の画素。足もとが (x, y)。"""
    d.rounded_rectangle([x - .26 * k, y - 1.3 * k, x + .26 * k, y], .12 * k, fill=A(col))
    d.ellipse([x - .2 * k, y - 1.72 * k, x + .2 * k, y - 1.3 * k], fill=A((236, 200, 170)))
    d.pieslice([x - .25 * k, y - 1.82 * k, x + .25 * k, y - 1.3 * k], 180, 360, fill=A(hat))


# ---- ダムを横から切った図。横 x(m・下流が右)、縦は標高 EL(m) ----
PX, X0, E1, E0, X1 = 14, -190.0, 205.0, 8.0, 190.0
fx_ = lambda e: -(162.5 - e) * .06                                # 湖の側の面
dx_ = lambda e: 6 + max(0, 153 - e) * .93                          # 下流の側の面
BED = [(-190, 92), (-120, 84), (-60, 76), (-26, 70), (-13, 69), (-8, 69)]
TAIL = [(62, 90), (86, 88), (190, 86)]


@lru_cache(maxsize=1)
def _static():
    """空・山・岩・ダム。湖の水と穴は上から描く。"""
    w, h = int((X1 - X0) * PX), int((E1 - E0) * PX)
    Q = lambda x, e: ((x - X0) * PX, (E1 - e) * PX)
    rng = np.random.RandomState(3)
    g = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    a = (np.array((122, 176, 224), np.float32) * (1 - g) + np.array((232, 240, 242), np.float32) * g) * np.ones((1, w, 1), np.float32)
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for j, (b, am, col) in enumerate(((172, 12, (126, 160, 158)), (160, 14, (92, 134, 104)), (142, 12, (70, 112, 72)))):
        pts = [Q(x, b + am * math.sin(x / 41 + j * 2) + am * .5 * math.sin(x / 17 + j)) for x in range(-190, 192, 2)]
        d.polygon(pts + [Q(190, 8), Q(-190, 8)], fill=col)
    d.polygon([Q(*p) for p in BED] + [Q(66, 62)] + [Q(*p) for p in TAIL] + [Q(190, 8), Q(-190, 8)], fill=(122, 104, 84))
    n1 = cv2.GaussianBlur(rng.rand(h, w).astype(np.float32), (0, 0), 1.3) - .5
    n2 = cv2.resize(cv2.GaussianBlur(rng.rand(h // 8, w // 8).astype(np.float32), (0, 0), 3), (w, h)) - .5
    a = np.asarray(im).astype(np.float32)
    m = Image.new("L", (w, h))
    dd = ImageDraw.Draw(m)
    dd.polygon([Q(*p) for p in BED] + [Q(66, 62)] + [Q(*p) for p in TAIL] + [Q(190, 8), Q(-190, 8)], fill=255)
    mk = (np.asarray(m).astype(np.float32) / 255)[..., None]
    a = a * (1 + mk * ((n1 * 1.3 + n2 * 2.2)[..., None]))
    m = Image.new("L", (w, h))
    dd = ImageDraw.Draw(m)
    dam = [Q(0, 162.5), Q(6, 162.5), Q(6, 153)] + [Q(dx_(e), e) for e in range(152, 79, -1)] + [Q(70, 62), Q(40, 52), Q(8, 56), Q(-8, 66), Q(-8, 80), Q(fx_(80), 80)]
    dd.polygon(dam, fill=255)
    mk = (np.asarray(m).astype(np.float32) / 255)[..., None]
    con = np.array((186, 188, 188), np.float32) * (1 + n1 * .7 + n2 * .7)[..., None]
    a = a * (1 - mk) + con * mk
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for e in range(66, 162, 3):                                    # 打ちつぎの線
        x0, x1 = fx_(e), dx_(e) if e > 80 else 66
        d.line([Q(x0, e), Q(x1, e)], fill=(160, 162, 163), width=2)
    d.line(dam + dam[:1], fill=(70, 74, 80), width=6)
    return np.asarray(im)


@rgb
def draw_dam(img, t, c):
    s = S(c, sc=6.6, mx=4, my=112, wl=133, bt=90, tp=128)
    now = c.seg["start"] + c.t
    k = s["sc"]
    P = lambda x, e: (960 + (x - s["mx"]) * k, 460 - (e - s["my"]) * k)
    f = k / PX
    ox, oy = P(X0, E1)
    g = cv2.warpAffine(_static(), np.float32([[f, 0, ox], [0, f, oy]]), (W, H), flags=cv2.INTER_LINEAR if f > .7 else cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE)
    img.paste(Image.fromarray(g), (0, 0))
    d = pen(img)
    wl, box = s["wl"], cl(s["box"])
    bb, bt = s["bt"] + s["lift"], s["tp"] + s["lift"]
    xb = -s["off"]                                                 # 箱を壁から離す距離

    def lake(top, col, a=1.0):
        bed = []
        for (x0, e0), (x1, e1) in zip(BED, BED[1:]):
            if e0 > top >= e1:
                bed.append((x0 + (x1 - x0) * (e0 - top) / (e0 - e1), top))
            if e1 <= top:
                bed.append((x1, e1))
        if BED[0][1] <= top:
            bed = [(-190, top), BED[0]] + bed
        face = [(fx_(e), e) for e in (80, top)] if top > 80 else [(-8, top)]
        d.polygon([P(*p) for p in bed + [(-8, min(80, top))] + face], fill=A(col, a))
    lake(wl, (30, 112, 190))
    if k > 3:
        for j in range(9):                                         # 深いほど暗く
            e = wl - 7 * (j + 1)
            if e > 72:
                lake(e, (12, 52, 110), .10)
    for i in range(0, 42):                                         # 水面のゆらぎ
        x = -190 + i * 5
        if x < fx_(wl) - 3 and wl > np.interp(x, *zip(*BED)) + .5:                # 底が水の上に出ている所には引かない
            (a, b), (e, q) = P(x, wl + .16 * math.sin(now * 2 + i)), P(x + 5, wl + .16 * math.sin(now * 2 + i + 1))
            d.line([(a, b), (min(e, P(fx_(wl), wl)[0]), q)], fill=A((206, 238, 255)), width=max(3, int(.5 * k)))
    for j in range(16):                                            # 水の中の光のつぶ
        u = (now * .03 + j * .137) % 1
        x, y = P(-170 + u * 150, 78 + (j * 37 % 50) * (wl - 80) / 52)
        if wl > 100:
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=A((190, 226, 250), .45))
    if s["cap"] > .02:                                             # 使い道の色分け
        q = cl(s["cap"])
        for lo, hi, col in ((131.4, 160, (90, 190, 255)), (115.6, 131.4, (255, 190, 60))):
            d.rectangle([P(-190, hi)[0], P(0, hi)[1], P(-9, hi)[0], P(0, lo)[1]], fill=A(col, .62 * q))
            d.line([P(-190, hi), P(-9, hi)], fill=A(col, q), width=4)
        d.line([P(-190, 115.6), P(-9, 115.6)], fill=A(ORG, q), width=5)
    # 前からある放流管 EL118
    q = [P(fx_(122), 122.4), P(20, 117), P(dx_(108), 108)]
    w0 = max(6, int(4.2 * k))
    d.line(q, fill=A((70, 74, 82)), width=w0, joint="curve")
    d.line(q, fill=A((110, 116, 124)), width=max(3, int(3.2 * k)), joint="curve")
    if s["of"] > .02:
        jet(d, P, k, dx_(108), 108, now, cl(s["of"]), 30)
        d.line(q, fill=A((70, 160, 236), cl(s["of"])), width=max(3, int(3.0 * k)), joint="curve")
    # 台座
    if s["ped"] > .02:
        h_ = 69 + 21 * cl(s["ped"])
        d.polygon([P(-13.4, 69), P(-13.4, h_)] + ([P(fx_(h_), h_), P(fx_(80), 80)] if h_ > 80 else []) + [P(-8, min(h_, 80)), P(-8, 69)], fill=A((206, 176, 120)), outline=A((96, 74, 40)))
    # ほる穴 EL95〜101(下流の側から)
    br = s["bore"]
    lit = (250, 232, 190)
    if br > .005:
        xr = dx_(98) + 1
        xl = xr - (xr - fx_(98)) * min(br, 1)
        d.polygon([P(xr + 2.5, 95), P(dx_(101), 101), P(xl, 101), P(xl, 95)], fill=A(lit if s["wet"] < .5 else (60, 150, 230)))
        for i in range(int((xr - xl) / 7)):
            x, y = P(xr - 3 - i * 7, 100.7)
            d.ellipse([x - .25 * k, y - .25 * k, x + .25 * k, y + .25 * k], fill=A((255, 255, 236)))
        if s["mac"] > .02:                                         # トンネル用の機械
            X = xl + 4.6
            (a, b), (e, r) = P(X, 97.4), P(X + 6, 95.5)
            d.rounded_rectangle([a, b, e, r], .4 * k, fill=A((240, 176, 40)))
            d.rectangle([P(X + 2.6, 99)[0], P(0, 99)[1], P(X + 5.2, 0)[0], b], fill=A((236, 236, 228)))
            d.line([P(X + .6, 97.2), P(xl + 1.1, 98.2 + 1.3 * math.sin(now * 2.2))], fill=A((120, 84, 20)), width=max(5, int(.8 * k)))
            u, v = P(xl + .9, 98.2 + 1.3 * math.sin(now * 2.2))
            d.ellipse([u - .9 * k, v - .9 * k, u + .9 * k, v + .9 * k], fill=A((90, 94, 104)))
            for j in range(6):
                an = now * 7 + j * 1.05
                d.line([(u, v), (u + 1.05 * k * math.cos(an), v + 1.05 * k * math.sin(an))], fill=A((40, 44, 52)), width=max(2, int(.2 * k)))
            d.rounded_rectangle([a, r - .5 * k, e, r + .5 * k], .5 * k, fill=A((44, 48, 56)))
            for j in range(10):
                u_ = (now * 1.3 + j / 10) % 1
                x, y = P(xl + .8 + 2.6 * u_, 98.5 - 3.2 * u_ * u_)
                r_ = .16 * k * (1 + j % 3)
                d.ellipse([x - r_, y - r_, x + r_, y + r_], fill=A((176, 176, 172)))
        if s["pipe"] > .02:
            x0 = xr + 2 - (xr - fx_(98)) * cl(s["pipe"])
            for a_, b_ in ((95.1, 95.9), (100.1, 100.9)):
                (a, b), (e, r) = P(x0, b_), P(xr + 2, a_)
                d.rectangle([a, b, e, r], fill=A(STEEL), outline=A((30, 44, 60)), width=2)
    if s["fl"] > .02:                                              # 新しい管から水が出る
        q = cl(s["fl"])
        (a, b), (e, r) = P(fx_(98), 100), P(dx_(98) + 2, 96)
        d.rectangle([a, b, e, r], fill=A((64, 156, 236), q))
        for j in range(14):
            u = (now * .9 + j / 14) % 1
            x, y = P(fx_(98) + u * 62, 96.8 + (j * 7 % 5) * .6)
            d.line([(x, y), (x + 3 * k, y)], fill=A((210, 240, 255), q), width=max(2, int(.25 * k)))
        jet(d, P, k, dx_(98) + 1, 98, now, q, 60)
    if s["hole"] > .02:                                            # 穴の予定の位置
        q = cl(s["hole"])
        (a, b), (e, r) = P(fx_(98), 101), P(dx_(98), 95)
        for j in range(18):
            x = a + (e - a) * j / 18
            for y in (b, r):
                d.line([(x, y), (x + (e - a) / 30, y)], fill=A(YEL, q), width=5)
    if box > .02:
        O = lambda e: fx_(e) + xb
        iw = s["iw"] or wl
        iw = min(iw, wl, bt)
        q = [P(O(bt) - 4.4, bt), P(O(bt), bt), P(O(bb), bb), P(O(bb) - 4.4, bb)]
        d.polygon(q, fill=A((232, 238, 236), box))
        if iw > bb + .2:
            d.polygon([P(O(iw) - 4.4, iw), P(O(iw), iw), P(O(bb), bb), P(O(bb) - 4.4, bb)], fill=A((44, 132, 210), box))
            (a, b), (e, r) = P(O(iw) - 4.2, iw), P(O(iw), iw)
            d.line([(a, b), (e, r)], fill=A((206, 238, 255), box), width=3)
        th = 1.0
        q = [P(O(bt) - 4.4 - th, bt), P(O(bt) - 4.4, bt), P(O(bb) - 4.4, bb + th), P(O(bb), bb + th), P(O(bb), bb), P(O(bb) - 4.4 - th, bb)]
        d.polygon(q, fill=A(STEEL, box), outline=A((24, 40, 58), box))
        for j in range(1, 8):
            e = bb + (bt - bb) * j / 8
            d.line([P(O(e) - 4.4 - th, e), P(O(e) - 4.4, e)], fill=A((24, 40, 58), box), width=3)
        for e in (bb + .5,):                                       # ふちのゴム
            x, y = P(O(e), e)
            d.rectangle([x - .5 * k, y - .7 * k, x + .1 * k, y + .7 * k], fill=A((24, 24, 28), box))
        if s["air"] > .02:
            for j in range(4):
                e0, e1 = bb + (bt - bb) * j / 8, bb + (bt - bb) * (j + 1) / 8
                d.polygon([P(O(e0) - 5.3, e0 + .2), P(O(e0) - 4.5, e0 + .2), P(O(e1) - 4.5, e1 - .2), P(O(e1) - 5.3, e1 - .2)], fill=A((240, 250, 255), cl(s["air"])))
        if k > 11 and iw < bb + 1 and br >= .999:
            man(d, P(O(bb) - 2.2, 0)[0], P(0, bb + th)[1], k)
    if s["gate"] > .02:
        h_ = 8.5 * (1 - cl(s["gate"]))
        (a, b), (e, r) = P(fx_(98) - 1.5, 102 + h_), P(fx_(98) + .2, 94.4 + h_)
        d.rectangle([a, b, e, r], fill=A((40, 190, 190)), outline=A((10, 70, 80)), width=3)
        for j in range(4):
            y = b + (r - b) * (j + .5) / 4
            d.line([(a, y), (e, y)], fill=A((14, 110, 116)), width=3)
    if s["push"] > .02:                                            # 水が箱を押す
        q = cl(s["push"])
        for j in range(6):
            e = bb + 1 + (wl - bb - 3) * j / 5
            ln = (wl - e) * .42 + 2
            b_ = .6 * math.sin(now * 3.4 + j)
            x1 = fx_(e) + xb - 5.8 + b_
            arrow(d, P(x1 - ln, e), P(x1, e), (150, 220, 255), max(7, int(.8 * k)), q, max(22, int(2 * k)))
    if s["pw"] > .02:                                              # 壁1枚を押す
        q = cl(s["pw"])
        for e in (96, 98, 100):
            b_ = .5 * math.sin(now * 4 + e)
            arrow(d, P(-22 + b_, e), P(fx_(e) - .6 + b_, e), (170, 226, 255), max(8, int(.8 * k)), q, max(24, int(2 * k)))
    if s["buo"] > .02:
        q = cl(s["buo"])
        b_ = 1.0 * math.sin(now * 3)
        arrow(d, P(fx_(bb) + xb - 2.7, bb - 12 + b_), P(fx_(bb) + xb - 2.7, bb - 1.2 + b_), ORG, max(14, int(1.4 * k)), q, max(38, int(3.2 * k)))
    if s["gush"] > .02:                                            # もし箱がなかったら
        q = cl(s["gush"])
        (a, b), (e, r) = P(fx_(98), 101), P(dx_(98) + 2, 95)
        d.rectangle([a, b, e, r], fill=A((64, 156, 236), q))
        jet(d, P, k, dx_(98) + 1, 98.5, now, q, 110)
    if s["cra"] > .02:
        crane(d, P, k, now, cl(s["cra"]))
    if s["ws"] > .02:
        x, y = P(s["wx"] or -70, wl)
        tag(d, (x, y - 44), f"水面 標高{wl:.1f}m".replace(".0m", "m"), 42, (190, 230, 255), cl(s["ws"]))
    if s["dp"] > .02:                                              # 穴までの深さ
        q = cl(s["dp"])
        xx = P(s["dx"] or -24, 0)[0]
        y0, y1 = P(0, wl)[1], P(0, 95)[1]
        arrow(d, (xx, (y0 + y1) / 2), (xx, y0), YEL, 6, q, 26)
        arrow(d, (xx, (y0 + y1) / 2), (xx, y1), YEL, 6, q, 26)
        d.line([(xx - 40, y1), P(fx_(95), 95)], fill=A(YEL, q), width=3)
        tag(d, (xx - 130, (y0 + y1) / 2), f"{wl - 95:.0f}m", 60, YEL, q)
    if s["ol"] > .02:
        x, y = P(44, 133)
        d.line([(x, y), P(23, 118)], fill=A(WHITE, cl(s["ol"])), width=4)
        tag(d, (x + 90, y - 20), "今までの管 標高118m", 42, WHITE, cl(s["ol"]))
    if s["nl"] > .02:
        x, y = P(74, 112)
        d.line([(x - 40, y + 20), P(52, 99)], fill=A(YEL, cl(s["nl"])), width=4)
        tag(d, (x + 80, y), "新しい穴 標高95m", 44, YEL, cl(s["nl"]))
    if s["lc"] > .02:
        q = cl(s["lc"])
        for e, nm, col in ((145, "洪水を受けとめる所", WHITE), (123.4, "いつも 水があった所", (255, 220, 130))):
            tag(d, (P(-82, 0)[0], P(0, e)[1]), nm, 42, col, q)
    if s["bl"] > .02:
        x, y = P(fx_(bt) + xb - 5, (bb + bt) / 2 + 4)
        d.line([(x, y), (x - 90, y - 60)], fill=A(WHITE, cl(s["bl"])), width=4)
        tag(d, (x - 220, y - 84), "鉄の箱", 50, WHITE, cl(s["bl"]))
    if s["len"] > .02:
        q = cl(s["len"])
        y = P(0, 92)[1]
        a, e = P(fx_(95), 0)[0], P(dx_(95), 0)[0]
        arrow(d, ((a + e) / 2, y), (a, y), YEL, 6, q, 26)
        arrow(d, ((a + e) / 2, y), (e, y), YEL, 6, q, 26)
        tag(d, ((a + e) / 2, y + 44), "ほる長さ 約60m", 48, YEL, q)
    _end(img, c, C_DAM)


def jet(d, P, k, x, e, now, a, n):
    """管の出口から飛び出す水。"""
    for j in range(n):
        u = (now * .8 + j / n) % 1
        v = (j * 73 % 17) / 17 - .5
        xx, yy = x + 46 * u, e + v * 3.2 * (1 + 2.2 * u) - 16 * u * u
        if yy < 88.5:
            yy = 88.5 + abs(v) * 3
        q, y = P(xx, yy)
        r = k * (.7 + 1.5 * u)
        d.ellipse([q - r, y - r, q + r, y + r], fill=A((216, 240, 255) if j % 3 else (150, 206, 246), a * (.85 - .5 * u)))


def crane(d, P, k, now, a):
    x, y = P(9, 162.5)
    d.rectangle([P(0, 0)[0], y - .4 * k, P(24, 0)[0], y + .6 * k], fill=A((150, 110, 60), a))
    for i in range(5):
        u = P(8 + i * 4, 0)[0]
        d.line([(u, y), (u, P(0, 153 - max(0, (8 + i * 4 - 6)) / .93)[1])], fill=A((150, 110, 60), a), width=3)
    d.rounded_rectangle([x, y - 4 * k, x + 7 * k, y - .8 * k], 5, fill=A((220, 70, 50), a))
    tip = (x - 24 * k, y - 27 * k)
    d.line([(x + 1.5 * k, y - 3 * k), tip], fill=A((220, 70, 50), a), width=max(4, int(.7 * k)))
    d.line([tip, (tip[0], y + 12 * k + .6 * k * math.sin(now))], fill=A((40, 44, 50), a), width=3)


# ---- 湖の側から見たダム(水をすかして見る) ----
HOLES = [(263, 95, 6), (278, 95, 6), (291, 107.5, 6), (116, 104.6, 6.4), (138, 104.6, 6.4)]


@lru_cache(maxsize=1)
def _face():
    k = 4.0
    P = lambda x, e: (60 + x * k, 210 + (162.5 - e) * k)
    a = _bg((150, 196, 226), (100, 116, 108)).copy()
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 190), (130, 160), (300, 190), (500, 150), (800, 182), (1100, 140), (1400, 180), (1700, 150), (W, 190), (W, H), (0, H)], fill=(84, 122, 84))
    wall = [(0, 162.5), (450, 162.5), (450, 150), (400, 138), (350, 118), (318, 100), (296, 88), (262, 76), (240, 52), (205, 45), (176, 52), (150, 78), (112, 94), (60, 122), (0, 150)]
    m = Image.new("L", (W, H))
    ImageDraw.Draw(m).polygon([P(*p) for p in wall], fill=255)
    rng = np.random.RandomState(8)
    n = cv2.GaussianBlur(rng.rand(H, W).astype(np.float32), (0, 0), 1.4) - .5
    n2 = cv2.GaussianBlur(rng.rand(H, W).astype(np.float32), (0, 0), 22) - .5
    con = np.array((186, 188, 186), np.float32) * (1 + n * .7 + n2 * 4)[..., None]
    mk = (np.asarray(m).astype(np.float32) / 255)[..., None]
    a = np.asarray(im).astype(np.float32)
    a[H // 4:] = a[H // 4:] * (1 + (n * .8 + n2 * 4)[H // 4:, :, None])
    im = Image.fromarray((a * (1 - mk) + con * mk).clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for x in range(15, 450, 15):
        ys = [e for (x0, e0), (x1, e1) in zip(wall[2:], wall[3:]) for e in [e0 + (e1 - e0) * (x - x0) / (x1 - x0)] if min(x0, x1) <= x <= max(x0, x1)]
        d.line([P(x, 162.5), P(x, min(ys or [150]))], fill=(150, 152, 152), width=2)
    for i in range(4):
        x = 198 + i * 13
        d.rectangle([*P(x, 170), *P(x + 10, 150)], fill=(70, 160, 190))
    for x in (204, 218, 232):
        d.rectangle([*P(x - 2.5, 122.2), *P(x + 2.5, 118)], fill=(40, 44, 52))
    return np.asarray(im)


@rgb
def draw_face(img, t, c):
    s = S(c, wl=133)
    now = c.seg["start"] + c.t
    img.paste(Image.fromarray(_face()), (0, 0))
    d = pen(img)
    k = 4.0
    P = lambda x, e: (60 + x * k, 210 + (162.5 - e) * k)
    y = P(0, s["wl"])[1]
    d.rectangle([0, y, W, H], fill=A((30, 110, 190), .42))
    d.line([(x, y + 3 * math.sin(now * 2 + x * .02)) for x in range(0, W + 20, 20)], fill=A((206, 238, 255)), width=5)
    for i, (x, e, w) in enumerate(HOLES):
        q = cl(s["hs"] * 1.6 - i * .15)
        if q > .02:
            r = (1 + .06 * math.sin(now * 4 + i)) * q
            u, v = P(x, e + w / 2)
            z = w / 2 * k * 1.45 * r
            d.rounded_rectangle([u - z, v - z, u + z, v + z], 7, fill=A((16, 18, 24)), outline=A(YEL if i < 3 else ORG), width=5)
        b = cl(s["bx"] * 1.5 - i * .1)
        if b > .02:
            lo = (90, 90, 102.5, 97.5, 97.5)[i]
            (a, y0), (r, y1) = P(x - 5.5, 128), P(x + 5.5, lo)
            d.rectangle([a, y0, r, y1], fill=A(STEEL, b), outline=A((24, 40, 58), b), width=3)
            for j in range(1, 7):
                y = y0 + (y1 - y0) * j / 7
                d.line([(a, y), (r, y)], fill=A((24, 40, 58), b), width=2)
    if s["lo"] > .02:
        x, y = P(218, 129)
        tag(d, (x, y - 40), "今までの放流管", 40, WHITE, cl(s["lo"]))
    if s["ln"] > .02:
        x, y = P(278, 84)
        tag(d, (x + 150, y + 30), "洪水のときの管 3本", 44, YEL, cl(s["ln"]))
    if s["lp"] > .02:
        x, y = P(127, 92)
        tag(d, (x - 90, y + 44), "発電のための管 2本", 44, ORG, cl(s["lp"]))
    if s["gap"] > .02:
        q = cl(s["gap"])
        d.rectangle([*P(284.3, 102.5), *P(297.7, 86)], fill=A((206, 176, 120), q), outline=A((96, 74, 40), q), width=2)
        d.rectangle([*P(272.5, 128), *P(283.5, 90)], fill=A(STEEL, q), outline=A((24, 40, 58), q), width=3)
        d.rectangle([*P(283.5, 134), *P(284.3, 86)], fill=A(RED, q))
        tag(d, (P(330, 0)[0], P(0, 134)[1]), "すきま 約80cm", 26, YEL, q)
        tag(d, (P(262, 0)[0], P(0, 122)[1]), "箱", 24, WHITE, q)
        tag(d, (P(310, 0)[0], P(0, 92)[1]), "台", 24, WHITE, q)
    _end(img, c, "穴の位置：国土交通省の「鶴田ダム上流面図」（2014年）をもとにした図")


# ---- 湖の底の仕事 ----
def diver(d, x, y, k, now, fl=1):
    """k = 1m の画素。体の真ん中が (x, y)。"""
    b = .05 * k * math.sin(now * 1.8 + x)
    y += b
    d.line([(x - fl * .5 * k, y + .1 * k), (x - fl * 1.1 * k, y + .28 * k + b)], fill=A((34, 38, 50)), width=int(.24 * k))
    d.line([(x - fl * 1.1 * k, y + .28 * k + b), (x - fl * 1.5 * k, y + .2 * k - b)], fill=A((20, 22, 30)), width=int(.3 * k))
    d.rounded_rectangle([x - .6 * k, y - .22 * k, x + .5 * k, y + .24 * k], .2 * k, fill=A((214, 60, 48)))
    d.rounded_rectangle([x - .5 * k, y - .46 * k, x + .2 * k, y - .18 * k], .1 * k, fill=A((236, 200, 60)))
    d.line([(x + fl * .35 * k, y + .05 * k), (x + fl * .95 * k, y + .28 * k)], fill=A((214, 60, 48)), width=int(.2 * k))
    d.ellipse([x + fl * .72 * k - .27 * k, y - .3 * k, x + fl * .72 * k + .27 * k, y + .24 * k], fill=A((240, 196, 40)))
    d.ellipse([x + fl * .84 * k - .15 * k, y - .17 * k, x + fl * .84 * k + .15 * k, y + .13 * k], fill=A((40, 70, 90)))
    for j in range(4):
        u = (now * .5 + j / 4) % 1
        r = .05 * k + .07 * k * u
        xx, yy = x + fl * .7 * k + 5 * math.sin(u * 9 + j), y - .4 * k - 2.4 * k * u
        d.ellipse([xx - r, yy - r, xx + r, yy + r], outline=A((210, 236, 255), 1 - u), width=3)


@rgb
def draw_dive(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    if s["md"] >= 2:                                               # 底の手もと。ライトの届く所だけ見える
        v = cl(s["vis"])
        d = base(img, (34, 62, 62), (22, 40, 38))
        d.polygon([(0, 700), (300, 660), (700, 690), (1200, 640), (W, 700), (W, H), (0, H)], fill=A((70, 66, 50)))
        for i in range(26):
            x, r = (i * 331) % W, 20 + (i * 17) % 50
            d.ellipse([x - r, 700 + (i * 53) % 130 - r * .6, x + r, 700 + (i * 53) % 130 + r * .6], fill=A((92 - i % 3 * 10, 84, 64)))
        d.rectangle([1380, 0, W, 760], fill=A((120, 126, 122)))
        for y in range(40, 760, 90):
            d.line([(1380, y), (W, y)], fill=A((98, 104, 102)), width=5)
        if s["form"] > .02:
            q = cl(s["form"])
            d.rectangle([1080, 720 - 260 * q, 1380, 760], fill=A((196, 170, 116)))
            for x in range(1080, 1381, 60):
                d.line([(x, 720 - 280 * q), (x, 760)], fill=A((110, 76, 40)), width=8)
        if s["wire"] > .02:
            q = cl(s["wire"])
            for j in range(5):
                p = [(980 + j * 34 + 26 * math.sin(u * .7 + j) + u * 9, 760 - 190 * q * math.sin(u / 11 * 3.1) - j * 8) for u in range(12)]
                d.line(p, fill=A((168, 120, 84)), width=9, joint="curve")
        diver(d, 760 + 20 * math.sin(now * .5), 520, 190, now)
        yy, xx = np.mgrid[0:H:4, 0:W:4].astype(np.float32)
        r = np.hypot(xx - 960, (yy - 540) * 1.05)
        g = np.clip(1.25 - r / (980 - 640 * v), 0, 1)
        g = cv2.resize(g, (W, H))[..., None]
        a = np.asarray(img).astype(np.float32)
        d = show(img, a * (g * 1.05) + np.array((58, 78, 64), np.float32) * (1 - g) * .75)
        for i in range(60):
            x, y = (i * 197 + now * 22) % W, (i * 131 + 20 * math.sin(now + i)) % 840
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=A((190, 200, 170), .35))
        if s["cm"] > .02:
            q = cl(s["cm"])
            arrow(d, (1020, 300), (880, 300), YEL, 7, q, 28)
            arrow(d, (1020, 300), (1160, 300), YEL, 7, q, 28)
            tag(d, (1020, 236), "見えるのは 40〜50cm先まで", 52, YEL, q)
        if s["tmp"] > .02:
            tag(d, (360, 236), "水温 約10度", 52, (190, 230, 255), cl(s["tmp"]))
        _end(img, c, C_DIVE)
        return
    # 台船の上の部屋と、底へおりるベル
    d = base(img, (26, 104, 172), (8, 30, 62))
    sy = 300
    d.rectangle([0, 0, W, sy], fill=A((168, 206, 230)))
    d.polygon([(0, 210), (260, 150), (620, 220), (1000, 160), (1500, 215), (W, 150), (W, sy), (0, sy)], fill=A((96, 138, 100)))
    d.rectangle([1560, 90, W, H], fill=A((170, 174, 174)))
    for y in range(100, H, 70):
        d.line([(1560, y), (W, y)], fill=A((148, 152, 152)), width=4)
    d.polygon([(0, 790), (500, 770), (1100, 800), (1560, 790), (1560, H), (0, H)], fill=A((84, 76, 58)))
    d.rectangle([230, sy - 30, 1180, sy + 46], fill=A((70, 78, 92)), outline=A((30, 36, 44)), width=4)
    d.line([(x, sy + 46 + 3 * math.sin(now * 2 + x * .03)) for x in range(0, 1561, 20)], fill=A((206, 238, 255)), width=5)
    on = cl(s["room"])
    d.rounded_rectangle([300, sy - 190, 800, sy - 34], 76, fill=A((240, 242, 244)), outline=A((90, 100, 112)), width=7)
    if on > .02:                                                   # 部屋の中をすかす
        d.rounded_rectangle([326, sy - 168, 774, sy - 56], 56, fill=A((255, 226, 168), on))
        for x in (370, 560):
            d.rectangle([x, sy - 84, x + 150, sy - 68], fill=A((120, 90, 60), on))
            d.ellipse([x + 4, sy - 112, x + 34, sy - 84], fill=A((236, 200, 170), on))
            d.rounded_rectangle([x + 34, sy - 106, x + 146, sy - 84], 9, fill=A((110, 150, 210), on))
        man(d, 742, sy - 58, 52, (110, 90, 80), (60, 50, 44))
    d.rectangle([800, sy - 120, 860, sy - 88], fill=A((120, 130, 142)))
    d.line([(1000, sy - 30), (1290, sy - 210)], fill=A((40, 90, 200)), width=18)
    d.line([(1100, sy - 30), (1290, sy - 210)], fill=A((40, 90, 200)), width=12)
    dp = cl(s["dn"])
    by = sy - 120 + 470 * dp
    bx = 1290
    d.line([(bx, sy - 210), (bx, by - 62)], fill=A((240, 150, 60)), width=6)
    d.rounded_rectangle([bx - 62, by - 62, bx + 62, by + 62], 30, fill=A((240, 200, 50)), outline=A((110, 84, 10)), width=6)
    d.ellipse([bx - 26, by - 30, bx + 26, by + 22], fill=A((60, 100, 130)))
    if dp > .5:
        g = pen(img)
        g.polygon([(bx - 40, by + 62), (bx + 40, by + 62), (bx + 150, 800), (bx - 150, 800)], fill=A((255, 246, 190), .25))
    if s["out"] > .02:
        for j, (x, y) in enumerate(((1450, 700), (1120, 725))):
            u = cl(s["out"])
            x = bx + (x - bx) * u
            d.line([(bx, by + 50), ((bx + x) / 2, by + 110), (x, y)], fill=A((230, 190, 60)), width=4, joint="curve")
            diver(d, x, y, 62, now + j, 1 if x > bx else -1)
    if s["pl"] > .02:
        tag(d, (550, sy - 228), "底と同じ圧力の部屋", 44, YEL, cl(s["pl"]))
    if s["ml"] > .02:
        tag(d, (560, 470), "ここで 約1か月くらす", 50, WHITE, cl(s["ml"]))
    if s["dl"] > .02:
        q = cl(s["dl"])
        arrow(d, (1010, 560), (1010, sy + 60), YEL, 6, q, 26)
        arrow(d, (1010, 560), (1010, 780), YEL, 6, q, 26)
        tag(d, (860, 580), "深い所で 65m", 54, YEL, q)
    if s["el"] > .02:
        tag(d, (1290, by + 110 if dp < .6 else by - 104), "水中エレベーター", 42, WHITE, cl(s["el"]))
    if s["h6"] > .02:
        tag(d, (520, 620), "一度の仕事は 6時間まで", 50, YEL, cl(s["h6"]))
    if s["d3"] > .02:
        tag(d, (550, 470), "最後に 約3日かけて 地上の圧力へ", 48, YEL, cl(s["d3"]))
    _end(img, c, C_DIVE)


# ---- 圧力と泡(炭酸のびん) ----
@rgb
def draw_soda(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = base(img, (70, 84, 120), (30, 36, 60))
    op = cl(s["op"])
    for i, (x, o) in enumerate(((560, 0), (1360, 1))):
        slow = i == 0
        a = cl(s["b"]) if slow else 1.0
        if a < .02:
            continue
        d.rounded_rectangle([x - 130, 330, x + 130, 800], 44, fill=A((60, 140, 120), .55 * a), outline=A((180, 236, 220), a), width=6)
        d.polygon([(x - 130, 380), (x - 46, 240), (x + 46, 240), (x + 130, 380)], fill=A((60, 140, 120), .55 * a))
        d.rectangle([x - 116, 420, x + 116, 788], fill=A((150, 214, 226), .8 * a))
        cy = 214 - (150 * op if o else 0)
        cx = x + (90 * op if o else 0)
        if cy > 80:
            d.rounded_rectangle([cx - 54, cy - 26, cx + 54, cy + 26], 9, fill=A((224, 70, 60), a))
        n = int((60 if o else 10) * op)
        for j in range(n):
            u = (now * (.9 if o else .25) + j * .618) % 1
            r = (6 + j % 5 * 4) * (1 if o else .5)
            xx, y = x - 100 + (j * 47) % 200, 780 - 360 * u - (200 * u if o else 0) * (j % 4 == 0)
            d.ellipse([xx - r, y - r, xx + r, y + r], fill=A((240, 252, 255), .8 * a), outline=A(WHITE, a), width=2)
    tag(d, (1360, 150) if op < .3 else (1060, 190), "圧力を 一気に下げる", 48, YEL, 1)
    if s["b"] > .02:
        tag(d, (560, 130), "ゆっくり下げる", 48, WHITE, cl(s["b"]))
    _end(img, c, C_NOTE)


# ---- 湖の上で箱をつなぐ ----
@rgb
def draw_blk(img, t, c):
    s = S(c, n=1)
    now = c.seg["start"] + c.t
    d = base(img, (30, 120, 190), (10, 44, 90))
    sy = 420
    d.rectangle([0, 0, W, sy], fill=A((164, 206, 234)))
    d.polygon([(0, 300), (300, 220), (700, 310), (1100, 230), (1500, 300), (W, 210), (W, sy), (0, sy)], fill=A((92, 136, 98)))
    n = s["n"]
    bh, w = 47, 300
    cx = 960 + s["tow"] * 430
    if s["wall"] > .02:
        x = 1560
        d.rectangle([x, 120, W, 860], fill=A((178, 182, 182), cl(s["wall"])))
        for y in range(130, 860, 60):
            d.line([(x, y), (W, y)], fill=A((150, 154, 156), cl(s["wall"])), width=4)
    full = int(n + 1e-6)
    fr = n - full
    top = sy - 20 - bh                                             # いちばん上の段は水の上に出る
    tilt = s["tilt"] * math.radians(13) * (1 + .1 * math.sin(now * 2))
    R = lambda x, y: (cx + (x - cx) * math.cos(tilt) - (y - 520) * math.sin(tilt), 520 + (x - cx) * math.sin(tilt) + (y - 520) * math.cos(tilt))

    def block(i, y, a=1.0):
        q = [R(cx - w / 2, y), R(cx + w / 2, y), R(cx + w / 2, y + bh - 4), R(cx - w / 2, y + bh - 4)]
        d.polygon(q, fill=A(STEEL, a), outline=A((20, 36, 54), a))
        m_ = 3 if i < 4 else 1                                     # 下の4段は細かい部屋に分かれる
        for j in range(m_):
            x0 = cx - w / 2 + 12 + j * (w - 24) / m_
            lev = cl(s["wat"])
            q = [R(x0, y + 7), R(x0 + (w - 24) / m_ - 8, y + 7), R(x0 + (w - 24) / m_ - 8, y + bh - 11), R(x0, y + bh - 11)]
            d.polygon(q, fill=A((236, 246, 250), a))
            yy = y + 7 + (bh - 18) * (1 - lev)
            d.polygon([R(x0, yy), R(x0 + (w - 24) / m_ - 8, yy), R(x0 + (w - 24) / m_ - 8, y + bh - 11), R(x0, y + bh - 11)], fill=A((60, 150, 232), a))
    bob = 4 * math.sin(now * 1.7)
    for i in range(full):
        block(i, top + (full - 1 - i) * bh + fr * bh + bob)
    if fr > .02 and full < 8:                                      # 次の1段がクレーンでおりてくる
        y = top - (1 - fr) * 210 + bob
        block(full, y)
        d.line([(cx, 40), (cx, y)], fill=A((40, 44, 50)), width=5)
    d.rectangle([cx - 520, sy - 34, cx - 190, sy + 26], fill=A((70, 78, 92)))
    d.rectangle([cx + 190, sy - 34, cx + 520 if s["wall"] < .5 else cx + 190, sy + 26], fill=A((70, 78, 92)))
    for x in (cx - 420, cx - 300):
        man(d, x, sy - 34, 44)
    if s["cr"] > .02:
        q = cl(s["cr"])
        d.rounded_rectangle([cx - 500, sy - 120, cx - 380, sy - 34], 8, fill=A((224, 76, 54), q))
        d.line([(cx - 420, sy - 110), (cx, 40)], fill=A((224, 76, 54), q), width=14)
    d.rectangle([0, sy, W, H], fill=A((20, 96, 170), .30))
    d.line([(x, sy + 4 * math.sin(now * 2 + x * .02)) for x in range(0, W + 20, 20)], fill=A((206, 238, 255)), width=6)
    if s["hl"] > .02:
        q = cl(s["hl"])
        x = cx + w / 2 + 70
        y0, y1 = top + bob, top + 8 * bh
        arrow(d, (x, (y0 + y1) / 2), (x, y0), YEL, 7, q, 28)
        arrow(d, (x, (y0 + y1) / 2), (x, y1), YEL, 7, q, 28)
        tag(d, (x + 170, (y0 + y1) / 2), "高さ 25.5m", 54, YEL, q)
    if s["rl"] > .02:
        tag(d, (cx - 480, top + 6.2 * bh), "下の4段は 13の部屋", 46, YEL, cl(s["rl"]))
    if s["tl"] > .02:
        tag(d, (440, 560), "水を入れる ＝ 沈む", 46, (190, 230, 255), cl(s["tl"]))
        tag(d, (1480, 560), "水をぬく ＝ 浮く", 46, WHITE, cl(s["tl"]))
    _end(img, c, "箱の組み立て：国土交通省・建設機械施工（2014年12月）の資料をもとにした概念図")


# ---- お風呂の栓 ----
@rgb
def draw_tub(img, t, c):
    s = S(c, lev=.7)
    now = c.seg["start"] + c.t
    d = base(img, (196, 222, 226), (150, 186, 194))
    for i in range(0, W, 120):
        d.line([(i, 0), (i, 800)], fill=A(WHITE, .35), width=3)
    for j in range(0, 800, 120):
        d.line([(0, j), (W, j)], fill=A(WHITE, .35), width=3)
    x0, x1, y1 = 330, 1590, 700
    hi = cl(s["side"])                                             # 栓が横の高い所にあるふろ
    lv = y1 - 440 * s["lev"]
    d.rectangle([x0, lv, x1, y1], fill=A((70, 160, 226), .88))
    d.line([(x, lv + 5 * math.sin(now * 2 + x * .03)) for x in range(x0, x1 + 1, 20)], fill=A((214, 242, 255)), width=6)
    if hi < .5:
        d.line([(x0 - 14, 200), (x0 - 14, y1 + 20), (900, y1 + 20)], fill=A((246, 248, 250)), width=42, joint="curve")
        d.line([(1020, y1 + 20), (x1 + 14, y1 + 20), (x1 + 14, 200)], fill=A((246, 248, 250)), width=42, joint="curve")
        d.rectangle([905, y1 + 40, 925, 830], fill=A((170, 178, 188)))
        d.rectangle([995, y1 + 40, 1015, 830], fill=A((170, 178, 188)))
        p = s["pull"]
        y = y1 + 2 - 20 * p * (1 + .2 * math.sin(now * 9))
        d.rounded_rectangle([880, y - 28, 1040, y + 20], 12, fill=A((40, 42, 50)))
        d.line([(960, y - 28), (960 + 30 * math.sin(now), 250)], fill=A((150, 156, 166)), width=7)
        if s["push"] > .02:
            for q in (-120, 0, 120):
                b = 10 * math.sin(now * 4 + q)
                arrow(d, (960 + q * .5, lv + 60 + b), (960 + q * .5, y - 40 + b), (226, 246, 255), 22, cl(s["push"]), 52)
        if s["pull"] > .02:
            arrow(d, (1130, y - 40), (1130, 300), ORG, 20, cl(s["pull"]), 50)
            tag(d, (1390, 300), "引いても ぬけにくい", 42, YEL, cl(s["pull"]))
        if s["nm"] > .02:
            tag(d, (660, y1 - 60), "栓 ＝ 箱", 48, YEL, cl(s["nm"]))
    else:
        hy = 430
        d.line([(x1 + 14, 200), (x1 + 14, hy - 44)], fill=A((246, 248, 250)), width=42)
        d.line([(x1 + 14, hy + 44), (x1 + 14, y1 + 20), (x0 - 14, y1 + 20), (x0 - 14, 200)], fill=A((246, 248, 250)), width=42, joint="curve")
        d.rectangle([x1 + 34, hy - 50, x1 + 160, hy - 34], fill=A((170, 178, 188)))
        d.rectangle([x1 + 34, hy + 34, x1 + 160, hy + 50], fill=A((170, 178, 188)))
        if lv < hy + 30:
            for j in range(12):
                u = (now * .9 + j / 12) % 1
                x, y = x1 + 20 + 190 * u, hy + 10 + 170 * u * u
                d.ellipse([x - 16, y - 16, x + 16, y + 16], fill=A((110, 190, 246)))
        if s["nm"] > .02:
            tag(d, (960, 600), "この下の水は ぬけない", 54, YEL, cl(s["nm"]))
    _end(img, c, C_NOTE)


# ---- 穴の中から見た、湖の側 ----
@rgb
def draw_hole(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    a = _hole_tex().copy()
    img.paste(Image.fromarray(a), (0, 0))
    d = pen(img)
    op = cl(s["op"])
    x0, x1, y0, y1 = 560, 1360, 150, 760
    d.rounded_rectangle([x0, y0, x1, y1], 90, fill=A((150, 150, 144)))
    for i in range(90):                                            # けずったあと
        x, y = x0 + 30 + (i * 97) % (x1 - x0 - 60), y0 + 40 + (i * 61) % (y1 - y0 - 80)
        d.arc([x - 40, y - 24, x + 40, y + 24], 200, 340, fill=A((124, 124, 118)), width=4)
    if op > .01:                                                   # 壁がぬけて、箱の内側が見える
        r = [x0 + 400 * (1 - op), y0 + 300 * (1 - op), x1 - 400 * (1 - op), y1 - 20 * (1 - op)]
        if r[2] - r[0] > 40:
            m = Image.new("L", (W, H))
            ImageDraw.Draw(m).rounded_rectangle(r, min(90, (r[2] - r[0]) / 3), fill=255)
            b = Image.new("RGB", (W, H), (118, 138, 156))
            q = ImageDraw.Draw(b)
            for j, y in enumerate((150, 300, 450, 600)):
                q.rectangle([0, y, W, y + 148], fill=((112, 134, 154), (122, 142, 160))[j % 2])
                q.line([(0, y), (W, y)], fill=(60, 78, 94), width=6)
                for x in range(580, 1380, 44):
                    q.ellipse([x - 4, y + 12, x + 4, y + 20], fill=(70, 88, 104))
            for x in (690, 900, 1210):
                q.polygon([(x, 150), (x + 16, 150), (x + 26, 720), (x + 4, 720)], fill=(84, 96, 104))
            q.rectangle([1010, 250, 1110, 760], outline=(230, 220, 150), width=7)
            for y in range(290, 760, 46):
                q.line([(1010, y), (1110, y)], fill=(230, 220, 150), width=6)
            q.rectangle([0, 700, W, 760], fill=(92, 92, 88))
            img.paste(b, (0, 0), m)
            d = pen(img)
    if s["mac"] > .02:
        q = cl(s["mac"])
        x, y = 960 + 230 * math.sin(now * .9), 440 + 130 * math.sin(now * 1.4)
        d.line([(960, 900), (x, y)], fill=A((240, 176, 40), q), width=90)
        d.ellipse([x - 92, y - 92, x + 92, y + 92], fill=A((84, 88, 98), q))
        for j in range(16):
            an = now * 6 + j * .393
            rr = 40 + (j % 3) * 24
            px, py = x + rr * math.cos(an), y + rr * math.sin(an)
            d.ellipse([px - 11, py - 11, px + 11, py + 11], fill=A((210, 200, 170), q))
        for j in range(18):
            u = (now * 1.1 + j / 18) % 1
            px, py = x - 110 + (j * 53) % 220, y + 360 * u
            d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=A((206, 206, 198), q * (1 - u)))
    if s["men"] > .02:
        for x, k in ((640, 120), (760, 116), (1270, 122)):
            man(d, x, 800, k * cl(s["men"]))
    if s["sz"] > .02:
        q = cl(s["sz"])
        arrow(d, (960, 800), (x0, 800), YEL, 7, q, 30)
        arrow(d, (960, 800), (x1, 800), YEL, 7, q, 30)
        tag(d, (960, 800), "幅も高さも 6m", 52, YEL, q)
    if s["lab"] > .02:
        tag(d, (960, 226), "箱の内側の壁", 50, WHITE, cl(s["lab"]))
    _end(img, c, C_HOLE)


@lru_cache(maxsize=1)
def _hole_tex():
    """近くの壁ほど明るい、四角いトンネルの内側。"""
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = np.abs(xx - 960) / 960, np.abs(yy - 455) / 560
    r = np.maximum(u, v)
    rng = np.random.RandomState(6)
    n = cv2.GaussianBlur(rng.rand(H, W).astype(np.float32), (0, 0), 2.2) - .5
    ring = .06 * np.sin(1 / (r + .06) * 26)
    lamp = np.exp(-(((xx - 620) / 260) ** 2 + ((yy - 130) / 120) ** 2)) + np.exp(-(((xx - 1300) / 260) ** 2 + ((yy - 130) / 120) ** 2))
    a = np.array((206, 196, 176), np.float32) * ((.62 + .2 * (1 - r)) + n * 1.2 + ring + .5 * lamp)[..., None]
    a[yy > 760] *= .82
    return a.clip(0, 255).astype(np.uint8)


# ---- 四角い穴と丸い穴 ----
@rgb
def draw_shp(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = base(img, (150, 154, 158), (120, 124, 130))
    for y in range(0, H, 90):
        d.line([(0, y), (W, y)], fill=A((134, 138, 142)), width=4)
    if s["md"] >= 1:                                               # ためしの穴
        r = 200 * cl(s["a"])
        for j in range(5):
            q = 1 - j * .13
            g = int(90 - j * 12)
            d.ellipse([960 - r * q, 450 - r * q, 960 + r * q, 450 + r * q], fill=A((g, g, g + 4)))
        for j in range(8):
            an = j * math.pi / 4
            x, y = 960 + 246 * math.cos(an), 450 + 246 * math.sin(an)
            p = .5 + .5 * math.sin(now * 4 + j)
            d.rectangle([x - 26, y - 13, x + 26, y + 13], fill=A(YEL, cl(s["b"])))
            d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=A((230, 60, 50), cl(s["b"]) * (.4 + .6 * p)))
        man(d, 1420, 800, 160)
        tag(d, (960, 160), "ためしの穴 直径2.5m・奥行き5m", 52, YEL, cl(s["a"]))
        if s["b"] > .02:
            tag(d, (430, 720), "まわりの ひずみを測る", 48, WHITE, cl(s["b"]))
        _end(img, c, "ためしの穴：国土交通省（建設の施工企画 2013年2月）をもとにした図")
        return
    for i, x in enumerate((560, 1360)):
        a = cl(s["a"] if i == 0 else s["b"])
        if a < .02:
            continue
        for j in range(6):                                         # 力の集まり(赤いほど強い)
            e = 250 - j * 14
            col = (226, 90 + 14 * j, 60)
            sh = (.20 if i == 0 else .09) * cl(s["f"]) * (1 + .15 * math.sin(now * 3))
            if i == 0:
                d.ellipse([x - e, 440 - e, x + e, 440 + e], fill=A(col, sh))
            else:
                d.rounded_rectangle([x - e, 440 - e, x + e, 440 + e], 70, fill=A(col, sh))
        if i == 0:
            d.ellipse([x - 165, 275, x + 165, 605], fill=A((30, 32, 38), a), outline=A(WHITE, a), width=7)
        else:
            d.rounded_rectangle([x - 165, 275, x + 165, 605], 46, fill=A((30, 32, 38), a), outline=A(YEL, a), width=9)
        tag(d, (x, 690), ("丸い穴", "四角い穴")[i], 54, (WHITE, YEL)[i], a)
    if s["f"] > .02:
        tag(d, (960, 800), "このダムの計算では、四角のほうが 最大の力が小さい", 44, WHITE, cl(s["f"]))
    _end(img, c, "穴の形：国土交通省（建設の施工企画 2013年2月）。色は目安")


# ---- 量の比べ ----
def car(d, x, y, col, a=1.0, z=1.0):
    d.rounded_rectangle([x, y, x + 100 * z, y + 30 * z], 9 * z, fill=A(col, a))
    d.polygon([(x + 20 * z, y), (x + 34 * z, y - 25 * z), (x + 72 * z, y - 25 * z), (x + 86 * z, y)], fill=A(col, a))
    for q in (22, 78):
        d.ellipse([x + (q - 11) * z, y + 19 * z, x + (q + 11) * z, y + 41 * z], fill=A((24, 24, 28), a))


@rgb
def draw_cmp(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    md = int(s["md"])
    a, b = cl(s["a"]), cl(s["b"])
    d = base(img, *(((50, 78, 120), (24, 40, 66)), ((96, 76, 58), (46, 36, 30)), ((44, 96, 108), (20, 46, 58)), ((84, 88, 104), (40, 42, 54)))[(md - 1) % 4])
    d.rectangle([0, 800, W, H], fill=A((20, 24, 32), .7))
    if md == 1:                                                    # 壁1枚を押す力 = 車840台
        d.rounded_rectangle([1180, 260, 1560, 640], 24, fill=A((176, 180, 184)), outline=A((90, 94, 100)), width=6)
        tx(d, (1370, 450), "6m × 6m", 54, (40, 44, 52), 1)
        for y in (330, 450, 570):
            x = 1160 + 10 * math.sin(now * 4 + y)
            arrow(d, (x - 190, y), (x, y), (150, 220, 255), 26, a, 60)
        n = int(42 * b)
        for i in range(n):
            car(d, 130 + (i % 7) * 116, 300 + (i // 7) * 74, ((214, 70, 60), (236, 236, 236), (70, 130, 210), (240, 190, 60))[i % 4])
        tag(d, (1370, 200), "約1300トン", 74, YEL, a)
        tag(d, (530, 200), "乗用車 840台ぶん", 60, WHITE, b)
        tx(d, (530, 770), "1台の絵 ＝ 20台", 36, WHITE, b)
        _end(img, c, "自分で計算：水面133m・穴の真ん中98m・広さ36m²。車は1.5トン")
    elif md == 2:                                                  # 受けとめられる量
        h1, h2 = 4.6 * 75 * a, 4.6 * 98 * b
        d.rectangle([520, 780 - h1, 820, 780], fill=A((90, 170, 236)))
        d.rectangle([1100, 780 - h2, 1400, 780], fill=A((90, 170, 236), 1 if b > .01 else 0))
        if b > .8:
            d.rectangle([1100, 780 - h2, 1400, 780 - 4.6 * 75], fill=A((255, 190, 60)))
        tag(d, (670, 780 - h1 - 54), "7500万m³", 62, WHITE, a)
        tag(d, (1250, 780 - h2 - 54), "最大 9800万m³", 62, YEL, b)
        tx(d, (670, 826), "工事の前", 40, WHITE, a)
        tx(d, (1250, 826), "工事のあと", 40, WHITE, b)
        _end(img, c, "大雨の季節に受けとめられる水の量：国土交通省")
    elif md == 3:                                                  # ほり出したコンクリート
        n = 29 * a
        for i in range(29):
            x, y = 130 + (i % 8) * 214, 300 + (i // 8) * 132
            d.polygon([(x, y), (x + 34, y - 46), (x + 190, y - 46), (x + 156, y)], fill=A((240, 244, 248), .9))
            if i < n:
                d.polygon([(x + 9, y - 4), (x + 36, y - 42), (x + 180, y - 42), (x + 152, y - 4)], fill=A((160, 162, 160)))
        tag(d, (960, 180), "5つの穴で 25mプール 約29杯", 58, YEL, cl(a * 2))
        if b > .02:
            tag(d, (1510, 745), "それでも ダム全体の 約1％", 42, WHITE, b)
        _end(img, c, "自分で計算：ほる量 1万910m³（国土交通省ほか）÷ 375m³。ダム全体は111万9000m³")
    elif md == 4:                                                  # 川の水位
        d.rectangle([0, 420, W, 800], fill=A((110, 92, 70)))
        d.polygon([(420, 420), (700, 760), (1220, 760), (1500, 420)], fill=A((40, 52, 74)))
        yy = lambda v: 760 - 340 * v
        v = .86 - .14 * a - .10 * b
        q = 280 * v
        d.polygon([(700 - q, yy(v)), (1220 + q, yy(v)), (1220, 760), (700, 760)], fill=A((84, 150, 214)))
        d.line([(x, yy(v) + 3 * math.sin(now * 2 + x * .03)) for x in range(int(700 - q), int(1220 + q), 20)], fill=A((214, 240, 255)), width=6)
        for x in (130, 270, 1600, 1750):
            d.rectangle([x, 330, x + 100, 420], fill=A((226, 214, 190)))
            d.polygon([(x - 14, 332), (x + 50, 280), (x + 114, 332)], fill=A((156, 70, 56)))
        if a > .02:
            d.line([(700 - 280 * .86, yy(.86)), (1220 + 280 * .86, yy(.86))], fill=A(RED, a), width=5)
        if s["l1"] > .02:
            tag(d, (960, 250), "ダムがおさえた分 約1.3m", 54, YEL, cl(s["l1"]))
        if s["l2"] > .02:
            tag(d, (960, 250), "さらに 約0.5〜1.0m 低く", 54, YEL, cl(s["l2"]))
        _end(img, c, "下流の宮之城地区の水位：国土交通省。断面は概念図")
