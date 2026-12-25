"""コラの穴の回の図(後半)。therm 深さと温度／ktb ドイツの穴／squeeze 穴の輪切りと、つまる道具／press 1平方cm にのる重さ／china 砂漠の穴と日数／ocean 陸と海の地殻／moon 月と足の下。"""
import math
import sys

import numpy as np
import tfig
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, rgb, tag, tx
from naze import stage as sg

_s = sys.modules["scene"]                                         # 読みかけの scene.py
S, has, pulse, show, cross, quest, plain = _s.S, _s.has, _s.pulse, _s.show, _s.cross, _s.quest, _s.plain
rock, derrick, bit, cracks = _s.rock, _s.derrick, _s.bit, _s.cracks
BLU, STEEL, C_NOTE, RIM, DARK = _s.BLU, _s.STEEL, _s.C_NOTE, _s.RIM, _s.DARK
MUD = (150, 108, 66)
C_KTB = "ドイツの穴（KTB）の技術者たちの記事（1995）をもとにした図。横の動きは強調"


@rgb
def draw_therm(img, t, c):
    s = S(c)
    d = tfig.bg(img, (34, 40, 54))
    x0, y0, x1, y1 = 420, 170, 1640, 860

    def P(temp, z):
        return x0 + (x1 - x0) * temp / 230, y0 + (y1 - y0) * z / 12.6

    ax = cl(s["ax"])
    for T in (0, 50, 100, 150, 200):
        x = P(T, 0)[0]
        d.line([(x, y0), (x, y0 + (y1 - y0) * ax)], fill=A(WHITE, .22), width=3)
        tx(d, (x, y0 - 32), f"{T}℃", 38, WHITE, ax)
    for z in (0, 3, 6, 9, 12):
        y = P(0, z)[1]
        d.line([(x0, y), (x0 + (x1 - x0) * ax, y)], fill=A(WHITE, .22), width=3)
        tx(d, (x0 - 24, y), f"{z}km", 38, WHITE, ax, anchor="rm")
    p6 = (75, 6)
    d.line([P(0, 0), P(75 * ax, 6 * ax)], fill=A(ORG, ax), width=11)
    for key, g, col, n in (("exp", 16, (150, 190, 240), "予想 1kmで 16℃"), ("act", 20, (255, 110, 70), "実さい 1kmで 20℃")):
        k = cl(s[key])
        if k > .02:
            z = 6 + 6.262 * k
            q = P(p6[0] + g * (z - 6), z)
            d.line([P(*p6), q], fill=A(col), width=13)
            r = 13 + 6 * pulse(c, 4)
            d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=A(col))
            tag(d, (q[0] - 390, q[1] - 50) if key == "exp" else (q[0] + 20, q[1] - 220), n, 46, col, cl(k * 2 - 1) * (1 - cl(s["oil"] * 2) * (key == "act")))
    if s["oil"] > .02:
        x = P(180, 0)[0]
        d.line([(x, y0), (x, y1)], fill=A(YEL, s["oil"]), width=7)
        tag(d, (x - 60, 330), "天ぷらの油 180℃", 46, YEL, s["oil"])
    tfig.end(img, c, "上がり方の数字は現場の技術者の記事。6km より上の線は目安")


@rgb
def draw_ktb(img, t, c):
    s = S(c)
    a = rock("gn") * .92
    k, y0 = 58.0, 150

    def y(z):
        return y0 + z * k

    a = np.where(np.arange(H)[:, None, None] < y0, tfig.sky(0), a)
    u = (np.clip((np.arange(H, dtype=np.float32) - y0) / k / 12, 0, 1) ** 1.5 * .5)[:, None, None]
    a = a * (1 - u) + np.array([240, 90, 40], np.float32) * u
    d = show(img, a)
    for z in range(0, 13, 2):
        d.line([(150, y(z)), (190, y(z))], fill=A(WHITE, .9), width=4)
        tx(d, (142, y(z)), "0" if z == 0 else f"{z}km", 32, WHITE, .95, anchor="rm")
    d.line([(190, y0), (190, y(12.6))], fill=A(WHITE, .9), width=4)
    if s["goal"] > .02:
        d.rectangle([240, y(10), 1700, y(12)], fill=A((255, 60, 30), .34 * s["goal"] * (.8 + .2 * pulse(c))), outline=A(YEL, s["goal"]), width=5)
        tag(d, (1480, y(11)), "目標 300℃", 62, YEL, s["goal"])
    derrick(d, 960, y0, 118)
    dep, bend = s["dp"], cl(s["bend"])

    def off(z, amp):
        return 960 + amp * cl((z - 7.4) / 1.7) ** 1.3

    def hole(z0, z1, amp, a_=1.0, pipe=True):
        if z1 <= z0:
            return
        p = [(off(z, amp), y(z)) for z in np.linspace(z0, z1, 24)]
        d.line(p, fill=A(RIM, a_), width=30, joint="curve")
        d.line(p, fill=A(DARK, a_), width=24, joint="curve")
        if pipe:
            d.line(p, fill=A(STEEL, a_), width=9, joint="curve")

    side = s["side"]
    hole(0, min(dep, 8.328), 120 * bend, 1, side < .02)
    tip = (off(dep, 120 * bend), y(dep))
    if side > .02:
        z1 = 7.39 + (8.73 - 7.39) * cl(side)
        hole(7.39, z1, 34, 1, side < 1.02)
        tip = (off(z1, 34), y(z1))
    if side > 1.02:
        z1 = 8.625 + .04 + (9.101 - 8.665) * cl(side - 2)
        hole(0, max(8.7, z1), 46, 1)
        tip = (off(z1, 46), y(z1))
    bit(d, tip[0], tip[1], 19, t)
    if s["stuck"] > .02 and side < .5:
        r = 40 + 12 * pulse(c, 5)
        x_ = off(7.523, 120)
        d.ellipse([x_ - r, y(7.523) - r, x_ + r, y(7.523) + r], outline=A(RED, s["stuck"]), width=9)
        tag(d, (x_ + 260, y(7.0)), "引っかかる", 52, RED, s["stuck"])
    if bend > .02 and s["stuck"] < .02:
        tag(d, (1500, y(8.3)), "北へ それる", 54, ORG, bend)
    if 1.02 < side < 2.02:
        tag(d, (680, y(8.7)), "また くずれる", 54, RED, cl((side - 1) * 3))
    if s["auto"] > .02:
        x, yy, q = 1420, y(5.2), cl(s["auto"])
        d.rounded_rectangle([x - 200, yy - 90, x + 200, yy + 90], 18, fill=A((40, 60, 84), q), outline=A(YEL if s["dead"] < .5 else RED, q), width=6)
        d.line([(x - 130, yy - 30), (x - 130, yy + 50)], fill=A(WHITE, q), width=8)
        on = math.sin(t * 6) > -.2 and s["dead"] < .5
        d.ellipse([x - 146, yy - 58, x - 114, yy - 26], fill=A((110, 240, 130) if on else (80, 80, 84), q))
        tx(d, (x + 40, yy), "まっすぐ掘る", 38, WHITE, q, anchor="mb")
        tx(d, (x + 40, yy + 10), "自動の装置", 38, WHITE, q, anchor="mt")
        d.line([(x - 200, yy), (985, y(min(dep, 7.4)))], fill=A(WHITE, .5 * q), width=4)
        cross(d, x, yy, 84, s["dead"], 18)
    if s["temp"] > .02:
        tag(d, (tip[0] + 270, tip[1] - 60), "約265℃", 66, RED, s["temp"])
    if s["cable"] > .02:
        q = cl(s["cable"])
        xx = 560
        d.line([(xx, y0 - 60), (xx, y(4.2))], fill=A(WHITE, q), width=6)
        d.line([(xx + 4, y(4.6)), (xx - 6, y(6)), (xx + 6, y(8)), (xx, y(10))], fill=A((255, 150, 120), q), width=6, joint="curve")
        d.ellipse([xx - 16, y(10) - 24, xx + 16, y(10) + 24], fill=A(YEL, q))
        tag(d, (xx, y(3)), "ケーブルも 切れる", 48, (255, 190, 160), q)
    tfig.base_end(img, c, C_KTB)


def _jam(img, t, c, s):
    """穴の中をまっすぐ見た所。道具が入らない。"""
    d = show(img, rock("gn") * .9)
    rd = cl(s["redrill"])
    n = _s.noise(60, 60, 14)[:, 0]
    L, R = [], []
    for y in range(0, H + 20, 20):
        bulge = (70 + 60 * n[min(y, H - 1)]) * math.exp(-((y - 640) / 170) ** 2)
        k = bulge * (1 - rd * (1 if y < 330 + 700 * rd else 0))
        L.append((800 + k, y))
        R.append((1120 - k, y))
    d.polygon(L + R[::-1], fill=A(MUD), outline=A((60, 40, 24)))
    if s["redrill"] > .02:
        yb = 330 + 600 * rd
        d.rectangle([930, 0, 990, yb - 90], fill=A(STEEL))
        bit(d, 960, min(yb, 900), 120, t * 1.5)
        tag(d, (1430, 460), "もう一度 掘る", 60, YEL, rd)
    else:
        q = cl(s["tool"])
        yy = 150 + 300 * q + 9 * math.sin(t * 7) * (q > .95)
        d.line([(960, 0), (960, yy - 100)], fill=A(WHITE), width=7)
        d.rounded_rectangle([845, yy - 110, 1075, yy + 80], 26, fill=A(YEL), outline=A((70, 50, 20)), width=6)
        tag(d, (1430, 460), "入らない", 70, RED, cl(q * 3 - 2))
    tfig.end(img, c, "記事の記述をもとにした想像図")


@rgb
def draw_squeeze(img, t, c):
    s = S(c)
    if has(c, "tool") or c.seg["scene"]["st"].get("redrill"):
        return _jam(img, t, c, s)
    d = show(img, rock("gn") * .95)
    x, y, r = 960, 500, 215
    fall, ov, cave = cl(s["fall"]), cl(s["oval"]), cl(s["cave"])
    rng = np.random.default_rng(6)
    if max(fall, s["arr"]) > .02:
        for i in range(26):                                      # まわりの割れ目
            an = i * 2 * math.pi / 26 + rng.uniform(-.1, .1)
            q = [(x + v * math.cos(an + rng.uniform(-.09, .09)), y + v * math.sin(an + rng.uniform(-.09, .09))) for v in np.linspace(r + 12, r + rng.uniform(110, 280), 5)]
            d.line(q, fill=A((34, 28, 30), .8), width=6, joint="curve")
    pts = []
    for i in range(120):
        an = i * math.pi / 60
        side = abs(math.cos(an)) ** 6
        rr = r + (150 * ov + 60 * fall) * side + 40 * fall * max(0, math.sin(an * 7)) * side
        rr += cave * 95 * (math.exp(-((an - .8) / .22) ** 2) + math.exp(-((an - 3.9) / .25) ** 2))
        pts.append((x + rr * math.cos(an), y + rr * math.sin(an)))
    d.polygon(pts, fill=A(MUD if s["mud"] > .5 else (26, 24, 28)), outline=A(RIM))
    d.line(pts + pts[:1], fill=A(RIM), width=6)
    if fall > .02:                                               # くずれた岩
        for i in range(16):
            sg_ = -1 if i % 2 else 1
            u = cl(fall * 1.6 - rng.uniform(0, .6))
            xx = x + sg_ * (r + 40 - 150 * u + rng.uniform(-30, 30))
            yy = y + rng.uniform(-90, 90) + 70 * u
            q = rng.uniform(16, 38)
            d.polygon([(xx - q, yy), (xx - q * .2, yy - q), (xx + q, yy - q * .3), (xx + q * .4, yy + q * .8)], fill=A((168, 146, 138)), outline=A((70, 60, 58)))
    if s["arr"] > .02:                                           # まわりから押す力と、泥水が押し返す力
        w_ = 12 * pulse(c, 4)
        for i in range(8):
            an = i * math.pi / 4 + .39
            f = r + 170 * abs(math.cos(an)) ** 6 * ov
            p, q = f + 250, f + 60 - w_
            arrow(d, (x + p * math.cos(an), y + p * math.sin(an) * .86), (x + q * math.cos(an), y + q * math.sin(an) * .95), RED, 24, s["arr"], 66)
            if s["mud"] > .02 and s["pipe"] < .02:
                arrow(d, (x + 70 * math.cos(an), y + 70 * math.sin(an)), (x + 160 * math.cos(an), y + 160 * math.sin(an)), WHITE, 9, s["mud"], 30)
        tag(d, (1560, 230), "まわりの岩", 50, RED, s["arr"] * (1 - cl(ov + cave)))
    tag(d, (x, y), "泥水", 48, WHITE, s["mud"] * (1 - cl(s["pipe"] * 3)) * (1 - ov))
    if cave > .02:
        tag(d, (1520, 800), "くぼみ", 54, YEL, cave)
    if ov > .02:
        tag(d, (x, 820), "まる → だ円", 60, YEL, ov * (1 - cl(s["pipe"])))
    if s["pipe"] > .02:
        q = cl(s["pipe"])
        xx = x + 170 * q
        d.ellipse([xx - 74, y - 74, xx + 74, y + 74], fill=A(STEEL, q), outline=A((80, 86, 94), q), width=8)
        d.ellipse([xx - 44, y - 44, xx + 44, y + 44], fill=A((60, 46, 34), q))
        tag(d, (x, 820), "管が つかまる", 60, RED, q)
        cross(d, xx, y, 90, s["cut"], 20)
    quest(d, c, s["q"], (x, y), 230)
    tfig.end(img, c, "穴を輪切りにした概念図。形の変わり方は強調")


def car(d, x, y, w, col, a=1.0):
    h = w * .34
    d.rounded_rectangle([x - w / 2, y - h * .72, x + w / 2, y - h * .18], int(h * .2), fill=A(col, a), outline=A((30, 30, 34), a), width=3)
    d.polygon([(x - w * .28, y - h * .7), (x - w * .17, y - h * 1.12), (x + w * .16, y - h * 1.12), (x + w * .3, y - h * .7)], fill=A(col, a), outline=A((30, 30, 34), a))
    d.polygon([(x - w * .22, y - h * .72), (x - w * .14, y - h * 1.04), (x + w * .13, y - h * 1.04), (x + w * .22, y - h * .72)], fill=A((180, 214, 236), a))
    for q in (-.28, .28):
        r = h * .24
        d.ellipse([x + w * q - r, y - 2 * r, x + w * q + r, y], fill=A((24, 24, 28), a))


@rgb
def draw_press(img, t, c):
    s = S(c)
    k = cl(s["col"])
    if has(c, "car") and s["car"] > .02:
        q = cl(s["car"])
        d = tfig.bg(img, (52, 58, 72))
        x = 960
        d.rounded_rectangle([x - 118, 640, x + 118, 900], 90, fill=A((236, 190, 160)), outline=A((170, 120, 96)), width=6)
        d.rounded_rectangle([x - 78, 668, x + 78, 800], 56, fill=A((250, 222, 206)), outline=A((200, 150, 130)), width=6)
        tag(d, (x + 330, 760), "つめ 約1cm²", 50, WHITE, 1)
        for i, col in enumerate(((210, 80, 70), (90, 150, 210))):
            u = sg.ease(cl(q * 1.6 - i * .6))
            car(d, x, 640 - 172 * i - 320 * (1 - u), 420, col, cl(u * 3))
        return tfig.end(img, c, "岩の密度 2.75 で計算した目安。車は1台 約1.7トンとして")
    a = np.where(np.arange(H)[:, None, None] < 150, tfig.sky(0), rock("gn") * .8)
    d = show(img, a)
    x, w = 1060, 52
    d.rectangle([x - w, 150, x + w, 150 + 640 * k], fill=A(YEL, .5), outline=A(YEL), width=6)
    for i in range(4):
        yy = 190 + ((t * 130 + i * 160) % 600)
        if yy < 100 + 640 * k:
            arrow(d, (x, yy - 60), (x, yy + 20), WHITE, 14, .9, 44)
    d.rectangle([x - w, 790, x + w, 830], fill=A(RED, k), outline=A(WHITE, k), width=4)
    tag(d, (x + 330, 460), "12km ぶんの岩", 56, WHITE, k)
    tag(d, (x + 300, 812), "1cm² の広さ", 52, RED, cl(k * 2 - 1))
    tfig.end(img, c, "岩の密度 2.75 で計算した目安。柱の太さは強調")


@rgb
def draw_china(img, t, c):
    s = S(c)
    X = np.arange(W, dtype=np.float32)
    Y = np.arange(H, dtype=np.float32)[:, None]
    a = np.broadcast_to(tfig.sky(0), (H, W, 3)).copy()
    for i, (y0, amp, col) in enumerate(((250, 40, (226, 190, 130)), (290, 30, (212, 172, 108)), (330, 16, (196, 152, 92)))):
        a = np.where((Y > y0 + amp * np.sin(X / (150 + 60 * i) + i * 2))[..., None], np.array(col, np.float32), a)
    a = np.where((Y > 350)[..., None], rock("up") * np.array([1.3, 1.1, .85], np.float32), a)
    hot = cl(s["hot"])
    u = np.clip((Y - 350) / 520, 0, 1)[..., None] ** 2 * hot * .8
    a = a * (1 - u) + np.array([250, 80, 30], np.float32) * u
    d = show(img, a)
    x = 560
    derrick(d, x, 350, 170)
    dep = cl(s["dp"])
    y1 = 350 + 500 * dep
    if dep > .01:
        d.rectangle([x - 17, 350, x + 17, y1], fill=A(DARK), outline=A(RIM), width=3)
        d.line([(x, 350), (x, y1 - 10)], fill=A(STEEL), width=8)
        bit(d, x, y1, 23, t)
    tag(d, (x + 440, 190), "中国 タリム盆地の砂漠", 48, WHITE, s["map_"] * (1 - cl(dep * 6)))
    tag(d, (1240, 560), "12,000m まで掘れる機械", 58, YEL, s["rig"] * (1 - cl(s["bar"] * 2)))
    if s["bar"] > .02:
        k, la = cl(s["bar"]), cl(s["last"])
        x0, x1, yy = 860, 1760, 520
        m_ = x0 + (x1 - x0) * 280 / 580
        d.rounded_rectangle([x0 - 40, 380, x1 + 40, 760], 20, fill=A((18, 24, 34), .86 * k))
        d.rectangle([x0, yy, x0 + (m_ - x0) * k, yy + 100], fill=A((110, 170, 220)))
        d.rectangle([m_, yy, m_ + (x1 - m_) * k, yy + 100], fill=A((110, 170, 220) if la < .3 else RED))
        tx(d, (1310, 440), "580日あまり", 56, WHITE, k * (1 - cl(la * 2)))
        la = cl(la * 2 - 1)
        tx(d, ((x0 + m_) / 2, 440), "10,000mまで", 46, WHITE, la)
        tx(d, ((x1 + m_) / 2, 440), "最後の 910m", 50, YEL, la)
        tx(d, ((x0 + m_) / 2, 690), "約280日", 48, WHITE, la)
        tx(d, ((x1 + m_) / 2, 690), "約300日", 60, YEL, la)
    tag(d, (x + 270, 812), "210℃を 超える", 56, RED, hot)
    tfig.end(img, c, "中国工程院が伝えた数字（2025年）をもとにした図")


@rgb
def draw_ocean(img, t, c):
    s = S(c)
    k = 15.0                                                     # 1km の画素
    X = np.arange(W, dtype=np.float32)
    Y = np.arange(H, dtype=np.float32)[:, None]
    sea, y0 = cl(s["sea"]), 200
    u = 1 / (1 + np.exp(-(X - 900) / 60))                        # 0 陸 / 1 海
    surf = y0 + u * 4.0 * k
    moho = y0 + 40 * k * (1 - u) + u * (4.0 + 5.8) * k
    a = np.where((Y < y0)[..., None], tfig.sky(0), np.array([40, 110, 180], np.float32))
    a = np.where((Y >= surf)[..., None], rock("gn") * (1 - u[None, :, None] * .45), a)
    mant = np.array([206, 92, 44], np.float32) * (1 + .10 * np.sin(X / 60 + Y / 40 + t * .5))[..., None]
    a = np.where((Y >= moho)[..., None], mant, a)
    if sea < .99:                                                # 海の側は、話が出るまで暗く
        a = a * (1 - .72 * (1 - sea) * u)[None, :, None]
    d = show(img, a)
    q = cl(s["l40"])
    arrow(d, (330, y0), (330, y0 + 40 * k), WHITE, 9, q, 34)
    tag(d, (520, 470), "約40km", 64, WHITE, q * (1 - cl(s["ship"])))
    d.rectangle([560, y0, 566, y0 + 12.262 * k], fill=A(YEL))
    derrick(d, 563, y0, 70)
    plain(d, (700, y0 + 12 * k), "コラの穴", 40, YEL)
    if sea > .02:
        yy = y0 + 4 * k
        arrow(d, (1780, yy), (1780, yy + 5.8 * k), WHITE, 8, sea * (1 - cl(s["ship"])) + cl(s["mantle"]) * sea, 26)
        tag(d, (1680, yy + 150), "5〜6km", 60, WHITE, sea * (1 - cl(s["ship"])))
        if s["mantle"] > .02:
            tag(d, (1300, 640), "掘りぬいて 届いた穴は まだ無い", 52, YEL, s["mantle"])
        elif s["ship"] < .02:
            plain(d, (1300, 640), "マントル", 52, WHITE, sea)
    if s["ship"] > .02 and s["mantle"] < .02:                    # 船と海底の穴(拡大の窓)
        q = cl(s["ship"])
        x0, y1, x1, y2 = 1010, 330, 1830, 880
        d.rounded_rectangle([x0, y1, x1, y2], 18, fill=A((40, 110, 180), q), outline=A(WHITE, q), width=5)
        yb, km = 520, 53
        d.rectangle([x0 + 5, yb, x1 - 5, y2 - 6], fill=A((150, 128, 116), q))
        for i in range(6):
            d.line([(x0 + 5, yb + 40 + i * 55), (x1 - 5, yb + 20 + i * 55)], fill=A((120, 100, 92), q * .7), width=6)
        sx = x0 + 250
        d.polygon([(sx - 130, y1 + 62), (sx + 130, y1 + 62), (sx + 100, y1 + 100), (sx - 110, y1 + 100)], fill=A((230, 236, 240), q))
        d.rectangle([sx + 50, y1 + 34, sx + 104, y1 + 62], fill=A((230, 236, 240), q))
        derrick(d, sx - 20, y1 + 62, 54, q, (210, 90, 50))
        dep = 3.2625 * cl(s["dp"])
        if s["crk"] > .02:
            cracks(d, sx + 60, yb + 230, 9, 5, s["crk"], .42, 0)
        d.line([(sx - 20, y1 + 100), (sx - 20, yb + dep * km)], fill=A(DARK), width=16)
        d.line([(sx - 20, y1 + 100), (sx - 20, yb + dep * km)], fill=A(YEL), width=8)
        bit(d, sx - 20, yb + dep * km + 8, 15, t)
        tag(d, (sx + 330, yb + 3.26 * km), "3,262m 科学の最深", 44, YEL, s["rec"])
        if s["tgt"] > .02:
            yy = yb + 5.2 * km
            for xx in range(int(x0) + 30, int(x1) - 40, 50):
                d.line([(xx, yy), (xx + 28, yy)], fill=A(RED, s["tgt"]), width=6)
            tag(d, (sx + 330, yy - 2), "目標 5,200m", 46, (255, 170, 150), s["tgt"])
    tfig.base_end(img, c, "陸と海の地殻の厚さの概念図（JAMSTEC・USGS 1986 の要約）")


@rgb
def draw_moon(img, t, c):
    s = S(c)
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array([8, 12, 28], np.float32) * (1 - yy) + np.array([26, 36, 66], np.float32) * yy, (H, W, 3)).copy()
    d = show(img, a)
    rng = np.random.default_rng(2)
    for i in range(150):
        x, y = rng.uniform(0, W), rng.uniform(100, 620)
        r = rng.uniform(1, 2.6) * (.7 + .3 * math.sin(t * 2 + i))
        d.ellipse([x - r, y - r, x + r, y + r], fill=A(WHITE, .8))
    ex, ey, mx, my = 330, 560, 1600, 300
    d.ellipse([ex - 120, ey - 120, ex + 120, ey + 120], fill=A((50, 110, 190)), outline=A((150, 200, 250)), width=5)
    d.ellipse([ex - 60, ey - 80, ex + 30, ey - 10], fill=A((90, 150, 90)))
    d.ellipse([ex - 10, ey + 10, ex + 80, ey + 70], fill=A((90, 150, 90)))
    d.ellipse([mx - 62, my - 62, mx + 62, my + 62], fill=A((226, 224, 210)))
    for dx, dy, r in ((-20, -14, 13), (18, 10, 17), (-8, 28, 9)):
        d.ellipse([mx + dx - r, my + dy - r, mx + dx + r, my + dy + r], fill=A((190, 188, 176)))
    g = cl(s["go"])
    p = [(ex + 90 + (mx - ex - 160) * u, ey - 70 + (my - ey + 70) * u - 130 * math.sin(math.pi * u)) for u in np.linspace(0, g, 40)]
    if len(p) > 1 and g > .02:
        d.line(p, fill=A(YEL), width=7, joint="curve")
        q = p[-1]
        d.ellipse([q[0] - 13, q[1] - 13, q[0] + 13, q[1] + 13], fill=A(WHITE))
    tag(d, (1010, 250), "約38万km", 56, WHITE, cl(g * 2 - 1))
    k = cl(s["down"])
    if k > .02:
        x0, x1, y = 760, 1700, 700
        d.rounded_rectangle([x0 - 60, y - 130, x1 + 60, y + 120], 18, fill=A((18, 24, 36), .9 * k), outline=A(WHITE, .5 * k), width=3)
        d.line([(x0, y + 24), (x1, y + 24)], fill=A((150, 160, 176), k), width=8)
        x = x0 + (x1 - x0 - 230) * cl(k * .9 + .02 * c.t)
        for i in range(3):
            d.rounded_rectangle([x + i * 78, y - 34, x + i * 78 + 72, y + 14], 8, fill=A((236, 240, 244), k))
            d.rectangle([x + i * 78 + 6, y - 24, x + i * 78 + 64, y - 6], fill=A((80, 130, 180), k))
        tx(d, ((x0 + x1) / 2, y - 86), "足の下は 12km", 56, YEL, k)
        tx(d, ((x0 + x1) / 2, y + 78), "電車なら 十数分", 42, WHITE, k)
    tfig.end(img, c, "距離と大きさの比は目安")


# ---- 場所の地図(国の形だけ) ----
def _lands():
    from naze import worldmap as wm
    out = []
    for code, polys in wm.countries().items():
        for p in polys:
            q = np.array(p, np.float64)[:, :2]
            if len(q) > 12 and q[:, 0].max() > -30 and q[:, 0].min() < 80 and q[:, 1].max() > 38:
                out.append((code, q))
    return out


LANDS = []


@rgb
def draw_pmap(img, t, c):
    s = S(c, x=30., y=69., w=900.)
    if not LANDS:
        LANDS.extend(_lands())
    k = W / s["w"]                                               # 画素/km
    kx = 111.32 * math.cos(math.radians(s["y"])) * k

    def P(lo, la):
        return W / 2 + (lo - s["x"]) * kx, 500 - (la - s["y"]) * 110.95 * k

    d = show(img, tfig.tex((40, 92, 140), 4, 260, .16))
    for code, q in LANDS:
        x, y = W / 2 + (q[:, 0] - s["x"]) * kx, 500 - (q[:, 1] - s["y"]) * 110.95 * k
        if x.max() < -50 or x.min() > W + 50 or y.max() < -50 or y.min() > H + 50:
            continue
        col = (196, 178, 132) if code in ("RUS", "DEU") else (150, 158, 122)
        d.polygon(list(zip(x, y)), fill=A(col), outline=A((60, 66, 60)))
    for lo in range(-40, 90, 1):                                 # 北極圏の線
        a, b = P(lo, 66.56), P(lo + .55, 66.56)
        d.line([a, b], fill=A((190, 226, 255)), width=5)
    for n, lo, la in (("ノルウェー", 22.5, 69.0), ("フィンランド", 27, 66.0), ("ロシア", 36, 66.9), ("ドイツ", 10.2, 51.2), ("ポーランド", 19.5, 52.2), ("フランス", 4, 48)):
        x, y = P(lo, la)
        if 120 < x < W - 120 and 130 < y < 840:
            tx(d, (x, y), n, 42, WHITE, .9)
    for key, n, lo, la in (("kola", "コラの穴", 30.61, 69.396), ("ger", "ドイツの穴", 12.12, 49.816)):
        q = cl(s[key])
        x, y = P(lo, la)
        if q > .02 and 150 < y < 780 and 220 < x < W - 220:
            r = 20 + 26 * pulse(c, 4)
            d.ellipse([x - r, y - r, x + r, y + r], outline=A(YEL, q), width=6)
            d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=A(RED, q), outline=A(WHITE, q), width=4)
            tag(d, (x, y - 84), n, 60, YEL, q)
    x, y = P(s["x"] + s["w"] * .0032, 66.56)
    if s["kola"] > .02 and y < 800 and s["w"] < 1000 and s["x"] > 25:
        tag(d, (1560, y - 46), "北極圏の線", 40, (190, 226, 255), s["kola"])
    tfig.base_end(img, c, "国の形: Natural Earth")
