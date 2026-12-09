"""題材の調べを 1 本で回す(2026-12-09)。API の鍵は要らない(YouTube のページを読むだけ)。出力は git の外に置く。

  python tools/topicscan.py scan 語.txt 出力フォルダ [チャンネル.txt]
      語ごとに検索(公開 3 か月以内)→ 伸びている「なぜ」系のチャンネルを選ぶ → 新しい順 約 90 本ずつ →
      「そのチャンネルの真ん中の何倍か」で当たりを出し、似た問いの家族(FAMILIES)ごとに、何チャンネルが当てたかを数える。
      チャンネル.txt を渡すと、検索で選んだものに足す。結果は 出力フォルダ/report.md(と json)
  python tools/topicscan.py report 出力フォルダ
      取り直さずに report.md だけ作り直す(FAMILIES を直したあと)
  python tools/topicscan.py check 候補.txt [出力.md]
      候補の語(1 行 1 つ、例「ザリガニ 食べない なぜ」)ごとに、直近 3 か月の先行(上位 3 本)と、うちの回に同じ題材があるかを並べる

当たり: 公開 4〜200 日で、真ん中の 5 倍以上かつ 5 万回以上、または 30 万回以上。
家族に入らなかった当たりは report.md の最後に並ぶ。目で読み、新しい家族なら FAMILIES に足す。
決め方(混んでいても強い題材を取り、先行と違う道具で作る・○× はユーザー)は docs/topic-queue.md の冒頭。
"""
from __future__ import annotations

import json
import re
import statistics as st
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

# 当たりを数えないチャンネル(ニュース・テレビ・海外の反応など。題材の強さではなく局の力で伸びる)
BAD = r"ニュース|NEWS|News|news|テレビ|TV|ReHacQ|PIVOT|ABEMA|反応|公式|日テレ|TBS|フジ|テレ朝|NHK|FNN|ANN|毎日|朝日|日経|読売|中田|速報"

# 似た問いの家族。題名の正規表現。12-09 の調べで 2 チャンネル以上が当てたもの(docs/topic-demand.md の 12-09 追加)
FAMILIES = {
    "なぜ食べないのか": r"食べない|食卓に並|食用にならない|スーパーで売ってない|食べられない",
    "〜な人と〜な人の違い(体の感覚)": r"人と.{0,12}人.{0,6}(違い|何が違う)|見える人|聞こえる人|色覚",
    "地球の歴史のその日": r"億年前|万年前|隕石|大量絶滅|紀】|紀の|恐竜",
    "深海": r"深海|海の底|海底|水深",
    "日本から消えた生き物": r"日本から.{0,12}(消え|姿を消)|から消えた|絶滅した|いない本当の理由|が1匹もいない",
    "生き物は平気": r"なのに.{0,20}平気|感電しない|凍らない|死なない|なぜ.{0,10}(動物|生き物|魚|鳥|虫)",
    "大きく・高くなれない": r"できない」|いない」|なれない|大きくなれ|より高い|より大きい|一番深い|ない」理由",
    "日本だけの当たり前": r"日本(だけ|の「|は、世界|人だけ)|世界でたった|世界でまれ|世界一清潔|湯船",
    "進化の謎": r"進化|絶滅しない|自然選択",
    "温泉・地下": r"温泉|地下で何が",
    "心理": r"心理|脳科学|IQ|頭が良い|性格",
    "場所(地理)": r"島|湖|海峡|半島|川|山脈|砂漠|大陸|県|北海道|オーストラリア|橋|トンネル",
}


def hits(ch: dict, lo: int = 4, hi: int = 200) -> list:
    """ytch の出力から当たりを返す。各要素 (再生数, 倍, チャンネル, 題名)。新しい回が 8 本未満のチャンネルは測らない。"""
    out = []
    for k, v in ch.items():
        if re.search(BAD, k):
            continue
        new = [r for r in v["new"] if r.get("d") is not None and lo <= r["d"] <= hi]
        if len(new) < 8:
            continue
        med = st.median(r["n"] for r in new)
        for r in new:
            x = r["n"] / max(med, 1)
            if (x >= 5 and r["n"] >= 50_000) or r["n"] >= 300_000:
                out.append((r["n"], x, k, r["t"]))
    return sorted(out, reverse=True)


def family(title: str) -> str | None:
    for name, pat in FAMILIES.items():
        if re.search(pat, title):
            return name
    return None


def families(hs: list) -> dict:
    """家族 → {chs: 当てたチャンネルの集合, rows: 当たり}。家族に入らないものは None に。"""
    g = defaultdict(lambda: dict(chs=set(), rows=[]))
    for h in hs:
        f = family(h[3])
        g[f]["chs"].add(h[2]); g[f]["rows"].append(h)
    return g


def pick_channels(rows: list, top: int = 40) -> list:
    """検索の結果から、測るチャンネルを選ぶ。10 万回以上の回があるか、2 回以上出てきたチャンネル。最大の再生数の順。"""
    by = defaultdict(list)
    for r in rows:
        if not re.search(BAD, r["ch"]):
            by[r["ch"]].append(r["n"])
    ok = [(max(v), k) for k, v in by.items() if max(v) >= 100_000 or len(v) >= 2]
    return [k for _, k in sorted(ok, reverse=True)[:top]]


def report(hs: list, n_videos: int, n_ch: int) -> str:
    g = families(hs)
    L = [f"# 題材の調べ\n\n測ったチャンネル {n_ch}・公開 4〜200 日の回 {n_videos} 本・当たり {len(hs)} 本\n",
         "| 家族 | 当てたチャンネル | 当たりの例 |", "|---|---|---|"]
    for name, v in sorted(((k, v) for k, v in g.items() if k), key=lambda kv: -len(kv[1]["chs"])):
        ex = "・".join(f"{t[:24]} {n // 10_000}万" for n, _, _, t in v["rows"][:3])
        L.append(f"| {name} | {len(v['chs'])}（{'・'.join(sorted(v['chs']))[:60]}） | {ex} |")
    L += ["", "## 家族に入らなかった当たり(目で読む。新しい家族なら FAMILIES に足す)", ""]
    L += [f"- {n:,} ×{x:.1f} {k} | {t}" for n, x, k, t in g[None]["rows"]] if None in g else ["(なし)"]
    return "\n".join(L) + "\n"


def our_titles(root: Path) -> list:
    """うちの回の題(episodes/*/long.py か ep.py の最初の title=)。"""
    out = []
    for d in sorted((root / "episodes").iterdir()):
        for f in ("long.py", "ep.py"):
            p = d / f
            if p.exists():
                m = re.search(r'title="([^"]+)"', p.read_text(encoding="utf-8"))
                if m:
                    out.append((d.name, m.group(1))); break
    return out


def mine(query: str, titles: list) -> list:
    """候補の語の最初の言葉(題材の名前)が題に入っている、うちの回。shortcut: 最初の語だけで見る。言い換えた題は拾えない"""
    ws = [w for w in query.split() if w not in ("なぜ", "理由", "どうして", "何")]
    return [f"{d}「{t}」" for d, t in titles if ws and all(w in t for w in ws[:1])]


def scan(words: Path, out: Path, extra: Path | None = None) -> None:
    import ytch
    import ytpeer
    out.mkdir(parents=True, exist_ok=True)
    rows = ytpeer.collect([l.strip() for l in words.read_text(encoding="utf-8").splitlines() if l.strip()])
    json.dump(rows, open(out / "peer.json", "w", encoding="utf-8"), ensure_ascii=False)
    names = pick_channels(rows)
    if extra:
        names += [l.strip() for l in extra.read_text(encoding="utf-8").splitlines() if l.strip() and l.strip() not in names]
    print("チャンネル", len(names), flush=True)
    json.dump(ytch.channels(names, 3), open(out / "ch.json", "w", encoding="utf-8"), ensure_ascii=False)
    write_report(out)


def write_report(out: Path) -> None:
    """out/ch.json から report.md を作る。FAMILIES を直したら取り直さずにこれだけ回す。"""
    ch = json.loads((out / "ch.json").read_text(encoding="utf-8"))
    hs = hits(ch)
    nv = sum(len([r for r in v["new"] if r.get("d") is not None and 4 <= r["d"] <= 200]) for v in ch.values())
    (out / "report.md").write_text(report(hs, nv, len(ch)), encoding="utf-8")
    print(out / "report.md")


def check(cands: Path, out: Path | None = None) -> None:
    import ytpeer
    titles = our_titles(HERE.parent)
    L = ["| 候補の語 | 先行(直近 3 か月・上位 3 本) | うちの回 |", "|---|---|---|"]
    for q in [l.strip() for l in cands.read_text(encoding="utf-8").splitlines() if l.strip()]:
        rows = ytpeer.collect([q])[:3]
        pre = "<br>".join(f"{r['n'] // 10_000}万 {r['ch'][:12]}「{r['t'][:30]}」" if r["n"] >= 10_000 else f"{r['n']} {r['ch'][:12]}「{r['t'][:30]}」" for r in rows) or "なし"
        L.append(f"| {q} | {pre} | {'・'.join(mine(q, titles)) or 'なし'} |")
        print(L[-1], flush=True)
    text = "\n".join(L) + "\n"
    if out:
        out.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["scan"]:
        scan(Path(a[1]), Path(a[2]), Path(a[3]) if len(a) > 3 else None)
    elif a[:1] == ["report"]:
        write_report(Path(a[1]))
    elif a[:1] == ["check"]:
        check(Path(a[1]), Path(a[2]) if len(a) > 2 else None)
    else:
        print(__doc__)
