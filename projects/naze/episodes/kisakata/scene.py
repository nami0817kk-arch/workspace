"""象潟の回の絵のまとめ。over 斜め上から／fly 島のあいだを進む／sec 海の断面／rock 島の中／ring 年輪／doc 古文書／years 年表／homes 家／tank 水そう／who 3 つの「だれか」。"""
import sys
from pathlib import Path

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "iide")]                  # 地形を描く部品は飯豊山の回の物
for _m in ("build", "world", "base"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
from sfig import draw_doc, draw_homes, draw_ring, draw_rock, draw_sec, draw_tank, draw_who, draw_years  # noqa: E402,F401
from sfly import draw_fly  # noqa: E402,F401
from sover import draw_over  # noqa: E402,F401
from naze.kit import draw_map  # noqa: E402,F401
