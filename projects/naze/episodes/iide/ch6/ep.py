"""ch6。台本は ../parts.py。"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.modules.pop("parts", None)  # ほかの題材の parts を拾わない
from parts import ep_for  # noqa: E402

aspect = "landscape"  # __main__ が縦横を判定するための印
EP, _draw = ep_for("ch6")
globals().update(_draw)  # stage が draw_<名前> をこのファイルから呼ぶ
