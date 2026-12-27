from naze.vshort import reuse


def _c(*spans):
    return dict(shots=[dict(line=k, t0=a, t1=b, at={"x": 0.0}) for k, a, b in spans])


def test_reuse_shifts_unchanged_shots_only():
    a, b = _c(("p", 0, 1.0), ("q", 1.0, 2.0)), _c(("p", 0, 1.5), ("q", 1.5, 2.5))
    r = reuse(a, b)
    assert sorted(r) == list(range(46, 76))                  # p は長さが変わったので描き直す
    assert r[46] == 31 and r[75] == 60
    assert reuse(a, a) == {n: n for n in range(1, 61)}
