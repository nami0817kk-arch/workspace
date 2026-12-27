"""南極の回のサムネ。下地は自分で描いた南極点の上からの地図と、パース―ブエノスアイレスの最短の道(南極大陸の上を通る)。字は謎(「南極の上は近道」「なぜ飛ばない？」)。"""
import sys
import types
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R), str(H_)]
from naze.thumb import vivid, word  # noqa: E402
import scene  # noqa: E402
from naze.config import H, W  # noqa: E402

out = R / "out" / "nankyoku" / "thumb.jpg"


def base():
    st = dict(k=5.0, cx=1010., cy=500., pole=0, ttl=0, pb=1)
    c = types.SimpleNamespace(active=lambda *a, **k: [], t=3.0, seg={"scene": {"st": st}, "fx": [], "start": 10.0, "lines": [], "text": ""}, W=W, H=H)
    img = Image.new("RGB", (W, H))
    scene.draw_pole(img, 3.0, c)
    return img.resize((1280, 720), Image.LANCZOS)


if __name__ == "__main__":
    im = base()
    im.paste(im.crop((0, 596, 1280, 606)).resize((1280, 124)), (0, 596))     # 出典の小さな字を消す(サムネは下の字で隠す)
    im = Image.fromarray(vivid(np.asarray(im), 1.2, 1.1)).convert("RGBA")
    navy, red, white, yel = (10, 20, 60), (226, 20, 30), (255, 255, 255), (255, 226, 0)
    word(im, (14, 0), "南極の上は近道", 120, white, (navy, navy), 16, 16)
    word(im, (8, 560), "なぜ飛ばない？", 128, yel, (red, white), 22, 13, 0)
    im = im.convert("RGB")
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, quality=93)
    print(out)
