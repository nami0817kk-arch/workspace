"""これから公開される予約の一覧と、本編(19時)・身近な物のショート(9・10・11・13・14・15 時)の空きを出す。読むだけ。

    python -m naze.yoyaku
"""
from __future__ import annotations

from datetime import date, datetime, timedelta, timezone

JST = timezone(timedelta(hours=9))
SLOTS = (9, 10, 11, 13, 14, 15)          # 12 時と 16 時は、前の日の本編につながるショート


def free_days(taken: list, now: datetime, n: int = 3, hour: int = 19) -> list:
    """hour 時に予約が無い日を、近い順に n 日。きょうの hour 時を過ぎていれば、あしたから数える。"""
    d = now.date() + timedelta(days=now.hour >= hour)
    used = {t.date() for t in taken if t.hour == hour}
    out: list[date] = []
    while len(out) < n:
        if d not in used:
            out.append(d)
        d += timedelta(days=1)
    return out


def reserved() -> list:
    from .upload import service
    yt = service()
    up = yt.channels().list(part="contentDetails", mine=True).execute()["items"][0]["contentDetails"]["relatedPlaylists"]["uploads"]
    ids = [i["contentDetails"]["videoId"] for i in yt.playlistItems().list(part="contentDetails", playlistId=up, maxResults=50).execute()["items"]]
    vs = yt.videos().list(part="snippet,status", id=",".join(ids)).execute()["items"]
    return sorted((datetime.fromisoformat(v["status"]["publishAt"].replace("Z", "+00:00")).astimezone(JST), v["id"], v["snippet"]["title"])
                  for v in vs if v["status"].get("publishAt"))


if __name__ == "__main__":
    # shortcut: 新しい 50 本だけを見る。予約が 50 本を超えて溜まるようになったら続きのページも読む
    r = reserved()
    for t, i, title in r:
        print(t.strftime("%m/%d %H:%M"), f"https://youtu.be/{i}", title)
    print("本編(19時)の空き:", "・".join(d.strftime("%m/%d") for d in free_days([t for t, *_ in r], datetime.now(JST))))
    now = datetime.now(JST)
    slots = sorted(datetime(d.year, d.month, d.day, h, tzinfo=JST) for h in SLOTS for d in free_days([t for t, *_ in r], now, 7, h))
    print("身近な物のショートの空き(12 時間より先):", "・".join(t.strftime("%m/%d %H時") for t in slots if t - now > timedelta(hours=12)))
