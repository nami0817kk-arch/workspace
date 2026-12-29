"""みんなが実際に検索している「なぜ」を集めて、題材の種にする(2026-12-29)。API の鍵は要らない(Google の検索候補を読むだけ)。出力は git の外(out/)に置く。

  python tools/gimon.py 出力フォルダ [種.txt]      (本編は 種=tools/gimon_basho.txt。名前を誰でも知っている場所)
      種(tools/gimon_seeds.txt の「仲間<TAB>物 物 …」)ごとに「物 なぜ」「なぜ 物」「物 どうやって」の検索候補を取り、
      しくみで答えられない問い(値段・体に悪い・人の気持ち など)を落として、出力フォルダ/report.md に仲間ごとに並べる
選ぶのは人(docs/tanpatsu.md の「題材の選び方」)。ここは候補を出すだけ。検索の量は分からない(候補に出る=打たれている、まで)。
"""
from __future__ import annotations

import json
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

ASK = ("なぜ", "どうやって", "理由", "仕組み", "しくみ", "どうして")
# しくみで答えられない問い・使わない題材(値段・好み・健康の心配・人の気持ち・事件・占い)
DROP = ("高い", "安い", "値上", "人気", "嫌", "好き", "うまい", "まずい", "体に悪い", "太る", "痩", "臭", "怖", "うざ", "禁止", "ダメ", "だめ", "炎上", "逮捕", "事故", "死", "病", "痛", "かゆ",
        "夢", "スピリチュアル", "株", "歌詞", "英語", "漢字", "名前", "由来", "という", "言う", "呼", "意味", "ランキング", "おすすめ", "なんj", "知恵袋", "いつから", "作られた")


def keep(q: str) -> bool:
    return any(a in q for a in ASK) and not any(d in q for d in DROP)


def suggest(q: str) -> list:
    u = "https://suggestqueries.google.com/complete/search?client=firefox&hl=ja&q=" + urllib.parse.quote(q)
    raw = urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"}), timeout=15).read()
    for enc in ("utf-8", "shift_jis"):
        try:
            return json.loads(raw.decode(enc))[1]
        except (UnicodeDecodeError, ValueError):
            pass
    return []


def main(out: Path, seeds: Path) -> None:
    lines = ["# みんなが検索している「なぜ」(Google の検索候補)", ""]
    n = 0
    for row in seeds.read_text(encoding="utf-8").splitlines():
        if not row.strip() or row.startswith("#"):
            continue
        group, things = row.split("\t")
        lines += [f"## {group}", ""]
        for thing in things.split():
            got = []
            for q in (f"{thing} なぜ", f"なぜ {thing}", f"{thing} どうやって"):
                got += [s for s in suggest(q) if keep(s) and s not in got]
                time.sleep(0.3)
            n += len(got)
            lines.append(f"- **{thing}**: " + (" / ".join(got) if got else "—"))
        lines.append("")
    assert n, "候補が 1 つも取れなかった(検索候補の取り方が変わった?)"
    out.mkdir(parents=True, exist_ok=True)
    (out / "report.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"{n} 個 → {out / 'report.md'}")


if __name__ == "__main__":
    assert keep("鳥 電線 感電しない理由") and keep("カップ麺 なぜ3分") and not keep("カップ麺 なぜ体に悪い") and not keep("電線株 なぜ 上がる")
    main(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).with_name("gimon_seeds.txt"))
