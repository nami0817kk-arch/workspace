"""make・usage・new の見分けの確かめ。python -m pytest tests/test_make.py"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from naze import make, new, usage  # noqa: E402

OK = "標高: AHN（オランダ政府）\n空中写真: Beeldmateriaal.nl\nPBL オランダ環境評価庁\nAI で作った絵\nVOICEVOX:剣崎雌雄"
CR = ["標高: AHN(オランダ政府)・空中写真: Beeldmateriaal.nl", "イメージ(AI で作成)", "オランダ環境評価庁", "図: 高さは本当の比、横は縮めてある"]


def test_desc_passes_only_with_every_source():
    assert make.desc_problems(OK, CR) == []
    assert make.desc_problems(OK + "\n出典：及川輝樹（2001）の発表", CR + ["出典：及川輝樹（2001）の発表"]) == []
    assert any("環境評価庁" in x for x in make.desc_problems(OK.replace("オランダ環境評価庁", ""), CR))
    assert any("NASA Blue Marble" in x for x in make.desc_problems(OK, CR + ["地図: NASA Blue Marble・Natural Earth"]))
    assert any("chapters" in x for x in make.desc_problems(OK + "{chapters}", CR))


def test_agency_in_caption_is_a_source():
    assert make.agencies(dict(lines=[dict(fx=[dict(k="big", sub="海面より低い土地（オランダ環境評価庁）"), dict(k="note")]), dict()])) == ["オランダ環境評価庁"]


def test_usage_counts_one_reply_once():
    r = json.dumps(dict(type="assistant", timestamp="2026-12-14T01:00:00", message=dict(id="a", usage=dict(output_tokens=1000, cache_read_input_tokens=10000))))
    a = usage.count([r, r, "こわれた行"])
    assert a["calls"] == 1 and a["total"] == 6.0
    assert usage.count([r], "2026-12-15")["calls"] == 0


def test_new_makes_chapters_that_load(tmp_path):
    f = tmp_path / "episodes" / "x"
    new.main(f, ["題", "なぜ？", "一", "二", "三"])
    from naze.__main__ import load
    assert load(f / "ch3")["cta"] and not load(f / "ch1")["cta"]
    assert "draw_map" in dir(load(f / "ch2")["_mod"])


def test_key_changes_only_for_the_edited_chapter(tmp_path):
    (tmp_path / "parts.py").write_text("1", encoding="utf-8")
    a = make.key(tmp_path, dict(lines=[1]))
    (tmp_path / "parts.py").write_text("2", encoding="utf-8")
    assert make.key(tmp_path, dict(lines=[1])) == a != make.key(tmp_path, dict(lines=[2]))


def test_key_ignores_the_thumbnail_art(tmp_path):
    (tmp_path / "assets").mkdir()
    src = tmp_path / "assets" / "sources.json"
    src.write_text("{}", encoding="utf-8")
    k = make.key(tmp_path, dict(title="a"))
    (tmp_path / "assets" / "thumb.jpg").write_bytes(b"1")
    src.write_text('{"thumb.jpg": {"by": "Gemini"}}', encoding="utf-8")
    assert make.key(tmp_path, dict(title="a")) == k
    (tmp_path / "assets" / "a.jpg").write_bytes(b"1")
    assert make.key(tmp_path, dict(title="a")) != k


def test_lint_stops_a_script_that_will_not_pass_ten_minutes(tmp_path, capsys):
    f = tmp_path / "episodes" / "y"
    new.main(f, ["題", "なぜ？", "一", "二", "三"])
    from naze.__main__ import lint
    p = f / "parts.py"
    s = p.read_text(encoding="utf-8").replace('P["ch1"] = [\n]', 'P["ch1"] = [L("a1", "あ" * N, M(), open="fact")]')
    for n, mark in ((3000, True), (3700, False)):
        p.write_text(s.replace("P = {}", f"P = {{}}\nN = {n}", 1), encoding="utf-8")
        lint(f)
        assert ("✖ 本編の長さ" in capsys.readouterr().out) is mark


def test_same_skips_chapter_whose_look_did_not_change():
    assert make.same(dict(made="a"), "a")
    assert make.same(dict(made="old", look="x", made_look="x"), "new")      # 図のコードだけ変わり、見た目は同じ
    assert not make.same(dict(made="old", look="y", made_look="x"), "new")  # 見た目が変わった
    assert not make.same(dict(made="old", look="", made_look=""), "new")    # 印が無いときは書き出す
    assert not make.same({}, "new")
