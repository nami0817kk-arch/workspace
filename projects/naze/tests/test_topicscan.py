"""題材の調べ(tools/topicscan.py)の数え方の確かめ。ネットにはつながない。"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import topicscan as ts  # noqa: E402


def _ch(name, ns, titles=None):
    titles = titles or [f"t{i}" for i in range(len(ns))]
    return {name: dict(new=[dict(t=t, n=n, d=30) for t, n in zip(titles, ns)])}


def test_hits_uses_channel_median():
    ch = _ch("A", [10_000] * 9 + [60_000], [f"x{i}" for i in range(9)] + ["ヤシガニはなぜ食べないのか"])
    ch |= _ch("B", [100_000] * 9 + [400_000])           # 4 倍だが 30 万回以上で当たり
    ch |= _ch("C", [10_000] * 5 + [900_000])            # 8 本未満は測らない
    ch |= _ch("テレビ東京", [1_000] * 9 + [500_000])      # 局は数えない
    hs = ts.hits(ch)
    assert [(h[2], h[0]) for h in hs] == [("B", 400_000), ("A", 60_000)]


def test_hits_skips_new_and_old():
    ch = {"A": dict(new=[dict(t="x", n=10_000, d=30)] * 9 + [dict(t="y", n=900_000, d=2), dict(t="z", n=900_000, d=400)])}
    assert ts.hits(ch) == []


def test_families_counts_channels():
    hs = [(1_400_000, 400, "Vynko", "ヤシガニはロブスターの味。なぜ食べないのか"),
          (570_000, 10, "Novik", "なぜ私たちはカバを食べないのか？"),
          (500_000, 9, "Novik", "ガマの粉をなぜ食べないのか"),
          (300_000, 8, "X", "まったく別の話")]
    g = ts.families(hs)
    assert g["なぜ食べないのか"]["chs"] == {"Vynko", "Novik"}
    assert len(g[None]["rows"]) == 1
    assert "まったく別の話" in ts.report(hs, 100, 3)


def test_pick_channels():
    rows = [dict(ch="A", n=200_000), dict(ch="B", n=5_000), dict(ch="B", n=6_000), dict(ch="C", n=9_000), dict(ch="日テレNEWS", n=900_000)]
    assert ts.pick_channels(rows) == ["A", "B"]


def test_mine_finds_our_episode():
    titles = [("hoyo", "豊予海峡 九州と四国の14km"), ("aral", "アラル海はなぜ消えた")]
    assert ts.mine("豊予海峡 橋 なぜ", titles) == ["hoyo「豊予海峡 九州と四国の14km」"]
    assert ts.mine("ザリガニ 食べない なぜ", titles) == []


def test_our_titles_reads_repo():
    assert len(ts.our_titles(Path(__file__).resolve().parents[1])) > 10
