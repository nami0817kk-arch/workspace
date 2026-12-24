"""ナウマンゾウの回のサムネ。下地は 2025 年の復元画(府高航平、CC BY 4.0。概要欄に出典)。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R)]
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "nauman" / "thumb.jpg"

if __name__ == "__main__":
    a = Image.open(H_ / "assets" / "life.jpg").convert("RGB")
    x0, y0, w = 150, 0, 1770                                  # ゾウの顔と牙が中央、上に空
    im = a.crop((x0, y0, x0 + w, y0 + int(w * 9 / 16))).resize((1280, 720), Image.LANCZOS)
    b = np.asarray(im).astype(np.float32)
    yy = np.linspace(0, 1, 720, dtype=np.float32)[:, None, None]
    b = b * (1 - .35 * np.clip((.30 - yy) / .30, 0, 1) - .45 * np.clip((yy - .72) / .28, 0, 1))
    im = Image.fromarray(vivid(b.clip(0, 255).astype(np.uint8))).convert("RGBA")
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (14, 0), "日本にいたゾウ", 98, white, (navy, navy), 18, 18)
    word(im, (8, 548), "なぜ、消えた？", 152, (255, 226, 0), (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 46)
    x, y, n = 1085, 500, "ナウマンゾウ"
    ww = d.textlength(n, font=f)
    d.rounded_rectangle([x - ww / 2 - 18, y - 36, x + ww / 2 + 18, y + 36], 12, fill=(150, 100, 30), outline=white, width=5)
    d.text((x, y), n, font=f, fill=white, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
