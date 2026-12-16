"""上高地の回の絵のまとめ。walk 谷を進む／over 斜め上から／cut 谷の輪切り／sec 川にそった断面／tub お風呂と湖／steps・dna・year 図。"""
import sys
from pathlib import Path

D = Path(__file__).parent
sys.path[:0] = [str(D), str(D.parent / "iide")]                  # 地形を描く部品は飯豊山の回の物
for _m in ("build", "world", "base"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
from kcut import draw_cut  # noqa: E402,F401
from kfig import draw_dna, draw_steps, draw_year  # noqa: E402,F401
from kover import draw_over  # noqa: E402,F401
from ksec import draw_sec  # noqa: E402,F401
from ktub import draw_tub  # noqa: E402,F401
from kwalk import draw_walk  # noqa: E402,F401
