"""掲載画像の生成器（capture_test.dart）が読むフォントを作る。

同梱の Noto Sans JP（assets/fonts）は cp932 の範囲に絞ってあり、英語の画面で使う「·」「–」などが入っていない。
端末では iOS の標準フォントに切り替わって出るが、テストの描画には切り替え先が無く豆腐（□）で写る。
そこで、同じ Noto Sans JP の可変フォント（Windows 同梱の NotoSansJP-VF.ttf）を同梱と同じ太さ（400・700）で固定し、
同梱のフォントにある字＋足りない字（CHARS）に絞ったものを .dart_tool/store_fonts/ に書き出す。
アプリに同梱するフォントは変えない。

同梱のフォントに字の形だけを足す作り方は、Flutter の描画で足した字が空白になった（2026-12-04 に確かめた）ので使わない。

    python tool/screenshots/store_fonts.py
"""

import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[2]
VF = Path(r"C:\Windows\Fonts\NotoSansJP-VF.ttf")
OUT = ROOT / ".dart_tool" / "store_fonts"
# lib/ の文字のうち、同梱フォントに無いもの（2026-12-04 に lib/ の全ての字を調べて出した）
CHARS = "·–¥＞"


def main() -> int:
    if not VF.exists():
        print(f"可変フォントが無い: {VF}", file=sys.stderr)
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    for name, wght in (("NotoSansJP-Regular.ttf", 400), ("NotoSansJP-Bold.ttf", 700)):
        base = TTFont(ROOT / "assets" / "fonts" / name)
        cps = set(base.getBestCmap()) | {ord(c) for c in CHARS}
        font = instantiateVariableFont(TTFont(VF), {"wght": wght})
        opt = subset.Options()
        opt.layout_features = ["*"]
        opt.name_IDs = ["*"]
        opt.notdef_outline = True
        s = subset.Subsetter(opt)
        s.populate(unicodes=cps)
        s.subset(font)
        lost = sorted(c for c in cps if c not in font.getBestCmap())
        if lost:
            print(f"{name}: 可変フォントに無い字 {len(lost)} 個（豆腐の検査で止まる）", file=sys.stderr)
        font.save(OUT / name)
        print(f"{name}: {len(font.getBestCmap())} 字 -> {OUT / name}")
    # 生成器が「画面の字がどれもフォントにあるか（豆腐が無いか）」を確かめるための、字の一覧（10進のコードポイントを1行に1つ）
    cps = sorted(TTFont(OUT / "NotoSansJP-Regular.ttf").getBestCmap())
    (OUT / "codepoints.txt").write_text("\n".join(str(c) for c in cps), encoding="ascii")
    return 0


if __name__ == "__main__":
    sys.exit(main())
