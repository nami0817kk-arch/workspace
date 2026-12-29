"""うちのショートの結果を、題材の仲間ごとに数える(2026-12-29)。題名の最後の「#物の名前」で仲間に分ける。

  python tools/kekka.py 測定の.json
      測定の.json は毎晩 20 時の測定(リポジトリの外の dev/progress/data/日付.json)。公開のショートの再生数が入っている
数えるのは公開から 3 日たった回だけ(若い回はまだ伸びる途中)。当たりは 2,000 回以上(これまでの 232 本で 8 本に 1 本)。
仲間が決まっていないタグがあると止まる。下の TAG に足す。
"""
from __future__ import annotations

import json
import re
import statistics as st
import sys
from collections import defaultdict
from datetime import datetime

HIT, DAYS = 2000, 3
TAG = {
    "電気": "電線 ICカード IH 信号機 炊飯器",
    "乗り物": "パンタグラフ ナット エスカレーター 飛行機 エアバッグ 車輪 踏切 ケーブルカー 新幹線 ごみ収集車 ミキサー車",
    "工事と工場": "溶接 トンネル 海底ケーブル すべり棒",
    "台所と家の中": "カップ麺 フライパン 瞬間接着剤 急須 靴ひも 排水口",
    "体": "息",
    "地形と場所": "桜島 与論島 琵琶湖 ナウマンゾウ",
}
GROUP = {t: g for g, ts in TAG.items() for t in ts.split()}


def main(path: str) -> None:
    d = json.load(open(path, encoding="utf-8"))
    now = datetime.fromisoformat(d["measured_at"][:16])
    rows, young = defaultdict(list), 0
    for x in d["youtube"]["danmen"]["video_list"]:
        m = re.search(r"#(\S+)\s*$", x["t"])
        if x.get("p") != 1 or x["s"] > 180 or not m or m.group(1) == "shorts":
            continue
        assert m.group(1) in GROUP, f"仲間が決まっていないタグ: #{m.group(1)}(tools/kekka.py の TAG に足す)"
        if (now - datetime.fromisoformat(x["at"])).days < DAYS:
            young += 1
            continue
        rows[GROUP[m.group(1)]].append((x["v"], x["t"]))
    print(f"測定 {d['measured_at'][:16]}  公開から {DAYS} 日たった回だけ(若い回 {young} 本は数えない)\n")
    print("| 仲間 | 本数 | 2,000回以上 | 真ん中 | いちばん上 |\n|---|---:|---:|---:|---|")
    for g, r in sorted(rows.items(), key=lambda kv: -st.median(v for v, _ in kv[1])):
        top = max(r)
        print(f"| {g} | {len(r)} | {sum(v >= HIT for v, _ in r)} | {int(st.median(v for v, _ in r)):,} | {top[0]:,} {top[1][:28]} |")


if __name__ == "__main__":
    main(sys.argv[1])
