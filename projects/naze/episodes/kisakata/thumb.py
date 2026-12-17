"""象潟の回のサムネ。下地は自分で描いた 3D(国土地理院の標高)。緑の田んぼに島が浮かび、左半分は同じ場所の昔の海。"""
import math
import os
import sys
from pathlib import Path

os.environ["NAZE_ASPECT"] = "landscape"
H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(H_), str(R)]
import scene  # noqa: E402,F401  飯豊山の部品の置き場を通す

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import sworld as w  # noqa: E402
from naze.thumb import BOLD, vivid, word  # noqa: E402
from scom import P, pines  # noqa: E402

out = R / "out" / "kisakata" / "thumb.jpg"


def view(x, y, up, az, dip, fov=58, **k):
    a = math.radians(az)
    v = np.array([math.sin(a), math.cos(a)])
    cam = w.Cam((x, y, up / 1000), (x + v[0] * 2, y + v[1] * 2, up / 1000 - dip * 2), 1920, 1080, fov)
    im = Image.fromarray(w.render(cam, q=1, far=120., fog=60., refl=1., **k))
    pines(im, cam, far=2.5)
    return im, cam


if __name__ == "__main__":
    V = (.35, .70, 62, 203, .165, 54)
    now, sea = view(*V, green=1.)[0], view(*V, old=1., level=.0022)[0]
    m = Image.new("L", now.size, 0)                              # 同じ場所の左が昔の海、右が今の田んぼ
    ImageDraw.Draw(m).polygon([(0, 0), (1060, 0), (860, 1080), (0, 1080)], fill=255)
    now.paste(sea, (0, 0), m)
    ImageDraw.Draw(now).line([(1060, 0), (860, 1080)], fill=(255, 255, 255), width=14)
    im = now
    im = Image.fromarray(vivid(np.asarray(im.resize((1280, 720), Image.LANCZOS)))).convert("RGBA")
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (14, 2), "海は消えたのに", 146, white, (navy, navy), 18, 18)
    word(im, (8, 552), "なぜ島だけ残る？", 150, (255, 226, 0), (red, white), 22, 13, 0)
    im = im.convert("RGB")
    d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 50)
    for x, y, n, col in ((170, 240, "昔は 海", (20, 90, 200)), (1090, 240, "今は 田んぼ", (20, 110, 50))):
        ww = d.textlength(n, font=f)
        d.rounded_rectangle([x - ww / 2 - 18, y - 38, x + ww / 2 + 18, y + 38], 12, fill=col, outline=white, width=5)
        d.text((x, y), n, font=f, fill=white, anchor="mm")
    im.save(out, quality=93)
