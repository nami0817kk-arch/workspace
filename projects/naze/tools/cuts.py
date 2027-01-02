"""書き出す前に絵の切り替え(平均の差>12)を見積もる。本編の声を作ったあと: python -X utf8 tools/cuts.py episodes/<題材> ch5"""
import os, sys, json
os.environ["NAZE_ASPECT"] = "landscape"; sys.path.insert(0, os.getcwd())
from pathlib import Path
import numpy as np
from naze import stage as sg, qc
from naze.config import FPS
from naze.__main__ import load
f, ch = Path(sys.argv[1]), sys.argv[2]
tl = json.loads(Path(f"out/{f.name}_{ch}/timeline.json").read_text(encoding="utf8"))
w = Path(os.environ["TEMP"]) / f"cuts_{f.name}_{ch}"; w.mkdir(exist_ok=True)
st = sg.Stage(load(f / ch), tl, w)
Z = qc.SAMPLE_FPS; hit = {}; seen = set()
for l in tl["lines"]:
    k0 = int((l["start"] - .6) * Z); prev = None
    for k in range(max(0, k0), int((l["start"] + 1.0) * Z) + 1):
        if k / Z >= tl["total"] - .1: break
        g = np.asarray(st.frame(int(k / Z * FPS)).convert("L").resize((160, 90))).astype(float)
        if prev is not None and np.abs(g - prev).mean() > 12 and k not in seen: hit[l["id"]] = hit.get(l["id"], 0) + 1; seen.add(k)
        prev = g
n = sum(hit.values()); print(f"{f.name} {ch}: {n}回 {n / (tl['total'] / 60):.1f}/分", "無い行:", [l["id"] for l in tl["lines"] if l["id"] not in hit], flush=True)
