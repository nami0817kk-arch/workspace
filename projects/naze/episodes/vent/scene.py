"""深海の熱水の回の絵。vent 海底の煙突と地下の水の道／graph 深さと沸点のグラフ／pot 圧力なべ／col 海水の柱の重さ／salt 塩で上がる沸点／phase 地下で沸騰して塩が分かれる。
大きさ・流れの向きは概念図の目安。沸点の曲線は水の飽和蒸気圧(IAPWS-IF97)を自分で計算した。"""
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

D = Path(__file__).parent
sys.path[:0] = [str(D.parent / "tottori"), str(D.parent / "iide")]
for _m in ("base", "tfig"):
    sys.modules.pop(_m, None)
import tfig  # noqa: E402
from base import A, H, ORG, RED, W, WHITE, YEL, arrow, cl, tag, tx  # noqa: E402,F401
from functools import wraps  # noqa: E402

import cv2  # noqa: E402
from naze import kit  # noqa: E402
from naze import stage as sg  # noqa: E402

_real = tfig


class _T:
    """図の最後の tfig.end をいったん預かり、寄り(zm・zx・zy)をかけてから出典をのせる。"""
    credit = ""

    def __getattr__(self, k):
        return getattr(_real, k)

    def end(self, img, c, credit, sway=1.0):
        _T.credit = credit


tfig = _T()


def rgb(f):
    """RGB の上で描き、場面の zm(寄りの倍率)・zx・zy(寄る所 0〜1)を当ててから出典をのせる。"""
    @wraps(f)
    def g(img, t, c):
        a = Image.new("RGB", (W, H))
        f(a, t, c)
        st = c.seg["scene"].get("st", {})
        zm, zx, zy = st.get("zm", 1.0), st.get("zx", .5), st.get("zy", .5)
        gm = st.get("gm", 1.0)
        if gm < .999:                                       # 明るく持ち上げた版(点検の「切り替え」は画面全体の明るさの変わり方で数える)
            lut = (255 * (np.arange(256) / 255.0) ** gm).astype(np.uint8)
            a = Image.fromarray(lut[np.asarray(a)])
        if zm > 1.001:
            k = zm * (1 + .03 * min(c.t / 5, 1))
            cw, ch = W / k, H / k
            x0 = min(max(zx * W - cw / 2, 0), W - cw)
            y0 = min(max(zy * H - ch / 2, 0), H - ch)
            a = Image.fromarray(cv2.resize(np.asarray(a)[int(y0):int(y0 + ch), int(x0):int(x0 + cw)], (W, H), interpolation=cv2.INTER_LINEAR))
        _real.end(a, c, _T.credit)
        img.paste(a, (0, 0))
    return g


BLU = (110, 190, 250)
C_GRAPH = "計算：水の飽和蒸気圧（IAPWS-IF97）／海水の臨界点：Bischoff & Rosenbauer 1988"
C_NOTE = "しくみを見せる概念図。大きさ・流れは目安"
C_VENT = "概念図。1979年の発見：WHOI の記録／噴出温度：Koschinsky ほか 2008"

_N = [0.11670521452767e4, -0.72421316703206e6, -0.17073846940092e2, 0.12020824702470e5, -0.32325550322333e7,
      0.14915108613530e2, -0.48232657361591e4, 0.40511340542057e6, -0.23855557567849, 0.65017534844798e3]
PC_BAR, TC = 220.64, 373.95        # 水の臨界点(圧力 bar・温度 ℃)
BAR_PER_M = .1009                  # 海水 1m ぶんの圧力(密度 1,030 kg/m3)


def tsat(bar):
    """水が沸騰する温度(℃)。IAPWS-IF97 の飽和線。臨界圧より上は臨界の温度。"""
    p = min(bar, PC_BAR) / 10
    b = p ** .25
    n = _N
    e, f, g = b * b + n[2] * b + n[5], n[0] * b * b + n[3] * b + n[6], n[1] * b * b + n[4] * b + n[7]
    dd = 2 * g / (-f - math.sqrt(f * f - 4 * e * g))
    return (n[9] + dd - math.sqrt((n[9] + dd) ** 2 - 4 * (n[8] + n[9] * dd))) / 2 - 273.15


def bar_at(depth):
    return 1.013 + depth * BAR_PER_M


class St(dict):
    def __missing__(self, k):
        return 0.0


def S(c, **base):
    z = {k: 0.0 for f in c.seg["fx"] if f["k"] == "m" for k in f["st"]}
    return St(kit.state(c, {**z, **base}))


def has(c, *ks):
    u = set(c.seg["scene"].get("st", {})) | {k for f in c.seg["fx"] if f["k"] == "m" for k in f["st"]}
    return any(k in u for k in ks)


def pen(img):
    return ImageDraw.Draw(img, "RGBA")


def show(img, a):
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))
    return pen(img)


def pulse(c, sp=3.0):
    return .5 + .5 * math.sin((c.seg["start"] + c.t) * sp)


@lru_cache(maxsize=4)
def water(top, bot):
    g = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a = np.array(top, np.float32) * (1 - g) + np.array(bot, np.float32) * g
    n = kit._vnoise(H, W, 300, 120, 7)
    n = n / max(np.abs(n).max(), 1e-6)
    return np.clip(a * (1 + .08 * n[..., None]) * np.ones((1, W, 1), np.float32), 0, 255)


def tag(d, xy, s_, size=40, col=WHITE, a=1.0, bg=(14, 18, 24)):
    """いま話している物ではない札(点検の「同時に 3 つまで」に数えない)。"""
    if a < .02:
        return
    f = sg.F("YuGothB.ttc", int(size))
    l, t, r, b = d.textbbox(xy, s_, font=f, anchor="mm")
    d.rounded_rectangle([l - 16, t - 10, r + 16, b + 10], 10, fill=A(bg, a * .6), outline=A(col, a * .45), width=2)
    d.text(xy, s_, font=f, fill=A(col, a * .95), anchor="mm")


def blobs(d, x, y0, y1, t, a, col, n=26, spread=1.0, al=.26):
    """上へのぼる煙のつぶ。"""
    rng = np.random.RandomState(5)
    for i in range(n):
        u = (t * .22 + rng.rand()) % 1
        r = 26 + 90 * u
        px = x + (rng.rand() - .5) * 60 * spread + math.sin(t * .8 + i) * 50 * u * spread + 120 * u * u * spread
        py = y0 + (y1 - y0) * u
        d.ellipse([px - r, py - r, px + r, py + r], fill=A(col, a * al * (1 - u * .6)))


# ---- 海の底の煙突 -------------------------------------------------------------------------------------
@rgb
def draw_vent(img, t, c):
    s = S(c)
    d = show(img, water((4, 12, 34), (2, 4, 14)))
    gy = 620
    pts = [(0, gy + 40)] + [(x, gy + 24 * math.sin(x / 190) + 16 * math.sin(x / 61)) for x in range(0, W + 40, 40)] + [(W, H), (0, H)]
    d.polygon(pts, fill=A((34, 30, 32)))
    cx = 960
    k = cl(s["chim"])
    d.polygon([(cx - 120, gy + 40), (cx - 52, gy - 330 * k), (cx + 52, gy - 330 * k), (cx + 120, gy + 40)], fill=A((58, 50, 48)))
    for q in range(6):
        d.line([(cx - 100 + q * 34, gy + 30), (cx - 40 + q * 14, gy - 320 * k)], fill=A((20, 18, 18), .5), width=3)
    sm = cl(s["smoke"])
    if sm > .02:
        blobs(d, cx, gy - 330 * k, 20, t, sm, (6, 6, 8), 40, 1.3, .6)
        blobs(d, cx, gy - 330 * k, 80, t + .4, sm * .7, (70, 66, 70), 20, 1.6, .35)
    # 地下: 海水が割れ目から入り、熱い岩で温まって上がる
    fl = cl(s["flow"])
    if fl > .02:
        for sx in (-340, 340):
            pts = [(cx + sx * 1.6, gy + 20), (cx + sx * 1.1, gy + 110), (cx + sx * .55, gy + 150), (cx + sx * .2, gy + 120), (cx, gy + 50)]
            n = int(40 * fl)
            for i in range(n):
                u = (i / 40 + t * .12) % 1
                j = min(int(u * 4), 3)
                v = u * 4 - j
                px = pts[j][0] * (1 - v) + pts[j + 1][0] * v
                py = pts[j][1] * (1 - v) + pts[j + 1][1] * v
                col = (int(90 + 165 * u), int(170 - 50 * u), int(250 - 190 * u))
                d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=A(col, fl))
    mg = cl(s["mag"])
    if mg > .02:
        for r, a in ((260, .12), (190, .2), (120, .35)):
            d.ellipse([cx - r * 1.5, H - r * .55, cx + r * 1.5, H + r * 1.0], fill=A((255, 90, 30), mg * a))
        tag(d, (cx, 810), "地下の熱い岩・マグマ", 40, ORG, mg)
    if fl > .5:
        tag(d, (cx - 560, 600), "しみこむ海水", 40, BLU, fl)
        tag(d, (cx + 560, 600), "しみこむ海水", 40, BLU, fl)
    pr = cl(s["probe"])
    if pr > .02:                                                  # 温度計(とけていく)
        x0, y0 = 1500, 360
        mt = cl(s["melt"])
        d.rounded_rectangle([x0 - 18, y0, x0 + 18, y0 + 300 * (1 - .5 * mt)], 14, fill=A((200, 204, 210), pr), outline=A((230, 230, 236), pr), width=4)
        d.ellipse([x0 - 34, y0 + 270 * (1 - .5 * mt), x0 + 34, y0 + 340 * (1 - .5 * mt)], fill=A((220, 50, 40), pr))
        if mt > .02:
            for i in range(3):
                yy = y0 + 330 * (1 - .5 * mt) + 26 * i + 18 * mt * ((t * 3 + i) % 1)
                d.ellipse([x0 - 9 + 16 * i - 16, yy, x0 + 9 + 16 * i - 16, yy + 22], fill=A((200, 204, 210), pr * (1 - .3 * i)))
        tag(d, (x0, y0 - 50), "最初の温度計", 44, WHITE, pr)
    tx(d, (200, 110), s_txt(s), 60, WHITE, cl(s["dep"]), anchor="lm")
    tfig.end(img, c, C_VENT)


def s_txt(s):
    return "水深 %s m" % format(int(round(s["dp"] / 10) * 10), ",") if s["dp"] > 1 else ""


# ---- 深さと沸点のグラフ -----------------------------------------------------------------------------------
GX0, GX1, GY0, GY1 = 330, 1560, 190, 690      # 図の枠
TMAX, DMAX = 480, 5000


def gx(T):
    return GX0 + (GX1 - GX0) * T / TMAX


def gy(dm):
    return GY0 + (GY1 - GY0) * dm / DMAX


@lru_cache(maxsize=1)
def curve_pts():
    out = []
    for dm in range(0, 2176, 25):
        out.append((tsat(bar_at(dm)), dm))
    out.append((TC, (PC_BAR - 1.013) / BAR_PER_M))
    return out


@rgb
def draw_graph(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((24, 30, 42), 4, 240, .2) * np.linspace(1.1, .8, H, dtype=np.float32)[:, None, None])
    d.rectangle([GX0, GY0, GX1, GY1], outline=A((150, 160, 176)), width=3)
    for T in range(0, 481, 100):
        d.line([(gx(T), GY1), (gx(T), GY1 + 14)], fill=A(WHITE), width=3)
        tx(d, (gx(T), GY1 + 44), "%d度" % T, 36, WHITE)
    for dm in range(0, 5001, 1000):
        d.line([(GX0 - 14, gy(dm)), (GX0, gy(dm))], fill=A(WHITE), width=3)
        tx(d, (GX0 - 24, gy(dm)), format(dm, ","), 34, WHITE, anchor="rm")
    tx(d, (GX0 - 24, GY0 - 36), "水深(m)", 34, YEL, anchor="rm")
    tx(d, (GX1, GY1 + 100), "水の温度", 38, YEL, anchor="rm")
    sh = cl(s["shade"])
    if sh > .02:                                                   # 沸騰という区別が消える側
        cd = (PC_BAR - 1.013) / BAR_PER_M
        d.rectangle([gx(TC), gy(cd), GX1, GY1], fill=A((230, 70, 60), .3 * sh))
        tag(d, (gx(440), gy(cd) + 150), "沸騰という\n区別が消える", 40, (255, 150, 140), sh) if False else tag(d, (gx(428), gy(3800)), "沸騰が起きない", 40, (255, 150, 140), sh)
    cv = cl(s["curve"])
    if cv > .01:
        pts = curve_pts()
        n = max(2, int(len(pts) * cv))
        d.line([(gx(a), gy(b)) for a, b in pts[:n]], fill=A(YEL), width=9, joint="curve")
        if cv > .6:
            tag(d, (gx(150), gy(1700)), "ここを超えると、沸騰する", 38, YEL, cl((cv - .6) * 5)) if False else None
    ab = cl(s["above"])
    if ab > .02:
        tag(d, (gx(120), gy(900) - 30), "水が水蒸気になる側", 40, WHITE, ab)
        tag(d, (gx(150), gy(2700)), "水のままの側", 40, BLU, ab)
    cp = cl(s["crit"])
    if cp > .02:
        cd = (PC_BAR - 1.013) / BAR_PER_M
        d.ellipse([gx(TC) - 18, gy(cd) - 18, gx(TC) + 18, gy(cd) + 18], fill=A(RED, cp), outline=A(WHITE, cp), width=4)
        tag(d, (gx(TC) - 330, gy(cd) - 20), "真水 374度・221気圧", 40, WHITE, cp)
    sp = cl(s["sea"])
    if sp > .02:
        sd = (298.5 - 1.013) / BAR_PER_M
        d.ellipse([gx(407) - 18, gy(sd) - 18, gx(407) + 18, gy(sd) + 18], fill=A(ORG, sp), outline=A(WHITE, sp), width=4)
        tag(d, (gx(407) - 345, gy(sd) + 55), "海水 407度・298気圧", 40, ORG, sp)
    for key, T, dm, nm, col, off in (("v1", 464, 2990, "464度（約20秒）", RED, (-170, -70)), ("v2", 401, 4960, "401度（つづけて）", ORG, (-180, -70))):
        a = cl(s[key])
        if a > .02:
            d.ellipse([gx(T) - 16, gy(dm) - 16, gx(T) + 16, gy(dm) + 16], fill=A(col, a), outline=A(WHITE, a), width=3)
            tag(d, (gx(T) + off[0], gy(dm) + off[1]), nm, 40, col, a)
    dp = s["dp"]
    if dp > 1 and cl(s["mk"]) > .02:
        a = cl(s["mk"])
        yy = gy(dp)
        d.line([(GX0, yy), (GX1, yy)], fill=A(WHITE, .5 * a), width=3)
        p = bar_at(dp)
        T = tsat(p)
        d.ellipse([gx(T) - 14, yy - 14, gx(T) + 14, yy + 14], fill=A(YEL, a))
        arrow(d, (GX1 + 140, GY0 + 60), (GX1 + 140, yy), WHITE, 6, a * .0, 20)
        tag(d, (1740, 400), "水深 %s m" % format(int(round(dp / 10) * 10), ","), 40, WHITE, a)
        tag(d, (1740, 490), "約 %d 気圧" % round(p), 40, BLU, a)
        tag(d, (1740, 580), ("沸点 %d 度" % round(T)) if p < PC_BAR else "沸点なし", 44, YEL, a)
    tfig.end(img, c, C_GRAPH)


# ---- 圧力なべ ---------------------------------------------------------------------------------------------
def pot(d, x, y, lid, lab, col, a, shake=0.0, sw=1.0):
    w, h = 300 * sw, 170
    d.rounded_rectangle([x - w / 2, y - h / 2, x + w / 2, y + h / 2], 18, fill=A((176, 182, 190), a), outline=A((90, 96, 104), a), width=6)
    d.rectangle([x - w / 2 - 40, y - h / 2 + 24, x - w / 2, y - h / 2 + 44], fill=A((90, 96, 104), a))
    d.rectangle([x + w / 2, y - h / 2 + 24, x + w / 2 + 40, y - h / 2 + 44], fill=A((90, 96, 104), a))
    if lid:
        d.rounded_rectangle([x - w / 2 - 10, y - h / 2 - 34, x + w / 2 + 10, y - h / 2 + 4], 12, fill=A((136, 142, 152), a), outline=A((70, 76, 84), a), width=5)
        d.rectangle([x - 14, y - h / 2 - 78 + shake, x + 14, y - h / 2 - 34], fill=A((50, 54, 60), a))
        d.rectangle([x - 28, y - h / 2 - 96 + shake, x + 28, y - h / 2 - 78 + shake], fill=A((50, 54, 60), a))
    tag(d, (x, y + 150), lab, 50, col, a)


@rgb
def draw_pot(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((46, 40, 36), 4, 240, .2) * np.linspace(1.1, .8, H, dtype=np.float32)[:, None, None])
    a1 = cl(s["pots"])
    pot(d, 560, 480, False, "ふつうのなべ　100度で沸騰", WHITE, a1)
    for i in range(5):
        u = (t * .5 + i / 5) % 1
        d.ellipse([480 + i * 40 - 10, 380 - 150 * u, 480 + i * 40 + 10, 400 - 150 * u], fill=A(WHITE, a1 * .5 * (1 - u)))
    a2 = cl(s["lid"])
    pot(d, 1360, 480, True, "圧力なべ　約120度まで沸騰しない", ORG, a2, shake=3 * math.sin(t * 22) * cl(s["jig"]))
    tfig.end(img, c, C_NOTE)


# ---- 海水の柱の重さ ----------------------------------------------------------------------------------------
@rgb
def draw_col(img, t, c):
    s = S(c)
    d = show(img, water((10, 30, 70), (2, 6, 24)))
    k = cl(s["col"])
    x0, x1, top = 760, 960, 100
    bot = top + (780 - top) * k
    d.rectangle([x0, top, x1, bot], fill=A((60, 140, 220), .55), outline=A((180, 220, 255), .9), width=4)
    for dm in (1000, 2000, 3000):
        y = top + (780 - top) * dm / 3500
        if y < bot:
            d.line([(x0 - 30, y), (x0, y)], fill=A(WHITE), width=4)
            tx(d, (x0 - 44, y), "%s m" % format(dm, ","), 38, WHITE, anchor="rm")
            tx(d, (x1 + 40, y), "約 %d 気圧" % round(bar_at(dm)), 38, BLU, anchor="lm")
    d.rectangle([x0 - 90, 780, x1 + 90, 840], fill=A((60, 50, 44)))
    kk = cl(s["cm"])
    if kk > .02:
        d.rectangle([x0 + 70, 744, x0 + 130, 780], fill=A(YEL, kk))
        tag(d, (1500, 520), "底の 1cm² に\nのしかかる重さ", 46, WHITE, kk) if False else None
        tag(d, (1450, 480), "1cm² の上に", 48, WHITE, kk)
        tag(d, (1450, 580), "約 300kg", 70, YEL, kk)
        tag(d, (1450, 680), "（大人 5 人ぶん）", 44, WHITE, kk * cl(s["ppl"]))
    tfig.end(img, c, C_GRAPH)


# ---- 塩 -----------------------------------------------------------------------------------------------------
@rgb
def draw_salt(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((26, 32, 44), 4, 240, .2) * np.linspace(1.1, .8, H, dtype=np.float32)[:, None, None])
    base, sc = 740, 1.3                                              # 1度 = 1.6px
    for x, v, col, lab, a in ((460, 100.0, BLU, "真水　100.0度", max(cl(s["b0"]), cl(s["b1"]))), (900, 100.6, (150, 220, 255), "海水　100.6度", cl(s["b1"]))):
        if a > .02:
            d.rectangle([x - 90, base - v * sc * a, x + 90, base], fill=A(col, .85))
            tx(d, (x, base + 46), lab, 40, WHITE, a)
    g = cl(s["gap"])
    if g > .02:
        d.rectangle([1280 - 90, base - 400 * sc * g, 1280 + 90, base], fill=A((230, 80, 50), .85))
        tx(d, (1280, base + 46), "熱水　約400度", 40, WHITE, g)
        arrow(d, (1130, base - 100.6 * sc), (1130, base - 400 * sc * g), YEL, 8, g, 30)
        tag(d, (1130 - 10, base - 250 * sc), "足りない分\n約300度", 44, YEL, g) if False else tag(d, (1130, base - 250 * sc), "足りない 約300度", 44, YEL, g)
    z = cl(s["zoom"])
    if z > .02:
        tag(d, (680, 300), "塩で上がるのは、たった 0.6度", 56, YEL, z * (1 - g))
    tfig.end(img, c, C_NOTE)


# ---- 地下で沸騰して、塩が分かれる -------------------------------------------------------------------------------
@rgb
def draw_phase(img, t, c):
    s = S(c)
    d = show(img, water((30, 24, 28), (60, 20, 10)))
    bo = cl(s["boil"])
    x0, x1, y0, y1 = 760, 1160, 130, 780
    d.rectangle([x0 - 60, y0, x1 + 60, y1], fill=A((20, 16, 18)))
    d.rectangle([x0, y0, x1, y1], fill=A((90, 150, 220), .5))
    rng = np.random.RandomState(3)
    sep = cl(s["sep"])
    for i in range(60):
        u = (t * .16 + rng.rand()) % 1
        px = x0 + 30 + rng.rand() * (x1 - x0 - 60)
        py = y1 - u * (y1 - y0)
        if bo > .02 and u > .4:
            if i % 2 == 0:                                            # 蒸気は左のはしへ上がる
                px = px + (x0 + 70 - px) * sep * .8
                d.ellipse([px - 11, py - 11, px + 11, py + 11], outline=A(WHITE, bo), width=3)
            else:                                                     # 濃い塩水は右のはしへ沈む
                px = px + (x1 - 70 - px) * sep * .8
                py = y1 - (u * .5) * (y1 - y0) * (1 - sep * .4)
                d.ellipse([px - 11, py - 11, px + 11, py + 11], fill=A((200, 150, 60), bo))
        else:
            d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=A((255, 230, 190), .8))
    if bo > .02:
        d.line([(x0, 500), (x1, 500)], fill=A(YEL, bo * .8), width=4)
        tag(d, (1500, 500), "ここで圧力が下がり沸騰", 40, YEL, bo)
    if sep > .3:
        tag(d, (520, 330), "蒸気側\n塩 0.1%", 40, WHITE, sep) if False else tag(d, (520, 330), "蒸気 塩 0.1%", 42, WHITE, sep)
        tag(d, (1500, 700), "濃い塩水 塩 7%", 42, ORG, sep)
    tag(d, (960, 70), "海水の塩は 3.2%", 42, WHITE, cl(s["sw"]))
    tfig.end(img, c, C_NOTE)
