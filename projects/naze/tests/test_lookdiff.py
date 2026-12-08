"""tools/lookdiff.py の数え方の確かめ。python -m pytest tests/test_lookdiff.py"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import lookdiff  # noqa: E402


def _noise(n, dx=0):
    base = np.random.default_rng(0).integers(40, 220, (180, 480 + n * abs(dx) + 1, 3), dtype=np.uint8)
    base = cv2.GaussianBlur(base, (0, 0), 6)                  # なめらかな模様(粗い粒だと 1 コマの差が大きく、切り替えに数えられる)
    return np.stack([base[:, i * dx:i * dx + 480] for i in range(n)])


def test_black_is_counted():
    m = lookdiff.measure(np.zeros((4, 180, 480, 3), np.uint8))
    assert m["真っ黒%"] == 100 and m["輪郭%"] == 0 and m["動いている%"] == 0


def test_still_and_pan():
    still, pan = lookdiff.measure(_noise(8)), lookdiff.measure(_noise(8, dx=12))
    assert still["動いている%"] == 0
    assert pan["動いている%"] == 100
    assert pan["動きの広さ"] > 5
