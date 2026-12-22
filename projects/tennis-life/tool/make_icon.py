"""仮のアイコンを描いて ios の AppIcon 一式に書き出す。本番の絵ができたら使わなくなる。

python tool/make_icon.py
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).parent.parent / "ios/Runner/Assets.xcassets/AppIcon.appiconset"

S = 2048
im = Image.new("RGB", (S, S), "#1f5f9e")
d = ImageDraw.Draw(im)
# コートの角と、その内側で弾む球
d.rectangle([0, 0, S, 430], fill="#33703a")
d.rectangle([0, 0, 430, S], fill="#33703a")
d.rectangle([400, 400, S, 480], fill="white")
d.rectangle([400, 400, 480, S], fill="white")
d.ellipse([800, 890, 1780, 1870], fill="#174a7c")
d.ellipse([700, 700, 1680, 1680], fill="#d9ee4a")
ball = Image.new("L", (S, S), 0)
ImageDraw.Draw(ball).ellipse([700, 700, 1680, 1680], fill=255)
seam = Image.new("RGB", (S, S), "#d9ee4a")
sd = ImageDraw.Draw(seam)
sd.ellipse([80, 560, 1000, 1480], outline="white", width=56)
sd.ellipse([1380, 900, 2300, 1820], outline="white", width=56)
im.paste(seam, mask=ball)

for e in json.loads((OUT / "Contents.json").read_text(encoding="utf-8"))["images"]:
    px = round(float(e["size"].split("x")[0]) * int(e["scale"][0]))
    im.resize((px, px), Image.LANCZOS).save(OUT / e["filename"])
