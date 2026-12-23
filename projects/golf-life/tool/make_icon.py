"""題名の絵から親子の後ろ姿を切り出して、ios の AppIcon 一式に書き出す。

python tool/make_icon.py
"""
import json
from pathlib import Path

from PIL import Image, ImageEnhance

ROOT = Path(__file__).parent.parent
OUT = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"

im = Image.open(ROOT / "assets/art/title.webp").convert("RGB").crop((100, 1045, 520, 1465)).resize((1024, 1024), Image.LANCZOS)
# 小さくても人が沈まないように、色を濃くする
im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.45)).enhance(1.12)

for e in json.loads((OUT / "Contents.json").read_text(encoding="utf-8"))["images"]:
    px = round(float(e["size"].split("x")[0]) * int(e["scale"][0]))
    im.resize((px, px), Image.LANCZOS).save(OUT / e["filename"])
