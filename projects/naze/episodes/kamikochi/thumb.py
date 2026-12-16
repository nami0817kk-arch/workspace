"""上高地の回のサムネ。下地は自分で描いた 3D(国土地理院の標高と空中写真)。だいだいが昔の川(岐阜へ)、水色が今の川(長野へ)。虫は出さない。"""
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
from PIL import Image, ImageDraw, ImageFilter, ImageFont  # noqa: E402

import kworld as w  # noqa: E402
from naze.thumb import BOLD, vivid, word  # noqa: E402

out = R / "out" / "kamikochi" / "thumb.jpg"
W, H = 1280, 720
base = out.with_name("thumb_base.png")
cx, cy, span, pit = -1.5, -2.2, 11.5, math.radians(40)
L = span / 2 / math.tan(math.radians(20))
z0 = w.ground(cx, cy, .2)
cam = w.Cam((cx, cy - L * math.cos(pit), z0 + L * math.sin(pit) / 1.5), (cx, cy, z0), W, H, 40, 1.5)
im = Image.fromarray(w.render(cam, q=1, far=1200., fog=3e4, tint=.75, border=1.))
im = Image.fromarray(vivid(np.asarray(im)))


def line(a):
    g = []
    for p in a:
        q = cam.px(p[0], p[1], w.ground(p[0], p[1], .05))
        if q:
            g.append((q[0], q[1]))
    return g


def river(im, g, col, wd):
    """太い線と矢じり。"""
    lay = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(lay)
    (x1, y1), (x0, y0) = g[-1], g[-12]
    a = math.atan2(y1 - y0, x1 - x0)
    tip = [(x1 + wd * 2.6 * math.cos(a), y1 + wd * 2.6 * math.sin(a))] + [(x1 + wd * 1.7 * math.cos(a + e), y1 + wd * 1.7 * math.sin(a + e)) for e in (2.0, -2.0)]
    for c, k in (((10, 16, 40, 255), 14), ((255, 255, 255, 255), 8), (col, 0)):
        d.line(g, fill=c, width=wd + k, joint="curve")
        for p in (g[0],):
            r = (wd + k) / 2
            d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=c)
        d.polygon(tip, fill=c)
        if k:
            d.line(tip + tip[:2], fill=c, width=k, joint="curve")
    im = im.convert("RGBA")
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    sh.putalpha(lay.split()[3].filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * .55)))
    return Image.alpha_composite(Image.alpha_composite(im, sh), lay)


now = [p for p in w.rv("now") if math.hypot(p[0] - cx, p[1] - cy) < 9]
i0 = int(np.argmin([math.hypot(p[0] - 1.67, p[1] - 2.1) for p in now]))
i1 = int(np.argmin([math.hypot(p[0] - .42, p[1] + 3.9) for p in now]))
im = river(im, line(now[i0:i1:4]), (70, 180, 255, 255), 20)
im = river(im, line([w.on_old(s, .5) for s in np.arange(.2, 10.6, .12)]), (255, 150, 20, 255), 24)
im.convert("RGB").save(base)
if len(sys.argv) > 1:
    sys.exit()
navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
word(im, (12, 4), "上高地の川は", 150, white, (navy, navy), 18, 18)
word(im, (8, 566), "昔、岐阜へ流れた", 138, (255, 226, 0), (red, white), 22, 13, 0)
im = im.convert("RGB")
d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 58)
for x, y, n, col in ((170, 320, "岐阜県", (190, 84, 10)), (1120, 330, "長野県", (20, 110, 50)), (1085, 500, "今の川", (20, 90, 200))):
    ww = d.textlength(n, font=f)
    d.rounded_rectangle([x - ww / 2 - 18, y - 42, x + ww / 2 + 18, y + 42], 12, fill=col, outline=white, width=5)
    d.text((x, y), n, font=f, fill=white, anchor="mm")
im.save(out, quality=93)
print(out)
