"""オランダの回の差し込みの絵を FLUX schnell(Cloudflare の無料枠)で作る。すでにある絵は飛ばす。
python episodes/oranda/make_illust.py [名前 ...]   名前を渡すとその絵だけ作り直す"""
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "platform" / "ai-lab" / "src"))
from imagegen.config import load_dotenv  # noqa: E402
load_dotenv(Path(r"C:/Users/なみ/dev/workspace/platform/ai-lab/.env"))
from imagegen.connectors.images_cloudflare import CloudflareImages  # noqa: E402

D = Path(__file__).parent / "assets"
STYLE = (" Photorealistic documentary photograph, natural light, realistic textures, wide 16:9 composition with the subject in the center."
         " No text, no letters, no signs, no logo, no watermark, no flags.")
P = {
    "seabed": "Freshly drained sea floor in the Netherlands in the 1930s, endless flat grey cracked mud with shells and shallow puddles, a straight newly dug ditch running to the horizon, huge pale sky",
    "storm": "Winter storm on the North Sea coast of the Netherlands, enormous grey waves crashing against a long grassy sea dike, spray flying, dark clouds",
    "flood1953": "Night in the Netherlands in February 1953, a brick farmhouse standing alone surrounded by dark flood water up to its windows, stormy sky, one faint lit window, bare trees",
    "island": "A poor fishing village on a tiny low flat island in the Netherlands in the 1850s, small dark wooden houses behind a row of wooden posts battered by grey waves, overcast",
    "leaving": "1859 Netherlands, fishing families in dark wool clothes loading wooden chests and baskets into a small sailing boat on a muddy shore of a low island, grey sky, seen from behind",
    "engineer": "Netherlands in the 1910s, an engineer in his sixties with a grey moustache and dark three-piece suit seen from the side, drawing a line with a ruler on a large plain blank sheet of paper on a bare wooden desk, window light, bare plaster wall behind",
    "wolf": "Violent storm on a large inland lake in the Netherlands in the 1830s, black choppy waves eating into a low crumbling peat bank, reeds torn away, dramatic dark sky",
    "king": "Netherlands 1836, a king in a dark blue military uniform seen from behind standing at a tall plain palace window looking out at a stormy sky over a lake, bare dark wooden table with a single candle beside him",
    "pump": "Close view of a 19th century round brick steam engine house with arched cast-iron windows, heavy black iron beam engines moving outside the wall lifting water, white steam and black coal smoke, workmen in 1850s clothing with caps, Netherlands 1850, overcast",
    "plane": "A white passenger airliner with no markings landing low over perfectly flat green polder farmland and a straight canal in the Netherlands, late afternoon light",
    "peatblocks": "Stacks of dark brown dried peat blocks piled in rows on a flat wet field in the Netherlands, a few pieces burning with small orange flames in the foreground, misty morning",
    "peatcut": "Netherlands in the 17th century, two laborers in linen shirts and wooden clogs cutting dark wet peat from a long trench with long-handled spades, water in the trench, flat landscape",
    "pasture": "Black and white dairy cows grazing on an extremely flat green pasture cut by narrow straight water ditches in the Netherlands, low horizon, big clouds",
    "mills": "A row of old Dutch brick windmills standing along a canal with reeds in the Netherlands, calm water reflecting them, early morning mist",
    "sail": "Close-up looking up at the huge turning wooden sails of an old thatched Dutch windmill against a blue sky with clouds",
    "ditch": "Medieval Netherlands around the year 1000, three farmers in rough wool tunics digging a long narrow drainage ditch with wooden spades in a wet peat bog, reeds and fog, flat landscape",
    "dusk": "An old Dutch windmill silhouetted at dusk beside a wide canal, orange sky reflected in still water, flat wet meadows",
    "sponge": "A dry cracked shrunken block of dark brown peat soil held in a farmer's two muddy hands, plant fibres visible, close-up",
    "pumpnow": "Modern screw pumping station in the Netherlands, large steel Archimedes screws lifting water from a low canal to a higher canal, white foam, flat green land, overcast",
    "factory": "Japan in the 1950s, an industrial district in eastern Tokyo with factory chimneys smoking beside a narrow canal and low wooden houses, hazy sky, wide view",
    "lastmill": "An old Dutch windmill between two parallel canals at clearly different water heights separated by a narrow grass dike, sunny day in the Netherlands, view from the dike",
}

if __name__ == "__main__":
    D.mkdir(exist_ok=True)
    cf, only = CloudflareImages(), sys.argv[1:]
    for k, p in P.items():
        f = D / f"{k}.jpg"
        if (only and k not in only) or (not only and f.exists()):
            continue
        for _ in range(3):
            try:
                f.write_bytes(cf.generate(p + "." + STYLE, steps=8, size="1344x768")[0].data)
                print("ok", k, flush=True)
                break
            except Exception as e:  # noqa: BLE001
                print("ng", k, str(e)[:160], flush=True)
                time.sleep(5)
    (D / "sources.json").write_text(json.dumps({f"{k}.jpg": dict(by="FLUX.1 schnell", site="Cloudflare Workers AI", url="", ai=True, prompt=p) for k, p in P.items()}, ensure_ascii=False, indent=1), encoding="utf-8")
