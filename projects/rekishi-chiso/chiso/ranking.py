"""ランキングの図（12-15、関ヶ原の損ランキング）。figures.draw から呼ばれる。

    figure: {type: rank, no: 7, name: 長宗我部盛親, place: 土佐（いまの高知県）, before: 22.2, after: 0, max: 120,
             say: [22万, 取りつぶし, 失った]}     # 数字は万石。say＝前の棒・後の棒・失った分を出す、語りの言葉（言うまで出ない）
             # 表示を変えるとき：before_text・after_text・lost_text
    figure: {type: board, title: 失った石高ランキング, rows: [[10, 名前, -12万石], …, [1, 名前, -90万石]], open: 3}
             # rows は下の順位から。open＝先頭から何行を見せるか（残りは「？」）。最後に開けた行を光らせる

どちらも濃い板に描く（字幕の上まで）。棒の長さは max（10家で同じ値）に対する割合。
"""
from __future__ import annotations

from PIL import Image, ImageDraw

from .figures import _ease, _grow, _steps

BOX = (110, 96, 1810, 846)
NAVY, GOLD, WHITE = (14, 18, 30, 226), (232, 192, 104), (250, 248, 240)
RED, GREY, BLUE = (232, 62, 52), (176, 180, 190), (92, 142, 196)


def koku(v: float) -> str:
    """万石の数 → 読める形（22.2 → 22万2000石、0 → 0石）。"""
    n = round(float(v) * 10000)
    man, rest = divmod(n, 10000)
    return (f"{man}万" if man else "") + (str(rest) if rest or not man else "") + "石"


def validate(spec: dict) -> None:
    if spec["type"] == "rank":
        if len(spec.get("say") or []) != 3:
            raise ValueError("rank の say は3つ（前・後・失った分を出す語りの言葉）です")
        if not 0 <= float(spec["after"]) <= float(spec["before"]) <= float(spec["max"]):
            raise ValueError("rank は 0 ≦ after ≦ before ≦ max です（万石）")
    elif not 0 <= int(spec.get("open", 0)) <= len(spec["rows"]):
        raise ValueError("board の open が行の数より大きい")


def _fit(painter, kind: str, text: str, size: int, width: float):
    while size > 24 and painter.font(kind, size, bold=True).getlength(text) > width:
        size -= 4
    return painter.font(kind, size, bold=True)


def _board(img) -> ImageDraw.ImageDraw:
    dr = ImageDraw.Draw(img, "RGBA")
    dr.rounded_rectangle(BOX, radius=18, fill=NAVY, outline=GOLD + (255,), width=3)
    return dr


def draw_rank(painter, img: Image.Image, spec: dict, t: float) -> None:
    dr = _board(img)
    lo, hi = _grow(spec, 4)
    st = _steps(t, lo, hi) + [0.0] * 4
    x0, y0, x1, y1 = BOX
    cx = x0 + 310                                          # 左：順位と名前
    dr.text((cx, y0 + 200), f"第{spec['no']}位", font=_fit(painter, "serif", f"第{spec['no']}位", 190, 540), fill=GOLD, anchor="mm")
    dr.line([(x0 + 60, y0 + 330), (x0 + 560, y0 + 330)], fill=GOLD + (255,), width=3)
    dr.text((cx, y0 + 430), spec["name"], font=_fit(painter, "serif", spec["name"], 92, 540), fill=WHITE, anchor="mm")
    if spec.get("place"):
        dr.text((cx, y0 + 540), spec["place"], font=_fit(painter, "gothic", spec["place"], 38, 540), fill=GREY, anchor="mm")
    bx, bw, top = x0 + 690, x1 - x0 - 760, float(spec["max"])
    before, after = float(spec["before"]), float(spec["after"])
    wb, wa = bw * before / top, bw * after / top

    def bar(y, label, text, w, p, color):
        dr.text((bx, y - 30), label, font=painter.font("gothic", 38), fill=GREY, anchor="lm")
        dr.text((x1 - 70, y - 34), text, font=_fit(painter, "gothic", text, 62, 640), fill=WHITE, anchor="rm")
        if w >= 1:
            dr.rectangle([bx, y + 14, bx + w * _ease(p), y + 84], fill=color + (255,))
    if st[1] > 0:
        bar(y0 + 110, "関ヶ原の前", spec.get("before_text") or koku(before), wb, st[1], BLUE)
    if st[2] > 0:
        y = y0 + 320
        dr.rectangle([bx, y + 14, bx + wb, y + 84], outline=RED + (255,), width=3)          # 前の長さの枠＝消えた分
        bar(y, "処分のあと", spec.get("after_text") or koku(after), wa, st[2], BLUE)
    if st[3] > 0:
        y, text = y0 + 600, spec.get("lost_text") or "−" + koku(before - after)
        dr.text((bx, y - 70), "失った石高", font=painter.font("gothic", 38), fill=GREY, anchor="lm")
        f = _fit(painter, "gothic", text, 150, x1 - bx - 70)
        a = int(255 * _ease(st[3]))
        dr.text((bx, y + 30), text, font=f, fill=RED + (a,), anchor="lm", stroke_width=4, stroke_fill=WHITE + (a,))


def draw_board(painter, img: Image.Image, spec: dict, t: float) -> None:
    dr = _board(img)
    x0, y0, x1, y1 = BOX
    rows, n = spec["rows"], int(spec.get("open", len(spec["rows"])))
    dr.text(((x0 + x1) / 2, y0 + 48), spec.get("title", ""), font=painter.font("serif", 50, bold=True), fill=GOLD, anchor="mm")
    h = (y1 - y0 - 110) / len(rows)
    size = int(min(50, h * 0.72))
    for i, (no, name, lost) in enumerate(rows):
        y = y1 - 20 - h * (i + 0.5)                         # 下の順位を下に、1位を一番上に
        shown, last = i < n, i == n - 1
        if last:
            dr.rectangle([x0 + 24, y - h / 2 + 2, x1 - 24, y + h / 2 - 2], fill=(150, 34, 30, 190))
        f = painter.font("gothic", size)
        dr.text((x0 + 250, y), f"{no}位", font=f, fill=GOLD, anchor="rm")
        dr.text((x0 + 330, y), str(name) if shown else "？", font=f, fill=WHITE if shown else GREY, anchor="lm")
        dr.text((x1 - 110, y), str(lost) if shown else "？", font=f, fill=(WHITE if last else (255, 120, 108)) if shown else GREY, anchor="rm")
