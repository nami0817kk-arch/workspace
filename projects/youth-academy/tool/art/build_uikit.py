"""見た目の部品（夜のスタジアム。2026-11-28 ユーザー「全体的にボタンとかの質を上げたい、Gemini 使って」）。

art/ui_sheet1.jpg（ボタンの台4色＋押した形・カードの枠・タブの札）と
art/ui_sheet2.jpg（左の帯のアイコン8個）は Gemini で作った原本。黒の地から切り抜いて、
web/src/uikit.js（YA.UIKIT＝部品の data URI と、それを使う CSS）を書き出す。

  python tool/art/build_uikit.py
"""
import base64
import io
import json
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART = os.path.join(ROOT, 'art')
OUT = os.path.join(ART, 'out', 'ui')
os.makedirs(OUT, exist_ok=True)


def load(name):
    return np.asarray(Image.open(os.path.join(ART, name)).convert('RGB')).astype(int)


def uri(im):
    b = io.BytesIO()
    im.save(b, 'WEBP', quality=88, method=6)
    return 'data:image/webp;base64,' + base64.b64encode(b.getvalue()).decode()


def cut_solid(A, box, scale):
    """ボタン・枠：外側の黒だけを抜く（中の暗い色は残す）"""
    x0, y0, x1, y1 = box
    pad = 6
    sub = A[y0 - pad:y1 + pad, x0 - pad:x1 + pad]
    m = sub.max(axis=2) > 28
    m = ndimage.binary_closing(m, iterations=4)
    m = ndimage.binary_fill_holes(m)
    m = ndimage.binary_erosion(m, iterations=1)
    al = Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.2))
    im = Image.fromarray(sub.astype('uint8')).convert('RGBA')
    im.putalpha(al)
    im = im.crop(im.getbbox())
    return im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)


def cut_icon(A, s, px):
    """アイコン：明るさから透明度を作る（穴も抜ける）。正方形に置く"""
    y0, y1, x0, x1 = s[0].start - 4, s[0].stop + 4, s[1].start - 4, s[1].stop + 4
    sub = A[y0:y1, x0:x1]
    al = np.clip((sub.max(axis=2) - 20) * 255 / 60, 0, 255).astype('uint8')
    im = Image.fromarray(sub.astype('uint8')).convert('RGBA')
    im.putalpha(Image.fromarray(al))
    w, h = im.size
    S = max(w, h)
    can = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    can.paste(im, ((S - w) // 2, (S - h) // 2))
    return can.resize((px, px), Image.LANCZOS)


def main():
    parts = {}
    A = load('ui_sheet1.jpg')
    # シート1の座標（2720×1530）。上の段＝ふつう、下の段＝押した形
    btn = {'gold': 153, 'blue': 776, 'navy': 1401, 'red': 2024}
    for k, x in btn.items():
        parts['btn_' + k] = cut_solid(A, (x, 197, x + 543, 401), 0.5)
        parts['btn_' + k + '_on'] = cut_solid(A, (x, 492, x + 543, 686), 0.5)
    parts['card'] = cut_solid(A, (210, 787, 638, 1366), 0.5)
    parts['tab_on'] = cut_solid(A, (1455, 1002, 1990, 1142), 0.5)
    parts['tab_off'] = cut_solid(A, (1995, 1002, 2530, 1142), 0.5)

    B = load('ui_sheet2.jpg')
    m = ndimage.binary_closing(B.max(axis=2) > 28, iterations=6)
    lab, _ = ndimage.label(m)
    objs = [s for s in ndimage.find_objects(lab) if (s[0].stop - s[0].start) * (s[1].stop - s[1].start) > 100000]
    objs.sort(key=lambda s: (s[0].start > 780, s[1].start))
    names = ['home', 'players', 'train', 'match', 'club', 'lineage', 'help', 'more']
    assert len(objs) == 8, len(objs)
    for nm, s in zip(names, objs):
        parts['ic_' + nm] = cut_icon(B, s, 72)

    out = {}
    for k, im in parts.items():
        im.save(os.path.join(OUT, k + '.png'))
        out[k] = uri(im)
    js = ('// 自動生成：tool/art/build_uikit.py（art/ui_sheet*.jpg から）。手で直さない\n'
          '(function () {\n  const YA = (globalThis.YA = globalThis.YA || {});\n'
          '  YA.UIKIT = ' + json.dumps(out) + ';\n})();\n')
    p = os.path.join(ROOT, 'web', 'src', 'uikitdata.js')
    with open(p, 'w', encoding='utf-8', newline='\n') as f:
        f.write(js)
    print('書き出し', p, '%dKB' % (len(js) // 1024), {k: v.size for k, v in parts.items()})


if __name__ == '__main__':
    main()
