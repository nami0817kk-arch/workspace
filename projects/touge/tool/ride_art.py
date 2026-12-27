"""こぐ絵（ride_ up_ low_ X.webp）を作る。3Dの体（頭なし）に、会話の絵 cut_X.webp の顔とヘルメットを乗せる
  python tool/ride_art.py <sprite.mjs で描いたフォルダ>
フォルダの中身（part は sprite.js）: ride_X up_X low_X .png と .json（頭の位置 sprite.at）は part:'body'、cap_X.png は {view:'cap', frames:1, size:800, part:'cap'}
  ほかの学校は foeNu foeNl（体）と capN（頭の色は sprite.mjs の先頭）。できた foeN?.png を tool/way_art.py の元の絵のフォルダへ置く
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
SRC, G = Path(sys.argv[1]), Path(__file__).parents[1] / 'assets/game'
# 会話の絵（640角）での 顔の左端・耳の右端・ヘルメットのふち・あご(x, y)
FACE = dict(ace=(214, 440, 168, 286, 387), hayase=(206, 446, 186, 292, 393), asahina=(214, 432, 158, 288, 356), kijima=(206, 440, 166, 288, 388),
            iguchi=(206, 444, 182, 290, 390), togawa=(205, 444, 160, 316, 349), kusunoki=(212, 444, 172, 296, 379), ashida=(200, 447, 180, 300, 404))
BIG, TURN = .47, dict(ride=6, up=2, low=-7)  # 会話の絵からの縮め方（体に対して少し大きい頭）、姿勢ごとの傾き

FOE = {'foe0': ('kusunoki', (262, 352, 238), None), 'foe1': ('togawa', (271, 371, 215), (18, 120, 60)), 'foe2': ('ace', (253, 340, 247), (12, 90, 40))}  # 借りる顔、目(左x, 右x, y)、髪の色

def shades(im, n):  # ほかの学校は、濃いサングラスで顔を隠す
    _, (l, r, y), hair = FOE[n]
    if hair: a = im.getchannel('A'); q = np.asarray(im.convert('RGB').convert('HSV')).astype(int); dark = (q[..., 2] < 95) & (np.mgrid[:640, :640][0] < y - 28); q[dark] = np.stack([np.full(dark.sum(), hair[0]), np.full(dark.sum(), hair[1]), np.clip(q[..., 2][dark] + hair[2], 0, 255)], 1); im = Image.fromarray(q.astype(np.uint8), 'HSV').convert('RGBA'); im.putalpha(a)
    d = ImageDraw.Draw(im); m = (l + r) // 2 - 8; d.line([(r + 30, y - 10), (r + 78, y - 4)], fill='#14181c', width=11); d.polygon([(l - 44, y - 24), (r + 40, y - 26), (r + 34, y + 12), (r + 2, y + 32), (m + 22, y + 22), (m, y + 4), (m - 20, y + 22), (l - 14, y + 30), (l - 40, y + 10)], fill='#14181c'); d.polygon([(l - 30, y - 16), (l - 6, y - 17), (l - 20, y + 14), (l - 30, y + 8)], fill='#6f8796'); d.polygon([(r - 14, y - 18), (r + 10, y - 19), (r - 4, y + 18), (r - 18, y + 12)], fill='#6f8796'); return im

def head(n):
    l, r, brim, cx, cy = FACE[FOE[n][0] if n in FOE else n]; im = Image.open(G / f'cut_{FOE[n][0] if n in FOE else n}.webp').convert('RGBA'); h, s, _ = [np.asarray(c, float) for c in im.convert('RGB').convert('HSV').split()]; a = np.asarray(im.getchannel('A'), float).copy()
    y, x = np.mgrid[:640, :640]
    a[y > cy + 7 - ((x - cx) / 90) ** 2 * 6] = 0; a[(h > 100) & (h < 135) & (s > 70) & (y > cy - 60)] = 0; a[(x < cx - 6) & (y > cy + 5 - (cx - 6 - x) * .75)] = 0  # 首とえりは、体の絵のほうを見せる
    a[y < brim + 4] = 0
    m = Image.fromarray(a.astype(np.uint8)); im.putalpha(m); seed = Image.fromarray(((a > 60) * 255).astype(np.uint8)).copy(); ImageDraw.floodfill(seed, (cx, cy - 60), 128); keep = Image.fromarray(((np.asarray(seed) == 128) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)); im.putalpha(Image.fromarray(np.minimum(a, np.asarray(keep)).astype(np.uint8)))  # 離れて残ったかけらを消す
    if n in FOE: im = shades(im, n)
    d = ImageDraw.Draw(im); ear = r - 34  # あごひも
    for p in ([(ear - 22, brim), (ear - 16, cy - 78), (cx + 34, cy - 2)], [(ear + 16, brim + 20), (ear - 16, cy - 78)]): d.line(p, fill='#14181c', width=7, joint='curve')
    c = Image.open(SRC / f'cap_{n}.png').convert('RGBA'); c = c.crop(c.getbbox()); w = int((r - l) * 1.16); c = c.resize((w, int(c.height * w / c.width * 1.06)), Image.LANCZOS); im.alpha_composite(c, (l - int(w * .055), max(0, brim + 24 - c.height)))
    return im, cx, cy

if __name__ == '__main__':
    for n in [*FACE, *FOE]:
        im, cx, cy = head(n)
        for p, turn in ({'u': TURN['up'], 'l': TURN['low']} if n in FOE else TURN).items():
            src = SRC / (n + p if n in FOE else f'{p}_{n}'); body = Image.open(src.with_suffix('.png')).convert('RGBA'); at = json.loads(src.with_suffix('.json').read_text()); w = body.height; out = Image.new('RGBA', body.size); k = BIG * w / 720; o = im.rotate(turn, Image.BICUBIC, center=(cx, cy)).resize((int(640 * k), int(640 * k)), Image.LANCZOS)
            for i, (x, y) in enumerate(at):
                f = body.crop((i * w, 0, i * w + w, w)); ImageDraw.Draw(f).rectangle((x - .07 * w, 0, x + .09 * w, y), fill=(0, 0, 0, 0)); layer = Image.new('RGBA', (w, w)); layer.paste(o, (round(x - .040 * w - cx * k), round(y + .040 * w - cy * k))); f.alpha_composite(layer); out.paste(f, (i * w, 0))
            if n in FOE: out.save(SRC / f'art_{n}{p}.png'); continue
            q = G / f'{p}_{n}.webp'; out.resize((3600, 360), Image.LANCZOS).save(q, quality=60, alpha_quality=55, method=6)
        print(n, flush=True)
