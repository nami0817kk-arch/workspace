"""下見の一覧 pre.jpg を、見やすい大きさに分ける。 python tools/presplit.py out/<題材>_short1/pre.jpg [1 枚あたりの段数]"""
import sys
from pathlib import Path

from PIL import Image

p, rows = Path(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 4
im = Image.open(p)
for i, y in enumerate(range(0, im.height, 448 * rows)):
    q = p.with_name(f"{p.stem}_{i + 1}.jpg")
    im.crop((0, y, im.width, min(im.height, y + 448 * rows))).save(q, quality=85)
    print(q)
