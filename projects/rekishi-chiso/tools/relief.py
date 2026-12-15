"""勢力図（chiso/territory.py）の下地の陰影（灰色の立体の地形）を作る（12-15）。

    python tools/relief.py etopo japan_w 128 137.6 30.5 37.6   # 名前 西 東 南 北 → assets/maps/relief/japan_w.png と .json
    python tools/relief.py ne <SR_50M.tif> world                # Natural Earth の陰影（世界全体）をそのまま写す

- etopo：NOAA ETOPO 2022（15秒角＝約450m。米国政府の作成で著作権の保護なし）を ERDDAP（NOAA CoastWatch）から
  2度四方ずつ切り出し、標高から陰影を計算する（北西からの光・高さを強めて）。日本の地方の地図（経度3〜4度）でも粗くならない
- ne：Natural Earth の Shaded Relief（SR_50M など、パブリックドメイン・クレジット不要）。広い範囲（国・大陸）の地図用
- 地図は view を含む下地の中で一番細かいものを使う（chiso/territory.py の relief）
"""
from __future__ import annotations

import json
import math
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ERDDAP = "https://coastwatch.pfeg.noaa.gov/erddap/griddap/ETOPO_2022_v1_15s.esriAscii?z%5B({n}):({s})%5D%5B({w}):({e})%5D"
CELL = 1 / 240


def fetch(w: float, e: float, s: float, n: float) -> np.ndarray:
    """標高（m、北が上）。"""
    text = urllib.request.urlopen(ERDDAP.format(w=w, e=e, s=s, n=n), timeout=300).read().decode("ascii")
    lines = text.splitlines()
    head = {ln.split()[0]: ln.split()[1] for ln in lines[:6]}
    z = np.array([[float(v) for v in ln.split()] for ln in lines[6:] if ln.strip()], dtype=np.float32)
    assert z.shape == (int(head["nrows"]), int(head["ncols"])), (z.shape, head)
    return z


def hillshade(z: np.ndarray, lat_mid: float, exaggerate: float = 2.5, az: float = 315, alt: float = 40) -> np.ndarray:
    """0〜1 の陰影（平らな所は約 sin(alt)）。海（0 m 未満）は平らに。"""
    z = np.maximum(z, 0) * exaggerate
    dy = CELL * 110540
    dx = CELL * 111320 * math.cos(math.radians(lat_mid))
    gy, gx = np.gradient(z, dy, dx)
    slope = np.arctan(np.hypot(gx, gy))
    aspect = np.arctan2(-gx, gy)            # 行は北→南なので gy の向きをそろえる
    a, h = math.radians(az), math.radians(alt)
    shade = np.sin(h) * np.cos(slope) + np.cos(h) * np.sin(slope) * np.cos(a - aspect)
    return np.clip(shade, 0, 1)


def etopo(name: str, w: float, e: float, s: float, n: float, out: Path) -> None:
    rows = []
    lat = n
    while lat > s + 1e-9:
        lat2 = max(s, lat - 2)
        row, lon = [], w
        while lon < e - 1e-9:
            lon2 = min(e, lon + 2)
            z = fetch(lon, lon2 - CELL / 2, lat2 + CELL / 2, lat)    # 端の重なりを避けて半分ずらす
            row.append(z)
            print(f"  {lon:.1f}-{lon2:.1f} / {lat2:.1f}-{lat:.1f} {z.shape}", flush=True)
            lon = lon2
        h = min(r.shape[0] for r in row)
        rows.append(np.hstack([r[:h] for r in row]))
        lat = lat2
    wmin = min(r.shape[1] for r in rows)
    z = np.vstack([r[:, :wmin] for r in rows])
    shade = hillshade(z, (s + n) / 2)
    Image.fromarray((shade * 255).astype("uint8"), "L").save(out / f"{name}.png", optimize=True)
    e2 = w + z.shape[1] * CELL
    s2 = n - z.shape[0] * CELL
    (out / f"{name}.json").write_text(json.dumps({"bounds": [w, e2, s2, n], "source": "NOAA ETOPO 2022 15s"}), encoding="utf-8")
    print(f"{out / name}.png {z.shape[1]}x{z.shape[0]}")


def natural_earth(path: Path, name: str, out: Path) -> None:
    Image.MAX_IMAGE_PIXELS = None
    im = Image.open(path).convert("L")
    im.save(out / f"{name}.png", optimize=True)
    (out / f"{name}.json").write_text(json.dumps({"bounds": [-180, 180, -90, 90], "source": "Natural Earth " + path.stem}),
                                      encoding="utf-8")
    print(f"{out / name}.png {im.width}x{im.height}")


def main() -> None:
    sys.path.insert(0, str(ROOT))
    from chiso.cli import assets_dir, load_config
    out = assets_dir(load_config()) / "maps" / "relief"
    out.mkdir(parents=True, exist_ok=True)
    kind = sys.argv[1]
    if kind == "etopo":
        etopo(sys.argv[2], *map(float, sys.argv[3:7]), out)
    elif kind == "ne":
        natural_earth(Path(sys.argv[2]), sys.argv[3], out)
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
