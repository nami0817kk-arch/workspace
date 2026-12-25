"""縦ショートの見本を組む: 声・真ん中の字幕・絵。 python three/vshort/sample.py コマのフォルダ 出力.mp4"""
import io
import json
import subprocess
import sys
import urllib.parse
import urllib.request
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FR, OUT = sys.argv[1:3]
LINES = [["深さ12キロの", "穴に、", "鉄の管を", "下ろすと、"], ["自分の", "重さで、", "ちぎれます。"], ["そこで、", "軽い", "アルミを", "つなぎました。"], ["でも、", "先の刃は、", "10メートルで", "すり減ります。"], ["だから、", "12キロぶん、", "ぜんぶ", "引き上げます。"]]
SAY = {"刃は": "ハは", "管を": "くだを"}
API = "http://127.0.0.1:50021/"


def post(u, b=b""):
    return urllib.request.urlopen(urllib.request.Request(API + u, data=b, headers={"Content-Type": "application/json"}, method="POST")).read()


pcm, cues, t, shots = [], [], .1, []
sr = 24000
pcm.append(np.zeros(int(sr * t), np.int16))
for ln in LINES:
    s = "".join(ln)
    for a, b in SAY.items():
        s = s.replace(a, b)
    q = json.loads(post("audio_query?speaker=21&text=" + urllib.parse.quote(s)))
    q.update(speedScale=1.18, prePhonemeLength=.03, postPhonemeLength=.12, outputSamplingRate=sr, outputStereo=False)
    a = np.frombuffer(wave.open(io.BytesIO(post("synthesis?speaker=21", json.dumps(q).encode()))).readframes(10 ** 8), np.int16)
    d, n = len(a) / sr, sum(len(x) for x in ln)
    shots.append([t if shots else 0, t + d])
    k = 0
    for w in ln:                                                 # 字数の割合で時刻を割りふる(見本なので目安)
        cues.append((t + d * k / n, t + d * (k + len(w)) / n, w.rstrip("、。")))
        k += len(w)
    pcm.append(a)
    t += d
pcm.append(np.zeros(int(sr * .5), np.int16))
wavp = OUT[:-4] + ".wav"
with wave.open(wavp, "wb") as w:
    w.setnchannels(1), w.setsampwidth(2), w.setframerate(sr)
    w.writeframes(np.concatenate(pcm).tobytes())
N = int((t + .4) * 30)
shots[-1][1] = N / 30
open(f"{FR}/cues.json", "w").write(json.dumps(dict(shots=shots, n=N)))
print("秒", round(N / 30, 2), "コマ", N)
if "--cues" in sys.argv:                                          # 声の長さだけ先に出す(絵はこれに合わせて描く)
    raise SystemExit
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from naze import sfx  # noqa: E402

S0 = [a for a, _ in shots]
cut = S0[1] + .56 * (shots[1][1] - S0[1])
wavp = str(sfx.mix(Path(wavp), [(S0[0] + .1, "whoosh"), (cut, "snap"), (cut + .55, "thud"), (S0[2] + .3, "pop"), (S0[2] + .9, "pop"), (S0[2] + 1.5, "pop"), (S0[3], "swish"), (S0[4], "whoosh"), (S0[4] + 1.0, "tick")], Path(OUT[:-4] + "_se.wav")))
f = ImageFont.truetype("C:/Windows/Fonts/meiryob.ttc", 104)
p = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1080x1920", "-r", "30", "-i", "-", "-i", wavp, "-c:v", "libx264", "-crf", "19", "-pix_fmt", "yuv420p", "-c:a", "aac", "-shortest", OUT], stdin=subprocess.PIPE)
for i in range(N):
    im = Image.open(f"{FR}/{i + 1:04d}.jpg").convert("RGB")
    s = next((w for a, b, w in cues if a <= i / 30 < b), "")
    if s:
        ImageDraw.Draw(im).text((540, 1130), s, font=f, fill=(255, 255, 255), anchor="mm", stroke_width=13, stroke_fill=(0, 0, 0))
    p.stdin.write(im.tobytes())
p.stdin.close()
p.wait()
