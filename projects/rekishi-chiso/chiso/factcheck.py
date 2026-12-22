"""台本と事実カードの突き合わせ（10-26）。

台本の書き方：
- 一番上に `facts: 伊達政宗_facts_20261026.yaml`（research/ の中の名前か、絶対パス）
- 事実を言う行に、行の上のコメントか行末のコメントで `# fact: masamune-03`（複数は `# fact: masamune-03, masamune-07`）
- カードがまだ無いが「知らない事実」として書いた行は `# fact: ?`（点検で「カードにつながっていない」と出る）

点検（「事実：」で出す。どれも ! 止まりで台本は止めない）：
 ① `# fact: ?` の行・カードに無い ID
 ② つながる事実が「本文を開いた」「出どころ2つ以上」のどちらでもないのに、行が「と伝わる」の言い方になっていない
 ③ 冒頭3分の知らない事実（知らない度が中・高のカード）が7個以上・各1分に2個以上か（docs/story-main.md の「0.」）
カードの YAML も `# fact:` も無い台本（scripts/oichi-story.yaml など）は何もしない。
"""
from __future__ import annotations

import re
import unicodedata
from pathlib import Path

import yaml

from .voice import display_text

CHARS_PER_SEC = 7.0
GAP = 0.6                     # 行のあいだの間（check.pacing と同じ目安）
OPEN_SEC = 180.0
OPEN_MIN = 7
PER_MIN = 2
HEDGES = ("と伝わ", "といわれ", "と言われ", "とされ", "という話", "といいます", "と書かれ", "とあります", "という説", "記録には")
SPEAKERS = ("語り", "聞き", "人物", "二人")
_ITEM = re.compile(r"^(\s*)-\s+(" + "|".join(SPEAKERS) + r")\s*:")
_FACT = re.compile(r"#\s*fact\s*:\s*([^#\n]+)")


def fact_links(text: str) -> dict[int, list[str]]:
    """台本の YAML の文字から {行の番号: [ID]}。sections の中の話者の行（`- 語り:` など）を数える。
    行の上のコメント（行と同じ字下げ）・行末のコメント・行の中のコメント（字下げが深い）を、その行につなぐ。"""
    links: dict[int, list[str]] = {}
    pending: list[str] = []
    cur, cur_indent = -1, -1
    in_sections = False
    n = -1
    for raw in text.splitlines():
        if re.match(r"^sections\s*:", raw):
            in_sections = True
            continue
        if in_sections and re.match(r"^[A-Za-z_]\w*\s*:", raw):
            in_sections = False
        if not in_sections:
            continue
        m = _ITEM.match(raw)
        f = _FACT.search(raw)
        ids = [x.strip() for x in f.group(1).split(",") if x.strip()] if f else []
        if m:
            n += 1
            cur, cur_indent = n, len(m.group(1))
            got = pending + ids
            pending = []
            if got:
                links.setdefault(cur, []).extend(got)
            continue
        if ids:
            indent = len(raw) - len(raw.lstrip())
            is_comment = raw.lstrip().startswith("#")
            if cur >= 0 and (indent > cur_indent or not is_comment):
                links.setdefault(cur, []).extend(ids)       # 行の中のコメント・キーの行末
            else:
                pending += ids                              # 次の行の上のコメント
    return links


def cards_path(text: str, research_dir: Path) -> Path | None:
    m = re.search(r"^facts\s*:\s*[\"']?([^\"'#\n]+?)[\"']?\s*(?:#.*)?$", text, re.M)
    name = m.group(1).strip() if m else ""
    if not name:
        return None
    p = Path(name)
    return p if p.is_absolute() else research_dir / name


def load_cards(path: Path) -> dict[str, dict]:
    data = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    return {str(f["id"]): f for f in data.get("facts", [])}


def starts(script) -> list[float]:
    """行ごとの始まりの秒（字数÷7字／秒＋間の目安）。"""
    t, out = 0.0, []
    for line in script.lines:
        out.append(t)
        t += len(display_text(line.text)) / CHARS_PER_SEC + GAP
    return out


def check(script, text: str, research_dir: Path) -> list[str]:
    links = fact_links(text)
    path = cards_path(text, research_dir)
    if not links and path is None:
        return []
    warns: list[str] = []
    cards: dict[str, dict] = {}
    if path is not None:
        if path.exists():
            cards = load_cards(path)
        else:
            warns.append(f"事実：カードの YAML が見つかりません（{path.name}）。research --cards で作るか、facts: を直す（カードの中身は見ずに数えます）")
    elif links:
        warns.append("事実：`# fact:` はあるが、台本の一番上に facts:（カードの YAML）がありません")
    t0 = starts(script)
    lines = script.lines
    unknown_rows: list[float] = []
    for idx, ids in sorted(links.items()):
        if idx >= len(lines):
            continue
        row = f"{idx + 1}行目"
        line_text = display_text(lines[idx].text)
        for fid in ids:
            if fid == "?":
                warns.append(f"事実：{row} が事実カードにつながっていません（# fact: ?）")
                unknown_rows.append(t0[idx])
                continue
            card = cards.get(fid)
            if card is None:
                if cards:
                    warns.append(f"事実：{row} の {fid} がカードにありません")
                continue
            strong = bool(card.get("opened_body")) or int(card.get("independent", 0)) >= 2
            if not strong and not any(h in line_text for h in HEDGES):
                warns.append(f"事実：{row} の {fid} は本文を開いておらず、独立した出どころは{card.get('independent', 0)}つ。"
                             f"「と伝わります」の言い方にするか、出どころをもう1つ探す")
            if card.get("unknown") in ("中", "高"):
                unknown_rows.append(t0[idx])
    if links:
        opening = [t for t in unknown_rows if t < OPEN_SEC]
        per = [sum(1 for t in opening if m * 60 <= t < (m + 1) * 60) for m in range(3)]
        mark = "" if len(opening) >= OPEN_MIN and all(p >= PER_MIN for p in per) else "足りない："
        warns.append(f"事実：{mark}冒頭3分の知らない事実 {len(opening)}個（目安{OPEN_MIN}個以上）・1分ごと "
                     + "／".join(f"{m}分台 {p}個" for m, p in enumerate(per)) + f"（目安 各{PER_MIN}個以上）")
    return warns


def summary(script, text: str, research_dir: Path) -> list[str]:
    """CLI の fact-check 用：つながりの一覧（行・ID・主張・独立・本文・知らない度）。"""
    links = fact_links(text)
    path = cards_path(text, research_dir)
    cards = load_cards(path) if path and path.exists() else {}
    t0 = starts(script)
    out = []
    for idx, ids in sorted(links.items()):
        for fid in ids:
            c = cards.get(fid, {})
            out.append(f"{int(t0[idx] // 60)}:{int(t0[idx] % 60):02d} {idx + 1}行目 {fid} "
                       f"独立{c.get('independent', '?')} 本文{'○' if c.get('opened_body') else '×'} "
                       f"知らない度{c.get('unknown', '?')} {str(c.get('claim', ''))[:30]}")
    return out


# --- 言い過ぎの照合（12-07）---------------------------------------------------------------
# 予約済みの本編で3日続けて、語りが claim（調べた人のまとめ）や思い込みに合わせて書かれ、原文の引用に無い
# 「いつ・どこで・誰に・様子・言い切り・数字」が足されていた（原文「隔日ニ敷內え入れて」→語り「一昼夜働いた次の日は休み」、
# 原文で数えられる死者は12人→語り「13人」、# fact: の無い行に事実）。全行を原文の引用の隣に並べた用紙を作り（quote_rows・write_sheet）、
# 台本を書いていない人が埋め、quote_problems が通るまで approve させない（cli.py の quote-sheet・quote-ok・quote_ok_problem）。

VERDICTS = ("ok", "つなぎ")
NONE = "なし"
FILL = ("extra", "calc", "verdict")
SHEET_HEAD = """\
# 言い過ぎの照合の用紙（python -m chiso.cli quote-sheet。12-07）。台本を書いていない人が、1行ずつ埋める。
# verdict: ok（text の言っていることが、quotes＝原文の引用だけで言える）
#          つなぎ（事実を言っていない行：問い・つなぎ・まとめ・「もしも」と断った仮定。# fact: のある行には使えない）
#          どちらでもなければ空のまま、台本かカードを直す（事実を言うのに # fact: が無い行もここ）
# extra:   text にあって quotes に無い語（時・場所・相手・向き・様子・数字・言い切り）。無ければ「なし」。
#          claim は調べた人のまとめで、原文ではない。claim にあっても quotes に無ければ extra に書く
# calc:    hint の①③の数字の出どころ（計算式「1614-1600=14」や「原文は十三人」）。④の言い切りは、そう言い切れる原文の言葉を写す
#          （「京都に入った記録が無い」だけなら「一度も入らなかった」とは言えない。語りを弱める）
# 埋めたら python -m chiso.cli quote-ok scripts/x.yaml（台本を直したら quote-sheet を打ち直す。変わっていない行は引き継ぐ）
"""
_NUM = re.compile(r"\d+(?:\.\d+)?")


# 資料より強くなりやすい言い切り（12-23。義輝if 本編の「一度も、京都に入ることはありませんでした」が ok のまま予約された）
_ABSOLUTE = re.compile("一度も|二度と|決して|唯一|必ず|全員|誰も|誰一人|誰ひとり|一人も|ひとりも|一つも|ひとつも|初めて|はじめて|すべて|どこにも|間違いなく")


def _nums(s: str) -> set[str]:
    """文の中の算用数字（全角は半角に、桁区切りのカンマは外す）。"""
    return set(_NUM.findall(re.sub(r"(?<=\d),(?=\d{3})", "", unicodedata.normalize("NFKC", s))))


def quote_rows(script, text: str, cards: dict[str, dict]) -> list[dict]:
    """用紙の行：語りの全行を、つながるカードの原文の引用・まとめ・機械で分かる手がかり（hint）と並べる。"""
    links = fact_links(text)
    rows = []
    for i, line in enumerate(script.lines):
        body = display_text(line.text)
        ids = links.get(i, [])
        linked = [(fid, cards.get(fid)) for fid in ids]
        quotes = [str(s["quote"]) for _, c in linked if c for s in c.get("sources") or [] if s.get("quote")]
        claim = "／".join(str(c.get("claim", "")) for _, c in linked if c)
        hint = []
        if ids:
            lone = sorted(_nums(body) - _nums(" ".join(quotes) + " " + claim), key=float)
            if lone:
                hint.append("①引用にもまとめにも無い数字：" + "・".join(lone))
            bare = [fid for fid, c in linked if not c or not any(s.get("quote") for s in c.get("sources") or [])]
            strong = [w for w in dict.fromkeys(_ABSOLUTE.findall(body)) if w not in " ".join(quotes)]
            if strong:
                hint.append("④引用に無い言い切り：" + "・".join(strong))
            if bare:
                hint.append("②原文の引用が無いカード：" + "・".join(bare))
        elif _nums(body) or "年" in body:
            hint.append("③# fact: が無いのに数字・年がある")
        rows.append({"n": i + 1, "text": body, "facts": ids, "quotes": quotes, "claim": claim, "hint": hint,
                     "extra": "", "calc": "", "verdict": ""})
    return rows


def _row_key(r: dict) -> str:
    # 行の番号は見ない：1行足しただけで、後ろの全行が埋め直しにならないように
    return repr((r.get("text"), r.get("facts"), r.get("quotes")))


def sheet_rows(path: Path) -> list[dict]:
    data = yaml.safe_load(path.read_text(encoding="utf-8")) if path.exists() else None
    rows = (data or {}).get("lines") if isinstance(data, dict) else None
    return [r if isinstance(r, dict) else {} for r in rows or []]


def write_sheet(path: Path, rows: list[dict]) -> int:
    """用紙を書く。前の用紙で text・facts・quotes が同じ行の extra・calc・verdict は引き継ぐ。引き継いだ行の数を返す。"""
    old = {_row_key(r): r for r in sheet_rows(path)}
    kept = 0
    for r in rows:
        o = old.get(_row_key(r))
        if o and any(str(o.get(k) or "").strip() for k in FILL):
            r.update({k: str(o.get(k) or "") for k in FILL})
            kept += 1
    path.write_text(SHEET_HEAD + yaml.safe_dump({"lines": rows}, allow_unicode=True, sort_keys=False, width=1000),
                    encoding="utf-8")
    return kept


def quote_problems(rows: list[dict], filled: list[dict]) -> list[str]:
    """埋めた用紙（filled）で approve に進めない理由。rows は今の台本とカードから作った行（hint はこちらを信じる）。"""
    out = []
    if len(filled) != len(rows):
        out.append(f"用紙は{len(filled)}行、今の台本は{len(rows)}行です。quote-sheet を打ち直してください")
    for r, f in zip(rows, filled):
        row = f"{r['n']}行目"
        if any(f.get(k) != r[k] for k in ("n", "text", "facts", "quotes")):
            out.append(f"{row}：用紙が今の台本・カードと合いません（quote-sheet を打ち直して、この行を埋める）")
            continue
        extra, calc, verdict = (str(f.get(k) or "").strip() for k in FILL)
        why = []
        if verdict not in VERDICTS:
            why.append(f"verdict が ok・つなぎ のどちらでもない（{verdict or '空'}）")
        elif verdict == "つなぎ" and r["facts"]:
            why.append("# fact: のある行は つなぎ にできない")
        elif verdict == "ok" and not r["facts"]:
            why.append("# fact: の無い行は ok にできない（事実を言うなら # fact: を付ける。言わないなら つなぎ）")
        elif verdict == "ok" and extra != NONE:
            why.append(f"原文の引用に無い語がある（extra: {extra or '空'}）。語りを引用に合わせるか、引用をカードに足す")
        if any(h[0] in "①③" for h in r["hint"]) and not calc:
            why.append("数字の出どころ（calc）が空：" + "／".join(h for h in r["hint"] if h[0] in "①③"))
        if any(h[0] == "④" for h in r["hint"]) and not calc:
            why.append("言い切れる原文の言葉（calc）が空：" + "／".join(h for h in r["hint"] if h[0] == "④") + "。無ければ語りを弱める")
        if any(h[0] == "②" for h in r["hint"]) and not any(h in r["text"] for h in HEDGES):
            why.append("／".join(h for h in r["hint"] if h[0] == "②") + "。「と伝わります」の言い方にするか、原文の引用をカードに足す")
        if why:
            out.append(f"{row}：" + "。".join(why) + f"｜{r['text'][:40]}")
    return out


# --- 参考文献の照合（12-07）---------------------------------------------------------------
# 予約済みの本編の参考文献（look の references:）が、台本・事実カードと食い違っていた：著者の取り違え（佐藤憲一←佐藤貴浩）・
# 題と年の違う別の本・使っていない館が載り、使った館が抜けていた。references の1件ずつを、台本の # fact: でつながるカードの
# 出どころ（sources の who と title）と突き合わせる（cli.py の look_checks。story-main の一覧に出し、--build は × で止まる）。
# 載せたい資料がカードに無いなら、カードに足して # fact: でつなぐ（逃げ道は作らない）。

def _core(entry: str) -> str:
    """丸括弧の中（年・掲載誌・巻の内訳）を外した件。"""
    return re.sub(r"[（(][^（）()]*[）)]", "", entry)


def _flat(s: str) -> str:
    """かぎ括弧・空白の違いを無視して比べる形。"""
    return re.sub(r"[\s『』「」〔〕\[\]［］]", "", s)


def _ref_entries(row: str) -> list[str]:
    """references の1行を、括弧の外の「・」で1件ずつに切る。巻・号だけのかけら（「15」「下巻」）は前の件の続きなので見ない。"""
    out, cur, depth = [], "", 0
    for ch in row:
        depth += (ch in "（(『「〔") - (ch in "）)』」〕")
        if ch == "・" and depth <= 0:
            out.append(cur)
            cur = ""
        else:
            cur += ch
    return [e.strip() for e in out + [cur] if re.sub(r"[\d\s第巻号編之上中下〜、]|ほか", "", _core(e))]


def _who_names(who: str) -> list[str]:
    """who に出る名前（「勝安房（海舟）編・大蔵省」→ 勝安房・海舟・大蔵省）。先頭が著者。"""
    names = [re.sub(r"(の?編纂.*|原著|編|著|訳|序|刊|ほか.*)$", "", p) for p in re.split(r"[\s（）()／/・、,：:]+", who)]
    return [n for n in names if len(n) >= 2 and not n[0].isdigit()]


def _title_head(title: str, names: list[str]) -> str:
    """題の先頭のまとまり（10字まで）。「『貞山公治家記録』天正18年6月9日条」→ 貞山公治家記録。頭に著者名があれば外す。"""
    t = title.strip()
    for n in names:
        if t.startswith(n):
            t = t[len(n):]
    head = _flat(re.split(r"[\s（）()『』「」〔〕\[［:：―]", t.lstrip("『「〔（([［ 　"), maxsplit=1)[0])[:10]
    return head if len(head) >= 2 else ""


def reference_problems(refs: list, text: str, cards: dict[str, dict]) -> tuple[list[str], list[str]]:
    """(止めるもの, 知らせるもの)。止める＝references の件が、台本で使ったカードのどの出どころとも合わない。
    著者と題の両方が書いてある件（佐藤憲一「…」）は、同じ出どころの著者と題の両方。片方だけの件（『日本外史』・仙台市博物館）は、その片方。
    著者＝who に出る名前が件に入るか、件の著者が who・title に入る。題＝title の先頭が件に入るか、件の題（10字まで）が title に入る。
    知らせる＝台本で使った出どころのうち、references のどの件にも著者・題が掛からないもの（抜け）。"""
    used = {fid for ids in fact_links(text).values() for fid in ids}
    srcs = []                                                # (使ったか, who, title, 名前の並び, 題の先頭)
    for fid, card in cards.items():
        for s in card.get("sources") or []:
            who, title = str(s.get("who") or ""), str(s.get("title") or "")
            names = _who_names(who)
            srcs.append((fid in used, who, title, names, _title_head(title, names)))
    errors, touched = [], set()
    for i, row in enumerate(refs, 1):
        for entry in _ref_entries(str(row)):
            flat, core = _flat(entry), _core(entry)
            m = re.search("[『「〔]([^』」〕]*)", core)
            e_who = _flat(core[:m.start()] if m else core)   # 件の著者（題の前。題の無い件は全体）
            e_title = _flat(m.group(1))[:10] if m else ""    # 件の題
            hits = []
            for k, (u, who, title, names, head) in enumerate(srcs):
                named = any(n in flat for n in names)
                a = named or (len(e_who) >= 3 and e_who in _flat(who + "／" + title))
                t = bool(head and head in flat) or (len(e_title) >= 3 and e_title in _flat(title))
                hits.append((u, who, title, a, t))
                if u and (named or t):                       # 抜けは厳しめに見る（「福島県」で「福島県立博物館」を載せたことにしない）
                    touched.add(k)
            both = bool(m and e_who)                         # 著者と題の両方が書いてある件
            if any(u and ((a and t) if both else (a or t)) for u, _, _, a, t in hits):
                continue
            near = list(dict.fromkeys(f"{who}『{title[:24]}』{'' if u else '（台本の # fact: でつながっていない）'}"
                                      for u, who, title, a, t in hits if a or t))[:3]
            errors.append(f"参考文献：{i}行目の「{entry}」が、台本で使った事実カードの出どころ（著者と題）と合いません。"
                          + ("近いカード：" + "／".join(near) if near else "カードに無い資料です")
                          + "。カードに合わせて直すか、外す（載せるなら、カードに足して # fact: でつなぐ）")
    missing = list(dict.fromkeys((names[0] if names else head) for k, (u, who, title, names, head) in enumerate(srcs)
                                 if u and k not in touched and (names or head)))
    warns = [f"参考文献：台本で使ったのに references に出ない出どころ {len(missing)}件：" + "・".join(missing)] if missing else []
    return errors, warns
