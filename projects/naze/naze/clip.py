"""本編の場面を切り出して、新しい語りで縦のショートを組む(2026-12-18)。
【2026-12-25 から使わない。ショートは naze.vshort（縦いっぱいの立体の絵）で作る。過去の回の控えとして残す】

    python -m naze.clip episodes/<題材>/short1.py

short1.py に書くもの:
    MAIN = "medsalt"                 # 本編の名前(out/<MAIN>_ch1 … が、どこかの wt-naze-* にあればよい)
    QUESTION = "地中海を干しても\\n塩が足りない？"   # 上にずっと出す問い
    LINES = [dict(id="s1", text="…", src="a3", open="fact"), …, dict(id="s9", text="…", src="f15", answer=True)]
        src は本編の行の id。その行が始まる所から、ショートの語りの長さぶん切り出す。
        src="a3+2" のように足すと、その行の頭から 2 秒あとから切り出す。
        x=640 のように書くと、切り出す左端を変えられる(0〜720、書かなければ真ん中の 360)。見せたい物が端にある場面で使う。
書き出しは out/<short1.py のある題材>_<short1>/<同じ名前>.mp4。点検(qc.json)まで書くので、そのまま naze.upload に渡せる。
"""
from __future__ import annotations

import importlib.util
import json
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageDraw

from . import overlay as ov, qc, tts
from .config import FPS, H, LAYOUT, OUT, W, ffmpeg

assert H > W, "縦で動かす(NAZE_ASPECT を landscape にしない)"
CROP = (360, 95, 1200, 770)            # 本編の絵から、上の見出しと下の字幕を外して真ん中を取る(x, y, 幅, 高さ)
CLIP_Y = 540                            # 縦の画面で切り出した絵を置く上端
CW = W
CH = round(CROP[3] * W / CROP[2])


def chapters(main: str) -> dict:
    """本編の行の id → (章の mp4, 始まり, 終わり)。"""
    roots = [OUT] + sorted(OUT.parents[3].glob("wt-naze-*/projects/naze/out"))
    for r in roots:
        dirs = sorted(r.glob(f"{main}_ch*"))
        if dirs:
            out = {}
            for d in dirs:
                tl = json.loads((d / "timeline.json").read_text(encoding="utf-8"))
                for l in tl["lines"]:
                    out[l["id"]] = (d / f"{d.name}.mp4", l["start"], l["end"], tl["total"], d)
            return out
    raise SystemExit(f"本編 {main} の章(out/{main}_ch*)が見つからない")


def card(question: str, sub: str) -> Image.Image:
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ov.rows(d, question, 330, LAYOUT["question"][1], maxw=LAYOUT["maxw"])
    if sub:
        ov.rows(d, sub, LAYOUT["sub"][0], LAYOUT["sub"][1], maxw=LAYOUT["maxw"])
    return im


def build(spec_path: Path) -> Path:
    s = importlib.util.spec_from_file_location("short_spec", spec_path)
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    name = f"{spec_path.parent.name}_{spec_path.stem}"
    out = OUT / name
    out.mkdir(parents=True, exist_ok=True)
    src = chapters(m.MAIN)
    for l in m.LINES:
        if l["src"].split("+")[0] not in src:
            raise SystemExit(f"本編に無い行 [{l['id']}] src={l['src']}")
    tl = tts.synth(m.LINES, out)
    (out / "timeline.json").write_text(json.dumps(tl, ensure_ascii=False, indent=1), encoding="utf-8")
    ls = tl["lines"]
    segs = []
    for i, l in enumerate(ls):
        t0 = 0.0 if i == 0 else l["start"]
        t1 = ls[i + 1]["start"] if i + 1 < len(ls) else tl["total"]
        sid, _, plus = m.LINES[i]["src"].partition("+")
        mp4, st, _, total, _ = src[sid]
        st = min(st + float(plus or 0), max(0.0, total - (t1 - t0)))   # 章の終わりをこえるなら、前へずらす
        sub = ov.auto_sub(m.LINES[i]["text"], LAYOUT["sub"][1], LAYOUT["maxw"])
        pages = sub.split("|")
        n = [len(re.sub(r"[【】\n]", "", p)) for p in pages]
        # 字幕のめくり: 語りの長さを字数で割る(最後のページは次の行まで)
        cuts = [t0] + [l["start"] + (l["end"] - l["start"]) * sum(n[:k + 1]) / sum(n) for k in range(len(pages) - 1)] + [t1]
        for k, p in enumerate(pages):
            png = out / f"ov_{i:02d}_{k}.png"
            card(m.QUESTION, p).save(png)
            a, b = cuts[k], cuts[k + 1]
            seg = out / f"seg_{i:02d}_{k}.mp4"
            vf = (f"[0:v]crop={CROP[2]}:{CROP[3]}:{m.LINES[i].get('x', CROP[0])}:{CROP[1]},scale={CW}:{CH},setsar=1,setpts=PTS-STARTPTS[c];"
                  f"color=c=0x081024:s={W}x{H}:r={FPS}[bg];[bg][c]overlay=0:{CLIP_Y}:shortest=1[v];[v][1:v]overlay=0:0,format=yuv420p")
            subprocess.run([ffmpeg(), "-y", "-loglevel", "error", "-ss", f"{st + (a - t0):.3f}", "-t", f"{b - a:.3f}", "-i", str(mp4),
                            "-i", str(png), "-filter_complex", vf, "-r", str(FPS), "-an", "-c:v", "libx264", "-preset", "fast", "-crf", "20", str(seg)], check=True)
            segs.append(seg)
    lst = out / "concat.txt"
    lst.write_text("".join(f"file '{p.as_posix()}'\n" for p in segs), encoding="utf-8")
    video = out / f"{name}.mp4"
    subprocess.run([ffmpeg(), "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-i", str(out / "narration.wav"),
                    "-c:v", "copy", "-af", "loudnorm=I=-14:TP=-1.5", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-shortest", str(video)], check=True)
    for p in segs:
        p.unlink()
    check(m, src, out, video, tl)
    return video


def check(m, src: dict, out: Path, video: Path, tl: dict) -> bool:
    """qc の台本・絵・音の点検をそのまま使う(画面の札の重なりは、本編の点検で済んでいる)。"""
    ep = dict(lines=m.LINES)
    F, Wn = qc.script(ep, tl)
    for f, w, _ in (qc.picture(video), qc.sound(video)):
        F += f
        Wn += w
    used = {src[l["src"].split("+")[0]][4] for l in m.LINES}
    credits = sorted({c for d in used if (d / "qc.json").exists() for c in json.loads((d / "qc.json").read_text(encoding="utf-8")).get("credits", [])})

    def frame(fi):
        r = subprocess.run([ffmpeg(), "-loglevel", "error", "-ss", f"{fi / FPS:.3f}", "-i", str(video), "-frames:v", "1", "-f", "image2pipe", "-vcodec", "png", "-"],
                           capture_output=True, check=True)
        import io
        return Image.open(io.BytesIO(r.stdout)).convert("RGB")

    qc.sheet(ep, tl, frame, out)
    st = video.stat()
    res = dict(passed=not F, rules=qc.RULES, at=datetime.now().isoformat(timespec="seconds"), video=video.name, size=st.st_size, mtime=st.st_mtime,
               credits=credits, fails=F, warns=Wn, stats={"長さ": round(tl["total"], 1)})
    (out / "qc.json").write_text(json.dumps(res, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{'通過' if not F else '✖ 通らない'}  {tl['total']:.1f} 秒  {video}")
    for x in F:
        print("  ✖", x)
    for x in Wn:
        print("  △", x)
    return not F


if __name__ == "__main__":
    build(Path(sys.argv[1]))
