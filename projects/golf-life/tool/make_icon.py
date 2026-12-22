"""仮のアイコンを描いて ios の AppIcon 一式に書き出す。本番の絵ができたら使わなくなる。

python tool/make_icon.py
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).parent.parent / "ios/Runner/Assets.xcassets/AppIcon.appiconset"

S = 2048
im = Image.new("RGB", (S, S), "#9fd0e6")
d = ImageDraw.Draw(im)
# 丘とグリーン、旗、手前の球
d.ellipse([-700, 1000, 1900, 3000], fill="#4c8f5a")
d.ellipse([300, 1160, 2900, 3000], fill="#86bf6a")
d.ellipse([700, 1290, 1900, 1660], fill="#bfe39a")
d.ellipse([1190, 1420, 1410, 1500], fill="#17302b")
d.rectangle([1280, 330, 1320, 1465], fill="#17302b")
d.polygon([(1280, 330), (620, 540), (1280, 750)], fill="#cf3f31")
d.ellipse([500, 1420, 920, 1840], fill="#17302b")
d.ellipse([480, 1390, 900, 1810], fill="white")

for e in json.loads((OUT / "Contents.json").read_text(encoding="utf-8"))["images"]:
    px = round(float(e["size"].split("x")[0]) * int(e["scale"][0]))
    im.resize((px, px), Image.LANCZOS).save(OUT / e["filename"])
