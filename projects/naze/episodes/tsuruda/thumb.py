"""鶴田ダムの回のサムネ。湖に水をためたダムの写真に、穴の位置を黒い口で描く。字は「水をためたまま ダムに穴」。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R), str(H_)]
from naze.thumb import vivid, word  # noqa: E402

out = R / "out" / "tsuruda" / "thumb.jpg"

if __name__ == "__main__":
    W, Ht = 1280, 720
    im = Image.fromarray(vivid(np.asarray(Image.open(H_ / "assets" / "park.jpg").convert("RGB").resize((W, Ht))), 1.35, 1.15)).convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")                                 # ダムの面に四角い穴(描き足し)
    q = [(742, 306), (900, 330), (912, 470), (748, 446)]
    d.polygon(q, fill=(8, 10, 16, 255))
    d.line(q + q[:2], fill=(255, 226, 0), width=14, joint="curve")
    navy, white, yel = (10, 20, 60), (255, 255, 255), (255, 226, 0)
    word(im, (24, 24), "水をためたまま", 150, white, (navy, navy), 20, 20)
    word(im, (24, 500), "ダムに穴", 190, yel, (navy, navy), 24, 24)
    out.parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(out, quality=93)
    print(out, im.size)
