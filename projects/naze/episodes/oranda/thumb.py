"""オランダの回のサムネ(派手め。2026-12-14「もう少し派手に」)。python episodes/oranda/thumb.py → out/oranda/thumb.jpg"""
import os
import sys
from pathlib import Path

os.environ["NAZE_ASPECT"] = "landscape"
R = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(R), str(Path(__file__).parent)]
import cv2  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter, ImageFont  # noqa: E402
import scene as S  # noqa: E402

O = R / "out" / "oranda"
TW, TH = 1280, 720
YEL, RED, WHITE = (255, 226, 0), (226, 20, 30), (255, 255, 255)


def vivid(a, sat=1.5, con=1.2):
    h = cv2.cvtColor(a, cv2.COLOR_RGB2HSV).astype(np.float32)
    h[..., 1] *= sat
    h[..., 2] = (h[..., 2] - 110) * con + 128
    return cv2.cvtColor(np.clip(h, 0, 255).astype(np.uint8), cv2.COLOR_HSV2RGB)


def word(img, xy, s, size, fill, edge, w2=26, w1=12, slant=-3.0):
    """二重のふち(外は白か黒、内は濃い色)の大きな字を、少し傾けて置く。xy は左上。"""
    f = ImageFont.truetype("C:/Windows/Fonts/meiryob.ttc", size)
    L = Image.new("RGBA", (TW * 2, size * 2), (0, 0, 0, 0))
    M = Image.new("L", L.size, 0)
    ImageDraw.Draw(M).text((60, size * 0.3), s, font=f, fill=255)
    m = np.asarray(M)
    for col, w in ((edge[1], w2), (edge[0], w1), (fill, 0)):      # ふちは字の形をふとらせて作る(stroke だと字の中に小さな穴が残った)
        q = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (w * 2 + 1,) * 2)) if w else m
        if w:
            q = cv2.morphologyEx(q, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
        L.paste(col + (255,), (0, 0), Image.fromarray(q))
    L = L.crop(L.getbbox()).rotate(-slant, expand=True, resample=Image.BICUBIC)
    sh = Image.new("RGBA", L.size, (0, 0, 0, 0))
    sh.paste((0, 0, 0, 190), (0, 0), L.split()[3])
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)), (xy[0] + 10, xy[1] + 14))
    img.alpha_composite(L, xy)


def text(img):
    word(img, (14, 10), "オランダ", 176, WHITE, ((10, 20, 60), (10, 20, 60)), 18, 18)
    word(img, (14, 222), "なぜ", 150, WHITE, (RED, RED), 18, 18)
    word(img, (8, 440), "海より低い", 196, YEL, (RED, WHITE), 24, 14)


if __name__ == "__main__":
    O.mkdir(parents=True, exist_ok=True)
    a, _ = S.land_map(dict(S.NL0, x=88, y=478, w=205, L=0.0, ex=9), 2.0)
    im = Image.fromarray(cv2.resize(vivid(a, 1.55, 1.35), (TW, TH), interpolation=cv2.INTER_AREA)).convert("RGBA")
    text(im)
    im.convert("RGB").save(O / "thumb.jpg", quality=93)
