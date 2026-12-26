"""掲載画像に大きな一言を付ける(2026-12-26 ユーザー決定の順番と文)。

元: marketing/screenshots/landscape{,_en}/<端末>/ (review_landscape_test.dart で撮ったそのままの画面)
出力: marketing/screenshots/store/{ja,en}/<端末>/ (App Store Connect に上げるのはこちら)

    python tool/make_store_screenshots.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT = str(ROOT / "assets/fonts/NotoSansJP-Bold.ttf")
SHOTS = [
    ("02_4h_live", "試合の流れを、采配で変える", "Turn the game with your calls"),
    ("03_6_trade", "相手のGMと、トレードの駆け引き", "Outsmart rival GMs in trades"),
    ("04_10b3_scouting", "本当の力は、指名するまで分からない", "You never know until you draft"),
    ("07_5_team", "年俸の上限の中で、強いチームを作る", "Build a winner under the cap"),
    ("05_10c_pick_reveal", "指名した選手は、当たりか外れか", "Steal or bust? Find out"),
    ("01_4_home_season", "球団のGMとして、82試合を戦う", "Run the team for 82 games"),
    ("06_4d_box_score", "勝った理由が、数字で分かる", "See why you won, in numbers"),
    ("08_8_league", "東西30チームの頂点へ", "Rise above 30 teams"),
]


def compose(src: Path, text: str) -> Image.Image:
    shot = Image.open(src).convert("RGB")
    w, h = shot.size
    out = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(out)
    for y in range(h):  # 上が橙、下が紺
        t = min(1, y / (h * 0.6))
        d.line([(0, y), (w, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip((214, 92, 20), (11, 19, 38))))
    band = round(h * 0.19)
    size = round(band * 0.62)
    while ImageFont.truetype(FONT, size).getlength(text) > w * 0.92:
        size -= 2
    d.text((w / 2, band / 2), text, font=ImageFont.truetype(FONT, size), fill="white", anchor="mm")
    nh = h - band - round(h * 0.03)
    nw = round(w * nh / h)
    small = shot.resize((nw, nh), Image.LANCZOS)
    mask = Image.new("L", (nw, nh), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, nw - 1, nh - 1), radius=round(h * 0.03), fill=255)
    out.paste(small, ((w - nw) // 2, band), mask)
    return out


for lang, folder, col in (("ja", "landscape", 1), ("en", "landscape_en", 2)):
    for device in ("iphone", "ipad"):
        dst = ROOT / "marketing/screenshots/store" / lang / device
        dst.mkdir(parents=True, exist_ok=True)
        for i, shot in enumerate(SHOTS, 1):
            name = shot[0].split("_", 1)[1]
            compose(ROOT / "marketing/screenshots" / folder / device / f"{shot[0]}.png", shot[col]).save(dst / f"{i:02d}_{name}.jpg", quality=93, subsampling=0)
