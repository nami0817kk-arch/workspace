# 焼いた絵を1つの art.js にまとめる（アプリの中では、別のファイルの絵を立体に貼れないため）
#   python tool/golf/pack.py <芝の絵の所 build/tex> <trees.py と rocks.py の出した所> <Poly Haven の素材の置き場>
import base64, io, json, re, sys
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
D, B, P = sys.argv[1:4]; out = []
def put(name, im, **k): b = io.BytesIO(); im.save(b, **k); out.append(f"{name}: 'data:image/{k['format'].lower()};base64,{base64.b64encode(b.getvalue()).decode()}'"); print(name, im.size, len(b.getvalue()) // 1024, 'KB')
lum = lambda c: (c * [.3, .59, .11]).sum(-1, keepdims=True)

# 木と茂みの一覧。cells は [左, 上, 幅, 高さ, 絵の縦が木の高さの何倍か]（0〜1、上が0）、views は方向の数
W, H = 4096, 2816; sheet = np.zeros((H, W, 4), np.float32); size = {m[1]: (float(m[2]), float(m[3])) for m in re.finditer(r'SIZE (\w+) height (\S+) top (\S+)', open(B + '/size.txt').read())}; cells = {}
def cell(name, x, y, w, h, n, gain, gamma, sat, warm=(1, 1, 1)):
    for k in range(n):
        a = np.asarray(Image.open(f'{B}/{name}_{k}.png').convert('RGBA')).astype(np.float32) / 255; c = a[..., :3] ** gamma * gain * np.array(warm); l = lum(c); c = np.clip(l + (c - l) * sat, 0, 1); al = a[..., 3:]
        mean = (c * al).sum((0, 1)) / al.sum(); c = c * al + mean * (1 - al) * .8; sheet[y:y + h, x + k * w:x + k * w + w] = np.concatenate([c, al], 2)
    cells[name] = [x / W, y / H, w / W, h / H, size[name][0] / size[name][1], n]
for i, g in enumerate((1.2, 1.2, 1.15)): cell(f'oak{i}', 0, 512 * i, 512, 512, 8, g, .84, 1.28, (.92, 1.03, .9))
cell('fir0', 0, 1536, 256, 640, 8, 1.25, .76, 1.05, (1, 1, .9)); cell('fir1', 2048, 1536, 256, 640, 8, 1.25, .76, 1.05, (1, 1, .9)); cell('fir2', 0, 2176, 256, 640, 8, 1.15, .8, 1.05, (1, 1, .9))
for i, n in enumerate(('bush0', 'bush1', 'bloom', 'reed')): cell(n, 2048 + 512 * i, 2176, 512, 320, 1, 1.05, .9, 1.15)
a = np.asarray(Image.open(f'{B}/bloom_0.png').convert('RGBA')).astype(np.float32) / 255; r = a.copy()  # 花の色ちがい
hot = np.clip((a[..., 0] - a[..., 1] * 1.25) * 6, 0, 1)[..., None]
for i, tone in enumerate(((1, .30, .55), (.98, .95, .98), (.62, .34, .95))):
    c = a[..., :3] * (1 - hot) + a[..., :1] * np.array(tone) * hot * 1.1; al = a[..., 3:]; sheet[2496:2816, 2048 + 512 * i:2560 + 512 * i] = np.concatenate([np.clip(c, 0, 1) * al + np.array([.2, .28, .1]) * (1 - al), al], 2); cells[f'bloom{i + 1}'] = [(2048 + 512 * i) / W, 2496 / H, 512 / W, 320 / H, cells['bloom'][4], 1]
put('trees', Image.fromarray((np.clip(sheet, 0, 1) * 255).round().astype(np.uint8)), format='WEBP', quality=80, method=6, exact=True)

# 空。太陽（絵の横 2437/4096）がゲームの左うしろに来るように回し、前の半分・高さ60度までを使う
a = np.asarray(Image.open(P + '/sky_8k.jpg').convert('RGB')); w, h = a.shape[1], a.shape[0]; c = int((2437 / 4096 + 121.6 / 360) % 1 * w); a = np.roll(a, w // 2 - c, 1)[h // 6:h // 2, w // 4:w * 3 // 4].astype(np.float32) / 255
l = lum(a); s = np.clip((a.max(-1, keepdims=True) - a.min(-1, keepdims=True)) * 2.6, 0, 1)  # 青い所ほど、紫みを抜いて澄んだ青へ
a = a * (1 - s) + np.concatenate([a[..., :1] * .62, a[..., 1:2] * 1.12 + .02, a[..., 2:] * 1.18 + .05], 2) * s; a = np.clip(a * 1.07, 0, 1); a = np.clip(a + (a - .5) * .10 * (1 - s), 0, 1)
put('sky', Image.fromarray((a * 255).round().astype(np.uint8)), format='WEBP', quality=80, method=6)

g = Image.open(f'{D}/grass.png').convert('RGB').resize((512, 512), Image.BOX); put('grass', g, format='JPEG', quality=86); mean = np.asarray(g).astype(float).mean((0, 1)) / 255
for n, src in (('stone', 'boulder_01'), ('crag', 'namaqualand_cliff_02')): put(n, Image.open(f'{P}/{src}/textures/{src}_diff_1k.jpg').convert('RGB').resize((512, 512), Image.LANCZOS), format='WEBP', quality=80)
rocks = json.load(open(B + '/rocks.json'))
def b64(a, t): return "'" + base64.b64encode(np.asarray(a, t).tobytes()).decode() + "'"
R = ', '.join(f"{k}: {{ p: {b64(np.array(v['p']) * 1000, '<i2')}, n: {b64(np.array(v['n']) * 127, 'i1')}, u: {b64(np.clip(v['u'], 0, 1) * 65535, '<u2')}, i: {b64(v['i'], '<u2')} }}" for k, v in rocks.items())
open('assets/golf/art.js', 'w', encoding='utf-8', newline='\n').write("'use strict';\n// tool/golf/pack.py が作る。手で直さない\nconst ART = { " + ',\n'.join(out) + f",\ncells: {json.dumps(cells)},\nrocks: {{ {R} }},\ngrassMean: [{', '.join(f'{v ** 2.2:.4f}' for v in mean)}] }};\n")
