"""歴史の地層の制作コマンド。

    python -m chiso.cli prepare-characters --tsumugi <公式立ち絵png> --kenzaki <公式イラストpng>
    python -m chiso.cli voice   scripts/x.yaml          # 音声だけ作って1本にする（抑揚の確認用）
    python -m chiso.cli draft   scripts/x.yaml          # 確認用の動画（右上に「確認用」と出る）。承認は要らない
    python -m chiso.cli reading-ok scripts/x.yaml       # 全行の kana を1行ずつ確かめたあとの控え（approve の前に要る）
    python -m chiso.cli terms   scripts/x.yaml          # 主要語（題名の語・5回以上出る語）の一覧と控えのひな形（approvals/x.terms.yaml。reading-ok の前に辞典の読みを書く）
    python -m chiso.cli quote-sheet scripts/x.yaml      # 言い過ぎの照合の用紙（全行と原文の引用を並べる。research/x_quotes.yaml。facts: のある台本）
    python -m chiso.cli quote-ok scripts/x.yaml         # 埋めた用紙を確かめて控える（facts: のある台本は approve の前に要る）
    python -m chiso.cli approve scripts/x.yaml          # 台本の承認を控える（自分の確認を回しきったあとだけ。reading-ok と quote-ok が要る）
    python -m chiso.cli build   scripts/x.yaml          # 本番の動画。承認した台本の中身と一致しないと動かない
    python -m chiso.cli shorts  scripts/x.yaml [--draft]  # short: を付けた行からショートを全部作る
    python -m chiso.cli story-short scripts/story/x.yaml [--kana]   # 物語完結型のショート（10-22。絵は tools/gen_story_art.py）
    python -m chiso.cli story-main scripts/story/x_main_look.yaml  # 物語型の本編（横）の見た目の静止画（10-24。chiso/storymain.py）。参考文献の照合と絵の点検表も出す（--build は × で止まる）
    python -m chiso.cli images  scripts/x.yaml          # look が使う絵の一覧と点検表のひな形（approvals/x.images.yaml。story-main --build の前に1枚ずつ判定を書く）
    python -m chiso.cli describe scripts/x.yaml [--keywords]   # 概要欄（章・クレジット・絵の出典。--keywords で扱う語）
    python -m chiso.cli assign  scripts/x.yaml --assets research/x_assets.md   # 絵の割り当ての下書き（out/x_assign.md）
    python -m chiso.cli keywords "織田信長" [--all]      # YouTube の検索候補でよく続く語・題名とタグの候補
    python -m chiso.cli research 伊達政宗 --kw 遺言 --phrase 政宗の木像 --fact "文::語 語"   # 出どころの候補（NDL・J-STAGE ほか）と知らない度
    python -m chiso.cli kana    scripts/x.yaml          # 全行の読みをカタカナで書き出す（読み違いの点検）
    python -m chiso.cli thumb   scripts/x.yaml [--variants]   # サムネイル（--variants で3案 a・b・c と一覧の大きさの確認用）
    python -m chiso.cli screen  scripts/x.yaml          # 本番の動画を見てもらった控え（ユーザーの OK のあとだけ）
    python -m chiso.cli upload  scripts/x.yaml --at "2026-10-05 19:00"   # 予約投稿（承認と screen が要る）
    python -m chiso.cli whoami                          # 許可したチャンネルの名前を出す（取り違えの確認）
    python -m chiso.cli playlists [--sync]              # 投稿済みを台本の playlists:／series:／shorts_playlists: の再生リストへ
    python -m chiso.cli localize scripts/x.yaml [--dry-run]   # 投稿済みの本編に台本の en:（英語の題名と説明）を付ける
    python -m chiso.cli preview  scripts/x.yaml     # 画面だけの静止コマ確認（3×3 の一覧。音声・映像の組み立てを待たない）→ out/x_preview/
    python -m chiso.cli clean [--apply]                 # 投稿・予約が済んだ台本の frames・bg を消す（書き出しの前に空きが少なければ自動）
    python -m chiso.cli reauth                          # 許可の取り直し（ブラウザで同意する。ユーザーが打つ）
    python -m chiso.cli check   scripts/x.yaml          # 素材の有無・書きすぎ・抑揚の張りつきを点検
    python -m chiso.cli qc      scripts/x.yaml [--video out/x.mp4]   # 出来上がった動画の点検（一覧・画面の替わり方・音）

台本確認は必ず通す（チャンネル共通の決まり）。approve を打つのは、ユーザーが台本に
はっきり「OK」と言ったときだけ。「見せて」「出す」は承認ではない。

読みの確認も関門（10-10。10/12〜13 の4本で聞いて分かる誤読が約50か所あった）：check が「読み：」で
辞書との食い違い・読みが割れる語・readings.yaml の巻き込み（共有ライブラリ libs/yomi）を出す（chiso/reading.py）。kana を全行確かめたら
reading-ok を打つ。approve は、その控え（台本と readings.yaml のハッシュ）が無いか合わないと止まる。
readings.yaml を変えると全台本の控えが外れる。予約・公開済みの回（posted.json に main がある回）は対象外。
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from dataclasses import replace
from pathlib import Path
from urllib.parse import unquote

import yaml

from . import check as check_mod, mix, render, script as script_mod, shorts as shorts_mod, tts, video
from . import people
from .voice import Voice, load_readings

ROOT = Path(__file__).resolve().parent.parent


def load_config() -> dict:
    with (ROOT / "config.yaml").open(encoding="utf-8") as f:
        return yaml.safe_load(f)


def assets_dir(config: dict) -> Path:
    env = os.environ.get("CHISO_ASSETS")
    return Path(env) if env else (ROOT / config["assets_dir"]).resolve()


def voices(config: dict) -> dict[str, Voice]:
    """立ち絵の2人と、人物の言葉の声（roles）。"""
    from .people import roles
    every = {**roles(config), **config["cast"]}
    return {k: Voice(style_id=c["style_id"], speed=c.get("speed", 1.0), pitch=c.get("pitch", 0.0),
                     intonation=c.get("intonation", 1.0), volume=c.get("volume", 1.0),
                     tone_strength=c.get("tone_strength", 1.0), max_intonation=c.get("max_intonation", 2.0),
                     max_speed=c.get("max_speed", 2.0), emphasis=c.get("emphasis", 1.0))
            for k, c in every.items()}


def ffmpeg() -> str:
    import shutil
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def work_dir(sc) -> Path:
    return ROOT / "work" / sc.path.stem


def out_dir() -> Path:
    d = ROOT / "out"
    d.mkdir(exist_ok=True)
    return d


# --- 承認 ---------------------------------------------------------------

def approval_path(path: Path) -> Path:
    return ROOT / "approvals" / f"{path.stem}.json"


def is_approved(path: Path) -> bool:
    a = approval_path(path)
    if not a.exists():
        return False
    return json.loads(a.read_text(encoding="utf-8")).get("sha256") == script_mod.digest(path)


def reading_ok_path(path: Path, root: Path | None = None) -> Path:
    return (root or ROOT) / "approvals" / f"{path.stem}.reading.json"


def _file_sha(p: Path) -> str:
    """ファイルの中身のハッシュ（改行は LF にそろえる。Windows の CRLF の取り出しと CI で同じ値に）。"""
    import hashlib
    return hashlib.sha256(p.read_bytes().replace(b"\r\n", b"\n")).hexdigest() if p.exists() else ""


def is_posted(path: Path, root: Path | None = None) -> bool:
    """予約・公開済みの本編か（posted.json に <名前>:main がある）。読みの関門の対象外。"""
    log = (root or ROOT) / "posted.json"
    if not log.exists():
        return False
    return any(str(e.get("key", "")) == f"{path.stem}:main" for e in json.loads(log.read_text(encoding="utf-8")))


def reading_ok_problem(path: Path, root: Path | None = None) -> str | None:
    """読みの確認の控えが使えないときの理由（使えるなら None）。予約・公開済みの回は見ない。"""
    root = root or ROOT
    if is_posted(path, root):
        return None
    a = reading_ok_path(path, root)
    if not a.exists():
        return "読みの確認の控えがありません。kana を全行確かめてから reading-ok を打ってください"
    got = json.loads(a.read_text(encoding="utf-8"))
    if got.get("sha256") != script_mod.digest(path):
        return "読みの確認のあとで台本が変わっています。変えた行の kana を確かめて reading-ok を打ち直してください"
    if got.get("readings_sha256") != _file_sha(root / "readings.yaml"):
        return "読みの確認のあとで readings.yaml が変わっています。kana を確かめて reading-ok を打ち直してください"
    return None


# --- 言い過ぎの照合・主要語の読み（12-07。同じ種類の誤りが予約済みの本編で3日続いたので、approve の前で機械で止める）---

def research_dir(override: str = "") -> Path:
    """事実カードと照合の用紙の置き場（repo の外。fact-check と同じ決まり）。"""
    return Path(override) if override else assets_dir(load_config()).parent / "research"


def quote_cards(path: Path, research: Path | None = None) -> Path | None:
    """台本の一番上の facts: のカード。facts: の無い台本（旧台本・ショート・ひな形）は None＝照合の対象外。"""
    from . import factcheck
    text = Path(path).read_text(encoding="utf-8")
    if factcheck.cards_path(text, Path()) is None:
        return None
    return factcheck.cards_path(text, research or research_dir())


def quotes_ok_path(path: Path, root: Path | None = None) -> Path:
    return (root or ROOT) / "approvals" / f"{path.stem}.quotes.json"


def quote_ok_problem(path: Path, root: Path | None = None, research: Path | None = None) -> str | None:
    """言い過ぎの照合の控えが使えないときの理由（使えるなら None）。facts: の無い台本と予約・公開済みの回は見ない。"""
    root = root or ROOT
    if is_posted(path, root):
        return None
    cards = quote_cards(path, research)
    if cards is None:
        return None
    a = quotes_ok_path(path, root)
    if not a.exists():
        return "言い過ぎの照合の控えがありません。quote-sheet → 用紙を（台本を書いていない人が）埋める → quote-ok を打ってください"
    got = json.loads(a.read_text(encoding="utf-8"))
    if got.get("sha256") != script_mod.digest(path):
        return "言い過ぎの照合のあとで台本が変わっています。quote-sheet を打ち直し、変わった行を埋めて quote-ok を打ち直してください"
    if got.get("cards_sha256") != _file_sha(cards):
        return "言い過ぎの照合のあとで事実カードが変わっています。quote-sheet を打ち直し、変わった行を埋めて quote-ok を打ち直してください"
    return None


def _quote_setup(args):
    """quote-sheet・quote-ok の共通：(台本, 今の台本から作った用紙の行, 用紙の場所, カードの場所)。対象外・カード無しは行が None。"""
    from . import factcheck
    path = Path(args.script)
    sc = script_mod.load(path)
    research = research_dir(args.research)
    cards = quote_cards(path, research)
    if cards is None:
        print("台本の一番上に facts: がありません（言い過ぎの照合の対象外）")
        return path, None, None, None
    if not cards.exists():
        print(f"事実カードの YAML が見つかりません: {cards}")
        return path, None, None, cards
    rows = factcheck.quote_rows(sc, path.read_text(encoding="utf-8"), factcheck.load_cards(cards))
    return path, rows, research / f"{path.stem}_quotes.yaml", cards


def cmd_quote_sheet(args) -> int:
    """言い過ぎの照合の用紙を research のフォルダに書く（repo は public なので引用を repo に置かない）。"""
    from . import factcheck
    path, rows, sheet, cards = _quote_setup(args)
    if rows is None:
        return 2 if cards else 0
    kept = factcheck.write_sheet(sheet, rows)
    for r in rows:
        if r["hint"]:
            print(f"  {r['n']}行目 {'／'.join(r['hint'])}｜{r['text'][:40]}")
    print(f"用紙を書きました: {sheet}（{len(rows)}行。前の用紙から引き継ぎ {kept}行・手がかりのある行 "
          f"{sum(bool(r['hint']) for r in rows)}行）。台本を書いていない人が埋めてから quote-ok")
    return 0


def cmd_quote_ok(args) -> int:
    """埋めた用紙を確かめ、通れば台本・用紙・カードのハッシュを控える（approve の前に要る）。"""
    from . import factcheck
    path, rows, sheet, cards = _quote_setup(args)
    if rows is None:
        return 2 if cards else 0
    if not sheet.exists():
        print(f"用紙がありません: {sheet}（先に quote-sheet）")
        return 2
    bad = factcheck.quote_problems(rows, factcheck.sheet_rows(sheet))
    if bad:
        for b in bad:
            print(f"  × {b}")
        print(f"言い過ぎの照合：{len(bad)}件。台本か用紙を直して打ち直してください（台本を直したら quote-sheet から）")
        return 2
    a = quotes_ok_path(path)
    a.parent.mkdir(exist_ok=True)
    a.write_text(json.dumps({"script": path.name, "sha256": script_mod.digest(path), "sheet_sha256": _file_sha(sheet),
                             "cards_sha256": _file_sha(cards)}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"言い過ぎの照合を控えました: {a.name}（台本かカードを変えたら照合し直し）")
    return 0


TERMS_HEAD = ("# 主要語の読みの控え（python -m chiso.cli terms。12-07）。yomi は辞典で確かめた読みをカタカナで、src はその辞典の名前。\n"
              "# エンジンのカナを写さない（エンジンが間違えている語を見つけるための控え）。読みが場面で変わる語は「／」で並べる。\n"
              "# 人名は、姓と名の間に「・」を入れる（アツミ・カクノジョウ）。「・」以外の所で切れて読まれると reading-ok が止まる（12-23）。\n")


def terms_path(path: Path) -> Path:
    return ROOT / "approvals" / f"{path.stem}.terms.yaml"


def load_terms(path: Path) -> dict:
    p = terms_path(path)
    data = yaml.safe_load(p.read_text(encoding="utf-8")) if p.exists() else None
    return data if isinstance(data, dict) else {}


def cmd_terms(args) -> int:
    """主要語（題名の語・語りに5回以上出る語）の一覧を出し、控えに無い語を空のまま足す。"""
    from . import reading
    path = Path(args.script)
    sc = script_mod.load(path)
    readings, src = load_readings(ROOT / "readings.yaml"), kana_source(load_config())
    terms = load_terms(path)
    for w, n in reading.main_terms(sc).items():
        have = terms.setdefault(w, {"yomi": "", "src": ""}) or {}
        print(f"  {n:3}回 {w}　エンジン：{src.kana(reading.spoken(w, readings)) or '？（繋がらない）'}"
              f"　控え：{have.get('yomi') or '（まだ）'}")
    src.save()
    p = terms_path(path)
    p.parent.mkdir(exist_ok=True)
    p.write_text(TERMS_HEAD + yaml.safe_dump(terms, allow_unicode=True, sort_keys=False), encoding="utf-8")
    print(f"控え: {p.name}（空の yomi・src を辞典で確かめて埋めてから reading-ok）")
    return 0


# --- 物語型の本編の書き出しの前：参考文献の照合・絵の点検表（12-07。予約済みの本編で、参考文献の著者の取り違え・別の本・館の過不足と、
#     絵の時代・季節の食い違い（1590年の小田原城が白い五重天守・6月の茶の湯に炉）が後から見つかった。手伝いに見させる決まりは抜けても止まらなかった）---

IMAGES_HEAD = ("# 絵の点検表（python -m chiso.cli images。12-07）。絵を1枚ずつ見た人（画像を見る手伝い）が書く。\n"
               "# when＝その絵が出る場面の年・月か季節・場所（何度も使う絵は全部の場面。lines は絵が出る行で、look の shots と同じ 0 始まり）\n"
               "# seen＝絵に見えた物の一言（建物・服・道具・季節の物）　verdict＝場面の時代・季節・話題と合えば ok（合わなければ絵か look を直す）\n"
               "# season＝絵の花木・雪・服から分かる季節（春・夏・秋・冬。分からなければ なし。桜は春）　feet＝足元（屋外・素足か足袋・写っていない。\n"
               "# 屋内・板の間・縁側で草履や草鞋をはいて見えたら、どれも書かずに絵を直す。土間は屋外と書く）\n"
               "# sha256 は絵のファイル。絵を差し替えたら images を打ち直す（その絵の when 以外は空に戻る）。\n")
SEASONS = ("春", "夏", "秋", "冬")
FEET = ("屋外", "素足か足袋", "写っていない")
IMAGE_FILL = ("seen", "season", "feet", "verdict")


def images_path(path: Path) -> Path:
    return ROOT / "approvals" / f"{path.stem}.images.yaml"


def _image_table(path: Path) -> dict:
    p = images_path(path)
    data = yaml.safe_load(p.read_text(encoding="utf-8")) if p.exists() else None
    return {k: v for k, v in data.items() if isinstance(v, dict)} if isinstance(data, dict) else {}


def _image_sha(p: Path) -> str:
    import hashlib
    return hashlib.sha256(p.read_bytes()).hexdigest() if p.exists() else ""


def image_problems(used: dict, table: dict) -> list[str]:
    """絵の点検表で書き出しを止める理由。機械が見るのは「使う絵の全部に、今のファイルに対する判定があるか」だけ（絵の中身は人が見る）。
    used は storymain.used_images、table は approvals/<台本>.images.yaml の中身。"""
    out = []
    for name, u in used.items():
        row, sha = table.get(name) or {}, _image_sha(u["path"])
        if not sha:
            out.append(f"{name}（絵のファイルが無い）")
        elif not row:
            out.append(f"{name}（表に無い）")
        elif row.get("sha256") != sha:
            out.append(f"{name}（絵を差し替えた。見直す）")
        elif str(row.get("verdict") or "").strip() != "ok":
            out.append(f"{name}（verdict が ok でない：{str(row.get('verdict') or '').strip() or '空'}）")
        elif not str(row.get("when") or "").strip() or not str(row.get("seen") or "").strip():
            out.append(f"{name}（when か seen が空）")
        else:                                            # 12-23：秋冬の行に桜の町・板の間で草履に見える絵が、verdict: ok のまま通った
            season, feet = (str(row.get(k) or "").strip() for k in ("season", "feet"))
            told = {s for s in SEASONS if s in str(row["when"])}
            if season not in (*SEASONS, "なし"):
                out.append(f"{name}（season が {'・'.join(SEASONS)}・なし のどれでもない：{season or '空'}）")
            elif season != "なし" and told != {season}:
                out.append(f"{name}（絵は{season}、when は{'・'.join(sorted(told)) or '季節が書かれていない'}）")
            if feet not in FEET:
                out.append(f"{name}（feet が {'・'.join(FEET)} のどれでもない：{feet or '空'}）")
    return out


def look_checks(look_path: Path) -> tuple[list[str], list[str]]:
    """物語型の本編の look の関門：(止めるもの, 知らせるもの)。予約・公開済みの回は見ない。
    参考文献（look の references:）は、facts: のカードがある台本だけ。絵の点検表は story: true の本編だけ。"""
    from . import factcheck, storymain
    look = yaml.safe_load(Path(look_path).read_text(encoding="utf-8"))
    path = ROOT / look["script"]
    if is_posted(path):
        return [], []
    errors, warns = [], []
    cards = quote_cards(path)
    if cards is not None and cards.exists() and look.get("references"):
        errors, warns = factcheck.reference_problems(look["references"], path.read_text(encoding="utf-8"),
                                                     factcheck.load_cards(cards))
    sc = script_mod.load(path)
    if sc.story:
        bad = image_problems(storymain.used_images(look, sc, assets_dir(load_config())), _image_table(path))
        if bad:
            errors.append(f"絵の点検表：{len(bad)}枚に、今の絵に対する判定がありません。python -m chiso.cli images {look['script']} でひな形 → "
                          "手伝いに1枚ずつ見せて when（その場面の年・月か季節・場所）と seen（見えた物）・season・feet・verdict を書く：" + "・".join(bad))
    return errors, warns


def cmd_images(args) -> int:
    """look が使う絵の一覧と、点検表のひな形（approvals/<台本>.images.yaml）。sha256 と、look の日付から分かる when は自動。
    絵が変わっていない行の点検（IMAGE_FILL）は残し、差し替えた絵は空に戻す。"""
    from . import storymain
    path = Path(args.script)
    look_path = storymain.look_for(path)
    if look_path is None:
        print("この台本の look（scripts/story/*_main_look.yaml の script:）がありません")
        return 2
    look = yaml.safe_load(look_path.read_text(encoding="utf-8"))
    used = storymain.used_images(look, script_mod.load(path), assets_dir(load_config()))
    old, table = _image_table(path), {}
    for name, u in used.items():
        row, sha = old.get(name) or {}, _image_sha(u["path"])
        keep = bool(sha) and row.get("sha256") == sha
        table[name] = {"when": str(row.get("when") or u["when"]), "lines": u["lines"],
                       **{k: str(row.get(k) or "") if keep else "" for k in IMAGE_FILL}, "sha256": sha}
        print(f"  {name}　{u['path']}　{'ファイルなし' if not sha else '判定 ' + table[name]['verdict'] if table[name]['verdict'] else '未判定'}")
    p = images_path(path)
    p.parent.mkdir(exist_ok=True)
    p.write_text(IMAGES_HEAD + yaml.safe_dump(table, allow_unicode=True, sort_keys=False, width=1000), encoding="utf-8")
    left = image_problems(used, table)
    print(f"点検表: {p.name}（使う絵 {len(used)}枚・判定の要る絵 {len(left)}枚）。1枚ずつ見て when・seen・season・feet・verdict を書く")
    return 0


def cmd_reading_ok(args) -> int:
    """全行の kana を1行ずつ確かめたあとだけ打つ。台本と readings.yaml のハッシュを控える。
    物語型の本編（story: true。予約・公開済みは除く）は、主要語の読みが控えの辞典の読みと合わないと止まる（12-07）。"""
    path = Path(args.script)
    sc = script_mod.load(path)
    if sc.story and not is_posted(path):
        from . import reading
        bad = reading.term_problems(sc, load_terms(path), load_readings(ROOT / "readings.yaml"), kana_source(load_config()))
        if bad:
            for b in bad:
                print(f"  × {b}")
            print(f"主要語の読み：{len(bad)}件。readings.yaml か控え（{terms_path(path).name}）を直して打ち直してください")
            return 2
    a = reading_ok_path(path)
    a.parent.mkdir(exist_ok=True)
    a.write_text(json.dumps({"script": path.name, "sha256": script_mod.digest(path),
                             "readings_sha256": _file_sha(ROOT / "readings.yaml")}, ensure_ascii=False, indent=1)
                 + "\n", encoding="utf-8")
    print(f"読みの確認を控えました: {a.name}（台本か readings.yaml を変えたら確かめ直し）")
    return 0


def cmd_approve(args) -> int:
    path = Path(args.script)
    script_mod.load(path)  # 壊れた台本は承認しない
    why = reading_ok_problem(path) or quote_ok_problem(path)
    if why:
        print(why)
        return 2
    a = approval_path(path)
    a.parent.mkdir(exist_ok=True)
    a.write_text(json.dumps({"script": path.name, "sha256": script_mod.digest(path)}, ensure_ascii=False, indent=1)
                 + "\n", encoding="utf-8")
    print(f"承認を控えました: {a.name}（台本を変えたら承認し直し）")
    return 0


# --- 音声 ---------------------------------------------------------------

def preflight(sc, config) -> bool:
    """作る前の点検。止めるもの（×）があれば False（音声を作る前に止める）。
    並びは check.report：止めるもの → 直すと効くもの → 参考。同じ種類は1件にまとめる（10-08）。"""
    errors = [f"素材がありません: {m}" for m in check_mod.missing_assets(sc, assets_dir(config))]
    from .people import unknown_roles
    errors += [f"人物「{who}」の声が config.yaml の roles にありません" for who in unknown_roles(config, sc)]
    errors += check_mod.glyph_errors(sc, config.get("fonts") or {})   # フォントに無い字（10-09「毐」が□で出た）
    warns: list[str] = []
    if not str(sc.path.name).startswith("sample"):
        e, w = check_mod.episode(sc)
        errors += e
        warns += w
        if sc.thumbnail:                                 # 同じ構図が3回続いたら知らせる（10-07）
            from .thumb import layout_of
            warns += check_mod.layout_streak(ROOT / "posted.json", ROOT / "scripts", sc.path.stem,
                                             layout_of(sc.thumbnail))
            if not errors:                               # 引きの要素と構図の組み合わせで文字が狭くならないか（10-08）
                from .thumb import text_room
                warns += text_room(sc.thumbnail, config, assets_dir(config))
    if not errors:                                       # 節の題が右上の札・肖像の額に隠れないか（10-09）
        from .render import Painter
        painter = Painter(config, sc, assets_dir(config), (1920, 1080))
        errors += check_mod.section_title_fit(painter)
        warns += check_mod.timeline_crowding(painter)
    e, w = check_mod.render_risks(sc, assets_dir(config))
    errors += e
    warns += w
    warns += check_mod.lint(sc, config.get("short", {}).get("max_seconds", 60))
    from . import factcheck                              # 台本と事実カードの突き合わせ（10-26。カードも # fact: も無い台本では何もしない）
    warns += factcheck.check(sc, Path(sc.path).read_text(encoding="utf-8"), assets_dir(config).parent / "research")
    from . import reading                                # 読み違い（10-10）：辞書との食い違い・割れる字・辞書の巻き込み
    e, w = reading.notes(sc, load_readings(ROOT / "readings.yaml"), kana_source(config))
    errors += e
    warns += w
    for who, (hit, n) in check_mod.saturation(sc, voices(config)).items():
        if hit:
            warns.append(f"{people.label(config, who)}：{n}行中{hit}行で抑揚が上限2.0を超えるか、1.2倍より早口です")
    rows = check_mod.report(errors, warns)
    for row in rows:
        print(f"  {row}")
    if rows:
        n = {k: sum(r.startswith(k) for r in rows) for k in ("×", "!", "・")}
        print(f"  （止める {n['×']}件・直すと効く {n['!']}件・参考 {n['・']}件）")
    return not errors


def kana_source(config):
    """読みの点検に使う VOICEVOX のカナ（control は work/kana_cache.json）。"""
    from .reading import kana_source as source
    return source(config["voicevox_url"], config["cast"]["語り"]["style_id"])


def readings_for(sc) -> dict:
    """readings.yaml を読み、この台本で辞書のキーが長い語を巻き込んでいれば知らせる（10-10。「露: つゆ」が「披露」に）。"""
    readings = load_readings(ROOT / "readings.yaml")
    from . import reading
    for row in reading.collision_lines(readings, reading.items(sc)):
        print(f"  ! 読み：{row}")
    return readings


def synthesize(sc, config) -> tuple[list[mix.Cue], float]:
    engine = tts.Voicevox(config["voicevox_url"])
    vs = voices(config)
    readings = load_readings(ROOT / "readings.yaml")
    cache = work_dir(sc) / "voice"
    spoken = {}
    for i, line in enumerate(sc.lines, 1):
        s = tts.speak_line(engine, line, vs, readings, cache)
        if s.missing_emphasis:
            print(f"  ! {i}行目: 強調《》の語が読みの中に見つかりませんでした: {s.missing_emphasis}")
        spoken[line.index] = s
        print(f"\r音声 {i}/{len(sc.lines)}", end="", flush=True)
    print()
    voicevox_guard(config)
    from .render import recap_sections
    return mix.plan(sc.lines, spoken, recap_sections(config, sc))


VOICEVOX_MAX_GB = 6.0


def voicevox_guard(config) -> None:
    """VOICEVOX のエンジンは動かし続けるとメモリを抱え込む（10-06、9/24 から動いて約15GB。
    ffmpeg が malloc に失敗して書き出しが止まった）。音声を作り終えたあと、抱えすぎなら立ち上げ直す。"""
    if os.name != "nt":
        return
    port = str(config["voicevox_url"]).rstrip("/").rsplit(":", 1)[-1]
    ps = ("[Console]::OutputEncoding = [Text.Encoding]::UTF8; "
          "$p = Get-CimInstance Win32_Process -Filter \"Name='run.exe'\" | "
          f"Where-Object {{ $_.CommandLine -like '*vv-engine*' -and $_.CommandLine -like '*{port}*' }} | Select-Object -First 1; "
          "if ($p) { '{0}|{1}|{2}' -f $p.ProcessId, $p.PrivatePageCount, $p.ExecutablePath }")
    try:
        out = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=60).stdout.strip()
    except Exception:
        return
    if not out:
        return
    pid, used, exe = out.split("|", 2)
    gb = int(used) / 1024 ** 3
    if gb < VOICEVOX_MAX_GB:
        return
    print(f"VOICEVOX のエンジンが {gb:.1f}GB 抱えているので立ち上げ直します")
    # 道のりは環境変数で渡す（10-25：コマンドの文字列に「なみ」の入った道のりを書くと ? に化けて、止めたまま起動できなかった）
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    f"Stop-Process -Id {pid} -Force; Start-Process -FilePath $env:VV_EXE "
                    f"-ArgumentList '--host','127.0.0.1','--port','{port}' -WindowStyle Hidden"], timeout=60,
                   env={**os.environ, "VV_EXE": exe})
    import time, urllib.request
    for _ in range(60):
        time.sleep(2)
        try:
            urllib.request.urlopen(f"{config['voicevox_url'].rstrip('/')}/version", timeout=2)
            return
        except Exception:
            pass
    print("  ! VOICEVOX のエンジンが立ち上がりません")


def cmd_voice(args) -> int:
    config = load_config()
    sc = script_mod.load(args.script)
    if not preflight(sc, config):
        return 3
    cues, total = synthesize(sc, config)
    target = out_dir() / f"{sc.path.stem}_voice.wav"
    mix.write_audio(cues, total, target)
    print(f"{target}（{total:.1f}秒）")
    return 0


# --- 動画 ---------------------------------------------------------------

def encode(items, audio: Path, target: Path, fps: int) -> None:
    lst = target.with_suffix(".frames.txt")
    lst.write_text(render.concat_list(items), encoding="utf-8")
    cmd = [ffmpeg(), "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-i", str(audio),
           "-r", str(fps), "-c:v", "libx264", "-tune", "stillimage", "-preset", "medium", "-crf", "20",
           "-g", str(fps * 2),                                   # 2秒ごとにキーフレーム（シークしやすい）
           "-pix_fmt", "yuv420p",
           "-af", video.loudnorm_filter(ffmpeg(), audio),        # YouTube の基準の大きさに揃える（2回に分けて）
           "-c:a", "aac", "-b:a", "192k", "-ar", "48000",
           "-movflags", "+faststart",                            # 読み込みの途中から再生できる形
           "-shortest", str(target)]
    subprocess.run(cmd, check=True)
    lst.unlink()


def _stamp(painter_cls):
    """確認用の動画の右上に「確認用」と出す。"""
    class Stamped(painter_cls):
        def base(self, state, **kw):
            img = super().base(state, **kw)
            from PIL import ImageDraw
            dr = ImageDraw.Draw(img, "RGBA")
            dr.rounded_rectangle([self.W - 170, 48, self.W - 40, 88], radius=6, fill=(180, 40, 40, 170))
            dr.text((self.W - 105, 68), "確認用", font=self.font("gothic", 24), fill=(255, 255, 255), anchor="mm")
            return img
    return Stamped


def make_video(args, draft: bool) -> int:
    config = load_config()
    if not ensure_disk(config):
        return 2
    path = Path(args.script)
    sc = script_mod.load(path)
    limit = getattr(args, "lines", None)
    if limit:                                             # 冒頭だけの確認用（見た目の確認を速く）
        if not draft:
            print("--lines は確認用（draft）だけで使えます")
            return 2
        sc.lines = sc.lines[:limit]
    if not draft and not is_approved(path):
        print("この台本は承認されていません（または承認後に変わっています）。"
              "ユーザーの OK をもらってから approve してください。確認用は draft で作れます。")
        return 2
    if not preflight(sc, config):
        return 3
    clock = Clock()
    cues, total = synthesize(sc, config)
    clock.lap("音声")
    end_card = bool(sc.next)
    if end_card:
        total += render.END_SECONDS
    wd = work_dir(sc)
    audio = wd / "voice.wav"
    from . import sfx
    mix.write_audio(cues, total, audio, sfx.events(cues) if config.get("sfx", True) else None)
    v = config["video"]
    size = (v["width"], v["height"])
    cls = _stamp(render.Painter) if draft else render.Painter
    painter = cls(config, sc, assets_dir(config), size)
    painter.layered = True                                # 背景は動かす（video.py）、前景は透明に描く
    print("前景を描いています…")
    items = render.frames(painter, cues, total, wd / ("frames-draft" if draft else "frames"), v["fps"],
                          end_card=end_card)
    clock.lap("前景")
    runs = video.runs_of(cues, total)
    if v.get("bg_motion", True):
        print("背景を動かしています…")
        bg = video.background_track(ffmpeg(), painter, runs, wd / "bg", v["fps"], size, wd / "background.mp4",
                                    workers=v.get("bg_workers", 5))
    else:                                                 # 止まった背景は動画にせず、画像の並びのまま重ねる（10-08）
        print("背景を並べています…")
        bg = wd / "background.txt"
        bg.write_text(render.concat_list(video.still_frames(ffmpeg(), painter, runs, wd / "bg", v["fps"], size,
                                                            workers=v.get("bg_workers", 5))), encoding="utf-8")
    clock.lap("背景")
    suffix = ("_draft" if draft else "") + (f"_{limit}lines" if limit else "")
    target = out_dir() / f"{path.stem}{suffix}.mp4"
    lst = wd / "overlay.txt"
    lst.write_text(render.concat_list(items), encoding="utf-8")
    print("重ねています…")
    video.compose(ffmpeg(), bg, lst, audio, target, v["fps"], preset="veryfast")
    clock.lap("重ね")
    got = video.media_seconds(ffmpeg(), target)
    if got is None or abs(got - total) > 2.0:               # 10-05：3分しかない本編が「30.7分」と出て通っていた
        raise video.LengthError(f"仕上がりの長さが合いません: {got}秒（予定 {total:.1f}秒）。work/<台本>/bg を消して作り直す")
    if bg.suffix == ".mp4":                               # 動かした背景の動画は大きいので消す（並びの .txt は残す）
        bg.unlink()
    names = {k: people.label(config, k) for k in list(config["cast"]) + sc.roles}
    (out_dir() / f"{path.stem}.srt").write_text(mix.srt(cues, names), encoding="utf-8")
    print(f"{target}（{total / 60:.1f}分）")
    print(f"かかった時間：{clock}")
    remind_mismatch(sc)
    return 0


def remind_mismatch(sc) -> None:
    """話と画面の食い違いの知らせ（10-08）を、作り終えたあとにもう一度並べる。点検の知らせは作る前に流れて読まれないので、
    コマを見る前に目に入るように。"""
    from . import match
    rows = match.notes(sc)
    if rows:
        print(f"話と画面の食い違いが{len(rows)}件あります（コマで確かめる）：")
        for r in rows:
            print(f"  ! {r}")


class Clock:
    """段ごとにかかった時間（10-08。build の遅い所を見るため）。"""
    def __init__(self):
        import time
        self._t = time.perf_counter()
        self.laps: list[tuple[str, float]] = []

    def lap(self, name: str) -> None:
        import time
        now = time.perf_counter()
        self.laps.append((name, now - self._t))
        self._t = now

    def __str__(self) -> str:
        total = sum(s for _, s in self.laps)
        return "・".join(f"{n} {s / 60:.1f}分" for n, s in self.laps) + f"（計 {total / 60:.1f}分）"


def cmd_draft(args) -> int:
    return make_video(args, draft=True)


# --- ディスク（10-15：work/<台本>/ の frames・bg が1本10〜28GB。C: が満杯になって書き出しが落ちた）--------------

DISK_AUTO_CLEAN_GB = 60      # 空きがこれより少なければ、投稿済み・予約済みの中間ファイルを自動で消す
DISK_MIN_GB = 30             # それでもこれより少なければ書き出さない


def clean_targets() -> list[Path]:
    """予約・公開が済んだ（posted.json に本編がある）台本の、作り直せる中間ファイル。音声（voice）は残す。"""
    posted = ROOT / "posted.json"
    stems = set()
    if posted.exists():
        for p in json.loads(posted.read_text(encoding="utf-8")):
            if str(p.get("key", "")).endswith(":main"):
                stems.add(str(p["key"]).split(":")[0])
    out = []
    for stem in sorted(stems):
        for sub in ("frames", "frames-draft", "bg"):
            d = ROOT / "work" / stem / sub
            if d.exists():
                out.append(d)
    return out


def _du(path: Path) -> int:
    return sum(f.stat().st_size for f in path.rglob("*") if f.is_file())


def disk_free_gb() -> float:
    import shutil
    return shutil.disk_usage(ROOT).free / 1e9


def ensure_disk(config=None) -> bool:
    """作る前に空きを見る。少なければ予約済みの中間ファイルを消し、それでも足りなければ False。"""
    import shutil
    free = disk_free_gb()
    if free >= DISK_AUTO_CLEAN_GB:
        return True
    print(f"  ! ディスクの空きが{free:.0f}GBです（{DISK_AUTO_CLEAN_GB}GB未満）。予約済みの中間ファイルを消します")
    for d in clean_targets():
        shutil.rmtree(d, ignore_errors=True)
    free = disk_free_gb()
    print(f"  空き {free:.0f}GB")
    if free < DISK_MIN_GB:
        print(f"  × ディスクの空きが{DISK_MIN_GB}GB未満のため、書き出しません（途中で落ちて壊れたコマが残るため）")
        return False
    return True


def cmd_clean(args) -> int:
    """投稿・予約が済んだ台本の frames・frames-draft・bg を消す（--apply。付けなければ一覧だけ）。"""
    import shutil
    targets = clean_targets()
    total = 0
    for d in targets:
        n = _du(d)
        total += n
        print(f"  {n / 1e9:6.1f}GB  {d.relative_to(ROOT)}")
        if args.apply:
            shutil.rmtree(d, ignore_errors=True)
    print(f"{'消しました' if args.apply else '消せます（--apply で消す）'}：合計 {total / 1e9:.1f}GB／いまの空き {disk_free_gb():.0f}GB")
    return 0


def cmd_build(args) -> int:
    return make_video(args, draft=False)


def cmd_preview(args) -> int:
    """画面だけの静止コマ確認（10-15）。音声の組み立て・映像の組み立て（ffmpeg）を待たずに、行ごとの画面を 3×3 の一覧にする。
    前景の描き直しと背景の絵は本番の書き出し（build）と同じ控え（work/<台本>/frames・bg）を使うので、あとで build しても無駄にならない。
    音声は読みの控え（voice）を使う（無ければここで作る）。out/<台本>_preview/sheetNN.jpg ができる。"""
    from PIL import Image, ImageDraw
    config = load_config()
    path = Path(args.script)
    sc = script_mod.load(path)
    if not ensure_disk(config):
        return 2
    if not preflight(sc, config):
        return 3
    clock = Clock()
    cues, total = synthesize(sc, config)
    clock.lap("音声")
    if sc.next:
        total += render.END_SECONDS
    wd = work_dir(sc)
    v = config["video"]
    size = (v["width"], v["height"])
    painter = render.Painter(config, sc, assets_dir(config), size)
    painter.layered = True
    print("前景を描いています…")
    fg = render.frames(painter, cues, total, wd / "frames", v["fps"], end_card=bool(sc.next))
    clock.lap("前景")
    print("背景を並べています…")
    runs = video.runs_of(cues, total)
    bg = video.still_frames(ffmpeg(), painter, runs, wd / "bg", v["fps"], size, workers=v.get("bg_workers", 5))
    clock.lap("背景")

    def at(items, t):
        acc = 0.0
        for path_, dur in items:
            acc += dur
            if t < acc:
                return path_
        return items[-1][0]
    out = out_dir() / f"{path.stem}_preview"
    out.mkdir(exist_ok=True)
    for old in out.glob("sheet*.jpg"):
        old.unlink()
    font = painter.font("gothic", 26, bold=True)
    W, H = 800, 450
    names = {k: people.label(config, k) for k in list(config["cast"]) + sc.roles}
    tiles = []
    for n, cue in enumerate(cues, 1):
        t = (cue.start + cue.end) / 2
        base = Image.open(at(bg, t)).convert("RGBA").resize(size)
        top = Image.open(at(fg, t)).convert("RGBA").resize(size)
        im = Image.alpha_composite(base, top).convert("RGB").resize((W, H))
        d = ImageDraw.Draw(im)
        who = names.get(cue.line.speaker, cue.line.speaker)
        d.rectangle([0, 0, W, 34], fill=(0, 0, 0))
        d.text((4, 2), f"#{n} {int(t // 60)}:{int(t % 60):02d} {who}：{cue.line.text[:14]}", font=font, fill=(255, 255, 0))
        tiles.append(im)
    for k in range(0, len(tiles), 9):
        sheet = Image.new("RGB", (W * 3, H * 3))
        for j, im in enumerate(tiles[k:k + 9]):
            sheet.paste(im, ((j % 3) * W, (j // 3) * H))
        sheet.save(out / f"sheet{k // 9 + 1:02d}.jpg", quality=88)
    print(f"{out}（{len(tiles)}コマ・{(len(tiles) + 8) // 9}枚）")
    print(f"かかった時間：{clock}")
    remind_mismatch(sc)
    return 0


def cmd_shorts(args) -> int:
    config = load_config()
    if not ensure_disk(config):
        return 2
    path = Path(args.script)
    sc = script_mod.load(path)
    if not args.draft and not is_approved(path):
        print("この台本は承認されていません。確認用は --draft で作れます。")
        return 2
    if not sc.shorts:
        print("台本に shorts がありません")
        return 1
    engine = tts.Voicevox(config["voicevox_url"])
    vs = voices(config)
    readings = readings_for(sc)
    cache = work_dir(sc) / "voice"
    sz = config["short"]
    hook_on, loop_on = shorts_mod.options(config)          # 頭の大きな問い・ループしやすい終わり（10-08）
    say_hook = shorts_mod.hook_say(config)                 # 頭の問いを つむぎの声でも読む（10-08）
    fps = config["video"]["fps"]
    for sid, meta in sc.shorts.items():
        if getattr(args, "only", None) and sid not in args.only.split(","):
            continue
        body = sc.short_lines(sid)
        hook_line, tease_line = shorts_mod.extra_lines(body, meta, say_hook and hook_on)
        cta = shorts_mod.cta_line(body, meta)
        lines = ([hook_line] if hook_line else []) + body + ([tease_line] if tease_line else []) + ([cta] if cta else [])
        spoken = {line.index: tts.speak_line(engine, line, vs, readings, cache)
                  for line in lines}
        # ショートの中では節の切れ目の長い間を入れない
        flat = [_same_section(line) for line in lines]
        cues, total = mix.plan(flat, spoken)
        wd = work_dir(sc) / f"short-{sid}"
        cls = _stamp(shorts_mod.ShortPainter) if args.draft else shorts_mod.ShortPainter
        painter = cls(config, sc, assets_dir(config), meta.get("title", ""))
        # 頭の問いの行は、下のせりふの箱を出さない（問いは上に特大で出ている）
        shown = [replace(c, line=replace(c.line, text="")) if c.line.index == -1 else c for c in cues]
        hold = (cues[0].end + shorts_mod.HOOK_AFTER) if hook_line else shorts_mod.HOOK_HOLD
        if tease_line:                                      # 最後のもう一つの疑問（10-08）。「続きは本編で」とループの画の代わり
            cc = shown.pop() if cta else None               # 最後の「高評価とチャンネル登録」（10-21）。画面は問いのまま
            tc = shown.pop()
            total = (cc or tc).end + shorts_mod.TEASE_AFTER
            items = render.frames(painter, shown, tc.start, wd / "frames", fps, with_text=True)
            items = shorts_mod.finish(items, painter, shorts_mod.hook_text(meta) if hook_on else "", wd / "hook",
                                      fps, False, hold=hold)
            items += shorts_mod.tease_items(painter, tc.line.background, shorts_mod.tease_text(meta),
                                            total - tc.start, wd / "tease")
            tail = 0.0
        else:
            end_s = shorts_mod.LOOP_END_SECONDS if loop_on else shorts_mod.END_SECONDS
            tail = shorts_mod.LOOP_TAIL if loop_on else 0.0
            total += end_s                                  # 最後に「続きは本編で」（声なし）
            items = render.frames(painter, shown, total, wd / "frames", fps, with_text=True,
                                  end_card=True, end_seconds=end_s)
            items = shorts_mod.finish(items, painter, shorts_mod.hook_text(meta) if hook_on else "", wd / "hook",
                                      fps, loop_on, hold=hold)
        total += tail
        if total > sz["max_seconds"]:
            print(f"  ! {sid}: {total:.1f}秒で、上限 {sz['max_seconds']}秒を超えています")
        audio = wd / "voice.wav"
        mix.write_audio(cues, total, audio)                 # 最後の画面の残り・ループ用の画のあいだは無音
        target = out_dir() / f"{path.stem}_short_{sid}{'_draft' if args.draft else ''}.mp4"
        encode(items, audio, target, fps)
        print(f"{target}（{total:.1f}秒）")
    return 0


def cmd_story_main(args) -> int:
    """物語型の本編（横 16:9）の見た目を静止画で（10-24。動画はまだ書き出さない）。look の stills: の時点を PNG と一覧に、
    shots: から全カットの表（out/<名前>_shotlist.md）も。"""
    from . import storymain
    config = load_config()
    errors, warns = look_checks(Path(args.look)) if not args.frames and not 0 < args.limit <= 300 else ([], [])
    for row in [f"× {e}" for e in errors] + [f"! {w}" for w in warns]:   # 参考文献の照合・絵の点検表（12-07。5分までの試し書きと --frames は見ない）
        print(f"  {row}")
    if args.build:
        if errors:
            print(f"  × 参考文献・絵の点検表の × が {len(errors)}件あるので書き出しません")
            return 2
        if not ensure_disk(config) or disk_free_gb() < 30:
            print("  × ディスクの空きが30GB未満なので書き出しません")
            return 2
        r = storymain.build(Path(args.look), config, out_dir(), limit=args.limit or None, workers=args.workers,
                            name=args.name or None)
        print(f"{r['target']}（{r['seconds']:.1f}秒・カット{r['cuts']}）")
        for k, v in r["times"].items():
            print(f"  {k}: {v / 60:.1f}分")
        print("  BGM:", {k: (round(v, 2) if isinstance(v, float) else v) for k, v in r["bgm"].items()})
        return 0
    if args.frames:                                       # 書き出しと同じ描き方で、指定の時点のコマだけ（10-26）
        pngs, sheet = storymain.frames_at(Path(args.look), config, args.frames.split(","), out_dir(),
                                          Path(args.sheet) if args.sheet else None)
        for p in pngs:
            print(p)
        print(sheet)
        return 0
    pngs, sheet, infos = storymain.stills(Path(args.look), config, out_dir(), f"_{args.ver}")
    for p, info in zip(pngs, infos):
        print(f"{p}  {info}")
    print(sheet)
    look = storymain.yaml.safe_load(Path(args.look).read_text(encoding="utf-8"))
    sm = storymain.shotlist(Path(args.look), config, out_dir() / f"{look.get('out', 'story_main')}_shotlist.md")
    print({k: v for k, v in sm.items() if k != "share"})
    print({k: f"{v / 60:.1f}分" for k, v in sm["share"].items()})
    return 0


def cmd_story_short(args) -> int:
    """物語完結型のショート（10-22）。scripts/story/*.yaml → out/<名前>_story_<番号>.mp4。--kana で読みだけ。"""
    from . import storyshort
    config = load_config()
    path = Path(args.script)
    doc = storyshort.load(path)
    errs = storyshort.problems(doc)
    for e in errs:
        print(f"  × {e}")
    readings = load_readings(ROOT / "readings.yaml")
    readings = {**readings, **{str(k): str(v) for k, v in (doc.get("readings") or {}).items()}}   # 台本ごとの読み替え（readings.yaml を変えずに足す。他の台本の読みの控えを外さないため）
    vs = voices(config)
    if args.kana:
        for row in storyshort.kana_report(doc, config, readings, tts.Voicevox(config["voicevox_url"]), vs["語り"]):
            print(row)
        return 1 if errs else 0
    if errs:
        return 3
    if not ensure_disk(config):
        return 2
    if args.stills:
        print(storyshort.stills(path, config, out_dir() / f"{path.stem}_stills.jpg"))
        return 0
    if args.frames:
        times = [float(x) for x in args.frames.split(",") if x.strip()]
        styles = [x.strip().upper() for x in args.layouts.split(",")] if args.layouts else None
        stem = doc.get("out") or path.stem
        single = out_dir() / f"{stem}_frames"
        single.mkdir(parents=True, exist_ok=True)
        pngs = storyshort.frames(path, config, vs, readings, single, ROOT / "work", times, styles)
        if styles:
            labels = [f"案{s}  {t:g}秒" for s in styles for t in times]
            sheet = storyshort.grid(pngs, len(times), out_dir() / f"{stem}_layouts.jpg", labels, font=config["fonts"]["gothic"])
        else:
            labels = [f"{t:g}秒" for t in times]
            sheet = storyshort.grid(pngs, 3, out_dir() / f"{stem}_stills.jpg", labels, font=config["fonts"]["gothic"])
        for x in pngs:
            print(x)
        print(sheet)
        return 0
    target, total = storyshort.build(path, config, vs, readings, out_dir(), ROOT / "work", draft=args.draft)
    if storyshort.PLACEHOLDERS_USED:
        print(f"  ! 仮の絵で書き出しました（確認用）: {', '.join(dict.fromkeys(storyshort.PLACEHOLDERS_USED))}")
    print(f"{target}（{total:.1f}秒）")
    if total > storyshort.MAX_SECONDS:
        print(f"  ! {total:.1f}秒で、上限 {storyshort.MAX_SECONDS:.0f}秒を超えています")
    sheet = storyshort.contact_sheet(ffmpeg(), target, out_dir() / f"{target.stem}_sheet.jpg", font=config["fonts"]["gothic"])
    print(sheet)
    return 0


def _same_section(line):
    return replace(line, section=0)


# --- 概要欄 -------------------------------------------------------------

def description(sc, config, cues, reserve: int = 0) -> str:
    """reserve：あとに足す行（この動画で扱うこと）の字数。そのぶん絵の出典の欄を詰める。
    物語型（10-24）：台本の description_head（物語の冒頭数行＋この動画でわかること）を一番上に、
    description_note（想像の台詞の断り）を目次の前に出す。"""
    out = []
    head = getattr(sc, "description_head", "") or ""
    note = getattr(sc, "description_note", "") or ""
    if head:
        out += [head, ""]
    if note:
        out += ["■ この動画の台詞について", note, ""]
    if cues:
        chs = mix.chapters(cues, [s.title for s in sc.sections])
        starts = sorted({c.line.section: c.start for c in reversed(cues)}.values())
        short = [i + 1 for i, (a, b) in enumerate(zip(starts, starts[1:])) if b - a < 10]
        if len(chs) < 3 or short:
            print(f"  ! 章が YouTube の決まりに合いません（3つ以上・各10秒以上）: 数={len(chs)} 短い節={short}")
        out += ["■ 目次"] + chs + [""]
    from .territory import credit_lines
    maps = credit_lines([json.loads(ln.figure) for ln in sc.lines if ln.figure])
    if maps:                                             # 勢力図の地図データ（12-15）
        out += ["■ 地図"] + maps + [""]
    out.append("■ 音声")
    out += [f"VOICEVOX:{n}" for n in people.credit_names(config, sc)]
    out += config.get("character_credits", [])
    seen, pics = set(), []
    for line in sc.lines:
        for pic in (line.background, line.portrait):
            label = pic and (pic.credit or pic.caption)
            if label and label not in seen:
                seen.add(label)
                pics.append(label)
    if pics:
        out += ["", "■ 画面の絵（いずれも著作権の切れた作品）"] + pics
    if sc.next:
        out += ["", f"■ 次回：{sc.next.get('title', '')}", sc.next.get("teaser", "")]
    tail = []
    if sc.series:
        tail += ["", f"#歴史の地層 #{sc.series} #世界史 #日本史 #聞き流し"]
    tail += ["", f"運営：{config.get('operator', '')}"]
    room = DESC_ROOM - reserve - len("\n".join(out)) - len("\n".join(tail)) - 2
    return "\n".join(out + source_lines(picture_sources(sc, config), room) + tail) + "\n"


DESC_ROOM = 4900   # YouTube の概要欄は5000字まで。超えると後ろ（運営・扱う語）が切れる（10-09、絵の多い回で1万字を超えた）


def source_lines(sources: list[tuple[str, str]], room: int) -> list[str]:
    """絵の出典の欄。同じ許諾をまとめて見出しの行に書く（URL のすぐ後ろに字を付けるとリンクが壊れる）。
    room 字に入らない分は件数だけ書く。"""
    if not sources:
        return []
    groups: dict[str, list[str]] = {}
    for url, lic in sources:
        groups.setdefault(lic, []).append(url)
    lines, shown = ["", "■ 絵の出典（Wikimedia Commons）"], 0
    rest = f"ほか{len(sources)}点（いずれも Wikimedia Commons。上の「画面の絵」の作品名で探せます）"
    for lic, urls in groups.items():
        head = [f"［{lic}］"] if lic else []
        for url in urls:
            if len("\n".join(lines + head + [url, rest])) > room:
                break
            lines += head + [url]
            head = []
            shown += 1
        else:
            continue
        break
    if shown < len(sources):
        lines.append(rest.replace(str(len(sources)), str(len(sources) - shown), 1))
    return lines


def picture_sources(sc, config) -> list[tuple[str, str]]:
    """使った絵の Commons のページ。素材の置き場の credits.json（取得時に控えたもの）から引く。"""
    cf = assets_dir(config) / "paintings" / "credits.json"
    if not cf.exists():
        return []
    credits = json.loads(cf.read_text(encoding="utf-8"))
    seen, out = set(), []
    for line in sc.lines:
        for pic in (line.background, line.portrait):
            if pic is None:
                continue
            key = Path(pic.image).stem
            if key in credits and key not in seen:
                seen.add(key)
                out.append((unquote(credits[key]["source"]), credits[key].get("license", "")))
    return out


def keyword_line(sc) -> str:
    """検索候補から拾った語のうち、台本で扱っているもの（「この動画で扱うこと：」の1行）。"""
    from . import keywords as kw
    name = sc.thumbnail.get("name") or next(iter(sc.people), "") or sc.question
    cache = kw.cache_path(out_dir(), name)
    if cache.exists():
        data = json.loads(cache.read_text(encoding="utf-8"))
    else:
        _, data = kw.report(name, kw.collect(name))
        cache.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    line = kw.description_line(kw.covered_words([w for w, _ in data["words"]], sc))
    if not line:
        print(f"  ! 「{name}」の検索候補の語で、台本に出てくるものがありませんでした")
    return line


def full_description(sc, config, cues, keywords: bool = True) -> str:
    """概要欄。describe と upload で同じものを作る（前は upload に扱う語の行が入らなかった）。5000字に収める。"""
    line = keyword_line(sc) if keywords else ""
    text = description(sc, config, cues, reserve=len(line) + 2 if line else 0)
    return text + ("\n" + line + "\n" if line else "")


def story_main_parts(path: Path, config) -> tuple | None:
    """物語型の本編（scripts/story/*_main_look.yaml がある台本）なら (概要欄, 字幕の道のり, 並び)。旧型なら None。look が prebuilt: true なら並びは None。
    目次・字幕の時刻は storymain の実際の並び（章題カード・本物の声の長さ）から出す（旧型の描画の時刻とは食い違うため。10-25）。"""
    from . import storymain
    look = storymain.look_for(path)
    if look is None:
        return None
    srt_p = out_dir() / f"{path.stem}.srt"
    if (yaml.safe_load(look.read_text(encoding="utf-8")) or {}).get("prebuilt"):   # 別の仕組みで書き出した回：look から作り直すと目次と字幕が動画とずれる
        desc_p = out_dir() / f"{path.stem}_description.txt"
        for f in (desc_p, srt_p):
            if not f.exists():
                raise SystemExit(f"prebuilt の回ですが、{f.name} がありません（動画と一緒に作ったものを out/ に置いてください）")
        return desc_p.read_text(encoding="utf-8"), srt_p, None
    plan = storymain.timeline(look, config)
    for prob in storymain.chapter_problems(plan):
        print(f"  ! 章：{prob}")
    srt_p.write_text(storymain.srt(plan), encoding="utf-8")
    return storymain.description(plan, config), srt_p, plan


def synthetic_media_of(path: Path, sc) -> bool:
    """AI の絵を使う動画か（containsSyntheticMedia を付ける）：物語型（story: true）か、台本の ai_images: true。"""
    raw = yaml.safe_load(Path(path).read_text(encoding="utf-8")) or {}
    return bool(getattr(sc, "story", False) or raw.get("ai_images"))


def cmd_describe(args) -> int:
    config = load_config()
    sc = script_mod.load(args.script)
    story = story_main_parts(Path(args.script), config)
    if story is not None:
        text = story[0]
        target = out_dir() / f"{sc.path.stem}_description.txt"
        target.write_text(text, encoding="utf-8")
        print(text)
        print(f"（物語型の本編：目次と字幕は storymain の並びから。字幕 {story[1].name}・{len(text)}字）")
        return 0
    cues = []
    if not args.no_voice:
        cues, _ = synthesize(sc, config)
    text = full_description(sc, config, cues, keywords=args.keywords)
    target = out_dir() / f"{sc.path.stem}_description.txt"
    target.write_text(text, encoding="utf-8")
    print(text)
    return 0


def cmd_keywords(args) -> int:
    """YouTube の検索候補から、名前のあとによく続く語を数える。題名・タグ・概要欄の語の下書きも出す。"""
    from . import keywords as kw
    raw = kw.collect(args.name, full=args.all)
    if not any(raw.values()):
        print("検索候補が1件も取れませんでした（通信を確かめる）")
        return 1
    text, data = kw.report(args.name, raw)
    cache = kw.cache_path(out_dir(), args.name)
    cache.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    cache.with_suffix(".md").write_text(text, encoding="utf-8")
    print(text)
    print(f"控え：{cache.with_suffix('.md').as_posix()}")
    return 0


def cmd_assign(args) -> int:
    """絵の一覧（research の *_assets.md）と台本の各行を照らし、どの行でどの絵に替えるかの下書きを out/x_assign.md に。"""
    from . import assign
    sc = script_mod.load(args.script)
    assets = assign.parse_assets(Path(args.assets).read_text(encoding="utf-8"))
    if not assets:
        print(f"絵の一覧の表が読めません（「ファイル名」の列がある表）: {args.assets}")
        return 1
    picks = assign.draft(sc, assets)
    text = assign.report(sc, assets, picks)
    target = out_dir() / f"{sc.path.stem}_assign.md"
    target.write_text(text, encoding="utf-8")
    print(text)
    print(f"控え：{target.as_posix()}")
    return 0


def cmd_kana(args) -> int:
    """全行の読みをカタカナで書き出す。読み違いを音を出す前に見つけるため。"""
    from .voice import apply_readings, split_emphasis
    config = load_config()
    sc = script_mod.load(args.script)
    engine = tts.Voicevox(config["voicevox_url"])
    readings = readings_for(sc)
    vs = voices(config)
    for line in sc.lines:
        q = engine.query(apply_readings(split_emphasis(line.text)[0], readings), vs.get(line.speaker, vs["語り"]).style_id)
        phrases, _ = __import__("chiso.voice", fromlist=["join_n_phrases"]).join_n_phrases(q["accent_phrases"])
        kana = "／".join("".join(m["text"] for m in p["moras"]) for p in phrases)
        print(f"{line.index + 1:3} {people.label(config, line.speaker)[:2]} {kana}")
    from .reading import items
    for label, text in items(sc)[len(sc.lines):]:          # ショートの頭の問い・最後の問い（つむぎが読む。10-10）
        q = engine.query(apply_readings(split_emphasis(text)[0], readings), vs[shorts_mod.TEASER].style_id)
        phrases, _ = __import__("chiso.voice", fromlist=["join_n_phrases"]).join_n_phrases(q["accent_phrases"])
        print(f"{label} {'／'.join(''.join(m['text'] for m in p['moras']) for p in phrases)}")
    return 0


def cmd_thumb(args) -> int:
    from . import thumb
    config = load_config()
    sc = script_mod.load(args.script)
    if not sc.thumbnail:
        print("台本に thumbnail の欄がありません")
        return 1
    out = Path(args.out) if args.out else out_dir()
    out.mkdir(parents=True, exist_ok=True)
    stem = sc.path.stem
    if args.variants:                     # 3案（YouTube Studio の「テストと比較」用）
        imgs = thumb.make_variants(sc, config, assets_dir(config), work_dir(sc))
        for k, img in imgs.items():
            img.save(out / f"{stem}_thumbnail_{k}.png")
            print(out / f"{stem}_thumbnail_{k}.png")
        thumb.variants_preview(imgs, config["fonts"]["gothic"]).save(out / f"{stem}_thumbnail_variants_preview.png")
        print(out / f"{stem}_thumbnail_variants_preview.png")
        return 0
    img = thumb.make(sc, config, assets_dir(config), work_dir(sc))
    target = out / f"{stem}_thumbnail.png"
    img.save(target)
    thumb.preview(img).save(out / f"{stem}_thumbnail_preview.png")
    print(target)
    return 0


def cmd_check(args) -> int:
    config = load_config()
    sc = script_mod.load(args.script)
    ok = preflight(sc, config)
    print("点検は終わりました" + ("" if ok else "（× を直すまで draft・build は止まります）"))
    return 0 if ok else 3


def cmd_qc(args) -> int:
    """出来上がった動画を見る：20秒ごとの一覧（節ごとの段）・画面が大きく変わらない区間・字幕と長さの差・音の大きさ・無音。"""
    from . import qc
    config = load_config()
    sc = script_mod.load(args.script)
    video_path = Path(args.video) if args.video else out_dir() / f"{sc.path.stem}.mp4"
    if not video_path.exists():
        print(f"動画がありません: {video_path.as_posix()}")
        return 1
    stem = sc.path.stem
    png, md = out_dir() / f"{stem}_qc.png", out_dir() / f"{stem}_qc.md"
    print(f"{video_path.as_posix()} を読んでいます（1回通して見ます）…")
    lines = qc.run(ffmpeg(), sc, video_path, png, md, config.get("fonts", {}).get("gothic"),
                   end_seconds=render.END_SECONDS if sc.next else 0.0)
    print("\n".join(lines))
    print(f"\n控え：{md.as_posix()}")
    return 0


# --- 投稿 ---------------------------------------------------------------

def screened_path(path: Path) -> Path:
    return ROOT / "approvals" / f"{path.stem}.screened.json"


def _sha(p: Path) -> str:
    import hashlib
    h = hashlib.sha256()
    with p.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def cmd_screen(args) -> int:
    """本番の動画をユーザーが見て OK と言ったときだけ打つ（投稿の前に動画を見せる決まり）。"""
    path = Path(args.script)
    video = out_dir() / f"{path.stem}.mp4"
    if not video.exists():
        print(f"本番の動画がありません: {video}（build を先に）")
        return 1
    a = screened_path(path)
    a.write_text(json.dumps({"video": video.name, "sha256": _sha(video)}, ensure_ascii=False) + chr(10),
                 encoding="utf-8")
    print(f"動画の確認を控えました: {a.name}（動画を作り直したら確認し直し）")
    return 0


TAGS = ["歴史", "世界史", "日本史", "聞き流し", "歴史解説", "歴史の地層"]


def shorts_screened_path(path: Path) -> Path:
    return ROOT / "approvals" / f"{path.stem}.shorts.screened.json"


def short_video(path: Path, sid: str) -> Path:
    return out_dir() / f"{path.stem}_short_{sid}.mp4"


def cmd_screen_shorts(args) -> int:
    """本番のショートをユーザーが見て OK と言ったときだけ打つ。全ショートの動画のハッシュを控える。"""
    path = Path(args.script)
    sc = script_mod.load(path)
    got = {}
    for sid in sc.shorts:
        v = short_video(path, sid)
        if not v.exists():
            print(f"本番のショートがありません: {v.name}（shorts を先に）")
            return 1
        got[sid] = _sha(v)
    shorts_screened_path(path).write_text(json.dumps(got, ensure_ascii=False, indent=1) + chr(10), encoding="utf-8")
    print(f"ショート{len(got)}本の確認を控えました")
    return 0


def cmd_upload_shorts(args) -> int:
    """ショートを順に予約投稿する。--start から --every 分ごと。投稿済みのものは飛ばす。"""
    from . import shortpost, upload as up
    config = load_config()
    path = Path(args.script)
    sc = script_mod.load(path)
    if not is_approved(path):
        print("台本が承認されていません")
        return 2
    sp = shorts_screened_path(path)
    seen = json.loads(sp.read_text(encoding="utf-8")) if sp.exists() else {}
    log = ROOT / "posted.json"
    main = up.already_posted(log, f"{path.stem}:main")
    sids = [s for s in sc.shorts if not args.only or s in args.only.split(",")]
    times = shortpost.schedule(args.start, args.every, len(sids))
    for sid in sids:
        v = short_video(path, sid)
        if not v.exists() or seen.get(sid) != _sha(v):
            print(f"{sid}: 本番のショートを見せて OK をもらってから screen-shorts（作り直したら確認し直し）")
            return 2
    svc = _service(need_manage=bool(sc.shorts_playlists))
    if svc is None:
        return 2
    for sid, at in zip(sids, times):
        key = f"{path.stem}:short:{sid}"
        done = up.already_posted(log, key)
        if done:
            print(f"{sid}: もう投稿してあります https://youtu.be/{done['video_id']}")
            continue
        publish_at = up.publish_time(at)
        t = shortpost.title(sc, sid)
        desc = shortpost.description(sc, config, sid, main and main["video_id"])
        print(f"{sid}: {t}（{at}）")
        vid = up.upload(svc, short_video(path, sid), t, desc, shortpost.tags(sc, sid), publish_at)
        up.record(log, {"key": key, "video_id": vid, "title": t, "publish_at": at})
        print(f"  予約しました: https://youtu.be/{vid}")
        _into_playlists(svc, sc.shorts_playlists, key, vid)
    return 0


def story_short_screened(path: Path) -> Path:
    return ROOT / "approvals" / f"{path.stem}.screened.json"


def cmd_story_short_screen(args) -> int:
    """物語型ショートの本番の動画をユーザーが見て OK と言ったときだけ打つ（台本を何本でも）。動画のハッシュを控える。"""
    from . import storyshort
    for raw in args.scripts:
        path = Path(raw)
        video = storyshort.video_of(path)
        if not video.exists():
            print(f"本番の動画がありません: {video}（story-short を先に）")
            return 1
        story_short_screened(path).write_text(json.dumps({"video": video.name, "sha256": _sha(video)}, ensure_ascii=False) + chr(10),
                                              encoding="utf-8")
        print(f"動画の確認を控えました: {path.stem}（{video.name}）")
    return 0


def cmd_story_short_upload(args) -> int:
    """物語型ショートを順に予約投稿する（10-25）。--at から --every 分ごと。posted.json の鍵は <本編>:short:<s10 など>。
    containsSyntheticMedia を付ける。題名は台本の yt_title、概要欄は storyshort.post_description、再生リストは本編の台本の shorts_playlists。"""
    from . import shortpost, storyshort, upload as up
    config = load_config()
    paths = [Path(p) for p in args.scripts]
    log = ROOT / "posted.json"
    main_stem = args.main
    main_sc = script_mod.load(ROOT / "scripts" / f"{main_stem}.yaml")
    main = up.already_posted(log, f"{main_stem}:main")
    if not main:
        print(f"本編 {main_stem}:main が posted.json にありません（本編へのリンクが作れない）")
        return 2
    for path in paths:
        a = story_short_screened(path)
        v = storyshort.video_of(path)
        if not a.exists() or not v.exists() or json.loads(a.read_text(encoding="utf-8"))["sha256"] != _sha(v):
            print(f"{path.stem}: 本番の動画を見せて OK をもらってから story-short-screen（作り直したら確認し直し）")
            if not args.dry_run:
                return 2
    times = shortpost.schedule(args.at, args.every, len(paths))
    # ショートの再生リストは既定で入れない（11-04 ユーザー「ショートの再生リストは不要」）。入れるときだけ --playlists
    lists = main_sc.shorts_playlists if args.playlists else []
    svc = None if args.dry_run else _service(need_manage=bool(lists))
    if svc is None and not args.dry_run:
        return 2
    for path, at in zip(paths, times):
        doc = storyshort.load(path)
        sid = path.stem.rsplit("_", 1)[-1]
        key = f"{main_stem}:short:{sid}"
        done = up.already_posted(log, key)
        if done:
            print(f"{sid}: もう投稿してあります https://youtu.be/{done['video_id']}")
            continue
        title = str(doc.get("yt_title") or doc.get("title"))[:100]
        known = {pic.image: (pic.credit or pic.caption) for line in main_sc.lines for pic in (line.background, line.portrait) if pic}
        desc = storyshort.post_description(doc, config, main["video_id"], known)
        tags = list(dict.fromkeys(TAGS + list(main_sc.tags)))[:30]
        print(f"{sid}: {title}（{at}）")
        if args.dry_run:
            print(desc)
            continue
        vid = up.upload(svc, storyshort.video_of(path, doc), title, desc, tags, up.publish_time(at), synthetic_media=True)
        up.record(log, {"key": key, "video_id": vid, "title": title, "publish_at": at})
        print(f"  予約しました: https://youtu.be/{vid}")
        if lists:
            _into_playlists(svc, lists, key, vid)
    return 0


def cmd_upload(args) -> int:
    from . import upload as up
    config = load_config()
    path = Path(args.script)
    sc = script_mod.load(path)
    video = out_dir() / f"{path.stem}.mp4"
    if not is_approved(path):
        print("台本が承認されていません。ユーザーの OK のあと approve してください")
        return 2
    a = screened_path(path)
    if not a.exists() or not video.exists() or json.loads(a.read_text(encoding="utf-8"))["sha256"] != _sha(video):
        print("本番の動画をユーザーに見せて OK をもらってから screen してください（動画を作り直したら確認し直し）")
        return 2
    log = ROOT / "posted.json"
    key = f"{path.stem}:main"
    done = up.already_posted(log, key)
    if done:
        print(f"もう投稿してあります: https://youtu.be/{done['video_id']}（{done['publish_at']}）")
        return 1
    publish_at = up.publish_time(args.at)
    story = story_main_parts(path, config)
    if story is not None:                                 # 物語型の本編：概要欄・目次・字幕は storymain の並びから
        desc, srt_story, _plan = story
    else:
        cues, _ = synthesize(sc, config)
        desc = full_description(sc, config, cues)
    synthetic = synthetic_media_of(path, sc)
    thumb_p = out_dir() / f"{path.stem}_thumbnail.png"
    if not thumb_p.exists():
        from . import thumb
        thumb.make(sc, config, assets_dir(config), work_dir(sc)).save(thumb_p)
    srt = srt_story if story is not None else out_dir() / f"{path.stem}.srt"   # 無ければ字幕なしで上がる（upload は有るときだけ付ける）
    tags = list(dict.fromkeys(TAGS + list(sc.tags) + [x for x in (sc.series, sc.thumbnail.get("name", "")) if x]))
    from . import channel
    loc = channel.localizations(sc.en, desc) if sc.en else None     # 章の数の食い違いは投稿の前に止める
    svc = _service(need_manage=bool(sc.en or sc.playlists))
    if svc is None:
        return 2
    print(f"投稿します：{sc.title}"); print(f"  公開 {args.at}（日本時間）")
    if synthetic:
        print("  改変・合成されたコンテンツ（containsSyntheticMedia）を申告します")
    vid = up.upload(svc, video, sc.title, desc, tags, publish_at, thumb_p, srt, localizations=loc, synthetic_media=synthetic)
    up.record(log, {"key": key, "video_id": vid, "title": sc.title, "publish_at": args.at})
    print(f"予約しました: https://youtu.be/{vid}")
    _into_playlists(svc, sc.playlists, key, vid)
    return 0


def _service(need_manage: bool = False):
    """許可を読み、チャンネルが「歴史の地層」かを確かめる。足りなければ取り直しの手順を出して None。"""
    from . import upload as up
    try:
        svc = up.service(need_manage=need_manage)
    except up.NeedConsent as err:
        print(str(err))
        return None
    name = up.channel_title(svc)
    if "歴史の地層" not in name:
        print(f"許可しているチャンネルが違います: {name}\n" + up.REAUTH)
        return None
    print(f"  チャンネル：{name}")
    return svc


def _into_playlists(svc, names, key: str, vid: str) -> None:
    """投稿した1本を再生リストへ。落ちても投稿は済んでいるので警告だけ（あとで playlists --sync）。"""
    if not names:
        return
    from . import channel
    p = channel.Plan()
    for n in names:
        p.add(n, key, vid)
    try:
        channel.sync(svc, p, channel.load_descriptions(ROOT / "playlists.yaml"), channel.Budget(1000))
    except Exception as err:  # noqa: BLE001
        print(f"! 再生リストに入りませんでした（{str(err)[:80]}）。あとで playlists --sync を打ってください")


def posted_scripts(root: Path = ROOT) -> dict:
    """posted.json に出てくる台本（stem → Script）。"""
    log = root / "posted.json"
    entries = json.loads(log.read_text(encoding="utf-8")) if log.exists() else []
    out = {}
    for stem in dict.fromkeys(str(e.get("key", "")).split(":")[0] for e in entries):
        f = root / "scripts" / f"{stem}.yaml"
        if f.exists():
            out[stem] = script_mod.load(f)
    return out


def cmd_playlists(args) -> int:
    """投稿済みの動画を再生リストへ。--sync が無ければ計画を出すだけ（API を使わない）。"""
    from . import channel
    log = ROOT / "posted.json"
    posted = json.loads(log.read_text(encoding="utf-8")) if log.exists() else []
    if args.update_meta:
        svc = _service(need_manage=True)
        if svc is None:
            return 2
        budget = channel.Budget(args.budget)
        r = channel.update_meta(svc, channel.load_descriptions(ROOT / "playlists.yaml"), budget)
        print(f"書き換えたリスト {len(r['updated'])}・見つからない {r['missing']}（使った単位 約{budget.used}）")
        return 1 if r["stopped"] else 0
    p = channel.plan(posted_scripts(), posted, args.only)
    if args.mains_only:
        p.lists = {n: [kv for kv in items if kv[0].endswith(":main")] for n, items in p.lists.items()}
        p.lists = {n: items for n, items in p.lists.items() if items}
    if not p.lists:
        print("入れる再生リストがありません（台本に playlists:・series:・shorts_playlists: を書く）")
        return 0
    for name, items in p.lists.items():
        print(f"■ {name}（{len(items)}本）")
        for key, vid in items:
            print(f"  {key}  https://youtu.be/{vid}")
    print(f"書き込みは最大 {p.max_units()} 単位（作る1つ・足す1本ごとに50。入っているものは飛ばす）／1日の枠は 10,000")
    if not args.sync:
        print("（計画だけ。入れるのは --sync）")
        return 0
    svc = _service(need_manage=True)
    if svc is None:
        return 2
    budget = channel.Budget(args.budget)
    r = channel.sync(svc, p, channel.load_descriptions(ROOT / "playlists.yaml"), budget)
    print(f"作ったリスト {len(r['created'])}・足した動画 {len(r['added'])}・入っていた {r['skipped']}（使った単位 約{budget.used}）")
    return 1 if r["stopped"] else 0


def cmd_localize(args) -> int:
    """投稿済みの本編に英語の題名と説明を付ける。video_id は posted.json から。"""
    from . import channel, upload as up
    path = Path(args.script)
    sc = script_mod.load(path)
    if not sc.en:
        print("台本に en: {title, description, chapters} がありません")
        return 2
    done = up.already_posted(ROOT / "posted.json", f"{path.stem}:main")
    if not done:
        print(f"posted.json に {path.stem}:main がありません（まだ投稿していない回は upload のときに付きます）")
        return 2
    svc = _service(need_manage=True)
    if svc is None:
        return 2
    body = channel.localize(svc, done["video_id"], sc.en, dry_run=args.dry_run)
    en = body["localizations"]["en"]
    print(f"https://youtu.be/{done['video_id']}")
    print(f"題名（英語）：{en['title']}")
    print(en["description"])
    if not args.dry_run:
        print("英語の題名と説明を付けました（videos.update 50 単位）")
    return 0


def cmd_reauth(args) -> int:
    """許可の取り直し。ブラウザが開くので、ユーザーが「歴史の地層」を選んで同意する。"""
    from . import upload as up
    backup = up.reauth()
    if backup:
        print(f"古い許可は残してあります: {backup}")
    svc = _service(need_manage=True)
    if svc is None:
        if backup:
            print(f"前の許可に戻すときは {backup.name} を token.json に名前を戻す")
        return 2
    print("投稿・再生リスト・英語の題名を書き込めます")
    return 0


def cmd_whoami(args) -> int:
    from . import upload as up
    try:
        cred = up.credentials()
    except up.NeedConsent as err:
        print(str(err))
        return 2
    *_, build, _ = up._deps()
    print(up.channel_title(build("youtube", "v3", credentials=cred)))
    ok = up.can_manage(up.granted_scopes(cred))
    print("許可：投稿" + ("・再生リスト・英語の題名（videos.update）" if ok else "だけ（再生リストと英語の題名には reauth が要る）"))
    return 0


# --- 立ち絵 -------------------------------------------------------------

def cmd_prepare_characters(args) -> int:
    from .helmet import PLACEMENTS, put
    config = load_config()
    out = assets_dir(config) / "characters"
    out.mkdir(parents=True, exist_ok=True)
    for key, src in (("tsumugi", args.tsumugi), ("kenzaki", args.kenzaki)):
        cx, rim_y, w, angle, keep = PLACEMENTS[key]
        put(src, str(out / f"{key}_helmet.png"), cx, rim_y, w, angle, keep=keep)
    from . import jaw
    cx, rim_y, w, angle, keep = PLACEMENTS["kenzaki"]
    jaw.build(args.kenzaki, out / "kenzaki_faces", lambda s_, o_: put(s_, o_, cx, rim_y, w, angle, keep=keep))
    if args.tsumugi_psd:
        # サムネイル用：驚いた顔（目＝見開く・口＝わあ！・眉＝困る・「！」・私服）
        from psd_tools import PSDImage
        psd = PSDImage.open(args.tsumugi_psd)
        want = {"!口": "*わあ！", "!目": "*見開く", "!眉": "*困る"}
        for g in psd:
            if g.name == "!体部分":
                for c in g:
                    if c.name in ("制服", "私服"):
                        c.visible = (c.name == "私服")
            elif g.name in want:
                for c in g:
                    c.visible = (c.name == want[g.name])
            elif g.name == "!アクセサリー":
                for c in g:
                    c.visible = c.name in ("ホクロ", "！")
        face = psd.composite(force=True)
        tmp = out / "_tsumugi_surprised.png"
        face.crop(face.getbbox()).save(tmp)
        cx, rim_y, w, angle, keep = PLACEMENTS["tsumugi"]
        put(str(tmp), str(out / "tsumugi_surprised_helmet.png"), cx, rim_y, w, angle, keep=keep)
        tmp.unlink()
    print(f"立ち絵を作りました: {out}")
    return 0


def cmd_research(args) -> int:
    """出どころの候補を入口（NDL・J-STAGE・ジャパンサーチ・Wikisource）から集め、知らない度と食い違いの欄を付けて md に。"""
    from . import research
    out = Path(args.out) if args.out else assets_dir(load_config()).parent / "research"
    token = Path(args.token) if args.token else assets_dir(load_config()).parent / "secrets" / "token.json"
    path = research.run(args.topic, args.kw, args.phrase, args.fact, out, name=args.name,
                        wiki_title=args.wiki, world=args.world, slug=args.slug, cards=args.cards or bool(args.cards_in),
                        pdfs=args.pdf, cards_in=args.cards_in, yt=args.yt, yt_budget=args.yt_budget, token=token,
                        plan=args.plan, chain=args.chain, naj=not args.no_naj)
    print(f"書き出しました: {path}")
    return 0


def cmd_fact_check(args) -> int:
    """台本の `# fact:` と事実カードのつながり・冒頭3分の知らない事実の数（chiso/factcheck.py）。"""
    from . import factcheck
    sc = script_mod.load(args.script)
    text = Path(args.script).read_text(encoding="utf-8")
    research_dir = Path(args.research) if args.research else assets_dir(load_config()).parent / "research"
    rows = factcheck.summary(sc, text, research_dir)
    warns = factcheck.check(sc, text, research_dir)
    if not rows and not warns:
        print("事実カードも # fact: もありません（点検しません）")
        return 0
    for r in rows:
        print(f"  {r}")
    for w in warns:
        print(f"  ! {w}")
    return 0


def main(argv=None) -> int:
    p = argparse.ArgumentParser(prog="chiso")
    sub = p.add_subparsers(dest="cmd", required=True)
    for name, fn in [("voice", cmd_voice), ("draft", cmd_draft), ("approve", cmd_approve), ("build", cmd_build)]:
        s = sub.add_parser(name)
        s.add_argument("script")
        if name == "draft":
            s.add_argument("--lines", type=int, help="冒頭の何行だけで作る（見た目の確認用）")
        s.set_defaults(fn=fn)
    s = sub.add_parser("shorts")
    s.add_argument("script")
    s.add_argument("--draft", action="store_true")
    s.add_argument("--only", help="作るショートだけ（例 s1,s3）")
    s.set_defaults(fn=cmd_shorts)
    s = sub.add_parser("story-main")
    s.add_argument("look")
    s.add_argument("--ver", default="v3", help="静止画の版（out/<名前>_stills_<版>.jpg）")
    s.add_argument("--build", action="store_true", help="本編（横）を書き出す（音声・BGM 込み）")
    s.add_argument("--limit", type=float, default=0, help="--build と一緒に：頭の何秒だけ書き出す（試し）")
    s.add_argument("--workers", type=int, default=4, help="--build：並行で描く本数")
    s.add_argument("--name", default="", help="--build：出力の名前（既定は台本の名前。out/<名前>.mp4）")
    s.add_argument("--frames", default="", help="書き出さず、書き出しと同じ描き方でこの時点のコマを PNG と一覧に（秒・L行・L行+秒・C章・end。例 L0,L19+3,C2,end）")
    s.add_argument("--sheet", default="", help="--frames の一覧の置き場（既定 out/<名前>_frames.jpg）")
    s.set_defaults(fn=cmd_story_main)
    s = sub.add_parser("story-short")
    s.add_argument("script")
    s.add_argument("--kana", action="store_true", help="読みをカタカナで出すだけ（音は作らない）")
    s.add_argument("--draft", action="store_true", help="届いていない絵（shot の file）を placeholder の仮の絵で置き換えて、確認用（_draft）に書き出す")
    s.add_argument("--frames", default="", help="動画を書き出さず、本番の声の時刻でこの秒のコマを PNG と一覧に（例 0,4,18）")
    s.add_argument("--layouts", default="", help="--frames と一緒に：上の常時表示の案を並べる（例 A,B,C）")
    s.add_argument("--stills", action="store_true", help="声を作らず、各フレーズの途中の1コマの一覧だけ作る（絵の確認用）")
    s.set_defaults(fn=cmd_story_short)
    s = sub.add_parser("describe")
    s.add_argument("script")
    s.add_argument("--no-voice", action="store_true", help="章の時刻を出さない（音声を作らない）")
    s.add_argument("--keywords", action="store_true", help="最後に「この動画で扱うこと：」（検索候補の語のうち台本に出てくるもの）")
    s.set_defaults(fn=cmd_describe)
    s = sub.add_parser("assign")
    s.add_argument("script")
    s.add_argument("--assets", required=True, help="絵の一覧（research/x_assets.md）")
    s.set_defaults(fn=cmd_assign)
    s = sub.add_parser("keywords")
    s.add_argument("name", help="人物・出来事の名前（例：織田信長）")
    s.add_argument("--all", action="store_true", help="頭文字をあ〜ん全部（46回）。既定は各行の頭の10回")
    s.set_defaults(fn=cmd_keywords)
    s = sub.add_parser("research", help="出どころの候補を無料の入口から集めて research/<題>_sources_YYYYMMDD.md に（chiso/research.py）")
    s.add_argument("topic", help="人物・出来事の名前（例：伊達政宗）")
    s.add_argument("--kw", action="append", default=[], help="名前と組み合わせて探す語（何度でも。例 --kw 瑞鳳殿 --kw 遺言）")
    s.add_argument("--phrase", action="append", default=[],
                   help="NDL デジタルの全文で探す句（空白なしの1句。旧字の本も多い。例 --phrase 政宗の木像）")
    s.add_argument("--fact", action="append", default=[],
                   help="知らない度を測る事実の候補「表示の文::語1 語2」（語が全部 Wikipedia に出るかを見る）")
    s.add_argument("--name", default="", help="ファイル名の題（省けば topic）")
    s.add_argument("--wiki", default="", help="Wikipedia の記事名が topic と違うとき")
    s.add_argument("--world", action="store_true", help="世界史：英語の Wikisource も探す")
    s.add_argument("--out", default="", help="書き出す場所（省けば assets_dir の隣の research/）")
    s.add_argument("--cards", action="store_true", help="事実カード research/<題>_facts_YYYYMMDD.yaml を作る（--fact ごとに1枚。chiso/facts.py）")
    s.add_argument("--slug", default="", help="カードの ID の頭（例 masamune → masamune-01）")
    s.add_argument("--pdf", action="append", default=[],
                   help="人が開いた PDF の URL（「URL::題」も可）。道具が本文を読んで該当箇所を抜く（全国遺跡報告総覧・J-STAGE の PDF など）")
    s.add_argument("--cards-in", action="append", default=[], help="Agent が WebSearch・WebFetch で集めた事実カード（同じ形の YAML）を合わせる")
    s.add_argument("--yt", action="store_true", help="他チャンネルでの既出を YouTube Data API で測る（読み取りのみ・単位を出す）")
    s.add_argument("--yt-budget", type=int, default=1000, help="YouTube Data API の単位の上限（検索1回100）")
    s.add_argument("--token", default="", help="YouTube の token.json（省けば secrets/token.json）")
    s.add_argument("--plan", action="store_true", help="別名・旧字・和暦・史料名・研究者名・英語名と、種類ごとの site: 検索語を research/<題>_plan_YYYYMMDD.md に")
    s.add_argument("--chain", action="store_true", help="Wikipedia の脚注と J-STAGE 論文の参考文献から、まだ無い文献をたどる（2段まで）")
    s.add_argument("--no-naj", action="store_true", help="国立公文書館デジタルアーカイブを叩かない（Crawl-delay 30 秒）")
    s.set_defaults(fn=cmd_research)
    s = sub.add_parser("fact-check", help="台本の # fact: と事実カード（research/<題>_facts_*.yaml）の突き合わせ")
    s.add_argument("script")
    s.add_argument("--research", default="", help="カードの置き場（省けば assets_dir の隣の research/）")
    s.set_defaults(fn=cmd_fact_check)
    s = sub.add_parser("thumb")
    s.add_argument("script")
    s.add_argument("--variants", action="store_true", help="3案（a・b・c）と一覧の大きさの確認用を作る")
    s.add_argument("--out", help="書き出す場所（省けば out/）")
    s.set_defaults(fn=cmd_thumb)
    for name, fn in [("kana", cmd_kana), ("check", cmd_check), ("screen", cmd_screen), ("reading-ok", cmd_reading_ok),
                     ("terms", cmd_terms), ("quote-sheet", cmd_quote_sheet), ("quote-ok", cmd_quote_ok),
                     ("images", cmd_images)]:
        s = sub.add_parser(name)
        s.add_argument("script")
        if name.startswith("quote-"):
            s.add_argument("--research", default="", help="カードと用紙の置き場（省けば assets_dir の隣の research/）")
        s.set_defaults(fn=fn)
    s = sub.add_parser("qc")
    s.add_argument("script")
    s.add_argument("--video", help="点検する動画（省けば out/<台本>.mp4）")
    s.set_defaults(fn=cmd_qc)
    s = sub.add_parser("upload")
    s.add_argument("script")
    s.add_argument("--at", required=True, help="公開時刻（日本時間）'YYYY-MM-DD HH:MM'。9時〜24時")
    s.set_defaults(fn=cmd_upload)
    s = sub.add_parser("screen-shorts")
    s.add_argument("script")
    s.set_defaults(fn=cmd_screen_shorts)
    s = sub.add_parser("upload-shorts")
    s.add_argument("script")
    s.add_argument("--start", required=True, help="最初の公開時刻（日本時間）'YYYY-MM-DD HH:MM'")
    s.add_argument("--every", type=int, default=60, help="何分ごとに出すか")
    s.add_argument("--only", default="", help="s1,s3 のように一部だけ")
    s.set_defaults(fn=cmd_upload_shorts)
    s = sub.add_parser("story-short-screen")
    s.add_argument("scripts", nargs="+")
    s.set_defaults(fn=cmd_story_short_screen)
    s = sub.add_parser("story-short-upload")
    s.add_argument("scripts", nargs="+")
    s.add_argument("--at", required=True, help="最初の公開時刻（日本時間）'YYYY-MM-DD HH:MM'")
    s.add_argument("--every", type=int, default=60, help="何分ごとに出すか")
    s.add_argument("--main", default="oichi-story", help="本編の台本の名前（posted.json の <名前>:main から本編のリンクを引く）")
    s.add_argument("--dry-run", action="store_true", help="投稿せず、題名・時刻・概要欄だけ出す")
    s.add_argument("--playlists", action="store_true", help="本編の shorts_playlists の再生リストにも入れる（既定は入れない）")
    s.set_defaults(fn=cmd_story_short_upload)
    s = sub.add_parser("whoami")
    s.set_defaults(fn=cmd_whoami)
    s = sub.add_parser("playlists")
    s.add_argument("--sync", action="store_true", help="作って入れる（書き込み）。無ければ計画を出すだけ（API を使わない）")
    s.add_argument("--only", default="", help="1つの台本だけ（例 kira）")
    s.add_argument("--budget", type=int, default=3000, help="今回の書き込みで使ってよい単位（既定 3000＝約60本）")
    s.add_argument("--mains-only", action="store_true", help="本編だけ（ショートの再生リストは触らない）")
    s.add_argument("--update-meta", action="store_true", help="playlists.yaml の名前・説明を今あるリストに書き込む（was: で改名）")
    s.set_defaults(fn=cmd_playlists)
    s = sub.add_parser("localize")
    s.add_argument("script")
    s.add_argument("--dry-run", action="store_true", help="今の概要欄から英語の説明を作って見せるだけ（videos.list 1 単位）")
    s.set_defaults(fn=cmd_localize)
    s = sub.add_parser("clean")
    s.add_argument("--apply", action="store_true", help="消す（付けなければ一覧だけ）")
    s.set_defaults(fn=cmd_clean)
    s = sub.add_parser("preview")
    s.add_argument("script")
    s.set_defaults(fn=cmd_preview)
    s = sub.add_parser("reauth")
    s.set_defaults(fn=cmd_reauth)
    s = sub.add_parser("prepare-characters")
    s.add_argument("--tsumugi", required=True)
    s.add_argument("--kenzaki", required=True)
    s.add_argument("--tsumugi-psd", help="つむぎ公式立ち絵の PSD（サムネイル用の驚き顔を作る）")
    s.set_defaults(fn=cmd_prepare_characters)
    args = p.parse_args(argv)
    return args.fn(args)


if __name__ == "__main__":
    sys.exit(main())
