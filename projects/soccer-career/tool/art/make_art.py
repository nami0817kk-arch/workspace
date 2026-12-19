"""art_source/ の白黒の絵を、アプリに入れる「黒い線だけの型」に直す。

アプリの中でクラブの色に染めるので、色は持たせない。
白い RGB に、黒さをそのままアルファにして書き出す（白い紙は透ける）。
画面では Image(color: クラブの色, colorBlendMode: BlendMode.srcIn) で染め、
下に敷いた紙の色（明るい画面・暗い画面で変わる）が白のところから見える。

使い方（projects/soccer-career で）:
    python tool/art/make_art.py

出力:
    assets/art/scene/<名前>.webp   出来事の場面 12枚（960x540）
    assets/art/moment/<名前>.webp  節目 6枚（1200x675）
    assets/art/ground.webp         拠点の背景（引退の絵の上半分＝空のスタジアム）
    assets/art/play/<名前>.webp    試合の局面 12種（960x540、1.5.0）
    assets/art/tab/<名前>.webp     タブの見出し 4枚（1200x400、1.5.0）
    assets/art/face/<髪型>_a.webp  似顔の塗り分け（R=肌・G=髪・B=シャツ、不透明、1.5.0）
    assets/art/face/<髪型>_b.webp  似顔の襟と線（R=襟・G=線、不透明）
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_source"
OUT = ROOT / "assets" / "art"

SCENES = [
    "office", "training", "video", "locker", "press", "supporters",
    "night", "home", "clinic", "agent", "rehab", "hometown",
]
MOMENTS = ["champion", "promotion", "transfer", "callup", "retire", "debut"]
PLAYS = [
    "save", "aerial", "penalty", "finish", "longshot", "freekick",
    "corner", "pass", "dribble", "tackle", "counter", "shield",
]
TABS = ["player", "develop", "club", "record"]
HAIRS = ["short", "crop", "curly", "long", "bun", "bald"]
FACE = 256

# 黒さ → アルファ。紙のむら（明るい灰）は透かし、インクのにじみ（暗い灰）は塗り切る。
LOW, HIGH = 45, 210


def trim_paper(g: Image.Image) -> Image.Image:
    """ふちの真っ白な帯（Gemini の紙のふち）を切る。

    どの辺も、全体の6%までしか切らない（絵の中の白い空まで削らないため）。
    """
    w, h = g.size
    px = g.load()

    def white_row(y: int) -> bool:
        return sum(px[x, y] for x in range(0, w, 4)) / len(range(0, w, 4)) > 250

    def white_col(x: int) -> bool:
        return sum(px[x, y] for y in range(0, h, 4)) / len(range(0, h, 4)) > 250

    top, bottom, left, right = 0, h, 0, w
    while top < h * 0.06 and white_row(top):
        top += 1
    while h - bottom < h * 0.06 and white_row(bottom - 1):
        bottom -= 1
    while left < w * 0.06 and white_col(left):
        left += 1
    while w - right < w * 0.06 and white_col(right - 1):
        right -= 1
    return g.crop((left, top, right, bottom))


def cover(g: Image.Image, size: tuple[int, int], focus_y: float = 0.5) -> Image.Image:
    """縦横比を保ったまま size を覆うように切って縮める（16:9 に揃える）。"""
    tw, th = size
    w, h = g.size
    scale = max(tw / w, th / h)
    nw, nh = round(w * scale), round(h * scale)
    g = g.resize((nw, nh), Image.LANCZOS)
    x = (nw - tw) // 2
    y = round((nh - th) * focus_y)
    return g.crop((x, y, x + tw, y + th))


def to_mask(g: Image.Image) -> Image.Image:
    """白い RGB ＋ 黒さのアルファ。"""
    lut = []
    for v in range(256):
        if v <= LOW:
            lut.append(255)
        elif v >= HIGH:
            lut.append(0)
        else:
            lut.append(round(255 * (HIGH - v) / (HIGH - LOW)))
    alpha = g.point(lut)
    out = Image.new("RGBA", g.size, (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def face_masks(name: str) -> tuple[Image.Image, Image.Image]:
    """色分けした似顔の下絵（肌=赤・髪=緑・シャツ=青・襟=黄・線=黒・背=白）を
    チャンネルに分ける。

    **可逆の webp で書く**——非可逆だと色差を間引かれて、チャンネル同士がにじむ。
    線の下はどの塗りにも属さないので、隣の塗りを線の中まで広げておく
    （縮めたときに、線と塗りの間から背景が透けないように）。
    """
    from PIL import ImageChops, ImageFilter

    rgb = Image.open(SRC / f"h_{name}.jpg").convert("RGB")
    r, g, b = (c.point(lambda v: 255 if v > 128 else 0) for c in rgb.split())
    inv = ImageChops.invert

    def both(x, y):
        return ImageChops.multiply(x, y)

    skin = both(both(r, inv(g)), inv(b))
    hair = both(both(g, inv(r)), inv(b))
    shirt = both(both(b, inv(r)), inv(g))
    collar = both(both(r, g), inv(b))
    ink = both(both(inv(r), inv(g)), inv(b))

    def into_lines(m):
        grown = m.filter(ImageFilter.MaxFilter(9))
        return ImageChops.lighter(m, both(grown, ink))

    skin, hair, shirt, collar = (into_lines(m) for m in (skin, hair, shirt, collar))
    size = (FACE, FACE)
    a = Image.merge("RGB", (skin, hair, shirt)).resize(size, Image.LANCZOS)
    blank = Image.new("L", rgb.size, 0)
    b2 = Image.merge("RGB", (collar, ink, blank)).resize(size, Image.LANCZOS)
    return a, b2


def load(name: str) -> Image.Image:
    path = SRC / f"{name}.jpg"
    assert path.exists(), path
    g = ImageOps.grayscale(Image.open(path))
    return trim_paper(g)


def save(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "WEBP", quality=82, method=6, alpha_quality=80)
    print(f"{path.relative_to(ROOT)}  {img.size[0]}x{img.size[1]}  {path.stat().st_size // 1024}KB")


def main() -> int:
    for name in SCENES:
        save(to_mask(cover(load(name), (960, 540))), OUT / "scene" / f"{name}.webp")
    for name in MOMENTS:
        save(to_mask(cover(load(f"m_{name}"), (1200, 675))), OUT / "moment" / f"{name}.webp")
    # 拠点の背景: 引退の絵（センターサークルのスパイク）の上だけ＝空のスタジアム。
    g = load("m_retire")
    w, h = g.size
    stands = g.crop((0, 0, w, round(h * 0.52)))
    save(to_mask(cover(stands, (1200, 420), focus_y=0.0)), OUT / "ground.webp")
    for name in PLAYS:
        save(to_mask(cover(load(f"p_{name}"), (960, 540))), OUT / "play" / f"{name}.webp")
    for name in TABS:
        save(to_mask(cover(load(f"t_{name}"), (1200, 400))), OUT / "tab" / f"{name}.webp")
    for name in HAIRS:
        a, b = face_masks(name)
        for part, img in (("a", a), ("b", b)):
            path = OUT / "face" / f"{name}_{part}.webp"
            path.parent.mkdir(parents=True, exist_ok=True)
            img.save(path, "WEBP", lossless=True, method=6)
            print(f"{path.relative_to(ROOT)}  {path.stat().st_size // 1024}KB")
    total = sum(p.stat().st_size for p in OUT.rglob("*.webp"))
    print(f"合計 {total // 1024}KB")
    assert len(list(OUT.rglob("*.webp"))) == (
        len(SCENES) + len(MOMENTS) + 1 + len(PLAYS) + len(TABS) + 2 * len(HAIRS)
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
