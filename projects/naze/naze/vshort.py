"""縦いっぱいの立体の絵で、ショートを作る(2026-12-25 ユーザー決定。本編の切り出し naze.clip は使わない)。

    python -m naze.vshort episodes/<題材>/short1.py          # 声 → 各場面 3 コマの下見 pre.jpg と読み kana.txt
    python -m naze.vshort episodes/<題材>/short1.py --go     # 全コマを描いて組み、点検する(止まっても続きから)

short1.py に書くもの(見本は three/vshort/mihon.py):
    LINES = [dict(id="s1", cap="深さ12キロの|穴に、|/鉄の管を|下ろすと、", open="fact", say="…", se=[("下ろすと", "whoosh")], y=1130), …]
        cap  語り。| で字幕を分ける(1 枚 7 字まで)。行の頭と「/」の付いた言葉から、新しい場面になる
        se   (字幕の言葉か、行の頭からの秒, 効果音の名前)    y  字幕の高さ(見せたい物に重なるときにずらす)
同じ場所の short1_3d.py に場面を書く(書き方は three/vshort/base.py の冒頭)。
書き出しは out/<題材>_short1/。点検(qc.json)まで書くので、そのまま naze.upload に渡せる。
"""
from __future__ import annotations

import hashlib
import importlib.util
import json
import math
import subprocess
import sys
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageDraw

from . import qc, sfx, tts
from .config import FPS, H, ROOT, W, OUT, blender, ffmpeg
from .overlay import font

BASE = ROOT / "three" / "vshort" / "base.py"
CAP, SAMPLES = 104, 16
SHOT_WARN = 4.0                          # 1 場面の長さの目安(秒)


def words(l: dict) -> list:
    return [(p.lstrip("/"), i == 0 or p.startswith("/")) for i, p in enumerate(l["cap"].split("|"))]


def key(w: str) -> str:
    return w.strip("、。？！")


def cues(lines: list, tl: dict) -> dict:
    """声の時刻から、場面と字幕の時割を作る。"""
    caps, shots = [], []
    for l, t in zip(lines, tl["lines"]):
        ws = words(l)
        at = [t["start"]] + [t["start"] + t["marks"][key(w)] for w, _ in ws[1:]] + [t["end"]]
        if at != sorted(at):
            raise SystemExit(f"字幕の時刻が前後する [{l['id']}] 同じ言葉が行の中に 2 度ある。cap の分け方を変える")
        for (w, new), a, b in zip(ws, at, at[1:]):
            if new:
                shots.append(dict(line=l["id"], t0=a if shots else 0.0, at={}))
            shots[-1]["at"][key(w)] = round(a - shots[-1]["t0"], 3)
            caps.append((a, b, key(w), l.get("y", 1130)))
    n = math.ceil(tl["total"] * FPS)
    for a, b in zip(shots, shots[1:] + [dict(t0=n / FPS)]):
        a["t1"] = b["t0"]
    return dict(shots=shots, caps=caps, n=n)


def render(scene: Path, out: Path, w: int, h: int, frames: str, samples: int) -> None:
    out.mkdir(parents=True, exist_ok=True)
    log = out / "blender.log"
    with open(log, "w", encoding="utf-8") as f:
        subprocess.run([blender(), "-b", "--python-exit-code", "1", "-P", str(BASE), "--", str(scene), str(out), str(w), str(h), frames, str(samples), str(out.parent / "cues.json")],
                       stdout=f, stderr=subprocess.STDOUT)
    if missing := [n for n in frames.split(",") if not (out / f"{int(n):04d}.jpg").exists()]:
        raise SystemExit(f"描けていないコマ {len(missing)} 枚。{log} の終わりを見る")


def draw(im: Image.Image, t: float, caps: list) -> Image.Image:
    s, y = next(((w, y) for a, b, w, y in caps if a <= t < b), ("", 0))
    if s:
        d = ImageDraw.Draw(im)
        size = min(CAP, int(CAP * 980 / d.textlength(s, font=font(CAP))))
        d.text((W / 2, y), s, font=font(size), fill="white", anchor="mm", stroke_width=13, stroke_fill="black")
    return im


def build(spec: Path, go: bool) -> None:
    s = importlib.util.spec_from_file_location("short_spec", spec)
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    scene = spec.with_name(spec.stem + "_3d.py").resolve()
    name = f"{spec.resolve().parent.name}_{spec.stem}"
    out = OUT / name
    lines = [dict(l, text="".join(w for w, _ in words(l)), marks=[key(w) for w, _ in words(l)], pause=l.get("pause", .12)) for l in m.LINES]
    tl = tts.synth(lines, out, speed=1.18, tail=.8)
    (out / "timeline.json").write_text(json.dumps(tl, ensure_ascii=False, indent=1), encoding="utf-8")
    (out / "kana.txt").write_text("\n".join(tts.kana(lines)), encoding="utf-8")
    c = cues(lines, tl)
    (out / "cues.json").write_text(json.dumps(c, ensure_ascii=False, indent=1), encoding="utf-8")
    for x in c["shots"]:
        if x["t1"] - x["t0"] > SHOT_WARN:
            print(f"  △ 場面が長い [{x['line']}] {x['t1'] - x['t0']:.1f} 秒(cap に / を入れて分ける)")
    print(f"{tl['total']:.1f} 秒  場面 {len(c['shots'])}  コマ {c['n']}")
    if not go:
        fs = [min(c["n"], int((x["t0"] + (x["t1"] - x["t0"]) * u) * FPS) + 1) for x in c["shots"] for u in (.08, .5, .94)]
        for f in (out / "pre").glob("*.jpg"):
            f.unlink()
        render(scene, out / "pre", W // 2, H // 2, ",".join(map(str, fs)), 8)
        tw, th = 252, 448
        sh = Image.new("RGB", (tw * 6, th * math.ceil(len(fs) / 6)))
        for i, n in enumerate(fs):
            im = draw(Image.open(out / "pre" / f"{n:04d}.jpg").resize((W, H)), (n - 1) / FPS, c["caps"])
            sh.paste(im.resize((tw, th)), (i % 6 * tw, i // 6 * th))
        sh.save(out / "pre.jpg", quality=88)
        print(f"下見 {out / 'pre.jpg'}  読み {out / 'kana.txt'}")
        return
    # 台本・場面・道具のどれかが変わったら、描いたコマは使わない
    sig = hashlib.sha256(b"".join(p.read_bytes() for p in (BASE, scene, out / "cues.json"))).hexdigest()
    fr = out / "frames"
    if not (fr / "sig").exists() or (fr / "sig").read_text() != sig:
        for f in fr.glob("*.jpg"):
            f.unlink()
        fr.mkdir(exist_ok=True)
        (fr / "sig").write_text(sig)
    done = sorted(fr.glob("[0-9]*.jpg"))
    if done:                             # 止まったときに書きかけだった最後の 1 枚は描き直す
        done[-1].unlink()
    todo = [str(n) for n in range(1, c["n"] + 1) if not (fr / f"{n:04d}.jpg").exists()]
    for i in range(0, len(todo), 300):   # Windows のコマンドの長さの上限があるので分ける
        render(scene, fr, W, H, ",".join(todo[i:i + 300]), SAMPLES)
    ev = []
    for l, t in zip(lines, tl["lines"]):
        ev += [(t["start"] + (t["marks"][key(a)] if isinstance(a, str) else a), b) for a, b in l.get("se", [])]
    wav = sfx.mix(out / "narration.wav", ev, out / "narration_se.wav")
    video = out / f"{name}.mp4"
    p = subprocess.Popen([ffmpeg(), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", str(wav),
                          "-c:v", "libx264", "-crf", "19", "-pix_fmt", "yuv420p", "-af", "loudnorm=I=-14:TP=-1.5", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-shortest", str(video)], stdin=subprocess.PIPE)

    def frame(n):
        return draw(Image.open(fr / f"{min(n, c['n']):04d}.jpg").convert("RGB"), (n - 1) / FPS, c["caps"])

    for n in range(1, c["n"] + 1):
        p.stdin.write(frame(n).tobytes())
    p.stdin.close()
    if p.wait():
        raise SystemExit("動画に組めなかった")
    ep = dict(lines=lines)
    F, Wn = qc.script(ep, tl)
    for f, w, _ in (qc.picture(video), qc.sound(video)):
        F += f
        Wn += w
    qc.sheet(ep, tl, frame, out)
    st = video.stat()
    (out / "qc.json").write_text(json.dumps(dict(passed=not F, rules=qc.RULES, at=datetime.now().isoformat(timespec="seconds"), video=video.name, size=st.st_size, mtime=st.st_mtime,
                                                 credits=[], fails=F, warns=Wn, stats={"長さ": round(tl["total"], 1)}), ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{'通過' if not F else '✖ 通らない'}  {video}")
    for x in F:
        print("  ✖", x)
    for x in Wn:
        print("  △", x)


if __name__ == "__main__":
    build(Path(sys.argv[1]), "--go" in sys.argv)
