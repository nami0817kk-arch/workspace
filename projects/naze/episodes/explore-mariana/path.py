"""試作: マリアナ海溝を探検する35秒。地形は GMRT(Ryan ほか 2009、CC BY 4.0)の実測の海底。"""
import numpy as np
from scipy.interpolate import CubicSpline
from naze.explore import Terrain

ORIGIN = (142.206, 11.334)          # GMRT の格子でいちばん深い点(チャレンジャー海淵)


def terrain(root="cache/gmrt/mariana.npy"):
    return Terrain(np.load(root), 140.99936, 12.50067, .00054943, .0005384, ORIGIN)


# 秒, カメラ(x, y, 高さkm), 見る先(x, y, 高さkm)
KEYS = [
    (0,  (112, 34, 3.2), (40, 12, -3)),
    (6,  (98, 30, 2.6), (30, 10, -5)),
    (13, (82, 25, .6), (20, 6, -9)),
    (19, (56, 17, -5.2), (0, 2, -10.5)),
    (25, (28, 7.2, -9.3), (-10, -2, -10.9)),
    (31, (11, 2.2, -10.33), (-14, -3.5, -10.7)),
    (35.5, (5, .9, -10.62), (-17, -4.2, -10.5)),
]
_k = np.array([k[0] for k in KEYS], float)
POS, LOOK = (CubicSpline(_k, np.array([k[i] for k in KEYS], float)) for i in (1, 2))


def water(t):
    u = np.clip((t - 5.5) / 8.5, 0, 1)
    return -11.2 * u * u * (3 - 2 * u)
