"""試合の音を作る。python tool/golf/sound.py
元は dev/game-assets/golf-life/sound/dl（freesound.org の CC0。番号がファイル名）
  75203 Golf 1.wav（zolopher）／638884 Golf Swing（jcampbe8）／119451 Golf Ball Putt.wav（lmbubec）
  21878 golf_putting.wav（inbeeld）／593482 Golf ball in hole.wav（Scottrex05）
  32260 smallcrowd.wav（moxobna）／116769 golfclap.aif（mattheos）／124996 aww.wav（phmiller42）
"""
import base64, io, pathlib, subprocess, wave
import imageio_ffmpeg
import numpy as np

R = 44100
ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = pathlib.Path.home() / 'dev/game-assets/golf-life/sound/dl'
FF = imageio_ffmpeg.get_ffmpeg_exe()


def ff(args, data=None):
    return subprocess.run([FF, '-v', 'error', *args], input=data, capture_output=True, check=True).stdout


def load(n, a=0, b=None, af='anull'):
    x = np.frombuffer(ff(['-i', str(SRC / f'{n}.mp3'), '-af', af, '-ac', '1', '-ar', str(R), '-f', 'f32le', '-']), np.float32).copy()
    return x[int(a * R):b and int(b * R)]


def shape(x, fade, peak=.9, head=.002):
    n, h = int(fade * R), int(head * R)
    x = x - x.mean()
    x[:h] *= np.linspace(0, 1, h)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    return x * peak / abs(x).max()


def hit(x, long, before=.004):
    """当たった瞬間の直前で切る。頭が空くと、画面より音が遅れる"""
    i = int(np.argmax(abs(x) > .5 * abs(x).max()))
    return shape(x[max(0, i - int(before * R)):i + int(long * R)], long * .6)


def wav(x):
    f = io.BytesIO()
    with wave.open(f, 'wb') as w:
        w.setparams((1, 2, R, 0, 'NONE', ''))
        w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
    return f.getvalue()


def mp3(x):
    return ff(['-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-b:a', '80k', '-f', 'mp3', '-'], x.astype('<f4').tobytes())


rattle, thud = shape(load(21878, .40, 1.35, 'highpass=f=250,afftdn=nr=18'), .4), shape(load(593482, 4.32, 4.75), .25)
rattle[:len(thud)] += thud * .5
OUT = {
    'drive': wav(hit(load(75203), .36)), 'iron': wav(hit(load(638884, 2.3), .26)), 'putt': wav(hit(load(119451, .5), .22)),
    'cup': wav(shape(rattle, .3)),
    'cheer': mp3(shape(load(32260, .45), 1.6, head=.1)), 'clap': mp3(shape(load(116769, 0, 4.6), 1.6)), 'aww': mp3(shape(load(124996, .05, 1.9), .5, head=.05)),
}
for k, v in OUT.items():
    print(k, len(v) // 1024, 'KB')
(ROOT / 'assets/golf/sound.js').write_text('// 手で直さない。tool/golf/sound.py が作る\nconst SOUND = {' + ', '.join(f"{k}: '{base64.b64encode(v).decode()}'" for k, v in OUT.items()) + '};\n', encoding='utf8', newline='\n')
