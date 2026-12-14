"""オランダの回のサムネ(下地は Gemini の絵。2026-12-14「もう少し派手に」「Gemini使って」)。python -m naze.thumb と同じ型。"""
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R))
from naze.thumb import bold  # noqa: E402

print(bold(str(Path(__file__).parent / "assets" / "thumb.jpg"), str(R / "out" / "oranda" / "thumb.jpg"), "オランダ", "なぜ", "海より低い"))
