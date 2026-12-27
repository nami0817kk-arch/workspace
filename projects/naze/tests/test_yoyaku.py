from datetime import datetime

from naze.yoyaku import JST, free_days


def _t(d, h):
    return datetime(2026, 12, d, h, tzinfo=JST)


def test_free_days_ignores_shorts_and_past_slot():
    taken = [_t(25, 19), _t(26, 12), _t(27, 19)]
    assert [d.day for d in free_days(taken, _t(24, 20), 2)] == [26, 28]
    assert [d.day for d in free_days([], _t(24, 18), 1)] == [24]


def test_free_days_other_hour():
    assert [d.day for d in free_days([_t(25, 10), _t(25, 19)], _t(24, 11), 1, hour=10)] == [26]
