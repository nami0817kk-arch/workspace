"""南極の上は近道なのに、旅客機はなぜ飛ばない？の絵。pole 南極点から見た地図と最短の道／flat 平らな地図の定規の線と最短の道／bars 近道の長さの比べ／rules 米国の規則の札／ring 空港からの届く範囲。
最短の道は球面上の大圏を自分で計算した。国の形は Natural Earth。"""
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




# ================= 南極の回 ==================================================================================
import json  # noqa: E402

from naze.config import CACHE  # noqa: E402

C_GC = "国の形：Natural Earth／最短の道：球面上の大圏を自分で計算"
C_RULE = "米国連邦規則 14 CFR Part 121 付録P（南緯60度より南の運航）をもとに作成"
ICE = (226, 236, 246)
CITY = {"パース": (-31.94, 115.97), "シドニー": (-33.95, 151.18), "メルボルン": (-37.67, 144.84), "オークランド": (-37.01, 174.79),
        "ブエノスアイレス": (-34.82, -58.54), "サンティアゴ": (-33.39, -70.79), "サンパウロ": (-23.43, -46.47), "リオ": (-22.81, -43.25),
        "ケープタウン": (-33.97, 18.60), "ヨハネスブルグ": (-26.14, 28.25), "ダーバン": (-29.97, 30.95), "リマ": (-12.02, -77.11),
        "ウシュアイア": (-54.84, -68.31)}
AIRP = {"ウシュアイア": (-54.84, -68.31), "ホバート": (-42.84, 147.51), "クライストチャーチ": (-43.49, 172.53), "パース": (-31.94, 115.97),
        "ケープタウン": (-33.97, 18.60), "フォークランド": (-51.82, -58.45), "オークランド": (-37.01, 174.79), "ブエノスアイレス": (-34.82, -58.54),
        "サンティアゴ": (-33.39, -70.79), "メルボルン": (-37.67, 144.84), "シドニー": (-33.95, 151.18), "ヨハネスブルグ": (-26.14, 28.25)}


def _xyz(la, lo):
    la, lo = np.radians(la), np.radians(lo)
    return np.stack([np.cos(la) * np.cos(lo), np.cos(la) * np.sin(lo), np.sin(la)], -1)


def gcpts(a, b, n=300):
    """a から b への最短の道(大圏)の (緯度の列, 経度の列)。"""
    A_, B_ = _xyz(*a), _xyz(*b)
    w = math.acos(float(np.clip(A_ @ B_, -1, 1)))
    t = np.linspace(0, 1, n)[:, None]
    p = (np.sin((1 - t) * w) * A_ + np.sin(t * w) * B_) / math.sin(w)
    return np.degrees(np.arcsin(p[:, 2])), np.degrees(np.arctan2(p[:, 1], p[:, 0]))


def dest(la, lo, brg, dkm):
    d = dkm / 6371.0
    la1, lo1, b = math.radians(la), math.radians(lo), math.radians(brg)
    la2 = math.asin(math.sin(la1) * math.cos(d) + math.cos(la1) * math.sin(d) * math.cos(b))
    lo2 = lo1 + math.atan2(math.sin(b) * math.sin(d) * math.cos(la1), math.cos(d) - math.sin(la1) * math.sin(la2))
    return math.degrees(la2), math.degrees(lo2)


def dkm(p, q):
    return math.degrees(math.acos(float(np.clip(_xyz(*p) @ _xyz(*q), -1, 1)))) * 111.195


def plen(la, lo):
    p = _xyz(la, lo)
    return float(np.arccos(np.clip((p[1:] * p[:-1]).sum(1), -1, 1)).sum() * 6371.0)


def bar_rows():
    """近道の長さの比べ。最短の道と、南緯60度より北だけを通る道(最短の道の緯度を -60 で切る)。km。"""
    out = []
    for a, b in (("パース", "ブエノスアイレス"), ("メルボルン", "サンパウロ"), ("シドニー", "リオ"), ("オークランド", "ケープタウン"),
                 ("シドニー", "ブエノスアイレス"), ("メルボルン", "サンティアゴ")):
        la, lo = gcpts(CITY[a], CITY[b], 2000)
        out.append((a, b, plen(la, lo), plen(np.maximum(la, -60), lo)))
    return out


@lru_cache(maxsize=1)
def _land():
    gj = json.loads((CACHE / "geo" / "ne_50m_land.geojson").read_text(encoding="utf-8"))
    land, ant = [], None
    for f in gj["features"]:
        g = f["geometry"]
        for p in (g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]):
            q = np.array(p[0], np.float64)
            if q[:, 1].max() < -60 and len(q) > 1000:
                ant = q
            elif q[:, 1].min() < 5 and len(q) > 12:
                land.append(q)
    return land, ant


def _polar(la, lo, cx, cy, k):
    r = (np.asarray(la, float) + 90) * k
    th = np.radians(lo)
    return cx + r * np.sin(th), cy - r * np.cos(th)


def _polar_base(img, s, cx, cy, k):
    d = show(img, tfig.tex((12, 36, 66), 4, 260, .16))
    land, ant = _land()
    for q in land:
        x, y = _polar(np.minimum(q[:, 1], 5), q[:, 0], cx, cy, k)
        if x.max() < -50 or x.min() > W + 50 or y.max() < -50 or y.min() > H + 50:
            continue
        d.polygon(list(zip(x, y)), fill=A((104, 124, 92)), outline=A((60, 70, 56)))
    x, y = _polar(ant[:, 1], ant[:, 0], cx, cy, k)
    d.polygon(list(zip(x, y)), fill=A(ICE), outline=A((150, 170, 190)))
    return d


def _line(d, la, lo, cx, cy, k, col, w, frac=1.0, a=1.0):
    n = max(2, int(len(la) * cl(frac)))
    x, y = _polar(la[:n], lo[:n], cx, cy, k)
    pts = list(zip(x, y))
    d.line(pts, fill=A(col, a * .28), width=w + 10, joint="curve")
    d.line(pts, fill=A(col, a), width=w, joint="curve")
    return pts[-1]


def _dot(d, p, col=YEL, r=11, a=1.0):
    d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=A(col, a), outline=A(WHITE, a), width=3)


# ---- 南極点から見た地図と最短の道 ------------------------------------------------------------------------------
@rgb
def draw_pole(img, t, c):
    s = S(c, k=4.6, cx=960., cy=450.)
    cx, cy, k = s["cx"], s["cy"], s["k"]
    d = _polar_base(img, s, cx, cy, k)
    zn = cl(s["zone"])
    if zn > .02:
        r = 30 * k
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=A((230, 70, 50), .16 * zn), outline=A((255, 120, 90), zn), width=5)
        tag(d, (cx + r * .72 + 150, cy - r * .72 - 20), "南緯60度より南", 44, (255, 150, 120), zn)
    rows = (("pb", "パース", "ブエノスアイレス", YEL), ("sb", "シドニー", "ブエノスアイレス", (120, 230, 190)))
    for key, a, b, col in rows:
        f = cl(s[key])
        if f > .01:
            la, lo = gcpts(CITY[a], CITY[b])
            p = _line(d, la, lo, cx, cy, k, col, 8, f)
            if f < .99:
                _dot(d, p, col, 12)
    al = cl(s["all"])
    if al > .02:
        for a, b in (("パース", "ブエノスアイレス"), ("パース", "サンティアゴ"), ("メルボルン", "リオ"), ("メルボルン", "サンパウロ"),
                     ("シドニー", "リオ"), ("パース", "リマ"), ("メルボルン", "ブエノスアイレス"), ("シドニー", "サンパウロ"),
                     ("オークランド", "ケープタウン"), ("パース", "サンパウロ"), ("シドニー", "ウシュアイア"), ("メルボルン", "ウシュアイア"),
                     ("パース", "リオ"), ("パース", "ウシュアイア"), ("オークランド", "ヨハネスブルグ")):
            la, lo = gcpts(CITY[a], CITY[b])
            _line(d, la, lo, cx, cy, k, (255, 200, 80), 4, al, .8)
    dt = cl(s["detour"])
    if dt > .02:
        la, lo = gcpts(CITY["パース"], CITY["ブエノスアイレス"], 600)
        _line(d, np.maximum(la, -60), lo, cx, cy, k, (255, 130, 70), 8, dt)
    for nm, (la, lo) in CITY.items():
        show_n = nm in ("パース", "ブエノスアイレス") or (nm == "シドニー" and cl(s["sb"]) > .01)
        if show_n or s["dots"] > .5:
            x, y = _polar(la, lo, cx, cy, k)
            _dot(d, (float(x), float(y)), WHITE, 7 if not show_n else 11)
            if show_n:
                tag(d, (float(x), float(y) + (-46 if nm != "パース" else 46)), nm, 40, WHITE)
    x, y = _polar(-90, 0, cx, cy, k)
    if s["pole"] > .02:
        _dot(d, (float(x), float(y)), RED, 9, cl(s["pole"]))
        tag(d, (float(x) - 120, float(y) + 120), "南極点", 40, WHITE, cl(s["pole"]))
    tag(d, (cx, 70), "南極点の真上から見た地図", 42, WHITE, cl(s["ttl"]))
    tfig.end(img, c, C_GC)


# ---- 平らな地図 -----------------------------------------------------------------------------------------------
LON0, LON1 = -100.0, 130.0


def _flat(lo, la):
    return 110 + (np.asarray(lo, float) - LON0) / (LON1 - LON0) * 1700, 150 + (-np.asarray(la, float)) * 7.45


@rgb
def draw_flat(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((12, 36, 66), 4, 260, .16))
    land, ant = _land()
    for q in land:
        if q[:, 0].max() < LON0 or q[:, 0].min() > LON1 or q[:, 1].min() > 6:
            continue
        x, y = _flat(q[:, 0], np.minimum(q[:, 1], 6))
        d.polygon(list(zip(x, y)), fill=A((104, 124, 92)), outline=A((60, 70, 56)))
    x, y = _flat(ant[:, 0], ant[:, 1])
    d.polygon(list(zip(x, y)), fill=A(ICE), outline=A((150, 170, 190)))
    for la in (-30, -60):
        x0, y0 = _flat(LON0, la)
        x1, _ = _flat(LON1, la)
        d.line([(x0, y0), (x1, y0)], fill=A((255, 255, 255), .25), width=2)
        tx(d, (x0 + 60, y0 - 22), f"南緯{-la}度", 30, WHITE, .7)
    pa, bu = CITY["パース"], CITY["ブエノスアイレス"]
    sl = cl(s["line"])
    if sl > .01:
        n = max(2, int(2 * sl) + 2)
        lo = np.linspace(pa[1], bu[1], 300)[: int(300 * sl)]
        la = np.linspace(pa[0], bu[0], 300)[: int(300 * sl)]
        x, y = _flat(lo, la)
        pts = list(zip(x, y))
        d.line(pts, fill=A((255, 130, 70), .3), width=18)
        d.line(pts, fill=A((255, 130, 70)), width=8)
    ar = cl(s["arc"])
    if ar > .01:
        la, lo = gcpts(pa, bu, 400)
        m_ = int(400 * ar)
        x, y = _flat(lo[:m_], la[:m_])
        pts = list(zip(x, y))
        d.line(pts, fill=A(YEL, .3), width=18)
        d.line(pts, fill=A(YEL), width=8)
    for nm in ("パース", "ブエノスアイレス"):
        x, y = _flat(CITY[nm][1], CITY[nm][0])
        _dot(d, (float(x), float(y)), WHITE, 11)
        tag(d, (float(x), float(y) - 50), nm, 40, WHITE)
    if sl > .5:
        tag(d, (960, 270), "定規の線　約16,200km", 52, (255, 150, 100), cl(s["line"]) * (1 - .0 * ar))
    if ar > .6:
        tag(d, (1100, 770), "いちばん短い道　約12,600km", 52, YEL, ar)
    tfig.end(img, c, C_GC + "（平らな地図は正距円筒図法）")


# ---- 近道の長さの比べ -----------------------------------------------------------------------------------------
@rgb
def draw_bars(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((24, 30, 42), 4, 240, .16))
    rows = bar_rows()
    x0, sc = 560, 800 / 16500.0
    n = s["n"]
    for i, (a, b, g, cl_) in enumerate(rows):
        u = cl(n - i)
        if u < .02:
            continue
        y = 130 + i * 112
        tx(d, (x0 - 30, y + 28), f"{a}―{b}", 34, WHITE, u, anchor="rm")
        d.rectangle([x0, y, x0 + g * sc * u, y + 40], fill=A((110, 190, 250), .95))
        tx(d, (x0 + g * sc * u + 14, y + 20), f"{round(g, -1):,.0f}km", 34, (170, 215, 255), u, anchor="lm")
        dt = cl(s["det"])
        if dt > .02:
            d.rectangle([x0, y + 46, x0 + cl_ * sc * dt * u, y + 86], fill=A((255, 140, 70), .95))
            tx(d, (x0 + cl_ * sc * dt * u + 14, y + 66), f"{round(cl_, -1):,.0f}km（+{round(cl_ - g, -1):,.0f}）", 34, (255, 190, 150), dt * u, anchor="lm")
    if s["leg"] > .02:
        d.rectangle([560, 800, 590, 830], fill=A((110, 190, 250), cl(s["leg"])))
        tx(d, (604, 815), "いちばん短い道", 32, WHITE, cl(s["leg"]), anchor="lm")
        d.rectangle([960, 800, 990, 830], fill=A((255, 140, 70), cl(s["leg"])))
        tx(d, (1004, 815), "南緯60度より北を回る道（＋は遠回り）", 32, WHITE, cl(s["leg"]), anchor="lm")
    tfig.end(img, c, "計算：球面上の大圏の長さ。「南緯60度より北を回る道」は最短の道の緯度を南緯60度で切った見積もり")


# ---- 米国の規則の札 -------------------------------------------------------------------------------------------
RULES = ["連邦航空局の許可", "降りる空港を決める", "降りた客を迎える計画", "燃料が凍らない作戦", "通信を切らさない計画", "防寒の服を2着以上"]


@rgb
def draw_rules(img, t, c):
    s = S(c)
    d = show(img, tfig.tex((24, 30, 42), 4, 240, .16))
    tx(d, (960, 100), "南緯60度より南を飛ぶ会社が、先に出すもの", 50, WHITE, cl(s["hd"]))
    ok = cl(s["ok"])
    for i, r in enumerate(RULES):
        u = cl(s["r"] - i)
        if u < .02:
            continue
        col, row = i % 2, i // 2
        x, y = 140 + col * 840, 190 + row * 190
        d.rounded_rectangle([x, y, x + 790, y + 150], 18, fill=A((18, 24, 34), .9 * u), outline=A((120, 190, 255), u), width=4)
        tx(d, (x + 50, y + 75), f"{i + 1}", 70, YEL, u, anchor="lm")
        tx(d, (x + 130, y + 75), r, 52, WHITE, u, anchor="lm")
    if ok > .02:
        tag(d, (960, 780), "禁止ではなく、許可と準備の決まり", 56, (150, 240, 190), ok)
    tfig.end(img, c, C_RULE)


# ---- 空港から届く範囲 -----------------------------------------------------------------------------------------
FAR = (-81.47, 89.61)       # パース―ブエノスアイレスの最短の道で、空港からいちばん遠い点(自分で計算)


@rgb
def draw_ring(img, t, c):
    s = S(c, k=7.0, cx=960., cy=470., rk=0.)
    cx, cy, k = s["cx"], s["cy"], s["k"]
    d = _polar_base(img, s, cx, cy, k)
    rk = s["rk"]
    names = {"ウシュアイア", "ホバート", "クライストチャーチ", "パース", "ケープタウン", "フォークランド"}
    if rk > 30:
        for nm in names:
            la, lo = AIRP[nm]
            pts = []
            for b in range(0, 361, 6):
                a_, o_ = dest(la, lo, b, rk)
                x, y = _polar(a_, o_, cx, cy, k)
                pts.append((float(x), float(y)))
            d.polygon(pts, fill=A((90, 200, 255), .13))
            d.line(pts, fill=A((130, 215, 255), .85), width=3)
    for nm in names:
        x, y = _polar(*AIRP[nm], cx, cy, k)
        _dot(d, (float(x), float(y)), WHITE, 9)
        if rk < 30 or nm in ("ウシュアイア", "ホバート", "パース", "ケープタウン"):
            tag(d, (float(x), float(y) + 40), nm, 30, WHITE, a=.9)
    pr = cl(s["rt"])
    if pr > .01:
        la, lo = gcpts(CITY["パース"], CITY["ブエノスアイレス"])
        _line(d, la, lo, cx, cy, k, YEL, 7, pr)
    fr = cl(s["far"])
    if fr > .02:
        x, y = _polar(*FAR, cx, cy, k)
        _dot(d, (float(x), float(y)), RED, 14, fr)
        tag(d, (float(x) + 330, float(y) - 70), "空港から約4,800km", 44, (255, 150, 120), fr)
    ig = cl(s["ice"])
    if ig > .02:
        x, y = _polar(-79.77, -83.32, cx, cy, k)
        _dot(d, (float(x), float(y)), (120, 230, 255), 12, ig)
        tag(d, (float(x) - 120, float(y) + 70), "氷の滑走路（夏だけ）", 36, (160, 235, 255), ig)
    if rk > 30:
        tag(d, (cx + 560, 130), f"空港から {round(rk, -1):,.0f}km", 48, (150, 220, 255), cl(rk / 400))
    tfig.end(img, c, C_GC + "／氷の滑走路の位置はユニオン氷河")
