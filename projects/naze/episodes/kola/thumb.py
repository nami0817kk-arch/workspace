"""コラの穴のサムネ。下地は現場のふたの写真(Alexander Novikov、CC BY-SA 4.0)。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R)]
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "kola" / "thumb.jpg"

if __name__ == "__main__":
    a = Image.open(H_ / "assets" / "lid.jpg").convert("RGB")
    x0, y0, w = 330, 150, 1390
    im = a.crop((x0, y0, x0 + w, y0 + int(w * 9 / 16))).resize((1280, 720), Image.LANCZOS)
    b = np.asarray(im).astype(np.float32)
    yy, xx = np.mgrid[:720, :1280].astype(np.float32)
    lit = np.exp(-(((xx - 640) / 420) ** 2 + ((yy - 330) / 200) ** 2))      # 数字のまわりだけ明るく
    im = Image.fromarray(vivid((b * (.74 + .66 * lit)[..., None]).clip(0, 255).astype(np.uint8))).convert("RGBA")
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (14, 0), "世界一深い穴", 120, white, (navy, navy), 18, 18)
    word(im, (8, 552), "なぜ止まった？", 150, (255, 226, 0), (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 54)
    x, y, n = 1085, 190, "深さ 12km"
    ww = d.textlength(n, font=f)
    d.rounded_rectangle([x - ww / 2 - 18, y - 42, x + ww / 2 + 18, y + 42], 12, fill=(150, 90, 20), outline=white, width=5)
    d.text((x, y), n, font=f, fill=white, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
