"""本編・サムネの横長の AI 絵を Cloudflare Workers AI の FLUX.2 klein 4b（無料枠）で作る（2026-12-26。Gemini が使えないあいだの道）。

    python tools/gen_flux2.py prompts.yaml <出力フォルダ> [--only A,D] [--ref 手本.jpg] [--n 2]

- prompts.yaml は {名前: 英語の指示} の並び。手本（--ref、4枚まで）を渡すと、顔・衣装をそろえられる
- 出力は 1344x768 の jpg（<名前>_1.jpg …）。あるものは作らない。使った回数は <出力フォルダ>/_flux2.log
- 無料枠は1日ぶんで止まる（429）。止まったら打ち切る（有料にはしない）。鍵は ai-lab の .env
- 字・サイン風の落書き・手・時代に合わない物が混じるので、1枚ずつ拡大して見る。指示に実名を入れない
"""
from __future__ import annotations

import argparse
import io
import sys
import time
from pathlib import Path

sys.path.insert(0, r"C:/Users/なみ/dev/workspace/platform/ai-lab/src")
MODEL = "@cf/black-forest-labs/flux-2-klein-4b"
SIZE = (1344, 768)
STYLE = ("Rich painterly oil painting, cinematic historical illustration of late 16th century Japan, natural clear light, "
         "visible brush strokes, not a photograph. No text, no letters, no calligraphy, no signature, no watermark, no crest.")


def generate(prompt: str, refs: list[Path]) -> bytes:
    from PIL import Image
    from imagegen.config import load_dotenv
    load_dotenv()
    from imagegen.connectors.images_cloudflare import API_BASE, CloudflareImages, _extract_image
    cf = CloudflareImages()
    files = {"prompt": (None, prompt), "width": (None, str(SIZE[0])), "height": (None, str(SIZE[1]))}
    for i, ref in enumerate(refs[:4]):
        im = Image.open(ref).convert("RGB")
        im.thumbnail((512, 512))   # 手本は1辺512px まで
        buf = io.BytesIO()
        im.save(buf, "PNG")
        files[f"input_image_{i}"] = (f"{i}.png", buf.getvalue(), "image/png")
    data, _ = _extract_image(cf.request("POST", f"{API_BASE}/{cf.account_id()}/ai/run/{MODEL}", files=files, timeout=240))
    return data


def main() -> int:
    import yaml
    p = argparse.ArgumentParser()
    p.add_argument("prompts")
    p.add_argument("out")
    p.add_argument("--only", default="")
    p.add_argument("--ref", action="append", default=[])
    p.add_argument("--n", type=int, default=1)
    p.add_argument("--no-style", action="store_true")
    a = p.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    only = {x for x in a.only.split(",") if x}
    for key, prompt in yaml.safe_load(Path(a.prompts).read_text(encoding="utf-8")).items():
        if only and key not in only:
            continue
        for i in range(1, a.n + 1):
            dest = out / f"{key}_{i}.jpg"
            if dest.exists():
                continue
            try:
                dest.write_bytes(generate(prompt if a.no_style else f"{prompt} {STYLE}", [Path(r) for r in a.ref]))
            except Exception as e:  # noqa: BLE001
                print("ng", dest.name, str(e)[:300], flush=True)
                if "429" in str(e) or "neurons" in str(e):
                    print("無料枠の上限。ここで打ち切る", flush=True)
                    return 1
                continue
            with open(out / "_flux2.log", "a", encoding="utf-8") as f:
                f.write(f"{time.strftime('%F %T')} {dest.name}\n")
            print("ok", dest.name, flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
