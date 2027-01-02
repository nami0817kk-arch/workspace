"""うるう秒の回の絵。clock 朝の空と時計／world 3つの町の時計／globe 地球と月・影・核／leaps 27回の一覧／lod 1日の長さの記録／season 1年の中のむら／delta 昔ほどふくらむずれ／
ruler 1日の長さの比べ／atom セシウムの波／cup しずくとコップ／srv 機械／smear 1秒をうすめる／gate ゆるすはば／need とぎれない時刻が要る物。長さの差・しずく・海のふくらみは見やすく大きくした概念図。"""
import importlib.util
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

D = Path(__file__).parent
_sp = importlib.util.spec_from_file_location("vent_scene", D.parent / "vent" / "scene.py")
_v = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(_v)
S, rgb, tfig, tag, pen, show = _v.S, _v.rgb, _v.tfig, _v.tag, _v.pen, _v.show   # 寄り・止まって見えない揺れ・下地つきの札は深海の回と同じ物
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, tx  # noqa: E402

BLU, GRN, DIM = (120, 196, 255), (120, 226, 150), (120, 130, 146)
C_NOTE = "しくみを見せる概念図。差は見やすく大きくしています"
C_EARTH = "地球の写真：NASA Blue Marble ／ 動きは概念図"
C_IERS = "国際地球回転・基準系事業（IERS）の記録をもとに作成"
C_LOD = "IERS EOP 20 C04 の毎日の値を、年ごとに平均して作成"
C_DT = "NASA の表（Morrison & Stephenson 2004）をもとに作成"
C_CGPM = "第28回国際度量衡総会 決議5（2026年）をもとに作成"
LOD = {int(k): v for k, v in json.loads((D / "data/lod.json").read_text()).items()}
MON = json.loads((D / "data/month.json").read_text())


@lru_cache(maxsize=6)
def _bg(top, bot):
    g = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.array(top, np.float32) * (1 - g) + np.array(bot, np.float32) * g
    x = np.linspace(-1, 1, W, dtype=np.float32)[None, :, None]
    return a * (1 - .3 * x * x)


def ink(d, xy, s_, size, col, a=1.0):
    """明るい下地の上の小さい字(ふちどりを付けるとつぶれる)。"""
    d.text(xy, s_, font=_v.sg.F("YuGothB.ttc", size), fill=A(col, a), anchor="mm")


def near(img, cx, cy, k):
    """寄りの絵: 描き終わった図の (cx, cy) のまわりを k 倍に広げる。出典の字より前に呼ぶ。"""
    w, h = W / k, H / k
    img.paste(img.crop((int(cx - w / 2), int(cy - h / 2), int(cx + w / 2), int(cy + h / 2))).resize((W, H), Image.LANCZOS), (0, 0))


def night(img, top=(22, 30, 52), bot=(10, 13, 24)):
    return show(img, _bg(top, bot))


# ---- 数字の時計 ----
SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abfgcd"}


def _digit(d, x, y, h, ch, col, a, off):
    w, t = h * .52, h * .12
    p = dict(a=(0, 0, w, 0), b=(w, 0, w, h / 2), c=(w, h / 2, w, h), d=(0, h, w, h), e=(0, h / 2, 0, h), f=(0, 0, 0, h / 2), g=(0, h / 2, w, h / 2))
    for k, (x0, y0, x1, y1) in p.items():
        on = k in SEG.get(ch, "")
        if not on and off <= 0:
            continue
        g = t * .62
        if y0 == y1:
            q = [(x0 + g, y0), (x0 + g + t / 2, y0 - t / 2), (x1 - g - t / 2, y0 - t / 2), (x1 - g, y0), (x1 - g - t / 2, y0 + t / 2), (x0 + g + t / 2, y0 + t / 2)]
        else:
            q = [(x0, y0 + g), (x0 + t / 2, y0 + g + t / 2), (x0 + t / 2, y1 - g - t / 2), (x0, y1 - g), (x0 - t / 2, y1 - g - t / 2), (x0 - t / 2, y0 + g + t / 2)]
        d.polygon([(x + u, y + v) for u, v in q], fill=A(col, a if on else off))
    return w


def _wid(s, h):
    return sum(h * (.3 if c == ":" else .74) for c in s) - h * .22


def digits(img, xy, s, h, col, a=1.0, off=.05, hot=None):
    """真ん中を xy に、光る数字。hot は後ろから何字を赤くするか。"""
    im = Image.new("RGBA", (int(_wid(s, h) + h), int(h * 1.7)), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = h * .5
    for i, c in enumerate(s):
        k = RED if hot and i >= len(s) - hot else col
        if c == ":":
            for yy in (.3, .7):
                r = h * .065
                d.ellipse([x - r, h * (.35 + yy) - r, x + r, h * (.35 + yy) + r], fill=A(k, a))
            x += h * .3
        else:
            _digit(d, x, h * .35, h, c, k, a, off)
            x += h * .74
    gl = im.resize((im.width // 4, im.height // 4)).filter(ImageFilter.GaussianBlur(h * .03)).resize(im.size)
    p = (int(xy[0] - im.width / 2 + h * .06), int(xy[1] - im.height / 2))
    img.paste(gl, p, gl)
    img.paste(im, p, im)


SEQ = ["8:59:58", "8:59:58", "8:59:59", "8:59:60", "9:00:00", "9:00:01"]
NEG = ["8:59:57", "8:59:58", "9:00:00", "9:00:01"]
SEQ[0] = "8:59:57"


@rgb
def draw_clock(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    a = _bg((28, 40, 84), (236, 140, 84)).copy()
    sun = cl(s["sun"])
    sx, sy = 960 + 520 * sun, 800 - 60 * math.sin(now * .1) - 160 * sun
    yy, xx = np.ogrid[:H, :W]
    g = np.exp(-(((xx - sx) / 620.0) ** 2 + ((yy - sy) / 330.0) ** 2)).astype(np.float32)[..., None]
    a = a + g * np.array((90, 70, 30), np.float32)
    d = show(img, a)
    d.ellipse([sx - 90, sy - 90, sx + 90, sy + 90], fill=A((255, 236, 180), .9))
    for i in range(7):                                             # 流れる雲
        u = ((now * .012 + i * .17) % 1.2) - .1
        y = 120 + 74 * i
        for q in range(5):
            r = 60 + 26 * ((q * 7 + i) % 3)
            d.ellipse([u * W + q * 90 - r * 1.6, y - r * .22, u * W + q * 90 + r * 1.6, y + r * .22], fill=A((255, 226, 206), .1))
    pts = [(0, H)] + [(x, 830 + 34 * math.sin(x / 210) + 18 * math.sin(x / 77)) for x in range(0, W + 40, 40)] + [(W, H)]
    d.polygon(pts, fill=A((26, 26, 44)))
    neg = s["negs"] > .5
    q = NEG if neg else SEQ
    i = min(int(round(s["v"])), len(q) - 1)
    hot, fade = cl(s["hot"]), cl(s["fade"])
    x0, x1, y0, y1 = 260, 1660, 270, 610
    d.rounded_rectangle([x0 + 8, y0 + 16, x1 + 8, y1 + 16], 44, fill=A((0, 0, 0), .35))
    d.rounded_rectangle([x0, y0, x1, y1], 44, fill=(16, 18, 26, 255), outline=A(RED if hot > .5 and i == 3 else (150, 160, 180)), width=8)
    f = c.t % 1
    on = 1 - .7 * fade
    digits(img, ((x0 + x1) / 2, (y0 + y1) / 2), q[i], 210, (255, 190, 90) if i != 3 or neg else (255, 210, 120), on * (.94 + .06 * math.cos(f * 6.283)), .05, hot=2 if i == 3 and not neg and hot > .3 else None)
    d = pen(img)
    r = cl(s["ring"])
    if r > .01:                                                   # 1分の目もり: 60 と、61 こめ
        n = int(61 * r + .5)
        for k in range(61):
            x = 300 + k * 22
            last = k == 60
            if k < n:
                h_ = 34 if last else 22 + 5 * math.sin(now * 4 - k * .5)
                d.rounded_rectangle([x - 7, 690 - h_, x + 7, 690 + h_], 6, fill=A(RED if last else (255, 220, 150)))
        if r > .98:
            tx(d, (300 + 60 * 22, 748), "61", 44, RED)
            tx(d, (300 + 59 * 22 - 40, 748), "60", 36, WHITE)
    if s["beep"] > .02:
        for k, nm in enumerate(("58秒", "59秒", "60秒")):
            x = 600 + 360 * k
            w = (now * 1.2 - k * .33) % 1
            d.ellipse([x - 30 - 50 * w, 700 - 30 - 50 * w, x + 30 + 50 * w, 700 + 30 + 50 * w], outline=A(YEL, s["beep"] * (1 - w)), width=5)
            tx(d, (x, 700), "ピッ", 46, YEL, s["beep"])
            tx(d, (x + 100, 700), nm, 38, RED if k == 2 else WHITE, s["beep"])
    if fade > .02:
        tag(d, (960, 660), "この先、もう来ない", 52, WHITE, fade)
    if s["minus"] > .02:
        tag(d, (960, 700), "1秒を 足す → 1秒を 引く", 60, YEL, cl(s["minus"]))
    if s["gone"] > .02:
        g_ = cl(s["gone"])
        d.rounded_rectangle([700, 630, 1220, 750], 18, fill=A((14, 16, 24), .85 * g_))
        digits(img, (960, 690), "8:59:59", 84, (190, 196, 210), g_, 0)
        d = pen(img)
        d.line([(690, 756), (690 + 540 * g_, 756 - 132 * g_)], fill=A(RED), width=12)
    if s["lock"] > .02:
        tag(d, (960, 700), "足す ✕　引く ✕".replace("✕", "×"), 64, WHITE, cl(s["lock"]))
    if s["near"]:
        near(img, 1350, 470, 1.9)
    tfig.end(img, c, "時刻：NTT東日本・西日本の発表（2016年12月16日）をもとに作成" if not neg else C_NOTE)


# ---- 3つの町 ----
@rgb
def draw_world(img, t, c):
    s = S(c)
    d = night(img, (44, 54, 100), (20, 24, 50))
    sk = cl(s["skew"])
    if s["sun"] > .02:                                             # 同じ時計でも、太陽の高さはちがう
        now = s["t"]
        for k, (nm, off) in enumerate((("根室", 0.0), ("与那国島", 1.5))):
            x0 = 140 + 860 * k
            d.rounded_rectangle([x0, 190, x0 + 780, 740], 24, fill=A((92, 146, 200), .85))
            d.rectangle([x0, 640, x0 + 780, 740], fill=A((70, 110, 78)))
            d.arc([x0 + 90, 300, x0 + 690, 1000], 180, 360, fill=A(WHITE, .35), width=4)
            noon = 11.294 if k == 0 else 12.801                       # 太陽が真南に来る時刻(東経135度の時計で。均時差は入れない)
            th = math.pi * (.5 - (11 + (20 + 12 * now) / 60 - noon) / 12)
            sx, sy = x0 + 390 + 300 * math.cos(th), 650 - 350 * math.sin(th)
            d.ellipse([sx - 50, sy - 50, sx + 50, sy + 50], fill=A((255, 226, 120)))
            d.line([(x0 + 390, 300), (x0 + 390, 640)], fill=A(WHITE, .5), width=3)
            tx(d, (x0 + 390, 690), nm, 54, WHITE)
            tx(d, (x0 + 390, 236), "真南", 36, WHITE)
        digits(img, (960, 120), "11:%02d" % int(20 + 12 * now), 84, (255, 190, 90), 1, .05)
        tfig.end(img, c, "太陽の向きは、2つの町の経度（東経145.6度・123.0度）から計算")
        return
    fr = s["t"]
    for k, (key, nm, sub, hh, x) in enumerate((("ny", "ニューヨーク", "12月31日 夜", "6:59", 330), ("lon", "ロンドン", "12月31日 真夜中", "23:59", 960), ("jp", "東京", "1月1日 朝", "8:59", 1590))):
        a = cl(s[key])
        if a < .02:
            continue
        if sk:                                                     # 同じ瞬間の、3つの会社の時計
            nm, sub, hh = "会社" + "ABC"[k], "同じ日本の朝", "8:59"
        day = k == 2 and not sk
        y0 = 210 + 30 * (1 - a)
        d.rounded_rectangle([x - 290, y0, x + 290, y0 + 500], 28, fill=A((238, 168, 110) if day else ((24, 30, 64) if k == 1 else (54, 44, 92)), a), outline=A(WHITE, a * .5), width=3)
        if day:
            d.ellipse([x - 60, y0 + 300 - 50, x + 60, y0 + 300 + 70], fill=A((255, 240, 190), a))
        else:
            for i in range(26):
                xx, yy = x - 270 + (i * i * 97 + i * 31) % 540, y0 + 250 + (i * i * 53 + i * 17) % 140
                b = .5 + .5 * math.sin(c.t * 2 + i)
                d.ellipse([xx - 3, yy - 3, xx + 3, yy + 3], fill=A(WHITE, a * b))
        for i in range(9):
            h_ = 50 + (i * 37 + k * 23) % 90
            d.rectangle([x - 280 + i * 62, y0 + 490 - h_, x - 226 + i * 62, y0 + 490], fill=A((20, 20, 34), a))
        tx(d, (x, y0 + 54), nm, 52, WHITE, a)
        tx(d, (x, y0 + 112), sub, 36, (255, 236, 200), a)
        sec = 60 if not sk else 60
        off = (-.4, 0, .4)[k] * sk
        st = "%s:%02d" % (hh, sec)
        d.rounded_rectangle([x - 262, y0 + 144, x + 262, y0 + 238], 14, fill=A((14, 16, 24), a * .9))
        digits(img, (x, y0 + 190), st, 66, (255, 210, 120), a, .05, hot=2)
        d = pen(img)
        if sk > .05:
            tx(d, (x, y0 + 400), ("少し進む", "ちょうど", "少し遅れる")[k], 48, YEL, sk)
            d.arc([x - 46, y0 + 290, x + 46, y0 + 382], -90, -90 + 360 * ((c.t * .5 + off) % 1), fill=A(YEL, sk), width=8)
    tfig.end(img, c, C_IERS if not sk else C_NOTE)


# ---- 地球 ----
@lru_cache(maxsize=1)
def _tex():
    a = cv2.imread(str(D.parent / "nankyoku_s" / "earth.jpg").replace("\\", "/"), 1) if str(D).isascii() else cv2.imdecode(np.fromfile(str(D.parent / "nankyoku_s" / "earth.jpg"), np.uint8), 1)
    return cv2.cvtColor(a, cv2.COLOR_BGR2RGB)


@lru_cache(maxsize=8)
def _sph(R, lat):
    n = 2 * R
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    x, y = (x - R + .5) / R, (R - y - .5) / R
    r2 = x * x + y * y
    z = np.sqrt(np.clip(1 - r2, 0, 1))
    p = math.radians(lat)
    la = np.degrees(np.arcsin(np.clip(y * math.cos(p) + z * math.sin(p), -1, 1)))
    lo = np.degrees(np.arctan2(x, z * math.cos(p) - y * math.sin(p)))
    light = np.clip(.34 + .9 * (x * -.42 + y * .36 + z * .83), .12, 1.25)[..., None]
    return la, lo, np.clip((1 - np.sqrt(r2)) * R, 0, 1)[..., None], light


def globe(a, cx, cy, R, lon, lat):
    tx_ = _tex()
    h, w = tx_.shape[:2]
    la, lo, m_, li = _sph(R, round(lat, 1))
    u = (((lo + lon + 180) % 360) / 360 * w).astype(np.float32)
    v = ((90 - la) / 180 * h).astype(np.float32)
    g = cv2.remap(tx_, u, v, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP).astype(np.float32) * li * 1.25
    y0, x0 = int(cy - R), int(cx - R)
    p = a[y0:y0 + 2 * R, x0:x0 + 2 * R]
    p[:] = p * (1 - m_) + np.clip(g, 0, 255) * m_


def proj(lo, la, lon, lat, cx, cy, R):
    dl, p, q = math.radians(lo - lon), math.radians(lat), math.radians(la)
    x = math.cos(q) * math.sin(dl)
    y = math.cos(p) * math.sin(q) - math.sin(p) * math.cos(q) * math.cos(dl)
    z = math.sin(p) * math.sin(q) + math.cos(p) * math.cos(q) * math.cos(dl)
    return cx + R * x, cy - R * y, z


@lru_cache(maxsize=1)
def _stars():
    rng = np.random.RandomState(3)
    a = np.zeros((H, W, 3), np.float32) + np.array((7, 9, 20), np.float32)
    for _ in range(420):
        x, y, b = rng.randint(2, W - 2), rng.randint(2, H - 2), rng.rand()
        a[y:y + 2, x:x + 2] += 190 * b
    yy, xx = np.ogrid[:H, :W]
    return a, np.hypot(xx - 960, yy - 440).astype(np.float32)


@rgb
def draw_globe(img, t, c):
    s = St0(c)
    R, cx, cy = 310, 960, 455
    st, rr = _stars()
    halo = np.exp(-np.clip(np.abs(rr + 0) - R, 0, None) / 26.0)[..., None] * np.array((60, 120, 220), np.float32)
    a = np.roll(st, int(c.t * 6), 1) + halo
    lon, lat = s["lon"], s["lat"]
    wob = cl(s["wob"])
    lon += wob * 10 * math.sin(c.t * 2.2)
    globe(a, cx, cy, R, lon, lat)
    d = show(img, a)
    now = c.seg["start"] + c.t
    ti = cl(s["tide"])
    if ti > .02:                                                   # 海のふくらみ(月の側と反対側)。おおげさに描く
        b = 46 * ti
        for w_ in range(0, 5):
            d.ellipse([cx - R - b + w_ * 5, cy - R + 4 - w_, cx + R + b - w_ * 5, cy + R - 4 + w_], outline=A(BLU, .75 * ti - .1 * w_), width=7)
        tag(d, (470, 660), "海の水のふくらみ", 42, BLU, ti * (1 - cl(s["core"])))
    if s["rub"] > .02:
        for k in (-1, 1):
            for j in range(4):
                u = (now * .7 + j * .25) % 1
                an = math.radians(-34 + 68 * u) if k > 0 else math.radians(180 - 34 + 68 * u)
                x, y = cx + (R + 12) * math.cos(an), cy + (R + 12) * math.sin(an)
                d.ellipse([x - 12, y - 12, x + 12, y + 12], fill=A(ORG, s["rub"] * math.sin(u * 3.14)))
        tag(d, (1470, 660), "こすれて、勢いをうばう", 42, ORG, cl(s["rub"]) * (1 - cl(s["far"] * 3)))
    wh = cl(s["whl"])
    if wh > .02:                                                   # ブレーキが軽くふれた車輪
        x, y, r = 330, 360, 150
        d.ellipse([x - r, y - r, x + r, y + r], outline=A((60, 64, 76), wh), width=22)
        d.ellipse([x - r, y - r, x + r, y + r], outline=A((200, 206, 216), wh), width=6)
        for j in range(12):
            an = j * math.pi / 6 + now * 1.3
            d.line([(x, y), (x + (r - 20) * math.cos(an), y + (r - 20) * math.sin(an))], fill=A((200, 206, 216), wh * .8), width=3)
        for u in (-1, 1):
            d.rounded_rectangle([x + u * 24 - 18, y - r - 12, x + u * 24 + 18, y - r + 34], 6, fill=A(RED, wh))
        tx(d, (x, y + r + 46), "ブレーキが 軽くふれる", 38, WHITE, wh)
    mo = cl(s["moon"])
    if mo > .02:
        far = s["far"]
        mx, my = 1620 + 130 * far, 300 - 20 * far
        r = 78
        d.ellipse([mx - r, my - r, mx + r, my + r], fill=A((206, 206, 200), mo))
        for q, (u, v, k) in enumerate(((-.3, -.2, .24), (.25, .3, .3), (.35, -.35, .16), (-.35, .4, .18))):
            d.ellipse([mx + u * r - k * r, my + v * r - k * r, mx + u * r + k * r, my + v * r + k * r], fill=A((166, 166, 164), mo))
        tx(d, (mx, my + 116), "月", 50, WHITE, mo)
        if far > .02:
            arrow(d, (mx - 250, my), (mx - 110, my), YEL, 8, far, 30)
            tag(d, (1530, 560), "1年に 3.8cm 遠ざかる", 46, YEL, cl(far))
    sh = cl(s["sh"])
    if sh > .02:
        def spot(x, y, k=1.0, col=(0, 0, 0)):
            for r_, al in ((60, .25), (42, .4), (24, .85)):
                d.ellipse([x - r_, y - r_ * .8, x + r_, y + r_ * .8], fill=A(col, al * sh * k))
        run = s["run"]
        if s["rot"] > .5:                                          # 影を1か所に置き、下の地球だけを回す
            sl = s["sl"] * cl(s["anc"]) + lon * (1 - cl(s["anc"]))
            x, y, _ = proj(sl, 35, lon, lat, cx, cy, R)
            spot(x, y)
            tx(d, (x, y + 76), "計算した影", 40, YEL, cl(s["arc"] + s["d4000"]))
            px, py, z = proj(139.7, 35.7, lon, lat, cx, cy, R)
            d.ellipse([px - 13, py - 13, px + 13, py + 13], fill=A(RED), outline=A(WHITE), width=3)
            tx(d, (px + 20, py - 40), "東京", 46, WHITE, anchor="lm")
            if s["arc"] > .02 and s["d4000"] < .2:
                tag(d, (1500, 300), "44度", 76, YEL, cl(s["arc"]) * (1 - cl(s["d4000"] * 5)))
            if s["d4000"] > .02:
                arrow(d, (px - 20, py), (x + 54, y), YEL, 10, cl(s["d4000"]), 32)
                tag(d, (1500, 300), "約4,000km", 70, YEL, cl(s["d4000"] * 2 - .5))
        else:
            P0 = lambda u, o=0.0: proj(lon - 62 + 124 * u - o, 4 + 42 * u, lon, lat, cx, cy, R)
            two = cl(s["two"])
            for o, col, k in ((0, (255, 210, 90), 1.0),) + (((-34, WHITE, two),) if two > .02 else ()):
                pts = [P0(u / 40 * run, o)[:2] for u in range(41) if P0(u / 40 * run, o)[2] > .05]
                if len(pts) > 1:
                    d.line(pts, fill=A(col, .8 * sh * k), width=12, joint="curve")
            x, y, z = P0(run)
            if z > 0:
                if mo > .02:                                       # 月からのびる影
                    d.polygon([(1620, 222), (1620, 378), (x + 10, y + 24), (x + 10, y - 24)], fill=A((0, 0, 0), .45 * sh))
                spot(x, y)
            if mo < .02 and s["calc"] > .02:
                tag(d, (430, 330), "計算した影の道", 44, YEL, 1)
                tag(d, (1490, 560), "記録に残る影の道", 44, WHITE, two)
    co = cl(s["core"])
    if co > .02:                                                   # 切り口に見える鉄の海
        r = int(170 * co)
        d.ellipse([cx - r - 20, cy - r - 20, cx + r + 20, cy + r + 20], fill=A((90, 40, 24), .95))
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=A((240, 116, 36)))
        for j in range(9):
            an = math.radians(j * 40 + now * 14)
            d.arc([cx - r * .74, cy - r * .74, cx + r * .74, cy + r * .74], math.degrees(an), math.degrees(an) + 24, fill=A((255, 214, 120)), width=18)
        d.ellipse([cx - r * .36, cy - r * .36, cx + r * .36, cy + r * .36], fill=A((255, 236, 180)))
        tag(d, (1500, 500), "とけた鉄の海", 46, ORG, 0 if s["near"] else co)
        fa = cl(s["fast"])
        if fa > .02:
            tag(d, (430, 300), "外側は 速く", 48, BLU, fa)
            tag(d, (1500, 590), "流れは 遅く", 48, YEL, fa)
            for j in range(3):
                an = now * 60 + j * 120
                d.arc([cx - R - 30, cy - R - 30, cx + R + 30, cy + R + 30], an, an + 50, fill=A(BLU, fa), width=10)
    if s["fr"] > .02:
        px, py, _ = proj(2.1, 48.8, lon, lat, cx, cy, R)
        d.ellipse([px - 14, py - 14, px + 14, py + 14], fill=A(RED, s["fr"]), outline=A(WHITE, s["fr"]), width=3)
        tag(d, (px, py - 60), "ベルサイユ", 46, WHITE, cl(s["fr"]))
    if s["tok"] > .02:
        px, py, z = proj(139.7, 35.7, lon, lat, cx, cy, R)
        d.ellipse([px - 13, py - 13, px + 13, py + 13], fill=A(RED), outline=A(WHITE), width=3)
        tx(d, (px, py - 42), "東京", 46, WHITE)
        tag(d, (440, 330), "1秒で 約380m", 62, YEL, cl(c.t / 2 - 1))
    k = cl(s["clk"])
    if k > .02:                                                    # 地球と並べる時計(針は1秒に1目もり)
        x, y, r = 1580, 430, 150
        d.ellipse([x - r, y - r, x + r, y + r], fill=A((240, 240, 236), k), outline=A((90, 100, 120), k), width=10)
        for j in range(60):
            an = j * math.pi / 30
            r0 = r - (30 if j % 5 == 0 else 20)
            d.line([(x + r0 * math.sin(an), y - r0 * math.cos(an)), (x + (r - 14) * math.sin(an), y - (r - 14) * math.cos(an))], fill=A((60, 64, 76), k), width=5 if j % 5 == 0 else 2)
        for an, ln, wd, col in ((math.radians(-90 + .5), 74, 12, (40, 44, 54)), (math.radians(-4), 108, 9, (40, 44, 54)), (math.floor(now) * math.pi / 30, 116, 5, (220, 40, 40))):
            d.line([(x, y), (x + ln * math.sin(an), y - ln * math.cos(an))], fill=A(col, k), width=wd)
    if s["near"]:
        near(img, *{1: (960, 455, 1.7), 2: (1230, 520, 1.8), 3: (1150, 440, 1.6)}[int(s["near"])])
    tfig.end(img, c, C_DT if s["rot"] > .5 else C_EARTH, .4)


def St0(c):
    s = S(c)
    return s


# ---- 27回の一覧 ----
LEAPS = [(1972, 6), (1972, 12), (1973, 12), (1974, 12), (1975, 12), (1976, 12), (1977, 12), (1978, 12), (1979, 12), (1981, 6), (1982, 6), (1983, 6), (1985, 6), (1987, 12), (1989, 12), (1990, 12),
         (1992, 6), (1993, 6), (1994, 6), (1995, 12), (1997, 6), (1998, 12), (2005, 12), (2008, 12), (2012, 6), (2015, 6), (2016, 12)]
assert len(LEAPS) == 27 and sum(m == 12 for _, m in LEAPS) == 16


@rgb
def draw_leaps(img, t, c):
    s = S(c)
    d = night(img, (88, 120, 180), (46, 64, 108))
    z = cl(s["zoom"])
    y0, y1 = 1972, 2027 - 44 * z
    X = lambda y: 170 + (y - y0) / (y1 - y0) * 1580
    base = 620
    d.line([(150, base), (1780, base)], fill=A((170, 180, 200)), width=5)
    for y in range(1972, int(y1) + 1):
        if y % (10 if z < .5 else 1) == (0 if z < .5 else 0):
            d.line([(X(y), base), (X(y), base + 18)], fill=A(WHITE), width=3)
            tx(d, (X(y), base + 50), str(y), 38 if z < .5 else 34, WHITE)
    k = s["k"]
    sp, de = cl(s["split"]), cl(s["dec"])
    for i, (y, mo) in enumerate(LEAPS):
        a = cl(k - i)
        x = X(y + (mo / 12) * .96)
        if a < .02 or x > 1800:
            continue
        up = 90 * (1 - sp) + (170 if mo == 12 else 70) * sp
        col = (255, 200, 90) if not sp else ((255, 170, 90) if mo == 12 else BLU)
        top = base - 60 - up - 120 * (1 - a) + 6 * math.sin(c.t * 2 + i)
        d.line([(x, base), (x, top)], fill=A(col, a * .8), width=6)
        d.ellipse([x - 20, top - 20, x + 20, top + 20], fill=A(col, a), outline=A(WHITE, a), width=3)
        ink(d, (x, top - 1), "+1", 24, (30, 26, 20), a)
    if sp > .02:
        tag(d, (560, 250), "12月の最後 16回", 48, (255, 190, 110), cl(de))
        tag(d, (1280, 250), "6月の最後 11回", 48, BLU, sp)
    gp = cl(s["gap"])
    if gp > .02:
        xa, xb = X(2017), X(2027)
        d.rectangle([xa, 330, xa + (xb - xa) * gp, base], fill=A(RED, .22))
        tag(d, ((xa + xb) / 2 - 40, 290), "10年 0回", 60, WHITE, gp)
    st = cl(s["stop"])
    if st > .02:
        xa = X(2027)
        d.line([(xa, 200), (xa, 200 + 440 * st)], fill=A(RED), width=12)
        tag(d, (1380, 190), "2026年10月 実質的な廃止が決まる", 44, YEL, st)
    if s["minus"] > .02:
        b = .5 + .5 * math.sin(c.t * 4)
        d.ellipse([1650, 470, 1730, 550], fill=A((60, 90, 200), s["minus"] * (.5 + .5 * b)), outline=A(WHITE, s["minus"]), width=4)
        tx(d, (1690, 508), "−1", 40, WHITE, s["minus"])
        tag(d, (760, 250), "引く 1秒は まだ 0回", 56, WHITE, cl(s["minus"]) * (1 - cl(s["pct"])))
    if s["pct"] > .02:
        d.rounded_rectangle([300, 210, 1300, 280], 20, outline=A(WHITE, s["pct"]), width=4)
        d.rounded_rectangle([304, 214, 304 + 992 * .3 * cl(s["pct"]), 276], 16, fill=A(ORG, s["pct"]))
        tx(d, (800, 330), "2035年までに、1秒を引く確率", 40, WHITE, s["pct"])
    if s["q"] > .02:
        n = int(2 + c.t) % 4
        tag(d, (1560, 400), "次は いつ" + "？" * max(n, 1), 54, YEL, cl(s["q"]))
    tfig.end(img, c, C_CGPM if s["pct"] > .02 or s["minus"] > .02 else C_IERS)


# ---- 1日の長さの記録 ----
@rgb
def draw_lod(img, t, c):
    s = S(c)
    d = night(img, (44, 98, 108), (22, 50, 60))
    X = lambda y: 260 + (y - 1962) / 66 * 1500
    Y = lambda v: 610 - v * 122
    d.line([(250, Y(0)), (1790, Y(0))], fill=A(YEL, .35 + .65 * cl(s["zero"])), width=4 + int(4 * cl(s["zero"])))
    tx(d, (236, Y(0)), "24時間", 38, YEL, anchor="rm")
    for v in (1, 2, 3):
        d.line([(250, Y(v)), (1790, Y(v))], fill=A(WHITE, .14), width=2)
        tx(d, (236, Y(v)), "+%d" % v, 36, WHITE, anchor="rm")
    tx(d, (236, 190), "ミリ秒", 32, WHITE, anchor="rm")
    for y in range(1970, 2030, 10):
        tx(d, (X(y), 760), str(y), 36, WHITE)
    yr = max(s["yr"], 1962)
    for y in range(1962, 2027):
        k = cl(yr - y + 1)
        if k <= 0:
            continue
        v = LOD[y] * k
        col = (96, 190, 255) if LOD[y] < 0 else (255, 170, 90)
        x = X(y)
        top, bot = min(Y(v), Y(0)), max(Y(v), Y(0), min(Y(v), Y(0)) + 5)
        b = 1 if y == int(yr) else .72
        d.rectangle([x - 9, top, x + 9, bot], fill=A(col, b))
    yy = min(int(yr), 2026)
    if s["yr"] > 1962:
        x = X(yy)
        d.ellipse([x - 13, Y(LOD[yy]) - 13 - 3 * math.sin(c.t * 4), x + 13, Y(LOD[yy]) + 13 + 3 * math.sin(c.t * 4)], outline=A(WHITE), width=5)
        tx(d, (X(1994), 210), "%d年" % yy, 64, WHITE) if yy < 2010 else None
    if s["low"] > .02:
        tag(d, (1500, 330), "24時間より短い", 50, BLU, cl(s["low"]))
    if s["q"] > .02:
        tag(d, (1400, 300), "2026年は、また長めに", 50, ORG, cl(s["q"]))
    tfig.end(img, c, C_LOD, .5)


@rgb
def draw_season(img, t, c):
    s = S(c)
    d = night(img, (134, 108, 158), (72, 58, 98))
    a = cl(s["a"])
    X = lambda i: 260 + i * 128
    Y = lambda v: 470 - v * 230
    d.line([(190, Y(0)), (1740, Y(0))], fill=A(YEL, .8), width=4)
    tx(d, (1754, Y(0)), "年の平均", 34, YEL, anchor="lm")
    for i, v in enumerate(MON):
        k = cl(a * 12 - i) * (1 + .04 * math.sin(c.t * 2 + i))
        x = X(i)
        d.rectangle([x - 40, min(Y(v * k), Y(0)), x + 40, max(Y(v * k), Y(0))], fill=A(BLU if v < 0 else ORG, .9))
        tx(d, (x, 740), "%d月" % (i + 1), 38, WHITE)
    tag(d, (620, 230), "1日が長い（回り方が遅い）", 44, ORG, a)
    tag(d, (1480, 610), "1日が短い（速い）", 44, BLU, a * (1 if a > .6 else 0))
    if s["q"] > .02:
        z = 1 + .12 * math.sin(c.t * 2.4)
        x0, w = 1240, 420 * z
        d.rounded_rectangle([x0, 200, x0 + w, 280], 8, fill=A((230, 200, 130), cl(s["q"])))
        for j in range(21):
            d.line([(x0 + w * j / 20, 200), (x0 + w * j / 20, 226 if j % 5 else 244)], fill=A((60, 44, 20), cl(s["q"])), width=4)
    tfig.end(img, c, "IERS EOP 20 C04（1972〜2025年）を、月ごとに平均して作成", .5)


DTS = [(0, 64), (500, 200), (1000, 1570), (1500, 5710), (2000, 10580)]


@rgb
def draw_delta(img, t, c):
    s = S(c)
    d = night(img, (104, 72, 92), (52, 36, 52))
    X = lambda b: 1640 - b / 2000 * 1260
    Y = lambda v: 700 - v / 10800 * 470
    d.line([(330, 700), (1740, 700)], fill=A((170, 180, 200)), width=5)
    for h_ in (1, 2, 3):
        d.line([(330, Y(h_ * 3600)), (1740, Y(h_ * 3600))], fill=A(WHITE, .15), width=3)
        tx(d, (310, Y(h_ * 3600)), "%d時間" % h_, 38, WHITE, anchor="rm")
    for b, nm in ((0, "いま"), (500, "500年前"), (1000, "1000年前"), (2000, "2000年前")):
        tx(d, (X(b), 744), nm, 38, WHITE)
    xs, ys = [p[0] for p in DTS], [p[1] for p in DTS]
    x = max(s["x"], 1)
    q = [(X(b), Y(np.interp(b, xs, ys))) for b in np.linspace(0, x, 40)]
    d.polygon(q + [(X(x), 700), (X(0), 700)], fill=A(ORG, .28))
    d.line(q, fill=A(ORG), width=10, joint="curve")
    ex, ey = q[-1]
    r = 15 + 3 * math.sin(c.t * 4)
    d.ellipse([ex - r, ey - r, ex + r, ey + r], fill=A(YEL), outline=A(WHITE), width=3)
    for b, nm, dy in ((500, "3分あまり", -70), (1000, "26分", -70), (2000, "約3時間", -10)):
        if x > b - 20:
            tag(d, (X(b) + (190 if b == 2000 else 0), Y(np.interp(b, xs, ys)) + dy), nm, 50, YEL, 1)
    if s["why"] > .02:
        k = cl(s["why"])
        for i in range(4):
            xx = 1560 - i * 210
            h_ = 30 + i * 0
            w = 92 - i * 7
            d.rounded_rectangle([xx - w, 232, xx + w, 232 + h_], 8, fill=A(BLU, k))
        tx(d, (1140, 306), "昔ほど、1日が短い", 42, BLU, k)
    tfig.end(img, c, C_DT, .6)


# ---- 1日の長さの比べ ----
@rgb
def draw_ruler(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = night(img, (66, 52, 98), (32, 26, 52))
    x0, x1 = 240, 1560

    def bar(y, x_, col, nm, h_=90, a=1.0):
        d.rounded_rectangle([x0, y, x_, y + h_], 12, fill=A(col, a))
        tx(d, (x0 + 10, y - 34), nm, 44, WHITE, a, anchor="lm")
        u = (now * .25) % 1
        d.rectangle([x0 + (x_ - x0 - 20) * u, y, x0 + (x_ - x0 - 20) * u + 20, y + h_], fill=A(WHITE, .25 * a))
    if s["train"] > .5:                                            # 新幹線の 15cm
        g = s["go"]
        d.rectangle([0, 640, W, 660], fill=A((150, 156, 168)))
        for j in range(30):
            d.rectangle([j * 70, 660, j * 70 + 30, 680], fill=A((90, 80, 70)))
        nx = 900 + 150 * g
        d.polygon([(0, 400), (nx - 260, 400), (nx - 60, 500), (nx, 570), (nx - 20, 620), (0, 620)], fill=A((240, 244, 250)))
        d.polygon([(0, 560), (nx - 10, 560), (nx, 580), (0, 590)], fill=A((40, 90, 190)))
        for j in range(9):
            d.rounded_rectangle([40 + j * 78 + 150 * g - 150, 440, 90 + j * 78 + 150 * g - 150, 496], 8, fill=A((50, 60, 80)))
        d.line([(900, 360), (900, 700)], fill=A(YEL, .8), width=4)
        d.line([(nx, 360), (nx, 700)], fill=A(YEL, .8), width=4)
        tag(d, (1240, 330), ("0.0028秒で 23cm" if s["cm"] > 20 else "0.0018秒で 15cm"), 66, YEL, cl(g * 2))
        tx(d, (430, 330), "時速300km", 54, WHITE)
        tfig.end(img, c, "自分で計算：時速300km × " + ("0.0028秒 ＝ 23cm" if s["cm"] > 20 else "0.0018秒 ＝ 15cm"))
        return
    if s["y5"] > .5:
        g = cl(s["prog"])
        bar(480, x0 + (x1 - x0) * max(g, .02), ORG, "1日が 1秒 のびるまで")
        d.rounded_rectangle([x0, 480, x1, 570], 12, outline=A(WHITE, .7), width=4)
        for j in range(6):
            xx = x0 + (x1 - x0) * j / 5.5
            d.line([(xx, 580), (xx, 604)], fill=A(WHITE), width=4)
            tx(d, (xx, 636), "%d万年" % j if j else "0", 38, WHITE)
        if s["cross"] > .02:
            tag(d, (900, 300), "実際は、ほぼ 1年に 1秒", 64, YEL, cl(s["cross"]))
        tfig.end(img, c, "自分で計算：1日は100年に1.8ミリ秒のびる（Stephenson ほか 2016）")
        return
    if s["two"] > .5:
        g, o, r = cl(s["gap"]), cl(s["old"]), cl(s["rul"])
        anc = s["anc"] > .5
        bar(330, x1 - 110, BLU, "2000年前の1日" if anc else "約200年前の1日" if max(o, r) > .5 else "手本にした1秒（空の観測から）")
        bar(520, x1, ORG, "時計の物差しの24時間" if anc else "いまの地球の1日" if max(o, r) > .5 else "いまの地球の1秒")
        if g > .02:
            d.rectangle([x1 - 110, 330, x1, 610], outline=A(RED, g), width=6)
            tag(d, (x1 + 130, 470), "小さな差", 50, YEL, g * (.8 + .2 * math.sin(now * 4)))
        if r > .02:
            yy = 646
            d.rounded_rectangle([x0, yy, x0 + (x1 - 110 - x0) * r, yy + 70], 8, fill=A((232, 204, 138)))
            for j in range(0, int(60 * r)):
                xx = x0 + (x1 - 110 - x0) * j / 60
                d.line([(xx, yy), (xx, yy + (40 if j % 5 == 0 else 22))], fill=A((70, 50, 20)), width=3)
            ink(d, (x0 + 260, yy + 52), "200年前の物差し", 32, (60, 40, 16), r)
        tfig.end(img, c, "手本の1秒：NIST の説明をもとにした概念図。差は大きく描いています" if not anc else C_DT)
        return
    cu = cl(s["cut"])
    bar(430, x1, BLU, "24時間" if "cut" not in str(c.seg["scene"].get("st", {})) else "地球が1回まわる ＝ 1日", 110)
    for j in range(1, int(64 * cu)):
        d.line([(x0 + (x1 - x0) * j / 64, 430), (x0 + (x1 - x0) * j / 64, 540)], fill=A((16, 20, 36)), width=4)
    if cu > .5:
        d.rectangle([x0, 430, x0 + (x1 - x0) / 64, 540], fill=A(YEL))
        tag(d, (x0 + 330, 640), "8万6400分の1 ＝ 1秒", 50, YEL, cu)
    ms = cl(s["ms"])
    if ms > .02:
        d.rectangle([x1, 430, x1 + 90 * ms, 540], fill=A(RED, .7 + .3 * math.sin(now * 4)))
        tag(d, (x1 + 40, 620), "のびたぶん", 46, WHITE, ms)
    sh = cl(s["short"])
    if sh > .02:
        d.rectangle([x1 - 90 * sh, 430, x1, 540], fill=A((14, 16, 28)))
        d.rectangle([x1 - 90 * sh, 430, x1, 540], outline=A(RED), width=5)
        tag(d, (x1 - 60, 630), "1.65ミリ秒 短い", 54, YEL, sh)
    if s["q"] > .02:
        x = x1 + 60 + 20 * math.sin(now * 3)
        tx(d, (x, 485), "？", 130, YEL, cl(s["q"]) * (1 - cl(s["ms"] * 5)))
    tfig.end(img, c, "差は見やすく大きくしています／研究：Stephenson ほか 2016" if not sh else C_LOD)


# ---- 原子の波 ----
@rgb
def draw_atom(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = night(img, (58, 66, 150), (26, 30, 80))
    a = cl(s["a"])
    cx, cy = 380, 440
    for k in range(3):
        th = now * (1.1 + .3 * k) + k * 2.1
        q = Image.new("RGBA", (500, 500), (0, 0, 0, 0))
        e = ImageDraw.Draw(q)
        e.ellipse([30, 170, 470, 330], outline=A(BLU, .7 * a), width=5)
        x, y = 250 + 220 * math.cos(th), 250 + 80 * math.sin(th)
        e.ellipse([x - 13, y - 13, x + 13, y + 13], fill=A(WHITE, a))
        q = q.rotate(60 * k, resample=Image.BILINEAR)
        img.paste(q, (cx - 250, cy - 250), q)
    d = pen(img)
    r = 52 + 4 * math.sin(now * 5)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=A((255, 180, 90), a))
    ink(d, (cx, cy), "Cs", 52, (50, 30, 10), a)
    tx(d, (cx, 720), "セシウムの原子", 46, WHITE, a)
    w = cl(s["wave"])
    if w > .02:
        xe = 700 + 1060 * w
        pts = [(x, 440 + 90 * math.sin((x - now * 260) / 22)) for x in range(700, int(xe), 4)]
        if len(pts) > 1:
            d.line(pts, fill=A((255, 214, 110)), width=7, joint="curve")
    n = cl(s["n"])
    if n > .02:
        tx(d, (1230, 250), "1秒 ＝ " + format(int(9192631770 * n), ",") + " 回", 66, YEL, 1)
    if s["q"] > .02:
        tag(d, (1230, 650), "この1秒は、どの1秒に合わせた？", 52, WHITE, cl(s["q"]))
    tfig.end(img, c, "1秒の決まり：国際度量衡局（BIPM）")


# ---- しずくとコップ ----
@rgb
def draw_cup(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    many = cl(s["many"])
    d = night(img, (44, 62, 84), (20, 28, 42))
    d.rectangle([0, 740, W, H], fill=A((96, 74, 56)))
    if many > .02:
        k = many
        for j in range(12):
            for i in range(28):
                if (i + j * 28) / 336 > k:
                    continue
                x, y = 130 + i * 62, 300 + j * 40
                d.polygon([(x - 18, y - 16), (x + 18, y - 16), (x + 13, y + 16), (x - 13, y + 16)], fill=A((80, 176, 250), .9), outline=A(WHITE, .7))
        tfig.end(img, c, "自分で計算：西暦0年のずれ 10,580秒（NASA の表）。絵の数は目安")
        return
    cx = 960
    n = cl(s["n"] / 365)
    tp = cl(s["tap"])
    if tp > .02:
        d.rounded_rectangle([cx - 330, 130, cx + 30, 190], 20, fill=A((186, 194, 206), tp))
        d.rounded_rectangle([cx - 30, 150, cx + 30, 250], 14, fill=A((186, 194, 206), tp))
        d.rounded_rectangle([cx - 210, 84, cx - 110, 130], 12, fill=A((150, 158, 172), tp))
        u = (now * 1.1) % 1
        y = 262 + 330 * u * u
        if y < 700 - 330 * n:
            d.polygon([(cx, y - 30), (cx - 14, y), (cx + 14, y)], fill=A(BLU, tp))
            d.ellipse([cx - 15, y - 10, cx + 15, y + 20], fill=A(BLU, tp))
    top, bot, w0, w1 = 380, 735, 190, 140
    lv = bot - (bot - top - 10) * n
    ww = w1 + (w0 - w1) * (bot - lv) / (bot - top)
    if n > .004:
        d.polygon([(cx - ww, lv), (cx + ww, lv), (cx + w1, bot), (cx - w1, bot)], fill=A((70, 160, 240), .85))
        d.ellipse([cx - ww, lv - 14 + 3 * math.sin(now * 5), cx + ww, lv + 14], fill=A((150, 212, 255), .9))
    d.line([(cx - w0, top), (cx - w1, bot), (cx + w1, bot), (cx + w0, top)], fill=A(WHITE, .9), width=8, joint="curve")
    d.ellipse([cx - w0, top - 16, cx + w0, top + 16], outline=A(WHITE, .9), width=5)
    ov = cl(s["over"])
    if ov > .02:
        for k in (-1, 1):
            d.line([(cx + k * w0, top), (cx + k * (w1 + 20), bot)], fill=A((110, 190, 250), ov), width=26)
        r = 620 * ov
        d.ellipse([cx - r, 750 - 24, cx + r, 750 + 34], fill=A((90, 176, 246), .85))
    tx(d, (cx - 330, 560), "%d日め" % max(1, int(s["n"])), 62, WHITE) if s["n"] >= 1 and not ov else None
    tx(d, (cx + 300, 400), "ここで 1秒", 46, YEL, anchor="lm")
    d.line([(cx + 200, 400), (cx + 290, 400)], fill=A(YEL), width=5)
    if s["pour"] > .02:
        tag(d, (430, 330), "時計を 1秒 待たせる", 52, RED, cl(s["pour"]))
    if s["near"]:
        near(img, 1010, 560, 1.8)
    tfig.end(img, c, "自分で計算：2.8ミリ秒 × 365日 ＝ 約1秒")


# ---- 機械 ----
@rgb
def draw_srv(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = night(img, (18, 26, 44), (8, 10, 18))
    heat, down = cl(s["heat"]), cl(s["down"])
    if s["calc"] > .5:                                            # かかった時間の引き算
        bk, ng = cl(s["back"]), cl(s["neg"])
        d.rounded_rectangle([220, 200, 1700, 740], 24, fill=A((14, 20, 32)), outline=A((90, 120, 160)), width=5)
        tx(d, (300, 300), "終わった時刻", 52, WHITE, anchor="lm")
        tx(d, (300, 420), "始まった時刻", 52, WHITE, anchor="lm")
        e = 59 if bk > .3 or (ng > .3 and not s["eq"]) else 60
        digits(img, (1260, 300), "8:59:58" if e < 60 else "9:00:00", 84, RED if e < 60 else BLU, 1, .05)
        digits(img, (1260, 420), "8:59:59", 84, BLU, 1, .05)
        d = pen(img)
        d.line([(290, 500), (1630, 500)], fill=A(WHITE), width=5)
        tx(d, (300, 600), "かかった時間", 52, WHITE, anchor="lm")
        bl = .7 + .3 * math.sin(now * 6)
        if ng > .3:
            tx(d, (1260, 600), "マイナス", 100, RED, ng * bl)
        else:
            tx(d, (1260, 600), "0 以上", 90, GRN, cl(s["eq"]) * bl if s["eq"] else bl)
        if s["believe"] > .02:
            tag(d, (960, 150), "「時間は、戻らない」はずだった", 54, YEL, cl(s["believe"]))
        if 0.02 < bk:
            an = now * 120
            d.arc([1560, 250, 1650, 340], -an, -an + 270, fill=A(RED, bk), width=10)
        tfig.end(img, c, "Cloudflare の記録をもとにした概念図。時刻は例")
        return
    z = 1 + .12 * cl(s["near"])
    for j in range(7):
        x = 960 + (j - 3) * 262 * z
        w = 116 * z
        d.rounded_rectangle([x - w, 180, x + w, 770], 14, fill=A((40, 48, 62)), outline=A((84, 96, 116)), width=5)
        for i in range(11):
            y = 210 + i * 50
            d.rounded_rectangle([x - w + 16, y, x + w - 16, y + 36], 6, fill=A((22, 28, 38)))
            hot = (j * 5 + i * 3) % 17 / 17 < heat
            for q in range(4):
                b = math.sin(now * (14 if hot else 3 + q) + j * 2 + i * 1.7 + q) > -.2
                col = (255, 84, 50) if hot else (90, 230, 140)
                if down > .1 and (j * 7 + i * 5) % 19 / 19 < down:
                    col, b = (200, 40, 40), math.sin(now * 5) > 0
                if b:
                    d.ellipse([x - w + 30 + q * 26, y + 11, x - w + 44 + q * 26, y + 25], fill=A(col))
            if hot:
                d.rectangle([x + 10, y + 10, x + 10 + (w - 40) * (.6 + .4 * math.sin(now * 9 + i + j)), y + 26], fill=A((255, 110, 50), .9))
    if heat > .02:
        d.rectangle([0, 0, W, H], fill=A((255, 60, 20), .13 * heat * (1 + .4 * math.sin(now * 5))))
    if down > .05 and not heat and not s["cmp"]:
        tag(d, (960, 470), "つながりません", 110, WHITE, down, bg=(150, 20, 20))
    if s["wait"] > .02:
        k = cl(s["wait"])
        d.rounded_rectangle([460, 590, 1460, 640], 16, fill=A((10, 12, 20)), outline=A(WHITE), width=3)
        d.rounded_rectangle([464, 594, 464 + 992 * k, 636], 14, fill=A(RED))
        tag(d, (960, 690), "%d分" % int(40 * k), 52, YEL, 1)
    if s["cmp"] > .02:
        tag(d, (960, 300), "ずれ ＜ 1秒の調整", 96, YEL, cl(s["cmp"]))
    tfig.end(img, c, C_CGPM if s["cg"] > .5 else "Meta の技術記事（2022年）をもとにした想像図")


# ---- 1秒をうすめる ----
@rgb
def draw_smear(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = night(img, (48, 92, 128), (24, 46, 70))
    a, sp, go, b = cl(s["a"]), cl(s["spread"]), cl(s["go"]), cl(s["b"])
    x0, x1 = 240, 1680

    def row(y, hrs, nm, k, al):
        xe = x0 + (x1 - x0) * hrs / 24
        d.rounded_rectangle([x0, y, xe, y + 100], 12, fill=A((50, 70, 96), al), outline=A(WHITE, .6 * al), width=3)
        n = 72 * hrs // 24
        for i in range(int(n)):
            xx = x0 + (xe - x0) * (i + .5) / n
            f = cl(k * n - i)
            d.rectangle([xx - 5, y + 96 - 60 * f, xx + 5, y + 96], fill=A(RED, al * f))
        tx(d, (x0, y - 32), nm, 46, WHITE, al, anchor="lm")
        return x0 + (xe - x0) * k

    if sp < .98:                                                   # かたまりの 1 秒が、下の帯へ散る
        r = 70 * a * (1 - .8 * sp)
        d.rounded_rectangle([960 - r, 300 - r * .8, 960 + r, 300 + r * .8], 18, fill=A(RED, 1 - sp))
        tx(d, (960, 300), "1秒", 56, WHITE, a * (1 - sp))
        rng = np.random.RandomState(1)
        for i in range(60):
            u = cl(sp * 1.6 - rng.rand() * .6)
            x = 960 + (x0 + (x1 - x0) * i / 60 - 960) * u
            y = 300 + 230 * u
            if 0 < u < 1:
                d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=A(RED))
    if b > .02:
        row(300, 24, "24時間で うすめる", 1, 1)
        row(540, 17, "17時間で うすめる", b, b)
        for h_ in range(0, 25, 6):
            tx(d, (x0 + (x1 - x0) * h_ / 24, 690), "%d時間" % h_, 36, WHITE)
        x = x0 + (x1 - x0) * ((now * .07) % 1)
        d.line([(x, 250), (x, 660)], fill=A(YEL), width=5)
        if s["diff"] > .02:
            tag(d, (960, 165), "同じ瞬間でも、時計がちがう", 54, YEL, cl(s["diff"]))
    else:
        xx = row(530, 24, "24時間" if sp > .1 else "", go if go else .0, max(sp, .3 * a))
        for h_ in range(0, 25, 6):
            tx(d, (x0 + (x1 - x0) * h_ / 24, 680), "%d時間" % h_, 36, WHITE, sp)
        if go > .01:
            d.line([(xx, 500), (xx, 650)], fill=A(YEL), width=6)
            tag(d, (960, 320), "1秒を、10万分の1ずつ長く", 56, YEL, cl(go * 3) * (1 - cl(s["done"])))
        tag(d, (960, 320), "1秒ぶん、足し終わり", 62, GRN, cl(s["done"]))
    tfig.end(img, c, "Google・Meta の公開資料をもとに作成")


# ---- ゆるすはば ----
@rgb
def draw_gate(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = night(img, (44, 104, 92), (22, 52, 50))
    g, x = cl(s["g"]), cl(s["x"])
    cx, cy = 960, 520
    w = 40 + 680 * g
    d.rounded_rectangle([cx - w, cy - 90, cx + w, cy + 90], 16, fill=A((70, 170, 120), .45), outline=A(GRN), width=6)
    d.line([(160, cy), (1760, cy)], fill=A(WHITE, .5), width=4)
    d.line([(cx, cy - 130), (cx, cy + 130)], fill=A(YEL), width=6)
    px = cx + 16 * math.sin(now * 1.4) * (1 + 2 * g)
    d.ellipse([px - 20, cy - 20, px + 20, cy + 20], fill=A(BLU), outline=A(WHITE), width=4)
    tx(d, (cx, cy + 166), "時計と地球が ぴったり", 42, YEL)
    if g < .3:
        tag(d, (cx, cy - 190), "ゆるすずれ 0.9秒まで", 54, WHITE, 1 - g * 3)
    else:
        tx(d, (cx - w, cy + 130), "−1時間", 46, GRN, g)
        tx(d, (cx + w, cy + 130), "＋1時間", 46, GRN, g)
    if x > .02:
        d.rounded_rectangle([cx - 20, cy - 90, cx + 20, cy + 90], 4, outline=A(RED, x), width=6)
        tag(d, (cx + 330, cy - 160), "はばは 4000倍", 60, YEL, x)
        arrow(d, (cx + 30, cy - 40), (cx + 30 + 620 * x, cy - 40), YEL, 8, x, 30)
    if s["now"] > .02:
        tag(d, (cx, cy - 190), "いまの差 約0.1秒", 60, BLU, cl(s["now"]) * (1 - cl(s["yrs"] * 5)))
    if s["yrs"] > .02:
        k = cl(s["yrs"])
        arrow(d, (cx, cy - 50), (cx + 560 * k, cy - 50), ORG, 10, 1, 34)
        tag(d, (cx, cy - 200), "端に着くまで 少なくとも数百年", 58, YEL, cl(k * 4 - 1) * (1 - cl(s["ask"] * 4)))
    if s["ask"] > .02:
        tag(d, (cx, cy - 200), "着いたあとのことは、決まっていない", 58, WHITE, cl(s["ask"] * 4 - 1.2))
    tfig.end(img, c, C_CGPM)


@rgb
def draw_need(img, t, c):
    s = S(c)
    now = c.seg["start"] + c.t
    d = night(img, (70, 86, 140), (34, 42, 76))
    a = s["a"]
    for k, nm in enumerate(("電気", "交通", "通信", "宇宙")):
        q = cl(a * 4 - k)
        x, y = 330 + 420 * k, 400
        if q < .02:
            continue
        d.rounded_rectangle([x - 180, y - 190, x + 180, y + 190], 26, fill=A((44, 62, 96), q), outline=A(WHITE, .5 * q), width=4)
        if k == 0:                                                 # 鉄塔
            for u in (-1, 1):
                d.line([(x + u * 70, y + 110), (x + u * 14, y - 130)], fill=A(YEL, q), width=8)
            for j, ww in ((-90, 90), (-40, 110)):
                d.line([(x - ww, y + j), (x + ww, y + j)], fill=A(YEL, q), width=8)
            for j in range(4):
                d.line([(x - 60 + j * 10, y + 90 - j * 50), (x + 50 - j * 10, y + 40 - j * 50)], fill=A(YEL, q), width=5)
        elif k == 1:                                               # 電車
            o = 8 * math.sin(now * 2)
            d.rounded_rectangle([x - 90 + o, y - 110, x + 90 + o, y + 70], 26, fill=A((230, 236, 244), q))
            d.rounded_rectangle([x - 66 + o, y - 80, x + 66 + o, y - 10], 10, fill=A((40, 60, 90), q))
            for u in (-50, 50):
                d.ellipse([x + u - 14 + o, y + 20, x + u + 14 + o, y + 48], fill=A(YEL, q))
            d.line([(x - 120, y + 90), (x + 120, y + 90)], fill=A(WHITE, q), width=6)
        elif k == 2:                                               # 電波
            d.line([(x, y + 110), (x, y - 20)], fill=A(WHITE, q), width=12)
            for j in range(3):
                r = 34 + 40 * ((j + now * .8) % 3)
                for st in (-50, 130):
                    d.arc([x - r, y - 40 - r, x + r, y - 40 + r], st, st + 100, fill=A(BLU, q * (1 - r / 170)), width=10)
            d.ellipse([x - 16, y - 56, x + 16, y - 24], fill=A(YEL, q))
        else:                                                      # 人工衛星
            an = now * .8
            d.ellipse([x - 60, y - 60, x + 60, y + 60], fill=A((70, 140, 220), q))
            d.arc([x - 140, y - 70, x + 140, y + 70], 0, 360, fill=A(WHITE, .4 * q), width=3)
            sx, sy = x + 140 * math.cos(an), y + 70 * math.sin(an)
            d.rectangle([sx - 14, sy - 14, sx + 14, sy + 14], fill=A(WHITE, q))
            for u in (-1, 1):
                d.rectangle([sx + u * 32 - 14, sy - 9, sx + u * 32 + 14, sy + 9], fill=A(YEL, q))
        tx(d, (x, y + 150), nm, 54, WHITE, q)
    u = (now * .2) % 1
    d.line([(150, 690), (1770, 690)], fill=A(GRN), width=8)
    d.ellipse([150 + 1620 * u - 16, 674, 150 + 1620 * u + 16, 706], fill=A(WHITE))
    tx(d, (960, 740), "とぎれない時刻", 46, GRN, cl(a * 2))
    tfig.end(img, c, C_CGPM)
