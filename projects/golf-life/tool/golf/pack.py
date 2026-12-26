# 焼いた絵を1つの art.js にまとめる（アプリの中では、別のファイルの絵を立体に貼れないため）。  python tool/golf/pack.py build/tex
import base64, io, sys
import numpy as np
from PIL import Image
D = sys.argv[1]; out = []
def put(name, im, **k): b = io.BytesIO(); im.save(b, **k); out.append(f"{name}: 'data:image/{k['format'].lower()};base64,{base64.b64encode(b.getvalue()).decode()}'"); print(name, im.size, len(b.getvalue()) // 1024, 'KB')
for n in ('leaf', 'pine'):
    a = np.asarray(Image.open(f'{D}/{n}.png').convert('RGBA').resize((384, 384), Image.LANCZOS)).astype(float); m = a[..., 3:] / 255; mean = (a[..., :3] * m).sum((0, 1)) / m.sum(); a[..., :3] = a[..., :3] * m + mean * (1 - m)  # 透ける所の色を葉の色にして、黒いふちを防ぐ
    put(n, Image.fromarray(a.round().astype(np.uint8)), format='PNG', optimize=True)
g = Image.open(f'{D}/grass.png').convert('RGB').resize((512, 512), Image.BOX); put('grass', g, format='JPEG', quality=86); mean = np.asarray(g).astype(float).mean((0, 1)) / 255
put('sky', Image.open(f'{D}/sky.png').convert('RGB'), format='JPEG', quality=90)
open('assets/golf/art.js', 'w', encoding='utf-8', newline='\n').write("'use strict';\n// tool/golf/pack.py が作る。手で直さない\nconst ART = { " + ',\n'.join(out) + f",\ngrassMean: [{', '.join(f'{v ** 2.2:.4f}' for v in mean)}] }};\n")
