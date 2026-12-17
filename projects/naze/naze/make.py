"""本編を命令 1 つで進める(2026-12-14、利用量を減らすため)。途中の長い出力は out/<題材>/make.log に入れ、画面には要点だけ出す。

python -m naze make episodes/<題材>        台本の点検 → 声 → 書き出しの前の点検 → 全行のコマを並べた絵(make_pre_1.jpg …)。ここで 1 回だけ目で見る
python -m naze make episodes/<題材> --go   書き出し → 点検 → つなぐ → 概要欄の出典の点検 → 見る用の動画(miru.mp4、30MB まで)と 3 秒ごとのコマ(make_all_1.jpg …)
中身が変わっていない章は飛ばす(章の行と、題材の *.py・部品の *.py の中身で見分ける)。--go は、図のコードを直しても、点検で描いたコマと声が前の書き出しと同じ章は書き出さない。✖ があればそこで止まる。
"""
from __future__ import annotations

import contextlib
import hashlib
import json
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

PARTS = ("kit.py", "stage.py", "overlay.py", "worldmap.py")                # 変わったら絵が変わる部品


def key(folder: Path, ep: dict) -> str:
    """章の中身の印。ほかの章の行だけを直したときは変わらない(parts.py・long.py・thumb.py はファイルとしては見ない)。"""
    h = hashlib.sha1(repr({k: v for k, v in ep.items() if not k.startswith("_")}).encode())
    here = Path(__file__).parent
    for p in sorted(folder.glob("*.py")) + [here / n for n in PARTS]:
        if p.name not in ("parts.py", "long.py", "thumb.py", "make_illust.py"):
            h.update(p.read_bytes())
    src = folder / "assets" / "sources.json"
    if src.exists():
        h.update(repr({k: v for k, v in json.loads(src.read_text(encoding="utf-8")).items() if not k.startswith("thumb")}).encode())
    for f in sorted((folder / "assets").glob("*.jpg")):
        if not f.name.startswith("thumb"):                       # サムネの下地は動画に出ない(足すと点検のやり直しになっていた、2026-12-14)
            h.update(f"{f.name}{f.stat().st_size}".encode())
    return h.hexdigest()[:16]


def _state(out: Path) -> dict:
    p = out / "make.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def _mark(out: Path, **kw) -> None:
    (out / "make.json").write_text(json.dumps({**_state(out), **kw}), encoding="utf-8")


def _run(step: str, folder: Path, log: Path, env: dict) -> int:
    r = subprocess.run([sys.executable, "-m", "naze", step, str(folder)], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    with log.open("ab") as f:
        f.write(f"\n===== {step} {folder.name}\n".encode() + r.stdout)
    return r.returncode


def same(st: dict, k: str) -> bool:
    """書き出し済みの動画をそのまま使えるか。中身の印が同じか、点検で描いたコマと声の印(look)が前の書き出しと同じ。
    tfig.py を 1 つ直しただけで、年表を使わない章まで書き出し直していた(2026-12-17、鳥取砂丘で 1 時間半)。
    shortcut: コマは点検の間隔(SAMPLE_FPS)でしか比べず、効果音(sfx_events)のコードの直しは見ない。そこを直したら make.json を消す。"""
    return st.get("made") == k or bool(st.get("look")) and st.get("look") == st.get("made_look")


def notes(md: Path, head: str) -> list:
    """pre.md・qc.md の「✖ 直すもの」「△ …」の行。"""
    m = re.search(rf"^## {head}.*?\n(.*?)(?=\n## |\Z)", md.read_text(encoding="utf-8"), re.S | re.M)
    return [x[2:] for x in (m.group(1).splitlines() if m else []) if x.startswith("- ") and x != "- なし"]


def tile(pics: list, out: Path, stem: str) -> list:
    """縦長の絵を 2 列に並べ、1 枚 1920×1900 くらいまでの jpg に分ける(目で見る枚数を減らす)。"""
    for old in out.glob(stem + "_*.jpg"):
        old.unlink()
    rows = []
    for p in pics:
        im = Image.open(p).convert("RGB")
        im = im.resize((1920, round(im.height * 1920 / im.width)), Image.LANCZOS)
        rows += [im.crop((0, y, 1920, min(y + 304, im.height))) for y in range(0, im.height, 304)]      # qc.sheet は 1 段 304 画素
    res = []
    for i in range(0, len(rows), 12):
        part = rows[i:i + 12]
        s = Image.new("RGB", (1920, 152 * ((len(part) + 1) // 2)), (20, 20, 24))
        for j, r in enumerate(part):
            s.paste(r.resize((960, r.height // 2), Image.LANCZOS), (960 * (j % 2), 152 * (j // 2)))
        res.append(out / f"{stem}_{len(res) + 1}.jpg")
        s.save(res[-1], quality=86)
    return res


def desc_problems(text: str, credits: list) -> list:
    """概要欄に足りない物。画面に出した出典の名前が、概要欄に全部あるか(オランダの回で 2 つ抜けて、上げたあとに直した)。"""
    n = text.replace("（", "(").replace("）", ")")
    plain = re.sub(r"\(.*?\)", "", n)                                   # 画面の側はかっこを外して比べるので、そろえる(「及川輝樹（2001）の発表」)
    bad = [f"まだ入っていない印: {x}" for x in re.findall(r"\{\w+\}", text)]
    if "VOICEVOX" not in text:
        bad.append("VOICEVOX のクレジットが無い")
    for c in credits:
        if "AI で作成" in c:
            if "AI" not in text:
                bad.append("AI で作った絵の断りが無い")
            continue
        c = c.replace("（", "(").replace("）", ")")
        if c.startswith("図:"):                                             # 自分で描いた図。下敷きにした文献があるときだけ見る
            m = re.search(r"図:\s*(.+?)\s*の(?:計算|資料|データ|図)をもとに", c)
            c = m.group(1) if m else ""
            c = re.sub(r"\s*\d{4}$", "", c)
        for w in re.split(r"[・／]", c):
            w = re.sub(r"\(.*?\)| ほか$", "", w.split(":")[-1]).strip()
            if w and w not in n and w not in plain and w not in ("標高", "空中写真", "緑の範囲は概念図"):
                bad.append(f"画面の出典が概要欄に無い: {w}")
    return list(dict.fromkeys(bad))


def agencies(ep: dict) -> list:
    """大きな字の添え書き「…（オランダ環境評価庁）」の役所・大学の名前。"""
    subs = [f.get("sub") or "" for l in ep["lines"] for f in l.get("fx", [])]
    return sorted({w for s in subs for w in re.findall(r"（([^（）]*?(?:庁|省|局|大学|研究所|機構|協会))）", s)})


def main(folder: Path, args) -> int:
    os.environ["NAZE_ASPECT"] = "landscape"
    from . import long
    from .__main__ import lint, load
    from .config import OUT, ffmpeg
    go = "--go" in args
    out = OUT / folder.name
    out.mkdir(parents=True, exist_ok=True)
    log = out / "make.log"
    env0 = dict(os.environ, PYTHONUTF8="1", OPENCV_LOG_LEVEL="ERROR")
    import io
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        bad = lint(folder)
    if bad:
        print("台本の点検で ✖(直してからもう一度):")
        print("\n".join(x for x in buf.getvalue().splitlines() if "✖" in x))
        return 1
    parts = long._load(folder)["parts"]
    chs = []
    for i, p in enumerate(parts, 1):
        env = dict(env0, NAZE_CTA="1" if i == len(parts) else "0")
        os.environ["NAZE_CTA"] = env["NAZE_CTA"]
        f = folder / p["ep"]
        o = OUT / f"{folder.name}_{f.name}"
        o.mkdir(parents=True, exist_ok=True)
        ep = load(f)
        chs.append((f, o, env, key(folder, ep), ep))
    todo = [c for c in chs if _state(c[1]).get("pre") != c[3]]
    if go and todo:
        print("先に --go なしで点検を通す:", " ".join(c[0].name for c in todo))
        return 1
    if not go:
        kana = out / "kana.txt"
        for f, o, env, k, ep in todo:                                     # 声は VOICEVOX が 1 つなので順に
            if _run("voice", f, log, env):
                print(f"{f.name}: 声で失敗。{log} の終わりを見る(VOICEVOX を起動しているか)")
                return 1
        from . import tts
        kana.write_text("\n".join(x for c in chs for x in tts.kana(c[4]["lines"])) + "\n", encoding="utf-8")
        with ThreadPoolExecutor(3) as ex:
            list(ex.map(lambda c: _run("pre", c[0], log, c[2]), todo))
        ok = True
        for f, o, env, k, ep in todo:
            md = o / "pre.md"
            x = notes(md, "✖") if md.exists() and md.stat().st_mtime >= (o / "timeline.json").stat().st_mtime else ["点検が最後まで動かなかった(make.log)"]
            ok &= not x
            if not x:
                _mark(o, pre=k, look=(o / "look.txt").read_text(encoding="utf-8") if (o / "look.txt").exists() else "")
            print(f"{f.name}: {'通過' if not x else '✖ ' + ' / '.join(x)}", *(f"\n   △ {w}" for w in notes(md, "△")) if not x else "")
        total = sum(json.loads((c[1] / "timeline.json").read_text(encoding="utf-8"))["total"] for c in chs) + long.CARD_SEC * (len(chs) - 1)
        print(f"声の長さ {int(total // 60)}分{int(total % 60):02d}秒(10 分を超える)。飛ばした章 {len(chs) - len(todo)}")
        pics = [c[1] / "pre_sheet.png" for c in (todo or chs) if (c[1] / "pre_sheet.png").exists()]
        print("目で見る:", *tile(pics, out, "make_pre"), f"\n読みを見る: {kana}")
        return 0 if ok else 1
    for f, o, env, k, ep in chs:
        video = o / f"{o.name}.mp4"
        if video.exists() and same(_state(o), k):
            _mark(o, made=k, made_look=_state(o).get("look", ""))
            continue
        _run("compose", f, log, env)
        passed = _run("qc", f, log, env) == 0 and video.exists()
        if not passed:
            print(f"{f.name}: ✖", " / ".join(notes(o / "qc.md", "✖")) if (o / "qc.md").exists() else f"{log} の終わりを見る")
            return 1
        _mark(o, made=k, made_look=_state(o).get("look", ""))
        print(f"{f.name}: 書き出しと点検 通過", *(f"\n   △ {w}" for w in notes(o / "qc.md", "△")))
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        long.main(folder, ["--skip-build"])
    r = json.loads((out / "qc.json").read_text(encoding="utf-8"))
    print(f"本編: {'通過' if r['passed'] else '✖ ' + ' / '.join(r['fails'])}", buf.getvalue().splitlines()[-1])
    d = folder / "desc.txt"
    text = d.read_text(encoding="utf-8").replace("{chapters}", (out / "chapters.txt").read_text(encoding="utf-8").strip()) if d.exists() else ""
    (out / "desc.txt").write_text(text, encoding="utf-8")
    p = desc_problems(text, r.get("credits", []))
    print("概要欄:", "通過" if not p else "✖ " + " / ".join(p))
    ff, video = ffmpeg(), out / f"{folder.name}.mp4"
    sec = long._duration(ff, video)
    one = [ff, "-y", "-loglevel", "error", "-i", str(video)]
    rate = int(26.5e6 * 8 / sec / 1000 - 64)                              # 送れる上限が 30MB
    subprocess.run(one + ["-vf", "scale=1280:-2", "-c:v", "libx264", "-preset", "medium", "-b:v", f"{rate}k", "-maxrate", f"{rate * 2}k", "-bufsize", f"{rate * 4}k",
                          "-c:a", "aac", "-b:a", "64k", "-movflags", "+faststart", str(out / "miru.mp4")], check=True)
    for old in out.glob("make_all_*.jpg"):
        old.unlink()
    subprocess.run(one + ["-vf", "fps=1/3,scale=240:-2,tile=8x14", "-q:v", "4", str(out / "make_all_%d.jpg")], check=True)
    print(f"見る用: {out / 'miru.mp4'}({(out / 'miru.mp4').stat().st_size / 1e6:.0f}MB)\n目で見る:", *sorted(out.glob("make_all_*.jpg")))
    return 0 if r["passed"] and not p else 1
