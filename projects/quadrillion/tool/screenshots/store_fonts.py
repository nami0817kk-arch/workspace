"""掲載画像の生成器（capture_test.dart）が読むフォントを作る。

同梱の Noto Sans JP（assets/fonts）は cp932 の範囲に絞ってあり、英語の画面で使う「·」「–」などが入っていない。
端末では iOS の標準フォントに切り替わって出るが、テストの描画には切り替え先が無く豆腐（□）で写る。
そこで、同梱のフォントに、同じ Noto Sans JP の可変フォント（Windows 同梱の NotoSansJP-VF.ttf）から
足りない字だけを同じ太さ（400・700）で足したものを .dart_tool/store_fonts/ に書き出す（¥ を足したときと同じやり方。assets/fonts/README.md）。
アプリに同梱するフォントは変えない。

    python tool/screenshots/store_fonts.py
"""

import sys
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[2]
VF = Path(r"C:\Windows\Fonts\NotoSansJP-VF.ttf")
OUT = ROOT / ".dart_tool" / "store_fonts"
# 英語・日本語の画面の文字のうち、同梱フォントに無いもの（lib/ の文字を調べて出した。2026-12-04）
CHARS = "·¼–‹›⇔"


def main() -> int:
    if not VF.exists():
        print(f"可変フォントが無い: {VF}", file=sys.stderr)
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    for name, wght in (("NotoSansJP-Regular.ttf", 400), ("NotoSansJP-Bold.ttf", 700)):
        base = TTFont(ROOT / "assets" / "fonts" / name)
        src = instantiateVariableFont(TTFont(VF), {"wght": wght})
        src_cmap, src_gs = src.getBestCmap(), src.getGlyphSet()
        scale = base["head"].unitsPerEm / src["head"].unitsPerEm
        assert scale == 1, "em の大きさが違う"
        glyf, hmtx = base["glyf"], base["hmtx"]
        added = []
        for ch in CHARS:
            cp = ord(ch)
            if cp in base.getBestCmap():
                continue
            gname = src_cmap[cp]
            rec = DecomposingRecordingPen(src_gs)
            src_gs[gname].draw(rec)
            pen = TTGlyphPen(None)
            rec.replay(pen)
            new = f"store_{cp:04x}"
            glyf[new] = pen.glyph()
            glyf[new].recalcBounds(glyf)
            hmtx[new] = (src["hmtx"][gname][0], glyf[new].xMin if hasattr(glyf[new], "xMin") else 0)
            for t in base["cmap"].tables:
                if t.isUnicode():
                    t.cmap[cp] = new
            added.append(ch)
        base.setGlyphOrder(list(glyf.glyphOrder))
        if "post" in base and base["post"].formatType == 2:
            base["post"].extraNames = []
            base["post"].mapping = {}
        base.save(OUT / name)
        print(f"{name}: {''.join(added)} を足した -> {OUT / name}")
    # 生成器が「画面の字がどれもフォントにあるか（豆腐が無いか）」を確かめるための、字の一覧（10進のコードポイントを1行に1つ）
    cps = sorted(TTFont(OUT / "NotoSansJP-Regular.ttf").getBestCmap())
    (OUT / "codepoints.txt").write_text("\n".join(str(c) for c in cps), encoding="ascii")
    return 0


if __name__ == "__main__":
    sys.exit(main())
