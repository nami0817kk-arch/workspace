"""勢力図（chiso/territory.py）の令制国の境を作る（12-15）。

    python tools/kuni_regions.py            # assets/maps/src/n03_1920/p*/ の各県 → assets/maps/regions/kuni.geojson

- 元：国土数値情報「行政区域データ」1920年（大正9年）版（国土交通省、使用許諾条件 オープンデータ CC BY 4.0）。
  https://nlftp.mlit.go.jp/ksj/gml/datalist/KsjTmplt-N03-2024.html から県ごとの N03-200101_<県番号>_GML.zip を落として
  assets/maps/src/n03_1920/p<県番号>/ に展開しておく。
- 市町村を kuni.yaml の表（郡・市 → 国）で束ね、隣り合う市町村が共有する辺を消して国の外周にし、細かすぎる点を間引く。
- 動画の概要欄の出典（加工した旨も要る）：「国土数値情報（行政区域データ 1920年）」（国土交通省）
  https://nlftp.mlit.go.jp/ksj/gml/datalist/KsjTmplt-N03-2024.html をもとに作成
"""
from __future__ import annotations

import json
import struct
import sys
from collections import defaultdict
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
TOL = 0.0008            # 間引きの幅（度。約80m。地方の地図で1画素の半分ほど）


def read_dbf(path: Path) -> list[dict]:
    b = path.read_bytes()
    n, hlen, rlen = struct.unpack("<IHH", b[4:12])
    fields, pos = [], 32
    while b[pos] != 0x0D:
        name = b[pos:pos + 11].split(b"\0")[0].decode("ascii")
        fields.append((name, b[pos + 16]))
        pos += 32
    out = []
    for i in range(n):
        rec, off = b[hlen + i * rlen: hlen + (i + 1) * rlen], 1
        row = {}
        for name, size in fields:
            raw = rec[off:off + size]
            try:
                row[name] = raw.decode("cp932").strip()
            except UnicodeDecodeError:
                row[name] = raw.decode("utf-8", "replace").strip()
            off += size
        out.append(row)
    return out


def read_shp(path: Path) -> list[list[list[tuple[float, float]]]]:
    """ポリゴンごとの輪の並び。"""
    b = path.read_bytes()
    pos, out = 100, []
    while pos < len(b):
        _num, clen = struct.unpack(">ii", b[pos:pos + 8])
        rec = b[pos + 8: pos + 8 + clen * 2]
        pos += 8 + clen * 2
        if struct.unpack("<i", rec[:4])[0] != 5:
            out.append([])
            continue
        nparts, npts = struct.unpack("<ii", rec[36:44])
        parts = list(struct.unpack(f"<{nparts}i", rec[44:44 + 4 * nparts])) + [npts]
        p0 = 44 + 4 * nparts
        pts = struct.unpack(f"<{2 * npts}d", rec[p0:p0 + 16 * npts])
        out.append([[(pts[2 * k], pts[2 * k + 1]) for k in range(parts[j], parts[j + 1])] for j in range(nparts)])
    return out


def dissolve(rings: list[list[tuple]]) -> list[list[tuple]]:
    """同じ国の輪の、2つの輪が共有する辺を消して、残りの辺をつなぎ直す（外周と穴の輪）。"""
    key = lambda p: (round(p[0], 7), round(p[1], 7))
    count: dict = defaultdict(int)
    edges = []
    for ring in rings:
        pts = [key(p) for p in ring]
        if pts[0] != pts[-1]:
            pts.append(pts[0])
        for a, b in zip(pts, pts[1:]):
            if a != b:
                edges.append((a, b))
                count[a, b] += 1
    nxt: dict = defaultdict(list)
    for a, b in dict.fromkeys(edges):             # 逆向きの辺と打ち消す。細い往復で3回出る辺は1本残す（消すと備前の外周が切れて国ごと無くなった。12-15）
        n, m = count[a, b], count.get((b, a), 0)
        if n > m and (n + m) % 2:
            nxt[a].append(b)
    out = []
    while nxt:
        start = next(iter(nxt))
        ring, cur = [start], start
        while True:
            b = nxt[cur].pop()
            if not nxt[cur]:
                del nxt[cur]
            ring.append(b)
            cur = b
            if cur == start or cur not in nxt:
                break
        if len(ring) >= 4 and ring[0] == ring[-1]:     # 閉じない切れ端（境の点が隣とずれている所）は捨てる
            out.append(ring)
    return out


def simplify(ring: list[tuple], tol: float = TOL) -> list[tuple]:
    """ダグラス・ポーカーで点を間引く（輪の形は保つ）。"""
    if len(ring) < 8:
        return ring
    keep = [False] * len(ring)
    keep[0] = keep[-1] = True
    stack = [(0, len(ring) - 1)]
    while stack:
        i, j = stack.pop()
        (x0, y0), (x1, y1) = ring[i], ring[j]
        dx, dy = x1 - x0, y1 - y0
        L = (dx * dx + dy * dy) ** 0.5
        best, bk = -1.0, -1
        for k in range(i + 1, j):
            x, y = ring[k]
            d = abs(dy * (x - x0) - dx * (y - y0)) / L if L else ((x - x0) ** 2 + (y - y0) ** 2) ** 0.5
            if d > best:
                best, bk = d, k
        if best > tol:
            keep[bk] = True
            stack += [(i, bk), (bk, j)]
    out = [p for p, k in zip(ring, keep) if k]
    return out if len(out) >= 4 else ring


def area(ring) -> float:
    return sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(ring, ring[1:])) / 2


def build(src: Path, table: dict) -> dict:
    by_kuni: dict[str, list] = defaultdict(list)
    unknown = set()
    parts = table.get("一部") or {}                      # 国の一部（尾張上四郡 など。国とは別の形として重ねて出す）
    part_names = {name for t in parts.values() for name in t}
    for shp in sorted(src.glob("p*/*_AdministrativeBoundary.shp")):
        rows = read_dbf(shp.with_suffix(".dbf"))
        for row, rings in zip(rows, read_shp(shp)):
            pref = row.get("N03_001", "")
            unit = row.get("N03_003") or row.get("N03_004", "")
            if unit in ("", "所属未定"):                # 湖（池田湖は名前が空）・境の決まっていない所（"*" の県でも塗らない）
                continue
            kuni = next((name for name, units in (table.get(pref) or {}).items() if "*" in units or unit in units), None)
            if kuni is None:
                unknown.add((pref, unit))
                continue
            by_kuni[kuni].extend(rings)
            for name, units in (parts.get(pref) or {}).items():
                if unit in units:
                    by_kuni[name].extend(rings)
    if unknown:
        raise SystemExit(f"kuni.yaml に無い郡・市: {sorted(unknown)}")
    feats, lost = [], []
    for kuni, rings in by_kuni.items():
        outer, holes = [], []
        boxes = [(min(x for x, _ in r), max(x for x, _ in r), min(y for _, y in r), max(y for _, y in r), r) for r in rings]
        for ring in dissolve(rings):
            if abs(area(ring)) < 1e-8:
                continue
            # 穴かどうかは向きでなく中身で見る（市町村の角が1点で接する所で輪がちぎれ、外周の一部が逆向きになる）：
            # 輪のすぐ内側の点が、もとのどの市町村にも入らなければ穴（湖など）
            (x0, y0), (x1, y1) = ring[0], ring[1]
            k = 1e-5 / max(1e-12, ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5)
            sgn = 1 if area(ring) > 0 else -1
            px, py = (x0 + x1) / 2 - (y1 - y0) * k * sgn, (y0 + y1) / 2 + (x1 - x0) * k * sgn
            covered = any(b[0] <= px <= b[1] and b[2] <= py <= b[3] and _contains(b[4], px, py) for b in boxes)
            ring = simplify(ring)
            (outer if covered else holes).append([list(p) for p in ring])
        polys = [[o] for o in outer]
        for h in holes:                       # 穴は、それを含む外周（一番小さいもの）に入れる
            hx, hy = h[0]
            inside = [p for p in polys if _contains(p[0], hx, hy)]
            if inside:
                min(inside, key=lambda p: abs(area(p[0]))).append(h)
        got = sum(abs(area(p[0])) - sum(abs(area(h)) for h in p[1:]) for p in polys)
        if abs(got / abs(sum(area(r) for r in rings)) - 1) > 0.01:
            lost.append(kuni)
        feats.append({"type": "Feature", "properties": {"name": kuni, **({"part": True} if kuni in part_names else {})},
                      "geometry": {"type": "MultiPolygon", "coordinates": polys}})
    if lost:                                  # 外周が閉じずに捨てられると、国が黙って消える
        raise SystemExit(f"外周がつながらず、面積が元の市町村の合計と1%以上ちがう国: {lost}")
    return {"type": "FeatureCollection", "features": feats}


def _contains(ring, x, y) -> bool:
    c = False
    for (x0, y0), (x1, y1) in zip(ring, ring[1:]):
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
            c = not c
    return c


def main() -> None:
    sys.path.insert(0, str(ROOT))
    from chiso.cli import assets_dir, load_config
    assets = assets_dir(load_config())
    table = yaml.safe_load((ROOT / "kuni.yaml").read_text(encoding="utf-8"))
    data = build(assets / "maps" / "src" / "n03_1920", table)
    out = assets / "maps" / "regions" / "kuni.geojson"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    pts = sum(len(r) for f in data["features"] for p in f["geometry"]["coordinates"] for r in p)
    print(f"{out}  国 {len(data['features'])}・点 {pts}")


if __name__ == "__main__":
    main()
