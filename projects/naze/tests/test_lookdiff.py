"""tools/lookdiff.py の数え方の確かめ。python -m pytest tests/test_lookdiff.py"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import lookdiff  # noqa: E402


def _noise(n, dx=0):
    w = 480 + n * abs(dx) + 1                                 # 大きな市松模様(細かい粒だと 1 コマの差が大きく、切り替えに数えられる)
    yy, xx = np.mgrid[0:180, 0:w]
    base = np.repeat((((xx // 60 + yy // 60) % 2) * 160 + 40).astype(np.uint8)[..., None], 3, axis=2)
    return np.stack([base[:, i * dx:i * dx + 480] for i in range(n)])


def test_black_is_counted():
    m = lookdiff.measure(np.zeros((4, 180, 480, 3), np.uint8))
    assert m["真っ黒%"] == 100 and m["輪郭%"] == 0 and m["動いている%"] == 0


def test_still_and_pan():
    still, pan = lookdiff.measure(_noise(8)), lookdiff.measure(_noise(8, dx=3))
    assert still["動いている%"] == 0
    assert pan["動いている%"] == 100
    assert pan["動きの広さ"] > 3
