"""オランダの舞台の地図に使うデータを cache/nl/ に取る(どれも鍵不要・無料)。python episodes/oranda/sim/fetch.py
  標高   AHN dtm_05m(オランダ政府 / PDOK WCS、CC0)
  空中写真 Luchtfoto Actueel_ortho25(Beeldmateriaal.nl / PDOK WMS、CC BY 4.0)
  市町村の境 Bestuurlijke Gebieden(Kadaster / PDOK WFS、CC0)"""
import io
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[3] / "cache" / "nl"
# 名前: (x0, y0, x1, y1, 1画素のm)  座標はオランダの平面座標(EPSG:28992)
BASES = dict(nl=(10000, 305000, 280000, 620000, 200), west=(60000, 415000, 205000, 575000, 80),
             schok=(160000, 500000, 200000, 530000, 20), haar=(88000, 462000, 128000, 497000, 20), rott=(83000, 420000, 127000, 458000, 20))


def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "naze-worldmap"}), timeout=300).read()


def photo(b, w, h):
    """WMS は 1 回 2000 画素くらいまでに分けて取る。"""
    x0, y0, x1, y1, r = b
    im, T = Image.new("RGB", (w, h), "white"), 1000
    for j in range(0, h, T):
        for i in range(0, w, T):
            tw, th = min(T, w - i), min(T, h - j)
            bb = f"{x0 + i * r},{y1 - (j + th) * r},{x0 + (i + tw) * r},{y1 - j * r}"
            im.paste(Image.open(io.BytesIO(get("https://service.pdok.nl/hwh/luchtfotorgb/wms/v1_0?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap&LAYERS=Actueel_ortho25"
                                               f"&STYLES=&CRS=EPSG:28992&BBOX={bb}&WIDTH={tw}&HEIGHT={th}&FORMAT=image/jpeg"))).convert("RGB"), (i, j))
    return im


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for n, b in BASES.items():
        x0, y0, x1, y1, r = b
        w, h = (x1 - x0) // r, (y1 - y0) // r
        if not (OUT / f"{n}.tif").exists():
            (OUT / f"{n}.tif").write_bytes(get("https://service.pdok.nl/rws/ahn/wcs/v1_0?SERVICE=WCS&VERSION=2.0.1&REQUEST=GetCoverage&COVERAGEID=dtm_05m"
                                               f"&SUBSET=x({x0},{x1})&SUBSET=y({y0},{y1})&SCALESIZE=x({w}),y({h})&FORMAT=image/tiff"))
        if not (OUT / f"{n}.jpg").exists():
            photo(b, w, h).save(OUT / f"{n}.jpg", quality=93)
        print(n, w, h, flush=True)
    if not (OUT / "gem.json").exists():
        (OUT / "gem.json").write_bytes(get("https://service.pdok.nl/kadaster/bestuurlijkegebieden/wfs/v1_0?service=WFS&version=2.0.0&request=GetFeature"
                                           "&typeNames=bestuurlijkegebieden:Gemeentegebied&outputFormat=application/json&srsName=EPSG:28992"))
