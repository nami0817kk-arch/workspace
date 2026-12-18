"""桜島の回のサムネ。下地は自分で描いた立体の地図(国土地理院の標高・空中写真)。桜島と、つながった大隅半島を見おろす。"""
import os
import sys
import types
from pathlib import Path

os.environ["NAZE_ASPECT"] = "landscape"
H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(H_), str(R)]

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import parts  # noqa: E402
from naze import stage as sg  # noqa: E402
from naze.config import OUT  # noqa: E402
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "sakura" / "thumb.jpg"

if __name__ == "__main__":
    EP, dr = parts.ep_for("ch1")
    EP["_mod"] = types.SimpleNamespace(__file__=str(H_ / "ch1" / "ep.py"), **dr)
    a2 = next(dict(l) for l in EP["lines"] if l["id"] == "a2")
    a2.update(text="", fx=[])                                     # 字幕と大きな字を出さない
    EP["lines"] = [a2]
    EP.pop("qtag", None)
    st = sg.Stage(EP, dict(lines=[dict(id="a2", text="", start=0, end=6, marks={})], total=6), OUT / "x")
    im = st.frame(150).convert("RGB")
    im = Image.fromarray(vivid(np.asarray(im.resize((1280, 720), Image.LANCZOS)))).convert("RGBA")
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (14, 2), "島だった 桜島", 120, white, (navy, navy), 18, 18)
    word(im, (8, 552), "なぜ陸続き？", 150, (255, 226, 0), (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 50)
    x, y, n = 1110, 560, "大隅半島"
    ww = d.textlength(n, font=f)
    d.rounded_rectangle([x - ww / 2 - 18, y - 38, x + ww / 2 + 18, y + 38], 12, fill=(150, 100, 30), outline=white, width=5)
    d.text((x, y), n, font=f, fill=white, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
