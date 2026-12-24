"""背景の絵（FLUX.1 schnell で作った木・草・雲・山）の余白を抜き、3Dに貼る大きさの webp にする。
  python tool/race3d/art.py <元の絵のフォルダ>
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
SRC, OUT = Path(sys.argv[1]), Path(__file__).parent / 'art'
ramp = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1)

def save(name, rgb, a, size, crop=True, fade=1):
    # 縁に元の背景色が残らないよう、中の色を外へにじませる
    a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)), float) / 255
    solid = (a > .9)[..., None]; w, c = solid.astype(float), rgb * solid
    for r in (2, 4, 8, 16, 32):
        bl = lambda x: np.asarray(Image.fromarray(np.clip(x, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float)
        cb, wb = bl(c), bl((w[..., 0] * 255)) / 255; f = (w[..., 0] < .5) & (wb > .03); c[f] = cb[f] / wb[f][:, None]; w[f] = 1
    im = Image.fromarray(np.dstack([np.clip(c, 0, 255), a * fade * 255]).astype(np.uint8), 'RGBA')
    if crop: im = im.crop(im.getchannel('A').point(lambda v: 255 * (v > 90)).getbbox())
    im = im.resize(size, Image.LANCZOS); im.save(OUT / f'{name}.webp', quality=82, method=6); print(name, im.size, (OUT / f'{name}.webp').stat().st_size // 1024, 'KB')

load = lambda n: np.asarray(Image.open(SRC / f'{n}.jpg').convert('RGB'), float)
for n, src, size in [('cedar0', 'cedar0', (512, 640)), ('cedar1', 'cedar1', (512, 640)), ('oak', 'oak0', (512, 576)), ('bush', 'bush0', (512, 448)), ('leaf', 'leaf1', (512, 448))]:
    x = load(src); lo = x.min(2); a = 1 - ramp(lo, 165, 205)
    if n != 'leaf':     # 地面に落ちた影を消す
        low = np.linspace(0, 1, len(x))[:, None] > .86; a = np.where(low & (x[..., 2] > x[..., 0] - 4) & (lo > 60), 0, a)
    else:     # 絵の端で切れた枝葉を、葉の大きさのでこぼこで落とす
        h, w = a.shape; r = Image.fromarray(np.random.default_rng(3).integers(0, 255, (h // 26, w // 26), np.uint8)).resize((w, h), Image.NEAREST); r = np.asarray(r.rotate(37, Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)), float) / 255
        Y, X = np.mgrid[:h, :w]; a = a * (((X / w - .52) / .50) ** 2 + ((Y / h - .42) / .46) ** 2 < 1.05 - r * .55)
    save(n, x, a, size)
for n, src in [('cloud0', 'sky0'), ('cloud1', 'sky2')]:
    x = load(src); sat = 1 - x.min(2) / np.maximum(x.max(2), 1); a = 1 - ramp(sat, .42, .62); y = np.linspace(0, 1, len(x))[:, None]; u = np.linspace(0, 1, x.shape[1])[None]
    soft = lambda v: v * v * (3 - 2 * v); fade = soft(ramp(1 - y, 0, .22)) * soft(ramp(u, 0, .24)) * soft(ramp(1 - u, 0, .24))
    if n == 'cloud1': a = a * (y > .36)
    save(n, x, a, (640, 512), False, fade)
x = load('mount2'); x = x + (np.array([176, 218, 240.]) - x) * .38; h = len(x); x = x[int(h * .36):int(h * .86)]; y = np.linspace(0, 1, len(x))[:, None]; save('mount', x, np.repeat(ramp(y, 0, .10), x.shape[1], 1), (1024, 512), False)
