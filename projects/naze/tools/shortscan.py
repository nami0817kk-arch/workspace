"""伸びているショートを集めて、題材の種にする(2026-12-27)。API の鍵は要らない(YouTube のページを読むだけ)。出力は git の外に置く。

  python tools/shortscan.py 出力フォルダ [語.txt]
      語ごとに検索 → 出てきたショートのチャンネルを調べる → 各チャンネルのショートを新しい順に約 150 本 →
      「そのチャンネルの真ん中の再生数の何倍か」で当たりを出し、出力フォルダ/report.md に並べる
  python tools/shortscan.py 出力フォルダ --watch
      いつも見る 20 チャンネル(shortscan_channels.txt)だけを取り直す(週 1 回。2 分くらい)
  python tools/shortscan.py 出力フォルダ --has 語 語 …
      取り直さずに、語を題に含む 10 万回以上のショートを、何チャンネルが持っているかを数える
使い方の決まり: 借りるのは題材(何の「なぜ」か)だけ。題名・文・絵・話の順は写さない。同じ題材でも、うちは切って中を見せ、出典から話を作り直す。
"""
from __future__ import annotations

import json
import re
import statistics as st
import sys
import time
import urllib.parse
import urllib.request
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ytch import H, cont, find, next_token, num, page  # noqa: E402

WORDS = ["なぜ 仕組み 身近", "なぜ 知らない 理由", "3D 仕組み なぜ", "断面 仕組み", "なぜ 雑学 科学", "日用品 なぜ", "物理 なぜ 身近", "これ なぜ 穴", "食べ物 なぜ 仕組み",
         "電車 なぜ 仕組み", "家電 仕組み", "体 なぜ 仕組み", "生き物 なぜ 平気", "工場 どうやって 作る", "コンビニ なぜ", "飛行機 なぜ 仕組み", "調べた なぜ 解説"]
HIT, FLOOR = 5, 100_000                   # 当たり: 真ん中の 5 倍以上かつ 10 万回以上


def shorts_of(d) -> list:
    """ページの中のショート [(id, 題, 再生数)]。題と再生数は読み上げ用の文「題, 1.2万回視聴, 3 週間前 - …」から取る。"""
    out = []
    for x in find(d, "shortsLockupViewModel", []):
        m = re.match(r"(.*), ([\d.,]+\s*[万億]?)\s*回視聴", x.get("accessibilityText", ""), re.S)
        if m:
            out.append((x["entityId"].rsplit("shorts-shelf-item-", 1)[-1], m.group(1), num(m.group(2))))
    return out


def author(vid: str) -> tuple:
    u = "https://www.youtube.com/oembed?format=json&url=https://www.youtube.com/shorts/" + vid
    j = json.load(urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=20))
    return j["author_name"], j["author_url"]


def channel(url: str, pages: int = 4) -> list:
    d, key, ver = page(url + "/shorts")
    out, tok = shorts_of(d), next_token(d)
    for _ in range(pages - 1):
        if not tok:
            break
        x = cont(tok, key, ver)
        out += shorts_of(x)
        tok = next_token(x)
        time.sleep(.4)
    return out


def gather(out: Path, chans: list) -> None:
    out.mkdir(parents=True, exist_ok=True)
    res = {}
    for name, url in chans:
        try:
            res[name] = channel(url)
            print(name, len(res[name]), flush=True)
        except Exception as e:
            print("err", name, repr(e)[:80], flush=True)
        time.sleep(.5)
    (out / "raw.json").write_text(json.dumps(res, ensure_ascii=False), encoding="utf-8")
    report(out, res)


def main(out: Path, words: list) -> None:
    seen, chans = {}, Counter()
    for w in words:
        for sp in ("EgIQCQ%3D%3D", "CAMSAhAJ"):                  # ショートだけ: 関連の強い順・再生数順
            try:
                d, _, _ = page("https://www.youtube.com/results?search_query=" + urllib.parse.quote(w) + "&sp=" + sp)
                for v in shorts_of(d):
                    seen.setdefault(v[0], v)
            except Exception as e:
                print("err", w, repr(e)[:80])
            time.sleep(.6)
    print("検索で出たショート", len(seen))
    for v in sorted(seen.values(), key=lambda v: -v[2])[:220]:
        try:
            chans[author(v[0])] += 1
        except Exception:
            pass
        time.sleep(.15)
    gather(out, [c for c, _ in chans.most_common(70)])


def report(out: Path, res: dict) -> None:
    hits, rows = [], []
    for name, v in res.items():
        if len(v) < 15:
            continue
        med = st.median(n for *_, n in v)
        h = [(n / max(med, 1), n, t, name, i) for i, t, n in v if n >= FLOOR and n >= HIT * med]
        rows.append((name, len(v), int(med), len(h)))
        hits += h
    L = ["# 伸びているショート", "", "| チャンネル | 本数 | 真ん中 | 当たり |", "|---|---|---|---|"]
    L += [f"| {a} | {b} | {c:,} | {d} |" for a, b, c, d in sorted(rows, key=lambda r: -r[2])]
    L += ["", "| 倍 | 再生 | 題 | チャンネル |", "|---|---|---|---|"]
    L += [f"| {x:.0f} | {n / 1e4:.0f}万 | {t.replace('|', '/')} | {c} |" for x, n, t, c, _ in sorted(hits, key=lambda h: -h[1])]
    (out / "report.md").write_text("\n".join(L), encoding="utf-8")
    print("チャンネル", len(rows), "当たり", len(hits), out / "report.md")


def has(out: Path, words: list) -> None:
    """語ごとに、10 万回以上のショートを持つチャンネルの数(1 本の大当たりでなく、2 チャンネル以上が別々に当てた題材かを見る)。"""
    res = json.loads((out / "raw.json").read_text(encoding="utf-8"))
    for w in words:
        got = {name: max((n, t) for _, t, n in v if w in t and n >= FLOOR) for name, v in res.items() if any(w in t and n >= FLOOR for _, t, n in v)}
        print(f"{w}: {len(got)} チャンネル " + " / ".join(f"{n / 1e4:.0f}万 {t[:24]}" for n, t in sorted(got.values(), reverse=True)[:3]))


if __name__ == "__main__":
    o = Path(sys.argv[1])
    if "--has" in sys.argv:
        has(o, sys.argv[sys.argv.index("--has") + 1:])
    elif "--watch" in sys.argv:
        gather(o, [tuple(x.rstrip("\n").split("\t"))[::-1] for x in open(Path(__file__).with_name("shortscan_channels.txt"), encoding="utf-8")])
    else:
        main(o, [x.strip() for x in open(sys.argv[2], encoding="utf-8") if x.strip()] if len(sys.argv) > 2 else WORDS)
