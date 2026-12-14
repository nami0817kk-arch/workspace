"""この会話で使った Claude の量を数える(2026-12-14)。python -m naze usage [--since 2026-12-14T00:00] [--log 題材]

数は「重み」= 新しい入力 1・控えへの書き込み 2・読み直し 0.1・出力 5 を足したもの(単位は千トークン。料金ではなく、回どうしを比べる目安)。
--log を付けると docs/usage-log.md に 1 行足す(前の回と比べる)。会話の中身は読み出さない。
"""
from __future__ import annotations

import json
import os
from datetime import datetime
from pathlib import Path

W = dict(input_tokens=1.0, cache_creation_input_tokens=2.0, cache_read_input_tokens=0.1, output_tokens=5.0)
LOG = Path(__file__).resolve().parents[1] / "docs" / "usage-log.md"


def count(lines, since: str = "") -> dict:
    """jsonl の行から。同じ返答(id)は何行にも分かれて書かれるので、1 回だけ数える(最後の行の数を取る)。"""
    seen = {}
    for l in lines:
        try:
            o = json.loads(l)
        except ValueError:
            continue
        m = o.get("message") or {}
        if o.get("type") == "assistant" and m.get("usage") and (o.get("timestamp") or "") >= since:
            seen[m.get("id") or o.get("uuid")] = m["usage"]
    r = {k: sum((u.get(k) or 0) * w for u in seen.values()) / 1000 for k, w in W.items()}
    return dict(calls=len(seen), total=sum(r.values()), **r)


def main(args) -> int:
    def opt(n):
        return args[args.index(n) + 1] if n in args else ""
    sid = opt("--session") or os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    since = opt("--since")
    if since:
        since = datetime.fromisoformat(since).astimezone().astimezone(__import__("datetime").timezone.utc).strftime("%Y-%m-%dT%H:%M:%S")
    fs = list((Path.home() / ".claude" / "projects").glob(f"*/{sid}.jsonl")) if sid else []
    if not fs:
        print("会話の記録が見つからない(--session で会話の id を渡す)")
        return 1
    with fs[0].open(encoding="utf-8") as f:
        a = count(f, since)
    subs = []
    for p in (fs[0].parent / sid / "subagents").glob("*.jsonl"):
        with p.open(encoding="utf-8") as f:
            subs.append(count(f, since))
    subs = [s for s in subs if s["calls"]]
    sub = sum(s["total"] for s in subs)
    t = a["total"] + sub
    if not t:
        print("この期間の記録が無い")
        return 1
    row = [round(t), a["calls"], round(a["cache_read_input_tokens"]), round(a["cache_creation_input_tokens"] + a["input_tokens"]), round(a["output_tokens"]), f"{round(sub)}({len(subs)}人)"]
    names = ["合計の重み(千)", "やり取り", "読み直し", "取り込み", "書いた分", "下請け"]
    print(" / ".join(f"{n} {v}" for n, v in zip(names, row)))
    if opt("--log"):
        if not LOG.exists():
            LOG.write_text("# 1 本ごとの利用量\n\n`python -m naze usage --log 題材` が足す。数え方は naze/usage.py の冒頭(料金ではなく比べる目安)。\n\n"
                           f"| 日 | 題材 | {' | '.join(names)} |\n|{'---|' * (len(names) + 2)}\n", encoding="utf-8")
        with LOG.open("a", encoding="utf-8") as f:
            f.write(f"| {datetime.now():%Y-%m-%d} | {opt('--log')} | {' | '.join(map(str, row))} |\n")
    return 0
