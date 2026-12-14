"""新しい本編の置き場を作る: python -m naze new episodes/<題材> "題名" "左上の問い" 章の題1 章の題2 …(行は parts.py に書く)"""
from __future__ import annotations

from pathlib import Path

PARTS = '''"""__TITLE__: 本編の台本。部品の使い方は naze/kit.py の冒頭。

数字と出典:
  (数字 … どこの資料か。1 行に 1 つ)
"""
from naze.kit import C, HY, IM, L, M, big, draw_cut, draw_hypo, draw_map, m, note, pin  # noqa: F401  (draw_* は ep.py が拾う)

P = {}
__CHS__

def ep_for(ch):
    g = dict(kind="stage", title=ch, qtag="__Q__", cta=ch == "__LAST__", lines=P[ch],
             areas=dict(main=dict(box=(122, 24, 146, 46))),   # 使う地図の範囲(西, 南, 東, 北)。地図を使わない回は消す
             hypo=[("説1", "assets/a.jpg"), ("説2", "assets/b.jpg"), ("？", None)])
    return g, {k: v for k, v in globals().items() if k.startswith("draw_")}
'''
EP = '''"""__CH__。台本は ../parts.py。"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.modules.pop("parts", None)  # ほかの題材の parts を拾わない
from parts import ep_for  # noqa: E402

aspect = "landscape"  # __main__ が縦横を判定するための印
EP, _draw = ep_for("__CH__")
globals().update(_draw)  # stage が draw_<名前> をこのファイルから呼ぶ
'''
DESC = '''(1〜3 行で、何がわかる動画か)

{chapters}

■ 出典
(画面に出した出典と、数字の元を全部。足りないと make --go が ✖ にする)

音声：VOICEVOX:剣崎雌雄
運営：のこぎり社
'''


def main(folder: Path, args) -> int:
    title, q, *chs = args
    if folder.exists():
        raise SystemExit(f"{folder} はもうある")
    if len(chs) < 3:
        raise SystemExit("章は 3 つ以上(YouTube の目次の決まり)")
    ids = [f"ch{i}" for i in range(1, len(chs) + 1)]
    (folder / "assets").mkdir(parents=True)
    body = "".join(f'\nP["{c}"] = [\n]\n' for c in ids)
    (folder / "parts.py").write_text(PARTS.replace("__TITLE__", title).replace("__CHS__", body).replace("__Q__", q).replace("__LAST__", ids[-1]), encoding="utf-8")
    rows = "".join(f'    dict(title="{t}", ep="{c}"),\n' for t, c in zip(chs, ids))
    (folder / "long.py").write_text(f'LONG = dict(title="{title}", parts=[\n{rows}])\n', encoding="utf-8")
    (folder / "desc.txt").write_text(DESC, encoding="utf-8")
    for c in ids:
        (folder / c).mkdir()
        (folder / c / "ep.py").write_text(EP.replace("__CH__", c), encoding="utf-8")
    print(f"作った: {folder}(行は parts.py、絵は assets/、概要欄は desc.txt)")
    return 0
