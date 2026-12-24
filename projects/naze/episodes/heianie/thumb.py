"""平安の家の回のサムネ。下地は Gemini で作った絵(assets/thumb_base.jpg)。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R)]
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "heianie" / "thumb.jpg"

if __name__ == "__main__":
    a = Image.open(H_ / "assets" / "thumb_base.jpg").convert("RGB")
    x0, y0, w = 262, 112, 1000                                # 家を大きく
    im = a.crop((x0, y0, x0 + w, y0 + int(w * 9 / 16))).resize((1280, 720), Image.LANCZOS)
    b = np.asarray(im).astype(np.float32)
    yy, xx = np.mgrid[:720, :1280].astype(np.float32)
    lit = np.exp(-(((xx - 660) / 380) ** 2 + ((yy - 300) / 210) ** 2))      # 家のまわりだけ明るく
    b = b * (.80 + .62 * lit)[..., None]
    im = Image.fromarray(vivid(b.clip(0, 255).astype(np.uint8))).convert("RGBA")
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (14, 0), "川岸から出た家", 104, white, (navy, navy), 18, 18)
    word(im, (8, 556), "なぜ流されない？", 142, (255, 226, 0), (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 50)
    x, y, n = 1095, 200, "1,100年前"
    ww = d.textlength(n, font=f)
    d.rounded_rectangle([x - ww / 2 - 18, y - 40, x + ww / 2 + 18, y + 40], 12, fill=(150, 90, 20), outline=white, width=5)
    d.text((x, y), n, font=f, fill=white, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
