"""岩の灯台の回のサムネ。ターナーの嵐の絵(1819年)。字は「海に沈む岩に どう建てた？」。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R), str(H_)]
from naze.thumb import vivid, word  # noqa: E402

out = R / "out" / "bellrock" / "thumb.jpg"

if __name__ == "__main__":
    W, Ht = 1280, 720
    im = Image.fromarray(vivid(np.asarray(Image.open(H_ / "assets" / "turner.jpg").convert("RGB").resize((W, Ht))), 1.3, 1.15)).convert("RGBA")
    navy, white, yel = (10, 20, 60), (255, 255, 255), (255, 226, 0)
    word(im, (24, 24), "海に沈む岩に", 118, white, (navy, navy), 20, 20)
    word(im, (24, 500), "どう建てた？", 170, yel, (navy, navy), 24, 24)
    out.parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(out, quality=93)
    print(out, im.size)
