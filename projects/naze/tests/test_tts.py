"""声の切れ目の直し(VOICEVOX は使わない)。"""
import pytest

from naze import tts


@pytest.fixture(autouse=True)
def same_reading(monkeypatch):
    monkeypatch.setattr(tts, "_reading", lambda s, style: s.replace("、", ""))


@pytest.mark.parametrize("src, want", [
    ("だから、上高地は、平らなのです。私たちは、昔の湖の、底を、歩いていました。", "だから、上高地は平らなのです。私たちは昔の湖の底を歩いていました。"),
    ("深い穴、河原の石。", "深い穴、河原の石。"),                    # 並べた語は止める
    ("1915年、山が、割れました。", "1915年、山が割れました。"),
    ("昔の川底は標高、およそ、1,200メートル。", "昔の川底は標高およそ1,200メートル。"),
    ("東京タワーが、ほとんど、かくれる深さです。", "東京タワーがほとんどかくれる深さです。"),
    ("岐阜側が、高くなり、長野側が、いちばん低い、ふちになっただけ。", "岐阜側が高くなり、長野側がいちばん低いふちになっただけ。"),
    ("読点なし", "読点なし"),
])
def test_smooth(src, want):
    assert tts.smooth(src) == want


def test_smooth_keeps_comma_when_reading_changes(monkeypatch):
    monkeypatch.setattr(tts, "_reading", lambda s, style: s)
    assert tts.smooth("海の、下へ。") == "海の、下へ。"


def _ap(moras, accent, pause=None):
    return dict(moras=[dict(text=c) for c in moras], accent=accent, pause_mora=pause)


def test_merge_no():
    assert [(len(a["moras"]), a["accent"]) for a in tts._merge_no([_ap("トオイ", 3), _ap("ノデス", 2)])] == [(6, 5)]
    assert [(len(a["moras"]), a["accent"]) for a in tts._merge_no([_ap("デル", 1), _ap("ノワ", 2)])] == [(4, 1)]
    r = tts._merge_no([dict(moras=[dict(text=c) for c in ("ヨ", "ン", "ヒャ", "ク")], accent=1, pause_mora=None), _ap("マンネン", 2)])      # 四百万年は「万」で下げる
    assert [(len(a["moras"]), a["accent"]) for a in r] == [(8, 5)]
    assert len(tts._merge_no([_ap("サイサ", 1), _ap("マンネン", 2)])) == 2
    assert len(tts._merge_no([_ap("デル", 1, pause={"vowel_length": 0.3}), _ap("ノワ", 2)])) == 2


def test_marks_found_after_comma_removed(monkeypatch):
    seen = []
    monkeypatch.setattr(tts, "_voice", lambda t, style: seen.append(t) or dict(accent_phrases=[]))
    tts.marks(dict(id="a", text="そこは、昔の、湖でした。", marks=["昔の、湖"]), 0, 1.0)
    assert seen == ["そこは"]


def test_post_asks_once(monkeypatch, tmp_path):
    asked = []

    class R:
        def read(self):
            return b"ok"
    monkeypatch.setattr(tts, "CACHE", tmp_path)
    monkeypatch.setattr(tts.urllib.request, "urlopen", lambda req, timeout: asked.append(req.data) or R())
    assert [tts._post("http://x", d) for d in (b"a", b"a", b"b")] == [b"ok"] * 3
    assert asked == [b"a", b"b"]
