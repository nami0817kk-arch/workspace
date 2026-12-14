"""本編のサムネイル(1280×720)。動画の 1 コマを下地に、大きな問いの字を左に重ねる。

python -m naze.thumb 下地.png out.jpg "1行目" "【強調】の2行目" [--sub "小さな添え書き"] [--circle x,y,半径]
--circle は見てほしい場所に赤い丸(1280×720 での位置)。型は docs/titles.md。
字は【】で囲んだところが黄色。左 6 割に収め、右は下地の絵を見せる。
下地は字幕の入っていないコマを使う(地形の回なら out/<回>/stills/s_####.png。stills の手順で描いたもの)。
"""
from __future__ import annotations

import argparse

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from . import overlay as ov

TW, TH = 1280, 720
BOLD = "C:/Windows/Fonts/meiryob.ttc"


def make(base: str, out: str, lines, sub: str = "", circle=None, focus=None, zoom: float = 1.0) -> str:
    """focus=(fx, fy) は下地の中の主役の位置(0〜1)。そこが右寄り(72%, 50%)に来るように切り出す。"""
    img = Image.open(base).convert("RGB")
    s = max(TW / img.width, TH / img.height) * zoom
    img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
    x0, y0 = (img.width - TW) // 2, (img.height - TH) // 2
    if focus:
        x0 = int(min(max(0, focus[0] * img.width - TW * 0.72), img.width - TW))
        y0 = int(min(max(0, focus[1] * img.height - TH * 0.5), img.height - TH))
    img = img.crop((x0, y0, x0 + TW, y0 + TH)).convert("RGBA")
    # 左から右へ薄れる紺の帯で字を立たせる
    grad = Image.new("L", (TW, 1))
    for x in range(TW):
        grad.putpixel((x, 0), int(230 * max(0.0, 1 - x / (TW * 0.72))))
    shade = Image.new("RGBA", (TW, TH), ov.NAVY + (0,))
    shade.putalpha(grad.resize((TW, TH)))
    img.alpha_composite(shade)
    dr = ImageDraw.Draw(img)
    if circle:
        cx, cy, r = circle
        dr.ellipse([cx - r - 3, cy - r - 3, cx + r + 3, cy + r + 3], outline=ov.NAVY, width=14)
        dr.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(235, 45, 45), width=9)
    text = "\n".join(lines)
    ov.rows(dr, text, TH * 0.47, 120, maxw=int(TW * 0.58), stroke=10, cx=TW * 0.32)
    if sub:
        ov.rows(dr, sub, TH * 0.88, 40, maxw=int(TW * 0.58), color=ov.DIM, stroke=6, cx=TW * 0.32)
    img.convert("RGB").save(out, quality=92)
    return out


def vivid(a, sat=1.3, con=1.12):
    """色とコントラストを強くする。"""
    h = cv2.cvtColor(a, cv2.COLOR_RGB2HSV).astype(np.float32)
    h[..., 1] *= sat
    h[..., 2] = (h[..., 2] - 110) * con + 128
    return cv2.cvtColor(np.clip(h, 0, 255).astype(np.uint8), cv2.COLOR_HSV2RGB)


def word(img, xy, s, size, fill, edge, w2=26, w1=12, slant=-3.0):
    """二重のふち(外は白か黒、内は濃い色)の大きな字を、少し傾けて置く。xy は左上。"""
    f = ImageFont.truetype(BOLD, size)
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
    sh = Image.new("L", img.size, 0)                              # 字の大きさの枠でぼかすと、影が四角く切れる
    sh.paste(L.split()[3], (xy[0] + 10, xy[1] + 14))
    dark = Image.new("RGBA", img.size, (0, 0, 0, 255))
    dark.putalpha(sh.filter(ImageFilter.GaussianBlur(10)).point(lambda v: v * 190 // 255))
    img.alpha_composite(dark)
    img.alpha_composite(L, xy)


def bold(base: str, out: str, top: str, ask: str, main_: str) -> str:
    """派手な型(2026-12-14、オランダの回で決定)。下地は Gemini の迫力のある絵。上に題材の名前、下に「なぜ」と大事な語(黄色)。線や添え書きは足さない。"""
    b = Image.open(base).convert("RGB")
    s = max(TW / b.width, TH / b.height)
    b = b.resize((round(b.width * s), round(b.height * s)), Image.LANCZOS)
    x, y = (b.width - TW) // 2, (b.height - TH) // 2
    im = Image.fromarray(vivid(np.asarray(b.crop((x, y, x + TW, y + TH))))).convert("RGBA")

    def fit(t, size, width):
        return min(size, int(size * width / ImageFont.truetype(BOLD, size).getlength(t)))
    navy, red, white = (10, 20, 60), (226, 20, 30), (255, 255, 255)
    word(im, (12, 4), top, fit(top, 186, 1140), white, (navy, navy), 18, 18)
    a = fit(ask, 132, 300)
    word(im, (8, 520), ask, a, white, (red, red), 18, 18, 0)
    left = int(ImageFont.truetype(BOLD, a).getlength(ask)) + 36
    z = fit(main_, 178, TW - left - 60)
    word(im, (left, 496 + (178 - z) // 2), main_, z, (255, 226, 0), (red, white), 24, 14, 0)
    im.convert("RGB").save(out, quality=93)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("base")
    ap.add_argument("out")
    ap.add_argument("lines", nargs="+")
    ap.add_argument("--sub", default="")
    ap.add_argument("--circle", default="")
    ap.add_argument("--focus", default="", help="主役の位置 fx,fy(下地の 0〜1)。右寄りに来るように切り出す")
    ap.add_argument("--zoom", type=float, default=1.0)
    ap.add_argument("--bold", action="store_true", help='派手な型: python -m naze.thumb 絵.jpg out.jpg オランダ なぜ 海より低い --bold')
    a = ap.parse_args()
    if a.bold:
        print(bold(a.base, a.out, *a.lines))
        return
    c = tuple(float(v) for v in a.circle.split(",")) if a.circle else None
    f = tuple(float(v) for v in a.focus.split(",")) if a.focus else None
    print(make(a.base, a.out, a.lines, a.sub, c, f, a.zoom))


if __name__ == "__main__":
    main()
