"""図 3 つ: steps 松本の近くの階段のような地面／dna 川ごとに別れた虫／year 230万年を 1 年にした暦と、年代の説のちがい。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

from base import A, RED, WHITE, YEL, arrow, cl, end as base_end, lerp, paste, rgb, tag, tx
from kcom import OLD
from kcut import stone
from naze import kit
from naze import stage as sg
from naze.config import H, W
from naze.kit import state

MIYA, TAKA, AZU = (130, 190, 255), (150, 232, 150), OLD


def end(img, c, credit):
    """図が止まって見えないように、ゆっくり寄り引きしてから出典をのせる。"""
    t, z = c.t, 1.016 + .012 * math.sin(c.t * .55)
    m = np.float32([[z, 0, W / 2 * (1 - z) + 7 * math.cos(t * .55)], [0, z, H / 2 * (1 - z)]])
    img.paste(Image.fromarray(cv2.warpAffine(np.asarray(img), m, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)), (0, 0))
    base_end(img, c, credit)


@lru_cache(maxsize=4)
def wall(col):
    n = kit._vnoise(H, W, 260, 7, 5)
    n = n / np.abs(n).max()
    yy = np.linspace(1.2, .7, H, dtype=np.float32)[:, None]
    return Image.fromarray(np.clip(np.array(col, np.float32) * ((1 + n * .22) * yy)[..., None], 0, 255).astype(np.uint8))


# ---- 階段のような地面 ----
TE0 = dict(age=0., exp=0., no=0., yes=0., flow=0., names=1., look=0.)
STEP = [(0, 400), (430, 510), (860, 620), (1290, 730)]           # 左の x と、平らな面の y。右ほど新しい


@lru_cache(maxsize=1)
def ground():
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.broadcast_to(np.array((128, 168, 210), np.float32) * (1 - yy) + np.array((222, 230, 232), np.float32) * yy, (H, W, 3)).copy()
    n0 = kit._vnoise(H, W, 90, 16, 2)
    n0 = n0 / np.abs(n0).max()
    xs = np.arange(W)
    far = 360 + 60 * np.sin(xs * .004) + 34 * np.sin(xs * .013 + 1)
    g = np.interp(xs, [0, 396, 430, 826, 860, 1256, 1290, 1640, 1668, 1920], [400, 404, 506, 512, 614, 622, 726, 732, 800, 800]).astype(np.float32)
    Y = np.arange(H)[:, None]
    a = np.where((Y > far)[..., None], np.array((118, 142, 150), np.float32) * (1 + .12 * n0[..., None]), a)
    de = Y - g[None]
    ly = np.where(de < 74, .5 + .5 * n0, 0)
    col = np.where((de < 74)[..., None], np.array((176, 156, 118), np.float32) * (.8 + .35 * ly[..., None]), np.array((112, 100, 92), np.float32) * (1 + .25 * n0[..., None]))
    col = np.where((de < 14)[..., None], np.array((104, 146, 72), np.float32) * (1 + .2 * n0[..., None]), col)
    a = np.where((de > 0)[..., None], col, a)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    rg = np.random.default_rng(3)
    for i in range(330):                                         # 段ごとの川原の石
        x = int(rg.uniform(0, 1630))
        r = int(rg.uniform(5, 12))
        paste(im, stone(r, int(rg.integers(0, 24))), x, float(g[min(x + r, W - 1)]) + rg.uniform(18, 60) - r)
    return im


@rgb
def draw_steps(img, t, c):
    s = state(c, TE0)
    img.paste(ground(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for i in range(12):                                          # 今の川
        x = 1690 + (i * 61 + c.t * 120) % 250
        d.line([(x, 818 + (i * 13) % 50), (x + 44, 819 + (i * 13) % 50)], fill=A(WHITE, .7), width=4)
    d.rectangle([1668, 806, W, 880], fill=A((70, 150, 220), .75))
    for i in range(12):
        x = 1680 + (i * 61 + c.t * 120) % 240
        d.line([(x, 818 + (i * 13) % 50), (x + 44, 819 + (i * 13) % 50)], fill=A(WHITE, .8), width=4)
    if s["age"] > .01:
        for i, (x, y) in enumerate(STEP):
            k = cl(s["age"] - i * .6)
            nm = ("古い段", "", "", "新しい段")[i]
            if nm:
                tag(d, (x + 205, y - 62), nm, 48, YEL if i == 3 else WHITE, k * cl(1 - max(s["exp"], s["no"], s["yes"]) * 3))
        if s["age"] > 1 and s["exp"] < .3 and s["no"] < .3:
            a, b = (430, 250), (1500, 520)
            arrow(d, a, lerp(a, b, cl((s["age"] - 1) / 1.8)), WHITE, 9, .9, 34)
    for i, (x, y) in enumerate(STEP):
        cx, cy = x + 205, y - 92
        g = cl(s["exp"] * 4 - i) * cl(1 - cl(s["no"] * 3 - i if i < 3 else s["yes"]))
        if g > .01:                                              # ここにあるはずの石(点線)
            for j in range(14):
                if j % 2 == 0:
                    d.arc([cx - 58, cy - 52, cx + 58, cy + 52], j * 360 / 14, (j + 1) * 360 / 14, fill=A((255, 176, 150), g), width=6)
        n = cl(s["no"] * 3 - i) if i < 3 else 0
        if n > .01:
            for e in (-1, 1):
                d.line([(cx - 44, cy - e * 44), (cx + 44, cy + e * 44)], fill=A(RED, n), width=15)
        if i == 3 and s["yes"] > .01:
            for j, (dx, dy, r) in enumerate(((0, 0, 70), (-104, 30, 44), (100, 34, 40))):
                st = stone(int(r * cl(s["yes"])) + 2, 31 + j, 1.)
                paste(img, st, cx + dx - st.width / 2, cy + dy - st.height / 2 + 5 * math.sin(c.t * 2 + j), cl(s["yes"] * 2))
            tag(d, (cx, cy - 130), "穂高の石", 54, (255, 176, 150), cl(s["yes"] * 2 - 1))
    if s["no"] > .5:
        tag(d, (640, 250), "穂高の石は 見つからない", 50, WHITE, cl(s["no"] * 2 - 1))
    tx(d, (1794, 776), "今の川", 40, WHITE, s["names"])
    end(img, c, "出典：及川輝樹（2001）の発表をもとにした、しくみの図")


# ---- 虫と DNA ----
BU0 = dict(bug=0., far=0., wall=0., dif=0., n3=0., kami=0., only=0., mix=0., moji=0.)


@lru_cache(maxsize=4)
def bug(h):
    """オビカゲロウのなかまの幼虫を、かんたんにした形(見本)。"""
    k = 3
    im = Image.new("RGBA", (int(h * 1.9) * k, h * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    u = h * k / 100
    br, dk, lt = (150, 112, 66), (74, 50, 30), (196, 158, 100)
    for e in (-1, 1):                                            # 足
        for i, (x, a) in enumerate(((58, -20), (70, 4), (82, 26))):
            p = (x * u, (50 + e * 13) * u)
            q = ((x + a * .5 - 2) * u, (50 + e * 30) * u)
            z = ((x + a * 1.0) * u, (50 + e * 43) * u)
            d.line([p, q, z], fill=dk, width=int(3.4 * u), joint="curve")
        d.line([(40 * u, (50 + e * 6) * u), (22 * u, (50 + e * 22) * u)], fill=dk, width=int(1.6 * u))
        d.line([(146 * u, (50 + e * 2) * u), (184 * u, (50 + e * 22) * u)], fill=dk, width=int(2.0 * u))
    for i in range(9):                                           # 腹とえら
        x = 94 + i * 6.2
        r = 12 - i * .9
        for e in (-1, 1):
            d.ellipse([(x - 1) * u, (50 + e * r - 5 * (e < 0)) * u, (x + 9) * u, (50 + e * r + 5 * (e > 0)) * u], fill=lt)
        d.ellipse([(x - 5) * u, (50 - r) * u, (x + 6) * u, (50 + r) * u], fill=br, outline=dk, width=int(u * .8))
    d.ellipse([56 * u, 32 * u, 100 * u, 68 * u], fill=br, outline=dk, width=int(u))
    d.ellipse([78 * u, 36 * u, 102 * u, 64 * u], fill=(120, 86, 48), outline=dk, width=int(u))
    d.ellipse([32 * u, 33 * u, 62 * u, 67 * u], fill=br, outline=dk, width=int(u))
    for e in (-1, 1):
        d.ellipse([38 * u, (50 + e * 11 - 4.5) * u, 47 * u, (50 + e * 11 + 4.5) * u], fill=(24, 18, 14))
        d.ellipse([40 * u, (50 + e * 11 - 2.5) * u, 43 * u, (50 + e * 11) * u], fill=(240, 240, 240))
    return im.resize((int(h * 1.9), h), Image.LANCZOS)


def tinted(h, col):
    a = np.asarray(bug(h)).astype(np.float32).copy()
    lu = a[..., :3].mean(2, keepdims=True) / 110
    a[..., :3] = a[..., :3] * .25 + np.array(col, np.float32) * lu * .75
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def helix(d, x, y0, y1, col, t, a=1.0, w=44, dif=0.):
    """DNA のらせん。dif で、段の色が少しずつ変わる。"""
    n = int((y1 - y0) / 13)
    rg = np.random.default_rng(int(x))
    for i in range(n):
        u = i * .42 + t * 1.3
        y = y0 + i * 13
        x0, x1 = x + w * math.sin(u), x - w * math.sin(u)
        cc = col if rg.uniform() < dif else (208, 212, 220)
        d.line([(x0, y), (x1, y)], fill=A(cc, a * .9), width=5)
        for xx, cs in ((x0, math.cos(u)), (x1, -math.cos(u))):
            r = 6 + 2.5 * cs
            d.ellipse([xx - r, y - r, xx + r, y + r], fill=A(lerp((150, 154, 164), col, dif), a))


@rgb
def draw_dna(img, t, c):
    s, sc = state(c, BU0), c.seg["scene"]["st"]
    img.paste(wall((34, 52, 62)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if s["bug"] > .01:
        k = cl(s["bug"])
        for i in range(46):                                      # 水の流れ
            x = (i * 173 + c.t * (140 + i % 5 * 30)) % 2200 - 140
            y = 170 + (i * 97) % 680
            d.line([(x, y), (x + 110, y + 5)], fill=A((140, 200, 230), .22), width=4)
        h = 400
        b = bug(h)
        x, y = 960 - b.width / 2 + 24 * math.sin(c.t * .9), 500 - h / 2 + 10 * math.sin(c.t * 1.7)
        d.ellipse([x + 60, y + h * .82, x + b.width - 60, y + h * 1.02], fill=(10, 16, 18, int(90 * k)))
        paste(img, b, x, y, k)
        d = ImageDraw.Draw(img, "RGBA")
        tx(d, (960, 800), "形は、かんたんにした見本です", 30, (214, 222, 226), k)
    if s["wall"] > .01:                                          # 山をはさんだ 2 つの川
        k = cl(s["wall"])
        d.polygon([(560, 840), (820, 420), (900, 470), (960, 340), (1040, 460), (1110, 430), (1360, 840)], fill=A((92, 104, 92), k))
        d.polygon([(905, 430), (960, 340), (1020, 430), (970, 410)], fill=A((232, 238, 242), k))
        for x, col in ((330, MIYA), (1590, TAKA)):
            d.polygon([(x - 130, 300), (x - 90, 300), (x + 150, 850), (x - 80, 850)], fill=A((64, 140, 200), k))
            for i in range(9):
                u = (i / 9 + c.t * .14) % 1
                q = (x - 110 + 145 * u, 300 + 550 * u)
                d.line([(q[0] - 14, q[1] - 12), (q[0] + 6, q[1] + 14)], fill=A(WHITE, .7 * k), width=5)
            b = tinted(130, lerp((170, 130, 80), col, cl(s["dif"])))
            paste(img, b, x - b.width / 2 + 20 * math.sin(c.t + x), 520, k)
        d = ImageDraw.Draw(img, "RGBA")
        if s["far"] > .01:                                       # こえようとして、戻る
            u = abs(math.sin(c.t * 1.2)) * .7
            g = [(480 + 480 * v, 560 - 330 * math.sin(v * math.pi)) for v in np.linspace(0, 1, 30)]
            for i in range(0, int(29 * u), 2):
                d.line([g[i], g[i + 1]], fill=A(YEL, s["far"]), width=9)
            for e in (-1, 1):
                d.line([(960 - 50, 230 - e * 50), (960 + 50, 230 + e * 50)], fill=A(RED, s["far"]), width=17)
        if s["dif"] > .01:
            helix(d, 640, 300, 830, MIYA, c.t, cl(s["dif"] * 2), dif=s["dif"])
            helix(d, 1280, 300, 830, TAKA, c.t + 1, cl(s["dif"] * 2), dif=s["dif"])
    if s["n3"] > .01:                                            # 3 つの川と、上高地
        up = cl(s["kami"])
        for i, (nm, sub, col) in enumerate((("宮川", "岐阜県", MIYA), ("高原川", "岐阜県", TAKA), ("梓川", "長野県", AZU))):
            k = cl(s["n3"] * 3 - i)
            x = 420 + 540 * i
            y0, y1 = 250, 250 + lerp((400,), (210,), up)[0]
            d.rounded_rectangle([x - 200, y0 - 40, x + 200, y1 + 120], 24, fill=A((16, 26, 34), .75 * k), outline=A(col, k), width=5)
            helix(d, x - 100, y0, y1, col, c.t + i, k, 40, dif=1.)
            h = int(lerp((120,), (100,), up)[0])
            b = tinted(h, col)
            paste(img, b, x - 34, (y0 + y1) / 2 - h / 2, k)
            d = ImageDraw.Draw(img, "RGBA")
            tx(d, (x, y1 + 56), nm, 56, col, k, reg="label" if s["kami"] < .5 else None)
            tx(d, (x, y1 + 98), sub, 30, WHITE, k)
        if up > .01:
            y0 = 630
            d.rounded_rectangle([330, y0, 1590, 850], 24, fill=A((20, 34, 44), .88 * up), outline=A(WHITE, up), width=6)
            tx(d, (490, y0 + 110), "上高地", 64, WHITE, up, reg="label")
            if s["mix"] < .5:
                tx(d, (1080, y0 + 110), "？", 130, YEL, up * cl(1 - s["only"] * 2) * (.8 + .2 * math.sin(c.t * 4)))
            for i, col in enumerate((MIYA, TAKA, AZU)):
                k = cl(s["mix"] * 3 - i) if i < 2 else max(cl(s["only"]) * .999, cl(s["mix"] * 3 - 2))
                if k > .01:
                    x = 800 + i * 280
                    a = (420 + 540 * i, 560)
                    q = lerp(a, (x, y0 + 110), k)
                    b = tinted(130, col)
                    paste(img, b, q[0] - b.width / 2, q[1] - 65 + 6 * math.sin(c.t * 2 + i), k)
            d = ImageDraw.Draw(img, "RGBA")
            if cl(s["only"]) > .01 and s["mix"] < .3:
                tag(d, (1000, y0 + 110), "これだけのはず", 46, YEL, cl(s["only"] * 2 - 1) * cl(1 - s["mix"] * 4))
    end(img, c, sc.get("src", "出典：信州大学 東城幸治さんの研究の紹介をもとにした、しくみの図"))


# ---- 230万年を 1 年に / 年代の説 ----
YE0 = dict(cal=0., day=0., turn=0., zoom=0., a=0., b=0., c2=0.)
MON = np.cumsum([0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31])


@rgb
def draw_year(img, t, c):
    s, sc = state(c, YE0), c.seg["scene"]["st"]
    img.paste(wall((40, 46, 66)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    if sc.get("cal"):
        calendar(d, s, c.t)
        end(img, c, "230万年を365日にちぢめて計算した図。ふさがれた時を1万2000年前とした場合")
        return
    x0, x1, y = 200, 1720, 560

    def X(v):                                                    # 万年前(左が昔)
        return x1 - (x1 - x0) * v / 2.6
    d.line([(x0 - 40, y), (x1 + 40, y)], fill=A(WHITE, .9), width=8)
    for v, nm in ((2.5, "2万5000年前"), (2.0, "2万年前"), (1.5, "1万5000年前"), (1.0, "1万年前"), (.5, "5000年前"), (0, "今")):
        d.line([(X(v), y - 16), (X(v), y + 16)], fill=A(WHITE), width=5)
        tx(d, (X(v), y + 52), nm, 32, (226, 230, 238))
    for key, v0, v1, yy, nm, col in (("a", .7, .5, 700, "湖が切れた時", (150, 210, 255)), ("b", 2.5, 2.0, 400, "川がふさがれた時：及川さん", (255, 190, 140)), ("c2", 1.24, 1.16, 400, "原山さん", YEL)):
        k = cl(s[key])
        if k < .01:
            continue
        a, b = X(v0), X(v1)
        d.rounded_rectangle([a, y - 12, lerp((a,), (b,), k)[0], y + 12], 10, fill=A(col))
        m = (a + b) / 2
        up = yy < y
        d.line([(m, y - 16 if up else y + 78), (m, yy + (34 if up else -34))], fill=A(col, k), width=5)
        tag(d, (cl(m, 420, W - 300), yy), nm, 46, col, k)
        tx(d, (cl(m, 420, W - 300), yy + (-66 if up else 70)), {"a": "7000年前？ 5000年前？", "b": "2万年以上前", "c2": "約1万2000年前"}[key], 46, WHITE, k)
    end(img, c, "出典：信州大学・原山智さんの報告と、及川輝樹（2001）の発表をもとに作成")


def calendar(d, s, t):
    """365 日のマス。day で塗り進める。"""
    day, z = s["day"] * 365, cl(s["zoom"])
    for m in range(12):
        cx, cy = 190 + (m % 6) * 265, 210 + (m // 6) * 320
        n = MON[m + 1] - MON[m]
        tx(d, (cx + 112, cy - 8), f"{m + 1}月", 38, WHITE)
        for i in range(n):
            x, y, no = cx + (i % 7) * 32, cy + 26 + (i // 7) * 44, MON[m] + i
            last = no >= 363
            col = OLD if no < min(day, 363) else ((120, 205, 255) if last and s["turn"] > .5 else (70, 78, 100))
            if last and s["turn"] > .5:
                r = 4 + 3 * math.sin(t * 5)
                d.rectangle([x - r, y - r, x + 28 + r, y + 38 + r], outline=A(WHITE), width=4)
            d.rounded_rectangle([x, y, x + 28, y + 38], 5, fill=A(col))
    k = cl(s["day"] * 4 - .2) * cl(1 - s["turn"] * 2)
    tag(d, (960, 850 - 8), "岐阜へ流れていた", 54, OLD, k)
    if s["turn"] > .01:
        x, y = 190 + 5 * 265 + 1 * 32 + 14, 210 + 320 + 26 + 4 * 44 + 19
        q = (1240, 846)
        d.line([(x, y + 22), (q[0] + 180, q[1] - 34)], fill=A((120, 205, 255), s["turn"]), width=5)
        tag(d, q, "12月30日から 松本へ", 58, (120, 205, 255), s["turn"])
    _ = (z, sg)
