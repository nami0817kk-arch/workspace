"""琵琶湖の回のサムネ。下地は自分で描いた立体の地図(国土地理院の標高・空中写真)。いまの湖と、400 万年前の湖(形は目安)を太い矢印でつなぐ。"""
import os
import sys
from pathlib import Path

os.environ["NAZE_ASPECT"] = "landscape"
H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(H_), str(R)]

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import scene as sc  # noqa: E402
from naze import kit  # noqa: E402
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "biwako" / "thumb.jpg"

if __name__ == "__main__":
    ar = sc.AREAS["big"]
    ms = dict(ar["masks"])
    ms["l1"] = dict(ring=sc._blob(136.225, 34.80, 8.4, 6.2, 1, .2), color=(40, 150, 255))   # サムネでは大きめに
    g, _ = kit._area(tuple(ar["box"]), tuple((k, tuple(map(tuple, m["ring"]))) for k, m in ms.items()))
    q = dict(kit.MAP0, w=97.0, ex=130 / float(np.percentile(g.e, 99.5)), dim=0.0, **{f"hi_{k}": 1.0 if k in ("now", "l1") else 0.0 for k in ms})
    q["x"], q["y"] = g.geo(136.10, 35.005)
    a, v = kit.relief(g, q, 0, list(ms), {k: (30, 140, 255) for k in ms})
    im = Image.fromarray(vivid(np.asarray(Image.fromarray(a).resize((1280, 720), Image.LANCZOS)))).convert("RGBA")
    d = ImageDraw.Draw(im)
    s = 1280 / 1920
    P = lambda lo, la: tuple(c * s for c in v.px(lo, la))   # noqa: E731
    for n in ("now", "l1"):
        r = [P(*p) for p in ms[n]["ring"]]
        d.line(r + r[:1], fill=(255, 255, 255, 255), width=5, joint="curve")
    (x0, y0), (x1, y1) = P(136.19, 34.87), P(136.09, 35.16)
    ux, uy = x1 - x0, y1 - y0
    n = (ux * ux + uy * uy) ** .5
    ux, uy = ux / n, uy / n
    for w, col in ((44, (255, 255, 255, 255)), (30, (226, 20, 30, 255))):
        k = (w - 30) / 2
        bx, by = x1 - ux * 58, y1 - uy * 58
        d.line([(x0 - ux * k, y0 - uy * k), (bx, by)], fill=col, width=w)
        d.polygon([(x1 + ux * k * 2, y1 + uy * k * 2), (bx - uy * (48 + k) - ux * k, by + ux * (48 + k) - uy * k), (bx + uy * (48 + k) - ux * k, by - ux * (48 + k) - uy * k)], fill=col)
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (14, 0), "琵琶湖は", 128, white, (navy, navy), 18, 18)
    word(im, (8, 556), "三重県から来た？", 142, (255, 226, 0), (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 46)
    x, y = P(136.225, 34.80)
    for tx_, xx, yy in (("400万年前", x + 250, y - 10), ("いま", 905, 150)):
        ww = d.textlength(tx_, font=f)
        d.rounded_rectangle([xx - ww / 2 - 18, yy - 36, xx + ww / 2 + 18, yy + 36], 12, fill=(20, 60, 130), outline=white, width=5)
        d.text((xx, yy), tx_, font=f, fill=white, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
