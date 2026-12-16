"""理の書のバナー(2560×1440)。どの端末でも見えるのは真ん中の 1546×423 だけなので、字はそこに収める。"""
import os
import sys
from pathlib import Path

os.environ["NAZE_ASPECT"] = "landscape"
H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(H_), str(R)]
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter, ImageFont  # noqa: E402

import walk  # noqa: E402
import world as w  # noqa: E402
from naze.thumb import vivid  # noqa: E402

a = w.render(walk.walk_cam(.2, 0., 40, 0.), q=1., far=110., fog=42., strip=1., bulge=.42)
a = vivid(np.asarray(Image.fromarray(a).resize((3072, 1728), Image.LANCZOS)))
im = Image.fromarray(np.vstack([np.repeat(a[:1], 330, axis=0), a])[:1440, :2560])   # 空を上に足して、稜線を真ん中の帯に入れる
m = Image.new("L", im.size, 0)                                    # 字の下だけ暗くする
ImageDraw.Draw(m).rectangle([0, 0, 1240, 1440], fill=165)
im.paste(Image.new("RGB", im.size, (8, 18, 32)), (0, 0), m.filter(ImageFilter.GaussianBlur(130)))
d = ImageDraw.Draw(im)
for s, y, f, size, col in (("理の書", 655, "yumindb.ttf", 200, (255, 222, 120)), ("日本の地形を、3Dで歩く", 835, "YuGothB.ttc", 70, (255, 255, 255))):
    d.text((560, y), s, font=ImageFont.truetype("C:/Windows/Fonts/" + f, size), fill=col, anchor="lm", stroke_width=5, stroke_fill=(8, 16, 26))
out = R / "out" / "iide" / "banner.jpg"
im.save(out, quality=92)
im.crop((507, 508, 2053, 931)).save(out.with_name("banner_phone.jpg"), quality=92)
print(out, out.stat().st_size)
