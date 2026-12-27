"""VOICEVOX で行ごとに声を作り、つないで語りの wav と時間割を返す。

行: {id, text(字幕・読みの元), say(読み上げ用に書き換えた文。無ければ text), pause(後ろの間・秒)}
読みは必ず kana で目で確かめる(`kana()` が全行の読みを返す)。違えば say に仮名で書く。
"""
from __future__ import annotations

import hashlib
import io
import json
import os
import re
import urllib.parse
import urllib.request
import wave
from pathlib import Path
from typing import Dict, List

import numpy as np

from .config import CACHE, VOICEVOX

STYLE = 21          # 剣崎雌雄 ノーマル(2026-10-26 ユーザーが7人から選んだ。クレジットは「VOICEVOX:剣崎雌雄」)
SPEED = 1.1
GAP = 0.3


def _post(url: str, data: bytes | None = None, timeout: int = 120) -> bytes:
    """VOICEVOX に聞く。同じ問いの答えは cache/voice に取っておく(下見のたびに全行を作り直していた。ほかのチャンネルと取り合うと何分も待つ)。
    shortcut: VOICEVOX を新しくしても古い声のまま。更新したら cache/voice を消す。"""
    f = CACHE / "voice" / hashlib.sha256(url.encode() + b"\0" + (data or b"")).hexdigest()
    if f.exists():
        return f.read_bytes()
    r = urllib.request.urlopen(urllib.request.Request(url, data=data, headers={"Content-Type": "application/json"}, method="POST"), timeout=timeout).read()
    f.parent.mkdir(parents=True, exist_ok=True)
    tmp = f.with_name(f"{f.name}.{os.getpid()}")
    tmp.write_bytes(r)
    os.replace(tmp, f)
    return r


def _units(s: str) -> str:
    s = re.sub(r"[【】|]", "", s).replace("\n", "")
    # 数字のあとの単位は読みを決めておく(VOICEVOX は m を「エム」、km² などを英字で読む)
    s = re.sub(r"(\d)km³", r"\1立方キロメートル", s)
    s = re.sub(r"(\d)km", r"\1キロメートル", s)
    s = re.sub(r"(\d)cm", r"\1センチメートル", s)
    s = re.sub(r"(\d)m(?![a-zA-Z])", r"\1メートル", s)
    return s


def _query(text: str, style: int) -> dict:
    url = f"{VOICEVOX}/audio_query?" + urllib.parse.urlencode(dict(text=text, speaker=style))
    return json.loads(_post(url))


BREATH = 22         # 「、」で声を止めずに、ひと息で読む長さ(字)
# 文の頭のこの言葉のあとは、短くても止める
LEAD_WORDS = ("ところが", "でも", "だから", "しかし", "では", "なぜ", "なのに", "そして", "つまり", "実は", "まず", "次に", "ただし", "ただ")


def _reading(s: str, style: int) -> str:
    """読みと、語の切れ目(/)。"""
    return re.sub(r"[^ァ-ヴー/、]", "", _query(_units(s), style)["kana"]).replace("、", "/")


def _can_join(cur: str, nxt: str, style: int) -> bool:
    if not (re.search(r"[ぁ-ん]$", cur) or re.match(r"[0-9０-９]|およそ|わずか|約", nxt)):
        return False                 # 漢字・カタカナのあとは並べた語が多いので止める
    a, b = _reading(cur + nxt, style), _reading(cur + "、" + nxt, style)
    if cur.endswith("では") and nxt.startswith("あり"):
        a, b = a.replace("/", ""), b.replace("/", "")      # 「ではありません」は 1 語でよい
    return a == b      # 「間、ゾウ」が「アイダゾオ」と 1 語になる所も残す


def smooth(s: str, style: int = STYLE) -> str:
    """字幕の改行用の「、」で声が細切れになるのを防ぐ。読みが変わる所・並べた語・文の頭のつなぎ言葉のあとは残し、
    長い文だけ「〜は」「〜が」「〜て」などの自然な所で切る。"""
    out = []
    for sent in re.findall(r"[^。？！?!]*[。？！?!]*", s):
        parts = sent.split("、")
        n = len(parts)
        hard = [False] + [(i == 1 and parts[0] in LEAD_WORDS) or not _can_join(parts[i - 1], parts[i], style) for i in range(1, n)]
        best = [(0.0, [])] + [None] * n         # best[j]: 先頭から j 個ぶんの、いちばん安い切り方
        for j in range(1, n + 1):
            for i in range(j - 1, -1, -1):
                ln = sum(map(len, parts[i:j]))
                cost = best[i][0] + 3 * max(0, ln - BREATH) ** 2
                if i and not hard[i]:           # 自分で選んだ切れ目
                    prev = parts[i - 1]       # 節の終わりがいちばん自然、次が「は」。目的語や副詞のあとでは切らない
                    cost += 12 + (0 if re.search(r"(て|り|ば|なら|たら|[うくすつぬむる]と|ので|けど)$", prev) else 4 if prev.endswith("は") else 10 if re.search(r"(が|で)$", prev) else 40)
                    cost += 20 if ln < 9 else 0
                if best[j] is None or cost < best[j][0]:
                    best[j] = (cost, best[i][1] + ["".join(parts[i:j])])
                if hard[i]:
                    break
        out.append("、".join(best[n][1]))
    return "".join(out)


NO_WORDS = {"ノデス", "ノデシタ", "ノワ", "ノガ", "ノオ", "ノモ", "ノカ", "ノニ"}


def _merge_no(aps: List[dict]) -> List[dict]:
    """「遠い/のです」のように離れた「の」を前の語につなぐ(前が平板なら「の」の側の下がり目を使う)。「四百/万年」も 1 語にして「万」で下げる。"""
    out: List[dict] = []
    for ap in aps:
        word = "".join(m["text"] for m in ap["moras"])
        num = bool(out) and word.startswith("マンネン") and re.search(r"(ジュウ|[ヒビピ]ャク)$", "".join(m["text"] for m in out[-1]["moras"]))
        if out and not out[-1].get("pause_mora") and (word in NO_WORDS or num):
            a = out[-1]
            n = len(a["moras"])
            if num:
                out[-1] = dict(ap, moras=a["moras"] + ap["moras"], accent=n + 1)
                continue
            out[-1] = dict(ap, moras=a["moras"] + ap["moras"], accent=a["accent"] if a["accent"] < n else n + ap["accent"])
        else:
            out.append(ap)
    return out


def _voice(text: str, style: int) -> dict:
    """実際に読ませる audio_query。text は smooth 済みのもの。"""
    q = _query(_units(text), style)
    aps = _merge_no(q["accent_phrases"])
    if len(aps) != len(q["accent_phrases"]):      # つないだら高さと長さを付け直す
        q["accent_phrases"] = json.loads(_post(f"{VOICEVOX}/mora_data?speaker={style}", json.dumps(aps).encode()))
    return q


def _spoken_text(l: dict, style: int) -> str:
    return smooth(l.get("say") or l["text"], style)


def kana(lines: List[dict], style: int = STYLE) -> List[str]:
    return [f"{l['id']}: {_query(_units(_spoken_text(l, style)), style)['kana']}" for l in lines]


SECTION_GAP = 0.65      # 節の頭(section=True)・問いのあと・結びの前は、ひと呼吸おく


def _gap_after(l: dict) -> float:
    if l.get("style") == "question" or l.get("section_end"):
        return SECTION_GAP
    return GAP


def sync_keys(l: dict) -> List[str]:
    """行の場面のうち on="言葉" を書いた層・パネル・札の言葉(その言葉を言い始めた瞬間に出す)。"""
    keys = list(l.get("marks", []))
    sc = l.get("scene") or {}
    for x in [sc] + list(sc.get("layers", [])) + ([sc["panel"]] if sc.get("panel") else []):
        if isinstance(x, dict) and x.get("on"):
            keys.append(x["on"])
    return [k for k in dict.fromkeys(keys) if k in l["text"]]


def _spoken(q: dict) -> float:
    """audio_query の言い終わりまでの長さ(speedScale 1 のとき、前後の無音は除く)。"""
    t = 0.0
    for ap in q["accent_phrases"]:
        for m in ap["moras"]:
            t += (m.get("consonant_length") or 0.0) + m["vowel_length"]
        if ap.get("pause_mora"):
            t += ap["pause_mora"]["vowel_length"]
    return t


def marks(l: dict, style: int, speed: float) -> Dict[str, float]:
    """行の頭から、その言葉を言い始めるまでの秒。言葉の前までを読ませて長さを測る。"""
    res = {}
    keys = sync_keys(l)
    text = smooth(l["text"], style) if keys else ""
    for k in keys:
        pre = text[: re.search("、?".join(map(re.escape, k.replace("、", ""))), text).start()]      # 「、」が消えていても見つける
        pre = re.sub(r"[、。,.!?！？\s]+$", "", pre)
        res[k] = 0.05 + (_spoken(_voice(pre, style)) / speed if pre else 0.0)
    return res


def synth(lines: List[dict], out: Path, style: int = STYLE, speed: float = SPEED, lead: float = 0.15, tail: float = 1.2) -> Dict:
    """全行を合成して out/narration.wav を書き、行ごとの start/end を足した行の並びと全体の秒数を返す。"""
    out.mkdir(parents=True, exist_ok=True)
    sr = 24000
    t = lead
    chunks = []
    timed = []
    for i, l in enumerate(lines):
        if i and (l.get("section") or l.get("style") in ("end", "cta")):
            t += SECTION_GAP - GAP           # 前の行との間を節の間に広げる
        q = _voice(_spoken_text(l, style), style)
        q.update(speedScale=float(l.get("speed", speed)), outputSamplingRate=sr, prePhonemeLength=0.05, postPhonemeLength=0.05)
        w = wave.open(io.BytesIO(_post(f"{VOICEVOX}/synthesis?speaker={style}", json.dumps(q).encode(), 600)))
        a = np.frombuffer(w.readframes(w.getnframes()), np.int16)
        keep = {k: v for k, v in l.items() if k not in ("scene", "labels", "profile", "compare", "marks")}   # 時間割には場面の設定を入れない(関数が入っていると保存できない)
        mk = marks(l, style, float(l.get("speed", speed)))
        timed.append(dict(keep, start=round(t, 3), end=round(t + len(a) / sr, 3), **({"marks": mk} if mk else {})))
        chunks.append((t, a))
        t += len(a) / sr + float(l.get("pause", _gap_after(l)))
    total = t + tail
    mix = np.zeros(int(total * sr), np.int16)
    for st, a in chunks:
        i = int(st * sr)
        mix[i:i + len(a)] = a
    with wave.open(str(out / "narration.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(mix.tobytes())
    return dict(lines=timed, total=round(total, 3))
