"""ランキングの札・順位表（chiso/ranking.py）と、勢力図が別の画面をはさんで戻るときの続き方。"""
import json
from types import SimpleNamespace as NS

import pytest

from chiso import ranking, script
from chiso import storymain as M

RANK = {"type": "rank", "no": 7, "name": "甲", "before": 22.2, "after": 0, "max": 120, "say": ["22万", "取りつぶし", "失った"]}


def test_koku():
    assert [ranking.koku(v) for v in (22.2, 120, 0, 36.9411, 0.5)] == ["22万2000石", "120万石", "0石", "36万9411石", "5000石"]


def test_validate():
    assert script._figure(RANK, "x")
    for bad in ({"say": ["a"]}, {"after": 30}, {"max": 10}):
        with pytest.raises(script.ScriptError):
            script._figure({**RANK, **bad}, "x")


def _plan(figs, texts):
    lines = [NS(index=i, text=t, figure=json.dumps(f) if f else None, section=0, pause=0) for i, (f, t) in enumerate(zip(figs, texts))]
    return M.Plan({"shots": ["0 ai:A wide"]}, NS(lines=lines, sections=[NS(title="")]), [5.0] * len(lines))


def test_rank_numbers_wait_for_the_words():
    pl = _plan([RANK, RANK], ["第7位は甲です。前の石高は、22万2000石。", "それが、取りつぶしに。"])
    r = pl.run_of(0)
    assert r["times"][1] > r["t0"] + 1 and r["times"][2] >= pl.line_at[1][0]
    assert r["times"][0] < r["t0"] + 1 and r["times"][1] < pl.line_at[1][0]     # 名前は図と一緒、前の石高は言った行のうちに（全部が最後に出ていた。12-15）
    assert r["times"][3] >= r["t1"] - 1.01                 # 言わなかった数字は、最後まで出さない


def test_territory_resumes_after_another_screen():
    T = {"type": "territory", "steps": [{"year": str(y), "view": [130, 135, 33, 36], "own": {}} for y in (1600, 1601, 1602, 1603)]}
    pl = _plan([{**T, "upto": 1}, {**T, "upto": 2}, None, {**T, "upto": 3}, {**T, "upto": 4}],
               ["1600年。", "1601年。", "絵。", "そして1602年。", "そして1603年。"])
    a, b = pl.run_of(0)["times"], pl.run_of(3)["times"]
    assert a[2] == a[3] == float("inf")                    # 前半では、まだ先の場面を出さない
    t0 = pl.run_of(3)["t0"]
    assert b[0] < t0 and b[1] < t0 and t0 < b[2] < b[3] < float("inf")
