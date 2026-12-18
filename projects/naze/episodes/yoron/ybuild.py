"""海の範囲の地図を作り直す(1 回だけ。鳥取の回の tbuild を、範囲を引数にした物)。kit の地図は縮尺 12 の標高を使うが、そこには海の底の深さが入っていない(0 になる)ので、縮尺 10 の深さで埋める。
python episodes/yoron/ybuild.py 西,南,東,北   (出典：国土地理院 空中写真、Terrain Tiles)"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from naze import worldmap as wm  # noqa: E402
from naze.config import CACHE  # noqa: E402

BOX = tuple(float(v) for v in sys.argv[1].split(","))


def main():
    lo0, la0, lo1, la1 = BOX
    ppd = min(2600 / (lo1 - lo0), 2600 / (la1 - la0))
    z = int(min(max(math.ceil(math.log2(ppd * 360 / 256)), 3), 14))
    e = wm.heights(BOX, 12, ppd)
    deep = wm.heights(BOX, 10, ppd)
    e = np.where((e <= 0.5) & (deep < 0), deep, e)            # 海は縮尺 10 の深さ
    rgb = wm.gsi_photo(BOX, z, ppd).astype(np.float32)
    u = np.clip(-e / max(-float(e.min()), 1), 0, 1)[..., None] ** 0.5   # kit の _area と同じ色づけ
    k = np.clip(-e / 4, 0, 1)[..., None]
    rgb = np.clip(rgb * (1 - k) + (np.array([206, 184, 146], np.float32) * (1 - u) + np.array([96, 88, 92], np.float32) * u) * k, 0, 255).astype(np.uint8)
    key = CACHE / "kit" / ("_".join(f"{v:.3f}" for v in BOX) + ".npz")
    np.savez(key, e=e.astype(np.float32), rgb=rgb)
    h, w = e.shape
    print(key.name, e.min(), [round(float(e[int(h * r), w // 2])) for r in (.2, .4, .5, .6)])


if __name__ == "__main__":
    main()
