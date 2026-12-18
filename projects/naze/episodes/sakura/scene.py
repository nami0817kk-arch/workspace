"""桜島の回の絵。map 立体の地図(kit)／sec 湾の断面(台本の OK のあとに描く)。"""
from naze import kit


def draw_map(img, t, c):
    """kit の地図。大きな字は、その行が終わったら消す(場面が続いても重ならない)。"""
    for f in c.seg["fx"]:
        if f["k"] == "big" and "end" not in f:
            f["end"] = next((l["end"] for l in c.seg["lines"] if l["end"] > f["_at"]), f["_at"] + 4) - f["_at"] + .2
    kit.draw_map(img, t, c)


def draw_sec(img, t, c):
    pass   # shortcut: 台本の OK 待ちの仮置き。OK が出たら湾の断面を描く
