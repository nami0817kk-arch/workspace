"""読み違いを防ぐ4段の仕組み（10-10。10/12〜13 の4本で、聞いて分かる誤読が約50か所あった）。

点検の中身は共有ライブラリ libs/yomi（ほかのチャンネルでも使う）。ここは歴史の地層の側：
台本から読む文を並べる・チャンネルだけの一覧（yomi.yaml）を足す・VOICEVOX のカナの控え・check の知らせ。

1. **別の辞書との食い違い**：readings.yaml で置き換えた文を fugashi（UniDic）でも読み、VOICEVOX のカナと突き合わせる。
   長音・助詞の「は／わ」「へ／え」・数字・連濁は同じとみなす。**両方が同じ間違いをした所は拾えない**（UniDic も
   「織田家＝オダカ」「表＝ヒョウ」「方＝ホウ」と読む）ので 2 段目がある。check に「読み：」（!）として出る
2. **読みが割れる語の一覧と型**：家・方・表…（共通）と 斉・都・明…（yomi.yaml）を1語で使い、readings.yaml で決めて
   いない所を一覧に（・）。名字＋家・数字＋石・名前＋の方・表＋の/に/と・都＋助詞 は型にして、VOICEVOX が正しく
   読めていなければ ×（止める）。エンジンが無いときは確かめられないので ×
3. **readings.yaml の巻き込み**：キーがもっと長い語の一部に当たり（「露: つゆ」が「披露」に）、読みが変わるもの（×）。
   check と、readings.yaml を読む所（kana・shorts）の両方で出す
4. **読みの確認の関門**：`reading-ok` が台本と readings.yaml のハッシュを approvals/x.reading.json に控え、`approve` は
   それが無いか合わないと止まる（cli.py。予約・公開済みの回＝posted.json に main がある回は対象外）
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
try:
    import yomi
except ImportError:                                       # pip install -e ../../libs/yomi をしていない手元（モノレポの中）
    sys.path.insert(0, str(ROOT.parent.parent / "libs" / "yomi" / "src"))
    import yomi

from .voice import apply_readings, split_emphasis

EXTRA = ROOT / "yomi.yaml"
KANA_CACHE = ROOT / "work" / "kana_cache.json"
_LEX = None


def lexicon() -> "yomi.Lexicon":
    """共通の一覧＋歴史の地層の一覧（yomi.yaml）。"""
    global _LEX
    if _LEX is None:
        _LEX = yomi.Lexicon.load(EXTRA)
    return _LEX


def strip(text: str) -> str:
    """読まない印（《》）を外す。"""
    return split_emphasis(text)[0]


def spoken(text: str, readings: dict[str, str]) -> str:
    """VOICEVOX に渡す文（tts.speak と同じ）。"""
    return apply_readings(strip(text), readings)


def items(sc) -> list[tuple[str, str]]:
    """読みを確かめる文：本編の全行と、ショートの hook・tease（つむぎの声で読む）。(見出し, 文)。"""
    out = [(f"{l.index + 1}行目", l.text) for l in sc.lines]
    for sid, meta in (getattr(sc, "shorts", {}) or {}).items():
        for k in ("hook", "tease"):
            v = str((meta or {}).get(k) or "").replace("／", "").strip()
            if v:
                out.append((f"ショート {sid} の {k}", v))
        if str((meta or {}).get("tease") or "").strip():
            from .shorts import CTA_SPOKEN
            out.append((f"ショート {sid} の 登録のお願い", CTA_SPOKEN))
    return out


def all_scripts(scripts_dir: Path = ROOT / "scripts", skip=()) -> list[tuple[str, str]]:
    """scripts/ の台本の読む文（skip の台本名は除く）。(「台本名 12行目」, 文)。"""
    from . import script as script_mod
    out = []
    for f in sorted(scripts_dir.glob("*.yaml")):
        if f.stem in skip:
            continue
        out += [(f"{f.stem} {label}", text) for label, text in items(script_mod.load(f))]
    return out


def kana_source(url: str, style_id: int = 0) -> "yomi.VoicevoxKana":
    """VOICEVOX のカナ（同じ文は work/kana_cache.json から）。"""
    return yomi.VoicevoxKana(url, style_id, cache=KANA_CACHE)


def collision_lines(readings: dict[str, str], texts) -> list[str]:
    return yomi.collision_lines(yomi.collisions(readings, texts, strip))


def notes(sc, readings: dict[str, str], src=None) -> tuple[list[str], list[str]]:
    """1本ぶんの読みの点検。(止めるもの, 知らせるもの)。src は kana(文) と available を持つもの（None ならエンジン無し）。"""
    engine = src is not None and src.available
    rep = yomi.review(items(sc), readings, src.kana if engine else None, lexicon(), strip)
    if src is not None and hasattr(src, "save"):
        src.save()
    return rep.lines()


# --- 5. 主要語の読みの照合（12-07）-----------------------------------------------------------
# 題名にも出る「無宿人」を、エンジンが全行「ムシュクジン」と読んだまま予約した（辞典は むしゅくにん）。何十回も出る語ほど
# kana の目視で慣れて素通りするので、主要語だけは辞典の読みを控え（approvals/<台本>.terms.yaml）に書かせ、
# reading-ok がエンジンのカナと機械で突き合わせる（cli.py の terms・cmd_reading_ok）。

TERM_MIN = 5                                              # 語りにこの回数以上出る語は主要語
_KANJI = "[一-鿿々]"


PROPER_MIN = 2                                            # 固有名詞（人名・地名・組織）はこの回数から（仙台の旧名「千代」＝せんだい をチヨ。3回しか出なかった）
# 人名は1回でも主要語（12-11。研究者「深井雅海」＝まさうみ を、出どころの無い readings.yaml の登録のままマサミと読んで予約した。1回しか出なかった）


def _noun_runs(text: str, proper: bool = False, person: bool = False) -> list[str]:
    """名詞が続く所を1語にしたもの（「無宿」＋「人」→「無宿人」）。数字では切る。漢字の接頭辞・接尾辞はつなぐ。
    proper=True は、fugashi が固有名詞と見た語を含むまとまりだけ。person=True は、人名を含むまとまりだけ。"""
    import re
    out, run, prop, end = [], "", False, -1
    for t in yomi.tokens(text):
        noun = (t.pos[0] == "名詞" and t.pos[1] != "数詞") or (
            (t.pos[0] == "接頭辞" or t.pos[:2] == ("接尾辞", "名詞的")) and re.search(_KANJI, t.surface))
        if not (noun and t.start == end):
            out.append((run, prop))
            run, prop = "", False
        if noun:
            run, prop = run + t.surface, prop or (t.pos[1] == "固有名詞" and (not person or t.pos[2] == "人名"))
        end = t.end
    return [r for r, p in out + [(run, prop)] if len(r) > 1 and re.search(_KANJI, r) and (p or not (proper or person))]


def main_terms(sc) -> dict[str, int]:
    """主要語 {語: 語りに出る回数}：題名に出る語と、語りに TERM_MIN 回以上出る語（漢字を含む名詞のまとまり。1字は除く）、
    固有名詞を含むまとまりは PROPER_MIN 回以上、人名を含むまとまりは1回から。"""
    from collections import Counter
    count = Counter(r for line in sc.lines for r in _noun_runs(strip(line.text)))
    proper = {r for line in sc.lines for r in _noun_runs(strip(line.text), True)}
    person = {r for line in sc.lines for r in _noun_runs(strip(line.text), person=True)}
    often = [w for w, n in count.items() if n >= TERM_MIN or (n >= PROPER_MIN and w in proper) or w in person]
    return {w: count[w] for w in dict.fromkeys(_noun_runs(strip(sc.title)) + often)}


def _kana_only(s: str) -> str:
    """区切り・アクセントの記号を外したカタカナ。"""
    import re
    return re.sub("[^ァ-ヶー]", "", yomi.kata(s))


def term_read_ok(kana: str, reading: str, times: int = 1) -> bool:
    """エンジンのカナ（1行ぶん）に、控えの読みが times 回以上入っているか。読みが場面で変わる語は「／」で並べる。
    控えは「トーキョー」「トウキョウ」「トオキョオ」のどれで書いてもよい（エンジンは「トオキョオ」）。"""
    hay = yomi.norm(_kana_only(kana))
    needles = {yomi.norm(_kana_only(r), long) for r in reading.split("／") for long in (False, True)} - {""}
    return sum(hay.count(n) for n in needles) >= times


def name_cut(kana: str, reading: str) -> str:
    """人名の途中で区切って読んでいれば、その区切り方（「サカイウタノ／カミ」）。切れていなければ空。
    控えの「・」（姓と名の間など）での区切りだけを許す。term_read_ok は区切りを外して比べるので、切れていても通る（12-23）。"""
    import re
    hay, cuts = "", set()
    for part in re.split("[／、。？！]", kana):
        hay += yomi.norm(_kana_only(part))
        cuts.add(len(hay))
    for r in reading.split("／"):
        for long in (False, True):
            parts = [yomi.norm(_kana_only(p), long) for p in r.split("・")]
            word, allowed, n = "".join(parts), set(), 0
            for p in parts:
                n += len(p)
                allowed.add(n)
            for m in re.finditer(word, hay) if word else ():
                inner = sorted(c - m.start() for c in cuts if m.start() < c < m.end())
                if set(inner) - allowed:
                    return "／".join(word[a:b] for a, b in zip([0] + inner, inner + [len(word)]))
    return ""


def mixed_singles(sc, readings: dict[str, str], src) -> dict[str, dict[str, list[str]]]:
    """1字の名詞のうち、行によってエンジンの読みが違うもの {字: {読み: [行の見出し]}}（市＝イチ・シ、夜＝ヨル・ヨ）。
    readings.yaml で置き換えた所は、もう字が無いので見えない。"""
    import re
    got: dict[str, dict[str, list[str]]] = {}
    for label, text in items(sc):
        said = spoken(text, readings)
        kana = src.kana(said)
        if kana is None:
            continue
        toks, reads = yomi.segments(said, kana, lexicon())
        for i, r in reads.items():
            t = toks[i]
            joined = (i and toks[i - 1].end == t.start and toks[i - 1].pos[0] in ("名詞", "接頭辞")) or (
                i + 1 < len(toks) and toks[i + 1].start == t.end and toks[i + 1].pos[0] in ("名詞", "接尾辞"))
            if re.fullmatch(_KANJI, t.surface) and t.pos[0] == "名詞" and t.pos[1] != "数詞" and not joined:
                got.setdefault(t.surface, {}).setdefault(yomi.norm(r, True), []).append(label)
    return {w: by for w, by in got.items() if len(by) > 1}


def term_problems(sc, terms: dict, readings: dict[str, str], src=None) -> list[str]:
    """主要語の読みの照合で reading-ok を止める理由。terms は控え {語: {yomi, src}}、src は kana(文) を持つもの。
    見るのは、その語が名詞のまとまりとして出る行（「水替小屋」の中の「小屋」＝ゴヤは「小屋」として見ない）。"""
    from collections import Counter
    if not yomi.available():
        return ["主要語を拾えません（fugashi・unidic-lite が入っていない）"]
    main = main_terms(sc)
    got = {w: {k: str((terms.get(w) or {}).get(k) or "").strip() for k in ("yomi", "src")} for w in main}
    blank = [w for w in main if not got[w]["yomi"] or not got[w]["src"]]
    out = []
    if blank:
        out.append("主要語の読み（yomi）か辞典の名前（src）が控えにありません。terms で一覧を出し、辞典で確かめて "
                   f"approvals/{sc.path.stem if sc.path else 'x'}.terms.yaml に書く：" + "・".join(blank))
    for label, text in items(sc):
        hits = {w: n for w, n in Counter(_noun_runs(strip(text))).items() if w in main and w not in blank}
        if not hits:
            continue
        kana = src.kana(spoken(text, readings)) if src is not None else None
        if kana is None:
            out.append("VOICEVOX に繋がらないので、主要語の読みを確かめられません（エンジンを起動して打ち直す）")
            break
        out += [f"{label}「{w}」は {got[w]['yomi']}（{got[w]['src']}）のはずが、エンジンは {kana}"
                for w, n in hits.items() if not term_read_ok(kana, got[w]["yomi"], n)]
        people = set(_noun_runs(strip(text), person=True))
        out += [f"{label}「{w}」が名前の途中で切れています（{cut}）。readings.yaml で一続きにする。姓と名の間なら、控えの yomi に「・」を入れる"
                for w in hits if w in people and (cut := name_cut(kana, got[w]["yomi"]))]
    for w, by in (mixed_singles(sc, readings, src) if src is not None else {}).items():
        ok = {yomi.norm(_kana_only(r), True) for r in str((terms.get(w) or {}).get("yomi") or "").split("／")}
        if not set(by) <= ok or not str((terms.get(w) or {}).get("src") or "").strip():
            out.append(f"「{w}」の読みが行によって違います（" + "・".join(f"{r}：{'、'.join(rows)}" for r, rows in by.items())
                       + "）。readings.yaml でそろえる。場面で読み分けるなら、控えに両方の読みを「／」で並べて src を書く")
    if src is not None and hasattr(src, "save"):
        src.save()
    return out
