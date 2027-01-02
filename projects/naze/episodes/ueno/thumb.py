"""上野駅の回のサムネ。上野駅の新幹線ホームの写真と、その下の鉄のおもり。字は「上野駅の下に 鉄3万7000トン」。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R), str(H_)]
from naze.thumb import vivid, word  # noqa: E402

out = R / "out" / "ueno" / "thumb.jpg"

if __name__ == "__main__":
    W, Ht = 1280, 720
    im = Image.fromarray(vivid(np.asarray(Image.open(H_ / "assets" / "train.jpg").convert("RGB").resize((W, Ht))), 1.2, 1.15)).convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([0, 430, W, Ht], fill=(24, 26, 32, 255))            # 床の下。鉄のかたまりを積む
    for j in range(4):
        for i in range(-1, 9):
            x, y = i * 160 + (j % 2) * 80, 446 + j * 70
            d.rounded_rectangle([x + 4, y + 3, x + 156, y + 67], 7, fill=(104, 116, 130), outline=(38, 44, 54), width=4)
            d.line([(x + 14, y + 12), (x + 146, y + 12)], fill=(206, 218, 230), width=5)
    d.rectangle([0, 418, W, 440], fill=(238, 238, 234))
    navy, white, yel = (10, 20, 60), (255, 255, 255), (255, 226, 0)
    word(im, (24, 24), "上野駅の下に", 150, white, (navy, navy), 20, 20)
    word(im, (24, 490), "鉄3万7000トン", 148, yel, (navy, navy), 24, 24)
    out.parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(out, quality=93)
    print(out, im.size)
