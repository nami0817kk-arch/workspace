"""承認の前の2つの関門（12-07。chiso/factcheck.py の言い過ぎの照合・chiso/reading.py の主要語の読み・cli の quote-sheet／quote-ok／terms）。

予約済みの本編で、同じ種類の誤りが3日続けて後から見つかった：
A 言い過ぎ：原文「隔日ニ敷內え入れて」→語り「一昼夜働いた次の日は休み」、原文で数えられる死者は12人→語り「13人」、# fact: の無い行に事実
B 主要語の誤読：題名にも出る「無宿人」をエンジンが全行「ムシュクジン」と読んだ（辞典は むしゅくにん）
"""
import json

import pytest
import yaml

from chiso import cli, factcheck, reading, script
from chiso.reading import yomi

needs_fugashi = pytest.mark.skipif(not yomi.available(), reason="fugashi・unidic-lite が入っていない")

SCRIPT = """facts: cards.yaml
{head}title: 無宿人の墓
sections:
  - title: 一
    lines:
      - 語り: 無宿は、1日おきに坑道へ入りました。   # fact: a-1
      - 語り: 道中で13人が病死しました。   # fact: a-1
      - 語り: では、なぜでしょうか。
      - 語り: 1778年のことです。
      - 語り: 墓には28人の名があります。   # fact: a-2
      - 語り: 墓には28人の名があると伝わります。   # fact: a-2
"""
CARDS = """facts:
- id: a-1
  claim: 10日ほど休ませてから、1日おきに坑内に入れた
  sources:
  - quote: 日數十日計休息なさしめ夫より隔日ニ敷內え入れて
- id: a-2
  claim: 墓に28人の名
  sources:
  - title: 案内（引用なし）
"""


def _root(tmp_path, monkeypatch, posted=(), head=""):
    """手元の代わりの置き場：scripts/x.yaml・research/cards.yaml・config.yaml（research は assets_dir の隣）。"""
    for d in ("scripts", "approvals", "research"):
        (tmp_path / d).mkdir()
    (tmp_path / "config.yaml").write_text("assets_dir: assets\n", encoding="utf-8")
    (tmp_path / "readings.yaml").write_text("露: つゆ\n", encoding="utf-8")
    (tmp_path / "posted.json").write_text(json.dumps([{"key": k} for k in posted]), encoding="utf-8")
    (tmp_path / "research" / "cards.yaml").write_text(CARDS, encoding="utf-8")
    f = tmp_path / "scripts" / "x.yaml"
    f.write_text(SCRIPT.format(head=head), encoding="utf-8")
    monkeypatch.setattr(cli, "ROOT", tmp_path)
    monkeypatch.delenv("CHISO_ASSETS", raising=False)
    return f


def _rows(f, tmp_path):
    return factcheck.quote_rows(script.load(f), f.read_text(encoding="utf-8"),
                                factcheck.load_cards(tmp_path / "research" / "cards.yaml"))


FILLED = [("なし", "", "ok"), ("なし", "原文に13人は無い→直す", "ok"), ("", "", "つなぎ"), ("", "前の行の年", "つなぎ"),
          ("なし", "", "ok"), ("なし", "", "ok")]


def _fill(rows, values=FILLED):
    return [{**r, "extra": e, "calc": c, "verdict": v} for r, (e, c, v) in zip(rows, values)]


# --- 1. 言い過ぎの照合 -------------------------------------------------------------------

def test_sheet_rows_carry_quotes_and_hints(tmp_path, monkeypatch):
    rows = _rows(_root(tmp_path, monkeypatch), tmp_path)
    assert [r["n"] for r in rows] == [1, 2, 3, 4, 5, 6]
    assert rows[0]["facts"] == ["a-1"] and rows[0]["quotes"] == ["日數十日計休息なさしめ夫より隔日ニ敷內え入れて"]
    assert rows[0]["hint"] == []                                   # 「1」は claim にある。言い過ぎは人が extra で拾う
    assert rows[1]["hint"] == ["①引用にもまとめにも無い数字：13"]
    assert rows[2]["hint"] == [] and rows[2]["facts"] == []
    assert rows[3]["hint"] == ["③# fact: が無いのに数字・年がある"]
    assert rows[4]["hint"] == ["②原文の引用が無いカード：a-2"] and rows[4]["quotes"] == []
    assert all(r["extra"] == r["calc"] == r["verdict"] == "" for r in rows)


def test_quote_problems_each_reason(tmp_path, monkeypatch):
    rows = _rows(_root(tmp_path, monkeypatch), tmp_path)
    bad = factcheck.quote_problems(rows, _fill(rows))
    assert len(bad) == 1 and bad[0].startswith("5行目：②原文の引用が無いカード：a-2")   # 引用の無いカードを言い切っている（6行目は「と伝わります」）

    def one(i, e, c, v):
        vals = list(FILLED)
        vals[i] = (e, c, v)
        return "\n".join(x for x in factcheck.quote_problems(rows, _fill(rows, vals)) if x.startswith(f"{i + 1}行目"))

    assert "verdict が ok・つなぎ のどちらでもない（空）" in one(0, "なし", "", "")
    assert "どちらでもない（たぶん）" in one(0, "なし", "", "たぶん")
    assert "# fact: のある行は つなぎ にできない" in one(0, "", "", "つなぎ")
    assert "原文の引用に無い語がある（extra: 次の日は休み）" in one(0, "次の日は休み", "", "ok")
    assert "原文の引用に無い語がある（extra: 空）" in one(0, "", "", "ok")
    assert "数字の出どころ（calc）が空：①" in one(1, "なし", "", "ok")
    assert "数字の出どころ（calc）が空：③" in one(3, "", "", "つなぎ")
    assert "# fact: の無い行は ok にできない" in one(2, "なし", "", "ok")       # # fact: の無い行に事実（「元就の孫」）
    assert one(2, "", "", "つなぎ") == ""


def test_quote_problems_when_sheet_is_stale(tmp_path, monkeypatch):
    rows = _rows(_root(tmp_path, monkeypatch), tmp_path)
    filled = _fill(rows)
    filled[0] = {**filled[0], "text": "前の文"}
    assert any(b.startswith("1行目：用紙が今の台本・カードと合いません") for b in factcheck.quote_problems(rows, filled))
    assert "用紙は5行、今の台本は6行" in factcheck.quote_problems(rows, _fill(rows)[:5])[0]


def test_write_sheet_keeps_filled_rows_even_when_a_line_is_added(tmp_path, monkeypatch):
    f = _root(tmp_path, monkeypatch)
    sheet = tmp_path / "research" / "x_quotes.yaml"
    assert factcheck.write_sheet(sheet, _rows(f, tmp_path)) == 0
    assert sheet.read_text(encoding="utf-8").startswith("# 言い過ぎの照合の用紙")
    sheet.write_text(yaml.safe_dump({"lines": _fill(_rows(f, tmp_path))}, allow_unicode=True), encoding="utf-8")
    f.write_text(f.read_text(encoding="utf-8").replace("      - 語り: 無宿は、", "      - 語り: はじめに。\n      - 語り: 無宿は、")
                 .replace("道中で13人", "道中で12人"), encoding="utf-8")
    rows = _rows(f, tmp_path)
    assert factcheck.write_sheet(sheet, rows) == 5                 # 足した行と直した行だけ埋め直し
    got = factcheck.sheet_rows(sheet)
    assert [r["verdict"] for r in got] == ["", "ok", "", "つなぎ", "つなぎ", "ok", "ok"]
    assert got[1]["n"] == 2 and got[1]["extra"] == "なし"


def test_approve_needs_quote_ok(tmp_path, monkeypatch, capsys):
    f = _root(tmp_path, monkeypatch)
    assert cli.main(["reading-ok", str(f)]) == 0                   # story: true でないので主要語は見ない
    assert cli.main(["approve", str(f)]) == 2
    assert "言い過ぎの照合の控えがありません" in capsys.readouterr().out
    assert cli.main(["quote-ok", str(f)]) == 2                     # 用紙が無い
    assert cli.main(["quote-sheet", str(f)]) == 0
    sheet = tmp_path / "research" / "x_quotes.yaml"
    assert cli.main(["quote-ok", str(f)]) == 2                     # 埋めていない
    assert "言い過ぎの照合：6件" in capsys.readouterr().out
    vals = list(FILLED)
    vals[4] = ("なし", "", "ok")
    rows = _fill(factcheck.sheet_rows(sheet), vals)
    sheet.write_text(yaml.safe_dump({"lines": rows}, allow_unicode=True), encoding="utf-8")
    assert cli.main(["quote-ok", str(f)]) == 2                     # 5行目：引用の無いカードを言い切り
    assert not (tmp_path / "approvals" / "x.quotes.json").exists()
    f.write_text(f.read_text(encoding="utf-8").replace("      - 語り: 墓には28人の名があります。   # fact: a-2\n", ""), encoding="utf-8")
    assert cli.main(["reading-ok", str(f)]) == 0
    assert cli.main(["quote-sheet", str(f)]) == 0                  # 埋めた行は引き継ぐ
    assert cli.main(["quote-ok", str(f)]) == 0
    assert cli.quote_ok_problem(f) is None
    assert cli.main(["approve", str(f)]) == 0 and cli.is_approved(f)

    (tmp_path / "research" / "cards.yaml").write_text(CARDS + "# 変えた\n", encoding="utf-8")
    assert "事実カードが変わって" in cli.quote_ok_problem(f)
    assert cli.is_approved(f)                                      # 承認済みで台本を変えていなければ build は通る
    (tmp_path / "research" / "cards.yaml").write_text(CARDS, encoding="utf-8")
    f.write_text(f.read_text(encoding="utf-8").replace("なぜでしょうか", "どうしてでしょうか"), encoding="utf-8")
    assert "台本が変わって" in cli.quote_ok_problem(f)


def test_quote_gate_skips_scripts_without_facts_and_posted(tmp_path, monkeypatch):
    f = _root(tmp_path, monkeypatch, posted=["x:main"])
    assert cli.quote_ok_problem(f) is None                         # 予約・公開済み
    (tmp_path / "posted.json").write_text("[]", encoding="utf-8")
    assert cli.quote_ok_problem(f) is not None
    f.write_text(f.read_text(encoding="utf-8").replace("facts: cards.yaml\n", "# facts: はまだ無い\n"), encoding="utf-8")
    (tmp_path / "config.yaml").unlink()                            # facts: の無い台本は config も読まない
    assert cli.quote_ok_problem(f) is None
    assert cli.main(["quote-sheet", str(f), "--research", str(tmp_path / "research")]) == 0
    assert not (tmp_path / "research" / "x_quotes.yaml").exists()


# --- 2. 主要語の読みの照合 ----------------------------------------------------------------

class _Kana:
    available = True

    def __init__(self, table):
        self.table = table

    def kana(self, text):
        return self.table.get(text)

    def save(self):
        pass


TERMS = {"無宿人": {"yomi": "ムシュクニン", "src": "コトバンク"}, "幕府": {"yomi": "ばくふ", "src": "コトバンク"}}
ENGINE = {"無宿人は罪人ではありません。": "ムシュクジンワ／ザイニンデワ／アリマセン",
          "無宿ニンは罪人ではありません。": "ムシュクニンワ／ザイニンデワ／アリマセン",
          "幕府は幕府です。": "バクフワ／バクフデス"}


def _story(tmp_path, lines=("無宿人は《罪人》ではありません。",) + ("幕府は幕府です。",) * 3):
    f = tmp_path / "s.yaml"
    f.write_text("story: true\ntitle: 無宿人の話\nsections:\n  - title: 一\n    lines:\n"
                 + "".join(f"      - 語り: {t}\n" for t in lines), encoding="utf-8")
    return script.load(f)


def test_term_read_ok_compares_normalized_kana():
    assert not reading.term_read_ok("サドキンザンノ／ムシュクジンワ", "ムシュクニン")
    assert reading.term_read_ok("サドキンザンノ／ムシュ'ク／ニンワ、", "むしゅくにん")       # 区切り・記号・ひらがな
    assert reading.term_read_ok("トオキョオエ", "トウキョウ") and reading.term_read_ok("トオキョオエ", "トーキョー")
    assert reading.term_read_ok("イノウエワ", "イノウエ")
    assert reading.term_read_ok("バクフワ／バクフデス", "バクフ", 2) and not reading.term_read_ok("バクフワ／マクフデス", "バクフ", 2)
    assert reading.term_read_ok("ニッポンノ／ニホンワ", "ニホン／ニッポン", 2)                 # 場面で変わる読みは並べる
    assert not reading.term_read_ok("ムシュクジン", "")


@needs_fugashi
def test_main_terms_are_title_words_and_frequent_nouns(tmp_path):
    terms = reading.main_terms(_story(tmp_path))
    assert terms == {"無宿人": 1, "幕府": 6}                         # 題名の語（名詞＋漢字の接尾辞を1語に）・5回以上の語
    assert "罪人" not in terms and "話" not in terms                 # 1回だけの語・1字の語
    assert reading._noun_runs("1778年、佐渡奉行所の水替小屋で、無宿人たちは1日おきに") == ["佐渡奉行所", "水替小屋", "無宿人"]


@needs_fugashi
def test_term_problems_stop_the_engine_misreading(tmp_path):
    sc = _story(tmp_path)
    assert reading.term_problems(sc, TERMS, {"無宿人": "無宿ニン"}, _Kana(ENGINE)) == []
    bad = reading.term_problems(sc, TERMS, {}, _Kana(ENGINE))       # readings.yaml に「無宿人」が無いと ムシュクジン
    assert bad == ["1行目「無宿人」は ムシュクニン（コトバンク）のはずが、エンジンは ムシュクジンワ／ザイニンデワ／アリマセン"]
    blank = reading.term_problems(sc, {"無宿人": {"yomi": "ムシュクニン", "src": ""}}, {"無宿人": "無宿ニン"}, _Kana(ENGINE))
    assert len(blank) == 1 and blank[0].endswith("s.terms.yaml に書く：無宿人・幕府")
    assert "繋がらない" in reading.term_problems(sc, TERMS, {}, _Kana({}))[0]
    assert "繋がらない" in reading.term_problems(sc, TERMS, {}, None)[0]


def test_name_cut_allows_only_the_marked_break():
    """「厚見角之丞」を アツミカクノ／ジョオ と切ったまま予約した（12-23）。姓と名の間は「・」で許す。"""
    assert reading.name_cut("アツミカクノ／ジョオ", "アツミ・カクノジョウ") == "アツミカクノ／ジョオ"
    assert reading.name_cut("ササキ／スケサブロオト", "ササキ・スケサブロウ") == ""
    assert reading.name_cut("ササキ／スケサブロオト", "ササキスケサブロウ") == "ササキ／スケサブロオ"   # 「・」が無ければ止める
    assert reading.name_cut("ワ、ヨシ、テルワ", "ヨシテル") == "ヨシ／テル"                           # 読点の間も切れ目
    assert reading.name_cut("ソシテ／ヨシテルワ", "ヨシテル／ギキ") == ""


@needs_fugashi
def test_term_problems_stop_cut_names_and_mixed_single_kanji(tmp_path):
    sc = _story(tmp_path, ("義輝は強い。", "夜に出た。", "夜に着く。"))
    kana = {"義輝は強い。": "ヨシ／テルワ／ツヨイ", "夜に出た。": "ヨルニ／デタ", "夜に着く。": "ヨニ／ツク"}
    terms = {w: {"yomi": "ムシュクニン", "src": "辞典"} for w in ("無宿人",)} | {"義輝": {"yomi": "ヨシテル", "src": "辞典"}}
    bad = reading.term_problems(sc, terms, {}, _Kana(kana))
    assert len(bad) == 2 and "名前の途中で切れています（ヨシ／テル）" in bad[0]
    assert "「夜」の読みが行によって違います（ヨル：2行目・ヨ：3行目）" in bad[1]
    fixed = {**kana, "義輝は強い。": "ヨシテルワ／ツヨイ"}
    assert reading.term_problems(sc, terms | {"夜": {"yomi": "ヨル／ヨ", "src": "辞典"}}, {}, _Kana(fixed)) == []


def test_strong_words_missing_from_the_quote_need_evidence():
    """「一度も、京都に入ることはありませんでした」が、原文より強いまま ok で通った（12-23）。"""
    class L:
        text = "一度も、京都に入ることはありませんでした。"
    class S:
        lines = [L]
    text = "sections:\n  - lines:\n      - 語り: 一度も、京都に入ることはありませんでした。  # fact: a-1\n"
    row = factcheck.quote_rows(S, text, {"a-1": {"claim": "", "sources": [{"quote": "上洛せずして病死"}]}})[0]
    assert row["hint"] == ["④引用に無い言い切り：一度も"]
    ok = {**row, "extra": "なし", "verdict": "ok"}
    assert "言い切れる原文の言葉（calc）が空" in factcheck.quote_problems([row], [ok])[0]
    assert factcheck.quote_problems([row], [{**ok, "calc": "上洛せずして病死"}]) == []


@needs_fugashi
def test_reading_ok_checks_main_terms_only_for_unposted_story(tmp_path, monkeypatch, capsys):
    f = _root(tmp_path, monkeypatch, head="story: true\n")
    monkeypatch.setattr(cli, "load_config", lambda: {})
    monkeypatch.setattr(cli, "kana_source", lambda config: _Kana({}))
    assert cli.main(["reading-ok", str(f)]) == 2
    assert "控えにありません" in capsys.readouterr().out and not (tmp_path / "approvals" / "x.reading.json").exists()
    assert cli.main(["terms", str(f)]) == 0                        # 空のひな形を書く。すでにある語は残す
    terms = yaml.safe_load((tmp_path / "approvals" / "x.terms.yaml").read_text(encoding="utf-8"))
    assert terms == {"無宿人": {"yomi": "", "src": ""}}
    (tmp_path / "approvals" / "x.terms.yaml").write_text("無宿人: {yomi: ムシュクニン, src: コトバンク}\n", encoding="utf-8")
    assert cli.main(["terms", str(f)]) == 0
    assert cli.load_terms(f) == {"無宿人": {"yomi": "ムシュクニン", "src": "コトバンク"}}
    assert cli.main(["reading-ok", str(f)]) == 0                   # 題名の語が語りに出ないので、突き合わせる行は無い
    (tmp_path / "approvals" / "x.terms.yaml").unlink()
    (tmp_path / "posted.json").write_text(json.dumps([{"key": "x:main"}]), encoding="utf-8")
    assert cli.main(["reading-ok", str(f)]) == 0                   # 予約・公開済みは見ない


@needs_fugashi
def test_main_terms_take_proper_nouns_from_two_uses(tmp_path):
    """仙台の旧名「千代」（せんだい）をチヨと読んだ。3回しか出ず、5回以上の主要語に入らなかった（12-07）。"""
    terms = reading.main_terms(_story(tmp_path, ("政宗は千代に入りました。", "千代は川のそばです。", "手紙を書き、手紙を送りました。")))
    assert terms["千代"] == 2                                        # 固有名詞は2回から
    assert "手紙" not in terms                                       # ふつうの名詞の2回は入らない
    assert terms["政宗"] == 1                                        # 人名は1回から（12-11 深井雅海＝まさうみ をマサミ）
    assert reading._noun_runs("千代の町と手紙", proper=True) == ["千代"]
    assert reading._noun_runs("歴史学者の深井雅海さんは、江戸城の本に", person=True) == ["深井雅海"]


# --- 3. 参考文献の照合 -------------------------------------------------------------------
# 伊達if の本編で、著者の取り違え（佐藤憲一←佐藤貴浩）・題と年の違う別の本・使っていない館が載り、使った館が抜けていた

REF_SCRIPT = """sections:
  - title: 一
    lines:
      - 語り: 一。   # fact: r-1, r-2
      - 語り: 二。   # fact: r-3, r-4, r-5, r-6
"""
REF_CARDS = {
    "r-1": {"sources": [{"who": "佐藤貴浩", "title": "伊達政宗の小田原参陣と浅野長吉（文書館紀要26）"}]},
    "r-2": {"sources": [{"who": "長谷川成一", "title": "天正十八年の奥羽仕置と北奥・蝦夷島（『北奥地域史の研究』名著出版）"}]},
    "r-3": {"sources": [{"who": "仙台藩の編纂（1703年完成）", "title": "『貞山公治家記録』天正18年6月9日条"},
                        {"who": "勝安房（海舟）編・大蔵省", "title": "吹塵録 余録（第九冊）"}]},
    "r-4": {"sources": [{"who": "仙台市博物館", "title": "主な収蔵品 11 伊達政宗に関する資料(2)"},
                        {"who": "福島県立博物館ほか連携館", "title": "奥羽再仕置430年記念プロジェクト 関連略年表"}]},
    "r-5": {"sources": [{"who": "寺島隆史（解説）", "title": "年次不詳3月25日 真田昌幸書状／上田市立博物館『真田氏史料集』"},
                        {"who": "佐渡郡教育会 編", "title": "佐渡年代記 中巻（安永七戊戌年の条）"}]},
    "r-6": {"sources": [{"who": "佐藤憲一／最上義光歴史館", "title": "続・伊達政宗毒殺未遂事件の真相"}]},
    "r-9": {"sources": [{"who": "石巻市教育委員会", "title": "歴史フォーラム（チラシ）"}]},      # 台本でつないでいないカード
}


def _refs(*rows):
    return factcheck.reference_problems(list(rows), REF_SCRIPT, REF_CARDS)


def test_references_must_match_a_used_card_source():
    good = ["佐藤貴浩「伊達政宗の小田原参陣」ほか（『埼玉県立文書館紀要』2013）・『貞山公治家記録』（1703）・勝海舟 編『吹塵録』余録",
            "仙台市博物館（収蔵品の解説・伊達政宗の手紙）・上田市立博物館『真田氏史料集』（1983）・『佐渡年代記』中巻・下巻（佐渡郡教育会、1935〜1938）",
            "長谷川成一（1988）・福島県立博物館・佐藤憲一「続・伊達政宗毒殺未遂事件の真相」"]
    assert _refs(*good) == ([], [])
    errors, _ = _refs("佐藤憲一「伊達政宗の小田原参陣」ほか（2013）・長谷川成一『近世国家と東北大名』（1998）ほか",
                      "仙台市博物館・石巻市博物館・石巻市教育委員会・『名将言行録』")
    assert [e.split("」が、")[0] for e in errors] == [
        "参考文献：1行目の「佐藤憲一「伊達政宗の小田原参陣」ほか（2013）",       # 著者の取り違え（題は佐藤貴浩のカード）
        "参考文献：1行目の「長谷川成一『近世国家と東北大名』（1998）ほか",       # 題の違う別の本
        "参考文献：2行目の「石巻市博物館", "参考文献：2行目の「石巻市教育委員会",  # カードに無い館・台本で使っていないカードの館
        "参考文献：2行目の「『名将言行録』"]
    assert "近いカード：佐藤貴浩『伊達政宗の小田原参陣" in errors[0] and "カードに無い資料です" in errors[2]
    assert "石巻市教育委員会『歴史フォーラム（チラシ）』（台本の # fact: でつながっていない）" in errors[3]


def test_references_report_used_sources_that_are_not_listed():
    errors, warns = _refs("佐藤貴浩「伊達政宗の小田原参陣」・仙台市博物館・福島県")   # 「福島県」は福島県立博物館のカードで通るが、載せたことにはしない
    assert errors == []
    assert warns == ["参考文献：台本で使ったのに references に出ない出どころ 7件：長谷川成一・仙台藩・勝安房・福島県立博物館・寺島隆史・佐渡郡教育会・佐藤憲一"]


# --- 4. 絵の点検表 ----------------------------------------------------------------------
# 1590年の小田原城が白い五重天守・6月の茶の湯に炉・夏の雪。手伝いに見させる決まりは、抜けても止まらなかった

def test_image_problems_need_a_verdict_for_the_current_file(tmp_path):
    a, b = tmp_path / "S01.jpg", tmp_path / "S02.jpg"
    a.write_bytes(b"one")
    b.write_bytes(b"two")
    used = {"S01.jpg": {"path": a}, "S02.jpg": {"path": b}, "S03.jpg": {"path": tmp_path / "S03.jpg"}}
    ok = {"when": "1590年6月・小田原", "seen": "石垣の無い土塁の城", "season": "なし", "feet": "写っていない", "verdict": "ok"}
    table = {"S01.jpg": {**ok, "sha256": cli._image_sha(a)}, "S02.jpg": {**ok, "sha256": cli._image_sha(b)}}
    assert cli.image_problems(used, table) == ["S03.jpg（絵のファイルが無い）"]
    del used["S03.jpg"]
    assert cli.image_problems(used, table) == []
    assert cli.image_problems(used, {"S01.jpg": table["S01.jpg"]}) == ["S02.jpg（表に無い）"]
    for change, why in (({"verdict": "ng"}, "verdict が ok でない：ng"), ({"verdict": ""}, "verdict が ok でない：空"),
                        ({"seen": ""}, "when か seen が空"), ({"when": " "}, "when か seen が空"),
                        ({"season": ""}, "season が 春・夏・秋・冬・なし のどれでもない：空"),
                        ({"season": "春"}, "絵は春、when は季節が書かれていない"),        # 12-23 秋冬の行に桜の町
                        ({"season": "春", "when": "1612年8月（秋）・駿府"}, "絵は春、when は秋"),
                        ({"feet": "草履"}, "feet が 屋外・素足か足袋・写っていない のどれでもない：草履")):
        assert cli.image_problems(used, {**table, "S02.jpg": {**table["S02.jpg"], **change}}) == [f"S02.jpg（{why}）"]
    b.write_bytes(b"replaced")                                   # 絵を差し替えた
    assert cli.image_problems(used, table) == ["S02.jpg（絵を差し替えた。見直す）"]


LOOK = """script: scripts/x.yaml
main_art_dir: art
art_dir: art
chapters:
  0: {label: 序章, now: 天正18年6月, dates: {}}
references:
  - "佐藤憲一「無宿の暮らし」（2013）"
shots:
  - 0 ai:S01 wide
  - 2 part:paintings/odawara.jpg
"""


def test_story_main_build_stops_until_images_and_references_are_checked(tmp_path, monkeypatch, capsys):
    f = _root(tmp_path, monkeypatch, head="story: true\n")
    (tmp_path / "scripts" / "story").mkdir()
    look = tmp_path / "scripts" / "story" / "x_main_look.yaml"
    look.write_text(LOOK, encoding="utf-8")
    for d in ("art", "assets/paintings"):
        (tmp_path / d).mkdir(parents=True)
    (tmp_path / "art" / "S01.jpg").write_bytes(b"castle")
    (tmp_path / "assets" / "paintings" / "odawara.jpg").write_bytes(b"map")
    monkeypatch.setattr(cli, "load_config", lambda: {"assets_dir": "assets"})
    assert cli.main(["story-main", str(look), "--build"]) == 2    # 書き出しの入口で止まる（書き出しは始まらない）
    out = capsys.readouterr().out
    assert "× 参考文献：1行目の「佐藤憲一「無宿の暮らし」（2013）」" in out
    assert "× 絵の点検表：2枚" in out and "images scripts/x.yaml でひな形" in out and "when（その場面の年・月か季節・場所）" in out

    assert cli.main(["images", str(f)]) == 0
    table = yaml.safe_load((tmp_path / "approvals" / "x.images.yaml").read_text(encoding="utf-8"))
    assert list(table) == ["S01.jpg", "paintings/odawara.jpg"]
    assert table["S01.jpg"] == {"when": "天正18年6月", "lines": "0,1", "seen": "", "season": "", "feet": "", "verdict": "",
                                "sha256": cli._image_sha(tmp_path / "art" / "S01.jpg")}
    assert table["paintings/odawara.jpg"]["lines"] == "2,3,4,5"
    for row in table.values():
        row.update(seen="土塁と堀の城", season="なし", feet="屋外", verdict="ok")
    (tmp_path / "approvals" / "x.images.yaml").write_text(yaml.safe_dump(table, allow_unicode=True), encoding="utf-8")
    errors, _ = cli.look_checks(look)
    assert len(errors) == 1 and errors[0].startswith("参考文献：")  # 絵は通った。参考文献は残る
    look.write_text(LOOK.replace("佐藤憲一「無宿の暮らし」（2013）", "案内（引用なし）"), encoding="utf-8")
    assert cli.look_checks(look) == ([], [])

    (tmp_path / "art" / "S01.jpg").write_bytes(b"white five-story keep")   # 絵を差し替えたら、その絵だけ見直し
    assert "S01.jpg（絵を差し替えた。見直す）" in cli.look_checks(look)[0][0]
    assert cli.main(["images", str(f)]) == 0
    table = yaml.safe_load((tmp_path / "approvals" / "x.images.yaml").read_text(encoding="utf-8"))
    assert table["S01.jpg"]["verdict"] == "" and table["S01.jpg"]["when"] == "天正18年6月"
    assert table["paintings/odawara.jpg"]["verdict"] == "ok"
    (tmp_path / "posted.json").write_text(json.dumps([{"key": "x:main"}]), encoding="utf-8")
    assert cli.look_checks(look) == ([], [])                        # 予約・公開済みは見ない
