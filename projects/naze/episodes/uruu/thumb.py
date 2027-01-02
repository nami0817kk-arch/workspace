"""うるう秒の回のサムネ。下地は自分で描いた朝焼けと、8:59:60 を指す時計。字は「1分が 61秒」。"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

H_ = Path(__file__).resolve().parent
R = H_.parents[1]
sys.path[:0] = [str(R), str(H_)]
import scene as S  # noqa: E402
from naze.thumb import vivid, word  # noqa: E402

out = R / "out" / "uruu" / "thumb.jpg"

if __name__ == "__main__":
    W, Ht = 1280, 720
    g = np.linspace(0, 1, Ht, dtype=np.float32)[:, None, None]
    a = np.array((20, 30, 90), np.float32) * (1 - g) + np.array((255, 130, 50), np.float32) * g
    im = Image.fromarray((a * np.ones((1, W, 1), np.float32)).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle([50, 60, 1230, 380], 34, fill=(8, 10, 18, 255), outline=(235, 60, 50), width=10)
    L = Image.new("RGBA", im.size, (0, 0, 0, 0))
    S.digits(L, (640, 220), "8:59:60", 236, (255, 214, 110), 1.0, .04, hot=2)
    im = Image.alpha_composite(Image.alpha_composite(im, L.filter(ImageFilter.GaussianBlur(14))), L)
    im = Image.fromarray(vivid(np.asarray(im.convert("RGB")), 1.1, 1.05)).convert("RGBA")
    navy, white, yel = (10, 20, 60), (255, 255, 255), (255, 226, 0)
    word(im, (20, 440), "1分が", 190, white, (navy, navy), 20, 20)
    word(im, (570, 395), "61秒", 262, yel, (navy, navy), 24, 24)
    out.parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(out, quality=93)
    print(out, im.size)
