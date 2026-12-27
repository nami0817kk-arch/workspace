"""理の書(旧 棒人間ストーリー)へ動画を API で上げる。

鍵はリポジトリの外(環境変数 NAZE_YT_TOKEN、無ければ dev/output/yononaka-danmen/secrets/token.json)。
上げる前に、鍵のチャンネルが合っているかを確かめ、違えば止める。子ども向けではない・カテゴリは教育(27)。

使い方: python -m naze.upload 動画.mp4 --title "…" --desc-file 説明.txt (--publish-at 2026-10-26T09:00:00+09:00 | --private | --public)
--publish-at は、その時刻に公開する予約。--private は非公開で上げるだけ。投稿の前に必ず動画をユーザーに見せる。
`python -m naze qc` に通っていない動画(点検のあとで変わった動画も)は止める。
"""
from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

CHANNEL_ID = "UC3l_jGgDvr1JilhUUaERT3w"          # 理の書(@kotowari、2026-10-26 に棒人間ストーリーから変更)
DEFAULT_TOKEN = Path.home() / "dev" / "output" / "yononaka-danmen" / "secrets" / "token.json"


def service():
    from google.auth.transport.requests import Request
    from google.oauth2.credentials import Credentials
    from googleapiclient.discovery import build
    tok = Path(os.environ.get("NAZE_YT_TOKEN", DEFAULT_TOKEN))
    c = Credentials.from_authorized_user_file(str(tok))
    if not c.valid:
        c.refresh(Request())
        tok.write_text(c.to_json(), encoding="utf-8")
    return build("youtube", "v3", credentials=c)


def title_warnings(title: str) -> list:
    """docs/titles.md の型から外れているところ(止めない。目で読んで判断する)。"""
    import re
    t = re.sub(r"#\S+", "", title).strip()
    short = "#shorts" in title.lower()
    lo, hi = (20, 35) if short else (30, 50)
    w = []
    if not lo <= len(t) <= hi:
        w.append(f"長さ {len(t)} 字({'ショート' if short else '本編'}は {lo}〜{hi} 字)")
    if not re.search(r"\d", t):
        w.append("数字が無い(深さ・年・倍・km を 1 つ)")
    if not re.search(r"ない|なかった|違|誤解|実は|のに", t):
        w.append("思い込みの否定が無い(「〜」ではなかった/実は〜ていない)")
    if re.search(r"[｜|]", t):
        w.append("｜で区切っている(伸びにくかった型)")
    return w


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("--title", required=True)
    ap.add_argument("--desc-file", required=True)
    when = ap.add_mutually_exclusive_group(required=True)      # 付け忘れて、すぐ公開してしまわないように
    when.add_argument("--publish-at", default="", help="この時刻に公開する予約")
    when.add_argument("--private", action="store_true", help="非公開で上げるだけ。公開時刻は決めない")
    when.add_argument("--public", action="store_true", help="すぐ公開する")
    ap.add_argument("--tags", default="なぜ,解説,雑学")
    ap.add_argument("--thumb", default="", help="サムネイルの画像(1280×720 の jpg)。チャンネルが電話認証済みでないと設定できない")
    a = ap.parse_args()
    from .qc import gate
    gate(Path(a.video))                    # 点検に通っていない動画は上げない
    import json
    from .make import desc_problems
    bad = desc_problems(Path(a.desc_file).read_text(encoding="utf-8"), json.loads((Path(a.video).parent / "qc.json").read_text(encoding="utf-8")).get("credits", []))
    if bad:                                # 上げたあとの概要欄はこの鍵では直せない(Studio で手で直すことになる)
        sys.exit("概要欄を直してから上げる:\n" + "\n".join(bad))
    for w in title_warnings(a.title):
        print("題名の△:", w)
    from googleapiclient.http import MediaFileUpload
    yt = service()
    me = yt.channels().list(part="snippet", mine=True).execute().get("items", [])
    if not me or me[0]["id"] != CHANNEL_ID:
        sys.exit(f"鍵のチャンネルが違うので止める: {[(i['id'], i['snippet']['title']) for i in me]}")
    status = dict(privacyStatus="public" if a.public else "private", selfDeclaredMadeForKids=False, embeddable=True)
    if a.publish_at:
        status["publishAt"] = a.publish_at
    body = dict(snippet=dict(title=a.title, description=Path(a.desc_file).read_text(encoding="utf-8"), tags=[t for t in a.tags.split(",") if t],
                             categoryId="27", defaultLanguage="ja", defaultAudioLanguage="ja"),
                status=status)
    req = yt.videos().insert(part="snippet,status", body=body, media_body=MediaFileUpload(a.video, chunksize=8 * 1024 * 1024, resumable=True))
    res = None
    while res is None:
        st, res = req.next_chunk()
        if st:
            print(f"  {int(st.progress() * 100)}%")
    print(f"投稿しました: https://youtu.be/{res['id']}" + (f"(公開予約 {a.publish_at})" if a.publish_at else "(公開)" if a.public else "(非公開)"))
    if a.thumb:
        try:
            yt.thumbnails().set(videoId=res["id"], media_body=MediaFileUpload(a.thumb, mimetype="image/jpeg")).execute()
            print("サムネイルを設定しました")
        except Exception as e:                 # 電話認証のないチャンネルは 403。Studio で手で差し替える
            print(f"サムネイルを設定できなかった(Studio で差し替える): {str(e)[:160]}")


if __name__ == "__main__":
    main()
