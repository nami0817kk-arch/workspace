"""紙(doc)・年表(years)・4 つの説の札(hypo)・道の広さ(width)。手紙と古い地図は実物の写しではなく、中身を今の言葉でまとめた図。"""
from __future__ import annotations

import math
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw

import world as w
from base import A, BLUE, GRN, ORG, RED, WHITE, YEL, arrow, cl, end as base_end, lerp, paste, rgb, tag, tx
from naze import kit
from naze import stage as sg
from naze.config import H, W
from naze.kit import ease, state
from over import torii

def end(img, c, credit):
    """紙や図の場面が止まって見えないように、ゆっくり寄り引きしてから、出典と大きな字をのせる。"""
    t, z = c.t, 1.016 + .012 * math.sin(c.t * .55)
    m = np.float32([[z, 0, W / 2 * (1 - z) + 7 * math.cos(t * .55)], [0, z, H / 2 * (1 - z)]])
    img.paste(Image.fromarray(cv2.warpAffine(np.asarray(img), m, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)), (0, 0))
    base_end(img, c, credit)


INK, AKA = (44, 36, 30), (196, 54, 40)
ARC = "出典：新潟県立文書館 古文書解読講座の資料。中身を今の言葉でまとめた図"


@lru_cache(maxsize=8)
def desk(col=(40, 32, 28), seed=3):
    n = kit._vnoise(H, W, 220, 5, seed)
    n = n / np.abs(n).max()
    yy = np.linspace(1.15, .75, H, dtype=np.float32)[:, None]
    a = np.array(col, np.float32) * ((1 + n * .35) * yy)[..., None]
    return Image.fromarray(sg.grade(np.clip(a, 0, 255).astype(np.uint8), .45))


@lru_cache(maxsize=16)
def paper(pw, ph, seed=1, col=(236, 224, 196)):
    """和紙。影つき。"""
    m = 26
    n1, n2 = kit._vnoise(ph, pw, 60, 60, seed), kit._vnoise(ph, pw, 3, 9, seed + 1)
    v = 1 + n1 / np.abs(n1).max() * .06 + n2 / np.abs(n2).max() * .035
    yy, xx = np.mgrid[0:ph, 0:pw].astype(np.float32)
    e = np.minimum(np.minimum(xx, pw - xx), np.minimum(yy, ph - yy))
    v *= .84 + .16 * np.clip(e / 40, 0, 1) ** .5
    o = np.zeros((ph + m * 2, pw + m * 2, 4), np.uint8)
    sh = np.zeros((ph + m * 2, pw + m * 2), np.float32)
    sh[m + 8:m + ph + 8, m + 8:m + pw + 8] = 150
    o[..., 3] = cv2.GaussianBlur(sh, (0, 0), 9)
    o[m:m + ph, m:m + pw, :3] = np.clip(np.array(col, np.float32) * v[..., None], 0, 255)
    o[m:m + ph, m:m + pw, 3] = 255
    return Image.fromarray(o, "RGBA")


def vtext(d, x, y, s, size, col=INK, a=1.0, hot=0.0):
    """縦書き。x は列の真ん中。hot で朱の線を引く。"""
    f = sg.F("yumindb.ttf", size)
    for i, ch in enumerate(s):
        if ch in "、。":
            d.text((x + size * .30, y + i * size * 1.06 - size * .30), ch, font=f, fill=A(col, a), anchor="mm")
        elif ch in "ー「」（）":
            g = Image.new("RGBA", (size * 2, size * 2), (0, 0, 0, 0))
            ImageDraw.Draw(g).text((size, size), ch, font=f, fill=A(col, a), anchor="mm")
            d._image.paste(g.rotate(-90), (int(x - size), int(y + i * size * 1.06 - size)), g.rotate(-90))
        else:
            d.text((x, y + i * size * 1.06), ch, font=f, fill=A(col, a), anchor="mm")
    if hot > .01:
        hgt = len(s) * size * 1.06
        d.line([(x + size * .72, y - size * .55), (x + size * .72, y - size * .55 + hgt * hot)], fill=A(AKA), width=6)


LET = {1: ("新潟県知事さまへ", [(1.0, "実川村からの願い"), (2.0, "山の道は、私たちの土地の"), (2.0, "行者が開いたものです"), (2.5, "山頂にお堂も建てました"), (3.0, "神社を新潟県のものに"), (3.0, "直してください")]),
       2: ("新潟県知事どのへ", [(1.0, "福島県知事 山田信道"), (1.5, "古い地図だけでは証拠にならない"), (2.0, "あの地図は高さを測るための物"), (3.0, "飯豊山の場所は不用意の誤り"), (4.0, "古い書物も書いた人の誤り")])}
DOC0 = dict(no=0., read=0., item=0., map=0., cross=0., back=0., tax=0., empty=0.)


@rgb
def draw_doc(img, t, c):
    s = state(c, DOC0)
    img.paste(desk(), (0, 0))
    no = int(c.seg["scene"]["st"].get("no", 0))
    cr = ARC
    if no == 0:
        items(img, c, s)
        cr = "出典：新潟県立文書館 越後佐渡ヒストリア 第76話。形は見本"
    elif no == 3:
        table(img, c, s)
        cr = "出典：新潟県立文書館 古文書解読講座の資料（年表）をまとめた図"
    elif s["tax"] > .01:
        tax(img, c, s)
    else:
        letter(img, c, s, no)
    end(img, c, cr)


def letter(img, c, s, no):
    k = ease(c.t / .7) if c.seg["scene"]["st"].get("read", 0) == 0 else 1
    side = cl(s["map"])
    pw, ph = 900, 560
    x = (W - pw) / 2 - 370 * side
    y = 262 + (1 - k) * 60 + 5 * math.sin(c.t * .7)
    paste(img, paper(pw, ph, no), x - 26, y - 26, k)
    d = ImageDraw.Draw(img, "RGBA")
    d._image = img
    head, rows = LET[no]
    vtext(d, x + pw - 70, y + 66, head, 40, INK, k)
    n = len(rows)
    for i, (on, r) in enumerate(rows):
        a = cl((s["read"] - on + .5) * 2)
        size = min(33, int((ph - 70) / max(len(q[1]) for q in rows) / 1.06))
        now = abs(s["read"] - on) < .35
        vtext(d, x + pw - 180 - i * (pw - 270) / n, y + 56, r, size, INK, a * k, cl(1 - abs(s["read"] - on) * 3) if now else 0)
    if s["map"] > .01:
        maps(img, c, s)


def ridge(d, x, y, ww, hh, n=5, seed=2, col=INK):
    """古い地図ふうの、重なった山の形。"""
    rng = np.random.default_rng(seed)
    for i in range(n):
        u = x + ww * (i + .5) / n + rng.uniform(-14, 14)
        r, h = ww / n * rng.uniform(.55, .8), hh * rng.uniform(.6, 1)
        p = [(u - r, y), (u - r * .35, y - h * .7), (u, y - h), (u + r * .3, y - h * .62), (u + r, y)]
        d.polygon(p, fill=A((150, 160, 120), .55))
        d.line(p, fill=A(col, .9), width=4, joint="curve")
        for j in range(3):
            d.line([(u + r * .1 * j, y - h * (.8 - .2 * j)), (u + r * (.22 + .14 * j), y - h * (.45 - .18 * j))], fill=A(col, .5), width=2)


def maps(img, c, s):
    """福島県の地図(1〜3)と、1747 年の村の境の地図(4)。"""
    k = cl(s["map"])
    old = cl(s["map"] - 3)
    x, y, pw, ph = 1062 + (1 - k) * 500, 262, 760, 560
    paste(img, paper(pw, ph, 7, (226, 226, 206)), x - 26, y - 26, k)
    d = ImageDraw.Draw(img, "RGBA")
    d._image = img
    a = 1 - old
    if a > .02:
        d.rectangle([x + 22, y + 22, x + pw - 22, y + ph - 22], outline=A(INK, a), width=3)
        tx2(d, (x + 190, y + 60), "福島県が作った地図", 34, a)
        ridge(d, x + 120, y + 380, 520, 200, 5, 4)
        d.line([(x + 40, y + 420), (x + 220, y + 400), (x + 420, y + 440), (x + 720, y + 400)], fill=A((90, 120, 150), a), width=6)
        tx2(d, (x + 380, y + 466), "飯豊山", 50, a)
        z = cl(s["map"] - 1)
        if z > .01:
            q = (x + 560, y + 130)
            d.ellipse([q[0] - 130, q[1] - 50, q[0] + 130, q[1] + 50], outline=A(AKA, z * a), width=6)
            tx2(d, q, "越後国", 62, z * a, AKA)
            z2 = cl(s["map"] - 2)
            if z2 > .01:
                tag(d, (q[0] - 20, q[1] + 96), "越後 ＝ 今の新潟県", 40, BLUE, z2 * a)
        if s["cross"] > .01:
            q, g = (x + 560, y + 130), s["cross"]
            for e in (-1, 1):
                d.line([(q[0] - 130 * e, q[1] - 66), (q[0] - 130 * e + 260 * e * g, q[1] - 66 + 132 * g)], fill=A(RED), width=18)
            tag(d, (q[0] - 100, q[1] + 180), "福島県「こちらがまちがい」", 40, ORG, g)
    if old > .02:
        paste(img, paper(pw, ph, 12, (216, 192, 146)), x - 26, y - 26, old)
        d = ImageDraw.Draw(img, "RGBA")
        d._image = img
        tx2(d, (x + 250, y + 56), "1747年 村の境の地図", 36, old)
        ridge(d, x + 80, y + 400, 600, 190, 6, 8)
        p = [(x + 70 + i * 46, y + 330 + 34 * math.sin(i * .9)) for i in range(14)]
        for i in range(0, 13):
            d.line([p[i], lerp(p[i], p[i + 1], .6)], fill=A(AKA, old), width=8)
        tx2(d, (x + 560, y + 300), "境", 44, old, AKA)
        if s["back"] > .01:
            b = s["back"]
            X0, X1, yy = x + 80, x + pw - 80, y + 480
            d.line([(X0, yy), (X0 + (X1 - X0) * b, yy)], fill=A(INK), width=6)
            for u, n in ((0, "1747年"), (.5, "1888年"), (1, "今")):
                if b >= u - .02:
                    q = X0 + (X1 - X0) * u
                    d.ellipse([q - 10, yy - 10, q + 10, yy + 10], fill=A(AKA))
                    tx2(d, (q, yy + 36), n, 32, 1)
            tx2(d, (X0 + (X1 - X0) * .25, yy - 30), "約140年", 34, cl(b * 2), AKA)
            tx2(d, (X0 + (X1 - X0) * .75, yy - 30), "約140年", 34, cl(b * 2 - 1), AKA)


def tx2(d, xy, s, size, a=1.0, col=INK):
    """紙の上の字(影なし)。"""
    if a > .02:
        d.text(xy, s, font=sg.F("yumindb.ttf", size), fill=A(col, a), anchor="mm")


def tax(img, c, s):
    """税をめぐる言い合い。"""
    d = ImageDraw.Draw(img, "RGBA")
    for i, (nm, r1, r2, col) in enumerate((("実川村", "山の税を、納めてきた", "", BLUE), ("一ノ木村", "こちらも、納めてきた", "（神社の境内をのぞいて）", ORG))):
        a = cl(s["tax"] - i)
        x, y = 190 + i * 800, 262 + (1 - a) * 50
        paste(img, paper(740, 540, 20 + i), x - 26, y - 26, a)
        d = ImageDraw.Draw(img, "RGBA")
        tx2(d, (x + 370, y + 70), nm, 56, a)
        d.line([(x + 250, y + 112), (x + 490, y + 112)], fill=A(col, a), width=8)
        for j in range(5):                                       # 積んだ銭
            n = 4 + (j * 3 + i) % 4
            b = cl(a * 6 - j)
            for q in range(int(n * b)):
                X, Y = x + 150 + j * 110, y + 360 - q * 17
                d.ellipse([X - 44, Y - 16, X + 44, Y + 16], fill=A((150, 112, 54), a), outline=A((226, 190, 120), a), width=3)
                d.rectangle([X - 9, Y - 4, X + 9, Y + 4], fill=A((76, 56, 30), a))
        tx2(d, (x + 370, y + 440), r1, 46, a)
        tx2(d, (x + 370, y + 494), r2, 32, a)


def items(img, c, s):
    """土瓶 10 個・茶碗 20 個と、決め忘れた山頂。"""
    d = ImageDraw.Draw(img, "RGBA")
    x, y = 190, 250
    paste(img, paper(1540, 580, 30), x - 26, y - 26, ease(c.t / .5))
    d = ImageDraw.Draw(img, "RGBA")
    tx2(d, (x + 220, y + 60), "引きつぎの一覧", 44)
    v = s["item"]
    for i in range(10):
        a = cl(cl(v) * 11 - i)
        if a > 0:
            X, Y = x + 130 + i * 92, y + 190
            r = 34 * a
            d.arc([X - r * .8, Y - r * 1.7, X + r * .8, Y + r * .2], 180, 360, fill=A((88, 60, 36)), width=6)
            d.polygon([(X + r * .7, Y - r * .1), (X + r * 1.45, Y - r * .75), (X + r * 1.3, Y - r * .85), (X + r * .5, Y - r * .5)], fill=A((104, 74, 52)))
            d.ellipse([X - r, Y - r * .8, X + r, Y + r * .8], fill=A((120, 86, 60)), outline=A((70, 48, 32)), width=3)
            d.ellipse([X - r * .5, Y - r * .95, X + r * .5, Y - r * .6], fill=A((92, 64, 44)))
    tx2(d, (x + 1130, y + 190), "土瓶 10個", 46, cl(v * 2))
    for i in range(20):
        a = cl(cl(v - 1) * 21 - i)
        if a > 0:
            X, Y = x + 130 + (i % 10) * 92, y + 330 + (i // 10) * 84
            r = 31 * a
            d.pieslice([X - r, Y - r * 1.2, X + r, Y + r], 0, 180, fill=A((210, 222, 226)), outline=A((90, 110, 130)), width=3)
            d.ellipse([X - r, Y - r * .42, X + r, Y + r * .22], fill=A((236, 240, 238)), outline=A((90, 110, 130)), width=3)
            d.line([(X - r * .6, Y + r * .45), (X + r * .6, Y + r * .45)], fill=A((70, 110, 170)), width=3)
    tx2(d, (x + 1130, y + 372), "茶碗 20個", 46, cl(v * 2 - 2))
    a = cl(v - 2)
    if a > .01:
        q = (x + 1395, y + 360)
        d.line([(x + 1250, y + 130), (x + 1250, y + 530)], fill=A(INK, a * .5), width=3)
        d.polygon([(q[0] - 78, q[1] + 60), (q[0] - 20, q[1] - 60), (q[0] + 10, q[1] - 30), (q[0] + 78, q[1] + 60)], outline=A(AKA, a), width=6)
        tx2(d, (q[0], q[1] - 130), "山頂は？", 44, a, AKA)
        tx2(d, (q[0], q[1] + 110), "書いていない", 34, a, AKA)


def table(img, c, s):
    x, y = 260, 262
    paste(img, paper(1400, 560, 40, (236, 234, 226)), x - 26, y - 26, ease(c.t / .5) if c.seg["scene"]["st"].get("read", 0) == 0 else 1)
    d = ImageDraw.Draw(img, "RGBA")
    tx2(d, (x + 300, y + 54), "新潟県立文書館の年表", 42)
    rows = [("1888年", "実川村が願いを出す"), ("1900年", "道の土地が、神社の境内になる"), ("1907年", "山の上で、いっしょに境をたしかめる"), ("1910年", "福島と山形の境が決まる"), ("決着", "いつ、どのように決まったかは不明")]
    for i, (a0, b0) in enumerate(rows):
        a = cl(cl(s["read"]) * 6 - i) if i < 4 else cl((s["read"] - .8) * 5)
        Y = y + 134 + i * 88
        d.line([(x + 40, Y + 42), (x + 1360, Y + 42)], fill=A(INK, .35), width=2)
        hot = i == 4
        tx2(d, (x + 170, Y), a0, 46, a, AKA if hot else INK)
        d.text((x + 330, Y), b0, font=sg.F("yumindb.ttf", 46), fill=A(AKA if hot else INK, a), anchor="lm")
        if hot and s["read"] > 1.02:
            z = cl(s["read"] - 1)
            d.rectangle([x + 40, Y - 42, x + 40 + 1320 * z, Y + 40], outline=A(AKA), width=6)
    if s["empty"] > .01:                                         # 何も書かれていない紙
        e = s["empty"]
        X, Y = 1170, 300 + (1 - e) * 120
        paste(img, paper(430, 470, 50), X - 26, Y - 26, e)
        d = ImageDraw.Draw(img, "RGBA")
        tx2(d, (X + 215, Y + 70), "新潟県との境", 42, e)
        for i in range(6):
            d.line([(X + 60 + i * 12, Y + 130 + i * 40), (X + 360 - (i * 37) % 90, Y + 130 + i * 40)], fill=A(INK, .10 * e), width=3)
        tx2(d, (X + 215, Y + 240), "？", 170, e * (.7 + .3 * math.sin(c.t * 3)), AKA)
        tx2(d, (X + 215, Y + 410), "見つかっていない", 38, e)


# ---- 年表 ----------------------------------------------------------------------------------------------
YEARS = [(1886, "新潟県へうつる"), (1888, "実川村の願い"), (1890, "福島県知事の返事"), (1893, "もう一度、願い"), (1898, "道を境内に、の願い"), (1900, "大臣が許可"), (1907, "山の上で立ち会い"), (1910, "山形との境が決まる")]
TL0 = dict(t=1876., mark=0., cut=0., rain=0., office=0.)


@rgb
def draw_years(img, t, c):
    s = state(c, TL0)
    P = strip_bg()
    img.paste(P, (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([0, 0, W, H], fill=(10, 16, 26, 120))
    now = s["t"]
    cx = now - 1.2 * math.sin(c.t * .25) * .3
    X = lambda yr: W * .5 + (yr - cx) * 118
    y = 600
    d.line([(0, y), (W, y)], fill=A(WHITE, .35), width=6)
    d.line([(max(X(1870), 0), y), (X(now), y)], fill=A(YEL), width=12)
    for yr in range(1866, 1921):
        q = X(yr)
        if -50 < q < W + 50:
            d.line([(q, y - (22 if yr % 5 == 0 else 10)), (q, y + (22 if yr % 5 == 0 else 10))], fill=A(WHITE, .7), width=3)
            if yr % 5 == 0:
                tx(d, (q, y + 52), str(yr), 32, (220, 220, 220), .8)
    for i, (yr, nm) in enumerate(YEARS):
        k = cl((now - yr) * 1.2 + 1)
        q = X(yr)
        if k > 0 and -200 < q < W + 200:
            up = [150, 250][i % 2]
            on = abs(now - yr) < .5
            d.line([(q, y), (q, y - up * k)], fill=A(YEL if on else WHITE, k), width=5 if on else 3)
            d.ellipse([q - 14, y - 14, q + 14, y + 14], fill=A(RED if on else WHITE, k), outline=A((20, 20, 20)), width=3)
            if on:
                tag(d, (q, y - up * k), f"{yr}年 {nm}", 40, YEL, k)
            else:                                                # 過ぎた年は小さく。画面の端では消す
                tx(d, (q, y - up * k - 22), f"{yr}年 {nm}", 30, (206, 210, 218), .75 * k * cl((min(q, W - q) - 230) / 80))
    r = 22 + 7 * math.sin(c.t * 5)
    d.ellipse([X(now) - r, y - r, X(now) + r, y + r], outline=A(YEL, .8), width=5)
    if s["cut"] * cl(1894.5 - now) > .01:                        # 手紙の束がとぎれる
        k = s["cut"] * cl(1894.5 - now)
        q = X(1893)
        for i in range(5):
            a0 = (q + 90 + i * 46, y + 120)
            d.rounded_rectangle([a0[0], a0[1] + 60 * k * (i > 2), a0[0] + 36, a0[1] + 110 + 60 * k * (i > 2)], 4, fill=A((236, 224, 196), 1 if i < 3 else 1 - k), outline=A(INK), width=2)
        tag(d, (q + 500, y + 170), "ここで、とぎれる", 44, RED, k)
    if s["mark"] > .01:
        tag(d, (W / 2, y + 170), "願いの中身は「道」", 54, YEL, s["mark"])
    if s["rain"] > .01:
        rng = np.random.default_rng(2)
        k = s["rain"] * (1 - .75 * s["office"])
        for x0, y0, v in zip(rng.uniform(0, 1, 300), rng.uniform(0, 1, 300), rng.uniform(.7, 1.3, 300)):
            yy = ((y0 + c.t * 1.5 * v) % 1) * H
            xx = x0 * (W + 200) - yy * .10
            d.line([(xx, yy), (xx - 7, yy + 46 * v)], fill=A((170, 206, 240), .55 * k), width=3)
        tag(d, (W / 2, y + 170), "大雨で、中止", 60, BLUE, cl(s["rain"] - s["office"] * 2))
    if s["office"] > .01:
        k, x, b = s["office"], W / 2, y + 260
        d.rectangle([x - 130, b - 100, x + 130, b], fill=A((196, 176, 144), k), outline=A(INK, k), width=4)
        d.polygon([(x - 160, b - 100), (x, b - 170), (x + 160, b - 100)], fill=A((92, 76, 70), k), outline=A(INK, k))
        for e in (-84, 84):
            d.rectangle([x + e - 24, b - 76, x + e + 24, b - 34], fill=A((250, 232, 170), k), outline=A(INK, k), width=3)
        d.rectangle([x - 24, b - 66, x + 24, b], fill=A((84, 60, 42), k))
        tag(d, (x + 350, b - 70), "ふもとの役場", 46, WHITE, k)
    end(img, c, "出典：新潟県立文書館 古文書解読講座の資料（年表）")


@lru_cache(maxsize=1)
def strip_bg():
    """年表のうしろの、暗くした山の絵。"""
    P = w.on_trail(3.4, .25)
    z = w.ground(*P)
    v = np.array(w.on_trail(6, .25)) - P
    v = v / np.linalg.norm(v)
    cam = w.Cam((*(P - v * 2.2), z + .75), (*(P + v * 1.5), z + .1), W, H, 60)
    a = w.render(cam, q=1, far=110., fog=40., strip=1., bulge=.4)
    return Image.fromarray((cv2.GaussianBlur(a, (0, 0), 5) * .55).astype(np.uint8))


# ---- 4 つの説 ------------------------------------------------------------------------------------------
NAMES = ["尾根の形", "昔の持ち主", "地図のまちがい", "頂上の神社"]
HYP0 = dict(n=4., now=0., x=0., pick=0.)


@lru_cache(maxsize=1)
def cards():
    """札の絵 4 枚(380×250)。"""
    from over import PL
    cw, ch = 760, 500
    out = []
    p = np.array(w.on_trail(.8, .08))
    v = w.on_trail(1.05, .25) - w.on_trail(.55, .25)
    v = v / np.linalg.norm(v)
    z = w.ground(*p)
    out.append(Image.fromarray(w.render(w.Cam((*(p - v * 2.1), z + .25), (*p, z - .12), cw, ch, 58), q=1, far=60., fog=40., cut=(p, v), strip=1., bulge=.5)))
    q = PL["tsugawa"]
    L, e = 70 / 2 / math.tan(math.radians(20)), math.radians(58)
    out.append(Image.fromarray(w.render(w.Cam((q[0] + 10, q[1] - L * math.cos(e), L * math.sin(e) / 2), (q[0] + 10, q[1] + 2, 0), cw, ch, 40, 2.), q=1, far=900., fog=3e4, tint=1, border=1, agano=1., strip=0)))
    im = Image.new("RGB", (cw, ch), (60, 48, 40))
    im.paste(paper(660, 400, 7, (226, 226, 206)), (24, 24), paper(660, 400, 7, (226, 226, 206)))
    d = ImageDraw.Draw(im, "RGBA")
    ridge(d, 130, 350, 480, 170, 5, 4)
    tx2(d, (510, 120), "越後国", 58, 1, AKA)
    tx2(d, (290, 120), "？", 110, 1, AKA)
    out.append(im)
    P = np.array(w.on_trail(4.4, .08))
    Q = np.array(w.on_trail(5.1, .08))
    g = (Q - P) / np.linalg.norm(Q - P)
    cam = w.Cam((*(P - g * .25), w.ground(*P) + .16), (*Q, w.ground(*Q) - .02), cw, ch, 50)
    im = Image.fromarray(w.render(cam, q=1, far=90., fog=40.))
    b = cam.px(*Q, w.ground(*Q))
    torii(ImageDraw.Draw(im, "RGBA"), b[0], b[1] + 60, 210)
    out.append(im)
    return [a.resize((380, 250), Image.LANCZOS) for a in out]


@rgb
def draw_hypo(img, t, c):
    s = state(c, HYP0)
    img.paste(strip_bg(), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([0, 0, W, H], fill=(10, 16, 26, 130))
    now, st = round(s["now"]), c.seg["scene"]["st"]
    for i, im in enumerate(cards()):
        a = cl(s["n"] - i) if s["n"] < 4 or st.get("n") == 0 else 1
        if a < .02:
            continue
        near = cl(1 - abs(now - (i + 1)) * 1.6)
        sel = near * (1 + .10 * s["pick"])
        out = cl(s["x"] - i)
        z = 1 + .12 * near + .06 * s["pick"] * near
        x = W / 2 + (i - 1.5) * 430
        y = 520 - 18 * near + 8 * math.sin(c.t * .9 + i) + (1 - a) * 80
        cw, ch = int(380 * z), int(250 * z)
        dim = cl((.45 if now > .5 else 1) + .55 * near) * (1 - .45 * out * (1 - near))
        p = Image.fromarray((np.asarray(im.resize((cw, ch), Image.BICUBIC)) * dim).astype(np.uint8))
        m = Image.new("L", (cw, ch), int(255 * a))
        d.rounded_rectangle([x - cw / 2 + 10, y - ch / 2 + 14, x + cw / 2 + 10, y + ch / 2 + 14], 8, fill=(0, 0, 0, int(120 * a)))
        img.paste(p, (int(x - cw / 2), int(y - ch / 2)), m)
        d = ImageDraw.Draw(img, "RGBA")
        col = YEL if near > .5 else WHITE
        d.rectangle([x - cw / 2, y - ch / 2, x + cw / 2, y + ch / 2], outline=A(col, a), width=8 if near > .5 else 3)
        tx(d, (x, y - ch / 2 - 44), f"{i + 1}", 54, col, a)
        tx(d, (x, y + ch / 2 + 42), NAMES[i], 46, col, a * (1 if near > .5 or now < .5 else .7), reg="fig")
        if out > .01:
            r = 92 * z
            for e in (-1, 1):
                d.line([(x - r * e, y - r), (x - r * e + 2 * r * e * out, y - r + 2 * r * out)], fill=A(RED, .95), width=20)
        _ = sel
    end(img, c, "地形は 出典：国土地理院（標高・空中写真）をもとに作成")


# ---- 道の広さ ------------------------------------------------------------------------------------------
WID0 = dict(fill=0., pitch=0., split=0., ruler=0., same=0.)


@rgb
def draw_width(img, t, c):
    """1 町 8 畝あまり = 約 1 万 700 平方m。サッカー場 1 面半 → 8.5km の道に敷く → 幅 約 1.3m。"""
    s = state(c, WID0)
    g = kit._vnoise(H, W, 40, 40, 5)
    key = np.clip(np.array([52, 78, 46], np.float32) * (1 + g / np.abs(g).max() * .10)[..., None], 0, 255).astype(np.uint8)
    img.paste(Image.fromarray(key), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    k, sp = s["fill"], s["split"]
    ppm = 5.2                                                    # 1m の画素
    L, B = 105 * ppm, 68 * ppm
    x0, y0 = W / 2 - L * .75, 340 + 4 * math.sin(c.t)
    if sp < .99:
        a = 1 - cl(sp * 2)
        d.rectangle([x0, y0, x0 + L * 1.5 * k, y0 + B], fill=A(RED, .8 * a), outline=A(WHITE, a), width=5)
        tx(d, (W / 2, y0 + B / 2), "道の土地 約1万700㎡", 60, WHITE, a * cl(k * 2 - 1) * (1 - s["pitch"] * .99), reg="label")
        if s["pitch"] > .01:
            f = s["pitch"] * a
            for i, e in ((0, 1.0), (1, .5)):
                X = x0 + L * i
                d.rectangle([X, y0, X + L * e, y0 + B], fill=A((74, 150, 70), f), outline=A(WHITE, f), width=5)
                for j in range(0, int(10 * e), 2):
                    d.rectangle([X + L * j / 10, y0 + 3, X + L * (j + 1) / 10, y0 + B - 3], fill=A((96, 172, 88), f * .7))
                d.rectangle([X, y0 + B * .2, X + L * .157, y0 + B * .8], outline=A(WHITE, f), width=4)
                if e == 1:
                    d.rectangle([X + L - L * .157, y0 + B * .2, X + L, y0 + B * .8], outline=A(WHITE, f), width=4)
                    d.line([(X + L / 2, y0), (X + L / 2, y0 + B)], fill=A(WHITE, f), width=4)
                r = 9.15 * ppm
                d.ellipse([X + L / 2 - r, y0 + B / 2 - r, X + L / 2 + r, y0 + B / 2 + r], outline=A(WHITE, f), width=4) if e == 1 else d.arc([X + L / 2 - r, y0 + B / 2 - r, X + L / 2 + r, y0 + B / 2 + r], 90, 270, fill=A(WHITE, f), width=4)
            tx(d, (W / 2, y0 + B + 54), "サッカー場 約1面半", 58, YEL, f, reg="label")
    if sp > .01:                                                 # 細長くのばす
        u = ease(cl(sp * 1.15 - .1))
        pts = trail_pts()
        wd = B * (1 - cl(u * 1.6)) ** 2 + 9
        ln = L * 1.5
        N = 160
        P = [lerp((x0 + ln * i / (N - 1), y0 + B / 2), pts[i], u) for i in range(N)]
        d.line(P, fill=A((255, 250, 236)), width=int(wd + 6), joint="curve")
        d.line(P, fill=A(RED), width=int(wd), joint="curve")
        a = cl(u * 4 - 3)
        tx(d, (P[0][0] + 60, P[0][1] - 60), "御西小屋", 36, WHITE, a)
        tx(d, (P[-1][0] + 100, P[-1][1] - 20), "三国岳", 36, WHITE, a)
        m = P[99]
        tag(d, (m[0] + 250, m[1] - 70), "約8.5kmに、しきつめる", 48, YEL, a * (1 - cl(s["ruler"] * 2)))
        if s["ruler"] > .01:                                     # 虫めがねの中で幅を見る
            z = s["ruler"]
            R, q = 190 * z, (560, 560)
            e = P[75]
            d.line([e, q], fill=A(WHITE, z), width=4)
            d.ellipse([q[0] - R, q[1] - R, q[0] + R, q[1] + R], fill=A((66, 98, 56)), outline=A(WHITE), width=8)
            h = 1.3 * 62 * z
            b = max(math.sqrt(max(R * R - h * h, 0)) - 6, 1)
            d.rectangle([q[0] - h, q[1] - b, q[0] + h, q[1] + b], fill=A(RED, .9))
            arrow(d, (q[0], q[1]), (q[0] - h + 26, q[1]), WHITE, 7, z, 24)
            arrow(d, (q[0], q[1]), (q[0] + h - 26, q[1]), WHITE, 7, z, 24)
            tx(d, (q[0], q[1] - 34), "約1.3m", 40, WHITE, z)
        if s["same"] > .01:
            z = s["same"]
            q = (1560, 380)
            d.rounded_rectangle([q[0] - 300, q[1] - 120, q[0] + 300, q[1] + 120], 14, fill=A((14, 18, 24), .82 * z), outline=A(YEL, z), width=4)
            for i, (n, v, col) in enumerate((("許可を願った道", 1.3, RED), ("今の、細い福島県", 1.0, ORG))):
                Y = q[1] - 52 + i * 96
                tx(d, (q[0] - 270, Y), n, 34, WHITE, z, anchor="lm")
                d.rectangle([q[0] + 30, Y - 20, q[0] + 30 + 120 * v * z, Y + 20], fill=A(col, z))
                tx(d, (q[0] + 220, Y), f"約{v:g}m", 36, YEL, z)
    end(img, c, "図: 自分で計算（願いの広さ ÷ 道のりの長さ）／道の形は国土地理院の地図")


@lru_cache(maxsize=1)
def trail_pts():
    p = np.array([w.on_trail(u, .03) for u in np.linspace(8.5, 0, 160)])
    lo, hi = p.min(0), p.max(0)
    k = min(1050 / (hi - lo)[0], 560 / (hi - lo)[1])
    m = (lo + hi) / 2
    return [(W / 2 + 60 + (a - m[0]) * k, 560 - (b - m[1]) * k) for a, b in p.tolist()]
