"""勢力図（figure の type: territory。12-15）：暗い海＋灰色の立体の地形に、勢力ごとの色で国（令制国・年ごとの国境）を塗る。

画面いっぱいに描く（紙の板は使わない）。台本では、1つの図に場面（steps）を並べ、行ごとに upto で何番目の場面かを書く。
前の行の場面から、範囲（view）の寄り・引き、塗りの移り、矢印ののび、斜線、地名の札が t=0→1 で動く（figures の upto と同じ仕組み）。

    figure: {type: territory, regions: kuni, powers: {毛利: red, 大内: blue, 尼子: ochre},
             steps: [{year: "1555", view: [131.2, 133.6, 33.7, 35.3], own: {毛利: [安芸], 大内: [周防, 長門], 尼子: [出雲, 石見]},
                      labels: [[厳島, 132.32, 34.28]], people: [{name: 毛利元就, image: paintings/motonari_portrait_full.jpg, at: [132.95, 34.72], face: [0.5, 0.485, 0.32]}]},
                     {year: "1557", own: {毛利: [周防, 長門]}, took: [周防, 長門], arrows: [[安芸, 周防], [周防, 長門]], say: 大内},
                     {year: "1566", view: [130.8, 134.6, 33.6, 36.0], own: {毛利: [出雲]}, took: [出雲], arrows: [[石見, 出雲]], labels: [[月山富田城, 133.21, 35.35]]}],
             upto: 1}

- regions：境のデータ（assets/maps/regions/<名前>.geojson。各ポリゴンの properties の name か NAME が国の名前）。
  今は kuni（令制国。tools/kuni_regions.py で作る。北海道・沖縄を除く全国。陸奥・出羽は1つの国）だけ。
  国の一部も塗れる（尾張上四郡・尾張下四郡・北伊勢・南伊勢・北近江・南近江・南加賀・北信濃。いつも国の上に重ねて塗る。国をまるごと別の勢力に替えるときは、塗ってある一部も書き替える。足すなら kuni.yaml の「一部」）。
  世界の年ごとの国境は、条件の確かめが済んだデータが入ってから
- powers：勢力の名前→色（red・blue・ochre・green・purple・orange・teal・brown・gray か [R, G, B]）。書いた順に勢力の名前を地図に出す
- steps の1つ（場面）：
  - year：下の真ん中の年号の札（"1613"・"1891 – 1916"）。省くと前の場面のまま
  - view：見せる範囲 [西, 東, 南, 北]（経度・緯度）。省くと前の場面のまま。前と違えば滑らかに寄る・引く
  - own：{勢力: [国, …]}。前の場面に積み重ねる（書いた国だけ持ち主が替わる）。持ち主を外すのは {"": [国]}
  - took：この場面で取った国（斜線）。arrows：[[から, へ], …]（白い矢印。国の名前・地名・[経度, 緯度]）
  - labels：地名の白い札（places.yaml の地名か [名前, 経度, 緯度]）。この場面だけ
  - people：地図の上の丸い肖像 [{name, image, at, face: [中心x, 中心y, 幅]（絵の中の割合、省くと上寄りの正方形）}]。
    省くと前の場面のまま（[] で消す）
  - say：語りがこの語を言った時に次の場面へ動く（物語型の本編 storymain。省くと year）
- 下地の陰影は assets/maps/relief/<名前>.png（灰色）と同じ名前の .json（{"bounds": [西, 東, 南, 北]}）。
  view を含むものの中で一番細かいものを使う。陸の形は assets/maps/land_10m.geojson（無ければ land_50m）。
- 字幕（物語型の本編は下から 20% の所まで）に重ならないよう、年号の札は字幕の上に置く。
"""
from __future__ import annotations

import json
import math
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SEA = (28, 38, 52)
COLORS = {"red": (196, 44, 44), "blue": (52, 98, 186), "ochre": (198, 152, 58), "green": (70, 140, 76),
          "purple": (128, 74, 150), "orange": (220, 118, 40), "teal": (40, 140, 140), "brown": (140, 92, 56),
          "gray": (130, 130, 130)}
ORDER = ("red", "blue", "ochre", "green", "purple", "orange", "teal", "brown")
YEAR_BOTTOM = 0.79          # 年号の札の下の端（画面の高さの割合）。物語型の本編の字幕（中心 0.865・2行）の上に置く
MOVE_SECONDS = 2.0          # 物語型の本編で、場面から場面へ動く長さ（storymain が使う）


# 境のデータの出典（概要欄に自動で出す。CC BY 4.0 は出典と加工した旨が要る）
REGION_CREDITS = {
    "kuni": "「国土数値情報（行政区域データ 1920年）」（国土交通省）https://nlftp.mlit.go.jp/ksj/gml/datalist/KsjTmplt-N03-2024.html "
            "をもとに、市町村を令制国に束ねて作成（CC BY 4.0）",
}
RELIEF_CREDIT = "地形：NOAA ETOPO 2022（doi:10.25921/fd45-gt74）・Natural Earth"


def credit_lines(specs) -> list[str]:
    """図の並びのうち勢力図が使う地図データの出典（概要欄の「■ 地図」）。勢力図が無ければ空。"""
    regs = [s.get("regions", "kuni") for s in specs if s and s.get("type") == "territory"]
    if not regs:
        return []
    return [REGION_CREDITS[r] for r in dict.fromkeys(regs) if r in REGION_CREDITS] + [RELIEF_CREDIT]


def _ease(t: float) -> float:
    return 0.5 - 0.5 * math.cos(math.pi * max(0.0, min(1.0, t)))


# --- 台本の場面を1つずつの状態に ---------------------------------------------------------
def validate(spec: dict) -> None:
    """台本を読むときの形の点検（国の名前はデータが要るので描くときに見る）。"""
    steps = spec.get("steps")
    if not isinstance(steps, list) or not steps or not all(isinstance(s, dict) for s in steps):
        raise ValueError("territory の steps は場面（辞書）の並びです")
    if not steps[0].get("view"):
        raise ValueError("territory の最初の場面には view（[西, 東, 南, 北]）が要ります")
    for i, s in enumerate(steps, 1):
        if "view" in s and (not isinstance(s["view"], list) or len(s["view"]) != 4):
            raise ValueError(f"territory の {i} 番目の view は [西, 東, 南, 北] です: {s['view']!r}")
        own = s.get("own", {})
        if not isinstance(own, dict) or not all(isinstance(v, list) for v in own.values()):
            raise ValueError(f"territory の {i} 番目の own は {{勢力: [国, …]}} です: {own!r}")
        for a in s.get("arrows", []):
            if not isinstance(a, list) or len(a) != 2:
                raise ValueError(f"territory の {i} 番目の arrows は [[から, へ], …] です: {a!r}")
    if "upto" in spec and int(spec["upto"]) > len(steps):
        raise ValueError(f"territory の upto（{spec['upto']}）が場面の数（{len(steps)}）より大きい")


def states(spec: dict) -> list[dict]:
    """場面ごとの状態（年・範囲・国の持ち主・肖像は前から受け継ぐ。取った国・矢印・地名はその場面だけ）。"""
    out, owner, year, view, people = [], {}, "", None, []
    for s in spec["steps"]:
        before, owner = owner, dict(owner)
        for power, kuni in (s.get("own") or {}).items():
            for k in kuni:
                if power:
                    owner[k] = power
                else:
                    owner.pop(k, None)
        year = str(s.get("year", year))
        view = list(s.get("view") or view)
        people = s.get("people", people)
        out.append({"owner": owner, "before": before, "year": year, "view": view, "people": people, "took": list(s.get("took", [])),
                    "arrows": list(s.get("arrows", [])), "labels": list(s.get("labels", []))})
    return out


def colors(spec: dict) -> dict[str, tuple]:
    out = {}
    for i, (name, c) in enumerate((spec.get("powers") or {}).items()):
        c = c or ORDER[i % len(ORDER)]
        out[name] = tuple(c) if isinstance(c, list) else COLORS[c]
    return out


def view_between(a: list, b: list, e: float) -> list:
    """範囲の移り：真ん中はまっすぐ、広さは倍率で（寄る・引くが一定の速さに見える）。"""
    if a == b or e >= 1:
        return list(b)
    if e <= 0:
        return list(a)
    ca = ((a[0] + a[1]) / 2, (a[2] + a[3]) / 2)
    cb = ((b[0] + b[1]) / 2, (b[2] + b[3]) / 2)
    cx, cy = ca[0] + (cb[0] - ca[0]) * e, ca[1] + (cb[1] - ca[1]) * e
    w = (a[1] - a[0]) * ((b[1] - b[0]) / (a[1] - a[0])) ** e
    h = (a[3] - a[2]) * ((b[3] - b[2]) / (a[3] - a[2])) ** e
    return [cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 2]


class Camera:
    """経度・緯度→画面。範囲がまるごと入るように置き、はみ出す側は広く見せる（画面に余白を作らない）。"""

    def __init__(self, view: list, size: tuple[int, int]):
        W, H = size
        w0, e0, s0, n0 = view
        self.kx = math.cos(math.radians((s0 + n0) / 2))
        self.s = min(W / ((e0 - w0) * self.kx), H / (n0 - s0))
        self.cx, self.cy = (w0 + e0) / 2, (s0 + n0) / 2
        self.W, self.H = W, H

    def __call__(self, lon: float, lat: float) -> tuple[float, float]:
        return (self.W / 2 + (lon - self.cx) * self.kx * self.s, self.H / 2 - (lat - self.cy) * self.s)

    def bounds(self) -> tuple[float, float, float, float]:
        """画面いっぱいに映る範囲 (西, 東, 南, 北)。"""
        hw, hh = self.W / 2 / (self.kx * self.s), self.H / 2 / self.s
        return self.cx - hw, self.cx + hw, self.cy - hh, self.cy + hh


# --- データ -----------------------------------------------------------------
@lru_cache(maxsize=4)
def regions(path: str) -> dict[str, list]:
    """国の名前 → ポリゴンの並び（1つのポリゴンは [外周, 穴, …]、輪は [[経度, 緯度], …]）。"""
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    out: dict[str, list] = {}
    for f in data["features"]:
        g, p = f.get("geometry"), f.get("properties") or {}
        name = p.get("name") or p.get("NAME")
        if not g or not name:
            continue
        parts = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        out.setdefault(str(name), []).extend(parts)
    return out


@lru_cache(maxsize=4)
def part_names(path: str) -> frozenset:
    """国の一部（尾張上四郡 など。国に重ねて塗る形）の名前。"""
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    return frozenset(f["properties"]["name"] for f in data["features"] if (f.get("properties") or {}).get("part"))


def _area_center(rings: list) -> tuple[float, float]:
    """輪の並びの重心（一番大きい輪の重心。島の多い国でも本土の真ん中に来る）。"""
    best, best_a = None, -1.0
    for ring in rings:
        a = cx = cy = 0.0
        for (x0, y0), (x1, y1) in zip(ring, ring[1:] + ring[:1]):
            c = x0 * y1 - x1 * y0
            a += c
            cx += (x0 + x1) * c
            cy += (y0 + y1) * c
        if abs(a) > best_a and a:
            best, best_a = (cx / (3 * a), cy / (3 * a)), abs(a)
    return best or tuple(rings[0][0])


def _union_center(rings: list) -> tuple[float, float]:
    """いくつもの国の真ん中（大きい輪ほど重く）。"""
    cs = [(_area_center([r]), abs(_ring_area(r))) for r in rings]
    tot = sum(a for _, a in cs) or 1
    return sum(c[0] * a for c, a in cs) / tot, sum(c[1] * a for c, a in cs) / tot


def _power_center(polys: dict, owner: dict, power: str):
    rings = [poly[0] for k, p in owner.items() if p == power for poly in polys[k]]
    return _union_center(rings) if rings else None


def _ring_area(ring) -> float:
    return sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(ring, ring[1:] + ring[:1])) / 2


@lru_cache(maxsize=8)
def _relief_index(folder: str) -> list[tuple]:
    out = []
    for js in sorted(Path(folder).glob("*.json")):
        png = js.with_suffix(".png")
        if png.exists():
            b = json.loads(js.read_text(encoding="utf-8"))["bounds"]
            out.append((png.name, tuple(b)))
    return out


@lru_cache(maxsize=3)
def _relief_image(path: str) -> Image.Image:
    Image.MAX_IMAGE_PIXELS = None
    return Image.open(path).convert("L")


def relief(assets: Path, cam: Camera) -> Image.Image | None:
    """画面に映る範囲の陰影（L、画面の大きさ）。範囲をまるごと含む下地の中で一番細かいもの。無ければ None。"""
    folder = assets / "maps" / "relief"
    w, e, s, n = cam.bounds()
    best = None
    for name, b in _relief_index(str(folder)):
        if b[0] <= w and e <= b[1] and b[2] <= s and n <= b[3]:
            im = _relief_image(str(folder / name))
            deg = (b[1] - b[0]) / im.width                    # 1画素の度数（小さいほど細かい）
            if best is None or deg < best[0]:
                best = (deg, im, b)
    if best is None:
        return None
    _deg, im, b = best
    sx, sy = im.width / (b[1] - b[0]), im.height / (b[3] - b[2])
    box = ((w - b[0]) * sx, (b[3] - n) * sy, (e - b[0]) * sx, (b[3] - s) * sy)
    return im.transform((cam.W, cam.H), Image.EXTENT, box, Image.BICUBIC)


def _land_path(assets: Path) -> Path:
    p = assets / "maps" / "land_10m.geojson"
    return p if p.exists() else assets / "maps" / "land_50m.geojson"


def _near(ring, b, pad: float = 2.0) -> bool:
    xs = [p[0] for p in ring]
    ys = [p[1] for p in ring]
    return not (max(xs) < b[0] - pad or min(xs) > b[1] + pad or max(ys) < b[2] - pad or min(ys) > b[3] + pad)


# --- 描く -------------------------------------------------------------------
def _paint(draws: list, cam, parts: list, fills: list, b) -> None:
    """ポリゴンの並び（[外周, 穴, …]）を塗る。外周は fills の色、穴は 0 で抜く。"""
    for poly in parts:
        if not _near(poly[0], b, 0.5):
            continue
        for k, ring in enumerate(poly):
            pts = [cam(x, y) for x, y in ring]
            for d, f in zip(draws, fills):
                d.polygon(pts, fill=f if k == 0 else 0)


def _fill(size, cam, polys: dict, owner: dict, cols: dict) -> tuple[Image.Image, Image.Image]:
    """勢力の色（RGB）と、塗った所（L）。"""
    rgb = Image.new("RGB", size, (0, 0, 0))
    mask = Image.new("L", size, 0)
    dr, dm = ImageDraw.Draw(rgb), ImageDraw.Draw(mask)
    b = cam.bounds()
    for kuni, power in owner.items():
        if power in cols:
            _paint([dr, dm], cam, polys[kuni], [cols[power], 255], b)
    return rgb, mask


def _check_names(spec: dict, polys: dict, sts: list) -> None:
    names = {k for st in sts for k in list(st["owner"]) + st["took"]}
    missing = sorted(n for n in names if n not in polys)
    if missing:
        raise ValueError(f"境のデータ（{spec.get('regions', 'kuni')}）に無い国: {missing}")


def _point(at, polys: dict, gaz: dict):
    """国の名前（国の真ん中）・地名（places.yaml）・[経度, 緯度] → (経度, 緯度)。"""
    if isinstance(at, (list, tuple)):
        return float(at[-2]), float(at[-1])
    if at in polys:
        return _area_center([p[0] for p in polys[at]])
    if at in gaz:
        return gaz[at]
    raise ValueError(f"国の名前にも地名の辞書（places.yaml）にも無い所: {at}")


def _curve(a, b, k: float = 0.18, n: int = 48) -> list[tuple[float, float]]:
    """a→b の少しふくらんだ弧（進む向きの左へ）。"""
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    dx, dy = b[0] - a[0], b[1] - a[1]
    c = (mx + dy * k, my - dx * k)
    return [((1 - u) ** 2 * a[0] + 2 * (1 - u) * u * c[0] + u * u * b[0],
             (1 - u) ** 2 * a[1] + 2 * (1 - u) * u * c[1] + u * u * b[1]) for u in (i / n for i in range(n + 1))]


def _arrow(dr, pts: list, frac: float, scale: float) -> None:
    """白い太い矢印を全長の frac まで（先の三角は伸びている先に付ける）。"""
    if frac <= 0 or len(pts) < 2:
        return
    lens = [math.dist(p, q) for p, q in zip(pts, pts[1:])]
    head = 44 * scale
    total = sum(lens)
    left = max(0.0, total * frac - head * 0.6)       # 胴は三角の付け根まで
    body = [pts[0]]
    for (p, q), L in zip(zip(pts, pts[1:]), lens):
        if left <= 0:
            break
        k = min(1.0, left / L) if L else 1.0
        body.append((p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k))
        left -= L
    tip_len = total * frac
    acc, tip, ang = 0.0, pts[-1], 0.0
    for (p, q), L in zip(zip(pts, pts[1:]), lens):
        if acc + L >= tip_len:
            k = (tip_len - acc) / L if L else 0
            tip = (p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k)
            ang = math.atan2(q[1] - p[1], q[0] - p[0])
            break
        acc += L
    else:
        ang = math.atan2(pts[-1][1] - pts[-2][1], pts[-1][0] - pts[-2][0])
    if tip_len < head * 0.8:                           # 出始めは胴だけ（頭が先に浮かないように）
        if len(body) >= 2:
            dr.line(body, fill=(255, 255, 255, 240), width=max(6, int(16 * scale)), joint="curve")
        return
    tri = [tip, (tip[0] - head * math.cos(ang - 0.5), tip[1] - head * math.sin(ang - 0.5)),
           (tip[0] - head * math.cos(ang + 0.5), tip[1] - head * math.sin(ang + 0.5))]
    w = max(6, int(16 * scale))
    if len(body) >= 2:
        dr.line(body, fill=(20, 24, 30, 150), width=w + 8, joint="curve")
    dr.polygon([(x + 2, y + 3) for x, y in tri], fill=(20, 24, 30, 150))
    if len(body) >= 2:
        dr.line(body, fill=(255, 255, 255, 240), width=w, joint="curve")
    dr.polygon(tri, fill=(255, 255, 255, 245))


def _stripes(size, mask: Image.Image) -> Image.Image:
    """斜線（取った国）の形（L）。mask の所だけ。"""
    from PIL import ImageChops
    lay = Image.new("L", size, 0)
    d = ImageDraw.Draw(lay)
    W, H = size
    for x in range(-H, W, 40):                        # 線の幅は間の半分ほど（前の持ち主の色が地に見えるように）
        d.line([(x, H), (x + H, 0)], fill=255, width=10)
    return ImageChops.multiply(lay, mask)


def shown_owner(st: dict) -> dict:
    """塗りに使う持ち主：この場面で取った国は、まだ前の持ち主の色（その上に新しい色の斜線）。"""
    out = dict(st["owner"])
    for k in st["took"]:
        out[k] = st["before"].get(k)
    return out


def _tag(dr, f, text: str, x: float, y: float, taken: list, alpha: int = 255) -> None:
    """地名の白い札：点の上（重なれば下・右・左）。"""
    w, h = f.getlength(text) + 24, 44
    tries = [(x - w / 2, y - 16 - h), (x - w / 2, y + 16), (x + 16, y - h / 2), (x - 16 - w, y - h / 2)]
    hit = lambda bx: any(bx[0] < t[2] and t[0] < bx[2] and bx[1] < t[3] and t[1] < bx[3] for t in taken)
    bx, by = next(((px, py) for px, py in tries if not hit((px, py, px + w, py + h))), tries[0])
    taken.append((bx, by, bx + w, by + h))
    dr.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 255, 255, alpha), outline=(20, 24, 30, alpha), width=3)
    dr.rounded_rectangle([bx + 2, by + 3, bx + w + 2, by + h + 3], radius=6, fill=(0, 0, 0, alpha * 90 // 255))
    dr.rounded_rectangle([bx, by, bx + w, by + h], radius=6, fill=(255, 255, 255, alpha))
    dr.text((bx + w / 2, by + h / 2), text, font=f, fill=(24, 24, 28, alpha), anchor="mm")


def _portrait(painter, img, person: dict, x: float, y: float, taken: list, alpha: int = 255) -> None:
    """丸い肖像（白い縁）と名前の小札。"""
    d = 128
    src = painter.image(person["image"]).convert("RGB")
    fx, fy, fw = person.get("face") or (0.5, None, None)
    side = min(src.width, src.height) * (fw or 1.0)
    cy = fy * src.height if fy is not None else side / 2 + src.height * 0.04
    box = (fx * src.width - side / 2, cy - side / 2, fx * src.width + side / 2, cy + side / 2)
    face = src.transform((d, d), Image.EXTENT, box, Image.BICUBIC)
    m = Image.new("L", (d * 4, d * 4), 0)
    ImageDraw.Draw(m).ellipse([0, 0, d * 4 - 1, d * 4 - 1], fill=alpha)
    m = m.resize((d, d), Image.LANCZOS)
    x0, y0 = int(x - d / 2), int(y - d / 2)
    dr = ImageDraw.Draw(img, "RGBA")
    dr.ellipse([x0 - 4, y0 - 2, x0 + d + 8, y0 + d + 10], fill=(0, 0, 0, alpha * 110 // 255))
    dr.ellipse([x0 - 6, y0 - 6, x0 + d + 6, y0 + d + 6], fill=(255, 255, 255, alpha))
    img.paste(face, (x0, y0), m)
    f = painter.font("gothic", 28)
    w = f.getlength(person["name"]) + 22
    by = y0 + d + 10
    dr.rounded_rectangle([x - w / 2, by, x + w / 2, by + 40], radius=6, fill=(20, 24, 30, alpha * 220 // 255))
    dr.text((x, by + 20), person["name"], font=f, fill=(255, 255, 255, alpha), anchor="mm")
    taken.append((x0 - 6, y0 - 6, x0 + d + 6, by + 40))


def _year(painter, dr, text: str, W: int, H: int, alpha: int = 255) -> None:
    f = painter.font("serif", 64, bold=True)
    w = f.getlength(text) + 64
    y1 = H * YEAR_BOTTOM
    dr.rounded_rectangle([W / 2 - w / 2, y1 - 92, W / 2 + w / 2, y1], radius=10, fill=(14, 18, 24, alpha * 200 // 255),
                         outline=(255, 255, 255, alpha * 120 // 255), width=2)
    dr.text((W / 2, y1 - 46), text, font=f, fill=(255, 255, 255, alpha), anchor="mm")


def draw(painter, img: Image.Image, spec: dict, t: float = 1.0) -> None:
    """img に勢力図を画面いっぱいに描く（figures.draw から）。"""
    import numpy as np
    from .figures import _grow, _land, gazetteer
    sts = states(spec)
    lo, hi = _grow(spec, len(sts))
    hi = max(1, hi)
    cur = sts[hi - 1]
    prev = sts[lo - 1] if 1 <= lo < hi else None
    e = _ease(t)
    move = _ease(min(1.0, t / 0.7)) if prev else 1.0           # 範囲と塗りが先に動き、矢印・斜線・札があとから
    late = _ease((t - 0.35) / 0.65) if prev else e
    size = img.size
    W, H = size
    cam = Camera(view_between(prev["view"], cur["view"], move) if prev else cur["view"], size)
    maps = painter.assets / "maps"
    region_path = str(maps / "regions" / f"{spec.get('regions', 'kuni')}.geojson")
    polys = regions(region_path)
    _check_names(spec, polys, sts)
    cols = colors(spec)
    b = cam.bounds()

    # 陸の形（海は暗く、陸は陰影の灰色）
    land = Image.new("L", size, 0)
    dl = ImageDraw.Draw(land)
    for ring in _land(str(_land_path(painter.assets))):
        if _near(ring, b):
            dl.polygon([cam(x, y) for x, y in ring], fill=255)
    for parts in polys.values():
        _paint([dl], cam, [p[:1] for p in parts], [255], b)
    for parts in polys.values():                                  # 湖（国の穴）は海の色に
        for poly in parts:
            for hole in poly[1:] if _near(poly[0], b, 0.5) else []:
                dl.polygon([cam(x, y) for x, y in hole], fill=0)
    rel = relief(painter.assets, cam)
    shade = np.asarray(rel, dtype=np.float32) / 255 if rel is not None else np.full((H, W), 0.75, np.float32)
    gray = (46 + 150 * shade)[..., None] * np.array([1.0, 1.0, 1.02], np.float32)
    m_land = (np.asarray(land.filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255)[..., None]
    out = gray * m_land + np.array(SEA, np.float32) * (1 - m_land)

    # 勢力の色（陰影を残して掛け合わせる）。前の場面から塗りが移る。取った国は新しい色の斜線
    small = part_names(region_path)

    def layer(owner):                                             # 国の一部は国の上に（台本の own の順は sort_keys で崩れる）
        rgb, mk = _fill(size, cam, polys, {k: owner[k] for k in sorted(owner, key=small.__contains__) if owner[k]}, cols)
        return np.asarray(rgb, dtype=np.float32), np.asarray(mk, dtype=np.float32)[..., None] / 255

    def stripes(st, k):
        if not st["took"] or k <= 0:
            return None
        rgb, mk = _fill(size, cam, polys, {x: st["owner"].get(x) for x in st["took"] if st["owner"].get(x)}, cols)
        h = np.asarray(_stripes(size, mk), dtype=np.float32)[..., None] / 255 * k
        return np.asarray(rgb, dtype=np.float32), h

    c, a = layer(shown_owner(cur))
    hats = [stripes(cur, late)]
    if prev:
        c0, a0 = layer(shown_owner(prev))
        c, a = c0 * (1 - move) + c * move, a0 * (1 - move) + a * move
        hats.append(stripes(prev, 1 - move))
    k = 0.88
    out = out * (1 - a * k) + np.clip(shade[..., None] * c * 1.55 + 14, 0, 255) * (a * k)
    for hat in hats:
        if hat is not None:
            hc, h = hat
            out = out * (1 - h * 0.92) + np.clip(shade[..., None] * hc * 1.7 + 20, 0, 255) * (h * 0.92)
    base = Image.fromarray(np.clip(out, 0, 255).astype("uint8"), "RGB")    # 不透明（RGBA の紙に描くと半透明が混ざらず上書きになる）

    # 国の境（細い線）と、勢力のふち
    dr = ImageDraw.Draw(base, "RGBA")
    hidden = small - set(cur["owner"])             # 国の一部の境は、塗っている時だけ
    for name, parts in polys.items():
        for poly in parts if name not in hidden else []:
            if _near(poly[0], b, 0.5):
                for ring in poly:
                    dr.line([cam(x, y) for x, y in ring], fill=(240, 240, 240, 70), width=1)
    zoom = max(0.6, min(1.4, cam.s / 600))                    # 矢印の太さ（引いた地図では細く）

    dr = ImageDraw.Draw(base, "RGBA")
    taken: list = [(W / 2 - 260, H * YEAR_BOTTOM - 100, W / 2 + 260, H * YEAR_BOTTOM + 4)]   # 年号の札の所

    gaz = gazetteer()
    for a0, a1 in cur["arrows"]:
        p0, p1 = cam(*_point(a0, polys, gaz)), cam(*_point(a1, polys, gaz))
        _arrow(dr, _curve(p0, p1)[8:], late, zoom)          # 国の真ん中（勢力の名前の所）から少し離して始める
    # 勢力の名前（持っている国の真ん中に。前の場面の位置から滑らかに動く。地名の点は避ける。矢印の上に重ねて読めるように）
    if spec.get("names") is not False:
        nf = painter.font("serif", 52, bold=True)
        spots = [cam(*_point(lab, polys, gaz)) for lab in cur["labels"]]
        spots += [cam(*_point(pp["at"], polys, gaz)) for pp in cur["people"]]
        for power in cols:
            here = _power_center(polys, shown_owner(cur), power)
            was = _power_center(polys, shown_owner(prev), power) if prev else here
            if here is None and was is None:
                continue
            fade = 1.0 if here and was else (move if here else 1 - move)
            lon, lat = (here or was) if not (here and was) else \
                (was[0] + (here[0] - was[0]) * move, was[1] + (here[1] - was[1]) * move)
            x, y = cam(lon, lat)
            w = nf.getlength(power)
            plate = taken[0]
            for dy in (0, 64, -64, 128, -128):           # 地名の点・肖像・年号の札に重なれば下へ・上へずらす
                yy = y + dy
                if not any(abs(px - x) < w / 2 + 24 and abs(py - yy) < 50 for px, py in spots) and \
                        not (x - w / 2 < plate[2] and plate[0] < x + w / 2 and yy - 34 < plate[3] and plate[1] < yy + 34):
                    y += dy
                    break
            if not (80 < x < W - 80 and 60 < y < H * YEAR_BOTTOM - 40) or fade <= 0:
                continue
            a = int(235 * fade)
            dr.text((x, y), power, font=nf, fill=(255, 255, 255, a), anchor="mm", stroke_width=5, stroke_fill=(20, 24, 30, a * 200 // 235))
            taken.append((x - w / 2 - 6, y - 34, x + w / 2 + 6, y + 34))

    alpha = int(255 * late)
    for person in cur["people"]:                       # 前の場面にも居た人は、消さずに新しい所へ滑らせる
        lon, lat = _point(person["at"], polys, gaz)
        old = next((q for q in (prev or {}).get("people", []) if q["name"] == person["name"]), None)
        if old:
            lon0, lat0 = _point(old["at"], polys, gaz)
            lon, lat = lon0 + (lon - lon0) * move, lat0 + (lat - lat0) * move
        x, y = cam(lon, lat)
        _portrait(painter, base, person, x, y - 30, taken, 255 if old else alpha)
    dr = ImageDraw.Draw(base, "RGBA")
    lf = painter.font("gothic", 30)
    for lab in cur["labels"]:
        name = lab[0] if isinstance(lab, (list, tuple)) else lab
        x, y = cam(*_point(lab, polys, gaz))
        if alpha:
            _tag(dr, lf, str(name), x, y, taken, alpha)

    # 年号：前と違えば溶け替わる
    if prev and prev["year"] != cur["year"]:
        if move < 0.5:
            _year(painter, dr, prev["year"], W, H, int(255 * (1 - move * 2)))
        else:
            _year(painter, dr, cur["year"], W, H, int(255 * (move * 2 - 1)))
    elif cur["year"]:
        _year(painter, dr, cur["year"], W, H)
    img.paste(base.convert(img.mode))       # 下の絵は全部隠れる（画面いっぱいの図）
