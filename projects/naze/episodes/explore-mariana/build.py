"""python episodes/explore-mariana/build.py [秒,秒,…] … 秒を書くとその静止画だけ。書かなければ動画を書き出す。"""
import os, subprocess, sys, time, wave
from pathlib import Path
os.environ["NAZE_ASPECT"] = "landscape"
sys.path[:0] = [str(Path(__file__).parents[2]), str(Path(__file__).parent)]
import numpy as np
from PIL import Image, ImageDraw
import path
from naze import tts
from naze.config import ffmpeg
from naze.overlay import font, rows

OUT = Path("out/explore"); DUR, FPS, SR = 35.5, 30, 24000
LINES = [
    (.6, "東京から、南へ、およそ2,700キロ。マリアナ海溝の、真上です。", "東京から南へ 約2,700km\n【マリアナ海溝】の真上"),
    (6.8, "海の水を、全部、抜いてみます。", "海の水を【全部】抜いてみる"),
    (13.6, "あらわれたのは、地球でいちばん、深い溝です。", "地球で【いちばん深い】溝"),
    (18.9, "このまま、底まで、降りていきます。", "このまま 底まで降りる"),
    (24.6, "いちばん深い所で、およそ、1万900メートル。", "いちばん深い所で 約【1万900m】"),
    (29.9, "エベレストを沈めても、頂上は、海面の、2キロ下です。", "エベレストを沈めても\n頂上は 海面の【2km下】"),
]


def audio():
    mix = np.zeros(int(DUR * SR)); ends = []
    print("\n".join(tts.kana([dict(id=str(i), text=l[1]) for i, l in enumerate(LINES)])))
    for i, (at, text, _) in enumerate(LINES):
        tts.synth([dict(id="a", text=text)], OUT / "v", lead=0, tail=0)
        with wave.open(str(OUT / "v/narration.wav")) as w:
            a = np.frombuffer(w.readframes(w.getnframes()), np.int16) / 32768
        k = int(at * SR); mix[k:k + len(a)] += a; ends.append(round(at + len(a) / SR, 2))
        assert i + 1 == len(LINES) or ends[-1] < LINES[i + 1][0], (i, ends)
    assert ends[-1] < DUR, ends
    # 波(水が引くまで)と、溝を吹く風。雑音を低域だけ通して作る
    rnd = np.fft.rfft(np.random.default_rng(3).normal(size=len(mix))); f = np.fft.rfftfreq(len(mix), 1 / SR); t = np.arange(len(mix)) / SR
    def band(fc, p): x = np.fft.irfft(rnd / (1 + (f / fc) ** p) * (f > 40), len(mix)); return x / np.abs(x).max()
    k = np.clip((t - 8) / 5, 0, 1)
    mix += band(900, 2) * (1 - k) * .10 * (.7 + .3 * np.sin(t * .9)) + band(260, 3) * k * .11 * (.65 + .35 * np.sin(t * .55 + 1))
    mix *= np.clip(t / .4, 0, 1) * np.clip((DUR - t) / .8, 0, 1)
    with wave.open(str(OUT / "a.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix.clip(-1, 1) * 32767).astype(np.int16).tobytes())
    return ends


def hud(img, t, ends):
    d = ImageDraw.Draw(img, "RGBA"); z = float(path.POS(t)[2]) * 1000; wl = path.water(t) * 1000
    x, y0, y1 = 1760, 250, 830; Y = lambda m: y0 + (y1 - y0) * -m / 11000
    d.rounded_rectangle([1530, 60, 1890, 880], 18, fill=(8, 16, 30, 150))
    f1, f2, f3 = font(34), font(60), font(26)
    d.text((1710, 100), "上空" if z > 0 else "海面から", font=f1, fill=(200, 220, 240), anchor="mm")
    d.text((1710, 160), f"{abs(z) // 10 * 10:,.0f}m", font=f2, fill="white", anchor="mm")
    d.rectangle([x - 8, y0, x + 8, y1], fill=(90, 70, 50, 220))
    if wl > -11000: d.rectangle([x - 8, Y(wl), x + 8, y1], fill=(50, 140, 230, 255))
    for m, s in ((0, "海面"), (-3800, "タイタニック号"), (-10900, "いちばん深い所")):
        d.line([x - 16, Y(m), x + 16, Y(m)], fill=(230, 235, 240), width=3)
        d.text((x - 26, Y(m)), s, font=f3, fill=(230, 235, 240), anchor="rm")
    y = Y(min(z, 900)); d.polygon([(x + 14, y), (x + 42, y - 15), (x + 42, y + 15)], fill=(255, 214, 60))
    d.rectangle([0, 1032, 760, 1072], fill=(0, 0, 0, 110))
    d.text((24, 1052), "海底の形は実測(GMRT)。高さは2.5倍に強調、色と質感は想像です", font=font(24), fill=(255, 255, 255, 190), anchor="lm")
    for (at, _, sub), e in zip(LINES, ends):
        if at <= t < min([e + .5] + [l[0] for l in LINES if l[0] > at]):
            rs = sub.split("\n")
            for i, s in enumerate(rs): rows(ImageDraw.Draw(img), s, 940 - (len(rs) - 1 - i) * 82, 64)
    return img


if __name__ == "__main__":
    ends = audio(); print(ends); T = path.terrain()
    fr = lambda t: hud(Image.fromarray(T.render(path.POS(t), path.LOOK(t), path.water(t), t)), t, ends)
    if len(sys.argv) > 1:
        ts = [float(v) for v in sys.argv[1].split(",")]; S = Image.new("RGB", (1920, 540 * ((len(ts) + 1) // 2)))
        for i, t in enumerate(ts): S.paste(fr(t).resize((960, 540), 1), (i % 2 * 960, i // 2 * 540))
        S.save(OUT / "still.jpg", quality=90); sys.exit()
    p = subprocess.Popen([ffmpeg(), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1920x1080", "-r", str(FPS), "-i", "-", "-i", str(OUT / "a.wav"),
                          "-c:v", "libx264", "-crf", "20", "-preset", "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-af", "loudnorm=I=-15:TP=-1.5", "-ar", "48000", "-movflags", "+faststart", str(OUT / "mariana.mp4")], stdin=subprocess.PIPE)
    n = int(DUR * FPS); a = time.time()
    for i in range(n):
        p.stdin.write(fr(i / FPS).tobytes())
        if i % 60 == 0: print(i, n, round(time.time() - a), flush=True)
    p.stdin.close(); sys.exit(p.wait())
