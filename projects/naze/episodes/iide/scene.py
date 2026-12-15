"""幅1メートルの福島県の回の絵のまとめ。walk 歩く・足もと／over 県の地図／sec 尾根の輪切り／scene2 紙・年表・説の札・道の広さ。"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
for _m in ("build", "world", "close", "base", "walk", "over", "sec", "scene2"):
    sys.modules.pop(_m, None)                                    # ほかの題材の同じ名前を拾わない
from over import draw_over  # noqa: E402,F401
from scene2 import draw_doc, draw_hypo, draw_width, draw_years  # noqa: E402,F401
from sec import draw_sec  # noqa: E402,F401
from walk import draw_walk  # noqa: E402,F401
