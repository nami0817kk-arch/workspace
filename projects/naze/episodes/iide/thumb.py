"""飯豊山の回のサムネ。下地は動画の足もとの絵(自分で描いた 3D)。赤い道だけが福島県、左右が新潟県と山形県。"""
import os
import sys
from pathlib import Path

os.environ["NAZE_ASPECT"] = "landscape"
H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(H_), str(R)]
import types  # noqa: E402

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import walk  # noqa: E402
from naze.thumb import BOLD, bold  # noqa: E402

out = R / "out" / "iide" / "thumb.jpg"
out.parent.mkdir(parents=True, exist_ok=True)
im = Image.new("RGB", (1920, 1080))
s = {k: 0. for k in ("turn", "side", "red", "tatami", "thin", "hands", "coin", "shoes", "stone")}
walk.end = lambda *a: None                                       # 出典の帯は入れない
walk.draw_close(im, types.SimpleNamespace(t=0., seg=dict(start=0., fx=[], lines=[])), {**s, "red": 1.7, "hands": 1., "turn": 4.})
im = im.crop((160, 130, 1760, 1030))                              # 人と道を大きく
base = out.with_name("thumb_base.png")
im.save(base)
bold(str(base), str(out), "幅1メートル", "なぜ", "福島県")
im = Image.open(out).convert("RGB")
d, f = ImageDraw.Draw(im), ImageFont.truetype(BOLD, 60)
for x, n, col in ((190, "新潟県", (20, 80, 190)), (1080, "山形県", (20, 120, 50))):
    w = d.textlength(n, font=f)
    d.rounded_rectangle([x - w / 2 - 18, 350, x + w / 2 + 18, 436], 12, fill=col, outline=(255, 255, 255), width=5)
    d.text((x, 392), n, font=f, fill=(255, 255, 255), anchor="mm")
im.save(out, quality=93)
print(out)
