"""深海の熱水の回のサムネ。下地は自分で描いた海底の煙突と黒い煙(写真・他の人の絵は使わない)。字は題名と重ならない謎(「400度の水」「なぜ沸騰しない？」)。"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R)]
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "vent" / "thumb.jpg"


def base():
    W, Ht = 1280, 720
    g = np.linspace(0, 1, Ht, dtype=np.float32)[:, None, None]
    a = np.array((6, 30, 82), np.float32) * (1 - g) + np.array((2, 8, 26), np.float32) * g
    im = Image.fromarray((a * np.ones((1, W, 1), np.float32)).astype(np.uint8)).convert("RGBA")
    # 海底
    d = ImageDraw.Draw(im, "RGBA")
    pts = [(0, 640)] + [(x, 620 + 26 * math.sin(x / 150) + 12 * math.sin(x / 47)) for x in range(0, W + 40, 40)] + [(W, Ht), (0, Ht)]
    d.polygon(pts, fill=(36, 30, 30, 255))
    # 光(煙突の口の赤い光)
    cx, top = 900, 300
    glow = Image.new("RGBA", (W, Ht), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for r, al in ((260, 40), (170, 70), (90, 120)):
        gd.ellipse([cx - r, top - r * .5, cx + r, top + r * .5], fill=(255, 110, 30, al))
    im = Image.alpha_composite(im, glow.filter(ImageFilter.GaussianBlur(30)))
    d = ImageDraw.Draw(im, "RGBA")
    d.polygon([(cx - 150, 650), (cx - 62, top), (cx + 62, top), (cx + 150, 650)], fill=(70, 58, 54, 255))
    for k in range(7):
        d.line([(cx - 120 + k * 40, 640), (cx - 50 + k * 17, top + 14)], fill=(28, 22, 22, 150), width=4)
    d.ellipse([cx - 62, top - 12, cx + 62, top + 14], fill=(255, 150, 60, 255))
    # 黒い煙
    sm = Image.new("RGBA", (W, Ht), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sm)
    rng = np.random.RandomState(4)
    for i in range(70):
        u = i / 70
        x = cx + 120 * u * u + rng.randn() * (20 + 70 * u)
        y = top - 20 - 330 * u + rng.randn() * 12
        r = 30 + 110 * u
        sd.ellipse([x - r, y - r, x + r, y + r], fill=(5, 5, 8, int(210 - 60 * u)))
    im = Image.alpha_composite(im, sm.filter(ImageFilter.GaussianBlur(7)))
    return im


if __name__ == "__main__":
    im = base()
    b = np.asarray(im.convert("RGB"))
    im = Image.fromarray(vivid(b, 1.15, 1.1)).convert("RGBA")
    navy, red, white, yel = (10, 20, 60), (226, 20, 30), (255, 255, 255), (255, 226, 0)
    word(im, (14, 0), "400度の水", 150, white, (navy, navy), 18, 18)
    word(im, (8, 552), "なぜ沸騰しない？", 128, yel, (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 60)
    x, y = 1090, 470                                                   # 温度計の札
    d.rounded_rectangle([x - 150, y - 50, x + 150, y + 50], 14, fill=(170, 30, 20), outline=white, width=5)
    d.text((x, y), "水のまま", font=f, fill=white, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
    print(out)
