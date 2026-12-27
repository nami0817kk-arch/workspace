"""大会の横から見る道（assets/game/way.js）の絵を作る。元は FLUX.1 schnell（Cloudflare 無料枠）
  python tool/way_art.py <元の絵のフォルダ>
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps
SRC, G, ART = Path(sys.argv[1]), Path(__file__).parents[1] / 'assets/game', Path(__file__).parent / 'race3d/art'
load = lambda n: Image.open(SRC / f'{n}.png').convert('RGB').resize((1024, 1024))

def out(n, im, q=80):
    im.save(G / f'w_{n}.webp', quality=q, method=6); print(n, im.size, (G / f'w_{n}.webp').stat().st_size // 1024, 'KB')

def loop(im):  # 左右を返した絵とつなぐ。ぼかして重ねると山が透け、切ってつなぐと崖になる
    o = Image.new(im.mode, (im.width * 2, im.height)); o.paste(im, (0, 0)); o.paste(ImageOps.mirror(im), (im.width, 0)); return o

def hue(im, f):  # 緑の所だけ色を変える
    h, s, v = [np.asarray(c, float) for c in im.convert('RGB').convert('HSV').split()]; g = (h > 28) & (h < 125) & (s > 40)
    h2, s2, v2 = f(h, s, v); r = Image.merge('HSV', [Image.fromarray(np.clip(np.where(g, a, b), 0, 255).astype(np.uint8)) for a, b in ((h2, h), (s2, s), (v2, v))]).convert('RGB')
    if im.mode == 'RGBA': r.putalpha(im.getchannel('A'))
    return r

def cut(im, white=236):  # 外側からつながった白だけを抜く
    a = im.copy(); mark = (255, 0, 255); W, H = a.size
    for p in [(x, y) for x in range(0, W, 16) for y in (0, H - 1)] + [(x, y) for y in range(0, H, 16) for x in (0, W - 1)]:
        if min(a.getpixel(p)) > white and a.getpixel(p) != mark: ImageDraw.floodfill(a, p, mark, thresh=24)
    m = Image.fromarray(((np.asarray(a) != mark).any(2) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.7)); o = im.copy(); o.putalpha(m); return o.crop(m.point(lambda v: 255 * (v > 90)).getbbox())

# 遠くの景色（つなぎ目は、空が青い所に置く。雲の上だと左右対称が目立つ）
p = loop(load('paddy').crop((0, 60, 1024, 690))); out('paddy', p); out('paddy_a', hue(p, lambda h, s, v: (h * .30 + 18, s * .85, v)))
out('river', loop(load('river').crop((0, 60, 1024, 556)))); a = loop(load('alps').crop((0, 90, 520, 880))); out('alps', a)
# 道ばた
t = load('town').crop((200, 230, 1024, 800)); t = cut(t); out('town', t)
for i in (0, 1): c = cut(load(f'crowd{i}')); out(f'crowd{i}', c.resize((int(c.width * 300 / c.height), 300), Image.LANCZOS))
c = cut(load('grass'), 225); x = np.asarray(c).copy(); w = x[..., :3].min(2) > 215; big = np.asarray(Image.fromarray((w * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(15))) > 0; x[..., 3][w & big & (np.arange(len(x))[:, None] < len(x) * .5)] = 0; c = Image.fromarray(x, 'RGBA'); out('grass', c.resize((640, int(c.height * 640 / c.width)), Image.LANCZOS))
for n in ('cedar0', 'cedar1', 'bush'): im = Image.open(ART / f'{n}.webp').convert('RGBA'); out(n, im.resize((im.width * 3 // 4, im.height * 3 // 4), Image.LANCZOS))
oak = Image.open(ART / 'oak.webp').convert('RGBA').resize((384, 432), Image.LANCZOS)
out('oak', oak); out('oak_a', hue(oak, lambda h, s, v: (h * .28 + 2, s * 1.0, v * 1.1))); out('oak_s', hue(oak, lambda h, s, v: (h * 0 + 236, s * .30, v * .45 + 140)))
# ほかの学校の選手（sprite.mjs で描いた立ちこぎ u と伏せる l。tool/ride_art.py が出す art_foe0u.png などを、元の絵のフォルダに置く）：緑の所を灰色にした絵と、塗る所の型
for f in sorted(SRC.glob('art_foe*.png')):
    n = f.stem[4:]; im = Image.open(f).convert('RGBA').resize((2000, 200), Image.LANCZOS); h, s, v = [np.asarray(c, float) for c in im.convert('RGB').convert('HSV').split()]; al = np.asarray(im.getchannel('A'))
    g = np.clip((s - 70) / 50, 0, 1) * ((h > 95) & (h < 135)); x = np.asarray(im.convert('RGB'), float); gray = np.clip(v * 1.5, 0, 255)[..., None]; x = x * (1 - g[..., None]) + gray * g[..., None]
    out(n, Image.fromarray(np.dstack([x, al]).astype(np.uint8), 'RGBA'), 60); out(n + '_m', Image.fromarray(np.dstack([np.full_like(x, 255), g * al]).astype(np.uint8), 'RGBA'), 50)
