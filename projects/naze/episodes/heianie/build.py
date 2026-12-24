"""平安の家の回の地図の元。川の道すじ(標高の低い所をたどる)・十和田湖の形・盆地で泥がたまった範囲(目安: 川の近くの低い土地)を data/ に置く。1 回だけ動かす。"""
import heapq
import json
import math
from pathlib import Path

import cv2
import numpy as np
from scipy.spatial import cKDTree

from naze import kit

D = Path(__file__).parent / "data"
BOX = (139.95, 40.02, 141.08, 40.66)
WAY = [(140.893, 40.452), (140.845, 40.36), (140.80, 40.29), (140.7276, 40.2243), (140.6318, 40.2044), (140.348, 40.215), (140.2656, 40.215), (140.197, 40.2232), (140.08, 40.2038), (140.003, 40.2218)]
SIDE = [(140.565, 40.205), (140.5417, 40.2259), (140.49, 40.2415), (140.4681, 40.268)]      # 引欠川


def path(cost, a, b):
    h, w = cost.shape
    dist = np.full((h, w), np.inf)
    prev = {}
    dist[a] = 0
    q = [(0.0, a)]
    while q:
        d, p = heapq.heappop(q)
        if p == b:
            break
        if d > dist[p]:
            continue
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
            y, x = p[0] + dy, p[1] + dx
            if 0 <= y < h and 0 <= x < w:
                n = d + math.hypot(dx, dy) * cost[y, x]
                if n < dist[y, x]:
                    dist[y, x] = n
                    prev[(y, x)] = p
                    heapq.heappush(q, (n, (y, x)))
    out = [b]
    while out[-1] != a:
        out.append(prev[out[-1]])
    return out[::-1]


if __name__ == "__main__":
    D.mkdir(exist_ok=True)
    g, _ = kit._area(BOX, ())
    H0, W0 = g.e.shape
    h, w = H0 // 3, W0 // 3
    e = cv2.erode(cv2.resize(g.e, (w, h), interpolation=cv2.INTER_AREA), np.ones((3, 3)))
    P = lambda lo, la: (min(h - 1, int((BOX[3] - la) / (BOX[3] - BOX[1]) * h)), min(w - 1, int((lo - BOX[0]) / (BOX[2] - BOX[0]) * w)))   # noqa: E731
    G = lambda y, x: (BOX[0] + (x + .5) / w * (BOX[2] - BOX[0]), BOX[3] - (y + .5) / h * (BOX[3] - BOX[1]))   # noqa: E731
    low = cv2.erode(e, np.ones((25, 25)))
    cost = 1 + np.clip(e - low, 0, 200) * .6                      # まわりより低い所ほど通りやすい
    out = {}
    for n, ws in (("river", WAY), ("side", SIDE)):
        r = []
        for a, b in zip(ws, ws[1:]):
            r += path(cost, P(*a), P(*b))
        xy = np.array([G(*p) for p in r])
        k = np.ones(9) / 9
        xy = np.stack([np.convolve(np.pad(xy[:, i], 4, mode="edge"), k, "valid") for i in range(2)], 1)[::4]
        out[n] = [[round(float(a), 5), round(float(b), 5)] for a, b in xy]
        if n == "river":
            riv = np.array(r)
    (D / "river.json").write_text(json.dumps(out), encoding="utf-8")
    # 湖: 水面の高さで、つながっている所
    cy, cx = P(140.86, 40.47)
    lv = float(np.median(cv2.resize(g.e, (w, h))[cy - 4:cy + 4, cx - 4:cx + 4]))
    f = (np.abs(cv2.resize(g.e, (w, h)) - lv) < 1.2).astype(np.uint8)
    _, lab = cv2.connectedComponents(f)
    lake = (lab == lab[cy, cx]).astype(np.uint8)
    # 盆地: いちばん近い川の点より 14m 以内の高さ
    er = e[riv[:, 0], riv[:, 1]]
    yy, xx = np.mgrid[:h, :w]
    dd, ix = cKDTree(riv).query(np.stack([yy.ravel(), xx.ravel()], 1), workers=-1)
    up = e - er[ix].reshape(h, w)
    km = dd.reshape(h, w) * g.rx * 3 / 1000
    wet = ((up < 14) & (up > -14) & (km < 7)).astype(np.uint8)
    wet = cv2.morphologyEx(cv2.morphologyEx(wet, cv2.MORPH_OPEN, np.ones((5, 5))), cv2.MORPH_CLOSE, np.ones((9, 9)))
    lon = BOX[0] + (xx + .5) / w * (BOX[2] - BOX[0])
    lat = BOX[3] - (yy + .5) / h * (BOX[3] - BOX[1])
    ms = [lake] + [(wet * (lon > a) * (lon < b) * (lat < 40.33)).astype(np.uint8) for a, b in ((.7276 + 140, 140.86), (140.42, 140.655), (140.2656, 140.42))]
    hot = ((np.hypot((lon - 140.893) * 84.9, (lat - 40.452) * 110.95) < 20) * (up < 45) * (km < 2.2) * (lat < 40.41)).astype(np.uint8)
    ms.append(hot)
    np.savez_compressed(D / "masks.npz", m=np.stack(ms))
    L = sum(math.hypot((a[0] - b[0]) * 84.9, (a[1] - b[1]) * 110.95) for a, b in zip(out["river"], out["river"][1:]))
    print("湖の水面", lv, "川の長さ km", round(L), [int(m.sum()) for m in ms])
    for n, p in dict(片貝=(140.54, 40.232), 大披=(140.49, 40.2415), 胡桃館=(140.365, 40.235), 末広=(140.7276, 40.2243)).items():
        print(n, round(math.hypot((p[0] - 140.893) * 84.9, (p[1] - 40.452) * 110.95), 1))
    im = np.clip(cv2.resize(g.rgb, (w, h)).astype(np.float32) * 1.3, 0, 255).astype(np.uint8)[..., ::-1].copy()
    for m, c in zip(ms, ((255, 160, 60), (90, 200, 255), (90, 200, 255), (90, 200, 255), (60, 60, 240))):
        im[m > 0] = (im[m > 0] * .4 + np.array(c) * .6).astype(np.uint8)
    cv2.polylines(im, [np.array([P(*p)[::-1] for p in out["river"]], np.int32)], False, (0, 255, 255), 2)
    cv2.polylines(im, [np.array([P(*p)[::-1] for p in out["side"]], np.int32)], False, (0, 0, 255), 2)
    cv2.imencode(".jpg", im)[1].tofile(str(D.parent.parent.parent / "out" / "heianie_map.jpg"))
