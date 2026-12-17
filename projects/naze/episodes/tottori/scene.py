"""鳥取砂丘の回の絵のまとめ。map 立体の地図(kit)／sea 海の底まで入れた地図／ほかの図は tfig.py。"""
import sys
from pathlib import Path

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "iide")]                  # 図の部品(base)は飯豊山の回の物
for _m in ("base", "tfig"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
from naze import kit  # noqa: E402
from tfig import draw_bowl, draw_cliff, draw_cut, draw_flow, draw_grain, draw_pool, draw_wind, draw_years  # noqa: E402,F401


def draw_map(img, t, c):
    """kit の地図。大きな字は、その行が終わったら消す(場面が続いても重ならない)。"""
    for f in c.seg["fx"]:
        if f["k"] == "big" and "end" not in f:
            f["end"] = next((l["end"] for l in c.seg["lines"] if l["end"] > f["_at"]), f["_at"] + 4) - f["_at"] + .2
    kit.draw_map(img, t, c)


def draw_sea(img, t, c):
    """海の底まで入れた地図(海の深さは Terrain Tiles)。"""
    draw_map(img, t, c)
    c.seg["_credit"] = "標高・空中写真: 国土地理院・海の底の深さ: Terrain Tiles"
