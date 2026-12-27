"""縦いっぱいの立体の絵で、ショートを作る(2026-12-25 ユーザー決定。本編の切り出し naze.clip は使わない)。

    python -m naze.vshort episodes/<題材>/short1.py          # 声 → 各場面 3 コマの下見 pre.jpg と読み kana.txt
    python -m naze.vshort episodes/<題材>/short1.py --only s3,s7   # 直した行だけ下見 pre_only.jpg
    python -m naze.vshort A/short1.py B/short1.py --go       # 順に全コマを描いて組み、点検する(止まっても続きから。ほかの本番が動いていれば待つ)
    場面のファイル(short1_3d.py)が無ければ、声の時割から雛形を作って終わる

short1.py に書くもの(見本は three/vshort/mihon.py):
    LINES = [dict(id="s1", cap="深さ12キロの|穴に、|/鉄の管を|下ろすと、", open="fact", say="…", se=[("下ろすと", "whoosh")], y=1130), …]
        cap  語り。| で字幕を分ける(1 枚 7 字まで)。行の頭と「/」の付いた言葉から、新しい場面になる
        se   (字幕の言葉か、行の頭からの秒, 効果音の名前)    y  字幕の高さ(見せたい物に重なるときにずらす)
同じ場所の short1_3d.py に場面を書く(書き方は three/vshort/base.py の冒頭)。
書き出しは out/<題材>_short1/。点検(qc.json)と 1 秒 1 コマの一覧(final_1.jpg …)まで書くので、そのまま naze.upload に渡せる。
"""
from __future__ import annotations

import hashlib
import importlib.util
import json
import math
import msvcrt
import os
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageDraw

from . import qc, sfx, tts
from .config import FPS, H, ROOT, W, OUT, blender, ffmpeg
from .overlay import font

BASE = ROOT / "three" / "vshort" / "base.py"
CAP, SAMPLES = 104, 8                    # 16 と 8 は見分けがつかず、8 は約 3 割速い(2026-12-27 に電線・カップ麺で比べた)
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


def render(scene: Path, out: Path, w: int, h: int, nums: list, samples: int) -> None:
    out.mkdir(parents=True, exist_ok=True)
    log, todo = out / "blender.log", out / "todo.txt"
    todo.write_text(",".join(map(str, nums)))
    with open(log, "w", encoding="utf-8") as f:
        subprocess.run([blender(), "-b", "--python-exit-code", "1", "-P", str(BASE), "--", str(scene), str(out), str(w), str(h), f"@{todo}", str(samples), str(out.parent / "cues.json")],
                       stdout=f, stderr=subprocess.STDOUT)
    if missing := [n for n in nums if not (out / f"{n:04d}.jpg").exists()]:
        raise SystemExit(f"描けていないコマ {len(missing)} 枚。{log} の終わりを見る")


def draw(im: Image.Image, t: float, caps: list) -> Image.Image:
    s, y = next(((w, y) for a, b, w, y in caps if a <= t < b), ("", 0))
    if s:
        d = ImageDraw.Draw(im)
        size = min(CAP, int(CAP * 980 / d.textlength(s, font=font(CAP))))
        d.text((W / 2, y), s, font=font(size), fill="white", anchor="mm", stroke_width=13, stroke_fill="black")
    return im


def stub(scene: Path, c: dict) -> None:
    """場面のファイルの雛形。1 場面に 1 つの関数を、語り・長さ・言葉の時刻つきで並べる。"""
    seen: dict = {}
    s = '"""（題材）の場面。"""\nkit()\n\n# ---- 物を作る ----\n\n\n# ---- 場面 ----'
    for x in c["shots"]:
        seen[x["line"]] = seen.get(x["line"], 0) + 1
        s += (f'\n@sh("{x["line"]}{chr(96 + seen[x["line"]])}")\ndef _(u, s, d, at):  # {x["t1"] - x["t0"]:.1f} 秒  '
              + " ".join(f"{w}@{t:.1f}" for w, t in x["at"].items()) + "\n    studio(TEAL)\n    look((0, -12, 5), (0, 0, 3), 34, 300)\n\n")
    scene.write_text(s, encoding="utf-8", newline="\n")


def turn():
    """本番は 1 本ずつ。GPU も CPU も取り合いになり、2 本同時に描いても合計は速くならない(2026-12-27 に測った)。"""
    f = open(Path(tempfile.gettempdir()) / "naze_vshort.lock", "a+")
    while True:
        try:
            f.seek(0)
            msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
            return f                     # 閉じるか、プログラムが終わると外れる
        except OSError:
            time.sleep(20)


def reuse(a: dict, b: dict) -> dict:
    """前の時割 a で描いたコマのうち、b で使えるもの {新しい番号: 前の番号}。場面の中の時刻が同じなら絵も同じ。
    動画の頭からの秒で動く場面(海のケーブルの波)では、場面の境目がわずかにとぶ。"""
    def named(c):
        seen, d = {}, {}
        for x in c["shots"]:
            seen[x["line"]] = seen.get(x["line"], 0) + 1
            d[x["line"], seen[x["line"]]] = x
        return d
    was, out = named(a), {}
    for k, x in named(b).items():
        y = was.get(k)
        if y and x["at"] == y["at"] and abs((x["t1"] - x["t0"]) - (y["t1"] - y["t0"])) < .5 / FPS:
            for n in range(math.ceil(x["t0"] * FPS - 1e-6) + 1, math.ceil(x["t1"] * FPS - 1e-6) + 1):
                m = round(((n - 1) / FPS - x["t0"] + y["t0"]) * FPS) + 1
                out[n] = min(max(m, math.ceil(y["t0"] * FPS - 1e-6) + 1), math.ceil(y["t1"] * FPS - 1e-6))
    return out


def build(spec: Path, go: bool, only: list = ()) -> None:
    s = importlib.util.spec_from_file_location("short_spec", spec)
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    scene = spec.with_name(spec.stem + "_3d.py").resolve()
    name = f"{spec.resolve().parent.name}_{spec.stem}"
    out = OUT / name
    lines = [dict(l, text="".join(w for w, _ in words(l)), marks=[key(w) for w, _ in words(l)], pause=l.get("pause", .3)) for l in m.LINES]
    tl = tts.synth(lines, out, speed=1.18, tail=.8)
    (out / "timeline.json").write_text(json.dumps(tl, ensure_ascii=False, indent=1), encoding="utf-8")
    (out / "kana.txt").write_text("\n".join(tts.kana(lines)), encoding="utf-8")
    c = cues(lines, tl)
    (out / "cues.json").write_text(json.dumps(c, ensure_ascii=False, indent=1), encoding="utf-8")
    for x in c["shots"]:
        if x["t1"] - x["t0"] > SHOT_WARN:
            print(f"  △ 場面が長い [{x['line']}] {x['t1'] - x['t0']:.1f} 秒(cap に / を入れて分ける)")
    print(f"{tl['total']:.1f} 秒  場面 {len(c['shots'])}  コマ {c['n']}")
    F, Wn = qc.script(dict(lines=lines), tl)
    if tl["total"] < 100:                                        # 決まりは 110〜150 秒。だんだん短くなっていたので止める(2026-12-28)
        F.append(f"短い {tl['total']:.0f} 秒(110〜150 秒にする。人の話か失敗の話を足す)")
    for m_, x in [("✖", x) for x in F] + [("△", x) for x in Wn]:
        print("  " + m_, x)
    if not scene.exists():
        stub(scene, c)
        print(f"場面の雛形 {scene}  読み {out / 'kana.txt'}")
        return
    if not go:
        fs = [min(c["n"], int((x["t0"] + (x["t1"] - x["t0"]) * u) * FPS) + 1) for x in c["shots"] if not only or x["line"] in only for u in (.08, .5, .94)]
        for f in (out / "pre").glob("*.jpg"):
            f.unlink()
        mark = Path(tempfile.gettempdir()) / f"naze_vshort_pre.{os.getpid()}"
        mark.touch()                     # 動いている本番に、手を止めてもらう(base.py が見る)
        try:
            render(scene, out / "pre", W // 2, H // 2, fs, 4)
        finally:
            mark.unlink()
        tw, th = 252, 448
        sh = Image.new("RGB", (tw * 6, th * math.ceil(len(fs) / 6)))
        for i, n in enumerate(fs):
            im = draw(Image.open(out / "pre" / f"{n:04d}.jpg").resize((W, H)), (n - 1) / FPS, c["caps"])
            sh.paste(im.resize((tw, th)), (i % 6 * tw, i // 6 * th))
        jpg = out / ("pre_only.jpg" if only else "pre.jpg")
        sh.save(jpg, quality=88)
        print(f"下見 {jpg}  読み {out / 'kana.txt'}")
        return
    if F:
        raise SystemExit("台本の ✖ を直してから本番にする(描いたあとに止まると、描き直しになる)")
    lock = turn()  # noqa: F841  点検で止まる台本は、順番を待つ前に分かる。この関数が終わると外れる
    # 場面か道具が変わったら、描いたコマは使わない。台本だけが変わったら、長さと言葉の時刻が同じ場面のコマは使い回す
    sig = hashlib.sha256(b"".join(p.read_bytes().replace(b"\r\n", b"\n") for p in (BASE, BASE.with_name("kit3d.py"), scene))).hexdigest()
    fr, old = out / "frames", out / "frames" / "cues.json"
    fr.mkdir(exist_ok=True)
    same = (fr / "sig").exists() and (fr / "sig").read_text() == sig and old.exists()
    before = json.loads(old.read_text(encoding="utf-8")) if same else None
    if before != json.loads(json.dumps(c)):
        keep = {n: m for n, m in (reuse(before, c) if same else {}).items() if (fr / f"{m:04d}.jpg").exists()}
        for n, m in keep.items():
            shutil.copyfile(fr / f"{m:04d}.jpg", fr / f"k{n:04d}.jpg")
        for f in fr.glob("[0-9]*.jpg"):
            f.unlink()
        for n in keep:
            (fr / f"k{n:04d}.jpg").rename(fr / f"{n:04d}.jpg")
        (fr / "sig").write_text(sig)
        old.write_text(json.dumps(c, ensure_ascii=False), encoding="utf-8")
        print(f"使い回すコマ {len(keep)} / {c['n']}")
    done = sorted(fr.glob("[0-9]*.jpg"))
    if done:                             # 止まったときに書きかけだった最後の 1 枚は描き直す
        done[-1].unlink()
    for i in range(3):                   # 途中で落ちたら、残りだけ描き直す
        todo = [n for n in range(1, c["n"] + 1) if not (fr / f"{n:04d}.jpg").exists()]
        try:
            if todo:
                render(scene, fr, W, H, todo, SAMPLES)
            break
        except SystemExit:
            if i == 2:
                raise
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
    for f, w, _ in (qc.picture(video), qc.sound(video)):
        F += f
        Wn += w
    qc.sheet(ep, tl, frame, out)
    subprocess.run([ffmpeg(), "-y", "-loglevel", "error", "-i", str(video), "-vf", "fps=1,scale=180:-2,tile=15x5", "-q:v", "3", str(out / "final_%d.jpg")], check=True)
    st = video.stat()
    (out / "qc.json").write_text(json.dumps(dict(passed=not F, rules=qc.RULES, at=datetime.now().isoformat(timespec="seconds"), video=video.name, size=st.st_size, mtime=st.st_mtime,
                                                 credits=[], fails=F, warns=Wn, stats={"長さ": round(tl["total"], 1)}), ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{'通過' if not F else '✖ 通らない'}  {video}")
    for x in F:
        print("  ✖", x)
    for x in Wn:
        print("  △", x)


if __name__ == "__main__":
    a = sys.argv[1:]
    only = a.pop(a.index("--only") + 1).split(",") if "--only" in a else []
    go = "--go" in a
    for p in [x for x in a if not x.startswith("--")]:
        build(Path(p), go, only)
