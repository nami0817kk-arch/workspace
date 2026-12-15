"""オクロの回のサムネ(2026-12-15「もっとこだわって」「画像を複数枚使う」→ 大きい絵＋小さい画像)。
下地は Gemini の絵(光る地下の岩)。右下に、人間が初めて作った原子炉(1942年 シカゴ、Melvin A. Miller の絵、PD)を枠付きで添える。"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

R = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R))
from naze.thumb import BOLD, bold  # noqa: E402

A, out = Path(__file__).parent / "assets", R / "out" / "oklo" / "thumb.jpg"
bold(str(A / "thumb_base.jpg"), str(out), "人類より前に", "なぜ", "原子炉")
im = Image.open(out).convert("RGB")
cp = Image.open(A / "cp1.jpg").convert("RGB")
cp = ImageOps.autocontrast(cp.crop((0, 300, 1760, 1430)), cutoff=1)                 # 原子炉の積み木と梯子。右下の署名は外す
cp = ImageOps.fit(cp, (330, 218), Image.LANCZOS)
x, y = 896, 470
d = ImageDraw.Draw(im)
d.rectangle([x - 12, y - 12, x + 342, y + 230], fill=(255, 255, 255))
d.rectangle([x - 18, y - 18, x + 348, y + 236], outline=(10, 20, 60), width=6)
im.paste(cp, (x, y))
f = ImageFont.truetype(BOLD, 34)
lab = "人類の原子炉 1942年"
w = d.textlength(lab, font=f)
d.rounded_rectangle([x + 165 - w / 2 - 16, y - 72, x + 165 + w / 2 + 16, y - 22], 10, fill=(10, 20, 60))
d.text((x + 165, y - 47), lab, font=f, fill=(255, 255, 255), anchor="mm")
lab2 = "20億年前の岩"                                                   # 2026-12-15「さしもじも利用」: 光る岩にも札
f2 = ImageFont.truetype(BOLD, 46)
w2, cx, cy = d.textlength(lab2, font=f2), 560, 300
d.rounded_rectangle([cx - w2 / 2 - 18, cy - 34, cx + w2 / 2 + 18, cy + 34], 12, fill=(226, 20, 30), outline=(255, 255, 255), width=4)
d.text((cx, cy), lab2, font=f2, fill=(255, 255, 255), anchor="mm")
d.line([(cx + 90, cy + 36), (690, 392)], fill=(255, 255, 255), width=6)
im.save(out, quality=93)
print(out)
